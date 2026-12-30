import QtQuick
import QtMultimedia

Item {
    id: root
    property alias source: player.source
    property bool sound
    function time(ms) { const s = Math.floor(ms / 1000); return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0") }
    MediaPlayer { id: player; audioOutput: AudioOutput {} videoOutput: screen; autoPlay: true; loops: hasVideo && duration < 15000 ? MediaPlayer.Infinite : 1 }
    VideoOutput { id: screen; anchors { fill: parent; bottomMargin: 44 } visible: player.hasVideo }
    Icon { anchors.centerIn: parent; visible: root.sound; text: "\uf001"; font.pixelSize: 90; color: Theme.mauve }
    Label { anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: 80 } visible: player.error !== MediaPlayer.NoError; text: "This file cannot be played"; color: Theme.dim }
    MouseArea { anchors.fill: screen; onClicked: player.playing ? player.pause() : player.play() }
    IconButton { id: button; anchors { left: parent.left; bottom: parent.bottom } iconSize: 19; icon: player.playing ? "\uf04c" : "\uf04b"; onClicked: player.playing ? player.pause() : player.play() }
    Bar { anchors { left: button.right; leftMargin: 10; right: clock.left; rightMargin: 14; verticalCenter: button.verticalCenter } interactive: player.seekable; value: player.duration ? player.position / player.duration : 0; onMoved: v => player.position = v * player.duration }
    Label { id: clock; anchors { right: parent.right; verticalCenter: button.verticalCenter } text: root.time(player.position) + " / " + root.time(player.duration); color: Theme.dim; font { pixelSize: 12; features: { "tnum": 1 } } }
}
