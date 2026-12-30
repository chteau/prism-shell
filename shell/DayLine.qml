import QtQuick
import Quickshell
import Quickshell.Io

// The chosen day, minute by minute: which app you used when. Slide along it and bring those windows back.
Column {
    id: root
    signal done
    property date day
    readonly property string key: Qt.formatDate(day, "yyyy-MM-dd")
    property var moments: []
    property int at: -1
    readonly property var here: moments[at] ?? null
    readonly property var span: {
        if (!moments.length) return [0, 1]
        const a = moments[0].at, b = moments[moments.length - 1].at + 30
        return [a, Math.max(b, a + 1800)]
    }
    // Stretches with the same app in front; a hole longer than two notes means the computer was off.
    readonly property var stretches: {
        const out = []
        moments.forEach((m, i) => {
            const end = Math.min(moments[i + 1]?.at ?? m.at + 30, m.at + 630), app = m.windows[m.front]?.app ?? "", last = out[out.length - 1]
            if (last && last.app === app && m.at - last.end < 2) last.end = end
            else out.push({ app, from: m.at, end })
        })
        return out
    }
    readonly property var names: [...new Set(moments.map(m => m.windows[m.front]?.app ?? "").filter(a => a))]
    function hue(app) { const i = names.indexOf(app); return i < 0 ? "#22ffffff" : Qt.hsla((0.72 + i * 0.381) % 1, 0.62, 0.74, 1) }
    function pick(x) {
        const t = span[0] + Math.max(0, Math.min(1, x / line.width)) * (span[1] - span[0])
        let best = 0
        moments.forEach((m, i) => { if (m.at <= t) best = i })
        at = best
    }
    onKeyChanged: load.exec([Quickshell.shellPath("history"), "day", key])
    Component.onCompleted: load.exec([Quickshell.shellPath("history"), "day", key])
    Process { id: load; stdout: StdioCollector { onStreamFinished: { root.moments = JSON.parse(text || "[]"); root.at = root.moments.length - 1 } } }
    Reopen { id: back; onExited: root.done() }
    spacing: 8

    Item {
        width: parent.width; height: 18
        Label { text: root.here ? Qt.formatTime(new Date(root.here.at * 1000), "HH:mm") : ""; font { weight: Font.DemiBold; features: { "tnum": 1 } } }
        Label { x: 48; width: parent.width - 150; textFormat: Text.PlainText; color: Theme.dim; text: { const w = root.here?.windows[root.here.front]; return w ? (Session.entryFor(w.app)?.name ?? w.app) + (w.title ? "  ·  " + w.title : "") : "" } }
        Label { anchors.right: parent.right; text: "Bring it back"; color: Theme.mauve; MouseArea { anchors { fill: parent; margins: -6 } onClicked: if (root.at >= 0) back.bring("restore", root.key, String(root.at)) } }
    }
    Rectangle {
        id: line
        width: parent.width; height: 26; radius: 9; color: "#14ffffff"
        Repeater {
            model: root.stretches
            Rectangle {
                required property var modelData
                x: (modelData.from - root.span[0]) / (root.span[1] - root.span[0]) * line.width
                width: Math.max(1, (modelData.end - modelData.from) / (root.span[1] - root.span[0]) * line.width)
                y: 3; height: 20; radius: Math.min(4, width / 2); color: root.hue(modelData.app); opacity: 0.85
            }
        }
        Rectangle { visible: root.here !== null; x: root.here ? (root.here.at - root.span[0]) / (root.span[1] - root.span[0]) * line.width - 1.5 : 0; y: -3; width: 3; height: 32; radius: 1.5; color: "white" }
        MouseArea { anchors { fill: parent; margins: -4 } onPressed: e => root.pick(e.x - 4); onPositionChanged: e => root.pick(e.x - 4) }
    }
    Row {
        spacing: 8; height: 30
        Repeater {
            model: root.here ? [...new Set(root.here.windows.map(w => w.app))].slice(0, 10) : []
            AppIcon { required property string modelData; size: 28; name: Session.entryFor(modelData)?.icon ?? modelData }
        }
    }
}
