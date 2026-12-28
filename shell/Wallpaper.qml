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
