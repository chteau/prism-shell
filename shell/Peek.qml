import QtQuick
import Quickshell
import Quickshell.Io

// Space in Prism Files: the file itself on a sheet of glass. Arrows go on to the next one.
Item {
    id: root
    property var entry: null        // { path, name, suffix, dir }
    readonly property bool open: entry !== null
    property var info: ({})
    property bool settled: false    // you stopped on this file
    signal closed
    signal launch
    readonly property string kind: !entry ? "" : entry.dir ? "info" : ["png", "jpg", "jpeg", "webp", "gif", "svg", "bmp"].includes(entry.suffix) ? "picture"
        : ["mp4", "mkv", "webm", "mov", "avi", "m4v"].includes(entry.suffix) ? "video" : ["mp3", "flac", "wav", "ogg", "opus", "m4a", "aac"].includes(entry.suffix) ? "sound"
        : ["glb", "gltf", "obj", "stl", "fbx", "dae", "ply"].includes(entry.suffix) ? "model" : "read"
    readonly property string url: entry ? "file://" + entry.path.split("/").map(encodeURIComponent).join("/") : ""
    function load() { info = {}; reader.path = entry?.path ?? ""; if (entry && (kind === "read" || kind === "info")) reader.exec([Quickshell.shellPath("peek"), entry.path]) }
    onEntryChanged: { info = {}; settled = false; settle.restart(); Qt.callLater(load) }
    Process { id: reader; property string path; stdout: StdioCollector { onStreamFinished: { if (reader.path !== root.entry?.path || !["read", "info"].includes(root.kind)) return; try { root.info = JSON.parse(text) } catch (e) { root.info = { kind: "info", text: "This file cannot be shown" } } } } }

    visible: opacity > 0
    opacity: open ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 140 } }
    Rectangle { anchors.fill: parent; color: "#990b0b12"; radius: 14 }
    MouseArea { anchors.fill: parent; enabled: root.open; hoverEnabled: true; onClicked: root.closed(); onWheel: {} }
    Rectangle {
        id: sheet
        anchors.centerIn: parent
        width: parent.width - 80; height: parent.height - 60
        scale: root.open ? 1 : 0.95
        Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        radius: 22; color: "#f2141420"
        border { width: 1; color: "#33ffffff" }
        MouseArea { anchors.fill: parent; onWheel: {} }
        Label { x: 22; y: 15; width: parent.width - 260; text: root.entry?.name ?? ""; textFormat: Text.PlainText; font { pixelSize: 14; weight: Font.DemiBold } }
        Row {
            anchors { right: parent.right; rightMargin: 12 } y: 8; spacing: 8
            Label { anchors.verticalCenter: parent.verticalCenter; text: root.info.note ?? ""; color: Theme.dim; font.pixelSize: 12 }
            Label { anchors.verticalCenter: parent.verticalCenter; leftPadding: 10; rightPadding: 6; text: "Open"; color: Theme.mauve; MouseArea { anchors { fill: parent; margins: -6 } onClicked: root.launch() } }
            IconButton { implicitWidth: 30; implicitHeight: 30; iconSize: 17; icon: "\uf00d"; onClicked: root.closed() }
        }
        Item {
            id: body
            anchors { fill: parent; margins: 18; topMargin: 48 }
            clip: true
            Loader {
                anchors.fill: parent
                active: root.kind === "picture"
                sourceComponent: root.entry?.suffix === "gif" ? moving : still
                Component { id: still; Image { source: root.url; asynchronous: true; autoTransform: true; fillMode: Image.PreserveAspectFit; sourceSize: Qt.size(body.width * 1.5, body.height * 1.5) } }
                Component { id: moving; AnimatedImage { source: root.url; fillMode: Image.PreserveAspectFit } }
            }
            // Their modules are only loaded when needed.
            Loader { id: media; anchors.fill: parent; active: root.settled && (root.kind === "video" || root.kind === "sound"); source: "PeekMedia.qml"; onLoaded: { item.sound = root.kind === "sound"; item.source = root.url } }
            // Qt crashes when a 3D view goes away right after it came: there is one, kept, and it waits until you stop on a model.
            Loader { id: model; anchors.fill: parent; active: false; visible: root.kind === "model" && item?.source == root.url; source: "PeekModel.qml"; onLoaded: item.source = root.url }
            Timer { id: settle; interval: 220; onTriggered: { root.settled = true; if (root.kind === "model") { if (model.item) model.item.source = root.url; else model.active = true } } }
            Flickable {
                anchors.fill: parent; visible: root.info.kind === "text"
                contentWidth: Math.max(width, code.implicitWidth); contentHeight: code.implicitHeight; clip: true
                Text { id: code; text: root.info.kind === "text" ? root.info.text : ""; textFormat: Text.RichText; color: Theme.text; font { family: "monospace"; pixelSize: 13 } }
            }
            ListView {
                anchors.fill: parent; visible: root.info.kind === "pages"; spacing: 12; clip: true
                model: root.info.pages ?? []
                delegate: Item {
                    required property string modelData
                    width: ListView.view.width; height: page.height
                    Image { id: page; width: Math.min(parent.width, 760); anchors.horizontalCenter: parent.horizontalCenter; fillMode: Image.PreserveAspectFit; asynchronous: true; cache: false; source: "file://" + parent.modelData }
                }
            }
            Column {
                anchors.centerIn: parent; visible: root.info.kind === "info"; spacing: 16
                FileIcon { anchors.horizontalCenter: parent.horizontalCenter; scale: 1.6; folder: root.entry?.dir ?? false; suffix: root.entry?.suffix ?? ""; path: root.entry?.path ?? "" }
                Item { width: 1; height: 14 }
                Label { width: Math.min(560, body.width - 40); horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; maximumLineCount: 3; text: root.info.text ?? ""; color: Theme.dim }
            }
        }
    }
}
