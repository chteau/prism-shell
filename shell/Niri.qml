pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Which window is in front on each monitor, pushed by niri's event stream.
Singleton {
    id: root
    property var workspaces: []
    property var apps: ({}) // window id: app id
    property string browser
    Process { running: Session.full; command: ["xdg-settings", "get", "default-web-browser"]; stdout: StdioCollector { onStreamFinished: root.browser = text.trim().replace(/\.desktop$/, "") } }
    // A link opened from another app: browsers only ask for attention, so bring them to the front, unless you are in a fullscreen app.
    function raise(id) {
        if (root.apps[id] === browser && browser && !ToplevelManager.activeToplevel?.fullscreen) Quickshell.execDetached(["niri", "msg", "action", "focus-window", "--id", String(id)])
    }
    function occupied(output) { return workspaces.some(w => w.output === output && w.is_active && w.active_window_id !== null) }

    Process {
        running: Session.full
        command: ["niri", "msg", "--json", "event-stream"]
        stdout: SplitParser {
            onRead: line => {
                const e = JSON.parse(line)
                if (e.WorkspacesChanged) root.workspaces = e.WorkspacesChanged.workspaces
                else if (e.WindowsChanged) { root.apps = {}; for (const w of e.WindowsChanged.windows) root.apps[w.id] = w.app_id }
                else if (e.WindowOpenedOrChanged) root.apps[e.WindowOpenedOrChanged.window.id] = e.WindowOpenedOrChanged.window.app_id
                else if (e.WindowClosed) delete root.apps[e.WindowClosed.id]
                else if (e.WindowUrgencyChanged) { if (e.WindowUrgencyChanged.urgent) root.raise(e.WindowUrgencyChanged.id) }
                else if (e.WorkspaceActivated) {
                    const on = root.workspaces.find(w => w.id === e.WorkspaceActivated.id)
                    if (on) root.workspaces = root.workspaces.map(w => w.output === on.output ? Object.assign({}, w, { is_active: w.id === on.id }) : w)
                } else if (e.WorkspaceActiveWindowChanged) {
                    const c = e.WorkspaceActiveWindowChanged
                    root.workspaces = root.workspaces.map(w => w.id === c.workspace_id ? Object.assign({}, w, { active_window_id: c.active_window_id }) : w)
                }
            }
        }
    }
}
