#!/usr/bin/env bash
set -euo pipefail

# Build the current upstream V, using its own bootstrap for vc and TinyCC.
temp_root="$RUNNER_TEMP"
if [[ "$RUNNER_OS" == Windows ]]; then
  temp_root=$(cygpath -u "$temp_root")
fi
v_root=$(mktemp -d "$temp_root/v.XXXXXX")
git clone --quiet --depth 1 https://github.com/vlang/v.git "$v_root"
git -C "$v_root" log -1 --format='V source %H'

script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
apply_patch() {
  local patch="$script_dir/../patches/$1.patch"
  if git -C "$v_root" apply --reverse --check "$patch" 2>/dev/null; then
    return
  fi
  git -C "$v_root" apply "$patch"
}

apply_patch v-gg-render-buffers
apply_patch v-gg-grow-text-atlas
apply_patch v-gg-load-swapchain
apply_patch v-gg-defer-font-init
apply_patch v-sokol-macos-hidden-window
if [[ "$RUNNER_OS" != Windows ]]; then
  # V emits some callback typedefs after their structs and can drop optional enum typedefs.
  apply_patch v-c-declarations
fi
if [[ "$RUNNER_OS" == macOS ]]; then
  # Backport vlang/v@533482141e for the progress tint's linear sRGB conversion.
  apply_patch v-image-color-oklab
  apply_patch v-sokol-metal-formats
  apply_patch v-sokol-metal-shader-stages
  apply_patch v-sokol-metal-command-buffer
  apply_patch v-sokol-metal-inline-uniforms
  apply_patch v-sokol-macos-view-opacity
fi
if [[ "$RUNNER_OS" == Linux ]]; then
  apply_patch v-sokol-gl-contexts
fi

unset VEXE
if [[ "$RUNNER_OS" == Windows ]]; then
  (cd "$v_root" && cmd.exe //d //c 'makev.bat -gcc')
  v_root=$(cygpath -am "$v_root")
  v_exe="$v_root/v.exe"
else
  make -C "$v_root" CC=clang VFLAGS='-cc clang'
  v_exe="$v_root/v"
fi

"$v_exe" version
echo "VEXE=$v_exe" >> "$GITHUB_ENV"
echo "$v_root" >> "$GITHUB_PATH"
