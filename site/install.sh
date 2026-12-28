#!/bin/sh
# Prism, a liquid glass desktop for Linux: https://prism.chteau.bzh
#   curl -fsSL https://prism.chteau.bzh/install.sh | sh
# Downloads a release, checks it, then runs its installer with sudo. Your current desktop stays installed.
# It becomes your login screen too; to keep the one you have, end the command with: | sh -s -- session
# To remove it later: sudo /opt/prism/install.sh undo
set -eu
VERSION=0.1.0
SHA256=7e88f5adab7459cfbaa228b2a47ec6e01c4a386ced38ed09f6454111315aad74
URL="${PRISM_URL:-https://github.com/chteau/prism-shell/releases/download/v$VERSION/prism-$VERSION-x86_64.tar.xz}"

die() { echo "Prism: $*" >&2; exit 1; }
main() {
  [ "$(uname -s) $(uname -m)" = "Linux x86_64" ] || die "this needs Linux on x86-64."
  glibc="$(getconf GNU_LIBC_VERSION 2> /dev/null | cut -d' ' -f2)"
  [ -n "$glibc" ] && [ "$(printf '%s\n' 2.39 "$glibc" | sort -V | head -1)" = 2.39 ] || die "this system is too old for it, or does not use glibc (it needs 2.39 or newer: Ubuntu 24.04, Debian 13, Fedora 40, Arch, openSUSE Tumbleweed)."
  [ -d /run/systemd/system ] || die "this needs systemd."
  for tool in curl tar xz sha256sum; do command -v "$tool" > /dev/null || die "$tool is missing; install it first."; done
  if [ "$(id -u)" = 0 ]; then sudo=; else sudo=sudo; command -v sudo > /dev/null || die "sudo is missing."; fi
  dir="$(mktemp -d)"; trap 'rm -rf "$dir"' EXIT; trap 'exit 1' INT TERM
  echo "Downloading Prism $VERSION (about 80 MB)..."
  curl -fL --progress-bar -o "$dir/prism.tar.xz" "$URL" || die "the download failed."
  echo "$SHA256  $dir/prism.tar.xz" | sha256sum -c - > /dev/null 2>&1 || die "the download is damaged or not the expected file; nothing was installed."
  tar xJf "$dir/prism.tar.xz" -C "$dir"
  $sudo "$dir/prism/install.sh" "${1:-all}" < /dev/null
}
main "$@" # last, so a download cut short does nothing
