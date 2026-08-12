#!/bin/bash
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
cd "$SCRIPT_DIR"
source config.sh

ROOTFS_ARCHIVE="$OUTPUT/rootfs.tar.gz"
BOOT_ENV=$(mktemp)
BOOT_MOUNT=$(mktemp -d)
ROOT_MOUNT=$(mktemp -d)
LOOP_DEVICE=

cleanup() {
    set +e
    mountpoint -q "$ROOT_MOUNT" && sudo umount "$ROOT_MOUNT"
    mountpoint -q "$BOOT_MOUNT" && sudo umount "$BOOT_MOUNT"
    [ -z "$LOOP_DEVICE" ] || sudo losetup -d "$LOOP_DEVICE"
    rm -f "$BOOT_ENV"
    rmdir "$ROOT_MOUNT" "$BOOT_MOUNT"
}
trap cleanup EXIT

require_file() {
    [ -f "$1" ] || {
        printf 'Missing required file: %s\n' "$1" >&2
        exit 1
    }
}

size_in_bytes() {
    numfmt --from=iec "$1"
}

require_file "$ROOTFS_ARCHIVE"
require_file "$ARTIFACTS/BOOT.bin"
require_file "$ARTIFACTS/uImage"
require_file "$ARTIFACTS/devicetree.dtb"
require_file "$ARTIFACTS/uEnv.txt"

BOOT_START_SECTORS=2048
BOOT_SIZE_SECTORS=$(( $(size_in_bytes "$BOOT_PARTITION_SIZE") / 512 ))
ROOT_START_SECTORS=$((BOOT_START_SECTORS + BOOT_SIZE_SECTORS))
ROOT_START_SECTORS=$(( (ROOT_START_SECTORS + 2047) / 2048 * 2048 ))
ROOT_SIZE_SECTORS=$(( $(size_in_bytes "$ROOTFS_PARTITION_SIZE") / 512 ))
IMAGE_SECTORS=$((ROOT_START_SECTORS + ROOT_SIZE_SECTORS))

mkdir -p "$OUTPUT"
rm -f "$SD_IMAGE"
truncate -s "$((IMAGE_SECTORS * 512))" "$SD_IMAGE"

sudo sfdisk --no-reread "$SD_IMAGE" <<EOF
label: dos
unit: sectors

start=$BOOT_START_SECTORS, size=$BOOT_SIZE_SECTORS, type=c, bootable
start=$ROOT_START_SECTORS, size=$ROOT_SIZE_SECTORS, type=83
EOF

LOOP_DEVICE=$(sudo losetup --find --show --partscan "$SD_IMAGE")
sudo udevadm settle

mapfile -t LOOP_PARTITIONS < <(lsblk -nrpo NAME "$LOOP_DEVICE")
[ "${#LOOP_PARTITIONS[@]}" -ge 3 ] || {
    printf 'Partition devices were not created for %s\n' "$LOOP_DEVICE" >&2
    exit 1
}

BOOT_PARTITION=${LOOP_PARTITIONS[1]}
ROOT_PARTITION=${LOOP_PARTITIONS[2]}

sudo mkfs.vfat -F 32 -n EEWEEKBOOT "$BOOT_PARTITION"
sudo mkfs.ext4 -F -L eeweek-root "$ROOT_PARTITION"

sudo mount "$BOOT_PARTITION" "$BOOT_MOUNT"
sudo mount "$ROOT_PARTITION" "$ROOT_MOUNT"

sudo install -m 0644 "$ARTIFACTS/BOOT.bin" "$BOOT_MOUNT/BOOT.bin"
sudo install -m 0644 "$ARTIFACTS/uImage" "$BOOT_MOUNT/uImage"
sudo install -m 0644 "$ARTIFACTS/devicetree.dtb" "$BOOT_MOUNT/devicetree.dtb"

cat "$ARTIFACTS/uEnv.txt" > "$BOOT_ENV"
cat >> "$BOOT_ENV" <<'EOF'

# Persistent Debian root filesystem on the second SD partition.
eeweek_debian_boot=echo Booting Debian from SD ext4 ...; mmc dev 0; load mmc 0:1 ${fit_load_address} ${kernel_image}; load mmc 0:1 ${devicetree_load_address} ${devicetree_image}; fdt addr ${devicetree_load_address}; fdt get value model / model; if test "${model}" > "Analog Devices Pluto"; then run adi_loadvals_pluto; fi; setenv bootargs console=ttyPS0,115200 maxcpus=${maxcpus} root=/dev/mmcblk0p2 rootfstype=ext4 rootwait rw earlyprintk clk_ignore_unused uboot="${uboot-version}"; bootm ${fit_load_address} - ${devicetree_load_address}
uenvcmd=run eeweek_debian_boot
EOF
sudo install -m 0644 "$BOOT_ENV" "$BOOT_MOUNT/uEnv.txt"

if [ -d "$ARTIFACTS/bootbin" ]; then
    sudo mkdir -p "$BOOT_MOUNT/bootbin"
    sudo cp -r "$ARTIFACTS/bootbin/." "$BOOT_MOUNT/bootbin/"
fi

sudo tar --numeric-owner --xattrs --acls -xzf "$ROOTFS_ARCHIVE" -C "$ROOT_MOUNT"
sudo sync

printf 'SD image created: %s\n' "$SD_IMAGE"
printf 'Boot partition: %s (%s)\n' "$BOOT_PARTITION" "$BOOT_PARTITION_SIZE"
printf 'Root partition: %s (%s)\n' "$ROOT_PARTITION" "$ROOTFS_PARTITION_SIZE"
