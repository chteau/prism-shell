#!/usr/bin/env bash
# sudo ./install.sh all            both of these:
# sudo ./install.sh session        adds "Prism" to the login screen's session list
# sudo ./install.sh login          makes Prism the login screen (your current one stays installed)
# sudo ./install.sh undo           removes everything:
# sudo ./install.sh undo-login     goes back to the login screen you had
# sudo ./install.sh undo-session   removes Prism (run undo-login first)
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
[ "$(id -u)" = 0 ] || { echo "Run with sudo."; exit 1; }
. ./session/install-show
DM=/etc/systemd/system/display-manager.service
PREVIOUS=/etc/greetd/prism-previous # what the login screen was: its service, its program, the default target
# The same things under each distribution's names: what Prism runs on, then what the login screen needs.
if command -v pacman > /dev/null; then
  get() { pacman -S --needed --noconfirm "$@"; }; STALE="If a download was not found, update first: sudo pacman -Syu"
  NEEDS="swaylock polkit-gnome wl-clipboard wf-recorder wtype cava qrencode tesseract tesseract-data-eng python-gobject poppler ffmpeg libpulse libnotify fd imagemagick playerctl file python libglvnd mesa xcb-util xcb-util-cursor xcb-util-wm xcb-util-image xcb-util-keysyms xcb-util-renderutil libxkbcommon-x11 libinput pipewire pango gtk3 libcups seatd xorg-xwayland glib2 gsettings-desktop-schemas gtk-update-icon-cache xdg-utils xdg-desktop-portal-gtk xdg-desktop-portal-gnome gnome-keyring"
  DOOR="greetd greetd-agreety xorg-xinit"
elif command -v dnf > /dev/null; then
  get() { dnf install -y "$@"; }
  NEEDS="swaylock mate-polkit wl-clipboard wf-recorder wtype cava qrencode tesseract python3-gobject poppler-utils /usr/bin/ffmpeg pulseaudio-utils libnotify fd-find ImageMagick playerctl file python3 libglvnd-opengl libglvnd-egl libglvnd-glx mesa-dri-drivers mesa-libgbm xcb-util xcb-util-cursor xcb-util-wm xcb-util-image xcb-util-keysyms xcb-util-renderutil libxkbcommon-x11 libwayland-cursor libwayland-egl libinput pipewire-libs pango gtk3 cups-libs xorg-x11-server-Xwayland glib2 gsettings-desktop-schemas gtk-update-icon-cache xdg-utils xdg-desktop-portal-gtk xdg-desktop-portal-gnome gnome-keyring gnome-keyring-pam"
  DOOR="greetd xorg-x11-xinit"
elif command -v zypper > /dev/null; then
  get() { zypper --non-interactive install --no-recommends "$@"; }
  NEEDS="swaylock polkit-gnome wl-clipboard wf-recorder wtype cava qrencode tesseract-ocr tesseract-ocr-traineddata-eng python3-gobject poppler-tools ffmpeg pulseaudio-utils libnotify-tools fd ImageMagick playerctl file python3 libglvnd Mesa-dri libgbm1 libxcb-cursor0 libxcb-icccm4 libxcb-image0 libxcb-keysyms1 libxcb-render-util0 libxcb-shape0 libgthread-2_0-0 libxcb-util1 libxcb-xkb1 libX11-xcb1 libxkbcommon-x11-0 libwayland-server0 libwayland-client0 libwayland-cursor0 libwayland-egl1 libinput10 libpipewire-0_3-0 libpango-1_0-0 libgtk-3-0 libcups2 xwayland glib2-tools gsettings-desktop-schemas gtk3-tools xdg-utils xdg-desktop-portal-gtk xdg-desktop-portal-gnome gnome-keyring gnome-keyring-pam"
  DOOR="greetd greetd-agreety xinit"
