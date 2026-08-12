ARCH=${ARCH:-armhf}
RELEASE=${RELEASE:-bookworm}
MIRROR=${MIRROR:-http://deb.debian.org/debian}
SECURITY_MIRROR=${SECURITY_MIRROR:-http://security.debian.org/debian-security}

ROOTFS=${ROOTFS:-rootfs}
OUTPUT=${OUTPUT:-output}
BASE_PACKAGE=${BASE_PACKAGE:-cache/base-debian.tar.gz}
QEMU_STATIC=${QEMU_STATIC:-/usr/bin/qemu-arm-static}
ARTIFACTS=${ARTIFACTS:-artifact}
SD_IMAGE=${SD_IMAGE:-$OUTPUT/eeweek-sdr-debian.img}
BOOT_PARTITION_SIZE=${BOOT_PARTITION_SIZE:-64M}
ROOTFS_PARTITION_SIZE=${ROOTFS_PARTITION_SIZE:-1G}
BOARD_HOSTNAME=${BOARD_HOSTNAME:-eeweek-sdr}
TIMEZONE=${TIMEZONE:-UTC}

# Credentials are intentionally empty in tracked configuration. Use
# config.local.sh or exported environment variables for local development.
ADMIN_USER=${ADMIN_USER:-}
ADMIN_PASSWORD=${ADMIN_PASSWORD:-}
ROOT_PASSWORD=${ROOT_PASSWORD:-}
SSH_AUTHORIZED_KEYS_FILE=${SSH_AUTHORIZED_KEYS_FILE:-}

CONFIG_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
if [ -r "$CONFIG_DIR/config.local.sh" ]; then
    # shellcheck source=/dev/null
    source "$CONFIG_DIR/config.local.sh"
fi
