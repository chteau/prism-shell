import QtQuick

Rectangle {
    id: root
    property alias icon: glyph.text
    property alias iconSize: glyph.font.pixelSize
    property bool active: false
    signal clicked

    implicitWidth: 36
    implicitHeight: 36
    radius: height / 2
    color: active ? Theme.tint(Theme.mauve, 0.20) : mouse.containsMouse ? Theme.faint : "transparent"
    scale: mouse.pressed ? 0.9 : 1
    Behavior on scale { NumberAnimation { duration: 90 } }
    Behavior on color { ColorAnimation { duration: 120 } }

    Icon {
        id: glyph
        anchors.centerIn: parent
        color: root.active ? Theme.mauve : Theme.text
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.clicked()
    }
}
