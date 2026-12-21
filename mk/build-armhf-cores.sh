#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-only
# Build the libretro cores for a 32-bit card (armhf, Cortex-A7: the
# GA36-MB's Allwinner A33). The cores mk/fetch-vendor.sh and the other
# build scripts put in vendor/ are aarch64; a 32-bit system cannot load one,
# and mk/payload.sh refuses it there. These are the same cores at the same
# commits as THIRD-PARTY-LICENSES.md names, with the same patches of
# ZyperOS's (mk/patches/<core>-*.patch, in name order), built for armhf,
# and the fixes only a build from source needs (mk/patches/armhf/<core>-*.patch:
# a core ZyperOS takes from the buildbot for aarch64 has no stamp to hold
# them to there). Each core's sha256 below covers both.
#
# Each with libretro's own ARMv7 Cortex-A7 target where its Makefile has
# one, classic_armv7_a7 (the hard-float NEON build libretro makes for the
# A7 consoles), else rpi2 (the same CPU flags), else unix with the A7's
# flags. snes9x2010's Makefile links no libm on either unless
# LIBM says so. In the image mk/armhf-cores.Dockerfile makes (Ubuntu 24.04's
# arm-linux-gnueabihf GCC 13), checked for undefined symbols as
# mk/build-small-cores.sh checks its cores, loaded on armhf as Diatom loads
# a core (tools/core-load-check.c, in a linux/arm/v7 container), and then
# held to the sha256 here: the builds repeat byte for byte, so a changed
# toolchain or source cannot slip another binary in. The cores with build
# scripts of their own (mGBA, PICO-8, TIC-80, the DS, ScummVM, J2ME) come
# after the table, each as its aarch64 script builds it.
#
# Of the systems that need GPU frames (config/systems.cfg's needs lines),
# the GA36-MB's Lima gives them on OpenGL ES 2.0 alone: the N64's
# ParallelN64, whose Glide64 is ES 2, is built here. The cores that draw on
# ES 3 (Mupen64Plus-Next, YabaSanshiro) are not, and Flycast 2021 and
# PPSSPP not yet: systems.cfg's gles and arch lines say so, and
# mk/payload.sh leaves them off a card like it.
#
# Usage: mk/build-armhf-cores.sh [work dir] [core...]   (all, when none named)
# Needs docker that runs linux/arm/v7 containers (binfmt/QEMU on another
# host), git and curl.
# The cores go into ZYPEROS_VENDOR's cores/ (vendor-armhf/ beside this
# script when it is not set): plastron's ga36 build takes that folder as
# its vendor.
set -e
ROOT=$(cd "$(dirname "$0")/.." && pwd)
VENDOR=${ZYPEROS_VENDOR:-$ROOT/vendor-armhf}
WORK=${1:-/tmp/zyperos-armhf-cores}
[ $# -gt 0 ] && shift
ONLY=" $* "

# name | repository | commit | folder the Makefile is in | platform |
# core sha256 | make arguments
CORES='
fceumm|libretro/libretro-fceumm|236ccdfc911e84c60fea6b9d0699c2d440a8de14|.|classic_armv7_a7|08a6de26a67d46fa12ed7eaefb79b485940a6bbf34b3f356f7f728fc1ac47eca|-f Makefile.libretro
mednafen_pce_fast|libretro/beetle-pce-fast-libretro|bebe2b13a840fbfd45cb501f5cd0efe01bdb1735|.|classic_armv7_a7|9ecce09ad232423df2f31474756965a7a94a5aaab1f959af41957e0c6910f92d|
mednafen_ngp|libretro/beetle-ngp-libretro|a50d5ac288a81f2104ddf43195a4efdd15c72227|.|classic_armv7_a7|af11cd73eb98186b783cfa66e17869da374d1e3582b56f2265b342f6fa28d507|
pcsx_rearmed|libretro/pcsx_rearmed|7b0e8f8fadfbce3d170d195b9d9eecaabfa08c8e|.|classic_armv7_a7|0ccd3c12f13b4952d712bda61e335b3aa184d393877be33d1d3da605affb6e68|-f Makefile.libretro
snes9x2010|libretro/snes9x2010|fe690dd321fa5a46b5234a2bde089d2518c62b0e|.|unix|be2fdf8ce6bfac96413cf73976a324e25bbd8fd90b45de6bfd0f1a661155164d|LIBM=-lm
snes9x|libretro/snes9x|204ea1c0b851f960cbf223075eb1c25641cb483c|libretro|classic_armv7_a7|d49e9e98a8d83c9fadbe231ca1b4eb2b68e9660500d2c4eae1869975f20f42da|
mednafen_supergrafx|libretro/beetle-supergrafx-libretro|9c11dcd213a79d57d2c86313971631af801f2cdc|.|classic_armv7_a7|c1a23c5aacf3ffe5f8cc8638e54193fa9ac283b5ec7abbd0eb98eb377e706eec|
gpsp|libretro/gpsp|5819380c2ffb0900219d700a382ee68c464ebb99|.|classic_armv7_a7|d219bf18b8604410261ef7084d0315fa8023cac3a2bab6a9a438ca89f6d305f0|
genesis_plus_gx|libretro/Genesis-Plus-GX|b9c2316441978d4015ba30e9a95d9b0e6f8ee981|.|unix|975e47930f4b63fb14bcb8e1bfafcb29b9f777321d1281bb38f3cbb62b4bdc55|-f Makefile.libretro
stella2014|libretro/stella2014-libretro|7d1361e407e63f29e52892655069e5fb4096e691|.|classic_armv7_a7|b6be06cc5c790b4329eba0ce5d3241a8cdca2459ad6c6da891adc82ec9f09c39|
prosystem|libretro/prosystem-libretro|8a88014287c7a01cd568067e5a557d0a2b2a051f|.|classic_armv7_a7|63e6c2a25ee846fc02ad38003e4ed8a318bbcbfb494aaa4745dce57222c71f1b|
gw|libretro/gw-libretro|dddc9d553f7503f17c3dfd1906bc94c07eff8515|.|classic_armv7_a7|828935465f06278ef18fa9fbd2ae8b6b6aaff366a5f42bd22f3b9f29fede9542|-f Makefile.libretro
fbneo|libretro/FBNeo|da14132bab6683980b1ad7e4d0d6fd47bf06dce7|src/burner/libretro|classic_armv7_a7|024bb020f27364b5ade7bc1bb6f4d5035dc925044808123bccd3d308c4d56c5e|
picodrive|libretro/picodrive|1890c2932234c9d30f4cd3851d02228baae8f09e|.|classic_armv7_a7|37b458bdbe427cf0f0b0b7df7209dae88f003541198b32177ad16cf232516ea1|-f Makefile.libretro GIT_REVISION=-1890c29
neocd|libretro/neocd_libretro|b1e04c738cb48a1dae0574b8877f6a116d270ca1|.|unix|45a0d708693df2864099b84b776512f643749d2c7a862f4c66755633b186e191|
a5200|libretro/a5200|40c6f2f1ad4a3145b328d5baaf010fae6c7e752b|.|classic_armv7_a7|49616ffd2f29f12a77d50b940018df5ff0ee6494336054ee8a9df5fdab7f21f2|
handy|libretro/libretro-handy|bc55d462f0b2d6b073ea93dc552ebd73cec60fd1|.|classic_armv7_a7|6c74874973e134796497147763b122e5ee864d43b7fc75ff9d6327f48512f037|
mednafen_wswan|libretro/beetle-wswan-libretro|4b01295838ea89e3f1355bbe4cb5cf98aa6108cd|.|rpi2|45294c8ea5bc64e1c7402e2fce9b80ed304b31896f4f7d2e68cd0a5ffacdeab3|
pokemini|libretro/PokeMini|132111b76343559860532a1ccc094f93f1ed5650|.|unix|123ea104cbe56ebad3c4005e37439453283d2cf47c8aa870d3f868530cb1d8cf|
bluemsx|libretro/blueMSX-libretro|e3086eb5d36d77fa11704cf53dc176686e70127d|.|classic_armv7_a7|a771d3ada514de0b5709ccba1bab54f397f096f4eb9d82adc8d8d865a444e953|-f Makefile.libretro
opera|libretro/opera-libretro|370d9a25c030bb9de4aade371b31045691c40a95|.|classic_armv7_a7|207f560283b54d49e018e572cb4cf9a94d68e8b58702979dab0ee7b6ed1e43c6|
mame2003_plus|libretro/mame2003-plus-libretro|91f2f15e15b49e6e161a26933b89c60d9d72d47f|.|classic_armv7_a7|402a26482dba82045fb625a2ded8b2fe96dea762012e9212ab52832a3cda8646|
mednafen_vb|libretro/beetle-vb-libretro|d5ae54c8e23b573a3b34e888b2d48a588027e92c|.|classic_armv7_a7|3f06107fc19ff38679f5fc8fa12447f477bd0fdcd7ceca51c7611d7246dae06e|HAVE_OPENGL=0 HAVE_GLES=0
vecx|libretro/libretro-vecx|dccff5402a16d1ea7c112095a8e42632bf149506|.|classic_armv7_a7|31db1d007362f1167d5332a23b60d3ca9f5094a598eda7f8af9340c86ab18d18|HAS_GPU=0 -f Makefile.libretro
gearcoleco|drhelius/Gearcoleco|063fa52151581b356f466905c74a79f9df8d19d7|platforms/libretro|classic_armv7_a7|d6ef9b7833b7f0c66bf87d62239586833a3b58739b9cfa43a6d1e673217036e6|
gambatte|libretro/gambatte-libretro|77f2567d718b8973d02caa2daa8dce4953faf811|.|unix|296349fa644cd32e96c997f1e2c3b9a016d9674d3ea3ea7168ee10b2d9452504|
prboom|libretro/libretro-prboom|4849268e7342494193f2bbf2d0128a751cf58da7|.|classic_armv7_a7|a0263b5eb7ca6b1554cacbe13994c5c012dc163d9dce8cd1cf86d41f70a06bef|
'

# The cross compiler's image is linux/amd64 on every host (an Apple
# silicon Mac runs it through Rosetta or QEMU), as mk/build-dsperate.sh's
# is: Ubuntu's cross GCC for amd64 is the one the sha256s here were made
# with, and another host's build of it need not make the same bytes
XPLAT=linux/amd64
# sha256 FILE: its sha256, with sha256sum or macOS's shasum
sha256() {
	if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1"; else shasum -a 256 "$1"; fi | cut -d' ' -f1
}
command -v docker >/dev/null || { echo "need docker" >&2; exit 1; }
command -v git    >/dev/null || { echo "need git" >&2; exit 1; }
command -v curl   >/dev/null || { echo "need curl" >&2; exit 1; }
command -v unzip  >/dev/null || { echo "need unzip" >&2; exit 1; }
docker build --platform $XPLAT -q -f "$ROOT/mk/armhf-cores.Dockerfile" -t zyperos-armhf-cores "$ROOT/mk" >/dev/null
mkdir -p "$WORK" "$VENDOR/cores"

# want NAME: NAME is to be built (every core when none were named)
want() {
	[ "$ONLY" = "  " ] && return 0
	case $ONLY in *" $1 "*) return 0 ;; esac
	return 1
}

