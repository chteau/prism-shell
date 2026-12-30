import QtQuick
import Quickshell
import Quickshell.Wayland

// The prism of the night opens into what happened while you slept.
PanelWindow {
    id: win
    required property var news
    required property real since
    property real seconds
    property bool shown
    signal done
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "prism-morning"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    color: "transparent"
    readonly property real minutes: (Date.now() / 1000 - since) / 60
    readonly property string span: minutes < 60 ? Math.round(minutes) + " min" : Math.floor(minutes / 60) + " h " + String(Math.floor(minutes % 60)).padStart(2, "0")
    property real open: 0
    FontLoader { id: display; source: Quickshell.shellPath("fonts/InterDisplay-Bold.otf") }
    Component.onCompleted: open = Qt.binding(() => shown ? 1 : 0)
    Behavior on open { NumberAnimation { duration: 900; easing.type: Easing.OutCubic } }

    Rectangle {
        anchors.fill: parent
        color: "#f20a0a12"; opacity: win.open
        focus: true
        Keys.onPressed: win.done()
        MouseArea { anchors.fill: parent; onClicked: win.done() }
        ShaderEffect {
            anchors.horizontalCenter: parent.horizontalCenter
            readonly property real big: Math.min(parent.width, parent.height) * 0.62
            width: big + (230 - big) * win.open; height: width
            y: (parent.height - height) / 2 + (page.y - 222 - (parent.height - height) / 2) * win.open
            property real turn: win.seconds % 36 / 36 * 2 * Math.PI
            property real drift: win.seconds % 90 / 90 * 2 * Math.PI
            property real light: 0.3 + 1.1 * win.open
            property real clear: 1
            fragmentShader: Quickshell.shellPath("shaders/prism.frag.qsb")
        }
        Column {
            id: page
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.max(232, (parent.height - height + 222) / 2) + 40 * (1 - win.open)
            width: Math.min(760, parent.width - 80)
            spacing: 14
            Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: { const h = new Date().getHours(); return h >= 4 && h < 12 ? "Good morning" : h >= 12 && h < 18 ? "Welcome back" : "Good evening" } font { family: display.name; pixelSize: 38; weight: Font.Bold } }
            Label {
                width: parent.width; horizontalAlignment: Text.AlignHCenter; color: Theme.dim; font.pixelSize: 15
                text: [win.span + " of night shift", win.news.allCommits ? win.news.allCommits + (win.news.allCommits === 1 ? " commit" : " commits") : "", win.news.waiting ? win.news.waiting + " waiting for you" : ""].filter(t => t).join("   ·   ")
            }
            Item { width: 1; height: 6 }
            Repeater {
                model: win.news.talks
                Rectangle {
                    id: talk
                    required property var modelData
                    readonly property bool asks: !["", "idle", "busy"].includes(modelData.status)
                    width: page.width; height: 88; radius: 20; color: "#12ffffff"
                    border { width: 1; color: asks ? "#80fab387" : "#1affffff" }
                    Label { x: 20; y: 13; width: parent.width - 260; text: talk.modelData.title; textFormat: Text.PlainText; font { pixelSize: 15; weight: Font.DemiBold } }
                    Label { anchors { right: parent.right; rightMargin: 20 } y: 15; color: talk.asks ? "#fab387" : Theme.dim; font.pixelSize: 12; text: talk.asks ? "needs you" : [talk.modelData.where, talk.modelData.files ? talk.modelData.files + (talk.modelData.files === 1 ? " file" : " files") : "", talk.modelData.status === "busy" ? "still working" : ""].filter(t => t).join("  ·  ") }
                    Label { x: 20; y: 37; width: parent.width - 40; height: 42; text: talk.modelData.said; textFormat: Text.PlainText; color: Theme.dim; wrapMode: Text.Wrap; maximumLineCount: 2; lineHeight: 1.1 }
                }
            }
            Label { visible: win.news.more > 0; text: "and " + win.news.more + " more"; color: Theme.dim; x: 20 }
            Column {
                visible: win.news.commits.length > 0
                width: parent.width; spacing: 5; topPadding: 6
                Repeater {
                    model: win.news.commits
                    Item {
                        required property var modelData
                        width: page.width; height: 18
                        Label { x: 20; width: 130; text: parent.modelData.repo; color: Theme.mauve }
                        Label { x: 160; width: parent.width - 250; text: parent.modelData.text; textFormat: Text.PlainText }
                        Label { anchors { right: parent.right; rightMargin: 20 } text: parent.modelData.id; color: Theme.dim; font { family: "monospace"; pixelSize: 11 } }
                    }
                }
            }
            Label { width: parent.width; topPadding: 10; horizontalAlignment: Text.AlignHCenter; text: "Any key to start"; color: Theme.dim; font.pixelSize: 12 }
        }
    }
}
