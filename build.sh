#!/bin/bash
set -e

source config.sh

build() {

    echo "===== Stage1: debootstrap ====="
    ./stage1/debootstrap.sh

    echo "===== Stage2: chroot setup ====="
    ./stage2/chroot-setup.sh

    echo "===== Apply overlay ====="
    if [ -d overlay ]; then
        sudo cp -r overlay/* $ROOTFS/
    fi

    echo "===== Pack rootfs ====="

    mkdir -p $OUTPUT

    sudo tar czf $OUTPUT/rootfs.tar.gz -C $ROOTFS .

    echo "===== Build Done ====="
}

clean() {

    echo "===== Cleaning ====="

    sudo rm -rf $ROOTFS
    rm -rf $OUTPUT

    echo "Clean Done"
}

rebuild() {

    clean
    build
}

case "$1" in
    build|"")
        build
        ;;
    clean)
        clean
        ;;
    rebuild)
        rebuild
        ;;
    *)
        echo "Usage: $0 {build|clean|rebuild}"
        exit 1
        ;;
esac