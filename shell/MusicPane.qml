import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io

Column {
    id: root
    spacing: 14
    property var levels: []

    Row {
        width: parent.width
        spacing: 16
        Item {
            width: 96; height: 96
            Rectangle { id: artMask; anchors.fill: parent; radius: 16; visible: false; layer.enabled: true }
            Rectangle { anchors.fill: parent; radius: 16; color: Theme.faint; Icon { anchors.centerIn: parent; text: "\uf001"; font.pixelSize: 30; color: Theme.dim } }
            Image {
                anchors.fill: parent
                source: Media.art
                sourceSize: Qt.size(192, 192)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                layer.enabled: true
                layer.effect: MultiEffect { maskEnabled: true; maskSource: artMask }
            }
        }
        Column {
            width: parent.width - 112
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4
            Label { width: parent.width; text: Media.title || "Nothing playing"; font { pixelSize: 16; weight: Font.DemiBold } }
            Label { width: parent.width; text: Media.artist; color: Theme.dim }
            Row {
                spacing: 6
                IconButton { icon: "\uf048"; iconSize: 20; onClicked: Media.player?.previous() }
                IconButton { icon: Media.playing ? "\uf04c" : "\uf04b"; onClicked: Media.player?.togglePlaying() }
                IconButton { icon: "\uf051"; iconSize: 20; onClicked: Media.player?.next() }
            }
        }
    }
    Bar {
        width: parent.width
        implicitHeight: 4
        visible: (Media.player?.length ?? 0) > 0
        value: visible ? Media.player.position / Media.player.length : 0
    }
    Row {
        width: parent.width
        height: 56
        spacing: 4
        Repeater {
            model: 32
            Item {
                required property int index
                width: (root.width - 31 * 4) / 32; height: 56
                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: Math.max(3, (root.levels[parent.index] ?? 0) / 100 * parent.height)
                    radius: width / 2
                    color: Qt.tint(Theme.blue, Qt.alpha(Theme.pink, parent.index / 31))
                }
            }
        }
    }
    Timer { interval: 1000; repeat: true; running: Media.playing; onTriggered: Media.player.positionChanged() }
    // Exists only while this pane is open, and only runs while something plays.
    Process {
        running: Media.playing
        command: ["cava", "-p", Quickshell.shellPath("cava.conf")]
        stdout: SplitParser { onRead: line => root.levels = line.split(";") }
        onRunningChanged: if (!running) root.levels = []
    }
}
