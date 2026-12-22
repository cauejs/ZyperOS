#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
# The GA36-MB's card, output-ga36/images/sdcard.img (genimage.cfg says the
# layout): the initramfs whose one program is rootswitch, both panels' trees
# under the names boot-prelude.cmd picks, the boot loader, then the A/B
# card every MBR board makes (board/zyperos/post-image-slots.sh: boot.scr,
# bootstate.txt, genimage, root B to partition 4), as the RG35XX SP's.
set -eu
BOARD_DIR=$(dirname "$0")
export SOURCE_DATE_EPOCH=1791936000

[ -f "$BINARIES_DIR/rdinit" ] || { echo "ga36 post-image: no rdinit (rootswitch) from the build" >&2; exit 1; }
D=$(mktemp -d)
mkdir -p "$D/dev" "$D/sys" "$D/root"
cp "$BINARIES_DIR/rdinit" "$D/rdinit"
find "$D" -exec touch -h -d "@$SOURCE_DATE_EPOCH" {} +
(cd "$D" && find . | LC_ALL=C sort | cpio -o -H newc --reproducible --quiet) |
	gzip -9 -n > "$BINARIES_DIR/initramfs.cpio.gz"
rm -r "$D"

[ -f "$BINARIES_DIR/zImage" ] || { echo "ga36 post-image: no zImage from the kernel build" >&2; exit 1; }
# The kernel as Image, the name boot-slot.cmd loads from a slot and
# scripts/release.sh puts in System Update's system pack (bootz takes the
# zImage under any name)
cp "$BINARIES_DIR/zImage" "$BINARIES_DIR/Image"
for p in 1 2; do
	dtb=$BINARIES_DIR/sun8i-a33-ga36-panel$p-zyperos.dtb
	[ -f "$dtb" ] || { echo "ga36 post-image: no $(basename "$dtb") from the kernel build" >&2; exit 1; }
	cp "$dtb" "$BINARIES_DIR/ga36-panel$p.dtb"
done
cp "$BOARD_DIR/ga36-boot.txt" "$BINARIES_DIR/"
[ -f "$BOARD_DIR/bootloader/u-boot-sunxi-with-spl.bin" ] ||
	{ echo "ga36 post-image: no boot loader: make -C plastron ga36-bootloader first" >&2; exit 1; }
cp "$BOARD_DIR/bootloader/u-boot-sunxi-with-spl.bin" "$BINARIES_DIR/"

sh "$BR2_EXTERNAL_PX2_PATH/board/zyperos/post-image-slots.sh" "$BOARD_DIR" "$BOARD_DIR/boot-slot.cmd" rootfs

fail() { echo "ga36 post-image: $*" >&2; exit 1; }
for f in Image initramfs.cpio.gz ga36-panel1.dtb ga36-panel2.dtb; do
	"$HOST_DIR/bin/mdir" -i "$BINARIES_DIR/boot.vfat" "::a/$f" > /dev/null 2>&1 || fail "boot.vfat has no a/$f"
done
"$HOST_DIR/bin/mdir" -i "$BINARIES_DIR/boot.vfat" "::ga36-boot.txt" > /dev/null 2>&1 || fail "boot.vfat has no ga36-boot.txt"
# The boot ROM's loader where it reads it: the eGON.BT0 header at 8 KiB
dd if="$BINARIES_DIR/sdcard.img" bs=1 skip=8196 count=8 2>/dev/null | grep -q 'eGON.BT0' ||
	fail "sdcard.img has no SPL (eGON.BT0) at 8 KiB"
