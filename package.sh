#!/usr/bin/env bash
# Collects a relocatable copy of Prism into dist/: no build files, no absolute library paths.
set -euo pipefail
cd "$(dirname "$0")"; T=.toolchain; Q=$T/qt/6.10.3/gcc_64; PE="$PWD/$T/sysroot/usr/bin/patchelf"
make -s; rm -rf dist; mkdir -p dist/{bin,lib,qt,tools}
cp $T/quickshell/bin/quickshell $T/niri/bin/* dist/bin/; strip dist/bin/*
cp -r $Q/plugins $Q/qml dist/qt/; cp -r shell session greeter prism install.sh dist/; cp tools/fullscreen-watch dist/tools/
rm -rf dist/qt/plugins/sqldrivers; find dist/qt \( -name '*.debug' -o -name '*.a' -o -name '*.o' \) -delete
# Libraries that come from the private toolchain, for the programs and every Qt plugin.
{ echo dist/bin/quickshell; echo dist/bin/niri; find dist/qt -name '*.so'; } \
  | LD_LIBRARY_PATH="$PWD/$Q/lib" xargs ldd 2>/dev/null | grep -oE "=> $PWD/$T/[^ ]+" | cut -c4- | sort -u | while read -r l; do cp -L "$l" dist/lib/; done
for f in dist/bin/quickshell dist/bin/niri; do "$PE" --set-rpath '$ORIGIN/../lib' "$f"; done
for f in dist/lib/*; do "$PE" --set-rpath '$ORIGIN' "$f"; done
find dist/qt -name '*.so' | while read -r f; do "$PE" --set-rpath "\$ORIGIN/$(realpath --relative-to="$(dirname "$f")" dist/lib)" "$f"; done
printf '[Paths]\nPrefix=../qt\n' > dist/bin/qt.conf
# Compilers leave the builder's home folder in the programs: blank it, same length.
HOME_BLANK="/home/$(printf '%*s' $((${#HOME} - 6)) '' | tr ' ' x)"; case $HOME in /home/*) sed -i "s|$HOME/|$HOME_BLANK/|g" dist/bin/{niri,quickshell,xwayland-satellite} ;; esac
cp LICENSE README.md dist/; convert -size 1920x1080 gradient:'#2a1f45-#0b0b12' dist/greeter/plain.png
du -sh dist
# ./package.sh release: the archive that site/install.sh downloads.
if [ "${1:-}" = release ]; then
  v="$(sed -n 's/^VERSION=//p' site/install.sh)"; a="prism-$v-x86_64.tar.xz"
  XZ_OPT='-9 -T0' tar cJf "$a" --owner=0 --group=0 --transform 's/^dist/prism/' dist
  sed -i "s/^SHA256=.*/SHA256=$(sha256sum "$a" | cut -d' ' -f1)/" site/install.sh; ls -lh "$a"
fi
