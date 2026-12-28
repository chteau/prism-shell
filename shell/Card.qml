import QtQuick
import Quickshell
import Quickshell.Widgets

// Glass card for the desktop widgets.
Rectangle {
    id: root
    property string title
    property string note
    default property alias content: body.data
    width: parent.width
    height: body.implicitHeight + 58
    radius: 22
    color: "transparent"
    // Frosted wallpaper: a tiny copy scaled up is already soft, so no blur has to run.
    property size screenSize
    property real windowX
    ClippingRectangle {
        anchors.fill: parent
        radius: root.radius
        color: "#14141f"
        Image {
            x: -root.windowX - root.parent.x - root.x; y: -root.parent.y - root.y
            width: root.screenSize.width; height: root.screenSize.height
            source: Theme.blurredUrl; sourceSize: Qt.size(120, 68)
            smooth: true
        }
        Rectangle { anchors.fill: parent; gradient: Gradient { GradientStop { position: 0; color: "#991a1a2a" } GradientStop { position: 1; color: "#a60f0f1a" } } }
    }
    Rectangle { anchors.fill: parent; radius: root.radius; color: "transparent"; border { width: 1; color: "#26ffffff" } }
    Label { x: 20; y: 15; text: root.title; font { pixelSize: 14; weight: Font.DemiBold } }
    Label { anchors { right: parent.right; rightMargin: 20 } y: 16; text: root.note; color: Theme.dim; font.pixelSize: 12 }
    Column { id: body; x: 12; y: 44; width: parent.width - 24 }
}
