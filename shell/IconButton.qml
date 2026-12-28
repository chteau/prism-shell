import QtQuick

Rectangle {
    id: root
    property alias icon: glyph.text
    property alias iconSize: glyph.font.pixelSize
    property string art // one of shell/tabs, instead of a glyph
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
    Repeater {
        model: root.art ? ["", "-on"] : []
        Image {
            required property string modelData
            anchors.centerIn: parent
            width: 23; height: 23; sourceSize: Qt.size(46, 46)
            source: Qt.resolvedUrl("tabs/" + root.art + modelData + ".svg")
            opacity: (modelData !== "") === root.active ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 160 } }
        }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.clicked()
    }
}
