pragma Singleton
import QtQuick
import Quickshell

// Only the window you work in, no notifications, and a clock in the notch's edge.
Singleton {
    id: root
    property bool on: false
    property real total: 0
    property real left: 0
    property real until: 0
    readonly property real part: total ? 1 - left / total : 0
    readonly property string clock: Math.floor(left / 60) + ":" + String(Math.floor(left % 60)).padStart(2, "0")
    function start(minutes) { total = minutes * 60; left = total; until = Date.now() + total * 1000; on = true }
    function stop() { on = false }
    function toggle() { on ? stop() : start(25) }
    onOnChanged: { Notifs.focus = on; Quickshell.execDetached([Quickshell.shellPath("effects"), "focus", on ? "on" : "off"]) }
    Timer {
        interval: 1000; repeat: true; running: root.on
        onTriggered: {
            root.left = Math.max(0, (root.until - Date.now()) / 1000)
            if (root.left > 0) return
            root.on = false
            Feed.announce({ icon: "\uf058", color: "#a6e3a1", title: Math.round(root.total / 60) + " minutes of focus", text: "Time for a break", open: null })
        }
    }
}
