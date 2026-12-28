import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

// While a Steam game runs: no notifications, and the sound output you last used for playing.
Scope {
    id: root
    readonly property string playing: Feed.info.playing
    property string game: ""
    property real since: 0
    property string before: ""      // output to go back to
    onPlayingChanged: playing ? begin() : end()

    function use(name) {
        const node = Pipewire.nodes.values.find(n => n.isSink && !n.isStream && n.name === name)
        if (node) Pipewire.preferredDefaultAudioSink = node
    }
    function begin() {
        game = Feed.info.games.find(g => g.id === playing)?.name ?? "Game"
        since = Date.now()
        before = Audio.sink?.name ?? ""
        Notifs.gaming = true
        if (saved.output && saved.output !== before) use(saved.output)
        settled.restart()
    }
    function end() {
        const minutes = Math.round((Date.now() - since) / 60000), mine = Audio.sink?.name ?? ""
        Notifs.gaming = false
        // Whatever you played with is what the next game starts with.
        if (settled.done && mine && mine !== saved.output) { saved.output = mine; file.writeAdapter() }
        if (before && before !== mine) use(before)
        settled.done = false
        if (minutes >= 1) later.start()
    }
    Timer { id: settled; property bool done: false; interval: 5000; onTriggered: done = true }
    // The game's window needs a moment to go away.
    Timer {
        id: later
        interval: 1500
        onTriggered: Feed.announce({ icon: "\uf11b", color: Theme.blue, title: root.game, text: "You played " + Feed.hours((Date.now() - root.since) / 60000), open: null })
    }
    FileView {
        id: file
        path: Quickshell.env("HOME") + "/.config/prism/game.json"
        blockLoading: true
        printErrors: false
        JsonAdapter { id: saved; property string output: "" }
    }
}
