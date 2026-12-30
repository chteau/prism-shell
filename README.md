![Prism](docs/prism.png)

# Prism

**This is slop.** I made it for me, it works, it looks nice, and you can cry about it.

It is also a liquid glass desktop for Linux, for people who write code all day and play games all night. White light goes in, your desktop comes out.

[![The trailer: a glass prism splits a beam of light, then the desktop, its wallpaper and its icons](docs/trailer.webp)](docs/trailer.mp4)

*Click it for [the version with sound](docs/trailer.mp4).*

It replaces GNOME: a notch, a taskbar, notifications, desktop widgets, a lock screen, a login screen, a file manager. Underneath are [niri](https://github.com/niri-wm/niri) (the compositor, lightly patched) and [Quickshell](https://quickshell.org) (the toolkit).

> **Status:** young, and built for one machine: Pop!_OS 24.04, an NVIDIA card, two 1080p screens. It runs a real desktop every day, but expect rough edges on anything else. The installer and the login screen were tried on the other distributions in containers only, not on real machines. Keep your old session installed.

## What's in it

- **The notch**: launcher, projects, games, clipboard history, music, per-app volume, calendar and system stats, all in one place at the top.
- **A launcher that does more**: apps, files, sums (`12,5*(3+1)`) and project commands (`myapp build`).
- **Desktop widgets**: recent Claude Code conversations, time spent on code and on games, your Steam library, your projects, and the pull requests and issues waiting for you (through `gh`).
- **Game mode**: starts with your game, quiets notifications, restores your headset, gets out of the way.
- **Prism title bars**: cut-crystal window buttons on real, blurred glass, iridescent like an opal.
- **One icon family**: glass app tiles with their colours splitting at the edges, folders, files, and a single set of lines for every toolbar. About 200 other apps get their logo in white, on glass in their own colour; any app Prism does not know keeps its own icon, on matching glass.
- **A wallpaper like water**: the cursor leaves a wake that splits the light.
- **Refraction**: windows open and close as red, green and blue light travelling apart.
- **A drop-down terminal**, a wallpaper picker that recolours everything, a screenshot and screen recording tool (videos are made small enough to send), a file manager, and a lock screen that survives its own crashes.

Every effect has a switch in the system panel, or from a terminal:

```sh
prism effects                 # what is on
prism effects light off       # opening and closing animations
prism effects edges off       # spectrum outline on the focused window
prism effects ripple off      # wake in the wallpaper
prism effects icons off       # Prism icons in every app
prism effects mono on         # app icons without their colours
prism effects bars off        # Prism title bars in GTK apps (adds a marked block to ~/.config/gtk-*/gtk.css)
```

## Install

```sh
curl -fsSL https://prism.chteau.bzh/install.sh | sh
```

It works on Arch, Fedora, openSUSE Tumbleweed, Debian 13, Ubuntu 24.04 and what is built on them (Pop!_OS, Mint, Manjaro...), on x86-64 with systemd. It downloads Prism, checks it, and asks for your password to install it; [read it first](site/install.sh) if you like. Restart, and Prism is your login screen and your desktop.

Your old desktop stays installed: click the session's name in the top right corner of the login screen to switch. If the login screen ever fails, press `Ctrl+Alt+F3`, log in, and run `sudo /opt/prism/install.sh undo-login && sudo reboot`.

To keep the login screen you have, and pick Prism from its session menu instead:

```sh
curl -fsSL https://prism.chteau.bzh/install.sh | sh -s -- session
```

To remove Prism, run `prism effects bars off` and `prism effects icons off`, then `sudo /opt/prism/install.sh undo`.

### Build it yourself

You need Ubuntu 24.04 or something based on it, on x86-64, and about 15 GB of disk to build.

```sh
sudo apt install build-essential clang cmake ninja-build pkg-config git curl python3 imagemagick libglib2.0-bin libwayland-dev wayland-protocols libxkbcommon-dev libxkbcommon-x11-dev libpango1.0-dev libcairo2-dev libglib2.0-dev libegl-dev libgles-dev libgl-dev libvulkan-dev libx11-dev libxcb1-dev libxcb-cursor0 libdbus-1-dev libfontconfig-dev libpolkit-agent-1-dev librsvg2-bin libcli11-dev libdisplay-info-dev libdrm-dev libevdev-dev libgbm-dev libinput-dev libjemalloc-dev libmtdev-dev libpam0g-dev libpciaccess-dev libpipewire-0.3-dev libseat-dev libspa-0.2-dev libsystemd-dev libudev-dev libwacom-dev libxcb-cursor-dev libxcb-image0-dev libxcb-render-util0-dev libxcb-render0-dev libxcb-shm0-dev libxcb-util-dev spirv-tools
```

You also need [Rust](https://rustup.rs) and [uv](https://docs.astral.sh/uv/). Then:

```sh
./setup-toolchain.sh          # downloads the sources and a private Qt into .toolchain
./build-niri.sh
./build-quickshell.sh
./package.sh                  # collects it all into dist/
sudo dist/install.sh all      # the desktop and the login screen
```

### Coming from KDE or another desktop

Prism is a session of its own, not a theme: it sits next to KDE Plasma, GNOME or anything else, and you choose at login. It does not run inside them. KDE and other Qt apps keep their own title bars.

## Keys

`Super` is the Windows key.

| Keys | |
|---|---|
| `Super+A` or `Super+Space` | Launcher |
| `Super+P` / `Super+G` / `Super+C` | Projects / games / clipboard history |
| `Super+T` | Terminal |
| `` Super+` `` (`Super+²` on AZERTY) | Drop-down terminal |
| `Super+E` | Files |
| `Super+K` | Claude: every open conversation, what it is doing, and a line to reply |
| `Super+S` | Shelf: drop files on the notch, drag them out anywhere, make them smaller to send |
| `Super+D` | Scenes: save what is open, the wallpaper and the sound output under a name, and bring it all back later |
| `Super+Shift+F` | Focus for 25 minutes: everything but your window goes dark, the time left runs along the notch |
| `Super+Z` | Lens: a magnifying glass. Click copies a colour, drag measures and copies the text inside |
| `Super+B` | Phone link |
| `Space` in Files | Look inside a file without opening it: pictures, video, sound, code, PDF, 3D models |
| Throw a window at the side of the screen | It comes out of the next one |
| `Super+L` | Lock |
| `Super+Shift+N` | Night shift: a dim prism on black screens while the computer keeps working, screenshots included; again to wake up and read what Claude did meanwhile |
| `Super+Shift+S` or `Print` | Screenshot or video of an area or the whole screen; again to stop a video |
| `Super+Shift+W` | Wallpaper |
| `F11` or `Super+Up` | Fill the screen, with a small gap |
| `Super+F` | True fullscreen |
| `Super+Left` / `Super+Right` | Half of the screen |
| `Super+V` | Tile a window, or let it float again |
| `Super+Tab` | Everything that is open |
| `Super+Q` | Close |

## Make it yours

Prism's defaults live in `/opt/prism` and are replaced when you reinstall. Your changes go in `~/.config/prism`:

- `niri.kdl`: monitors, keyboard, mouse, keys and window rules, in [niri's format](https://niri-wm.github.io/niri/Configuration%3A-Introduction.html). It applies as soon as you save. Write `input { … }` and `output … { … }` on one line each and the login screen picks them up as well.
- `ghostty`: terminal settings, in [Ghostty's format](https://ghostty.org/docs/config).
- `env`: `PRISM_PROJECTS=~/code` (where your projects are; the default is `~/Documents/Dev`) and `PRISM_SEARCH=/data:/mnt/stuff` (more folders for the launcher to search).

## What it reads

Everything stays on your machine. The widgets read Claude Code's local history in `~/.claude`, Steam's local files and your projects folder. The GitHub widget asks GitHub through your own `gh` login, and does nothing without one. The calendar keeps a week of which windows were open when, in `~/.local/state/prism/days`, readable by you only and without the titles of browser pages. If Counter-Strike 2 is installed, Prism adds a small file to its `cfg` folder that asks the game to report the match to your own computer, for the score on your second screen. Phone link is off until you turn it on in the notch. While it is on, a page on your home network (port 27533, `sudo ufw allow from 192.168.0.0/16 to any port 27533 proto tcp` if your firewall blocks it) lets the phone that scanned the code send files and text, and take what is on the shelf or what you send it. It is not encrypted, so use it on Wi-Fi you trust. iPhone notifications and battery come over Bluetooth, Android's through KDE Connect if you install it. Clipboard history is kept in memory only and skips what password managers mark as private; some browser extensions do not mark theirs.

## Where things are

| | |
|---|---|
| `shell/` | The desktop itself, in QML, with small Python helpers |
| `greeter/` | The login screen |
| `session/` | niri's configuration, effects, title bars, terminal theme, lock and start scripts |
| `patches/` | Changes to niri, xwayland-satellite and Quickshell |
| `tools/make-icons` | Draws every icon from one line set |
| `tools/brands.txt`, `tools/logos/` | Which logo goes with which app: add yours here |
| `tools/make-bars` | Generates every title bar style from one design |
| `tools/make-banner` | Paints the picture at the top from the installer's own prism |
| `prism` | The command that runs it all |

## Licence

[GPL-3.0-or-later](LICENSE), like niri. The patches follow the licence of the project they change: niri GPL-3.0-or-later, xwayland-satellite MPL-2.0, Quickshell LGPL-3.0. `session/niri-session`, `niri.service` and `niri-shutdown.target` come from niri. The Inter fonts in `greeter/fonts` are under the [SIL Open Font License](greeter/fonts/OFL.txt). The icons are drawn from [Lucide](https://lucide.dev) (ISC); its licence is copied next to them when they are built. App logos come from [Simple Icons](https://simpleicons.org) (CC0); they remain trademarks of their owners, who have nothing to do with Prism. The RbxNative and [RuStudio](https://github.com/rustudio-org/rustudio) logos come from those projects (MIT), the Quake III and Garry's Mod ones from [Papirus](https://github.com/PapirusDevelopmentTeam/papirus-icon-theme) (GPL-3.0).

The trailer's music is *Apparatt* by Dyatic and its film clip is Marvel's; both belong to their owners and are not covered by this licence.

Colours borrowed from [Catppuccin](https://catppuccin.com).
