pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Files put down on the notch. Only their places are kept, nothing is copied or moved.
Singleton {
    id: root
    readonly property var files: saved.files
    property bool dragging: false   // out of the shelf: the notch has to stay
    property var busy: []           // being made smaller
    function url(path) { return "file://" + path.split("/").map(encodeURIComponent).join("/") }
    function add(paths) { set([...files, ...paths.filter(p => !files.includes(p))].slice(-24)) }
    function remove(path) { set(files.filter(p => p !== path)) }
    function set(list) { saved.files = list; store.writeAdapter() }
    function shrinkable(path) { return /\.(mp4|mkv|webm|mov|avi|png|jpe?g|webp|bmp)$/i.test(path) && !path.includes(" (small).") }
    function shrink(path) { if (!busy.includes(path)) { busy = [...busy, path]; job.createObject(root, { path }) } }
    Component {
        id: job
        Process {
            id: work
            required property string path
            running: true
            command: [Quickshell.shellPath("shrink"), path]
            stdout: StdioCollector { id: made }
            onExited: code => {
                root.busy = root.busy.filter(p => p !== work.path)
                const out = made.text.trim()
                if (code === 0 && out) root.set(root.files.includes(work.path) ? root.files.map(p => p === work.path ? out : p) : [...root.files, out])
                else Feed.announce({ icon: "\uf057", color: "#f38ba8", title: "Could not make it smaller", text: work.path.split("/").pop(), open: null })
                work.destroy()
            }
        }
    }
    FileView {
        id: store
        path: Quickshell.env("HOME") + "/.local/state/prism/shelf.json"
        blockLoading: true; printErrors: false
        JsonAdapter { id: saved; property var files: [] }
    }
}
