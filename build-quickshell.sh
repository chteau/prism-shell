#!/usr/bin/env bash
# Builds Quickshell against the private Qt in .toolchain, without touching the system.
set -euo pipefail
T="$(cd "$(dirname "$0")" && pwd)/.toolchain"
S="$T/sysroot"; Q="$T/qt/6.10.3/gcc_64"
NINJA="$(command -v ninja)"
export PATH="$S/usr/bin:/usr/bin:/bin"
export PKG_CONFIG_PATH="$S/usr/lib/x86_64-linux-gnu/pkgconfig:$S/usr/share/pkgconfig"
export CPATH="$S/usr/include" LIBRARY_PATH="$S/usr/lib/x86_64-linux-gnu"
# Fixes a crash when the default audio device goes away (seen at every login).
git -C "$T/qs-src" diff --quiet && git -C "$T/qs-src" apply "$T/../patches/"quickshell-*.patch
cmake -G Ninja -DCMAKE_MAKE_PROGRAM="$NINJA" -S "$T/qs-src" -B "$T/qs-build" -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_PREFIX_PATH="$Q;$S/usr" -DCMAKE_INSTALL_PREFIX="$T/quickshell" \
  -DCMAKE_BUILD_RPATH="$Q/lib;$S/usr/lib/x86_64-linux-gnu" -DCMAKE_INSTALL_RPATH="$Q/lib;$S/usr/lib/x86_64-linux-gnu" \
  -DDISTRIBUTOR="local (prism)" -DCRASH_HANDLER=OFF -DSERVICE_POLKIT=OFF
cmake --build "$T/qs-build" -j12
cmake --install "$T/qs-build"
