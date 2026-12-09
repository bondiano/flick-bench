#!/usr/bin/env bash
# Points the runner at a Flick built by build-flick-main.sh (in ./.flick/main):
# exports FLICK, FLICK_VM, FLICK_STD_PATH, FLICK_BACKENDS_PATH and FLICK_LABEL
# to GITHUB_ENV when it is set, and installs its JS runtime.
set -euo pipefail
out=$PWD/.flick/main
exe=""; case "$(uname -s)" in MINGW*|MSYS*|CYGWIN*) exe=.exe ;; esac
npm install --no-save --silent "$out"/flick-lang-runtime-*.tgz
chmod +x "$out/bin/"* 2>/dev/null || true
lines=(
  "FLICK=$out/bin/flick$exe"
  "FLICK_VM=$out/bin/flick-vm$exe"
  "FLICK_STD_PATH=$out/packages/std"
  "FLICK_BACKENDS_PATH=$out/backends"
  "FLICK_LABEL=main $(cat "$out/REVISION")"
)
if [ -n "${GITHUB_ENV:-}" ]; then printf '%s\n' "${lines[@]}" >> "$GITHUB_ENV"; fi
printf 'export %q\n' "${lines[@]}"
