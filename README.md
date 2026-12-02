A translated fork of Ghostty

`Copyright (c) 2024 Mitchell Hashimoto, Ghostty contributors`


<img width="752" height="528" alt="image" src="https://github.com/user-attachments/assets/5962e635-1197-48f7-9926-e564ff4f4c84" />

## Building on Linux

Witty uses UI2 for its Linux desktop interface. Install `make`, V from the latest upstream source with Witty's CI patches, and the Linux dependencies listed in the CI workflow. [V compiler setup](.github/scripts/install-v.sh) · [Linux dependencies](.github/workflows/ci.yml)

To patch and rebuild an existing V checkout, run `make patch-v`, or `make patch-v V=/path/to/v/v`. Without the patches, C compilation fails with `unknown type name '_fn_ptr_...'` errors.

Run this command from the repository root.

```sh
make
```

The build fetches a pinned upstream UI2 revision and builds its native libraries before compiling Witty. It includes the bundled glslang shader compiler. The `libslang-devel` package provides the separate S-Lang library.

For a source-only check, run `make check`. To call the build driver directly, run the following command.

```sh
VFLAGS='-cc clang' v -path "$PWD|@vlib|@vmodules" run tools/build install
```

Run the installed application with `./v-out/bin/witty`.

## Building on macOS and Windows

The desktop app uses UI2 on macOS, Windows, and Linux. Run `make` with the latest V compiler set up by CI and the build dependencies from the corresponding job. On Windows, use Git Bash with the MinGW toolchain and Clang on `PATH`. The Windows terminal window requires an OpenGL 4.3 driver.

The macOS bundle installs to `v-out/Witty.app`. The Windows desktop executable installs to `v-out/bin/witty.exe`. The Windows release also provides a separate `libwitty-vt.dll` archive for embedders.

## Capturing the terminal

Witty saves the rendered terminal viewport at backing-pixel resolution and exits.
On macOS, the UI2 app opens a window and writes a Display P3 PNG without requesting Screen Recording permission.

```sh
./Witty.app/Contents/MacOS/witty --screenshot=/tmp/witty.png -e /bin/ls -G
```

On Linux, capture reads the terminal surface at the configured grid size. Run it on a desktop or use Xvfb for automation.

```sh
xvfb-run -a ./v-out/bin/witty --screenshot=/tmp/witty.png -e /bin/ls --color=always
```

Set `SCREENSHOT_SETTLE_SECONDS` to change the default two-second wait before capture.

The [render comparison probes](build_support/reference_probes/render_parity/README.md) replay common workloads and compare Witty’s screenshots with freshly captured Ghostty windows on Linux and recorded Ghostty reference hashes on macOS.
