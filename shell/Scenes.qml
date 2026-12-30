pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

// A scene is how your desktop was when you saved it: windows, wallpaper, sound output, do not disturb.
Singleton {
    id: root
    readonly property var list: saved.scenes
    function save(name) { name = name.trim(); if (name && !look.running) { look.name = name; look.running = true } }
    function remove(name) { set(list.filter(s => s.name !== name)) }
    function set(scenes) { saved.scenes = scenes; store.writeAdapter() }
    function start(name) {
        const s = list.find(s => s.name.toLowerCase() === name.toLowerCase())
        if (!s) return Feed.announce({ icon: "\uf057", color: "#f38ba8", title: "No scene has that name", text: name, open: null })
        Notifs.dnd = s.quiet
        const out = Pipewire.nodes.values.find(n => n.isSink && !n.isStream && n.name === s.sink)
        if (out) Pipewire.preferredDefaultAudioSink = out
        if (s.wallpaper && s.wallpaper !== Theme.sharp) Quickshell.execDetached([Quickshell.shellPath("wallpaper"), "set", s.wallpaper])
        open.bring("bring", JSON.stringify(s.windows))
        Feed.announce({ icon: "\uf00a", color: Theme.mauve, title: s.name, text: "Setting the scene", open: null })
    }
    Reopen { id: open }
    Process {
        id: look
        property string name
        command: [Quickshell.shellPath("history"), "look"]
        stdout: StdioCollector {
            onStreamFinished: {
                const scene = { name: look.name, windows: JSON.parse(text || "{}").windows ?? [], wallpaper: Theme.sharp, sink: Audio.sink?.name ?? "", quiet: Notifs.dnd }
                root.set([...root.list.filter(s => s.name !== look.name), scene])
            }
        }
    }
    FileView {
        id: store
        path: Quickshell.env("HOME") + "/.config/prism/scenes.json"
        blockLoading: true; printErrors: false
        JsonAdapter { id: saved; property var scenes: [] }
    }
}
