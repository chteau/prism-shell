import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Widgets

Column {
    id: root
    spacing: 12
    property var pictures: []
    Process { running: true; command: [Quickshell.shellPath("wallpaper"), "list"]; stdout: StdioCollector { onStreamFinished: root.pictures = JSON.parse(text) } }
    Process { id: change; property string path; command: [Quickshell.shellPath("wallpaper"), "set", path] }
    Item {
        width: parent.width; height: 20
        Label { x: 6; text: change.running ? "Changing…" : "Wallpaper"; font { pixelSize: 14; weight: Font.DemiBold } }
        Row { anchors { right: parent.right; rightMargin: 8 } spacing: 6; Repeater { model: [Theme.blue, Theme.mauve, Theme.pink]; Rectangle { required property color modelData; width: 14; height: 14; radius: 7; color: modelData } } }
    }
    GridView {
        id: grid
        width: parent.width; height: Math.min(3.4, Math.max(1, Math.ceil(root.pictures.length / 4))) * cellHeight
        cellWidth: Math.floor(width / 4); cellHeight: 110
        clip: true; model: root.pictures
        delegate: Item {
            id: cell
            required property string modelData
            width: grid.cellWidth; height: grid.cellHeight
            ClippingRectangle {
                anchors { fill: parent; margins: 5 }
                radius: 14; color: "#22ffffff"
                border { width: Theme.sharp === cell.modelData ? 2 : area.containsMouse ? 1 : 0; color: Theme.mauve }
                Image { anchors.fill: parent; asynchronous: true; sourceSize.width: 360; fillMode: Image.PreserveAspectCrop; source: "file://" + cell.modelData.split("/").map(encodeURIComponent).join("/") }
            }
            MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: if (!change.running) { change.path = cell.modelData; change.running = true } }
        }
    }
}
