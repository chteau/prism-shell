import QtQuick
import Quickshell

// The wallpaper. Moving the cursor over it leaves a wake that splits the light; still water costs nothing.
Item {
    id: root
    property real now: 0
    property var drops: []
    property point last: Qt.point(-1, -1)
    readonly property real life: 1.8

    function drop(x, y, strength) {
        if (!drops.length) now = 0
        drops = [...drops.filter(d => now - d[2] < life), [x, y, now, strength]].slice(-16)
    }
    function columns(from) {
        const v = [0, 1, 2, 3].map(i => drops[from + i] ?? [0, 0, 0, 0])
        return Qt.matrix4x4(...[0, 1, 2, 3].reduce((all, r) => all.concat(v.map(d => d[r])), []))
    }

    // Bass drops into the water, somewhere else each time.
    Connections { target: Beat; function onHit(strength) { root.drop(root.width * (0.08 + 0.84 * Math.random()), root.height * (0.1 + 0.8 * Math.random()), 5 + 13 * strength) } }
    Image { id: picture; anchors.fill: parent; source: Theme.sharpUrl; fillMode: Image.PreserveAspectCrop }
    Loader {
        anchors.fill: parent
        active: root.drops.length > 0
        sourceComponent: ShaderEffect {
            property var source: ShaderEffectSource { sourceItem: picture; live: false }
            property real now: root.now
            property size size: Qt.size(width, height)
            property matrix4x4 a: root.columns(0)
            property matrix4x4 b: root.columns(4)
            property matrix4x4 c: root.columns(8)
            property matrix4x4 d: root.columns(12)
            fragmentShader: Quickshell.shellPath("shaders/ripple.frag.qsb")
        }
    }
    // The light of the hour: rose at dawn, clear by day, amber in the evening, blue at night.
    SystemClock { id: clock; precision: SystemClock.Minutes }
    Rectangle {
        readonly property var hours: [[0, 0.13, 0.18, 0.45, 0.20], [5, 0.16, 0.18, 0.45, 0.18], [7, 1.0, 0.55, 0.62, 0.13], [9.5, 1, 1, 1, 0], [16.5, 1, 1, 1, 0], [19.5, 1.0, 0.55, 0.25, 0.13], [21.5, 0.42, 0.22, 0.60, 0.15], [24, 0.13, 0.18, 0.45, 0.20]]
        anchors.fill: parent
        visible: Theme.living
        color: {
            const h = clock.date.getHours() + clock.date.getMinutes() / 60, i = Math.max(1, hours.findIndex(k => k[0] > h)), a = hours[i - 1], b = hours[i], t = (h - a[0]) / (b[0] - a[0])
            const c = [1, 2, 3, 4].map(k => a[k] + (b[k] - a[k]) * t)
            return Qt.rgba(...c)
        }
    }
    // While you focus, it goes dark and out of focus.
    Image {
        anchors.fill: parent; source: visible ? Theme.blurredUrl : ""; fillMode: Image.PreserveAspectCrop
        visible: opacity > 0; opacity: Focus.on ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 700; easing.type: Easing.InOutCubic } }
        Rectangle { anchors.fill: parent; color: "#99080810" }
    }
    FrameAnimation {
        running: root.drops.length > 0
        onTriggered: {
            root.now += Math.min(frameTime, 0.05)
            if (root.now - root.drops[root.drops.length - 1][2] > root.life) root.drops = []
        }
    }
    MouseArea {
        anchors.fill: parent
        enabled: Theme.ripple
        hoverEnabled: true
        onPositionChanged: e => {
            const far = Math.hypot(e.x - root.last.x, e.y - root.last.y)
            if (root.last.x >= 0 && far < 44) return
            if (root.last.x >= 0) root.drop(e.x, e.y, Math.min(13, 5 + far * 0.06))
            root.last = Qt.point(e.x, e.y)
        }
        onExited: root.last = Qt.point(-1, -1)
        onPressed: e => root.drop(e.x, e.y, 22)
    }
}