# finish NAME SO SHA256 WHAT [PATCHED]: SO against the sha256 pinned here
# ("-": none yet), then into place, stamped when patches of ours are in it
finish() {
	got=$(sha256 "$2")
	if [ "$3" != - ] && [ "$got" != "$3" ]; then
		echo "!! $1 sha256 $got, expected $3" >&2
		echo "  The toolchain image or the source changed. Verify the core, then" >&2
		echo "  update its sha256 here." >&2
		exit 1
	fi
	# Loaded as Diatom loads it, on armhf (tools/core-load-check.c)
	cp "$2" "$WORK/load/core.so"
	docker run --rm --platform linux/arm/v7 -v "$WORK/load:/w:ro" "${LOAD_IMAGE:-$BASE}" /w/core-load-check /w/core.so ||
		{ echo "!! $1 does not load on armhf" >&2; exit 1; }
	cp "$2" "$VENDOR/cores/$1_libretro.so.part"
	mv "$VENDOR/cores/$1_libretro.so.part" "$VENDOR/cores/$1_libretro.so"
	echo "  built  $1 ($4) $got"
	if [ -n "$5" ]; then sh "$ROOT/mk/core-stamp.sh" write "$1" "$VENDOR"; fi
}

# The checks every core here passes, in the image, on the stripped file
# FILE under /src: a 32-bit ARM library, no unversioned undefined symbol
# (one that cannot resolve at dlopen: with GLES=1, OpenGL ES's gl functions
# from the libGLESv2 the core names aside, and with EGL=1 EGL's egl ones
# from its libEGL), no desktop OpenGL, and no executable
# stack. The card's glibc (2.42, plastron's) refuses at dlopen a library
# whose GNU_STACK is RWE ("cannot enable executable stack as shared object
# requires", glibc 2.41's change), while the load check's Ubuntu 24.04
# (glibc 2.39) still loads it: FBNeo and PicoDrive passed that check and
# then would not load on the GA36-MB (a Neo Geo game, 2026-12-20).
CHECK='X=arm-linux-gnueabihf-
[ "$(${X}readelf -h "$1" | sed -n "s/ *Machine: *//p")" = ARM ] \
  || { echo "!! $1 is not a 32-bit ARM library" >&2; exit 1; }
GL=" gl[A-Z]"; [ "${EGL:-}" = 1 ] && GL=" e\\{0,1\\}gl[A-Z]"; [ "${GLES:-}" = 1 ] || GL="^$"
[ "$(${X}nm -D -u "$1" | grep -v " w " | grep -v "@" | grep -vc "$GL")" = 0 ] \
  || { ${X}nm -D -u "$1" | grep -v " w " | grep -v "@" | grep -v "$GL" >&2;
       echo "!! undefined symbols in $1 - it will not dlopen" >&2; exit 1; }
! ${X}readelf -d "$1" | grep -q "libGL\." \
  || { echo "!! $1 links libGL" >&2; exit 1; }
! ${X}readelf -lW "$1" | grep "GNU_STACK" | grep -q "RWE" \
  || { echo "!! $1 asks for an executable stack - glibc 2.41 and later will not dlopen it" >&2; exit 1; }'

# The load check, built once, run in the Ubuntu both images start from, as a
# linux/arm/v7 container
BASE=ubuntu:24.04@sha256:b70dd3c4c01054b2d52f59986b17a9b070612a0a8eee1bc8a8dde885bd120e18
mkdir -p "$WORK/load"
docker run --rm --platform $XPLAT -v "$ROOT:/r:ro" -v "$WORK/load:/out" zyperos-armhf-cores \
	arm-linux-gnueabihf-gcc -std=gnu11 -O1 -Wall -Wextra -Werror -I/r/diatom/src \
	-o /out/core-load-check /r/tools/core-load-check.c -ldl

echo "$CORES" | while IFS='|' read -r name repo pin dir platform sha args; do
	[ -n "$name" ] || continue
	want "$name" || continue
	src="$WORK/$name"
	# The pinned commit, by its full hash: git checks every object against it
	rm -rf "$src"
	git clone -q --filter=blob:none "https://github.com/$repo.git" "$src"
	git -C "$src" -c advice.detachedHead=false checkout -q "$pin"
	git -C "$src" submodule update -q --init --recursive
	patched=
	for p in "$ROOT/mk/patches/$name-"*.patch; do
		[ -f "$p" ] || continue
		patch -s -p1 -d "$src" < "$p"
		patched=1
	done
	for p in "$ROOT/mk/patches/armhf/$name-"*.patch; do
		[ -f "$p" ] || continue
		patch -s -p1 -d "$src" < "$p"
	done

	# The commit as the core's version, as the buildbot's builds have it:
	# the image has no git for the Makefiles to ask
	args="GIT_VERSION=$(echo "$pin" | cut -c1-7) $args"
	# The commit's date as the build's, as fake08's below: a core that
	# prints __DATE__ and __TIME__ (PCSX ReARMed's "Build time") would
	# otherwise change at every build and never meet its sha256
	docker run --rm --platform $XPLAT -v "$src:/src" -w "/src/$dir" -e NAME="$name" -e P="$platform" -e ARGS="$args" -e CHECK="$CHECK" \
		-e SOURCE_DATE_EPOCH="$(git -C "$src" log -1 --format=%ct)" \
		zyperos-armhf-cores bash -c '
set -e
X=arm-linux-gnueabihf-
A7="-marm -mcpu=cortex-a7 -mfpu=neon-vfpv4 -mfloat-abi=hard"
# PicoDrive generates its 68000 core (Cyclone) with a program it builds
# and runs here: the host compiler for that one, as cpu/cyclone expects
if [ "$NAME" = picodrive ]; then
	make -C /src/cpu/cyclone CONFIG_FILE=../cyclone_config.h CC=gcc CXX=g++ >/dev/null
fi
# Their hand-written ARM assembly (Cyclone and DrZ80, the 68000 and Z80
# cores; PicoDrive'"'"'s drawing and memory code) has no .note.GNU-stack, so
# the linker marks the whole library as needing an executable stack, which
# it never uses. The assembler says what the note would: no executable
# stack (both build their .s and .S files with $(CC))
AS_STACK=
case $NAME in fbneo|picodrive) AS_STACK=-Wa,--noexecstack ;; esac
if [ "$P" = unix ]; then
	make -j"$(nproc)" platform=unix CC="${X}gcc $A7" CXX="${X}g++ $A7" AR=${X}ar $ARGS >/dev/null
