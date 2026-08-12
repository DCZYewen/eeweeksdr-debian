#!/bin/bash
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
cd "$SCRIPT_DIR"
source config.sh

[ -d "$ROOTFS/etc" ] || {
    printf 'Rootfs does not exist: %s\n' "$ROOTFS" >&2
    exit 1
}

echo "===== Apply overlay ====="
sudo cp -a overlay/. "$ROOTFS/"

# The custom kernel does not provide autofs4. Remove stale module requests
# inherited from generic Debian base packages or older rootfs layers.
if [ -f "$ROOTFS/etc/modules" ]; then
    sudo sed -i '/^[[:space:]]*autofs4[[:space:]]*$/d' "$ROOTFS/etc/modules"
fi
for modules_file in "$ROOTFS/etc/modules-load.d/"*.conf; do
    [ -e "$modules_file" ] || continue
    sudo sed -i '/^[[:space:]]*autofs4[[:space:]]*$/d' "$modules_file"
done

# nftables userspace is present in Debian base, but the stable custom kernel
# has no nftables netfilter support. Mask its boot service for this image.
sudo install -d "$ROOTFS/etc/systemd/system"
sudo ln -sfn /dev/null "$ROOTFS/etc/systemd/system/nftables.service"
sudo rm -f "$ROOTFS/etc/systemd/system/sysinit.target.wants/nftables.service"

sudo chroot "$ROOTFS" /usr/bin/env \
    BOARD_HOSTNAME="$BOARD_HOSTNAME" \
    TIMEZONE="$TIMEZONE" \
    LOCALE="$LOCALE" \
    ADMIN_USER="$ADMIN_USER" \
    ADMIN_PASSWORD="$ADMIN_PASSWORD" \
    ROOT_PASSWORD="$ROOT_PASSWORD" \
    LANG=C \
    LANGUAGE=C \
    LC_ALL=C \
    /bin/bash -s <<'CHROOT_SCRIPT'
set -e

printf '%s\n' "$BOARD_HOSTNAME" > /etc/hostname
printf '127.0.0.1 localhost\n127.0.1.1 %s\n' "$BOARD_HOSTNAME" > /etc/hosts

locale-gen "$LOCALE"
update-locale LANG="$LOCALE"

if [ -f "/usr/share/zoneinfo/$TIMEZONE" ]; then
    ln -sf "/usr/share/zoneinfo/$TIMEZONE" /etc/localtime
    printf '%s\n' "$TIMEZONE" > /etc/timezone
fi

printf 'root:%s\n' "$ROOT_PASSWORD" | chpasswd

if ! id "$ADMIN_USER" >/dev/null 2>&1; then
    adduser --disabled-password --gecos '' "$ADMIN_USER"
fi
usermod -aG sudo "$ADMIN_USER"
printf '%s:%s\n' "$ADMIN_USER" "$ADMIN_PASSWORD" | chpasswd

# Generate unique identities on first boot rather than in the cached base.
rm -f /etc/machine-id /var/lib/dbus/machine-id /etc/ssh/ssh_host_*
CHROOT_SCRIPT

if [ -n "$SSH_AUTHORIZED_KEYS_FILE" ]; then
    sudo install -d -m 0700 "$ROOTFS/home/$ADMIN_USER/.ssh"
    sudo install -m 0600 "$SSH_AUTHORIZED_KEYS_FILE" \
        "$ROOTFS/home/$ADMIN_USER/.ssh/authorized_keys"
    sudo chroot "$ROOTFS" chown -R "$ADMIN_USER:$ADMIN_USER" \
        "/home/$ADMIN_USER/.ssh"
fi

sudo install -d "$ROOTFS/etc/systemd/system/multi-user.target.wants"
sudo ln -sfn /etc/systemd/system/eeweek-sdr-firstboot.service \
    "$ROOTFS/etc/systemd/system/multi-user.target.wants/eeweek-sdr-firstboot.service"

# The static emulator is needed while customizing the ARM chroot but is not
# part of the target runtime filesystem.
sudo rm -f -- "$ROOTFS/usr/bin/qemu-arm-static"
