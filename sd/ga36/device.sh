#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-only
# The GA36-MB's part of ZyperOS's card script: sourced by launch.sh
# (sd/zyperos/launch.sh) before anything else, never run. mk/payload.sh puts
# it beside launch.sh as ZyperOS/device.sh.
#
# Its own 32-bit system (plastron's board/ga36): no radio on the board, a
# USB port that is both charger and data, a panel that is not turned, two
# sticks. Its payload carries zyhome alone (src/device/ga36_build.c), and
# nothing built for the Pixel 2's ports.

export USERDATA_PATH=$SDCARD/.userdata/ga36

HAS_PORTS=0        # port scripts are bash, and this image has none
HAS_PORTMASTER=0   # its files are in the Pixel 2's payload only
HAS_PORTKEYS=0     # not in its payload (src/device/ga36_build.c)
HAS_PORT_STILL=0   # a port's loading screen has nothing to hold here
HAS_PORT_TURN=0    # its panel is not turned
HAS_ZYHOME=1       # MENU+START held: zyhome knows its keys (tools/zyhome.c)
HAS_USBDRIVE=0     # Flash Drive: its OTG port as a USB device is untried
HAS_OFF_PENDING=1  # its power-off has the Pixel 2's last step (plastron's lastoff)
# The equalizer over a port's sound sits on the A33 dmix every program mixes
# into (plastron's board/ga36 /etc/asound.conf), and a USB-C DAC on "usb".
EQ_SLAVE=mixed
EQ_SLAVE_USB=usb

# The boot partition, read-only, for what ZyperOS Installer left there for a
# card's first start (launch.sh: your PICO-8)
device_boot_mount() {
	mkdir -p /tmp/zyperos-boot &&
		mount -t vfat -o ro,noatime,nosuid,nodev /dev/mmcblk0p1 /tmp/zyperos-boot 2> /dev/null &&
		BOOT_DIR=/tmp/zyperos-boot
}
device_boot_unmount() { umount /tmp/zyperos-boot 2> /dev/null; }

# No radio on the board and no adapter's firmware in this image: nothing to
# bring up
device_radios() { :; }
