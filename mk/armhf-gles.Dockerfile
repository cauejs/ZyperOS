# The images mk/build-armhf-cores.sh builds and loads the armhf cores that
# draw with OpenGL ES in (ParallelN64, flycast2021), over the ones the other cores use, so
# those images and the bytes they make do not change.
#
#   build: zyperos-armhf-cores and Ubuntu 24.04's armhf libgles-dev from
#   ports.ubuntu.com (multiarch), for GLES2/gl2.h and the libGLESv2.so the
#   core links and names (NEEDED). On the device it is plastron's Mesa
#   libGLESv2, loaded at dlopen, as the aarch64 cores link the image's
#   (mk/flycast2021.Dockerfile). zlib1g-dev:armhf too, for flycast2021's
#   zlib.h and the libz.so.1 it names, as its aarch64 image has zlib1g-dev;
#   the GA36-MB's image has plastron's zlib.
#   load: the Ubuntu the load check runs in, as linux/arm/v7, with libgles2
#   and libegl1, so a core that names libGLESv2.so.2 or libEGL.so.1
#   (PPSSPP) can dlopen there.
#
#   docker build --platform linux/amd64 --target build -f mk/armhf-gles.Dockerfile -t zyperos-armhf-gles mk
#   docker build --platform linux/arm/v7 --target load  -f mk/armhf-gles.Dockerfile -t zyperos-armhf-gles-load mk
FROM zyperos-armhf-cores AS build
RUN sed -i 's/^Types: deb$/Types: deb\nArchitectures: amd64/' /etc/apt/sources.list.d/ubuntu.sources \
    && printf '%s\n' \
        'Types: deb' \
        'URIs: http://ports.ubuntu.com/ubuntu-ports/' \
        'Suites: noble noble-updates' \
        'Components: main universe' \
        'Architectures: armhf' \
        'Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg' \
        > /etc/apt/sources.list.d/ports.sources \
    && dpkg --add-architecture armhf \
    && apt-get update && apt-get install -y --no-install-recommends libgles-dev:armhf zlib1g-dev:armhf \
    && rm -rf /var/lib/apt/lists/*

FROM ubuntu:24.04@sha256:b70dd3c4c01054b2d52f59986b17a9b070612a0a8eee1bc8a8dde885bd120e18 AS load
RUN apt-get update && apt-get install -y --no-install-recommends libgles2 libegl1 \
    && rm -rf /var/lib/apt/lists/*
