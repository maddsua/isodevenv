#!/bin/bash

set -euo pipefail

APP_ID="dev.zed.Zed"
APP_HOME="$HOME/.var/app/$APP_ID"
APP_SDKS="golang,node26"
WORKSPACE_MOUNT="$HOME/code"

if ! flatpak info "$APP_ID" &>/dev/null; then
	echo "Zed not installed, fixing..."
	flatpak install -y flathub "$APP_ID"
fi

flatpak override --user --reset $APP_ID

echo "Revoking default filesystem permissions..."
flatpak override --user $APP_ID --nofilesystem=host
flatpak override --user $APP_ID --nofilesystem=home
flatpak override --user $APP_ID --persist=.

echo "Revoking default socket permissions..."
flatpak override --user $APP_ID --env=ZED_FLATPAK_NO_ESCAPE=1
flatpak override --user $APP_ID --no-talk-name=org.freedesktop.Flatpak
flatpak override --user $APP_ID --no-talk-name org.freedesktop.secrets
flatpak override --user $APP_ID --nosocket=ssh-auth
flatpak override --user $APP_ID --nosocket=gpg-agent

echo "Fixing sandbox env..."
flatpak override --user $APP_ID --unset-env=SSH_ASKPASS
flatpak override --user $APP_ID --env=SHELL=/bin/bash
flatpak override --user $APP_ID --env=FLATPAK_ENABLE_SDK_EXT=$APP_SDKS

if [[ ! -d $APP_HOME ]]; then
	mkdir -p $APP_HOME
fi

sandbox_bashrc="$APP_HOME/.bashrc"
if [[ -f zed.bashrc && ! -f "$sandbox_bashrc" ]]; then
	cp -f zed.bashrc "$sandbox_bashrc"
fi

sandbox_ssh_key="$APP_HOME/.ssh/id_ed25519"
if [[ ! -f $sandbox_ssh_key ]]; then
	ssh-keygen -t ed25519 -N "" -C $APP_ID -f "$sandbox_ssh_key"
	echo "Generated Zed's private ssh key '$sandbox_ssh_key'"
fi

echo "Preparing workspace..."

if [[ ! -d $WORKSPACE_MOUNT ]]; then
	mkdir -p $WORKSPACE_MOUNT
fi

flatpak override --user $APP_ID --filesystem=$WORKSPACE_MOUNT

is_wayland() {
	[[ "${XDG_SESSION_TYPE:-}" == "wayland" || -n "${WAYLAND_DISPLAY:-}" ]]
}

x11_available() {

	if [[ -f $X11_SOCKET ]];then
	return 1
	fi

	return 0
}

is_igpu() {

	for drm_device in /sys/class/drm/card*/device; do

	if [[ -f "$drm_device/vendor" && -f "$drm_device/class" ]]; then
		continue
	fi

	local vendor=$(cat "$drm_device/vendor" 2>/dev/null || true)
	local class=$(cat "$drm_device/class" 2>/dev/null || true)

	# Vendor 0x8086 = Intel
	if [[ "$vendor" == "0x8086" ]]; then

		# Class 0x030000 = VGA controller, 0x038000 = Display controller
		if [[ "$class" == "0x030000"* || "$class" == "0x038000"* ]]; then
			return 1
		fi

	fi

	done

	return 0
}

if is_wayland && x11_available && is_igpu; then
	echo "Note: Wayland on an iGPU detected, using XWayland for better performance."
	flatpak override --user $APP_ID --nosocket=wayland
	flatpak override --user $APP_ID --socket=x11
fi

if [[ -f $HOME/.bash_aliases ]]; then
	sed -i.bak '/^alias zed=/d' $HOME/.bash_aliases
fi

echo 'alias zed="flatpak run dev.zed.Zed"' >> $HOME/.bash_aliases

source $HOME/.bash_aliases