else
	make -j"$(nproc)" platform=$P CC="${X}gcc${AS_STACK:+ $AS_STACK}" CXX=${X}g++ AR=${X}ar $ARGS >/dev/null
fi
SO=$(find . -maxdepth 2 -name "${NAME}_libretro.so" | head -1)
${X}strip --strip-unneeded "$SO"
sh -ec "$CHECK" check "$SO"
cp "$SO" /src/.armhf.so
'
	finish "$name" "$src/.armhf.so" "$sha" "$(echo "$pin" | cut -c1-7)" "$patched"
done

# The cores with builds of their own, each as its aarch64 build script does
# it (the same commits, patches and options), cross-compiled here.
A7="-marm -mcpu=cortex-a7 -mfpu=neon-vfpv4 -mfloat-abi=hard"

# clone DIR REPO COMMIT: the commit, checked out by its full hash, clean
clone() {
	[ -d "$1/.git" ] || git clone -q --filter=blob:none "https://github.com/$2.git" "$1"
	git -C "$1" cat-file -e "$3^{commit}" 2>/dev/null || git -C "$1" fetch -q origin "$3"
	git -C "$1" -c advice.detachedHead=false checkout -q -f "$3"
	git -C "$1" clean -q -dffx
	[ "$(git -C "$1" rev-parse HEAD)" = "$3" ] || { echo "!! $1 is not at $3" >&2; exit 1; }
}

# The CMake toolchain for the A7, for the cores built with CMake
TC=$WORK/armhf-a7.cmake
cat > "$TC" <<EOF
set(CMAKE_SYSTEM_NAME Linux)
set(CMAKE_SYSTEM_PROCESSOR arm)
set(CMAKE_C_COMPILER arm-linux-gnueabihf-gcc)
set(CMAKE_CXX_COMPILER arm-linux-gnueabihf-g++)
set(CMAKE_C_FLAGS_INIT "$A7")
set(CMAKE_CXX_FLAGS_INIT "$A7")
set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)
EOF

# mGBA: mk/build-mgba-bridge.sh's commit and its three upstream fixes.
# -U_TIME_BITS: Ubuntu's armhf GCC defines _TIME_BITS=64 by itself, and
# mGBA's zlib sets _FILE_OFFSET_BITS only where it wants it; glibc refuses
# the one without the other. Undefined, both stay as glibc's defaults.
if want mgba; then
	src="$WORK/mgba"
	clone "$src" libretro/mgba e31759b24e7a4e3899285ff720d7b573ac328ae7
	FIXES="543a197582c30364584d773a974d7f991892fa43:src/gb/mbc.c
685023e05d90d87050fb357f46f7bd2d907083f5:src/gba/audio.c
8485192285a42e8c4d68c0d372ef9c1b6008d80a:src/core/interface.c"
	git -C "$src" remote get-url up >/dev/null 2>&1 ||
		git -C "$src" remote add up https://github.com/mgba-emu/mgba.git
	for fix in $FIXES; do
		git -C "$src" fetch -q --depth 2 up "${fix%%:*}"
		git -C "$src" show "${fix%%:*}" -- "${fix#*:}" | git -C "$src" apply
	done
	perl -pi -e 's/^project\(mGBA\)$/project(mGBA C)/' "$src/CMakeLists.txt"
	grep -q '^project(mGBA C)$' "$src/CMakeLists.txt"
	docker run --rm --platform $XPLAT -v "$src:/src" -v "$TC:/tc.cmake:ro" -e CHECK="$CHECK" zyperos-armhf-cores bash -c '
set -e
cmake -S /src -B /src/bl -DCMAKE_TOOLCHAIN_FILE=/tc.cmake -DBUILD_LIBRETRO=ON -DSKIP_LIBRARY=ON \
  -DCMAKE_BUILD_TYPE=Release -DCMAKE_C_FLAGS="-U_TIME_BITS -D_FORTIFY_SOURCE=2 -fstack-protector-strong -O2" \
  -DCMAKE_DISABLE_FIND_PACKAGE_ZLIB=ON -DZLIB_LIBRARIES=zlibstatic \
  -DUSE_FFMPEG=OFF -DUSE_PNG=OFF -DUSE_LIBZIP=OFF -DUSE_SQLITE3=OFF \
  -DUSE_ELF=OFF -DUSE_EPOXY=OFF -DUSE_DISCORD_RPC=OFF -DUSE_LZMA=OFF \
  -DBUILD_QT=OFF -DBUILD_SDL=OFF >/dev/null
cmake --build /src/bl -j$(nproc) >/dev/null
so=/src/bl/mgba_libretro.so
arm-linux-gnueabihf-strip --strip-unneeded $so
sh -ec "$CHECK" check $so
[ "$(arm-linux-gnueabihf-nm -D -u $so | grep -c crc32)" = 0 ] \
  || { echo "!! undefined crc32 - zlib did not link" >&2; exit 1; }
[ "$(arm-linux-gnueabihf-nm -D -u $so | grep -cE "__stack_chk|_chk@")" -ge 9 ] \
  || { echo "!! not hardened - the official build has 9 such symbols" >&2; exit 1; }
'
	finish mgba "$src/bl/mgba_libretro.so" 9dc28355cf39ab8c8d5eef6a49663e202e25c084ec9b2f032443f65ad4307dda "e31759b + 3 fixes"
fi

