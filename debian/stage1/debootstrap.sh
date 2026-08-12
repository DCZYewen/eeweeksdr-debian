#!/bin/bash
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd -- "$SCRIPT_DIR/.." && pwd)
source "$ROOT_DIR/config.sh"

command -v debootstrap >/dev/null
test -x "$QEMU_STATIC"

sudo rm -rf -- "$ROOTFS"
mkdir -p -- "$ROOTFS"

sudo debootstrap \
    --arch="$ARCH" \
    --foreign \
    "$RELEASE" \
    "$ROOTFS" \
    "$MIRROR"

sudo install -D -m 0755 "$QEMU_STATIC" "$ROOTFS/usr/bin/qemu-arm-static"
