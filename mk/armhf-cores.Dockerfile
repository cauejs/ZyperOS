# The image mk/build-armhf-cores.sh builds the 32-bit cores in, for the
# GA36-MB's A33 (Cortex-A7, armhf): Ubuntu 24.04's arm-linux-gnueabihf
# cross compiler (GCC 13, glibc 2.39), run on the build host's own
# architecture. Its glibc and libstdc++ sit below plastron's (Buildroot
# 2026.02: glibc 2.42, GCC 15), so what it links is on the device. The
# host's own gcc and g++ too, for the generators a core builds and runs
# during its build (PicoDrive's Cyclone), bc, which the libretro
# Makefiles ask which GCC this is, and zip, which packs ScummVM's data
# files (checked by their contents, not the zip's bytes).
#
# Ubuntu's archive keeps only the newest of each package in noble-updates,
# so the image checks it got the compiler, binutils and C library the
# sha256s in mk/build-armhf-cores.sh were made with (2026-12-19), and is not
# built with others: those would make other bytes. When the archive moves
# on, build the cores with the new ones, check them, and update both.
#
#   docker build -f mk/armhf-cores.Dockerfile -t zyperos-armhf-cores mk
FROM ubuntu:24.04@sha256:b70dd3c4c01054b2d52f59986b17a9b070612a0a8eee1bc8a8dde885bd120e18

RUN apt-get update && apt-get install -y --no-install-recommends \
        gcc \
        g++ \
        gcc-arm-linux-gnueabihf \
        g++-arm-linux-gnueabihf \
        binutils-arm-linux-gnueabihf \
        make \
        cmake \
        ninja-build \
        patch \
        bc \
        python3 \
        zip \
        ca-certificates \
    && rm -rf /var/lib/apt/lists/*

RUN printf '%s\n' \
        'binutils-arm-linux-gnueabihf 2.42-4ubuntu2.12' \
        'cpp-13-arm-linux-gnueabihf 13.3.0-6ubuntu2~24.04.2cross1' \
        'g++-13-arm-linux-gnueabihf 13.3.0-6ubuntu2~24.04.2cross1' \
        'gcc-13 13.3.0-6ubuntu2~24.04.2' \
        'gcc-13-arm-linux-gnueabihf 13.3.0-6ubuntu2~24.04.2cross1' \
        'libc6-dev-armhf-cross 2.39-0ubuntu8cross1' \
        'libgcc-13-dev-armhf-cross 13.3.0-6ubuntu2~24.04.2cross1' \
        'libstdc++-13-dev-armhf-cross 13.3.0-6ubuntu2~24.04.2cross1' \
        'linux-libc-dev-armhf-cross 6.8.0-25.25cross1' | sort > /tmp/want \
    && dpkg-query -W -f '${Package} ${Version}\n' $(cut -d' ' -f1 /tmp/want) | sort > /tmp/got \
    && { diff /tmp/want /tmp/got || { echo "not the toolchain the cores' sha256s were made with" >&2; exit 1; }; } \
    && rm /tmp/want /tmp/got

WORKDIR /work