# PICO-8 (fake08): mk/build-fake08.sh's commit and four patches, hardened
# as it is
if want fake08; then
	src="$WORK/fake08"
	clone "$src" jtothebell/fake-08 814991a2571ad3970e386cef48f3b148aa1c27b9
	git -C "$src" submodule update -q --init --recursive
	for p in "$ROOT/mk/patches/fake08-"*.patch; do git -C "$src" apply "$p"; done
	H="-D_FORTIFY_SOURCE=2 -fstack-protector-strong"
	docker run --rm --platform $XPLAT -v "$src:/src" -w /src/platform/libretro -e CHECK="$CHECK" \
		-e SOURCE_DATE_EPOCH="$(git -C "$src" log -1 --format=%ct)" -e CFLAGS="$H" -e CXXFLAGS="$H" \
		-e A7="$A7" zyperos-armhf-cores bash -c '
set -e
X=arm-linux-gnueabihf-
make platform=unix -j$(nproc) CC="${X}gcc $A7" CXX="${X}g++ $A7" AR=${X}ar >/dev/null
so=fake08_libretro.so
${X}strip --strip-unneeded $so
sh -ec "$CHECK" check $so
# Hardened: the stack protector and _FORTIFY_SOURCE calls both (8 such
# symbols in this build on armhf; mk/build-fake08.sh counts 9 on aarch64)
${X}objdump -T $so | grep -q " __stack_chk_fail$" && ${X}objdump -T $so | grep -qE " __[a-z]+_chk$" \
  || { echo "!! not hardened" >&2; exit 1; }
'
	finish fake08 "$src/platform/libretro/fake08_libretro.so" 3d2ffe404ac3478585b9e80562b838aba0ac33a9570d2fd7cc47bd2923fdb785 814991a 1
fi

# TIC-80: mk/build-tic80.sh's v1.4.1, submodules, patch and options
if want tic80; then
	src="$WORK/TIC-80"
	clone "$src" nesbox/TIC-80 b3dbd597eecfe6742f64001c2fe5ba6c1afe55d9
	git -C "$src" submodule update -q --init --force --depth 1 --recursive -- \
		vendor/argparse vendor/blip-buf vendor/clay vendor/giflib vendor/janet \
		vendor/jsmn vendor/libpng vendor/lpeg vendor/lua vendor/moonscript vendor/naett \
		vendor/pocketpy vendor/quickjs vendor/squirrel vendor/wasm3 vendor/wren \
		vendor/yuescript vendor/zip vendor/zlib
	git -C "$src" apply "$ROOT/mk/patches/tic80-no-state.patch"
	docker run --rm --platform $XPLAT -v "$src:/src" -v "$TC:/tc.cmake:ro" -e CHECK="$CHECK" \
		-e SOURCE_DATE_EPOCH=1793124592 zyperos-armhf-cores bash -c '
set -e
mkdir -p /tmp/b && cd /tmp/b
cmake /src -DCMAKE_TOOLCHAIN_FILE=/tc.cmake -DCMAKE_BUILD_TYPE=Release -DBUILD_LIBRETRO=ON \
	-DBUILD_PLAYER=OFF -DBUILD_SDL=OFF -DBUILD_SDLGPU=OFF -DBUILD_SOKOL=OFF \
	-DBUILD_EDITORS=OFF -DBUILD_SURF=OFF -DBUILD_TOOLS=OFF -DBUILD_PRO=OFF \
	-DBUILD_DEMO_CARTS=OFF -DBUILD_STATIC=ON -DBUILD_TOUCH_INPUT=OFF \
	-DBUILD_WITH_ALL=ON -DBUILD_WITH_RUBY=OFF -DBUILD_WITH_FORTH=OFF \
	-DBUILD_WITH_GRAVITY=OFF -DBUILD_WITH_MINISCRIPT=OFF -DBUILD_WITH_ZLIB=ON \
	> cmake.log 2>&1 || { tail -30 cmake.log >&2; exit 1; }
make -j$(nproc) tic80_libretro > make.log 2>&1 ||
	{ grep -E -B2 -A6 "error:|Error [0-9]|undefined reference" make.log | head -60 >&2; exit 1; }
so=bin/tic80_libretro.so
arm-linux-gnueabihf-strip --strip-unneeded $so
sh -ec "$CHECK" check $so
cp $so /src/tic80_libretro.so
'
	finish tic80 "$src/tic80_libretro.so" d861265bcdb2aa4a2dac773b95e290af45b06f05dd91ef725a8a454b5ae19d48 v1.4.1 1
fi

