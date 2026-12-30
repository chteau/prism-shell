import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// While you play Counter-Strike 2: score, bomb and your numbers on the screen you are not playing on.
Scope {
    id: root
    required property var playScreen
    readonly property bool playing: Feed.info.playing === "730"
    readonly property var other: Quickshell.screens.find(s => s !== playScreen) ?? null
    property var game: ({})
    property var me: ({})
    readonly property bool on: playing && other !== null && !!game.map && ["live", "warmup", "intermission", "gameover"].includes(game.phase)
    onPlayingChanged: if (!playing) { game = {}; me = {} }

    // The game reads this file when it starts, so it is there before you play.
    readonly property bool owned: Feed.info.games.some(g => g.id === "730")
    onOwnedChanged: if (owned) Quickshell.execDetached([Quickshell.shellPath("cs2"), "setup"])
    Process {
        running: root.playing && root.other !== null
        command: [Quickshell.shellPath("cs2")]
        stdout: SplitParser { onRead: line => { const g = JSON.parse(line); if (g.me) root.me = g.me; root.game = g } }
    }

    LazyLoader {
        active: root.on
        PanelWindow {
            screen: root.other
            anchors.top: true
            margins.top: 14
            exclusionMode: ExclusionMode.Ignore
            implicitWidth: 560; implicitHeight: 150
            color: "transparent"
            mask: Region {}
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "prism-cs2"
            Cs2Card { anchors.fill: parent; game: root.game; me: root.me }
        }
    }
}
