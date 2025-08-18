ARG BUSYBOX_VERSION=1.36.1
ARG QEMU_BUILD_BASE=

FROM ubuntu:22.04 AS rootfs-dev-base-arm
RUN apt-get update && apt-get install -y gcc-arm-linux-gnueabi linux-libc-dev-armhf-cross git make gcc bzip2 wget
ENV CROSS=arm-linux-gnueabi-

FROM rootfs-dev-base-arm AS rootfs-dev
ARG BUSYBOX_VERSION
WORKDIR /work
RUN wget https://busybox.net/downloads/busybox-${BUSYBOX_VERSION}.tar.bz2
RUN bzip2 -d busybox-${BUSYBOX_VERSION}.tar.bz2
RUN tar xf busybox-${BUSYBOX_VERSION}.tar
WORKDIR /work/busybox-${BUSYBOX_VERSION}
RUN make CROSS_COMPILE=${CROSS} LDFLAGS=--static defconfig
RUN make CROSS_COMPILE=${CROSS} LDFLAGS=--static -j$(nproc)
RUN mkdir -p /rootfs/bin && mv busybox /rootfs/bin/busybox
RUN make LDFLAGS=--static defconfig
RUN make LDFLAGS=--static -j$(nproc)
RUN for i in $(./busybox --list) ; do ln -s busybox /rootfs/bin/$i ; done
RUN mkdir -p /rootfs/usr/share/udhcpc/ && cp ./examples/udhcp/simple.script /rootfs/usr/share/udhcpc/default.script
RUN mkdir -p /rootfs/proc /rootfs/sys /rootfs/mnt /rootfs/run /rootfs/tmp /rootfs/dev /rootfs/var /rootfs/etc && mknod /rootfs/dev/null c 1 3 && chmod 666 /rootfs/dev/null
COPY ./rcS /rootfs/etc/init.d/
RUN chmod 700 /rootfs/etc/init.d/rcS
RUN dd if=/dev/zero of=rootfs.bin bs=8M count=1
RUN mke2fs -d /rootfs rootfs.bin
RUN mkdir /out/ && mv rootfs.bin /out/

FROM ubuntu:24.04 AS kernel-dev-arm
RUN apt-get update && apt-get install -y gcc-arm-linux-gnueabihf linux-libc-dev-armhf-cross git make gperf flex bison bc libelf-dev
RUN mkdir /work-buildlinux
WORKDIR /work-buildlinux
RUN git clone -b v6.1 --depth 1 https://github.com/torvalds/linux
WORKDIR /work-buildlinux/linux
COPY ./linux_arm_config ./.config
RUN make ARCH=arm CROSS_COMPILE=arm-linux-gnueabihf- -j$(nproc) all
RUN mkdir /out && \
    mv /work-buildlinux/linux/arch/arm/boot/zImage /out/Image && \
    make clean

FROM kernel-dev-arm AS kernel-dev

FROM ${QEMU_BUILD_BASE} AS dev
ARG TARGET_WASM
ARG EXTRA_CONFIGURE_FLAGS

COPY --from=qemusrc / /qemu/

WORKDIR /build/
RUN emconfigure /qemu/configure --static --cpu=wasm32 --target-list=arm-softmmu --disable-tools --enable-tcg-interpreter
RUN emmake make -j$(nproc)

RUN mkdir -p /pack/
RUN cp /qemu/pc-bios/* /pack/ || true
COPY --from=rootfs-dev /out/rootfs.bin /pack/
COPY --from=kernel-dev /out/Image /pack/
RUN /emsdk/upstream/emscripten/tools/file_packager.py qemu-system-arm.data --preload /pack > load.js
FROM scratch
COPY --from=dev /build/qemu-system-arm.js ./out.js
COPY --from=dev /build/qemu-system-arm.wasm /build/qemu-system-arm.worker.js /build/qemu-system-arm.data /build/load.js .