# Nintendo DS (DSperate): mk/build-dsperate.sh's wrapper, DSperate v3.4.1
# and its eight patches, with DSperate's own toolchain for this target
# (cmake/arm-linux-gnueabihf.cmake: its ARMv7 recompiler and NEON kernels).
# No PGO: DSperate's committed profile is aarch64's.
if want dsperate; then
	src="$WORK/dsperate-lr"
	clone "$src" thwonp/dsperate-lr 27b9d76fb4c900d29f9629806f316527b5da90c2
	git -C "$src" submodule -q update --init --force
	git -C "$src/DSperate" cat-file -e "ecb27c96a80dd2c4bf31a0316f9eef9354d73e04^{commit}" 2>/dev/null ||
		git -C "$src/DSperate" fetch -q origin "refs/tags/v3.4.1:refs/tags/v3.4.1"
	git -C "$src/DSperate" -c advice.detachedHead=false checkout -q -f ecb27c96a80dd2c4bf31a0316f9eef9354d73e04
	git -C "$src/DSperate" clean -q -dffx
	# In mk/build-dsperate.sh's order, which is not the names': each builds on
	# the one before
	for p in $(sed -n 's|^git -C "$SRC" apply "$ROOT/\(mk/patches/dsperate-lr-.*\.patch\)"$|\1|p' "$ROOT/mk/build-dsperate.sh"); do
		git -C "$src" apply "$ROOT/$p"
	done
	# The wrapper's fixes to DSperate (its build.sh applies them there)
	for p in "$src"/patches/*.patch; do git -C "$src/DSperate" apply "$p"; done
	docker run --rm --platform $XPLAT -v "$src:/w" -e CHECK="$CHECK" zyperos-armhf-cores bash -c '
set -e
O=/w/build-armhf; rm -rf $O; mkdir -p $O
T=/w/DSperate/cmake/arm-linux-gnueabihf.cmake
cmake -S /w/DSperate -B $O/dsperate -G Ninja -DCMAKE_TOOLCHAIN_FILE=$T \
  -DCMAKE_BUILD_TYPE=RelWithDebInfo -DCMAKE_PROJECT_INCLUDE=/w/cmake/dsperate-pic.cmake \
  -DDSPERATE_PGO=OFF -DDSPERATE_TUNE=-mcpu=cortex-a7 \
  -DDSPERATE_TESTS=OFF -DDSPERATE_HEADLESS=OFF -DDSPERATE_SDL=OFF \
  -DDSPERATE_CHEEVOS=OFF -DDSPERATE_NET=OFF > $O/c1.log
cmake --build $O/dsperate --target dsperate_core > $O/b1.log 2>&1 || { tail -30 $O/b1.log >&2; exit 1; }
cmake -S /w -B $O/lr -G Ninja -DCMAKE_TOOLCHAIN_FILE=$T \
  -DCMAKE_BUILD_TYPE=RelWithDebInfo -DDSPERATE_BUILD=$O/dsperate > $O/c2.log
cmake --build $O/lr > $O/b2.log 2>&1 || { tail -30 $O/b2.log >&2; exit 1; }
arm-linux-gnueabihf-strip --strip-unneeded -o $O/dsperate_libretro.so $O/lr/dsperate_libretro.so
sh -ec "$CHECK" check $O/dsperate_libretro.so
'
	finish dsperate "$src/build-armhf/dsperate_libretro.so" 01a93f52f821d55e4ed8e5ceb758e1b1a5dc7529f7e8ea41e6b3548bd938b1ec "dsperate-lr 27b9d76, DSperate v3.4.1" 1
fi

# ScummVM: mk/build-scummvm.sh's v2026.4.0 and its backend's pins of
# libretro-deps and libretro-common, with mk/patches/armhf/libco-armeabi-vfp.patch
# over that libretro-common's libco (the 32-bit co_switch that keeps
# d8-d15), and its data files (engine data, the GUI theme), which are the
# same on every architecture: checked against mk/build-scummvm.sh's DATA_SHA.
if want scummvm; then
	src="$WORK/scummvm"
	clone "$src" scummvm/scummvm 7d2709da5136866589f7602f5f5a7b17de03420e
	deps="$src/backends/platform/libretro/deps"
	clone "$deps/libretro-deps" libretro/libretro-deps bab7d258c451c0e7cba4b6a79f1b062c13efff38
	clone "$deps/libretro-common" libretro/libretro-common 879c8d507b0b52e77e27d759239c2b5df1e26dfd
	patch -s -p1 -d "$deps/libretro-common" < "$ROOT/mk/patches/armhf/libco-armeabi-vfp.patch"
	# The libco it is built with keeps d8-d15 across co_switch, run on armhf
	# (tools/libco-armhf-check.c; 879c8d5's own file loses all eight)
	docker run --rm --platform $XPLAT -v "$ROOT:/r:ro" -v "$deps/libretro-common:/lc:ro" -v "$WORK/load:/out" \
		zyperos-armhf-cores arm-linux-gnueabihf-gcc -O2 $A7 -I/lc/include \
		-o /out/libco-armhf-check /r/tools/libco-armhf-check.c /lc/libco/armeabi.c
	docker run --rm --platform linux/arm/v7 -v "$WORK/load:/w:ro" "$BASE" /w/libco-armhf-check ||
		{ echo "!! scummvm's libco loses d8-d15 across co_switch" >&2; exit 1; }
	rm -rf "$WORK/scummvm-out"; mkdir -p "$WORK/scummvm-out"
	docker run --rm --platform $XPLAT -v "$src:/src-ro:ro" -v "$WORK/scummvm-out:/out" -e CHECK="$CHECK" -e A7="$A7" \
		zyperos-armhf-cores bash -c '
set -e
# Copied, as mk/build-scummvm.sh does: configure_engines.sh edits in place
cp -a /src-ro /src
cd /src/backends/platform/libretro
X=arm-linux-gnueabihf-
ARGS="platform=unix FORCE_OPENGLNONE=1 DEPS_SUBMODULES="
make -j$(nproc) $ARGS CC="${X}gcc $A7" CXX="${X}g++ $A7" LD="${X}g++ $A7" \
  AR="${X}ar cru" RANLIB=${X}ranlib > build.log 2>&1 || { tail -40 build.log >&2; exit 1; }
make $ARGS CC="${X}gcc $A7" CXX="${X}g++ $A7" datafiles > data.log 2>&1 || { tail -20 data.log >&2; exit 1; }
so=scummvm_libretro.so
${X}strip --strip-unneeded $so
sh -ec "$CHECK" check $so
cp $so scummvm.zip /out/
'
	rm -rf "$WORK/scummvm-data"; mkdir -p "$WORK/scummvm-data"
	( cd "$WORK/scummvm-data" && unzip -q "$WORK/scummvm-out/scummvm.zip" )
	want_data=$(sed -n 's/^DATA_SHA=//p' "$ROOT/mk/build-scummvm.sh")
	got_data=$(cd "$WORK/scummvm-data/scummvm" && find . -type f | LC_ALL=C sort |
		while IFS= read -r f; do printf '%s  %s\n' "$(sha256 "$f")" "$f"; done > "$WORK/tree.sums"; sha256 "$WORK/tree.sums")
	[ "$got_data" = "$want_data" ] ||
		{ echo "!! scummvm data sha256 $got_data, expected $want_data" >&2; exit 1; }
	finish scummvm "$WORK/scummvm-out/scummvm_libretro.so" f35ff527ee4890f3057ed208cfe5949fbc3910457c8a7539e8cf6c94ace506a4 v2026.4.0 1
	rm -rf "$VENDOR/scummvm"
	mv "$WORK/scummvm-data/scummvm" "$VENDOR/scummvm"
	echo 7d2709da5136866589f7602f5f5a7b17de03420e > "$VENDOR/scummvm/.pin"
fi

# The Dreamcast's default core, flycast2021, also NAOMI's and Atomiswave's,
# with OpenGL ES 2 (its HAVE_OPENGLES2): mk/build-flycast2021.sh's source,
# ROCKNIX's pin of metallic77's fork, and its four patches, on the fork's
# own Cortex-A7 target for Mesa, platform=rpi2-mesa (the ARM dynarec,
# NEON, hard float, single-precision floats, LOW_END, ES through
# libGLESv2), with HAVE_OPENMP=0 as there. Not its classic_armv7_a7: that
# compiles with -flto=4 -fwhole-program and links without -flto, as
# ParallelN64's does (below). In ARM mode (-marm, which the fork's other
# 32-bit ARM targets give and rpi2 leaves to the compiler): Ubuntu's armhf
# gcc makes Thumb-2, whose calls from the SH4 dynarec's driver.cpp to
# ngen_arm.S and the block manager did not reach ("relocation truncated
# to fit: R_ARM_THM_CALL", 2026-12-21). Its ngen_arm.S has no
# .note.GNU-stack: --noexecstack, as FBNeo and PicoDrive above.
if want flycast2021; then
	pin=603814c9f73b773c455d9a497f389d2f93a257fd
	tar_sha=$(sed -n 's/^TAR_SHA=\([0-9a-f]\{64\}\).*/\1/p' "$ROOT/mk/build-flycast2021.sh")
	[ "$(sed -n 's/^PIN=\([0-9a-f]*\).*/\1/p' "$ROOT/mk/build-flycast2021.sh")" = "$pin" ] ||
		{ echo "!! mk/build-flycast2021.sh pins another flycast2021: build that one here too" >&2; exit 1; }
	src="$WORK/flycast2021"
	mkdir -p "$src"
	tar="$src/flycast-$pin.tar.gz"
	[ -f "$tar" ] || curl -sSfL -o "$tar" "https://github.com/metallic77/flycast/archive/$pin.tar.gz"
	[ "$(sha256 "$tar")" = "$tar_sha" ] || { echo "!! flycast2021 source sha256 $(sha256 "$tar"), expected $tar_sha" >&2; exit 1; }
	rm -rf "$src/flycast-$pin"
	tar -xzf "$tar" -C "$src"
	tree="$src/flycast-$pin"
	for p in postprocess-render disk-paths vmem-fd disc-swap; do
		patch -s -d "$tree" -p1 < "$ROOT/mk/patches/flycast2021-$p.patch"
	done
	docker build --platform $XPLAT -q --target build -f "$ROOT/mk/armhf-gles.Dockerfile" -t zyperos-armhf-gles "$ROOT/mk" >/dev/null
	docker build --platform linux/arm/v7 -q --target load -f "$ROOT/mk/armhf-gles.Dockerfile" -t zyperos-armhf-gles-load "$ROOT/mk" >/dev/null
	docker run --rm --platform $XPLAT -v "$tree:/src" -w /src -e CHECK="$CHECK" zyperos-armhf-gles bash -c '
set -e
X=arm-linux-gnueabihf-
make -j"$(nproc)" platform=rpi2-mesa ARCH=arm HAVE_OPENMP=0 GIT_VERSION=603814c \
	CC="${X}gcc -marm -Wa,--noexecstack" CXX="${X}g++ -marm -Wa,--noexecstack" AR=${X}ar \
	> build.log 2>&1 || { tail -40 build.log >&2; exit 1; }
