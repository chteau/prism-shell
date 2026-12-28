pragma Singleton
import Quickshell

// What Prism is running on: a guest in GNOME, or the whole desktop on niri.
Singleton {
    readonly property bool full: Quickshell.env("PRISM_SESSION") === "niri"
    readonly property bool blur: full
    // Prism's own GPU settings must not reach the apps it starts: they would turn G-SYNC off in games.
    readonly property var clean: ["env", "-u", "__GL_YIELD", "-u", "__GL_GSYNC_ALLOWED", "-u", "__GL_VRR_ALLOWED", "-u", "__GL_MaxFramesAllowed", "-u", "QT_QPA_PLATFORM", "-u", "QT_WAYLAND_DISABLE_WINDOWDECORATION"]
    // Some apps name their windows differently from their launcher.
    readonly property var aliases: ({ "gnome-terminal-server": "org.gnome.Terminal", "dev.prism.terminal": "prism-terminal" })
    function entryFor(id) {
        id = aliases[id] ?? id
        return DesktopEntries.byId(id) ?? DesktopEntries.heuristicLookup(id)
    }
    function terminal(dir, ...command) { Quickshell.execDetached([...clean, Quickshell.shellPath("../prism"), "terminal", dir, ...command]) }
    function launch(app) {
        const dir = app.workingDirectory || Quickshell.env("HOME")
        if (app.runInTerminal) terminal(dir, ...app.command)
        else Quickshell.execDetached({ command: [...clean, ...app.command], workingDirectory: dir })
    }
}
