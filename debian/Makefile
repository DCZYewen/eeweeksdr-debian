.PHONY: all base rootfs image clean

all: rootfs

base:
	./build.sh mk-base-debian-package

rootfs: base
	./build.sh mk-rootfs

image: rootfs

clean:
	./build.sh clean
