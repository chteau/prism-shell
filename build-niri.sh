#!/usr/bin/env bash
# Builds niri and xwayland-satellite into .toolchain/niri, without touching the system.
set -euo pipefail
T="$(cd "$(dirname "$0")" && pwd)/.toolchain"; S="$T/sysroot"; L="$S/usr/lib/x86_64-linux-gnu"
export PKG_CONFIG_PATH="$L/pkgconfig:$S/usr/share/pkgconfig" CPATH="$S/usr/include" LIBRARY_PATH="$L"
export BINDGEN_EXTRA_CLANG_ARGS="-I$S/usr/include" RUSTFLAGS="-L $L -C link-arg=-Wl,-rpath,$L"
mkdir -p "$T/niri/bin"
for p in niri xwayland-satellite; do
  src="$T/${p/#xwayland-satellite/xwls}-src"
  git -C "$src" diff --quiet && git -C "$src" apply "$T/../patches/$p"-*.patch
done
CARGO_TARGET_DIR="$T/niri-build" cargo build --release --locked -j10 --manifest-path "$T/niri-src/Cargo.toml" & n=$!
CARGO_TARGET_DIR="$T/xwls-build" cargo build --release --locked -j4 --manifest-path "$T/xwls-src/Cargo.toml" & x=$!
wait $x || { kill $n 2>/dev/null; exit 1; }
wait $n
cp "$T/niri-build/release/niri" "$T/xwls-build/release/xwayland-satellite" "$T/niri/bin/"