so=flycast_libretro.so
${X}strip --strip-unneeded $so
${X}readelf -d $so | grep -q "NEEDED.*libGLESv2" || { echo "!! $so does not name libGLESv2" >&2; exit 1; }
GLES=1 sh -ec "$CHECK" check $so
'
	LOAD_IMAGE=zyperos-armhf-gles-load finish flycast2021 "$tree/flycast_libretro.so" db7cd318bc21582bee4dcfbc8ab25ae0e6f2652f3bb18e0f3d0b233346e46bb9 603814c 1
fi

# The PSP's core, PPSSPP: mk/build-ppsspp.sh's source (its PIN, EPOCH,
# SUBMODULES and DATA_SHA, read from it), its fifteen patches, which it
# applies (the ARM64 speedups among them change files this build does not
# compile), and its flags but the CPU's: USING_GLES2 (OpenGL ES 2 where the
# context is 2, the GA36-MB's Lima), FBDEV without EGL, no Vulkan, the
# static FFmpeg of PPSSPP's own submodule for linux/armv7. FORCED_CPU=armv7,
# PPSSPP's 32-bit ARM, so its ARM JIT and NEON; -marm -mcpu=cortex-a7 in
# place of -mcpu=cortex-a35 -mno-outline-atomics, ROCKNIX's -Ofast
# -fno-tree-slp-vectorize kept. Cross-compiled with cmake's own cross
# variables to Ubuntu's arm-linux-gnueabihf. --noexecstack for its .S files.
# Its assets, the same as the aarch64 build's (DATA_SHA), go beside the
# core as mk/payload.sh wants them.
if want ppsspp; then
	pp=$ROOT/mk/build-ppsspp.sh
	pin=$(sed -n 's/^PIN=\([0-9a-f]*\).*/\1/p' "$pp")
	epoch=$(sed -n 's/^EPOCH=\([0-9]*\).*/\1/p' "$pp")
	data_sha=$(sed -n 's/^DATA_SHA=\([0-9a-f]*\).*/\1/p' "$pp")
	subs=$(awk "/^SUBMODULES='/{f=1} f{print} f&&/'\$/{exit}" "$pp" | tr -d "'" | sed 's/^SUBMODULES=//')
	src="$WORK/ppsspp"
	[ -d "$src/.git" ] || git clone -q --no-checkout https://github.com/hrydgard/ppsspp.git "$src"
	git -C "$src" cat-file -e "$pin^{commit}" 2>/dev/null || git -C "$src" fetch -q origin "$pin"
	git -C "$src" -c advice.detachedHead=false checkout -q --force "$pin"
	git -C "$src" clean -q -dffx
	[ "$(git -C "$src" rev-parse HEAD)" = "$pin" ] || { echo "!! PPSSPP is not at $pin" >&2; exit 1; }
	# shellcheck disable=SC2086
	git -C "$src" submodule update -q --init --force --depth 1 --recursive -- $subs
	git -C "$src" submodule foreach -q --recursive 'git clean -q -dffx; git checkout -q --force .'
	for p in $(sed -n 's|^git -C "\$SRC" apply "\$ROOT/mk/patches/\(ppsspp-[a-z0-9-]*\.patch\)"$|\1|p' "$pp"); do
		git -C "$src" apply "$ROOT/mk/patches/$p"
	done
	docker build --platform $XPLAT -q --target build -f "$ROOT/mk/armhf-gles.Dockerfile" -t zyperos-armhf-gles "$ROOT/mk" >/dev/null
	docker build --platform linux/arm/v7 -q --target load -f "$ROOT/mk/armhf-gles.Dockerfile" -t zyperos-armhf-gles-load "$ROOT/mk" >/dev/null
	docker run --rm --platform $XPLAT -v "$src:/src" -v "$ROOT/mk:/mk:ro" -e SOURCE_DATE_EPOCH="$epoch" \
		-e CHECK="$CHECK" zyperos-armhf-gles bash -c '
set -e
X=arm-linux-gnueabihf-
FLAGS="-Ofast -fno-tree-slp-vectorize -marm -mcpu=cortex-a7 -mfpu=neon-vfpv4 -mfloat-abi=hard -Wa,--noexecstack"
mkdir -p /tmp/b && cd /tmp/b
cmake /src -DCMAKE_BUILD_TYPE=Release -DLIBRETRO=ON -DFORCED_CPU=armv7 -DCMAKE_EXPORT_COMPILE_COMMANDS=ON \
	-DCMAKE_SYSTEM_NAME=Linux -DCMAKE_SYSTEM_PROCESSOR=armv7l \
	-DCMAKE_C_COMPILER=${X}gcc -DCMAKE_CXX_COMPILER=${X}g++ -DCMAKE_ASM_COMPILER=${X}gcc \
	-DCMAKE_FIND_ROOT_PATH=/usr/arm-linux-gnueabihf -DCMAKE_LIBRARY_ARCHITECTURE=arm-linux-gnueabihf \
	-DCMAKE_FIND_ROOT_PATH_MODE_PROGRAM=NEVER -DCMAKE_FIND_ROOT_PATH_MODE_LIBRARY=ONLY -DCMAKE_FIND_ROOT_PATH_MODE_INCLUDE=BOTH \
	-DCMAKE_C_FLAGS="$FLAGS" -DCMAKE_CXX_FLAGS="$FLAGS" -DCMAKE_ASM_FLAGS="$FLAGS" \
	-DUSING_GLES2=ON -DUSING_FBDEV=ON -DUSING_EGL=OFF \
	-DVULKAN=OFF -DUSE_VULKAN_DISPLAY_KHR=OFF -DUSING_X11_VULKAN=OFF -DUSE_WAYLAND_WSI=OFF \
	-DUSE_FFMPEG=ON -DUSE_SYSTEM_FFMPEG=OFF -DBUILD_SHARED_LIBS=OFF \
	-DANDROID=OFF -DWIN32=OFF -DAPPLE=OFF -DUSING_QT_UI=OFF -DUNITTEST=OFF \
	-DSIMULATOR=OFF -DHEADLESS=OFF -DUSE_DISCORD=OFF -DUSE_MINIUPNPC=OFF \
	> cmake.log 2>&1 || { tail -30 cmake.log >&2; exit 1; }
grep -q "Generating for ARMv7" cmake.log || { echo "!! PPSSPP did not take armv7" >&2; exit 1; }
python3 /mk/ppsspp-copy-check.py /tmp/b || exit 1
make -j"$(nproc)" ppsspp_libretro > make.log 2>&1 ||
	{ grep -E -B2 -A6 "error:|Error [0-9]|undefined reference" make.log | head -60 >&2; exit 1; }
so=$(find . -name ppsspp_libretro.so | head -1)
${X}strip --strip-unneeded $so
# eglGetCurrentDisplay and eglQueryString, as on aarch64, from libEGL
${X}readelf -d $so | grep -q "NEEDED.*libEGL" || { echo "!! $so does not name libEGL" >&2; exit 1; }
GLES=1 EGL=1 sh -ec "$CHECK" check $so
cp $so /src/ppsspp_libretro.so
'
	got_data=$(cd "$src/assets" && find . -type f ! -name .git | LC_ALL=C sort |
		while IFS= read -r f; do shasum -a 256 "$f"; done | shasum -a 256 | cut -d' ' -f1)
	[ "$got_data" = "$data_sha" ] || { echo "!! ppsspp assets sha256 $got_data, expected $data_sha" >&2; exit 1; }
	LOAD_IMAGE=zyperos-armhf-gles-load finish ppsspp "$src/ppsspp_libretro.so" 1a39371364397fa095df31f35790f3877892f2a994c0d7b7a033d5b4d588dc45 "$(echo "$pin" | cut -c1-7)" 1
	rm -rf "$VENDOR/ppsspp"
	mkdir -p "$VENDOR/ppsspp"
	( cd "$src/assets" && find . -type f ! -name .git | LC_ALL=C sort |
		while IFS= read -r f; do mkdir -p "$VENDOR/ppsspp/${f%/*}"; cp "$f" "$VENDOR/ppsspp/$f"; done )
	echo "$pin" > "$VENDOR/ppsspp/.pin"
