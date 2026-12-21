#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-only
# The GA36-MB's boot script, run the way U-Boot runs it, as
# tools/rg35xxsp-boot-check.sh runs the RG35XX SP's: the handful of
# commands the script uses stubbed, the slot's files from a made-up card,
# and a boot where the script stops.
#
# What it holds: the prelude reads ga36-boot.txt and picks one of the two
# panels' trees (panel 1 by default, panel 2 when the file says so, panel 1
# for a commented line or a value it does not know); a slot with its files
# boots its zImage (a/Image) with bootz, the initramfs and the tree; a slot
# whose Image is missing falls back to the other slot, whose own root and
# slot go on the kernel's line; a card with neither slot boots nothing and
# says so.
#
#   tools/ga36-boot-check.sh [SCRIPT]
#
# SCRIPT is another copy of the script to run instead (a boot.scr's own text,
# dumped with `tail -c +65`). A command the script gains that this does not
# know makes the run fail loudly, never pass.
set -u
cd "$(dirname "$0")/.."
BOARD=plastron/buildroot/board/ga36
SCRIPT=${1:-$BOARD/boot-slot.cmd}
[ -f "$SCRIPT" ] || { echo "check-ga36-boot: no $SCRIPT" >&2; exit 1; }
SCRIPT=$(cd "$(dirname "$SCRIPT")" && pwd)/$(basename "$SCRIPT")
PRELUDE=$(cd "$BOARD" && pwd)/boot-prelude.cmd
BOOTTXT=$(cd "$BOARD" && pwd)/ga36-boot.txt
[ -f "$PRELUDE" ] || { echo "check-ga36-boot: no $PRELUDE" >&2; exit 1; }

fails=0
ok() { echo "  ok   $1"; }
bad() { echo "  FAIL $1"; fails=$((fails + 1)); }

T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT

stage() {
	d=$1
	shift
	mkdir -p "$d"
	for f in "$@"; do
		mkdir -p "$d/$(dirname "$f")"
		: > "$d/$f"
	done
}

# dry CARD SLOT: the prelude, then the slot script, bootstate's slot in place
dry() {
	(
		cd "$1" || exit 1
		CARD=$(pwd)
		slot=$2
		case $slot in
		a) zy_part=2 ;;
		b) zy_part=4 ;;
		esac
		trial=0
		zy_panel= zy_dtb=
		zy_theme='zytheme=- zyzone=- zylang=- zybright=-'
		# U-Boot v2026.04's sun8i addresses (its env, as built)
		kernel_addr_r=0x42000000 fdt_addr_r=0x43000000 ramdisk_addr_r=0x43400000
		filesize=0
		MEM=$T/mem
		rm -rf "$MEM"
		mkdir -p "$MEM"
		setenv() {
			if [ $# -eq 1 ]; then unset "$1"; return 0; fi
			eval "$1=\$2"
		}
		load() {
			if [ -f "$CARD$4" ]; then
				filesize=$(wc -c < "$CARD$4" | tr -d ' ')
				cp "$CARD$4" "$MEM/$3"
				echo "load $4 ($filesize bytes)"
				return 0
			fi
			echo "load $4: no such file"
			return 1
		}
		env() {
			case $1 in
			import)
				echo "env import -t $3 $4"
				while IFS= read -r line; do
					case $line in
					'' | '#'*) continue ;;
					esac
					case $line in
					*=*) setenv "${line%%=*}" "${line#*=}" ;;
					esac
				done < "$MEM/$3"
				;;
			*) return 1 ;;
			esac
		}
		bootz() {
			echo "bootz $1 $2 $3"
			echo "bootargs $bootargs"
			exit 0
		}
		run() {
			eval "v=\$$1"
			eval "$v"
		}
		if ! grep -q 'ga36-boot.txt' "$SCRIPT"; then
			. "$PRELUDE"
		fi
		. "$SCRIPT"
		echo "no boot"
	)
}

