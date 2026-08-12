#!/bin/bash
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(cd -- "$SCRIPT_DIR/.." && pwd)
source "$ROOT_DIR/config.sh"

PACKAGE_FILE="$ROOT_DIR/packages/packages.list"
RESOLV_BACKUP="$ROOTFS/etc/resolv.conf.debootstrap"

packages=()
while IFS= read -r package || [ -n "$package" ]; do
    package="${package%%#*}"
    [ -n "${package//[[:space:]]/}" ] || continue
    packages+=("$package")
done < "$PACKAGE_FILE"

[ "${#packages[@]}" -gt 0 ]

cleanup() {
    set +e
    sudo rm -f -- "$ROOTFS/usr/sbin/policy-rc.d"

    if [ -e "$RESOLV_BACKUP" ] || [ -L "$RESOLV_BACKUP" ]; then
        sudo rm -f -- "$ROOTFS/etc/resolv.conf"
        sudo mv -- "$RESOLV_BACKUP" "$ROOTFS/etc/resolv.conf"
    fi

    mountpoint -q "$ROOTFS/run" && sudo umount -l "$ROOTFS/run"
    mountpoint -q "$ROOTFS/proc" && sudo umount -l "$ROOTFS/proc"
    mountpoint -q "$ROOTFS/sys" && sudo umount -R -l "$ROOTFS/sys"
    mountpoint -q "$ROOTFS/dev" && sudo umount -R -l "$ROOTFS/dev"
}
trap cleanup EXIT

sudo chroot "$ROOTFS" /debootstrap/debootstrap --second-stage

sudo mkdir -p "$ROOTFS/dev" "$ROOTFS/proc" "$ROOTFS/sys" "$ROOTFS/run"
sudo mount --rbind /dev "$ROOTFS/dev"
sudo mount --make-rslave "$ROOTFS/dev"
sudo mount -t proc proc "$ROOTFS/proc"
sudo mount --rbind /sys "$ROOTFS/sys"
sudo mount --make-rslave "$ROOTFS/sys"
sudo mount -t tmpfs -o mode=0755,nosuid,nodev tmpfs "$ROOTFS/run"

if [ -e "$ROOTFS/etc/resolv.conf" ] || [ -L "$ROOTFS/etc/resolv.conf" ]; then
    sudo mv -- "$ROOTFS/etc/resolv.conf" "$RESOLV_BACKUP"
fi
sudo cp -L /etc/resolv.conf "$ROOTFS/etc/resolv.conf"

sudo tee "$ROOTFS/etc/apt/sources.list" >/dev/null <<EOF
deb $MIRROR $RELEASE main
deb $MIRROR $RELEASE-updates main
deb $SECURITY_MIRROR $RELEASE-security main
EOF

# Prevent daemons from trying to start inside the foreign-architecture chroot.
sudo tee "$ROOTFS/usr/sbin/policy-rc.d" >/dev/null <<'EOF'
#!/bin/sh
exit 101
EOF
sudo chmod 0755 "$ROOTFS/usr/sbin/policy-rc.d"

sudo chroot "$ROOTFS" /usr/bin/env \
    DEBIAN_FRONTEND=noninteractive \
    LANG=C \
    LANGUAGE=C \
    LC_ALL=C \
    apt-get update
sudo chroot "$ROOTFS" /usr/bin/env \
    DEBIAN_FRONTEND=noninteractive \
    LANG=C \
    LANGUAGE=C \
    LC_ALL=C \
    apt-get install -y "${packages[@]}"

sudo chroot "$ROOTFS" apt-get clean
