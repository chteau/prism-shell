import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// A magnifying glass over the frozen screen. Click takes the colour; drag measures and reads the text inside.
Scope {
    id: root
    property bool active: false
    property real zoom: 4
    readonly property string run: Quickshell.env("XDG_RUNTIME_DIR")
    function start() { active = !active }
    // The copy of the screen is not left behind.
    onActiveChanged: if (!active && !reader.running) Quickshell.execDetached(["sh", "-c", 'rm -f "$XDG_RUNTIME_DIR"/prism-lens-*.png'])
    function say(icon, title, text) { Feed.announce({ icon, color: Theme.mauve, title, text, open: null }) }
    Process {
        id: reader
        stdout: StdioCollector { id: words }
        onExited: code => { const t = words.text.trim(); if (code === 0 && t) root.say("\uf0ea", "Text copied", t.replace(/\s+/g, " ")); else root.say("\uf002", code === 127 ? "Tesseract is not installed" : "No text there", "") }
    }

    Variants {
        model: root.active ? Quickshell.screens : []
        PanelWindow {
            id: win
            required property var modelData
            readonly property string file: root.run + "/prism-lens-" + modelData.name + ".png"
            property bool ready: false
            property point from
            property rect area
            property color under: "black"
            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            WlrLayershell.namespace: "prism-lens"
            color: "transparent"
            function look(x, y) {
                if (!ready) return
                const d = pixels.getContext("2d").getImageData(Math.floor(x * pixels.px), Math.floor(y * pixels.px), 1, 1).data
                under = Qt.rgba(d[0] / 255, d[1] / 255, d[2] / 255, 1)
            }
            function read() {
                const a = area, k = pixels.px
                reader.exec([Quickshell.shellPath("read-text"), file, `${Math.round(a.width * k)}x${Math.round(a.height * k)}+${Math.round(a.x * k)}+${Math.round(a.y * k)}`])
                root.active = false
            }
            Item {
                anchors.fill: parent
                opacity: still.hasContent ? 1 : 0
                ScreencopyView {
                    id: still
                    anchors.fill: parent
                    captureSource: win.modelData; live: false; paintCursor: false
                    onHasContentChanged: if (hasContent) grabToImage(r => { if (r.saveToFile(win.file)) pixels.loadImage("file://" + win.file) }, Qt.size(Math.round(width * win.devicePixelRatio), Math.round(height * win.devicePixelRatio)))
                }
                // Only here to ask it for the colour of a pixel.
                Canvas {
                    id: pixels
                    readonly property real px: win.devicePixelRatio
                    width: win.width * px; height: win.height * px; visible: false
                    renderTarget: Canvas.Image; renderStrategy: Canvas.Immediate
                    onImageLoaded: { getContext("2d").drawImage("file://" + win.file, 0, 0); win.ready = true; win.look(mouse.mouseX, mouse.mouseY) }
                    Component.onDestruction: unloadImage("file://" + win.file)
                }
                Rectangle { visible: win.area.width > 0; x: win.area.x - 1; y: win.area.y - 1; width: win.area.width + 2; height: win.area.height + 2; radius: 4; color: "#1acba6f7"; border { width: 2; color: Theme.mauve } }
                ShaderEffect {
                    id: glass
                    visible: mouse.containsMouse
                    width: 260; height: 260; x: mouse.mouseX - width / 2; y: mouse.mouseY - height / 2
                    property var source: ShaderEffectSource { sourceItem: still; live: false; smooth: root.zoom < 3 }
                    property size area: Qt.size(win.width, win.height)
                    property point at: Qt.point(mouse.mouseX, mouse.mouseY)
                    property real zoom: root.zoom
                    property real size: width
                    Behavior on zoom { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                    fragmentShader: Quickshell.shellPath("shaders/lens.frag.qsb")
                }
                Rectangle {
                    visible: glass.visible
                    x: Math.max(8, Math.min(parent.width - width - 8, glass.x + (glass.width - width) / 2))
                    y: glass.y + glass.height + 58 > parent.height ? glass.y - height - 10 : glass.y + glass.height + 10
                    width: facts.implicitWidth + 28; height: 40; radius: 20; color: "#eb0f0f1a"; border { width: 1; color: "#33ffffff" }
                    Row {
                        id: facts
                        anchors.centerIn: parent; spacing: 10
                        Rectangle { width: 18; height: 18; radius: 9; color: win.under; border { width: 1; color: "#66ffffff" } anchors.verticalCenter: parent.verticalCenter }
                        Label { text: win.area.width > 0 ? Math.round(win.area.width) + " × " + Math.round(win.area.height) : String(win.under).toUpperCase(); font { pixelSize: 14; weight: Font.DemiBold; features: { "tnum": 1 } } anchors.verticalCenter: parent.verticalCenter }
                        Label { text: win.area.width > 0 ? "release to copy the text" : Math.round(mouse.mouseX) + ", " + Math.round(mouse.mouseY); color: Theme.dim; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
                    }
                }
                Label { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 18 } text: "Click copies the colour   ·   Drag measures and copies the text   ·   Scroll zooms   ·   Esc"; font.pixelSize: 13; style: Text.Outline; styleColor: "#b3000000" }
                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true; focus: true; cursorShape: Qt.BlankCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    Keys.onEscapePressed: root.active = false
                    onPressed: e => { if (e.button === Qt.RightButton) root.active = false; else win.from = Qt.point(e.x, e.y) }
                    onPositionChanged: e => {
                        win.look(e.x, e.y)
                        if ((pressedButtons & Qt.LeftButton) && (win.area.width > 0 || Math.abs(e.x - win.from.x) + Math.abs(e.y - win.from.y) > 6)) win.area = Qt.rect(Math.min(win.from.x, e.x), Math.min(win.from.y, e.y), Math.abs(e.x - win.from.x), Math.abs(e.y - win.from.y))
                    }
                    onReleased: e => {
                        if (e.button !== Qt.LeftButton || !win.ready) return
                        if (win.area.width > 5 && win.area.height > 5) return win.read()
                        const c = String(win.under).toUpperCase()
                        Quickshell.execDetached(["wl-copy", c]); root.say("\uf192", c + " copied", ""); root.active = false
                    }
                    onWheel: e => root.zoom = Math.max(2, Math.min(12, root.zoom * (e.angleDelta.y > 0 ? 1.25 : 0.8)))
                }
            }
        }
    }
}
