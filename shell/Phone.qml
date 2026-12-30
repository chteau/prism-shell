pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Phones, through the `phone` helper. It only runs while the link is on; off until you turn it on.
Singleton {
    id: root
    property bool wanted: false     // set by the shell in the full session
    property alias on: saved.on
    property var info: ({ url: "", qr: "", phones: [], pairing: false, code: "", problem: "" })
    function toggle() { saved.on = !saved.on; store.writeAdapter() }
    function ask(o) { if (link.running) link.write(JSON.stringify(o) + "\n") }
    function share() { ask({ do: "files", files: Shelf.files }) }
    Connections { target: Shelf; function onFilesChanged() { root.share() } }
    Process {
        id: link
        running: root.wanted && saved.on
        command: [Quickshell.shellPath("phone")]
        stdinEnabled: true
        onStarted: root.share()
        onExited: root.info = { url: "", qr: "", phones: [], pairing: false, code: "", problem: saved.on ? "The phone link stopped" : "" }
        stdout: SplitParser {
            onRead: line => {
                const m = JSON.parse(line)
                const say = (icon, title, text, open) => Feed.announce({ icon, color: Theme.mauve, title, text, open })
                if (m.state) root.info = m.state
                else if (m.got === "text") say("\uf0ea", "Copied from your phone", m.text, null)
                else if (m.got === "file") { Shelf.add([m.path]); say("\uf019", "From your phone", m.path.split("/").pop(), () => Quickshell.execDetached([...Session.clean, "gio", "open", m.path])) }
                else if (m.sent !== undefined) say("\uf0ea", m.sent ? "Ready on your phone" : "The clipboard has no text", m.sent, null)
            }
        }
    }
    FileView { id: store; path: Quickshell.env("HOME") + "/.config/prism/phone.json"; blockLoading: true; printErrors: false; JsonAdapter { id: saved; property bool on: false } }
}
