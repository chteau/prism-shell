import QtQuick

// Rounded meter; draggable when `interactive`.
Rectangle {
    id: root
    property real value: 0
    property bool interactive: false
    signal moved(real value)

    implicitHeight: 6
    radius: height / 2
    color: "#26ffffff"

    Rectangle {
        width: Math.max(parent.height, parent.width * Math.max(0, Math.min(1, root.value)))
        height: parent.height
        radius: height / 2
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Theme.blue }
            GradientStop { position: 1; color: Theme.mauve }
        }
    }
    MouseArea {
        anchors { fill: parent; margins: -8 }
        enabled: root.interactive
        function set(x) { root.moved(Math.max(0, Math.min(1, (x - 8) / root.width))) }
        onPressed: e => set(e.x)
        onPositionChanged: e => set(e.x)
    }
}
