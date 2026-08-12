# eeweeksdr-debian

Top-level BSP repository for the custom eeweek-sdr board. It contains the
custom HDL, Linux, and U-Boot submodules and the Debian rootfs generator.

## Layout

- `hdl/`          Custom HDL submodule
- `linux/`        Custom Linux kernel submodule
- `u-boot-xlnx/`  Custom U-Boot submodule
- `debian/`       Debian rootfs generator and SD image packaging

## Top-level build

The Makefile drives each component in order: HDL, Linux, U-Boot, then the
Debian rootfs and SD image.

```sh
make hdl
make linux
make uboot
make debian
```

The `debian` target requires the rootfs build dependencies described in
`debian/README.md`. The generated files are placed under `build/` at the top
level and `debian/output/` for the rootfs and image artifacts.

## Debian build

The rootfs workflow lives in `debian/`. See `debian/README.md`.

```sh
make -C debian base
make -C debian rootfs
```

## Login credentials

The BSP image has intentional public defaults for bring-up:

```text
User: user
Password: dczyewen
Root password: root
```

Change these before production use.
