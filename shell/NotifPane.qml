import QtQuick
import Quickshell
import Quickshell.Widgets

Column {
    id: root
    spacing: 10
    Item {
        width: parent.width; height: 28
        Label { anchors.verticalCenter: parent.verticalCenter; text: "Notifications"; font { pixelSize: 15; weight: Font.DemiBold } }
        Label {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            visible: Notifs.list.length > 0; text: "Clear all"; color: Theme.blue
            MouseArea { anchors { fill: parent; margins: -8 } onClicked: Notifs.clear() }
        }
    }
    Label { visible: !Notifs.list.length; text: "Nothing new"; color: Theme.dim }
    ListView {
        width: parent.width
        height: Math.min(contentHeight, 320)
        clip: true; spacing: 8
        model: [...Notifs.list].reverse()
        delegate: Rectangle {
            id: card
            required property var modelData
            width: ListView.view.width; height: body.implicitHeight + 20; radius: 16; color: "#1affffff"
            AppIcon { x: 11; y: 11; size: 32; name: Notifs.iconOf(card.modelData); picture: card.modelData.image }
            Column {
                id: body
                x: 54; y: 10; width: parent.width - 92; spacing: 2
                Label { width: parent.width; text: card.modelData.summary; textFormat: Text.PlainText; font.weight: Font.DemiBold }
                Label { width: parent.width; visible: text; text: card.modelData.body; textFormat: Text.PlainText; color: Theme.dim; wrapMode: Text.Wrap; maximumLineCount: 3 }
                Row {
                    spacing: 14
                    Repeater {
                        model: card.modelData.actions.filter(a => a.text && a.identifier !== "default")
                        Label { required property var modelData; text: modelData.text; color: Theme.blue; height: 24; verticalAlignment: Text.AlignVCenter; MouseArea { anchors.fill: parent; onClicked: parent.modelData.invoke() } }
                    }
                }
            }
            MouseArea { z: -1; anchors.fill: parent; onClicked: { const d = card.modelData.actions.find(a => a.identifier === "default"); d ? d.invoke() : card.modelData.dismiss() } }
            IconButton { anchors { right: parent.right; top: parent.top; margins: 4 } implicitWidth: 28; implicitHeight: 28; icon: "\uf00d"; iconSize: 16; onClicked: card.modelData.dismiss() }
        }
    }
}
