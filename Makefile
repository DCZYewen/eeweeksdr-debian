CROSS_COMPILE ?= arm-linux-gnueabihf-
VIVADO_SETTINGS ?= /tools/Xilinx/Vivado/2022.2/settings64.sh
TOP_OUTPUT ?= build
TARGET ?= pluto

NCORES ?= $(shell nproc)

.PHONY: all hdl linux uboot debian sdimage clean

all: sdimage

hdl:
	$(MAKE) -C hdl

linux:
	$(MAKE) -C linux \
		ARCH=arm CROSS_COMPILE=$(CROSS_COMPILE) \
		zynq_$(TARGET)_defconfig
	$(MAKE) -C linux -j $(NCORES) \
		ARCH=arm CROSS_COMPILE=$(CROSS_COMPILE) \
		zImage uImage UIMAGE_LOADADDR=0x8000

uboot:
	$(MAKE) -C u-boot-xlnx \
		ARCH=arm CROSS_COMPILE=$(CROSS_COMPILE) \
		zynq_$(TARGET)_defconfig
	$(MAKE) -C u-boot-xlnx -j $(NCORES) \
		ARCH=arm CROSS_COMPILE=$(CROSS_COMPILE)

debian:
	$(MAKE) -C debian

sdimage: debian

clean:
	$(MAKE) -C hdl clean || true
	$(MAKE) -C linux clean || true
	$(MAKE) -C u-boot-xlnx clean || true
	$(MAKE) -C debian clean || true
	rm -rf $(TOP_OUTPUT)
