#!/usr/bin/env bash
# Builds Flick from a flick-lang ref into ./.flick/main: the compiler and VM
# binaries, the std packages, the backend components and a packed JS runtime.
# Usage: scripts/build-flick-main.sh [ref]   (default: main)
# FLICK_SRC=<checkout> builds an existing checkout as it is instead of cloning.
set -euo pipefail
ref=${1:-main}
out=$PWD/.flick/main
src=${FLICK_SRC:-$PWD/.flick/src}
rm -rf "$out" && mkdir -p "$out/bin"
if [ -z "${FLICK_SRC:-}" ]; then
  if [ ! -d "$src/.git" ]; then
    # The Rust cache may already have restored $src/target, so clone beside it
    # and move only the repository in.
    rm -rf "$src.clone"
    git clone --quiet --no-checkout --filter=blob:none https://github.com/bondiano/flick-lang "$src.clone"
    mkdir -p "$src" && mv "$src.clone/.git" "$src/.git" && rm -rf "$src.clone"
  fi
  git -C "$src" fetch --quiet origin "$ref"
  git -C "$src" checkout --quiet --force --detach FETCH_HEAD
fi
exe=""; case "$(uname -s)" in MINGW*|MSYS*|CYGWIN*) exe=.exe ;; esac
(cd "$src" && cargo build --release --locked -p flick -p flick-vm --bin flick --bin flick-vm)
cp "$src/target/release/flick$exe" "$src/target/release/flick-vm$exe" "$out/bin/"
cp -R "$src/packages" "$out/packages"
rm -rf "$out"/packages/*/node_modules
mkdir -p "$out/backends"
for b in "$src"/backends/*/; do
  name=$(basename "$b")
  [ -d "$b/package" ] && mkdir -p "$out/backends/$name" && cp -R "$b/package" "$out/backends/$name/"
done
(cd "$src" && pnpm install --frozen-lockfile --silent --filter @flick-lang/runtime... && pnpm -C runtime build && cd runtime && pnpm pack --pack-destination "$out")
git -C "$src" rev-parse --short HEAD > "$out/REVISION"
echo "built Flick $(cat "$out/REVISION") into $out"
