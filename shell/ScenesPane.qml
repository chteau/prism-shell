import QtQuick
import Quickshell

Column {
    id: root
    signal done
    spacing: 10
    Rectangle {
        width: parent.width; height: 64; radius: 20; color: Focus.on ? Theme.tint(Theme.mauve, 0.16) : "#10ffffff"
        border { width: 1; color: Focus.on ? Theme.tint(Theme.mauve, 0.45) : "#14ffffff" }
        Icon { x: 18; anchors.verticalCenter: parent.verticalCenter; text: "\uf192"; color: Focus.on ? Theme.mauve : Theme.dim }
        Label { x: 54; y: 13; text: Focus.on ? Focus.clock : "Focus"; font { pixelSize: 15; weight: Font.DemiBold; features: { "tnum": 1 } } }
        Label { x: 54; y: 34; text: Focus.on ? "Only what you are working on" : "Dims everything else"; color: Theme.dim; font.pixelSize: 11 }
        Row {
            anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } spacing: 6
            Repeater {
                model: Focus.on ? ["Stop"] : [15, 25, 50]
                Rectangle {
                    required property var modelData
                    width: Focus.on ? 74 : 54; height: 34; radius: 17; color: tap.containsMouse ? "#2effffff" : "#1affffff"
                    Label { anchors.centerIn: parent; text: typeof modelData === "number" ? modelData + " min" : modelData; font.pixelSize: 12 }
                    MouseArea { id: tap; anchors.fill: parent; hoverEnabled: true; onClicked: { if (Focus.on) Focus.stop(); else { Focus.start(parent.modelData); root.done() } } }
                }
            }
        }
    }
    Repeater {
        model: Scenes.list
        Rectangle {
            id: card
            required property var modelData
            readonly property var apps: [...new Set(modelData.windows.map(w => w.app))]
            width: root.width; height: 64; radius: 20; color: over.hovered ? "#24ffffff" : "#10ffffff"
            HoverHandler { id: over }
            Label { x: 18; y: 13; width: parent.width - 250; text: card.modelData.name; textFormat: Text.PlainText; font { pixelSize: 15; weight: Font.DemiBold } }
            Label { x: 18; y: 34; text: [card.apps.length + (card.apps.length === 1 ? " app" : " apps"), card.modelData.quiet ? "quiet" : ""].filter(t => t).join("  ·  "); color: Theme.dim; font.pixelSize: 11 }
            MouseArea { anchors.fill: parent; onClicked: { Scenes.start(card.modelData.name); root.done() } }
            Row {
                anchors { right: parent.right; rightMargin: over.hovered ? 48 : 16; verticalCenter: parent.verticalCenter } spacing: 6
                Behavior on anchors.rightMargin { NumberAnimation { duration: 120 } }
                Repeater { model: card.apps.slice(0, 5); AppIcon { required property string modelData; size: 30; name: Session.entryFor(modelData)?.icon ?? modelData } }
            }
            IconButton { visible: over.hovered; anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } implicitWidth: 30; implicitHeight: 30; iconSize: 16; icon: "\uf1f8"; onClicked: Scenes.remove(card.modelData.name) }
        }
    }
    PaneSearch { id: name; width: parent.width; glyph: "\uf00a"; hint: "Save what is open now as…"; onAccepted: { Scenes.save(text); text = "" } }
    Label { x: 14; width: parent.width - 28; text: "A scene keeps your apps, wallpaper, sound output and do not disturb"; color: Theme.dim; font.pixelSize: 11 }
}
