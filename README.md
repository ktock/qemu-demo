# QEMU Wasm demo

Page: https://ktock.github.io/qemu-demo/

## Building images

- envvars
  - `QEMU_UPSTREAM_VERSION`: Target version of the upstream QEMU to use
  - `QEMU_WASM_REPO`: Path to the patched QEMU repo

```
./create-images.sh
```

## License

Apache License Version 2.0.

Additionally, this repository relies on third-pirty softwares:

- Bootstrap ([MIT License](https://github.com/twbs/bootstrap/blob/main/LICENSE)): https://github.com/twbs/bootstrap
- xterm-pty ([MIT License](https://github.com/mame/xterm-pty/blob/main/LICENSE.txt)): https://github.com/mame/xterm-pty
- xterm.js ([MIT License](https://github.com/xtermjs/xterm.js/blob/master/LICENSE)): https://github.com/xtermjs/xterm.js
- coi-serviceworker.js([MIT License](https://github.com/gzuidhof/coi-serviceworker/blob/master/LICENSE)): https://github.com/gzuidhof/coi-serviceworker
- `browser_wasi_shim` (either of [MIT License](https://github.com/bjorn3/browser_wasi_shim/blob/main/LICENSE-MIT) and [Apache License 2.0](https://github.com/bjorn3/browser_wasi_shim/blob/main/LICENSE-APACHE)): https://github.com/bjorn3/browser_wasi_shim
- QEMU Wasm examples: https://github.com/ktock/qemu-wasm
- Raspberry Pi kernel and dtb file ([License](https://github.com/raspberrypi/linux/tree/1.20230405/LICENSES)): https://github.com/raspberrypi/linux
