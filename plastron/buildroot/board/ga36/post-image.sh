#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
# The GA36-MB's card, sdcard.img and sdcard-panel2.img in output-ga36/images
# (genimage.cfg says the layout and why the stock boot loader stays): the
# initramfs whose one program is rootswitch, as on the RG35XX SP; for each
# panel the zImage with that panel's device tree after it (the BSP U-Boot
# passes ATAGs, and CONFIG_ARM_APPENDED_DTB takes the tree from there), in
# an Android boot image with the initramfs, which is what the BSP U-Boot
# loads; the first bootstate.txt; genimage; and root B moved to the table's
# fourth entry, as board/zyperos/post-image-slots.sh does on every MBR card.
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
for p in 1 2; do
	dtb=$BINARIES_DIR/sun8i-a33-ga36-panel$p-zyperos.dtb
	[ -f "$dtb" ] || { echo "ga36 post-image: no $(basename "$dtb") from the kernel build" >&2; exit 1; }
	cat "$BINARIES_DIR/zImage" "$dtb" > "$BINARIES_DIR/zImage-panel$p"
	python3 "$BR2_EXTERNAL_PX2_PATH/../scripts/mkbootimg-v0.py" \
		"$BINARIES_DIR/zImage-panel$p" "$BINARIES_DIR/initramfs.cpio.gz" "$BINARIES_DIR/boot-panel$p.img"
done

VERSION=$(sed -n 's/^version //p' "$TARGET_DIR/etc/zyperos/system" 2>/dev/null || true)
printf 'slot=a\ntrial=0\ntry=0\nfell=-\na=%s\nb=-\n' "${VERSION:--}" > "$BINARIES_DIR/bootstate.txt"

support/scripts/genimage.sh -c "$BOARD_DIR/genimage.cfg"

# Root B to partition 4, the games partition the first boot adds staying 3
# (board/px2's etc/init.d/datapart), as post-image-slots.sh does
for img in sdcard.img sdcard-panel2.img; do
	python3 - "$BINARIES_DIR/$img" <<'PY'
import struct, sys
p = sys.argv[1]
with open(p, "r+b") as f:
    mbr = bytearray(f.read(512))
    e = lambda i: 446 + 16 * i
    third, fourth = mbr[e(2):e(2) + 16], mbr[e(3):e(3) + 16]
    if any(fourth) or not any(third):
        sys.exit("ga36 post-image: the image's table is not boot, root A, root B")
    mbr[e(3):e(3) + 16] = third
    mbr[e(2):e(2) + 16] = bytes(16)
    f.seek(0)
    f.write(mbr)
    start, size = struct.unpack("<II", third[8:16])
    print("ga36 post-image: %s: root B is partition 4, sectors %d to %d" % (p, start, start + size))
PY
	# And the boot image where the BSP U-Boot reads it
	dd if="$BINARIES_DIR/$img" bs=512 skip=172032 count=1 2>/dev/null | head -c 8 | grep -q 'ANDROID!' ||
		{ echo "ga36 post-image: $img has no boot image at sector 172032" >&2; exit 1; }
done
