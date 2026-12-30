pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Claude conversations, Steam games, projects and time spent, from the `feed` helper.
Singleton {
    id: root
    property var info: ({ live: [], recent: [], claude: [], played: [], games: [], projects: [], playing: "", github: null })
    // working, waiting (needs an answer) or "" when nothing is going on.
    readonly property string claude: info.live.some(s => waiting(s)) ? "waiting" : info.live.some(s => s.status === "busy") ? "working" : ""
    property var event: null        // { icon, color, title, text, open }
    signal happened

    function waiting(s) { return s.status !== "busy" && s.status !== "idle" }
    function windowOf(title) { return ToplevelManager.toplevels.values.find(w => title && w.title.includes(title)) }
    function announce(e) { event = e; happened() }
    // Goes to an open conversation, and types into it.
    function show(s) { const w = windowOf(s.title); if (w) w.activate(); else announce({ icon: "\uf059", color: "#fab387", title: "Its window could not be found", text: s.title, open: null }) }
    function say(s, text) { if (!saying.running) { saying.title = s.title; saying.exec([Quickshell.shellPath("say"), s.title, text]) } }
    Process {
        id: saying
        property string title
        stderr: StdioCollector { id: why }
        onExited: code => { if (code) root.announce({ icon: "\uf057", color: "#f38ba8", title: why.text.trim() || "The message was not sent", text: saying.title, open: null }) }
    }
    function resume(c) {
        const open = c.status !== undefined && c.status !== "" ? windowOf(c.title) : null
        if (open) return open.activate()
        const sh = Quickshell.env("SHELL") || "bash"
        Session.terminal(c.cwd, sh, "-ic", "claude --resume " + c.id + "; exec " + sh)
    }
    function play(g) { Quickshell.execDetached([...Session.clean, "steam", "steam://rungameid/" + g.id]) }
    // Runs a command in the project, then tells the notch how it went if it took a while.
    function runIn(p, cmd) {
        const q = s => "'" + s.replace(/'/g, "'\\''") + "'", sh = Quickshell.env("SHELL") || "bash"
        Session.terminal(p.path, sh, "-ic", `echo ${q("$ " + cmd)}; ${cmd}; c=$?; [ $SECONDS -ge 10 ] && ${q(Quickshell.shellPath("../prism"))} done $c $SECONDS ${q(p.name + ": " + cmd)}; exec ${sh}`)
    }
    function openProject(p) { Quickshell.execDetached([...Session.clean, Quickshell.shellPath("project"), p.path]) }
    function hours(min) { return min < 60 ? Math.round(min) + " min" : min < 600 ? (min / 60).toFixed(1).replace(".0", "") + " h" : Math.round(min / 60) + " h" }

    Process {
        running: Session.full
        command: [Quickshell.shellPath("feed")]
        stdout: SplitParser {
            onRead: line => {
                const next = JSON.parse(line), old = root.info.live
                root.info = next
                for (const s of next.live) {
                    const was = old.find(o => o.id === s.id)
                    if (!was || was.status === s.status) continue
                    // Nothing to announce when you are already looking at it, or for short answers.
                    if (root.windowOf(s.title)?.activated) continue
                    const go = () => root.windowOf(s.title)?.activate()
                    if (root.waiting(s)) root.announce({ icon: "\uf059", color: "#fab387", title: "Claude needs you", text: s.title, open: go })
                    else if (was.status === "busy" && s.status === "idle" && s.since - was.since > 20000) root.announce({ icon: "\uf058", color: "#a6e3a1", title: "Claude is done", text: s.title, open: go })
                }
            }
        }
    }
}
