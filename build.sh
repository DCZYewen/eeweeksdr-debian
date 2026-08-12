#!/bin/bash
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
cd "$SCRIPT_DIR"
source config.sh

start_logging() {
    if [ "${BUILD_LOG_STARTED:-0}" -eq 1 ]; then
        return
    fi

    mkdir -p "$OUTPUT" "$(dirname "${BUILD_LOG:-$OUTPUT/build.log}")"
    BUILD_LOG=${BUILD_LOG:-"$OUTPUT/build.log"}
    exec > >(tee -a "$BUILD_LOG") 2>&1
    BUILD_LOG_STARTED=1

    printf 'Build started: %s\n' "$(date --iso-8601=seconds)"
    printf 'Repository revision: '
    git describe --always --dirty
    printf 'Configuration: ARCH=%s RELEASE=%s MIRROR=%s ROOTFS=%s BASE=%s\n' \
        "$ARCH" "$RELEASE" "$MIRROR" "$ROOTFS" "$BASE_PACKAGE"
}

mk_base_debian_package_impl() {
    echo "===== Stage1: debootstrap base ====="
    ./stage1/debootstrap.sh

    echo "===== Stage2: install Debian base packages ====="
    ./stage2/chroot-setup.sh

    echo "===== Clean base identities ====="
    sudo rm -f -- \
        "$ROOTFS/etc/machine-id" \
        "$ROOTFS/var/lib/dbus/machine-id" \
        "$ROOTFS/etc/ssh/ssh_host_"*

    echo "===== Pack cached base Debian package ====="
    mkdir -p "$(dirname "$BASE_PACKAGE")"
    sudo tar czf "$BASE_PACKAGE.tmp" -C "$ROOTFS" .
    sudo mv -- "$BASE_PACKAGE.tmp" "$BASE_PACKAGE"
    printf 'Base package created: %s\n' "$BASE_PACKAGE"
}

ensure_base_package() {
    if [ ! -f "$BASE_PACKAGE" ]; then
        echo "===== Cached base not found; creating it ====="
        mk_base_debian_package_impl
    fi
}

mk_rootfs_impl() {
    ensure_base_package

    echo "===== Extract cached base Debian package ====="
    sudo rm -rf -- "$ROOTFS"
    mkdir -p "$ROOTFS"
    sudo tar xzf "$BASE_PACKAGE" -C "$ROOTFS"

    echo "===== Apply board customization ====="
    ./customize-rootfs.sh

    echo "===== Pack rootfs ====="
    mkdir -p "$OUTPUT"
    sudo tar czf "$OUTPUT/rootfs.tar.gz" -C "$ROOTFS" .

    if [ -d "$ARTIFACTS" ]; then
        echo "===== Build SD image ====="
        ./make-sd-image.sh
    else
        echo "===== SD image skipped: $ARTIFACTS not found ====="
    fi

    printf 'Rootfs build finished: %s\n' "$(date --iso-8601=seconds)"
}

mk_base_debian_package() {
    start_logging
    mk_base_debian_package_impl
}

mk_rootfs() {
    start_logging
    mk_rootfs_impl
}

clean() {
    echo "===== Cleaning generated rootfs and output ====="
    sudo rm -rf -- "$ROOTFS"
    rm -rf -- "$OUTPUT"
    echo "Clean Done; cached base package preserved at $BASE_PACKAGE"
}

clean_base() {
    clean
    rm -rf -- "$(dirname "$BASE_PACKAGE")"
    echo "Cached base package removed"
}

rebuild() {
    clean
    mk_rootfs
}

case "${1:-build}" in
    build|mk-rootfs)
        mk_rootfs
        ;;
    mk-base-debian-package|base)
        mk_base_debian_package
        ;;
    image)
        start_logging
        ./make-sd-image.sh
        ;;
    clean)
        clean
        ;;
    clean-base)
        clean_base
        ;;
    rebuild)
        rebuild
        ;;
    *)
        echo "Usage: $0 {mk-base-debian-package|mk-rootfs|build|image|clean|clean-base|rebuild}"
        exit 1
        ;;
esac