expect() { # LABEL OUTPUT PATTERN...
	what=$1 out=$2
	shift 2
	for p in "$@"; do
		case $out in
		*"$p"*) ;;
		*) bad "$what: no '$p'"; echo "$out" | sed 's/^/       /'; return 1 ;;
		esac
	done
	ok "$what"
}
SLOT_A="a/Image a/initramfs.cpio.gz a/ga36-panel1.dtb a/ga36-panel2.dtb"
SLOT_B="b/Image b/initramfs.cpio.gz b/ga36-panel1.dtb b/ga36-panel2.dtb"

# 1. Slot a whole, the card's own ga36-boot.txt (its line commented): panel 1
D=$T/good
stage "$D" $SLOT_A
cp "$BOOTTXT" "$D/ga36-boot.txt"
out=$(dry "$D" a)
expect "the card's own ga36-boot.txt boots slot a on panel 1" "$out" \
	"load /ga36-boot.txt" "load /a/Image" "load /a/initramfs.cpio.gz" "load /a/ga36-panel1.dtb" \
	"zyperos.root=/dev/mmcblk0p2 zyperos.slot=a zyperos.trial=0" "rdinit=/rdinit" \
	"bootz 0x42000000 0x43400000:" "0x43000000"
case $out in
*"did not boot"* | *"no boot"*) bad "a whole slot a does not fall back" ;;
*) ok "a whole slot a does not fall back" ;;
esac

# 2. No ga36-boot.txt at all: panel 1
D=$T/notxt
stage "$D" $SLOT_A
out=$(dry "$D" a)
expect "a card with no ga36-boot.txt gets panel 1" "$out" \
	"load /ga36-boot.txt: no such file" "load /a/ga36-panel1.dtb" "bootz"

# 3. zy_panel=2: panel 2's tree, never panel 1's
D=$T/p2
stage "$D" $SLOT_A
printf '%s\n' '#zy_panel=1' 'zy_panel=2' > "$D/ga36-boot.txt"
out=$(dry "$D" a)
expect "zy_panel=2 loads panel 2's tree" "$out" "load /a/ga36-panel2.dtb" "bootz"
case $out in
*"load /a/ga36-panel1.dtb"*) bad "zy_panel=2 does not load panel 1's tree" ;;
*) ok "zy_panel=2 does not load panel 1's tree" ;;
esac

# 4. A value it does not know: panel 1
D=$T/unknown
stage "$D" $SLOT_A
printf '%s\n' 'zy_panel=nonsense' > "$D/ga36-boot.txt"
out=$(dry "$D" a)
expect "an unknown zy_panel is panel 1" "$out" "load /a/ga36-panel1.dtb" "bootz"

# 5. Slot a without its kernel, slot b whole: slot b boots, on its own root
D=$T/broken-a
stage "$D" a/initramfs.cpio.gz a/ga36-panel1.dtb $SLOT_B
out=$(dry "$D" a)
expect "a slot a with no Image falls back to slot b" "$out" \
	"load /a/Image: no such file" "boot: slot a did not boot" \
	"load /b/Image" "zyperos.root=/dev/mmcblk0p4 zyperos.slot=b" "bootz"

# 6. Slot b on trial without its kernel: slot a
D=$T/broken-b
stage "$D" $SLOT_A b/initramfs.cpio.gz
out=$(dry "$D" b)
expect "a slot b with no Image falls back to slot a" "$out" \
	"load /b/Image: no such file" "boot: slot b did not boot" \
	"load /a/Image" "zyperos.root=/dev/mmcblk0p2 zyperos.slot=a" "bootz"

# 7. Neither slot: nothing boots, and the script says so
D=$T/broken-both
stage "$D" a/initramfs.cpio.gz b/initramfs.cpio.gz
out=$(dry "$D" a)
expect "a card with neither slot says both failed" "$out" \
	"boot: slot a did not boot" "boot: slot b did not boot" "boot: neither slot booted"
case $out in
*"bootz"*) bad "a card with neither slot boots nothing" ;;
*) ok "a card with neither slot boots nothing" ;;
esac

if [ $fails -gt 0 ]; then
	echo "check-ga36-boot: $fails failed"
	exit 1
fi
echo "check-ga36-boot: all passed"
