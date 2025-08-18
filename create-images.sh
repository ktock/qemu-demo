#!/bin/bash

set -euo pipefail

DEST="$(pwd)/out/"
QEMU_WASM_REPO_V="${QEMU_WASM_REPO}"
QEMU_UPSTREAM_VERSION_V="${QEMU_UPSTREAM_VERSION}"

mkdir "${DEST}"
ls "${DEST}"

TMPDIR=$(mktemp -d)

# TCI busybox demo

QEMU_TMP_REPO=$(mktemp -d)
echo "tmp repo: ${QEMU_TMP_REPO}"

git clone --depth 1 https://github.com/qemu/qemu "${QEMU_TMP_REPO}"
docker build --progress=plain -t buildbase-upstream - < ${QEMU_TMP_REPO}/tests/docker/dockerfiles/emsdk-wasm32-cross.docker
cat <<EOF | docker build --progress=plain -t buildbase-tmp-upstream -
FROM buildbase-upstream
WORKDIR /builddeps/
RUN npm i xterm-pty@v0.10.1
ENV EMCC_CFLAGS="--js-library=/builddeps/node_modules/xterm-pty/emscripten-pty.js"
WORKDIR /build/
EOF

mkdir "${DEST}/busybox-arm/"

docker build --progress=plain -f ./script/busybox-arm/Dockerfile \
       --build-context qemusrc=${QEMU_TMP_REPO} \
       --build-arg QEMU_BUILD_BASE=buildbase-tmp-upstream \
       --output type=local,dest="${DEST}/busybox-arm/" ./script/busybox-arm/

# raspi demo
docker build --progress=plain -t buildbase-demo \
       --build-arg TARGET_CPU=wasm64 --build-arg WASM64_MEMORY64=2 \
       - < ${QEMU_WASM_REPO_V}/tests/docker/dockerfiles/emsdk-wasm-cross.docker
cat <<EOF | docker build --progress=plain -t buildqemu-tmp -
FROM buildbase-demo
WORKDIR /builddeps/
RUN npm i xterm-pty@v0.10.1
RUN cp /builddeps/node_modules/xterm-pty/emscripten-pty.js /builddeps/target/lib/libemscripten-pty.js
ENV EMCC_CFLAGS="-L/builddeps/target/lib/ -lemscripten-pty.js -Wno-unused-command-line-argument -sLZ4 -fno-inline-functions"
WORKDIR /build/
EOF

docker run --rm --init -d --name build-qemu-demo -v "${QEMU_WASM_REPO_V}":/qemu/:ro buildqemu-tmp sleep infinity
sleep 5
docker exec -it build-qemu-demo emconfigure /qemu/configure --static --disable-tools --target-list=aarch64-softmmu --cpu=wasm64 --enable-wasm64-32bit-address-limit
docker exec -it build-qemu-demo emmake make -j$(nproc)

mkdir "${TMPDIR}/pack"
docker build --output=type=local,dest="${TMPDIR}/pack" "${QEMU_WASM_REPO_V}"/examples/raspi3ap/image/
docker cp "${TMPDIR}/pack" build-qemu-demo:/
docker exec -it build-qemu-demo /bin/sh -c "/emsdk/upstream/emscripten/tools/file_packager.py qemu-system-aarch64.data --preload /pack > load.js"

mkdir "${DEST}/raspi3ap"
docker cp build-qemu-demo:/build/qemu-system-aarch64.js "${DEST}/raspi3ap/out.js"
for f in qemu-system-aarch64.wasm qemu-system-aarch64.data load.js ; do
    docker cp build-qemu-demo:/build/${f} "${DEST}/raspi3ap/"
done

docker kill build-qemu-demo
sleep 3

# alpine demo
docker build --progress=plain -t buildbase-demo \
       --build-arg TARGET_CPU=wasm64 --build-arg WASM64_MEMORY64=2 \
       - < ${QEMU_WASM_REPO_V}/tests/docker/dockerfiles/emsdk-wasm-cross.docker
cat <<EOF | docker build --progress=plain -t buildqemu-tmp -
FROM buildbase-demo
WORKDIR /builddeps/
RUN npm i xterm-pty@v0.10.1
RUN cp /builddeps/node_modules/xterm-pty/emscripten-pty.js /builddeps/target/lib/libemscripten-pty.js
ENV EMCC_CFLAGS="-L/builddeps/target/lib/ -lemscripten-pty.js -Wno-unused-command-line-argument -sLZ4"
WORKDIR /build/
EOF
docker run --rm --init -d --name build-qemu-demo -v "${QEMU_WASM_REPO_V}":/qemu/:ro buildqemu-tmp sleep infinity
sleep 5
docker exec -it build-qemu-demo emconfigure /qemu/configure --static --disable-tools --target-list=x86_64-softmmu --cpu=wasm64 --enable-wasm64-32bit-address-limit
docker exec -it build-qemu-demo emmake make -j$(nproc)

mkdir "${DEST}/alpine-x86_64"

mkdir "${TMPDIR}"/{pack-kernel,pack-initramfs,pack-rootfs,pack-rom}
docker build --progress=plain --build-arg PACKAGES="vim python3" --output type=local,dest="${TMPDIR}" "${QEMU_WASM_REPO_V}"/examples/x86_64-alpine/image/
cp "${TMPDIR}"/vmlinuz-virt "${TMPDIR}"/pack-kernel/
cp "${TMPDIR}"/initramfs-virt "${TMPDIR}"/pack-initramfs/
cp "${TMPDIR}"/disk-rootfs.img "${TMPDIR}"/pack-rootfs/
cp "${QEMU_WASM_REPO_V}"/pc-bios/{bios-256k.bin,vgabios-stdvga.bin,kvmvapic.bin,linuxboot_dma.bin,efi-virtio.rom} "${TMPDIR}"/pack-rom/
for f in kernel initramfs rom rootfs ; do
    docker cp "${TMPDIR}"/pack-${f} build-qemu-demo:/
    flags=
    if [ "${f}" == "rootfs" ] ; then
       flags=--lz4
    fi
    docker exec -it build-qemu-demo /bin/sh -c "/emsdk/upstream/emscripten/tools/file_packager.py load-${f}.data ${flags} --preload /pack-${f} > load-${f}.js"
    docker cp build-qemu-demo:/build/load-${f}.js "${DEST}/alpine-x86_64/"
    docker cp build-qemu-demo:/build/load-${f}.data "${DEST}/alpine-x86_64/"
done
docker cp build-qemu-demo:/build/qemu-system-x86_64.js "${DEST}/alpine-x86_64/out.js"
for f in qemu-system-x86_64.wasm ; do
    docker cp build-qemu-demo:/build/${f} "${DEST}/alpine-x86_64/"
done

docker kill build-qemu-demo
rm -r "${TMPDIR}"
rm -r "${QEMU_TMP_REPO}"
