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
# What makes this copy yours: the login screen's wallpaper, picture, name, monitors and keyboard.
wall="$(gsettings get org.gnome.desktop.background picture-uri-dark 2>/dev/null | tr -d "'" | sed 's|file://||')" || true
[ -f "$wall" ] || { wall=dist/greeter/plain.png; convert -size 1920x1080 gradient:'#2a1f45-#0b0b12' "$wall"; }
session/soften "$wall" dist/greeter/wallpaper
grep -E '^(input|output) .*\}$' "$HOME/.config/prism/niri.kdl" > dist/greeter/local.kdl 2>/dev/null || true
for f in "$HOME/.face" "/var/lib/AccountsService/icons/$(id -un)"; do [ -f "$f" ] && cp "$f" dist/greeter/avatar && break; done
id -un > dist/greeter/user
du -sh dist
