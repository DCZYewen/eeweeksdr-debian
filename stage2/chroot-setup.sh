#!/bin/bash
set -e
source config.sh

sudo chroot $ROOTFS /debootstrap/debootstrap --second-stage

sudo chroot $ROOTFS apt-get update

sudo chroot $ROOTFS apt-get install -y \
    $(cat packages/packages.txt)

sudo chroot $ROOTFS apt-get clean