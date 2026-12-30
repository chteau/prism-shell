//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets

ShellRoot {
    id: root
    // Reload on save while working on Prism; an installed copy ignores its own updates until you log in again.
    Binding { target: Quickshell; property: "watchFiles"; value: !!Quickshell.env("PRISM_DEV") }
    readonly property var screen: Quickshell.screens.find(s => s.name.startsWith("DP")) ?? Quickshell.screens[0]
    // GNOME draws its own 34px bar; the notch hangs from it.
    readonly property int topInset: Session.full ? 0 : 34
    property bool x11Fullscreen: false
    readonly property bool fullscreen: Session.full ? ToplevelManager.toplevels.values.some(w => w.fullscreen && w.screens.includes(screen)) : x11Fullscreen
    property bool gameMode: false
    readonly property bool asleep: fullscreen || gameMode

    property string pane: ""        // "", or a key of paneLoader's table
    property string flash: ""       // "", volume, track, notif
    readonly property string mode: pane ? "pane" : flash ? flash : hover.hovered ? "peek" : "idle"

    function show(what) { if (!asleep && !pane) { flash = what; flashTimer.interval = what === "event" ? 8000 : what === "notif" ? 4500 : 1800; flashTimer.restart() } }
    onAsleepChanged: if (asleep) { pane = ""; flash = "" }

    Timer { id: flashTimer; interval: 1800; onTriggered: root.flash = "" }
    Timer { id: leaveTimer; interval: 700; running: root.pane && root.wasInside && !hover.hovered && !Shelf.dragging; onTriggered: root.pane = "" }
    property bool wasInside: false
    onPaneChanged: {
        wasInside = pane !== "" && hover.hovered
        // X11 never focuses a panel by itself; wait for the focusable hint to reach the window manager.
        if (pane && !Session.full) focusTimer.restart()
    }
    Timer { id: focusTimer; interval: 60; onTriggered: notch.Window.window.requestActivate() }

    // Ignore the values that arrive while services connect at startup.
    property bool ready: false
    Timer { interval: 1500; running: true; onTriggered: root.ready = true }
    Connections {
        target: Audio
        function onVolumeChanged() { if (root.ready) root.show("volume") }
        function onMutedChanged() { if (root.ready) root.show("volume") }
    }
    Connections {
        target: Media
        function onTitleChanged() { if (root.ready && Media.title) root.show("track") }
    }

    LazyLoader { active: Session.full; GameMode {} }
    Loader { id: lens; active: Session.full; source: "Lens.qml" }
    Binding { target: Phone; property: "wanted"; value: Session.full }
    LazyLoader { active: Session.full; Cs2 { playScreen: root.screen } }
    Binding { target: Beat; property: "wanted"; value: Session.full && !root.asleep }
    Process { running: Session.full; command: [Quickshell.shellPath("history"), "watch"] }
    Process { running: Session.full; command: ["wl-paste", "--watch", Quickshell.shellPath("clips"), "add"] }
    Connections {
        target: Feed
        function onHappened() {
            root.show("event")
            // Hidden behind a fullscreen game: a sound instead.
            if (root.asleep && !Notifs.dnd && !Notifs.night) Quickshell.execDetached(["pw-play", "/usr/share/sounds/freedesktop/stereo/complete.oga"])
        }
    }
    Variants { model: Session.full ? Quickshell.screens : []; Widgets { shown: !Focus.on && (modelData !== root.screen || !root.asleep) } }
    Connections { target: Notifs; function onArrived() { root.show("notif") } }
    Variants {
        model: Session.full ? Quickshell.screens : []
        PanelWindow {
            required property var modelData
            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Background
            WlrLayershell.namespace: "prism-wallpaper"
            Wallpaper { anchors.fill: parent }
        }
    }
    LazyLoader {
        active: Session.full
        Dock { screen: root.screen; visible: !root.asleep; launcherOpen: root.pane === "apps"; onLauncherRequested: root.pane = "apps" }
    }

    // Wayland only.
    Loader { id: shot; active: Session.full; source: "Screenshot.qml" }
    Process { id: shotNote; command: ["notify-send", "-a", "Screenshot", "-i", shotNote.path, shotNote.copied ? "Screenshot copied" : "Screenshot saved", "In Pictures/Screenshots"]; property string path; property bool copied }
    Connections { target: shot.item; function onSaved(path, copied) { shotNote.path = path; shotNote.copied = copied; shotNote.running = true } }
    IpcHandler {
        target: "prism"
        function toggle(pane: string): void { root.gameMode = false; root.pane = root.pane === pane ? "" : pane }
        function screenshot(): void { root.pane = ""; if (shot.item) shot.item.start() }
        function lens(): void { root.pane = ""; if (lens.item) lens.item.start() }
        function focus(minutes: int): void { if (Session.full) minutes ? Focus.start(minutes) : Focus.toggle() }
        function scene(name: string): void { if (Session.full) Scenes.start(name) }
        function done(code: int, seconds: int, command: string): void {
            Feed.announce({ icon: code ? "\uf057" : "\uf058", color: code ? "#f38ba8" : "#a6e3a1", title: (code ? "Failed" : "Finished") + " in " + (seconds < 90 ? seconds + " s" : Math.round(seconds / 60) + " min"), text: command, open: null })
        }
        function night(on: bool): void { Notifs.night = on }
        function game(): void { root.gameMode = !root.gameMode }
        function state(): string { return JSON.stringify({ mode: root.mode, pane: root.pane, asleep: root.asleep, visible: win.visible, focused: notch.Window.active }) }
    }

    Process {
        running: !Session.full
        command: [Quickshell.shellPath("../tools/fullscreen-watch"), root.screen.x, root.screen.y, root.screen.width, root.screen.height].map(String)
        stdout: SplitParser { onRead: line => root.x11Fullscreen = line === "1" }
    }

    PanelWindow {
        id: win
        screen: root.screen
        visible: !root.asleep
        anchors.top: true
        margins.top: root.topInset
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        focusable: !Session.full && root.pane !== ""
        Region { id: blur; x: notch.x; y: 0; width: notch.width; height: notch.height; bottomLeftRadius: 24; bottomRightRadius: 24 }
        // Wayland only: merely naming these attached objects breaks the window on X11.
        Component.onCompleted: if (Session.full) {
            // Exclusive, so typing in the launcher works without clicking it first.
            WlrLayershell.keyboardFocus = Qt.binding(() => root.pane ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None)
            WlrLayershell.namespace = "prism-notch"
            BackgroundEffect.blurRegion = blur
        }
        implicitWidth: 880
        implicitHeight: 700
        // Only the notch takes clicks; the rest of the window lets them through.
        mask: Region { x: notch.x - 16; y: 0; width: notch.width + 32; height: notch.height + 14 }

        Glass {
            anchors.fill: parent
            shape: notch
            screenSize: Qt.size(root.screen.width, root.screen.height)
            screenX: (root.screen.width - width) / 2
            screenY: root.topInset
            tint: root.pane ? 0.72 : 0.62
        }

        Item {
            id: notch
            readonly property var sizes: ({ idle: [150, 9], peek: [330, 44], volume: [280, 44], track: [350, 60], notif: [380, 66], event: [380, 66] })
            x: (parent.width - width) / 2
            readonly property int paneWidth: ["games", "wallpaper"].includes(root.pane) ? 736 : 440
            width: root.pane ? paneWidth + 48 : (sizes[root.mode] ?? sizes.idle)[0]
            height: root.pane ? 62 + (paneLoader.item?.implicitHeight ?? 0) + 20 : (sizes[root.mode] ?? sizes.idle)[1]
            clip: true
            Behavior on width { SpringAnimation { spring: 5; damping: 0.38; epsilon: 0.25 } }
            Behavior on height { SpringAnimation { spring: 5; damping: 0.38; epsilon: 0.25 } }

            HoverHandler { id: hover; onHoveredChanged: if (hovered && root.pane) root.wasInside = true }
            TapHandler { enabled: !root.pane && root.mode !== "event"; onTapped: root.pane = Media.playing ? "music" : "calendar" }
            Keys.onEscapePressed: root.pane = ""
            // Files held over the notch open the shelf.
            DropArea {
                anchors { fill: parent; margins: -14 }
                enabled: Session.full; keys: ["text/uri-list"]
                property string before
                onEntered: { before = root.pane; if (!Shelf.dragging) root.pane = "shelf" }
                onExited: if (!Shelf.dragging && before !== "shelf") root.pane = before
                onDropped: d => {
                    if (!Shelf.dragging) Shelf.add(d.urls.map(u => decodeURIComponent(String(u).replace("file://", ""))).filter(p => p.startsWith("/")).map(p => p.replace(/\/$/, "")))
                    d.accept(Qt.CopyAction)
                }
            }

            component Face: Item {
                property bool shown
                anchors.fill: parent
                opacity: shown ? 1 : 0
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: 160 } }
            }

            Face {
                shown: root.mode === "peek"
                SystemClock { id: minutes; precision: SystemClock.Minutes }
                Label { id: time; x: 20; anchors.verticalCenter: parent.verticalCenter; text: Qt.formatTime(minutes.date, "HH:mm"); font { pixelSize: 16; weight: Font.DemiBold } }
                Label { anchors { left: time.right; right: parent.right; leftMargin: 14; rightMargin: 20; verticalCenter: parent.verticalCenter } horizontalAlignment: Text.AlignRight; color: Theme.dim; text: Focus.on ? "Focus  " + Focus.clock : Media.title || Qt.formatDate(minutes.date, "dddd d MMMM") }
            }
            Face {
                shown: root.mode === "volume"
                Icon { x: 18; width: 20; anchors.verticalCenter: parent.verticalCenter; text: Audio.muted ? "\uf026" : "\uf028" }
                Bar { x: 50; width: parent.width - 114; anchors.verticalCenter: parent.verticalCenter; value: Audio.muted ? 0 : Audio.volume }
                Label { anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter } text: Math.round(Audio.volume * 100) + "%" }
            }
            Face {
                shown: root.mode === "track"
                Icon { x: 20; anchors.verticalCenter: parent.verticalCenter; text: "\uf001"; color: Theme.mauve }
                Column {
                    anchors { left: parent.left; right: parent.right; leftMargin: 54; rightMargin: 20; verticalCenter: parent.verticalCenter }
                    Label { width: parent.width; text: Media.title; font.weight: Font.DemiBold }
                    Label { width: parent.width; text: Media.artist; color: Theme.dim; font.pixelSize: 12 }
                }
            }
            Face {
                shown: root.mode === "notif"
                AppIcon { x: 15; anchors.verticalCenter: parent.verticalCenter; size: 36; name: Notifs.latest?.icon ?? ""; picture: Notifs.latest?.image ?? "" }
                Column {
                    anchors { left: parent.left; right: parent.right; leftMargin: 62; rightMargin: 20; verticalCenter: parent.verticalCenter }
                    Label { width: parent.width; text: Notifs.latest?.summary ?? ""; textFormat: Text.PlainText; font.weight: Font.DemiBold }
                    Label { width: parent.width; text: (Notifs.latest?.body ?? "").replace(/\s+/g, " "); textFormat: Text.PlainText; color: Theme.dim; font.pixelSize: 12 }
                }
                TapHandler { onTapped: root.pane = "notifs" }
            }
            Face {
                shown: root.mode === "event"
                Icon { x: 20; anchors.verticalCenter: parent.verticalCenter; text: Feed.event?.icon ?? ""; color: Feed.event?.color ?? Theme.text; font.pixelSize: 30 }
                Column {
                    anchors { left: parent.left; right: parent.right; leftMargin: 62; rightMargin: 20; verticalCenter: parent.verticalCenter }
                    Label { width: parent.width; text: Feed.event?.title ?? ""; font.weight: Font.DemiBold }
                    Label { width: parent.width; text: Feed.event?.text ?? ""; textFormat: Text.PlainText; color: Theme.dim; font.pixelSize: 12 }
                }
                TapHandler { onTapped: { root.flash = ""; if (Feed.event?.open) Feed.event.open() } }
            }
            // Focus: the time that is left, along the notch's lower edge.
            Rectangle {
                z: 1; visible: Focus.on && !root.pane
                anchors { bottom: parent.bottom; bottomMargin: root.mode === "idle" ? 3 : 4; horizontalCenter: parent.horizontalCenter }
                width: (parent.width - 44) * (1 - Focus.part); height: 3; radius: 2
                Behavior on width { NumberAnimation { duration: 900 } }
                gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: Theme.mauve } GradientStop { position: 1; color: Theme.blue } }
            }
            // Filming: a red line, first.
            Rectangle { z: 1; visible: root.mode === "idle" && (shot.item?.filming ?? false); anchors.centerIn: parent; width: 46; height: 3; radius: 2; color: "#f38ba8" }
            // Claude at work: a purple line under the closed notch, orange when it waits for you.
            Rectangle { visible: root.mode === "idle" && Feed.claude !== "" && !Focus.on; anchors.centerIn: parent; width: 46; height: 3; radius: 2; color: Feed.claude === "waiting" ? "#fab387" : Theme.mauve }
            Face {
                shown: root.mode === "pane"
                Row {
                    y: 14
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 0
                    Repeater {
                        id: tabs
                        model: ["apps", ...(Session.full ? ["claude", "projects", "scenes", "games", "shelf", "clips", "phone", "wallpaper"] : []), "calendar", "music", "audio", "system", ...(Session.full ? ["notifs"] : []), "power"]
                        IconButton { required property string modelData; implicitWidth: Math.min(36, notch.paneWidth / tabs.count); art: modelData; active: root.pane === modelData; onClicked: root.pane = modelData }
                    }
                }
                // Unloaded when closed, so timers, cava and nvidia-smi stop with it.
                Loader {
                    id: paneLoader
                    x: 24; y: 62
                    width: notch.paneWidth
                    sourceComponent: ({ apps: apps, claude: claude, shelf: shelf, scenes: scenes, phone: phone, projects: projects, games: games, clips: clips, wallpaper: wallpaper, notifs: notifs, power: power, calendar: calendar, music: music, audio: audio, system: system })[root.pane] ?? null
                }
                Component { id: apps; LauncherPane { onLaunched: root.pane = "" } }
                Component { id: claude; ClaudePane { onDone: root.pane = "" } }
                Component { id: shelf; ShelfPane {} }
                Component { id: scenes; ScenesPane { onDone: root.pane = "" } }
                Component { id: phone; PhonePane {} }
                Component { id: projects; ProjectsPane { onLaunched: root.pane = "" } }
                Component { id: games; GamesPane { onDone: root.pane = "" } }
                Component { id: clips; ClipsPane { onDone: root.pane = "" } }
                Component { id: wallpaper; WallpaperPane {} }
                Component { id: notifs; NotifPane {} }
                Component { id: power; PowerPane { width: 440; onDone: root.pane = "" } }
                Component { id: calendar; CalendarPane { onDone: root.pane = "" } }
                Component { id: music; MusicPane {} }
                Component { id: audio; AudioPane {} }
                Component { id: system; SystemPane { gameMode: root.gameMode; onGameModeToggled: root.gameMode = !root.gameMode } }
            }
        }
    }
}
