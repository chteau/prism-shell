import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets

// Taskbar: pinned apps, open windows and tray. Slides up from the bottom edge.
PanelWindow {
    id: win
    signal launcherRequested
    property bool launcherOpen: false
    readonly property int pitch: 54
    // Icon being dragged and the slot it would land in.
    property int dragFrom: -1
    property int dragTo: -1
    readonly property var windows: ToplevelManager.toplevels.values.filter(w => w.appId !== "dev.prism.drop")
    readonly property var apps: {
        DesktopEntries.applications.values // byId alone does not notify when entries finish loading
        const groups = saved.pinned.map(id => Session.entryFor(id)).filter(e => e).map(e => ({ id: e.id, entry: e, windows: [] }))
        for (const w of windows) {
            const entry = Session.entryFor(w.appId)
            let g = groups.find(g => g.id === (entry?.id ?? w.appId))
            if (!g) groups.push(g = { id: entry?.id ?? w.appId, entry: entry, windows: [] })
            g.windows.push(w)
        }
        const rank = g => { const i = saved.order.indexOf(g.id); return i < 0 ? 1000 : i }
        return groups.map((g, i) => ({ g: g, i: i })).sort((a, b) => rank(a.g) - rank(b.g) || a.i - b.i).map(e => e.g)
    }
    // Out of the way as soon as the workspace on show has a window.
    // Leaving counts only after a pause, so the moving edge cannot make it open and close in a loop.
    property bool near: false
    Timer { interval: 350; running: win.near && !hover.hovered; onTriggered: win.near = false }
    readonly property bool open: near || dragFrom >= 0 || (!Niri.occupied(screen.name) && !launcherOpen)

    function move(from, to) {
        const ids = apps.map(a => a.id)
        ids.splice(to, 0, ids.splice(from, 1)[0])
        // Apps that are not running now keep their place in the saved order.
        saved.order = [...ids, ...saved.order.filter(id => !ids.includes(id))]
        file.writeAdapter()
    }
    FileView {
        id: file
        path: Quickshell.env("HOME") + "/.config/prism/dock.json"
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        JsonAdapter {
            id: saved
            property list<string> pinned: ["app.zen_browser.zen", "dev.vencord.Vesktop", "steam", "prism-files", "com.spotify.Client", "dev.zed.Zed", "prism-terminal"]
            property list<string> order: []
        }
    }

    anchors.bottom: true
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    implicitWidth: Math.max(400, row.implicitWidth + 140)
    implicitHeight: 92
    readonly property int fullWidth: row.implicitWidth + 32
    // The clickable area jumps to its final size instead of following the animation.
    mask: Region { x: (win.width - width) / 2; y: win.height - height; width: win.open ? win.fullWidth : 150; height: win.open ? 66 : 6 }
    WlrLayershell.namespace: "prism-dock"
    BackgroundEffect.blurRegion: Region { x: tray.x; y: win.height - tray.height; width: tray.width; height: tray.height; topLeftRadius: 24; topRightRadius: 24 }

    Glass {
        anchors.fill: parent
        shape: tray
        flipped: true
        screenSize: Qt.size(win.screen.width, win.screen.height)
        screenX: (win.screen.width - win.width) / 2
        screenY: win.screen.height - win.height
    }
    HoverHandler { id: hover; parent: win.contentItem; onHoveredChanged: if (hovered) win.near = true }
    Item {
        id: tray
        anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
        width: win.open ? row.implicitWidth + 32 : 150
        height: win.open ? 66 : 6
        clip: true
        Behavior on width { SpringAnimation { spring: 5; damping: 0.38; epsilon: 0.25 } }
        Behavior on height { SpringAnimation { spring: 5; damping: 0.38; epsilon: 0.25 } }
        Row {
            id: row
            anchors { bottom: parent.bottom; bottomMargin: 10; horizontalCenter: parent.horizontalCenter }
            spacing: 6
            opacity: win.open ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 140 } }
            Item {
                width: 48; height: 48
                AppIcon {
                    anchors.centerIn: parent
                    name: "prism-launcher"
                    scale: startArea.pressed ? 0.9 : startArea.containsMouse ? 1.12 : 1
                    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                }
                MouseArea { id: startArea; anchors.fill: parent; hoverEnabled: true; onClicked: win.launcherRequested() }
            }
            Repeater {
                model: win.apps
                Item {
                    id: app
                    required property var modelData
                    required property int index
                    readonly property bool dragged: win.dragFrom === index
                    // Neighbours step aside to show where the icon will land.
                    readonly property int shift: win.dragFrom < 0 || dragged ? 0 : index > win.dragFrom && index <= win.dragTo ? -win.pitch : index < win.dragFrom && index >= win.dragTo ? win.pitch : 0
                    z: dragged ? 1 : 0
                    transform: Translate {
                        x: app.dragged ? area.offset : app.shift
                        Behavior on x { enabled: win.dragFrom >= 0 && !app.dragged; NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                    }
                    readonly property bool focused: modelData.windows.some(w => w.activated)
                    width: 48; height: 48
                    AppIcon {
                        anchors.centerIn: parent
                        name: app.modelData.entry?.icon ?? app.modelData.id
                        scale: app.dragged ? 1.2 : area.pressed ? 0.9 : area.containsMouse ? 1.12 : 1
                        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                    }
                    Rectangle { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: -5 } visible: app.modelData.windows.length > 0; width: app.focused ? 16 : 5; height: 4; radius: 2; color: app.focused ? Theme.mauve : Theme.dim }
                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                        property real startX: 0
                        property real offset: 0
                        property bool moved: false
                        onPressed: e => { startX = mapToItem(row, e.x, 0).x; offset = 0; moved = false }
                        onPositionChanged: e => {
                            if (!(pressedButtons & Qt.LeftButton)) return
                            const dx = mapToItem(row, e.x, 0).x - startX
                            if (!moved && Math.abs(dx) < 8) return
                            moved = true
                            offset = dx
                            win.dragFrom = app.index
                            win.dragTo = Math.max(0, Math.min(win.apps.length - 1, app.index + Math.round(dx / win.pitch)))
                        }
                        onReleased: {
                            const from = win.dragFrom, to = win.dragTo
                            win.dragFrom = win.dragTo = -1
                            if (from >= 0 && from !== to) win.move(from, to)
                        }
                        onCanceled: win.dragFrom = win.dragTo = -1
                        onClicked: e => {
                            if (moved) return
                            const w = app.modelData.windows
                            if (e.button === Qt.RightButton) w.find(x => x.activated)?.close()
                            else if (e.button === Qt.MiddleButton || !w.length) { if (app.modelData.entry) Session.launch(app.modelData.entry) }
                            else w[(w.findIndex(x => x.activated) + 1) % w.length].activate()
                        }
                    }
                }
            }
        }
    }
}
