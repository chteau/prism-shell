import QtQuick
import Quickshell

Column {
    id: root
    spacing: 10
    readonly property var info: Phone.info
    component Pill: Rectangle {
        id: pill
        property alias text: words.text
        signal clicked
        width: words.implicitWidth + 28; height: 34; radius: 17; color: tap.containsMouse ? "#2effffff" : "#1affffff"
        Label { id: words; anchors.centerIn: parent; font.pixelSize: 12 }
        MouseArea { id: tap; anchors.fill: parent; hoverEnabled: true; onClicked: pill.clicked() }
    }
    Rectangle {
        width: parent.width; height: 52; radius: 20; color: "#10ffffff"
        Label { x: 18; anchors.verticalCenter: parent.verticalCenter; text: "Phone link"; font { pixelSize: 15; weight: Font.DemiBold } }
        Pill { anchors { right: parent.right; rightMargin: 9; verticalCenter: parent.verticalCenter } text: Phone.on ? "Turn off" : "Turn on"; onClicked: Phone.toggle() }
    }
    Label { visible: !Phone.on; x: 14; width: parent.width - 28; wrapMode: Text.Wrap; maximumLineCount: 4; text: "Files, clipboard, notifications and battery, with an iPhone or an Android phone. While it is on, a page is open to your paired phone on your home network. Use it on Wi-Fi you trust."; color: Theme.dim; font.pixelSize: 12 }
    Repeater {
        model: root.info.phones
        Rectangle {
            id: card
            required property var modelData
            width: root.width; height: 56; radius: 20; color: "#10ffffff"
            Image { x: 16; anchors.verticalCenter: parent.verticalCenter; width: 24; height: 24; sourceSize: Qt.size(48, 48); source: Quickshell.shellPath("tabs/phone-on.svg") }
            Label { x: 54; anchors.verticalCenter: parent.verticalCenter; width: 200; text: card.modelData.name; textFormat: Text.PlainText; font.weight: Font.DemiBold }
            Bar { visible: card.modelData.battery >= 0; width: 90; anchors { right: percent.left; rightMargin: 12; verticalCenter: parent.verticalCenter } value: card.modelData.battery / 100 }
            Label { id: percent; visible: card.modelData.battery >= 0; anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter } text: card.modelData.battery + "%" }
        }
    }
    Rectangle {
        visible: Phone.on && root.info.url !== ""
        width: parent.width; height: 172; radius: 20; color: "#10ffffff"
        Rectangle { x: 14; y: 14; width: 144; height: 144; radius: 14; color: "white"; Image { anchors { fill: parent; margins: 6 } sourceSize: Qt.size(264, 264); source: root.info.qr } }
        Column {
            x: 176; y: 16; width: parent.width - 192; spacing: 8
            Label { text: "Files and clipboard"; font.weight: Font.DemiBold }
            Label { width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 4; text: "Scan this with the phone's camera, then add the page to its home screen. What is on the shelf shows up there."; color: Theme.dim; font.pixelSize: 12 }
            Row { spacing: 6; Pill { text: "Send clipboard"; onClicked: Phone.ask({ do: "clip" }) } Pill { text: "New code"; onClicked: Phone.ask({ do: "forget" }) } }
        }
    }
    Rectangle {
        visible: Phone.on
        width: parent.width; height: guide.implicitHeight + 32; radius: 20; color: root.info.pairing ? Theme.tint(Theme.mauve, 0.14) : "#10ffffff"
        Column {
            id: guide
            x: 18; y: 16; width: parent.width - 160; spacing: 4
            Label { text: root.info.code ? (root.info.code === "?" ? "Pair with this phone?" : root.info.code) : "iPhone notifications"; font { pixelSize: root.info.code ? 20 : 14; weight: Font.DemiBold } }
            Label { width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 4; color: Theme.dim; font.pixelSize: 12; text: root.info.code ? "Is this the number on your iPhone?" : root.info.pairing ? "On the iPhone: Settings, Bluetooth, then “Prism”. Say yes to notifications." : "Over Bluetooth, nothing to install. On Android, use the KDE Connect app." }
        }
        Row {
            anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } spacing: 6
            Pill { visible: root.info.code !== ""; text: "Yes"; onClicked: Phone.ask({ do: "answer", yes: true }) }
            Pill { text: root.info.code ? "No" : root.info.pairing ? "Cancel" : "Pair"; onClicked: Phone.ask(root.info.code ? { do: "answer", yes: false } : { do: "pair", on: !root.info.pairing }) }
        }
    }
    Label { visible: Phone.on && root.info.problem !== ""; x: 14; width: parent.width - 28; text: root.info.problem; color: "#fab387"; font.pixelSize: 12 }
}
