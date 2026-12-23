#!/bin/bash

set -Eeuo pipefail

key_names=(
	id_ed25519.pub
)

dump() {
	for ide in "${key_names[@]}"; do
		key_path="$1/.ssh/$ide"
		if [[ -f $key_path ]]; then
			cat $key_path
		fi
	done
}

dump "$HOME"

flatpak_ides=(
	dev.zed.Zed
	com.visualstudio.code
	com.vscodium.codium
)

for ide in "${flatpak_ides[@]}"; do
	ide_home_dir="$HOME/.var/app/$ide/"
	if [[ -d $ide_home_dir ]]; then
		dump "$ide_home_dir"
	fi
done
