#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
# The GA36-MB's card from plastron's image and the tester's own stock card
# (board/ga36/genimage.cfg says why its boot loader is the stock one):
#
#   ga36-card.sh STOCK IMAGE OUT
#
# STOCK is a copy of the stock card's first 128 MiB (dd ... bs=1M count=128).
# OUT is IMAGE with the stock card's sectors 1 to 172031 in it: Allwinner's
# boot0 at 8 KiB, its BSP U-Boot and the board's script.bin. Sector 0, the
# partition table, and everything from 172032 on, the boot image and the
# partitions, stay the image's. goodluckOS's Firmware Builder assembles its
# card the same way (CodeZombie/goodluckOS, docs/download.html).
#
# It refuses a STOCK that is not a GA36-MB A33's: boot0's eGON.BT0 at 8 KiB,
# and the script.bin goodluckOS lists for an A33 board at 20340736.
set -eu
STOCK=$1 IMAGE=$2 OUT=$3
END=172032
[ "$(wc -c < "$STOCK" | tr -d ' ')" -ge $((END * 512)) ] ||
	{ echo "ga36-card: $STOCK is shorter than the stock card's first $((END * 512)) bytes" >&2; exit 1; }
dd if="$STOCK" bs=1 skip=8196 count=8 2>/dev/null | grep -q 'eGON.BT0' ||
	{ echo "ga36-card: $STOCK has no Allwinner boot0 (eGON.BT0) at 8 KiB" >&2; exit 1; }
dd if="$IMAGE" bs=512 skip=$END count=1 2>/dev/null | head -c 8 | grep -q 'ANDROID!' ||
	{ echo "ga36-card: $IMAGE has no boot image at sector $END" >&2; exit 1; }
python3 - "$STOCK" <<'PY'
import hashlib, struct, sys
# goodluckOS's KNOWN_HASHES (docs/download.html) for the A33 boards: the
# script.bin, measured to its last section's last entry as goodluckOS does
A33 = {
    "4bdfa6b7deacf59d821063accdd5bf7789c70d240dc695fffa3e16f2e83dba6c": "GA36-MB A33 Rhododendron",
    "f6b72e9705f528c42ca5bef7ee39fddfd9ddc5369d365c17324ca6d9f8770898": "GA36-MB A33 Gecko",
}
with open(sys.argv[1], "rb") as f:
    f.seek(20340736)
    b = f.read(131072)
n = struct.unpack_from("<I", b)[0]
if n > 0x100:
    sys.exit("ga36-card: no script.bin at 20340736")
end = 16 + n * 40
for i in range(n):
    cnt, eo = struct.unpack_from("<ii", b, 16 + i * 40 + 32)
    end = max(end, eo * 4 + cnt * 40)
    for j in range(cnt):
        do, pat = struct.unpack_from("<iI", b, eo * 4 + j * 40 + 32)
        end = max(end, do * 4 + (pat & 0xffff) * 4)
h = hashlib.sha256(b[:end]).hexdigest()
if h not in A33:
    sys.exit("ga36-card: script.bin %s is not a GA36-MB A33 board ZyperOS knows" % h)
print("ga36-card: the stock card is a %s" % A33[h])
PY
cp --sparse=always "$IMAGE" "$OUT"
dd if="$STOCK" of="$OUT" bs=512 skip=1 seek=1 count=$((END - 1)) conv=notrunc 2>/dev/null
echo "ga36-card: $OUT, the stock boot loader in, ready to write to a card at sector 0"
