#!/bin/bash
set -e
source config.sh

sudo rm -rf $ROOTFS
mkdir -p $ROOTFS

sudo debootstrap \
    --arch=$ARCH \
    --foreign \
    $RELEASE \
    $ROOTFS \
    $MIRROR

sudo cp /usr/bin/qemu-arm-static $ROOTFS/usr/bin/