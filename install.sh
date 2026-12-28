#!/usr/bin/env bash
# sudo ./install.sh session        adds "Prism" to the login screen's session list
# sudo ./install.sh login          makes Prism the login screen (your current one stays installed)
# sudo ./install.sh undo-login     goes back to the login screen you had
# sudo ./install.sh undo-session   removes Prism (run undo-login first)
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
[ "$(id -u)" = 0 ] || { echo "Run with sudo."; exit 1; }
. ./session/install-show
DM=/etc/systemd/system/display-manager.service
PREVIOUS=/etc/greetd/prism-previous # the login screen's service, then its program
command -v apt-get > /dev/null || { echo "Prism's installer needs Ubuntu 24.04 or something based on it."; exit 1; }
SESSION=/usr/share/wayland-sessions/prism.desktop
case "${1:-}" in
session)
  src=.; [ -d dist ] && src=dist
  [ -x "$src/bin/niri" ] || { echo "Run ./package.sh first."; exit 1; }
  show_banner
  step "Gathering light" apt-get install -y swaylock policykit-1-gnome wl-clipboard fd-find imagemagick playerctl python3 libopengl0 libegl1 libgl1-mesa-dri libxcb-cursor0 libxkbcommon-x11-0 libglib2.0-bin gsettings-desktop-schemas gtk-update-icon-cache xdg-utils xdg-desktop-portal-gtk xdg-desktop-portal-gnome gnome-keyring
  [ -e /snap/bin/ghostty ] || command -v ghostty > /dev/null || step "Fetching the terminal" snap install ghostty --classic || echo "Ghostty, the terminal, could not be installed: see https://ghostty.org/docs/install"
  cut_glass() { rm -rf /opt/prism.new && cp -r "$src" /opt/prism.new && chown -R root:root /opt/prism.new && chmod -R go-w,a+rX /opt/prism.new; }
  step "Cutting the glass" cut_glass
  rm -rf /opt/prism; mv /opt/prism.new /opt/prism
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
  rainbow "Installed."; echo "Log out, pick Prism in the login screen's session menu (the gear on GNOME's), and log in." ;;
login)
  [ -f "$SESSION" ] || { echo "Run '$0 session' first, and log in to Prism once."; exit 1; }
  # Masked while installing, so the package cannot take over the screen you are using.
  systemctl mask greetd.service; trap 'systemctl unmask greetd.service' EXIT
  show_banner
  step "Opening the front door" apt-get install -y greetd xinit
  user="$(getent passwd _greetd greetd greeter | head -1 | cut -d: -f1)"
  [ -n "$user" ] || { echo "No greeter user found; your login screen was left in place."; exit 1; }
  [ -f /etc/greetd/config.toml.orig ] || cp /etc/greetd/config.toml /etc/greetd/config.toml.orig
  printf '[terminal]\nvt = 1\n\n[default_session]\ncommand = "/opt/prism/prism greeter"\nuser = "%s"\n' "$user" > /etc/greetd/config.toml
  grep -q pam_gnome_keyring /etc/pam.d/greetd || printf 'auth optional pam_gnome_keyring.so\nsession optional pam_gnome_keyring.so auto_start\n' >> /etc/pam.d/greetd
  systemctl unmask greetd.service; trap - EXIT
  unit="$(systemctl show -p FragmentPath --value greetd.service)"
  [ -f "$unit" ] || { echo "greetd.service not found; your login screen was left in place."; exit 1; }
  [ "$(readlink -f "$DM")" = "$(readlink -f "$unit")" ] || { readlink -f "$DM"; cat /etc/X11/default-display-manager; } > "$PREVIOUS" 2>/dev/null || true
  ln -sfn "$unit" "$DM"; echo /usr/bin/greetd > /etc/X11/default-display-manager; systemctl daemon-reload
  rainbow "Done."; echo "Prism is the login screen from the next restart."
  echo "If it fails: Ctrl+Alt+F3, log in, then: sudo /opt/prism/install.sh undo-login && sudo reboot" ;;
undo-login)
  # GDM (GNOME), SDDM (KDE), LightDM: whichever was there before.
  { read -r unit && read -r program; } < "$PREVIOUS" 2>/dev/null || { unit=/lib/systemd/system/gdm3.service; program=/usr/sbin/gdm3; }
  [ -f "$unit" ] || { echo "$unit is missing; nothing changed."; exit 1; }
  ln -sfn "$unit" "$DM"; echo "$program" > /etc/X11/default-display-manager; systemctl daemon-reload
  echo "$(basename "$unit" .service) is the login screen again from the next restart." ;;
undo-session)
  [ "$(cat /etc/X11/default-display-manager 2>/dev/null)" != /usr/bin/greetd ] || { echo "Run undo-login first."; exit 1; }
  rm -rf /opt/prism "$SESSION" /usr/share/applications/prism-{files,terminal}.desktop /usr/share/icons/hicolor/256x256/apps/prism-{files,terminal}.png /usr/share/icons/Prism{,-Mono} /usr/local/bin/prism /etc/systemd/user/niri.service /etc/systemd/user/niri-shutdown.target /etc/nvidia/nvidia-application-profiles-rc.d/50-niri.json /usr/share/xdg-desktop-portal/niri-portals.conf
  echo "Prism removed." ;;
*) sed -n 2,5p "$0"; exit 1 ;;
esac
