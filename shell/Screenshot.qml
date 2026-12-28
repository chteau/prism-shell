import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Screenshots and videos: freezes every screen; drag an area or take the whole screen, then save, copy or film it.
Scope {
    id: root
    property bool active: false
    Component.onCompleted: Quickshell.execDetached(["mkdir", "-p", Quickshell.env("HOME") + "/Pictures/Screenshots"])
    signal saved(string path, bool copied)
    property bool video: false
    property var target: null // the screen's window that holds the chosen area
    readonly property bool filming: film.running && film.stage === "recording"

    property bool again: false
    // The same key stops a video.
    function start() { if (filming) { film.stage = "stopping"; film.signal(15) } else if (film.stage === "stopping") return; else if (crop.running) again = true; else { target = null; active = true } }
    function go(win, copy) {
        const w = target ?? win, a = w.area.width > 0 ? w.area : Qt.rect(0, 0, w.width, w.height)
        if (!video) return take(w.picture, a.x, a.y, a.width, a.height, copy)
        if (film.running) return
        const even = n => Math.floor(n / 2) * 2 // video formats want even sizes
        film.command = [Quickshell.shellPath("record"), w.modelData.name, `${Math.round(w.modelData.x + a.x)},${Math.round(w.modelData.y + a.y)} ${even(a.width)}x${even(a.height)}`, Quickshell.env("HOME") + "/Pictures/Recordings"]
        film.screen = w.modelData
        active = false
        begin.start()
    }
    Timer { id: begin; interval: 250; onTriggered: { film.stage = ""; film.running = true } } // once this window has left the screen
    Process {
        id: film
        property string stage
        property var screen
        stdout: SplitParser {
            onRead: line => {
                film.stage = line.split(" ")[0]
                if (film.stage === "compressing") Feed.announce({ icon: "\uf008", color: Theme.mauve, title: "Making the video smaller", text: "It will be in Pictures/Recordings", open: null })
                if (film.stage !== "done") return
                const [, bytes, ...rest] = line.split(" "), mb = bytes / 1e6, path = rest.join(" ")
                Feed.announce({ icon: "\uf008", color: mb > 20 ? "#fab387" : "#a6e3a1", title: "Video ready: " + (mb < 10 ? mb.toFixed(1) : Math.round(mb)) + " MB", text: mb > 20 ? "Too long for Discord's 20 MB. Click to see it" : "Fits on Discord. Click to see it",
                    open: () => Quickshell.execDetached([...Session.clean, Quickshell.shellPath("../prism"), "files", path.slice(0, path.lastIndexOf("/"))]) })
            }
        }
        onExited: code => { if (code !== 0) Feed.announce({ icon: "\uf057", color: "#f38ba8", title: "The video could not be recorded", text: "Is wf-recorder installed?", open: null }) }
    }
    // `still` is the frozen picture of that screen; `area` is in its coordinates.
    function take(still, x, y, w, h, copy) {
        const raw = Quickshell.env("HOME") + "/Pictures/Screenshots/.shot.png"
        still.grabToImage(result => {
        root.active = false
        if (!result.saveToFile(raw)) return
        const out = Quickshell.env("HOME") + "/Pictures/Screenshots/" + Qt.formatDateTime(new Date(), "yyyy-MM-dd HH-mm-ss") + ".png"
        crop.out = out; crop.copy = copy
        crop.command = ["sh", "-c", 'convert "$1" -crop "$2" +repage "$3" && rm -f "$1" && { [ -z "$4" ] || wl-copy --type image/png < "$3"; }', "sh",
            raw, `${Math.round(w)}x${Math.round(h)}+${Math.round(x)}+${Math.round(y)}`, out, copy ? "copy" : ""]
        crop.running = true
        })
    }
    // The recorder only notices the stop when the screen changes: two faint pixels do.
    LazyLoader {
        active: film.running && film.stage === "stopping"
        PanelWindow {
            id: nudge
            screen: film.screen
            anchors { bottom: true; right: true }
            implicitWidth: 2; implicitHeight: 2
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            mask: Region {}
            property bool odd
            color: odd ? "#03000000" : "#02000000"
            Timer { running: true; repeat: true; interval: 60; onTriggered: nudge.odd = !nudge.odd }
        }
    }
    Process { id: crop; property string out; property bool copy; onExited: code => { if (code === 0) root.saved(out, copy); if (root.again) { root.again = false; root.active = true } } }

    Variants {
        model: root.active ? Quickshell.screens : []
        PanelWindow {
            id: win
            required property var modelData
            property point from
            property rect area
            readonly property var picture: still
            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            WlrLayershell.namespace: "prism-screenshot"
            // Nothing is drawn until the screen has been copied, so the copy never contains this window.
            color: "transparent"
            Item {
            anchors.fill: parent
            opacity: still.hasContent ? 1 : 0
            ScreencopyView { id: still; anchors.fill: parent; captureSource: win.modelData; live: false; paintCursor: false }
            Rectangle { anchors.fill: parent; color: "#8c0b0b12" }
            // The chosen area, shown undimmed.
            Item {
                x: win.area.x; y: win.area.y; width: win.area.width; height: win.area.height; clip: true
                ShaderEffectSource { x: -win.area.x; y: -win.area.y; width: win.width; height: win.height; sourceItem: still }
            }
            Rectangle { visible: win.area.width > 0; x: win.area.x - 1; y: win.area.y - 1; width: win.area.width + 2; height: win.area.height + 2; color: "transparent"; radius: 4; border { width: 2; color: Theme.mauve } }
            Rectangle {
                visible: win.area.width > 0
                x: win.area.x; y: Math.max(6, win.area.y - 34); width: size.implicitWidth + 22; height: 26; radius: 13; color: "#d90b0b12"
                Label { id: size; anchors.centerIn: parent; text: Math.round(win.area.width) + " × " + Math.round(win.area.height) }
            }
            MouseArea {
                id: mouse
                anchors.fill: parent
                hoverEnabled: true
                focus: true
                cursorShape: Qt.CrossCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                Keys.onEscapePressed: root.active = false
                Keys.onReturnPressed: root.go(win, false)
                Keys.onEnterPressed: root.go(win, false)
                Keys.onTabPressed: root.video = !root.video
                Keys.onPressed: e => { if (e.key === Qt.Key_C && (e.modifiers & Qt.ControlModifier) && !root.video) root.go(win, true) }
                onPressed: e => { if (e.button === Qt.RightButton) root.active = false; else { if (root.target && root.target !== win) root.target.area = Qt.rect(0, 0, 0, 0); root.target = win; win.from = Qt.point(e.x, e.y) } }
                onPositionChanged: e => { if (pressedButtons & Qt.LeftButton) win.area = Qt.rect(Math.min(win.from.x, e.x), Math.min(win.from.y, e.y), Math.abs(e.x - win.from.x), Math.abs(e.y - win.from.y)) }
                onReleased: if (win.area.width <= 4 || win.area.height <= 4) win.area = Qt.rect(0, 0, 0, 0)
            }
            // Picture or video, and what to do with it.
            Rectangle {
                visible: !root.target || root.target === win
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 40 }
                width: tools.implicitWidth + 16; height: 52; radius: 26; color: "#e60b0b12"
                border { width: 1; color: Theme.tint(Theme.mauve, 0.35) }
                MouseArea { anchors.fill: parent }
                component Choice: Rectangle {
                    id: choice
                    property alias text: words.text
                    property string key
                    property bool on
                    signal clicked
                    width: line.implicitWidth + 28; height: 36; radius: 18
                    color: on ? Theme.tint(Theme.mauve, 0.28) : over.containsMouse ? Theme.faint : "transparent"
                    Row {
                        id: line
                        anchors.centerIn: parent; spacing: 8
                        Label { id: words; font { pixelSize: 14; weight: Font.DemiBold } }
                        Label { visible: choice.key; text: choice.key; color: Theme.dim; font.pixelSize: 13 }
                    }
                    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: choice.clicked() }
                }
                Row {
                    id: tools
                    anchors.centerIn: parent; spacing: 4
                    Choice { text: "Screenshot"; on: !root.video; onClicked: root.video = false }
                    Choice { text: "Video"; on: root.video; onClicked: root.video = true }
                    Rectangle { width: 1; height: 24; anchors.verticalCenter: parent.verticalCenter; color: "#33ffffff" }
                    Choice { text: root.video ? "Record" : "Save"; key: "Enter"; onClicked: root.go(win, false) }
                    Choice { visible: !root.video; text: "Copy"; key: "Ctrl+C"; onClicked: root.go(win, true) }
                    Choice { text: "Cancel"; key: "Esc"; onClicked: root.active = false }
                }
            }
            Label {
                visible: !root.target || root.target === win
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 14 }
                text: (win.area.width > 0 ? "Selected area" : "Drag to select an area, or take the whole screen") + (root.video ? "    ·    press Print again to stop" : "    ·    Tab: video")
                color: Theme.dim; font.pixelSize: 13
            }
            }
        }
    }
}
