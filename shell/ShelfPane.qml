import QtQuick
import Quickshell

// What was dropped on the notch. Drag it out anywhere.
Column {
    id: root
    spacing: 10
    Rectangle {
        width: parent.width; height: Math.max(130, grid.height + 16); radius: 20
        color: "#10ffffff"; border { width: 1; color: "#1fffffff" }
        Label { visible: !Shelf.files.length; anchors.centerIn: parent; text: "Drop files here, take them out anywhere"; color: Theme.dim }
        Grid {
            id: grid
            x: 8; y: 8
            columns: 4
            Repeater {
                model: Shelf.files
                Item {
                    id: cell
                    required property string modelData
                    readonly property string name: modelData.split("/").pop()
                    readonly property bool busy: Shelf.busy.includes(modelData)
                    width: (root.width - 16) / 4; height: 122
                    Drag.dragType: Drag.Automatic
                    Drag.supportedActions: Qt.CopyAction
                    Drag.mimeData: ({ "text/uri-list": Shelf.url(modelData) })
                    Drag.onDragStarted: Shelf.dragging = true
                    Drag.onDragFinished: Shelf.dragging = false
                    Component.onDestruction: if (Drag.active) Shelf.dragging = false
                    Rectangle { anchors { fill: parent; margins: 3 } radius: 14; color: hover.hovered ? "#14ffffff" : "transparent" }
                    FileIcon { id: icon; y: 8; anchors.horizontalCenter: parent.horizontalCenter; suffix: cell.name.includes(".") ? cell.name.split(".").pop().toLowerCase() : ""; path: cell.modelData; opacity: cell.busy ? 0.4 : 1 }
                    Label { y: 86; x: 8; width: parent.width - 16; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideMiddle; text: cell.busy ? "Shrinking…" : cell.name; textFormat: Text.PlainText; font.pixelSize: 11 }
                    HoverHandler { id: hover }
                    MouseArea {
                        anchors.fill: parent
                        preventStealing: true
                        property point from
                        onPressed: e => from = Qt.point(e.x, e.y)
                        onPositionChanged: e => { if (Math.abs(e.x - from.x) + Math.abs(e.y - from.y) > 10) cell.Drag.active = true }
                        onReleased: cell.Drag.active = false
                        onCanceled: cell.Drag.active = false
                        onDoubleClicked: Quickshell.execDetached([...Session.clean, "xdg-open", cell.modelData])
                    }
                    IconButton { visible: hover.hovered; anchors { right: parent.right; margins: 4 } y: 4; implicitWidth: 26; implicitHeight: 26; iconSize: 14; icon: "\uf00d"; onClicked: Shelf.remove(cell.modelData) }
                    IconButton { visible: hover.hovered && !cell.busy && Shelf.shrinkable(cell.modelData); x: 4; y: 4; implicitWidth: 26; implicitHeight: 26; iconSize: 14; icon: "\uf066"; onClicked: Shelf.shrink(cell.modelData) }
                }
            }
        }
    }
    Item {
        visible: Shelf.files.length > 0
        width: parent.width; height: 20
        Label { x: 14; text: "The arrows make a picture or video smaller to send"; color: Theme.dim; font.pixelSize: 11 }
        Label { anchors { right: parent.right; rightMargin: 14 } text: "Clear all"; color: Theme.mauve; font.pixelSize: 11; MouseArea { anchors { fill: parent; margins: -6 } onClicked: Shelf.set([]) } }
    }
}
