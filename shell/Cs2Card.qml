import QtQuick

Rectangle {
    id: root
    property var game
    property var me
    readonly property color ct: "#89b4fa"
    readonly property color tt: "#f9c97c"
    readonly property bool planted: game.bomb === "planted"
    property real remains: 40
    radius: 26
    color: "#e6101019"
    border { width: 1; color: planted ? "#80f38ba8" : "#26ffffff" }
    // The game says when the bomb is planted, not how long is left: it goes off after 40 seconds.
    function count() { remains = Math.max(0, 40 - (Date.now() / 1000 - game.planted)) }
    onPlantedChanged: if (planted) count()
    Timer { interval: 100; repeat: true; running: root.planted; onTriggered: root.count() }

    component Score: Label { font { pixelSize: 44; weight: Font.DemiBold; features: { "tnum": 1 } } }
    Row {
        anchors.horizontalCenter: parent.horizontalCenter; y: 12; spacing: 26
        Score { width: 90; horizontalAlignment: Text.AlignRight; text: root.game.ct; color: root.ct; font.underline: root.game.team === "CT" }
        Column {
            width: 190; anchors.verticalCenter: parent.verticalCenter; spacing: 2
            Label {
                width: parent.width; horizontalAlignment: Text.AlignHCenter
                text: root.planted ? root.remains.toFixed(1) : root.game.bomb === "defused" ? "Defused" : root.game.bomb === "exploded" ? "Exploded" : root.game.phase === "live" ? "Round " + (root.game.round + 1) : root.game.phase === "warmup" ? "Warm-up" : root.game.phase === "intermission" ? "Half-time" : "Game over"
                color: root.planted ? (root.remains < 10 ? "#f38ba8" : "#fab387") : Theme.text
                font { pixelSize: root.planted ? 30 : 19; weight: Font.DemiBold; features: { "tnum": 1 } }
            }
            Label {
                width: parent.width; horizontalAlignment: Text.AlignHCenter; color: Theme.dim; font.pixelSize: 12
                // A defuse takes 10 seconds, 5 with a kit.
                text: root.planted ? (root.remains >= 10 ? "Bomb planted" : root.remains >= 5 ? "Only with a kit" : "Too late") : root.game.map.replace(/^(de|cs|ar)_/, "").replace(/^./, c => c.toUpperCase())
            }
        }
        Score { width: 90; text: root.game.t; color: root.tt; font.underline: root.game.team === "T" }
    }
    Rectangle { visible: root.planted; x: 28; y: 78; height: 4; radius: 2; width: (parent.width - 56) * root.remains / 40; color: root.remains < 10 ? "#f38ba8" : "#fab387" }
    Row {
        anchors.horizontalCenter: parent.horizontalCenter; y: 92; spacing: 34
        Repeater {
            model: [["Kills", root.me.kills], ["Deaths", root.me.deaths], ["Assists", root.me.assists], ["K/D", root.me.deaths ? (root.me.kills / root.me.deaths).toFixed(2) : root.me.kills], ["MVP", root.me.mvps], ["This round", root.me.round], ["Money", "$" + (root.me.money ?? 0)]]
            Column {
                required property var modelData
                Label { anchors.horizontalCenter: parent.horizontalCenter; text: parent.modelData[1] ?? 0; font { pixelSize: 17; weight: Font.DemiBold; features: { "tnum": 1 } } }
                Label { anchors.horizontalCenter: parent.horizontalCenter; text: parent.modelData[0]; color: Theme.dim; font.pixelSize: 11 }
            }
        }
    }
}
