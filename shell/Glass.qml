import QtQuick
import Quickshell

// Glass panel fused to the top edge, or to the bottom edge when flipped.
ShaderEffect {
    property Item shape
    property real screenX: 0
    property real screenY: 0
    property size screenSize
    property bool flipped: false
    // With compositor blur behind the window, the lens is mixed over it instead of replacing it.
    property real see: Session.blur ? 0.28 : 0

    fragmentShader: "shaders/glass.frag.qsb"
    property size area: Qt.size(width, height)
    property point origin: Qt.point(screenX, screenY)
    property real halfW: shape.width / 2
    property real h: shape.height
    property real shoulder: Math.min(14, h * 0.45)
    property real radius: Math.min(24, h - shoulder, halfW)
    property real tint: 0.72
    property color rim1: Theme.blue
    property color rim2: Theme.mauve
    property color rim3: Theme.pink
    property real flip: flipped ? 1 : 0
    property variant wall: Image { source: Theme.blurredUrl; visible: false }
}
