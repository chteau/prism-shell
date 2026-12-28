import QtQuick
import Quickshell.Services.Pipewire

Column {
    id: root
    spacing: 18
    // One entry per app that is playing something.
    readonly property var streams: Pipewire.nodes.values.filter(n => n.isStream && n.isSink && n.audio)
    PwObjectTracker { objects: root.streams }
    component Channel: Column {
        id: ch
        property string name
        property var node
        property string icon
        property string mutedIcon
        width: parent.width
        spacing: 8
        Label { text: ch.name; color: Theme.dim; font { pixelSize: 11; weight: Font.DemiBold } }
        Label { width: parent.width; text: ch.node?.description ?? "No device" }
        Row {
            width: parent.width
            spacing: 10
            IconButton { id: mute; icon: ch.node?.audio?.muted ? ch.mutedIcon : ch.icon; active: ch.node?.audio?.muted ?? false; onClicked: if (ch.node?.audio) ch.node.audio.muted = !ch.node.audio.muted }
            Bar { width: parent.width - 100; anchors.verticalCenter: parent.verticalCenter; interactive: true; value: ch.node?.audio?.volume ?? 0; onMoved: v => { if (ch.node?.audio) ch.node.audio.volume = v } }
            Label { width: 44; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; text: Math.round((ch.node?.audio?.volume ?? 0) * 100) + "%" }
        }
    }
    Channel { name: "OUTPUT"; node: Audio.sink; icon: "\uf028"; mutedIcon: "\uf026" }
    Channel { name: "INPUT"; node: Audio.source; icon: "\uf130"; mutedIcon: "\uf131" }
    Column {
        width: parent.width
        spacing: 10
        visible: root.streams.length > 0
        Label { text: "APPS"; color: Theme.dim; font { pixelSize: 11; weight: Font.DemiBold } }
        Repeater {
            model: root.streams.slice(0, 6)
            Row {
                id: app
                required property var modelData
                width: parent.width; spacing: 10
                IconButton { implicitWidth: 28; implicitHeight: 28; iconSize: 17; icon: app.modelData.audio?.muted ? "\uf026" : "\uf028"; active: app.modelData.audio?.muted ?? false; onClicked: app.modelData.audio.muted = !app.modelData.audio.muted }
                Label { width: 118; anchors.verticalCenter: parent.verticalCenter; text: app.modelData.properties["application.name"] || app.modelData.description || app.modelData.name }
                Bar { width: parent.width - 220; anchors.verticalCenter: parent.verticalCenter; interactive: true; value: app.modelData.audio?.volume ?? 0; onMoved: v => app.modelData.audio.volume = v }
                Label { width: 44; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; text: Math.round((app.modelData.audio?.volume ?? 0) * 100) + "%" }
            }
        }
    }
}
