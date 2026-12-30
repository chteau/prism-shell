//@ pragma AppId prism-nightshift
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Night shift: a dim prism turns on black screens while the desktop keeps working underneath.
// Its own process, so that the shell can restart during the night without lighting up the room.
// Prism's niri knows the namespace: it draws this above everything, pointer included, and leaves it out of every capture.
ShellRoot {
    id: root
    property bool shown: false
    property real seconds: 0
    readonly property var main: Quickshell.screens.find(s => s.name.startsWith("DP")) ?? Quickshell.screens[0]
    Component.onCompleted: { Quickshell.watchFiles = false; shown = true }

    // Waking up: first what happened meanwhile, if anything did, then the desktop.
    readonly property real since: Number(Quickshell.env("PRISM_NIGHT_SINCE")) || Date.now() / 1000
    property var news: null
    property bool morning: false
    IpcHandler { target: "nightshift"; function stop(): void { if (root.morning) root.end(); else if (!report.running) { patience.start(); report.running = true } } }
    function end() { shown = false; morning = false; leave.start() }
    function wake() {
        patience.stop()
        if (morning || !shown) return
        if (news && (news.talks.length || news.commits.length)) { morning = true; shown = false } else end()
    }
    Process {
        id: report
        command: [Quickshell.shellPath("report"), String(Math.floor(root.since))]
        stdout: StdioCollector { onStreamFinished: { try { root.news = JSON.parse(text) } catch (e) {} root.wake() } }
    }
    Timer { id: patience; interval: 6000; onTriggered: root.wake() }
    Timer { id: leave; interval: 700; onTriggered: Qt.quit() }
    LazyLoader { active: root.news !== null && (root.morning || leave.running); Morning { screen: root.main; news: root.news; since: root.since; seconds: root.seconds; shown: root.morning; onDone: root.end() } }
    // 25 pictures a second are enough for something this slow, and leave the graphics card alone.
    Timer { interval: 40; repeat: true; running: true; onTriggered: root.seconds += 0.04 }
    SystemClock { id: clock; precision: SystemClock.Minutes }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "prism-nightshift"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            // Clicks go through to the desktop. A see-through window, or niri would slow down the apps it hides.
            mask: Region {}
            color: "transparent"
            Rectangle {
                anchors.fill: parent
                color: "black"
                opacity: root.shown ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 600; easing.type: Easing.InOutQuad } }
                Loader {
                    anchors.fill: parent
                    active: win.modelData === root.main
                    sourceComponent: Item {
                        ShaderEffect {
                            anchors.centerIn: parent
                            width: Math.min(parent.width, parent.height) * 0.62; height: width
                            // Both loop, so the numbers stay small all night.
                            property real turn: root.seconds % 36 / 36 * 2 * Math.PI
                            property real drift: root.seconds % 90 / 90 * 2 * Math.PI
                            property real light: 0.3
                            property real clear: 0
                            fragmentShader: Quickshell.shellPath("shaders/prism.frag.qsb")
                        }
                        Label {
                            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 36 }
                            color: "#2c2c36"; font.pixelSize: 13
                            text: Qt.formatTime(clock.date, "HH:mm") + "   ·   Super+Shift+N to wake up"
                        }
                    }
                }
            }
        }
    }
}