elif command -v apt-get > /dev/null; then
  get() { apt-get install -y --no-install-recommends "$@"; } # recommended packages would bring all of GNOME; STALE="If a package was not found, refresh the list first: sudo apt update"
  NEEDS="swaylock mate-polkit wl-clipboard wf-recorder wtype cava qrencode tesseract-ocr python3-gi poppler-utils ffmpeg pulseaudio-utils libnotify-bin fd-find imagemagick playerctl file python3 libopengl0 libegl1 libgl1 libgl1-mesa-dri libgbm1 libxcb-cursor0 libxcb-icccm4 libxcb-image0 libxcb-keysyms1 libxcb-render-util0 libxcb-shape0 libxcb-util1 libxkbcommon-x11-0 libwayland-cursor0 libwayland-egl1 libinput10 libpipewire-0.3-0t64 libpangocairo-1.0-0 libgtk-3-0t64 libcups2t64 xwayland libglib2.0-bin gsettings-desktop-schemas gtk-update-icon-cache xdg-utils xdg-desktop-portal-gtk xdg-desktop-portal-gnome gnome-keyring libpam-gnome-keyring"
  DOOR="greetd xinit"
else echo "Prism's installer knows apt, pacman, dnf and zypper, and found none of them."; exit 1; fi
mkdir -p /usr/share/wayland-sessions /usr/share/applications /etc/systemd/user 2> /dev/null && [ -w /usr/share ] || { echo "/usr is read-only on this system, so Prism cannot be installed."; exit 1; }
fetch() { get "$@" || { echo "${STALE:-}"; return 1; }; }
terminal() { # Ghostty where it is packaged, else foot
  [ ! -e /snap/bin/ghostty ] && ! command -v ghostty > /dev/null || return 0
  if command -v snap > /dev/null && snap install ghostty --classic; then return 0; fi
  get ghostty || get foot
}
DEBIAN=/etc/X11/default-display-manager # Debian and Ubuntu note the login screen here as well
SESSION=/usr/share/wayland-sessions/prism.desktop
ours() { [ "$(basename "$(readlink -f "$DM")")" = greetd.service ] && grep -qs /opt/prism /etc/greetd/config.toml; }
# The login screen shows your name, picture, wallpaper, monitors and keyboard. Read with your own rights, not root's.
make_yours() { # folder
  local g="$1/greeter" me="${SUDO_USER:-}" home wall f
  [ -n "$me" ] && [ "$me" != root ] || me="$(getent passwd 1000 | cut -d: -f1)"
  [ -n "$me" ] || { cp "$g/plain.png" "$g/wallpaper"; cp "$g/plain.png" "$g/wallpaper-plain"; echo root > "$g/user"; return 0; }
  home="$(getent passwd "$me" | cut -d: -f6)"; as_me() { runuser -u "$me" -- env HOME="$home" "$@"; }
  echo "$me" > "$g/user"
  as_me cat "$home/.config/prism/niri.kdl" 2> /dev/null | grep -E '^(input|output) .*\}$' > "$g/local.kdl" || true
  for f in "$home/.face" "/var/lib/AccountsService/icons/$me"; do as_me cat "$f" > "$g/avatar" 2> /dev/null && [ -s "$g/avatar" ] && break; rm -f "$g/avatar"; done
  wall="$(as_me gsettings get org.gnome.desktop.background picture-uri-dark 2> /dev/null | tr -d "'" | sed 's|^file://||')" || true
  as_me cat "$wall" > "$g/picture" 2> /dev/null && [ -s "$g/picture" ] || cp "$g/plain.png" "$g/picture"
  "$1/session/soften" "$g/picture" "$g/wallpaper" 2> /dev/null || "$1/session/soften" "$g/plain.png" "$g/wallpaper"
  rm -f "$g/picture"; chmod -R go-w,a+rX "$g"
}
add_session() {
  src=.; [ -d dist ] && src=dist
  [ -x "$src/bin/niri" ] || { echo "Run ./package.sh first."; exit 1; }
  step "Gathering light" fetch $NEEDS
  step "Fetching the terminal" terminal || echo "No terminal could be installed; Prism works best with Ghostty: https://ghostty.org/docs/install"
  cut_glass() { rm -rf /opt/prism.new && cp -r "$src" /opt/prism.new && chown -R root:root /opt/prism.new && chmod -R go-w,a+rX /opt/prism.new; }
  step "Cutting the glass" cut_glass
  make_yours /opt/prism.new
  # Swapped in one go: a Prism that is running never sees the folder missing.
  if [ -d /opt/prism ]; then python3 -I -c 'import ctypes, sys
if ctypes.CDLL(None).renameat2(-100, b"/opt/prism.new", -100, b"/opt/prism", 2): sys.exit(1)' || { rm -rf /opt/prism; mv /opt/prism.new /opt/prism; }
  else mv /opt/prism.new /opt/prism; fi
  rm -rf /opt/prism.new
  if command -v selinuxenabled > /dev/null && selinuxenabled; then restorecon -RF /opt/prism; chcon -R -t bin_t /opt/prism/prism /opt/prism/greeter/choices /opt/prism/shell /opt/prism/session; fi
  ln -sf /opt/prism/prism /usr/local/bin/prism
  install -m644 /opt/prism/session/niri.service /opt/prism/session/niri-shutdown.target /etc/systemd/user/
  sed -i 's|^ExecStart=.*|ExecStart=/opt/prism/bin/niri --session|' /etc/systemd/user/niri.service
  install -Dm644 /opt/prism/session/niri-portals.conf /usr/share/xdg-desktop-portal/niri-portals.conf
  install -m644 /opt/prism/session/prism-{files,terminal}.desktop /usr/share/applications/
  polish() { rm -rf /usr/share/icons/Prism{,-Mono} && cp -r /opt/prism/session/icons/Prism{,-Mono} /usr/share/icons/; }
  step "Polishing 700 icons" polish
  for t in Prism{,-Mono}; do gtk-update-icon-cache -qf /usr/share/icons/$t || true; done
  rm -f /usr/share/icons/hicolor/scalable/apps/prism-{files,terminal}.svg
  install -Dm644 -t /usr/share/icons/hicolor/256x256/apps /opt/prism/session/icons/Prism/256x256/apps/prism-{files,terminal}.png
  # Without this, the NVIDIA driver keeps up to 1 GB of VRAM in the compositor's buffer pool.
  install -Dm644 /opt/prism/session/nvidia-niri.json /etc/nvidia/nvidia-application-profiles-rc.d/50-niri.json
  printf '[Desktop Entry]\nName=Prism\nComment=Liquid glass desktop\nExec=/opt/prism/prism session\nType=Application\nDesktopNames=niri\n' > "$SESSION"
}
add_login() {
  [ -f "$SESSION" ] || { echo "Run '$0 session' first."; exit 1; }
  # Masked while installing, so the package cannot take over the screen you are using.
  systemctl mask greetd.service; trap 'systemctl unmask greetd.service' EXIT
  step "Opening the front door" fetch $DOOR
  user="$({ getent passwd _greetd greetd greeter || true; } | head -1 | cut -d: -f1)" # getent fails unless all three exist
  [ -n "$user" ] || { echo "No greeter user found; your login screen was left in place."; exit 1; }
  systemctl unmask greetd.service; trap - EXIT
  unit="$(systemctl show -p FragmentPath --value greetd.service)"
  [ -f "$unit" ] || { echo "greetd.service not found; your login screen was left in place."; exit 1; }
  mkdir -p /etc/greetd
  if ! ours; then # remember what was there
    { if [ -e "$DM" ]; then readlink -f "$DM"; else echo none; fi; cat "$DEBIAN" 2> /dev/null || echo none; systemctl get-default; } > "$PREVIOUS"
    if [ -f /etc/greetd/config.toml ]; then cp /etc/greetd/config.toml /etc/greetd/config.toml.orig; fi
  fi
  printf '[terminal]\nvt = 1\n\n[default_session]\ncommand = "/opt/prism/prism greeter"\nuser = "%s"\n' "$user" > /etc/greetd/config.toml
  # Some distributions keep the login rules in /usr/lib: never write a file here that lacks them.
  [ -f /etc/pam.d/greetd ] || [ ! -f /usr/lib/pam.d/greetd ] || cp /usr/lib/pam.d/greetd /etc/pam.d/greetd
  # Pop!_OS has none at all.
  if [ ! -f /etc/pam.d/greetd ] && [ -f /etc/pam.d/common-auth ]; then printf '@include common-auth\n@include common-account\n@include common-session\n@include common-password\n' > /etc/pam.d/greetd; fi
  if [ -f /etc/pam.d/greetd ] && ! grep -q pam_gnome_keyring /etc/pam.d/greetd; then printf 'auth optional pam_gnome_keyring.so\nsession optional pam_gnome_keyring.so auto_start\n' >> /etc/pam.d/greetd; fi
  ln -sfn "$unit" "$DM"; [ ! -e "$DEBIAN" ] || echo /usr/bin/greetd > "$DEBIAN"
  systemctl set-default graphical.target > /dev/null 2>&1; systemctl daemon-reload
  echo "If the login screen ever fails: Ctrl+Alt+F3, log in, then: sudo /opt/prism/install.sh undo-login && sudo reboot"
}
undo_login() {
  ours || { echo "Prism is not the login screen."; return 0; }
  # GDM (GNOME), SDDM (KDE), LightDM, or none: whatever was there before.
  { read -r unit; read -r program; read -r target; } < "$PREVIOUS" 2> /dev/null || true
  [ -n "${unit:-}" ] || { unit=/lib/systemd/system/gdm3.service; program=/usr/sbin/gdm3; }
  [ "$unit" = none ] || [ -f "$unit" ] || { echo "$unit is missing; nothing changed."; exit 1; }
  if [ "$unit" = none ] || [ "$unit" = "$DM" ]; then rm -f "$DM"; else ln -sfn "$unit" "$DM"; fi
  [ "${program:-none}" = none ] || echo "$program" > "$DEBIAN"
  [ -z "${target:-}" ] || systemctl set-default "$target" > /dev/null 2>&1
  if [ -f /etc/greetd/config.toml.orig ]; then mv /etc/greetd/config.toml.orig /etc/greetd/config.toml; else rm -f /etc/greetd/config.toml; fi
  rm -f "$PREVIOUS"; systemctl daemon-reload
  if [ "$unit" = none ]; then echo "No login screen from the next restart, as before."; else echo "$(basename "$unit" .service) is the login screen again from the next restart."; fi
}
undo_session() {
  ! ours || { echo "Run undo-login first."; exit 1; }
  rm -rf /opt/prism "$SESSION" /usr/share/applications/prism-{files,terminal}.desktop /usr/share/icons/hicolor/256x256/apps/prism-{files,terminal}.png /usr/share/icons/Prism{,-Mono} /usr/local/bin/prism /etc/systemd/user/niri.service /etc/systemd/user/niri-shutdown.target /etc/nvidia/nvidia-application-profiles-rc.d/50-niri.json /usr/share/xdg-desktop-portal/niri-portals.conf
  echo "Prism removed."
}
case "${1:-}" in
all) show_banner; add_session; add_login; rainbow "Restart, and Prism is there."; echo "To go back: sudo /opt/prism/install.sh undo" ;;
session) show_banner; add_session; rainbow "Installed."; echo "Log out, pick Prism in the login screen's session menu (the gear on GNOME's), and log in." ;;
login) show_banner; add_login; rainbow "Done."; echo "Prism is the login screen from the next restart." ;;
undo) undo_login; undo_session ;;
undo-login) undo_login ;;
undo-session) undo_session ;;
*) sed -n 2,7p "$0"; exit 1 ;;
esac
