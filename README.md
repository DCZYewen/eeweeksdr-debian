# The debian for eeweek-sdr

This project builds a Debian Bookworm `armhf` server root filesystem for the
custom eeweek-sdr Zynq board. The HDL, kernel, and Buildroot trees remain in
the separate `eeweek-sdr` project.

## Build

The host needs `debootstrap`, `qemu-user-static`, `sudo`, filesystem tools,
and loop-device support:

Create the cached Debian base package once:

```sh
sudo -v
./build.sh mk-base-debian-package
```

Create or recreate the customized rootfs without downloading packages again:

```sh
./build.sh mk-rootfs
```

`./build.sh build` is an alias for `mk-rootfs` and automatically creates the
base package if it does not exist. `./build.sh rebuild` removes the generated
rootfs and output files but preserves the cached base package. Use
`./build.sh clean-base` to remove the cache and force a full apt/debootstrap
build.

With the custom SD artifacts copied into `artifact/`, `./build.sh build` also
creates the SD image. Use `./build.sh image` to recreate only the image from
an existing rootfs archive.

The generated filesystem archive is `output/rootfs.tar.gz`. When the custom
boot artifacts are present in `artifact/`, the build also creates
`output/eeweek-sdr-debian.img` with a FAT boot partition and a persistent ext4
Debian root partition.

The default image uses a 64 MiB boot partition and a 1 GiB root partition.
The root partition is expanded to fill a larger SD card on first boot.

Build output is captured in `output/build.log`; set `BUILD_LOG` to choose a
different log path.

The cached base package is `cache/base-debian.tar.gz`.

Build-time settings are read from the environment, including
`BOARD_HOSTNAME`, `TIMEZONE`, `LOCALE`, `ADMIN_USER`, `ADMIN_PASSWORD`,
`ROOT_PASSWORD`, and `SSH_AUTHORIZED_KEYS_FILE`.

The BSP image has these intentional public default login credentials:

```text
User: user
Password: dczyewen
Root password: root
```

These defaults are for bring-up and out-of-box access. Change them for any
production deployment.

The root filesystem includes the Debian `iiod` service, `libiio-utils`, and
the AD9361 userspace library. The kernel IIO and AD9361 support comes from the
stable custom kernel submodule.

The image boot environment loads the copied `uImage` and DTB from the FAT
partition and passes `/dev/mmcblk0p2` as the persistent root filesystem. The
Buildroot ramdisk is not used.
