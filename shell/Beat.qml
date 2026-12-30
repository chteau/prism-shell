pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The bass of what you listen to. Runs only while something plays and somebody listens to `hit`.
Singleton {
    id: root
    property bool wanted: false     // set by shell.qml: the wallpaper can be seen
    property real mean: 0
    property real last: 0
    signal hit(real strength)
    Process {
        running: root.wanted && Theme.living && Media.playing
        command: ["cava", "-p", Quickshell.shellPath("beat.conf")]
        onRunningChanged: root.mean = 0
        stdout: SplitParser {
            onRead: line => {
                const v = line.split(";").slice(0, 2).reduce((a, b) => a + Number(b || 0), 0) / 200, now = Date.now()
                // A beat stands out from the last second or two.
                if (v > 0.28 && v > root.mean * 1.35 && now - root.last > 260) { root.last = now; root.hit(Math.min(1, v)) }
                root.mean += (v - root.mean) * 0.06
            }
        }
    }
}
