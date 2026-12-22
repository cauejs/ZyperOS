# SPDX-License-Identifier: GPL-3.0-or-later
# What a release's sources carry of this board that Buildroot's legal-info
# cannot: what is built outside it. Sourced by scripts/release.sh, with
# SOURCES (legal-info/sources), DEVICE, DEVICE_NAME and OUTPUT set.
#
# The GA36-MB's kernel is built in Buildroot (kernel.org's 7.2.9 and
# board/ga36/patches/linux, which legal-info saves); its device trees are
# copied into it by a hook (buildroot/external.mk), so they come here. Its
# boot loader is built outside it (make ga36-bootloader) and committed:
# U-Boot at its commit, as scripts/build-ga36-bootloader.sh pins and fetches
# it, with our fragment and build script. Its libretro cores are built for
# armhf by ZyperOS's mk/build-armhf-cores.sh, at the commits the cores
# release holds the sources of (CORES-SOURCE.txt), with the patches and the
# build that come here.
BL_SCRIPT=/src/scripts/build-ga36-bootloader.sh
UBOOT_COMMIT=$(sed -n 's/^UBOOT_COMMIT=//p' "$BL_SCRIPT")
UBOOT_SHA256=$(sed -n 's/^UBOOT_SHA256=//p' "$BL_SCRIPT")
BOOT=$SOURCES/u-boot-ga36
mkdir -p "$BOOT/plastron"
# The tarball from the boot loader's own download folder, fetched there as
# its build fetches it when this volume never built it; checked against its
# pinned sum either way
BL_DL=/work/ga36-boot/dl
mkdir -p "$BL_DL"
f=u-boot-$UBOOT_COMMIT.tar.gz
if [ ! -f "$BL_DL/$f" ]; then
	wget -q -O "$BL_DL/$f.part" "https://github.com/u-boot/u-boot/archive/$UBOOT_COMMIT.tar.gz"
	mv "$BL_DL/$f.part" "$BL_DL/$f"
fi
echo "$UBOOT_SHA256  $BL_DL/$f" | sha256sum -c - >/dev/null || {
	echo "release: $BL_DL/$f is not U-Boot $UBOOT_COMMIT (sha256 $UBOOT_SHA256)" >&2
	exit 1
}
cp "$BL_DL/$f" "$BOOT/"
cp -R /src/buildroot/board/ga36/u-boot "$BOOT/plastron/"
cp "$BL_SCRIPT" /src/docker/brick-boot/Dockerfile "$BOOT/plastron/"
# The device trees: goodluckOS's board files and ours, GPL-2.0
mkdir -p "$SOURCES/linux-ga36-dts"
cp /src/buildroot/board/ga36/dts/* "$SOURCES/linux-ga36-dts/"
# The armhf cores' build: its script, its images and every patch it applies
CORES=$SOURCES/zyperos-armhf-cores
mkdir -p "$CORES/mk"
cp /zyperos/mk/build-armhf-cores.sh /zyperos/mk/armhf-*.Dockerfile "$CORES/mk/"
cp -R /zyperos/mk/patches "$CORES/mk/"
