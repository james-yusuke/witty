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

"$(dirname "${BASH_SOURCE[0]}")/patch-v.sh" "$v_root" "$RUNNER_OS"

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
