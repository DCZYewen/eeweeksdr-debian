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
VIVADO_SETTINGS=${VIVADO_SETTINGS:-/tools/Xilinx/Vivado/2022.2/settings64.sh}
CROSS_COMPILE=${CROSS_COMPILE:-arm-linux-gnueabihf-}
TOP_OUTPUT=${TOP_OUTPUT:-build}
BOOT_PARTITION_SIZE=${BOOT_PARTITION_SIZE:-64M}
ROOTFS_PARTITION_SIZE=${ROOTFS_PARTITION_SIZE:-1G}
BOARD_HOSTNAME=${BOARD_HOSTNAME:-eeweek-sdr}
TIMEZONE=${TIMEZONE:-UTC}
LOCALE=${LOCALE:-en_US.UTF-8}

# Intentional public BSP defaults. Change these for production deployments.
ADMIN_USER=${ADMIN_USER:-user}
ADMIN_PASSWORD=${ADMIN_PASSWORD:-dczyewen}
ROOT_PASSWORD=${ROOT_PASSWORD:-root}
SSH_AUTHORIZED_KEYS_FILE=${SSH_AUTHORIZED_KEYS_FILE:-}
