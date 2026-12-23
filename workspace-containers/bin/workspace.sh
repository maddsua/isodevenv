#!/bin/bash

set -euo pipefail

WORKSPACE_MOUNT="$HOME/code"
WORKSPACE_EDITOR="zed-editor"
WORKSPACE_USER="zed"

WAYLAND_SOCKET="$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY"
X11_SOCKET="/tmp/.X11-unix"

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

display_attrs=()

if is_wayland && x11_available && is_igpu; then
	echo "Note: Wayland on an iGPU detected, using XWayland for better performance."
	display_attrs+=(
		-e DISPLAY
		-e XAUTHORITY
		-v $X11_SOCKET:$X11_SOCKET:ro
		-v $XAUTHORITY:$XAUTHORITY:ro
	)
else
	display_attrs+=(
		-e XDG_RUNTIME_DIR
		-e WAYLAND_DISPLAY
		-e DBUS_SESSION_BUS_ADDRESS
		-v $WAYLAND_SOCKET:$WAYLAND_SOCKET:ro
	)
fi

exec podman run \
	--rm \
	--detach \
	--user $WORKSPACE_USER \
	--userns=keep-id \
	--device /dev/dri/renderD128 \
	${display_attrs[@]} \
	-v $XDG_RUNTIME_DIR/$WAYLAND_DISPLAY:$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY:ro \
	-v ide-workspace-$WORKSPACE_EDITOR-home:/home/$WORKSPACE_USER \
	-v $WORKSPACE_MOUNT:/workspace \
	localhost/isodevenv/editor-images/$WORKSPACE_EDITOR:latest