fi

# The Nintendo 64's default core, ParallelN64 with Glide64 on OpenGL ES 2,
# built for armhf from parallel-n64 df52ac4 (2026-12-10), not from
# mk/build-parallel-n64.sh's 334998e (ROGUE OS's, which the aarch64
# handhelds keep). 334998e's 32-bit ARM dynarec, the one this build runs
# (aarch64 has its own), checks invalid_code on a store through a host
# register that does not hold the pointer: Super Mario 64 died with SIGSEGV
# at 0x803e3c18 at frame 875 and Donkey Kong 64 at frame 277, on the
# GA36-MB (its log, 2026-12-20) and the same in an armhf container under
# QEMU on Mesa's llvmpipe, three runs out of three; on the cached
# interpreter both ran on. Loading INVCP on the branch paths that skip it,
# as pcsx_rearmed's same dynarec does, changed nothing in the code made.
# parallel-n64's own 2026 fixes to this dynarec (ari64: 19bba75f, moves
# that clobbered each other's source; 6b28d6ce, aa0539d3 and twenty more)
# are in df52ac4, on which both games ran 3000 frames there. Built with
# the CPUFLAGS of the core's own Cortex-A7 target (its rpi2's: NEON, hard
# float, the ARM dynarec, ARM_FIX) and -DCLASSIC's 320x240 first, as
# platform=unix-gles (GLES 2, libGLESv2). Not its classic_armv7_a7: that
# compiles with -flto=4 -fwhole-program and links without -flto, and the
# library came out with nothing in it but a stub (no retro_api_version,
# 2026-12-20). ZyperOS's parallel-n64 patch is in df52ac4 already (genimm
# outside assert, #818) and is aarch64's; df52ac4 runs the emulation in
# steps on the frontend's thread, with no libco, so neither libco patch has
# a part here. The stamp names them as the aarch64 core's does (the same
# prefix, mk/core-stamp.sh). Its dynarec's linkage_arm.S has no
# .note.GNU-stack: --noexecstack, as FBNeo and PicoDrive above. Linked and
# loaded with Ubuntu's armhf libGLESv2 (mk/armhf-gles.Dockerfile).
if want parallel_n64; then
	pin=df52ac47ba39cc9708ce493cd046950d8a51c886
	tar_sha=75a59e66cd57ddf0de2c0e94e825501ef6e7110981c007beb08c57ac5a705dcf
	epoch=1796868069   # 2026-12-10T02:01:09Z, the commit's
	src="$WORK/parallel_n64"
	mkdir -p "$src"
	tar="$src/parallel-n64-$pin.tar.gz"
	[ -f "$tar" ] || curl -sSfL -o "$tar" "https://github.com/libretro/parallel-n64/archive/$pin.tar.gz"
	[ "$(sha256 "$tar")" = "$tar_sha" ] || { echo "!! parallel_n64 source sha256 $(sha256 "$tar"), expected $tar_sha" >&2; exit 1; }
	rm -rf "$src/parallel-n64-$pin"
	tar -xzf "$tar" -C "$src"
	tree="$src/parallel-n64-$pin"
	docker build --platform $XPLAT -q --target build -f "$ROOT/mk/armhf-gles.Dockerfile" -t zyperos-armhf-gles "$ROOT/mk" >/dev/null
	docker build --platform linux/arm/v7 -q --target load -f "$ROOT/mk/armhf-gles.Dockerfile" -t zyperos-armhf-gles-load "$ROOT/mk" >/dev/null
	docker run --rm --platform $XPLAT -v "$tree:/src" -w /src -e SOURCE_DATE_EPOCH="$epoch" \
		-e CHECK="$CHECK" -e GIT_VER=" $(echo "$pin" | cut -c1-7)" zyperos-armhf-gles bash -c '
set -e
X=arm-linux-gnueabihf-
make -j"$(nproc)" platform=unix-gles ARCH=arm WITH_DYNAREC=arm HAVE_NEON=1 \
	CPUFLAGS="-DNO_ASM -DARM -D__arm__ -DARM_ASM -D__NEON_OPT -DNOSSE -DARM_FIX -DCLASSIC -marm -mcpu=cortex-a7 -mfpu=neon-vfpv4 -mfloat-abi=hard" \
	CC="${X}gcc -Wa,--noexecstack" CXX="${X}g++" CC_AS="${X}gcc -Wa,--noexecstack" AR=${X}ar \
	GIT_VERSION="$GIT_VER" > build.log 2>&1 || { tail -40 build.log >&2; exit 1; }
so=parallel_n64_libretro.so
${X}strip --strip-unneeded $so
# OpenGL ES functions are unversioned and come from libGLESv2, which the
# core names (NEEDED)
${X}readelf -d $so | grep -q "NEEDED.*libGLESv2" || { echo "!! $so does not name libGLESv2" >&2; exit 1; }
GLES=1 sh -ec "$CHECK" check $so
'
	LOAD_IMAGE=zyperos-armhf-gles-load finish parallel_n64 "$tree/parallel_n64_libretro.so" 5b99ce8584ffea2be7282d9f86bb459192c01cf5a0f44ff6ce67a024bafeabff "$(echo "$pin" | cut -c1-7)" 1
fi

# J2ME (FreeJ2ME-Plus): mk/build-freej2me.sh's commit and its four patches,
# the core cross-compiled here, its Java app and runtime built as upstream's
# CI builds them (Ant's build-runtime, the classes for Java 8) for
# upstream's linux-arm platform, on armhf's own JDK in
# mk/armhf-jdk.Dockerfile, with the same Ant and the same font as
# mk/build-freej2me.sh (by its sha256s). The app's classes are the same as
# aarch64's, checked against that script's JAR_SHA. The runtime carries the
# libraries Ubuntu's JDK takes from the system, as Temurin's carries them
# built in (below).
get() { # FILE URL SHA256: a download, checked
	[ -f "$WORK/$1" ] || curl -sSfL -o "$WORK/$1" "$2"
	got=$(sha256 "$WORK/$1")
	[ "$got" = "$3" ] || { echo "!! $1 sha256 $got, expected $3" >&2; exit 1; }
}
tree_sha() {
	( cd "$1" && find . -type f | LC_ALL=C sort |
	  while IFS= read -r f; do printf '%s  %s\n' "$(sha256 "$f")" "$f"; done > "$WORK/tree.sums"; sha256 "$WORK/tree.sums" )
}
if want freej2me_plus; then
	j2=$ROOT/mk/build-freej2me.sh
	val() { sed -n "s/^$1=\([^ ]*\).*/\1/p" "$j2"; }
	ANT=$(val ANT); DEJAVU=$(val DEJAVU)
	get "$ANT" "https://archive.apache.org/dist/ant/binaries/$ANT" "$(val ANT_SHA)"
	get "$DEJAVU" "https://github.com/dejavu-fonts/dejavu-fonts/releases/download/version_2_37/$DEJAVU" "$(val DEJAVU_SHA)"
	docker build --platform linux/arm/v7 -q -f "$ROOT/mk/armhf-jdk.Dockerfile" -t zyperos-armhf-jdk "$ROOT/mk" >/dev/null
	src="$WORK/freej2me-plus"
	clone "$src" TASEmulators/freej2me-plus "$(val PIN)"
	for p in rumble busybox-tar close-pipes key-repeat; do
		git -C "$src" apply "$ROOT/mk/patches/freej2me-plus-$p.patch"
	done
	rm -rf "$WORK/fonts"; mkdir -p "$WORK/fonts"
	tar -xjf "$WORK/$DEJAVU" -C "$WORK/fonts" --strip-components=2 dejavu-fonts-ttf-2.37/ttf/DejaVuSans.ttf
	tar -xjf "$WORK/$DEJAVU" -C "$WORK/fonts" --strip-components=1 dejavu-fonts-ttf-2.37/LICENSE
	printf '%s\n' \
		'# FreeJ2ME-Plus on plastron, which has no fontconfig (mk/build-freej2me.sh)' \
		'version=1' \
		'allfonts.latin-1=DejaVu Sans' \
		'sequence.allfonts=latin-1' \
		'filename.DejaVu_Sans=$JRE_LIB_FONTS/DejaVuSans.ttf' > "$WORK/fonts/fontconfig.properties"
	docker run --rm --platform $XPLAT -v "$src:/src" -w /src -e CHECK="$CHECK" -e A7="$A7" zyperos-armhf-cores bash -c '
