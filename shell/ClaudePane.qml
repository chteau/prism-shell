import QtQuick
import Quickshell
import Quickshell.Io

// Every Claude conversation at work: what it is doing now, and a line to answer it.
Column {
    id: root
    signal done
    spacing: 10
    property int current: 0
    property string error
    // The one that waits for you first, then those at work.
    readonly property var talks: [...Feed.info.live].sort((a, b) => rank(a) - rank(b) || b.since - a.since)
    readonly property var chosen: talks[current] ?? null
    readonly property bool typing: chosen !== null && !Feed.waiting(chosen)
    onTalksChanged: current = Math.max(0, Math.min(current, talks.length - 1))
    function rank(s) { return Feed.waiting(s) ? 0 : s.status === "busy" ? 1 : 2 }
    function open(s) { if (s) { Feed.show(s); done() } }

    SystemClock { id: clock; precision: SystemClock.Seconds }
    function lasts(s) {
        const m = Math.max(0, Math.floor((clock.date.getTime() - s.since) / 60000))
        return m < 1 ? "now" : m < 60 ? m + " min" : Math.floor(m / 60) + " h"
    }

    ListView {
        id: list
        width: parent.width; height: Math.min(contentHeight, 4 * 92); spacing: 8
        clip: true; model: root.talks; currentIndex: root.current
        delegate: Rectangle {
            id: card
            required property var modelData
            required property int index
            readonly property bool asks: Feed.waiting(modelData)
            width: ListView.view.width; height: 84; radius: 18
            color: index === root.current ? "#24ffffff" : "#10ffffff"
            border { width: asks ? 1 : 0; color: "#80fab387" }
            Rectangle {
                x: 16; y: 18; width: 9; height: 9; radius: 5
                color: card.asks ? "#fab387" : card.modelData.status === "busy" ? Theme.mauve : "#a6e3a1"
                SequentialAnimation on opacity {
                    running: card.modelData.status === "busy"; loops: Animation.Infinite
                    onRunningChanged: if (!running) parent.opacity = 1
                    NumberAnimation { to: 0.35; duration: 900; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 1; duration: 900; easing.type: Easing.InOutSine }
                }
            }
            Label { x: 36; y: 12; width: parent.width - 150; text: card.modelData.title; textFormat: Text.PlainText; font.weight: Font.DemiBold }
            Label { anchors { right: parent.right; rightMargin: 16 } y: 13; text: (card.asks ? "needs you" : card.modelData.status === "busy" ? "working" : "done") + "  ·  " + root.lasts(card.modelData); color: card.asks ? "#fab387" : Theme.dim; font.pixelSize: 11 }
            Label {
                x: 36; y: 33; width: parent.width - 52; height: 40
                text: card.modelData.doing || card.modelData.where; textFormat: Text.PlainText
                color: Theme.dim; font.pixelSize: 12; wrapMode: Text.Wrap; maximumLineCount: 2
            }
            MouseArea { anchors.fill: parent; onClicked: root.current === card.index ? root.open(card.modelData) : root.current = card.index }
        }
    }
    Label { visible: !root.talks.length; width: parent.width; height: 60; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: "No conversation is open"; color: Theme.dim }
    PaneSearch {
        id: input
        visible: root.talks.length > 0
        width: parent.width
        glyph: "\uf120"
        hint: root.typing ? "Reply to " + root.chosen.title : "Enter opens it, so you can answer there"
        onStep: (dx, dy) => root.current = Math.max(0, Math.min(root.talks.length - 1, root.current + dy))
        onAccepted: {
            const text = input.text.trim()
            if (!text || !root.typing) return root.open(root.chosen)
            Feed.say(root.chosen, text); root.done()
        }
    }
    Label { x: 14; text: root.talks.length ? "Enter sends, or opens the conversation when empty" : ""; visible: text !== ""; color: Theme.dim; font.pixelSize: 11 }
}
