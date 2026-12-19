# The image mk/build-armhf-cores.sh builds FreeJ2ME-Plus's Java app and its
# Java runtime in, for the GA36-MB's 32-bit A33: Ubuntu 24.04 for armhf,
# run as a linux/arm/v7 container (natively on a 32-bit ARM host, through
# binfmt/QEMU elsewhere), with Ubuntu's OpenJDK 21 for armhf. Adoptium,
# whose aarch64 JDK mk/build-freej2me.sh uses, makes no 32-bit ARM JDK 21;
# Ubuntu's is the same OpenJDK update (21.0.13). The runtime is jlinked with
# the target's own jlink and jmods, as upstream's build-runtime does, so this
# JDK has to be armhf's.
#
# The same Ubuntu image as mk/armhf-cores.Dockerfile, and like it the image
# checks it got the JDK the runtime's sha256 was made with (2026-12-19).
#
#   docker build --platform linux/arm/v7 -f mk/armhf-jdk.Dockerfile -t zyperos-armhf-jdk mk
FROM ubuntu:24.04@sha256:b70dd3c4c01054b2d52f59986b17a9b070612a0a8eee1bc8a8dde885bd120e18

RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        openjdk-21-jdk-headless \
        binutils \
        libfreetype6 \
        libharfbuzz0b \
        libjpeg-turbo8 \
        liblcms2-2 \
        patchelf \
    && rm -rf /var/lib/apt/lists/*

RUN printf '%s\n' \
        'binutils 2.42-4ubuntu2.12' \
        'libbrotli1 1.1.0-2ubuntu0.1' \
        'libbz2-1.0 1.0.8-5.1ubuntu0.1' \
        'libfreetype6 2.13.2+dfsg-1ubuntu0.2' \
        'libglib2.0-0t64 2.80.0-6ubuntu3.10' \
        'libgraphite2-3 1.3.14-2ubuntu0.24.04.1' \
        'libharfbuzz0b 8.3.0-2ubuntu0.1' \
        'libjpeg-turbo8 2.1.5-2ubuntu2' \
        'liblcms2-2 2.14-2ubuntu0.1' \
        'libpcre2-8-0 10.42-4ubuntu2.2' \
        'libpng16-16t64 1.6.43-5ubuntu0.7' \
        'patchelf 0.18.0-1.1build1' \
        'openjdk-21-jdk-headless 21.0.13.1+2-1~24.04.1' \
        'openjdk-21-jre-headless 21.0.13.1+2-1~24.04.1' | sort > /tmp/want \
    && dpkg-query -W -f '${Package} ${Version}\n' $(cut -d' ' -f1 /tmp/want) | sort > /tmp/got \
    && { diff /tmp/want /tmp/got || { echo "not the JDK the runtime's sha256 was made with" >&2; exit 1; }; } \
    && rm /tmp/want /tmp/got

WORKDIR /work
