if (typeof Module === 'undefined') {
    Module = {};
}
Module['arguments'] = [
    '-nographic', '-m', '512M', '-machine', 'virt',
    '-L', '/pack/',
    '-global', 'virtio-mmio.force-legacy=false',
    '-device', 'virtio-blk-device,drive=d0',
    '-drive', 'file=/pack/rootfs.bin,if=none,format=raw,id=d0',
    '-kernel', '/pack/Image',
    '-append', 'console=ttyAMA0 root=/dev/vda loglevel=7',
];
Module['locateFile'] = function(path, prefix) {
    return '/qemu-demo/images/busybox-arm/' + path;
};
Module['mainScriptUrlOrBlob'] = '/qemu-demo/images/busybox-arm/out.js'
