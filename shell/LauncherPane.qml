import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Widgets

// Apps, sums, project commands ("huebass build") and files. ProjectsPane reuses it with its own list.
Column {
    id: root
    signal launched
    property string hint: "Apps, files, sums, commands"
    property var items: DesktopEntries.applications.values.filter(a => !a.noDisplay).map(a => ({ name: a.name, icon: a.icon, words: [a.genericName, ...a.keywords], open: () => Session.launch(a) }))
    property bool everything: true
    property bool sorted: true
    spacing: 10
    property int current: 0
    property var files: []
    readonly property string query: search.text.trim()

    readonly property var sum: {
        const q = query.replace(/,/g, ".").replace(/\^/g, "**").replace(/(\d+(?:\.\d+)?)%/g, "($1/100)")
        // Digits and operators only, so nothing but arithmetic can run.
        if (!everything || !/^[\d\s.+*/()-]+$/.test(q) || !/\d\s*\)*\s*[+*/-]/.test(q)) return []
        try {
            const v = Function("return (" + q + ")")()
            if (!Number.isFinite(v)) return []
            const text = String(Number(v.toPrecision(12)))
            return [{ name: "= " + text, sub: "Enter copies it", glyph: "\uf1ec", open: () => Quickshell.execDetached(["wl-copy", "--", text]) }]
        } catch (e) { return [] }
    }
    readonly property var commands: {
        const [first, ...rest] = query.toLowerCase().split(/\s+/), want = rest.join(" ")
        if (!everything || !rest.length || !first) return []
        const out = []
        for (const p of Feed.info.projects.filter(p => p.name.toLowerCase().includes(first)))
            for (const [name, cmd] of Object.entries(p.cmds)) if (name.toLowerCase().startsWith(want)) out.push({ name: p.name + "  " + name, sub: cmd, glyph: "\uf120", open: () => Feed.runIn(p, cmd) })
        return out.slice(0, 5)
    }
    readonly property var matches: {
        const q = query.toLowerCase()
        const score = a => {
            const n = a.name.toLowerCase()
            if (!q || n.startsWith(q)) return 0
            if (n.split(/[\s-]+/).some(w => w.startsWith(q))) return 1
            if (n.includes(q)) return 2
            return (a.words ?? []).some(k => k?.toLowerCase().includes(q)) ? 3 : -1
        }
        return items.map((a, i) => ({ a: a, s: score(a), i: i })).filter(r => r.s >= 0)
            .sort((x, y) => x.s - y.s || (sorted ? x.a.name.localeCompare(y.a.name) : x.i - y.i)).map(r => r.a)
    }
    readonly property var results: [...sum, ...commands, ...matches.slice(0, 6), ...files].slice(0, 7)
    onResultsChanged: current = Math.max(0, Math.min(current, results.length - 1))
    onQueryChanged: { current = 0; files = []; if (everything && query.length > 2) wait.restart() }
    function run(item) { if (item) { item.open(); launched() } }

    Timer { id: wait; interval: 180; onTriggered: { find.running = false; find.query = root.query; find.running = true } }
    Process {
        id: find
        property string query
        command: ["sh", "-c", 'f=$(command -v fdfind || command -v fd) && exec timeout 3 "$f" "$@"', "sh", "--fixed-strings", "--ignore-case", "--type", "f", "--type", "d", "--max-results", "5", "--exclude", "node_modules", "--exclude", "target", "--", query, Quickshell.env("HOME"), ...(Quickshell.env("PRISM_SEARCH") || "").split(":").filter(d => d)]
        stdout: StdioCollector {
            onStreamFinished: if (find.query === root.query) root.files = text.split("\n").filter(p => p).map(p => {
                const path = p.replace(/\/$/, "")
                return { name: path.split("/").pop(), sub: path.replace(Quickshell.env("HOME"), "~"), glyph: p.endsWith("/") ? "\uf07b" : "\uf15b", open: () => Quickshell.execDetached(p.endsWith("/") ? [...Session.clean, Quickshell.shellPath("../prism"), "files", path] : [...Session.clean, "gio", "open", path]) }
            })
        }
    }

    PaneSearch { id: search; width: parent.width; hint: root.hint; onStep: (dx, dy) => root.current = Math.max(0, Math.min(root.results.length - 1, root.current + dy)); onAccepted: root.run(root.results[root.current]) }
    Column {
        width: parent.width
        height: 7 * 46
        Repeater {
            model: root.results
            Rectangle {
                id: row
                required property var modelData
                required property int index
                width: root.width; height: 46; radius: 14
                color: index === root.current ? "#24ffffff" : "transparent"
                Icon { visible: !!row.modelData.glyph; x: 14; anchors.verticalCenter: parent.verticalCenter; text: row.modelData.glyph ?? ""; color: Theme.blue; font.pixelSize: 20 }
                AppIcon { visible: !row.modelData.glyph; x: 10; anchors.verticalCenter: parent.verticalCenter; size: 32; name: row.modelData.glyph ? "" : row.modelData.icon }
                Column {
                    x: 54; width: parent.width - 64; anchors.verticalCenter: parent.verticalCenter
                    Label { width: parent.width; text: row.modelData.name; textFormat: Text.PlainText; font.pixelSize: 14 }
                    Label { visible: !!row.modelData.sub; width: parent.width; text: row.modelData.sub ?? ""; textFormat: Text.PlainText; elide: Text.ElideMiddle; color: Theme.dim; font.pixelSize: 11 }
                }
                MouseArea { anchors.fill: parent; hoverEnabled: true; onPositionChanged: root.current = row.index; onClicked: root.run(row.modelData) }
            }
        }
    }
}
