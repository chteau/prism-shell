#!/usr/bin/env bash
# Downloads everything Prism is built from into .toolchain (about 2 GB). Nothing is installed on the system.
# Needs Ubuntu 24.04 or something based on it, uv (https://docs.astral.sh/uv/) and the packages listed in the README.
set -euo pipefail
cd "$(dirname "$0")"; mkdir -p .toolchain; cd .toolchain
clone() { [ -d "$3" ] || git -c advice.detachedHead=false clone -q --depth 1 -b "$2" "https://github.com/$1" "$3"; }
clone quickshell-mirror/quickshell v0.3.2 qs-src & a=$!
clone niri-wm/niri v26.04 niri-src & b=$!
if [ ! -d lucide ]; then mkdir lucide; curl -LsSf https://registry.npmjs.org/lucide-static/-/lucide-static-1.96.0.tgz | tar xz -C lucide; fi
if [ ! -d simple-icons ]; then # the older release still has a few logos the new one dropped
  mkdir -p simple-icons/{new,old}
  curl -LsSf https://registry.npmjs.org/simple-icons/-/simple-icons-16.42.0.tgz | tar xz -C simple-icons/new
  curl -LsSf https://registry.npmjs.org/simple-icons/-/simple-icons-11.0.0.tgz | tar xz -C simple-icons/old
fi
clone Supreeeme/xwayland-satellite v0.8.3 xwls-src & c=$!
if [ ! -d sysroot ]; then
  # Development files that Ubuntu's own packages would otherwise put in /usr.
  mkdir -p debs sysroot.new
  (cd debs && apt-get download libcli11-dev libdisplay-info-dev libdisplay-info1 libdrm-dev libevdev-dev libgbm-dev libinput-dev \
    libjemalloc-dev libjemalloc2 libmtdev-dev libpam0g-dev libpciaccess-dev libpipewire-0.3-dev libseat-dev libseat1 libspa-0.2-dev \
    libsystemd-dev libudev-dev libwacom-dev libxcb-cursor-dev libxcb-image0-dev libxcb-render-util0-dev libxcb-render0-dev \
    libxcb-shm0-dev libxcb-util-dev patchelf spirv-tools)
  for d in debs/*.deb; do dpkg-deb -x "$d" sysroot.new; done
  # These links expect the library beside them, but it is the system's: without this the linker takes the static copy.
  sys=/usr/lib/x86_64-linux-gnu
  for l in sysroot.new$sys/*.so; do
    [ -e "$l" ] && continue
    for real in "$sys/$(basename "$l")".*; do [ -e "$real" ] && ln -sfn "$real" "$l" && break; done
  done
  rm -r debs; mv sysroot.new sysroot
fi
[ -x qt/6.10.3/gcc_64/bin/qmake ] || uvx --python 3.12 --from aqtinstall aqt install-qt linux desktop 6.10.3 linux_gcc_64 -m qtshadertools -O "$PWD/qt"
[ -f qt/6.10.3/gcc_64/plugins/imageformats/libqwebp.so ] || uvx --python 3.12 --from aqtinstall aqt install-qt linux desktop 6.10.3 linux_gcc_64 -m qtimageformats --noarchives -O "$PWD/qt"
[ -d qt/6.10.3/gcc_64/qml/QtQuick3D ] || uvx --python 3.12 --from aqtinstall aqt install-qt linux desktop 6.10.3 linux_gcc_64 -m qtmultimedia qtquick3d qtquicktimeline --noarchives -O "$PWD/qt"
wait $a; wait $b; wait $c
echo "Ready. Next: ./build-niri.sh && ./build-quickshell.sh && ./package.sh"
