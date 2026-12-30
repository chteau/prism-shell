import QtQuick
import Quickshell
import Quickshell.Io

// Opens the windows that `history` says are missing.
Process {
    id: root
    function bring(...args) { if (!running) exec([Quickshell.shellPath("history"), ...args]) }
    stdout: SplitParser {
        onRead: line => {
            const cmd = JSON.parse(line)
            if (!cmd[0].startsWith("open:")) return Quickshell.execDetached([...Session.clean, ...cmd])
            const id = cmd[0].slice(5), game = id === "cs2" ? "730" : id.match(/^steam_app_(\d+)$/)?.[1]
            if (game) return Feed.play({ id: game })
            const app = Session.entryFor(id)
            if (app) Session.launch(app)
        }
    }
}
