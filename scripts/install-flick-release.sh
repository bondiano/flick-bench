#!/usr/bin/env bash
# Installs a released Flick (flick + flick-vm) into ./.flick/release and
# exports FLICK, FLICK_VM and FLICK_LABEL to GITHUB_ENV when it is set.
# Usage: scripts/install-flick-release.sh [vX.Y.Z]   (default: the latest release)
set -euo pipefail
repo=bondiano/flick-lang
tag=${1:-$(gh release view --repo "$repo" --json tagName -q .tagName)}
case "$(uname -s)-$(uname -m)" in
  Linux-x86_64) target=x86_64-unknown-linux-gnu ext=tar.gz ;;
  Linux-aarch64) target=aarch64-unknown-linux-gnu ext=tar.gz ;;
  Darwin-arm64) target=aarch64-apple-darwin ext=tar.gz ;;
  Darwin-x86_64) target=x86_64-apple-darwin ext=tar.gz ;;
  MINGW*-x86_64|MSYS*-x86_64|CYGWIN*-x86_64) target=x86_64-pc-windows-msvc ext=zip ;;
  MINGW*-aarch64|MSYS*-aarch64|CYGWIN*-aarch64) target=aarch64-pc-windows-msvc ext=zip ;;
  *) echo "unsupported platform $(uname -s)-$(uname -m)" >&2; exit 1 ;;
esac
dir=$PWD/.flick/release
mkdir -p "$dir"
asset=flick-$target.$ext
gh release download "$tag" --repo "$repo" --dir "$dir" --clobber -p "$asset" -p "$asset.sha256"
(cd "$dir" && sha256sum -c "$asset.sha256" 2>/dev/null || shasum -a 256 -c "$asset.sha256")
if [ "$ext" = zip ]; then
  (cd "$dir" && { unzip -oq "$asset" 2>/dev/null || powershell -NoProfile -Command "Expand-Archive -Force '$asset' ."; })
else
  tar -xzf "$dir/$asset" -C "$dir"
fi
exe=""; [ "$ext" = zip ] && exe=.exe
"$dir/flick$exe" --version
version=${tag#v}
npm install --no-save --silent "@flick-lang/runtime@$version"
if [ -n "${GITHUB_ENV:-}" ]; then
  { echo "FLICK=$dir/flick$exe"; echo "FLICK_VM=$dir/flick-vm$exe"; echo "FLICK_LABEL=release $tag"; } >> "$GITHUB_ENV"
fi
echo "FLICK=$dir/flick$exe FLICK_VM=$dir/flick-vm$exe"
