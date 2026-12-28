import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Screenshot tool: freezes every screen, then drag an area, or press Enter for the whole screen.
Scope {
    id: root
    property bool active: false
    readonly property string dir: Quickshell.env("HOME") + "/.cache/prism"
    signal saved(string path)

    property bool again: false
    function start() { if (crop.running) again = true; else active = true }
    // `still` is the frozen picture of that screen; `area` is in its coordinates.
    function take(still, x, y, w, h) {
        const raw = dir + "/shot.png"
        still.grabToImage(result => {
        root.active = false
        if (!result.saveToFile(raw)) return
        const out = Quickshell.env("HOME") + "/Pictures/Screenshots/" + Qt.formatDateTime(new Date(), "yyyy-MM-dd HH-mm-ss") + ".png"
        crop.out = out
        crop.command = ["sh", "-c", 'mkdir -p "$(dirname "$3")" && convert "$1" -crop "$2" +repage "$3" && rm -f "$1" && wl-copy --type image/png < "$3"', "sh",
            raw, `${Math.round(w)}x${Math.round(h)}+${Math.round(x)}+${Math.round(y)}`, out]
        crop.running = true
        })
    }
    Process { id: crop; property string out; onExited: code => { if (code === 0) root.saved(out); if (root.again) { root.again = false; root.active = true } } }

    Variants {
        model: root.active ? Quickshell.screens : []
        PanelWindow {
            id: win
            required property var modelData
            property point from
            property rect area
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
            Rectangle {
                visible: win.area.width === 0
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 40 }
                width: hint.implicitWidth + 44; height: 44; radius: 22; color: "#d90b0b12"
                border { width: 1; color: Theme.tint(Theme.mauve, 0.35) }
                Label { id: hint; anchors.centerIn: parent; text: "Drag to select    ·    Enter: whole screen    ·    Esc: cancel"; font.pixelSize: 14 }
            }
            MouseArea {
                id: mouse
                anchors.fill: parent
                hoverEnabled: true
                focus: true
                cursorShape: Qt.CrossCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                Keys.onEscapePressed: root.active = false
                Keys.onReturnPressed: root.take(still, 0, 0, win.width, win.height)
                onPressed: e => { if (e.button === Qt.RightButton) root.active = false; else win.from = Qt.point(e.x, e.y) }
                onPositionChanged: e => { if (pressedButtons & Qt.LeftButton) win.area = Qt.rect(Math.min(win.from.x, e.x), Math.min(win.from.y, e.y), Math.abs(e.x - win.from.x), Math.abs(e.y - win.from.y)) }
                onReleased: { if (win.area.width > 4 && win.area.height > 4) root.take(still, win.area.x, win.area.y, win.area.width, win.area.height); else win.area = Qt.rect(0, 0, 0, 0) }
            }
            }
        }
    }
}
