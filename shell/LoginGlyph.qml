import QtQuick

Text {
    id: root
    property alias area: mouse
    signal clicked
    color: "white"
    opacity: mouse.containsMouse ? 1 : 0.85
    font { family: font_.name; pixelSize: 22 }
    MouseArea { id: mouse; anchors { fill: parent; margins: -8 } hoverEnabled: true; onClicked: root.clicked() }
    FontLoader { id: font_; source: Qt.resolvedUrl("fonts/icons.ttf") }
}
