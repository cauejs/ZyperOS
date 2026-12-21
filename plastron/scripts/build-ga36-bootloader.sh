#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
# The GA36-MB's boot loader (Allwinner A33): mainline U-Boot's SPL and
# U-Boot, as the one file (u-boot-sunxi-with-spl.bin) that genimage writes
# 8 KiB into the card, where the A33's boot ROM looks. U-Boot v2026.04, the
# commit and sha256 the RG35XX SP's pins (scripts/build-rg35xxsp-bootloader.sh),
# from its Sinlinx_SinA33_defconfig with the GA36's DRAM and PMIC settings
# (board/ga36/u-boot/u-boot-ga36.fragment, each value from the stock card),
# and a fixed build clock, so the same sources build the same bytes. The
# A33 is 32-bit: no TF-A.
#
# Output: $DIR/u-boot-sunxi-with-spl.bin, only. `make ga36-bootloader`
# copies it from the volume into board/ga36/bootloader/.
#
# Needs arm-linux-gnueabihf-gcc, Python 3 with its development headers and
# setuptools, and swig 4.3.x (binman's pylibfdt): the brick-boot image has
# them.
set -eu
LC_ALL=C
export LC_ALL

UBOOT_COMMIT=88dc2788777babfd6322fa655df549a019aa1e69
UBOOT_SHA256=c9858cd5fdc0204e72d5c2d4f0e185883fe627a5901f91c165ddecd787899117
UBOOT_EPOCH=1795910400
UBOOT_LOCALVERSION=${UBOOT_LOCALVERSION--plastron}
UBOOT_DEFCONFIG=Sinlinx_SinA33_defconfig

BOARD=${BOARD:-$(CDPATH= cd -- "$(dirname "$0")/../buildroot/board/ga36" && pwd)}
CROSS_COMPILE=${CROSS_COMPILE:-arm-linux-gnueabihf-}
JOBS=${JOBS:-$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 4)}

if [ -d /work ] && [ -w /work ]; then BASE=/work; else BASE=${PLASTRON_BASE:-${TMPDIR:-/tmp}/plastron}; fi
DIR=${BOOTLOADER_DIR:-$BASE/ga36-boot}
SRC_UBOOT=$DIR/u-boot

command -v "$CROSS_COMPILE"gcc >/dev/null 2>&1 || {
	echo "ga36-bootloader: no ${CROSS_COMPILE}gcc" >&2
	exit 1
}
command -v swig >/dev/null 2>&1 || {
	echo "ga36-bootloader: no swig: U-Boot v2026.04's pylibfdt, which binman imports, is generated with it" >&2
	exit 1
}
_swigv=$(swig -version 2>/dev/null |
	sed -n 's/^SWIG Version \([0-9][0-9]*\.[0-9][0-9]*\).*/\1/p' | head -n 1)
case $_swigv in
4.3) ;;
*) echo "ga36-bootloader: swig ${_swigv:-unknown}: only 4.3.x is known to build this tree's pylibfdt (the brick-boot image has it)" >&2; exit 1 ;;
esac

. "$(dirname "$0")/lock.sh"
mkdir -p "$DIR/dl"
plastron_lock "$DIR"
fetch() {
	if [ ! -f "$DIR/dl/$1" ]; then
		wget -q -O "$DIR/dl/$1.part" "$2"
		mv "$DIR/dl/$1.part" "$DIR/dl/$1"
	fi
	if ! _sum=$(echo "$3  $DIR/dl/$1" | sha256sum -c - 2>&1); then
		echo "ga36-bootloader: $DIR/dl/$1 is not $2 (sha256 $3): $(printf '%s' "$_sum" | tr '\n' ' ')" >&2
		exit 1
	fi
}
fetch "u-boot-$UBOOT_COMMIT.tar.gz" \
	"https://github.com/u-boot/u-boot/archive/$UBOOT_COMMIT.tar.gz" "$UBOOT_SHA256"
rm -rf "$SRC_UBOOT"
mkdir -p "$SRC_UBOOT"
tar -C "$SRC_UBOOT" --strip-components=1 -xzf "$DIR/dl/u-boot-$UBOOT_COMMIT.tar.gz"

cd "$SRC_UBOOT"
make -s ARCH=arm CROSS_COMPILE="$CROSS_COMPILE" "$UBOOT_DEFCONFIG"
scripts/kconfig/merge_config.sh -m -O . .config "$BOARD/u-boot/u-boot-ga36.fragment" >/dev/null
make -s ARCH=arm CROSS_COMPILE="$CROSS_COMPILE" olddefconfig
# Each line of the fragment, as olddefconfig left it: a setting Kconfig
# dropped (a dependency not met) would build a loader with another value
grep '^CONFIG_' "$BOARD/u-boot/u-boot-ga36.fragment" | while IFS= read -r want; do
	case $want in
	*=n) grep -qx "# ${want%=n} is not set" .config ;;
	*) grep -qx "$want" .config ;;
	esac || { echo "ga36-bootloader: .config lost $want" >&2; exit 1; }
done
SOURCE_DATE_EPOCH=$UBOOT_EPOCH make -s -j"$JOBS" ARCH=arm \
	CROSS_COMPILE="$CROSS_COMPILE" LOCALVERSION="$UBOOT_LOCALVERSION"
cp u-boot-sunxi-with-spl.bin "$DIR/"
strings u-boot-sunxi-with-spl.bin | grep -m1 "^U-Boot 20"
ls -l "$DIR/u-boot-sunxi-with-spl.bin"
sha256sum "$DIR/u-boot-sunxi-with-spl.bin"
