#!/bin/sh

# This init wrapper attaches a writable overlay disk over a read-only rootfs.
# It is specifically deisgned to work with a squashfs root overlayed with a normal virtual block device.
# It is done primarily for space optimization purposes. You likely do not need this init script with a RW rootfs.
# Example cmdline params: root=/dev/vda ro rootfstype=squashfs init=/usr/libexec/overlay-init /dev/vdb

set -e

mount -t tmpfs -o size=4M tmpfs /mnt

OVERLAY_SCRATCH="/mnt/overlay-scratch"
OVERLAY_ROOT="/mnt/overlay-root"

mkdir -p "$OVERLAY_ROOT" "$OVERLAY_SCRATCH"

# Check if device has been given via the cmdline. Use /dev/vdb if it hasn't.
SCRATCH_DEV="$1"
if [ -z "$SCRATCH_DEV" ]; then
    SCRATCH_DEV="/dev/vdb"
    echo "Overlay RootFS init: Scratch device not specified, trying default ($SCRATCH_DEV)." >&2
fi

# Bail if overlay device doesn't exist
if [ ! -b "$SCRATCH_DEV" ]; then
    echo "Error: Overlay RootFS init: Scratch device '$SCRATCH_DEV' does not exist." >&2
    exit 1
fi

# Mount all of this crap together
mount -t ext4 "$SCRATCH_DEV" "$OVERLAY_SCRATCH"

OVERLAY_DATA="$OVERLAY_SCRATCH/data"
OVERLAY_DIFF="$OVERLAY_SCRATCH/diff"

mkdir -p "$OVERLAY_DATA" "$OVERLAY_DIFF"

mount -t overlay overlay -o "noatime,lowerdir=/,upperdir=$OVERLAY_DATA,workdir=$OVERLAY_DIFF" "$OVERLAY_ROOT"

echo "Overlay RootFS init: Mounted to $SCRATCH_DEV."

# Jump into the merged FS
exec switch_root "$OVERLAY_ROOT" /sbin/init
