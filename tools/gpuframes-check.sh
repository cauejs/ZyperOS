#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-only
# The systems whose cores need GPU frames (config/systems.cfg's needs lines):
# every handheld on main has GPU frames now (the Brick's turned on in releases
# from 1.1.0), so a card with an NES, a Dreamcast and an N64 game shows all
# three shelves on the Brick's profile and on the Pixel 2's, and the scan
# leaves nothing out. A handheld without GPU frames (the Smart Pro's profile,
# #244) brings the left-out case back here. The card is a scratch
# tree under build-native/gpuframes-card; the launcher scans it for a shot.
#
# Needs the launcher built, which needs SDL2, and skips cleanly without it.
set -u

D=build-native/gpuframes-card
BIN=build-native/zyperos

if ! pkg-config --exists sdl2 SDL2_image SDL2_ttf 2>/dev/null; then
	echo "skipped: no SDL2 here to build the launcher with"
	exit 0
fi
if [ ! -x "$BIN" ]; then
	echo "FAIL no $BIN: make native first" >&2
	exit 1
fi

rm -rf "$D"
mkdir -p "$D/root" "$D/Roms/NES" "$D/Roms/Dreamcast" "$D/Roms/Nintendo 64" "$D/Roms/Saturn" \
	"$D/userdata" "$D/shared" || exit 1
cp config/systems.cfg "$D/root/systems.cfg" || exit 1
: >"$D/Roms/NES/Game.nes" || exit 1
: >"$D/Roms/Dreamcast/Game.chd" || exit 1
: >"$D/Roms/Nintendo 64/Game.z64" || exit 1
: >"$D/Roms/Saturn/Game.chd" || exit 1

# The scan's lines for a shot of the home on device $1
scan() {
	ZYPEROS_HEADLESS=1 SDL_VIDEODRIVER=dummy SDL_RENDER_DRIVER=software \
	ZYPEROS_ROOT="$D/root" ZYPEROS_CARD="$D" ZYPEROS_ROMS="$D/Roms" \
	ZYPEROS_USERDATA="$D/userdata" ZYPEROS_SHARED="$D/shared" ZYPEROS_WEB="$D" \
	ZYPEROS_FONT=res/fonts/menu.ttf "$BIN" --device "$1" --shot "$D/home-$1.png" 2>&1 | grep '^scan: '
}

fails=0
fail() { echo "  FAIL $*"; fails=$((fails + 1)); }

out=$(scan brick)
echo "$out" | grep -q '^scan: 4 of [0-9]* systems have games$' || fail "the Brick: four systems have games"
echo "$out" | grep -q 'GPU frames' && fail "the Brick: no shelf left out for GPU frames (it has them from 1.1.0)"
out=$(scan pixel2)
echo "$out" | grep -q '^scan: 4 of [0-9]* systems have games$' || fail "the Pixel 2: four systems have games"
echo "$out" | grep -q 'GPU frames' && fail "the Pixel 2: no shelf left out for GPU frames"
# The GA36-MB's GPU frames are OpenGL ES 2.0 alone (gpu_frames_gles2): the
# Saturn's one core, YabaSanshiro, draws on ES 3 (systems.cfg's gles line),
# and the N64's ParallelN64 on ES 2. The host's launcher has no
# architecture of a handheld's (cfg_build_arch), so the arch lines, which
# leave the Dreamcast's cores off its 32-bit card, are mk/payload.sh's to
# hold there, not this scan's.
out=$(scan ga36)
echo "$out" | grep -q '^scan: 4 of [0-9]* systems have games$' || fail "the GA36-MB: four systems have games"
echo "$out" | grep -q '^scan: 1 of them need GPU frames' || fail "the GA36-MB: the Saturn's shelf left out, its core ES 3"
[ -s "$D/home-brick.png" ] && [ -s "$D/home-pixel2.png" ] && [ -s "$D/home-ga36.png" ] || fail "the three homes shot"

if [ "$fails" -gt 0 ]; then
	echo "gpuframes: $fails failed"
	exit 1
fi
echo "ok: every GPU-frame shelf on the Brick and the Pixel 2, which both have GPU frames, and on the GA36-MB's OpenGL ES 2.0 all but the Saturn's, whose core is ES 3"
