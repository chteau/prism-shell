import QtQuick
import Quickshell

Row {
    id: root
    signal done
    spacing: (width - cells.count * 64) / (cells.count - 1)
    Repeater {
        id: cells
        model: [
            ["Lock", "\uf023", Session.full ? [Quickshell.shellPath("../prism"), "lock"] : ["loginctl", "lock-session"]],
            ["Log out", "\uf08b", Session.full ? ["niri", "msg", "action", "quit", "--skip-confirmation"] : ["gnome-session-quit", "--logout"]],
            ["Sleep", "\uf186", Session.full ? [Quickshell.shellPath("../prism"), "sleep"] : ["systemctl", "suspend"]],
            ...(Session.full ? [["Night shift", "\uf1b2", [Quickshell.shellPath("../prism"), "nightshift"]]] : []),
            ["Restart", "\uf021", ["systemctl", "reboot"]],
            ["Shut down", "\uf011", ["systemctl", "poweroff"]]
        ]
        Column {
            id: cell
            required property var modelData
            // Anything that ends the session needs a second click.
            property bool armed: false
            readonly property bool risky: !["Lock", "Sleep", "Night shift"].includes(modelData[0])
            width: 64; spacing: 6
            IconButton {
                anchors.horizontalCenter: parent.horizontalCenter
                implicitWidth: 56; implicitHeight: 56; iconSize: 28
                icon: cell.modelData[1]; active: cell.armed
                onClicked: {
                    if (cell.risky && !cell.armed) { cell.armed = true; disarm.start(); return }
                    root.done()
                    Quickshell.execDetached(cell.modelData[2])
                }
            }
            Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 11; text: cell.armed ? "Sure?" : cell.modelData[0]; color: cell.armed ? Theme.mauve : Theme.dim }
            Timer { id: disarm; interval: 2500; onTriggered: cell.armed = false }
        }
    }
}