set -e
X=arm-linux-gnueabihf-
make -C src/libretro -j$(nproc) platform=unix CC="${X}gcc $A7" CXX="${X}g++ $A7" > /tmp/core.log 2>&1 \
  || { tail -30 /tmp/core.log >&2; exit 1; }
so=src/libretro/freej2me_plus_libretro.so
${X}strip --strip-unneeded $so
sh -ec "$CHECK" check $so
'
	docker run --rm --platform linux/arm/v7 -v "$WORK:/work" -w /work/freej2me-plus -e ANT="$ANT" \
		zyperos-armhf-jdk bash -c '
set -e
mkdir -p /tmp/ant && tar -xzf /work/$ANT -C /tmp/ant --strip-components=1
J=/usr/lib/jvm/java-21-openjdk-armhf
export JAVA_HOME=$J PATH=$J/bin:/tmp/ant/bin:$PATH
ant -noinput build-runtime -Dsource.version=8 -Dtarget.version=8 \
	-Dplatform=linux-arm -Druntime.jdk.home=$J > /tmp/ant.log 2>&1 \
  || { tail -30 /tmp/ant.log >&2; exit 1; }
rt=build/freej2me_plus_runtime_linux-arm.tar.gz
rm -rf /tmp/rt && mkdir /tmp/rt && tar -xzf $rt -C /tmp/rt
R=/tmp/rt/freej2me_plus_runtime/linux-arm
mkdir -p $R/lib/fonts
cp /work/fonts/DejaVuSans.ttf $R/lib/fonts/
cp /work/fonts/LICENSE $R/lib/fonts/LICENSE-DejaVu
cp /work/fonts/fontconfig.properties $R/lib/
# Temurin builds freetype, harfbuzz, libjpeg and lcms2 into the runtime
# (into libfontmanager, libjavajpeg and liblcms); Ubuntu'"'"'s links the system
# ones, which plastron lacks or has at other sonames. Those three find
# their libraries in lib/ first (RUNPATH $ORIGIN), so the libraries they
# need go there, each pointed at lib/ for its own (patchelf), with each
# package'"'"'s copyright in legal/ubuntu/: all but glibc, libstdc++, libgcc_s
# and zlib, which every ZyperOS image has.
mkdir -p $R/legal/ubuntu
export LD_LIBRARY_PATH=$R/lib/server   # libjvm, as the java launcher finds it
for l in libfontmanager.so libjavajpeg.so liblcms.so; do ldd $R/lib/$l; done |
	awk "/=> \\//{print \$3}" | sort -u |
	grep -vE "/(libc|libm|libdl|libpthread|librt|libstdc\+\+|libgcc_s|libz|ld-linux-armhf)\.so" |
	grep -v "^$R/" > /tmp/libs
[ -s /tmp/libs ] || { echo "!! found no libraries to bundle" >&2; exit 1; }
while read -r f; do
	b=$(basename "$f")
	cp -L "$f" $R/lib/$b
	patchelf --set-rpath "\$ORIGIN" $R/lib/$b
	pkg=$(dpkg -S "$(readlink -f "$f")" | head -1 | cut -d: -f1)
	cp /usr/share/doc/$pkg/copyright $R/legal/ubuntu/$pkg.copyright
done < /tmp/libs
tar -C /tmp/rt --sort=name --owner=0 --group=0 --numeric-owner -cf - freej2me_plus_runtime | gzip -n > $rt
'
	# Every library the runtime's fonts, JPEG and colour code need is found
	# in a system that has none of them: the Ubuntu the images start from,
	# with no FreeType, HarfBuzz, libjpeg or Little CMS, as plastron has none
	# at those sonames
	rm -rf "$WORK/j2rt"; mkdir -p "$WORK/j2rt"
	tar -xzf "$src/build/freej2me_plus_runtime_linux-arm.tar.gz" -C "$WORK/j2rt"
	docker run --rm --platform linux/arm/v7 -v "$WORK/j2rt:/r:ro" "$BASE" sh -c '
R=/r/freej2me_plus_runtime/linux-arm
for l in libfontmanager.so libjavajpeg.so liblcms.so; do
	LD_LIBRARY_PATH=$R/lib/server ldd $R/lib/$l | grep "not found" && { echo "!! $l misses a library" >&2; exit 1; }
done
$R/bin/java -version 2>&1 | head -1'
	JAR="$src/build/freej2me_plus-lr.jar"
	RT="$src/build/freej2me_plus_runtime_linux-arm.tar.gz"
	rm -rf "$WORK/j2check"; mkdir -p "$WORK/j2check/jar" "$WORK/j2check/rt"
	( cd "$WORK/j2check/jar" && unzip -q "$JAR" )
	tar -xzf "$RT" -C "$WORK/j2check/rt"
	rm "$WORK/j2check/rt/freej2me_plus_runtime/linux-arm/bin/freej2me_plus-lr.jar"
	got_jar=$(tree_sha "$WORK/j2check/jar")
	# The same classes as aarch64's: the jar's contents are mk/build-freej2me.sh's
	# JAR_SHA once its manifest names the JDK that one was built with
	# (Created-By, the only line Ant writes from the JDK)
	cp -R "$WORK/j2check/jar" "$WORK/j2check/jar-as-temurin"
	perl -pi -e 's/^Created-By: .*/Created-By: 21.0.13+9-LTS (Eclipse Adoptium)\r/' \
		"$WORK/j2check/jar-as-temurin/META-INF/MANIFEST.MF"
	as_temurin=$(tree_sha "$WORK/j2check/jar-as-temurin")
	[ "$as_temurin" = "$(val JAR_SHA)" ] ||
		{ echo "!! the jar's classes are not mk/build-freej2me.sh's: $as_temurin, expected $(val JAR_SHA)" >&2; exit 1; }
	got_rt=$(tree_sha "$WORK/j2check/rt")
	rt_sha=cbb6505d9d066b8922a53e3ab5a081f1b4c77603d2d539e70cc90849f1ab1a5c
	if [ "$rt_sha" != - ] && [ "$got_rt" != "$rt_sha" ]; then
		echo "!! runtime contents sha256 $got_rt, expected $rt_sha" >&2; exit 1
	fi
	[ -z "$(find "$WORK/j2check/rt" -type l)" ] || { echo "!! the runtime holds links" >&2; exit 1; }
	finish freej2me_plus "$src/src/libretro/freej2me_plus_libretro.so" 94dd14664aca205e3e7dbf31a530334a17f2c4071395ae6b39a7b85935513bb0 "$(val PIN | cut -c1-7)" 1
	mkdir -p "$VENDOR/freej2me"
	rm -f "$VENDOR/freej2me/"*.tar.gz
	cp "$JAR" "$RT" "$VENDOR/freej2me/"
	printf '%s %s %s\n' "$(val PIN)" "$got_jar" "$got_rt" > "$VENDOR/freej2me/.pin"
	echo "  runtime contents $got_rt"
fi
