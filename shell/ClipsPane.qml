import QtQuick
import Quickshell
import Quickshell.Io

Column {
    id: root
    signal done
    spacing: 10
    property int current: 0
    property var clips: []
    readonly property var results: clips.filter(c => c.text.toLowerCase().includes(search.text.trim().toLowerCase()))
    onResultsChanged: current = Math.max(0, Math.min(current, results.length - 1))
    function run(...args) { Quickshell.execDetached([Quickshell.shellPath("clips"), ...args]) }
    function copy(c) { if (c) { run("copy", c.id); done() } }
    function remove(c) { if (c) { run("remove", c.id); clips = clips.filter(x => x !== c) } }
    Process { running: true; command: [Quickshell.shellPath("clips"), "list"]; stdout: StdioCollector { onStreamFinished: root.clips = JSON.parse(text) } }

    PaneSearch { id: search; width: parent.width; hint: "Search what you copied"; onStep: (dx, dy) => root.current = Math.max(0, Math.min(root.results.length - 1, root.current + dy)); onAccepted: root.copy(root.results[root.current]); onRemoved: root.remove(root.results[root.current]) }
    ListView {
        width: parent.width; height: Math.min(7, Math.max(1, root.results.length)) * 50
        clip: true; model: root.results; currentIndex: root.current
        delegate: Rectangle {
            id: row
            required property var modelData
            required property int index
            width: ListView.view.width; height: 50; radius: 14
            color: index === root.current ? "#24ffffff" : "transparent"
            Image { visible: row.modelData.image; x: 12; y: 5; width: 64; height: 40; asynchronous: true; fillMode: Image.PreserveAspectFit; sourceSize.height: 80; source: row.modelData.image ? "file://" + row.modelData.image : "" }
            Label { x: row.modelData.image ? 88 : 14; width: parent.width - x - 12; anchors.verticalCenter: parent.verticalCenter; textFormat: Text.PlainText; maximumLineCount: 2; wrapMode: Text.Wrap; text: row.modelData.text.replace(/\s+/g, " ") }
            MouseArea { anchors.fill: parent; hoverEnabled: true; onPositionChanged: root.current = row.index; onClicked: root.copy(row.modelData) }
        }
        Label { visible: !root.results.length; anchors.centerIn: parent; text: root.clips.length ? "Nothing matches" : "Nothing copied yet"; color: Theme.dim }
    }
    Item {
        width: parent.width; height: 22
        Label { x: 14; text: "Enter copies  ·  Del removes"; color: Theme.dim; font.pixelSize: 11 }
        Label { anchors { right: parent.right; rightMargin: 14 } text: "Clear all"; color: Theme.mauve; font.pixelSize: 11; MouseArea { anchors { fill: parent; margins: -6 } onClicked: { root.run("clear"); root.clips = [] } } }
    }
}
