import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets

// Desktop widgets, behind every window. One column on each side of the screen.
Scope {
    id: root
    required property var modelData
    property bool shown: true
    readonly property var feed: Feed.info

    component Side: PanelWindow {
        id: side
        default property alias cards: column.data
        screen: root.modelData
        visible: root.shown
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true }
        implicitWidth: 392
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.namespace: "prism-widgets"
        mask: Region { x: column.x; y: column.y; width: column.width; height: column.height }
        Column { id: column; x: 16; width: 360; anchors.verticalCenter: parent.verticalCenter; spacing: 14 }
    }
    component Line: Rectangle {
        property alias area: area
        signal clicked
        width: parent.width; height: 46; radius: 13
        color: area.containsMouse ? "#1fffffff" : "transparent"
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: parent.clicked() }
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    function ago(at) {
        const m = Math.max(0, Math.round(clock.date.getTime() / 60000 - at / 60))
        return m < 2 ? "now" : m < 60 ? m + " min" : m < 1440 ? Math.floor(m / 60) + " h" : Math.floor(m / 1440) + " d"
    }

    Side {
        anchors.left: true
        Card {
            screenSize: Qt.size(root.modelData.width, root.modelData.height)
            title: "Claude"
            note: Feed.claude === "waiting" ? "needs you" : Feed.claude === "working" ? "working" : ""
            Repeater {
                model: root.feed.recent
                Line {
                    id: talk
                    required property var modelData
                    readonly property string state_: modelData.status
                    onClicked: Feed.resume(modelData)
                    Rectangle { x: 10; anchors.verticalCenter: parent.verticalCenter; width: 8; height: 8; radius: 4; color: talk.state_ === "busy" ? Theme.mauve : talk.state_ === "idle" ? "#a6e3a1" : talk.state_ ? "#fab387" : "#33ffffff" }
                    Label { x: 30; y: 6; width: parent.width - 84; text: talk.modelData.title }
                    Label { x: 30; y: 24; width: parent.width - 84; text: talk.modelData.cwd === Quickshell.env("HOME") ? "Home" : talk.modelData.cwd.split("/").pop(); color: Theme.dim; font.pixelSize: 11 }
                    Label { anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } text: root.ago(talk.modelData.at); color: Theme.dim; font.pixelSize: 11 }
                }
            }
            Line {
                height: 36
                onClicked: Session.terminal(Quickshell.env("HOME"), Quickshell.env("SHELL") || "bash", "-ic", "claude; exec " + (Quickshell.env("SHELL") || "bash"))
                Label { x: 30; anchors.verticalCenter: parent.verticalCenter; text: "New conversation"; color: Theme.mauve }
                Label { x: 9; anchors.verticalCenter: parent.verticalCenter; text: "+"; color: Theme.mauve; font.pixelSize: 17 }
            }
        }
        Card {
            screenSize: Qt.size(root.modelData.width, root.modelData.height)
            id: time
            title: "Time today"
            readonly property var play: root.feed.played.map(d => Object.values(d).reduce((a, b) => a + b, 0))
            readonly property real peak: Math.max(60, ...root.feed.claude, ...play)
            readonly property var today: root.feed.played[6] ?? ({})
            Row {
                x: 8; spacing: 34
                Column {
                    Label { text: Feed.hours(root.feed.claude[6] ?? 0); font { pixelSize: 24; weight: Font.DemiBold } }
                    Row { spacing: 6; Rectangle { width: 8; height: 8; radius: 4; color: Theme.mauve; anchors.verticalCenter: parent.verticalCenter } Label { text: "Claude"; color: Theme.dim; font.pixelSize: 12 } }
                }
                Column {
                    Label { text: Feed.hours(time.play[6] ?? 0); font { pixelSize: 24; weight: Font.DemiBold } }
                    Row { spacing: 6; Rectangle { width: 8; height: 8; radius: 4; color: Theme.blue; anchors.verticalCenter: parent.verticalCenter } Label { text: "Games"; color: Theme.dim; font.pixelSize: 12 } }
                }
            }
            Item { width: 1; height: 14 }
            Row {
                x: 8; spacing: 0
                Repeater {
                    model: 7
                    Item {
                        id: day
                        required property int index
                        width: (time.width - 40) / 7; height: 84
                        Row {
                            anchors { bottom: parent.bottom; bottomMargin: 20; horizontalCenter: parent.horizontalCenter }
                            spacing: 3
                            Rectangle { anchors.bottom: parent.bottom; width: 10; radius: 4; height: Math.max(3, 62 * (root.feed.claude[day.index] ?? 0) / time.peak); color: Theme.mauve; opacity: day.index === 6 ? 1 : 0.6 }
                            Rectangle { anchors.bottom: parent.bottom; width: 10; radius: 4; height: Math.max(3, 62 * (time.play[day.index] ?? 0) / time.peak); color: Theme.blue; opacity: day.index === 6 ? 1 : 0.6 }
                        }
                        Label { anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter } font.pixelSize: 11; color: day.index === 6 ? Theme.text : Theme.dim; text: Qt.formatDate(new Date(clock.date.getTime() - (6 - day.index) * 86400000), "ddd") }
                    }
                }
            }
            Repeater {
                model: Object.keys(time.today).sort((a, b) => time.today[b] - time.today[a]).slice(0, 3)
                Item {
                    id: played
                    required property string modelData
                    width: parent.width; height: 26
                    Label { x: 8; width: parent.width - 90; anchors.verticalCenter: parent.verticalCenter; text: root.feed.games.find(g => g.id === played.modelData)?.name ?? "Steam game" }
                    Label { anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } text: Feed.hours(time.today[played.modelData]); color: Theme.dim }
                }
            }
        }
    }

    Side {
        anchors.right: true
        Card {
            windowX: root.modelData.width - 392
            screenSize: Qt.size(root.modelData.width, root.modelData.height)
            title: "Games"
            visible: root.feed.games.length > 0
            Row {
                x: 4; spacing: 10
                Repeater {
                    model: root.feed.games.slice(0, 3)
                    Item {
                        id: game
                        required property var modelData
                        width: 102; height: 196
                        ClippingRectangle {
                            width: 102; height: 153; radius: 12; color: "#22ffffff"
                            scale: gameArea.pressed ? 0.96 : gameArea.containsMouse ? 1.03 : 1
                            Behavior on scale { NumberAnimation { duration: 120 } }
                            Image { anchors.fill: parent; asynchronous: true; sourceSize.width: 204; fillMode: Image.PreserveAspectCrop; source: game.modelData.art ? "file://" + game.modelData.art : "" }
                            Label { visible: !game.modelData.art; anchors.centerIn: parent; width: 90; wrapMode: Text.Wrap; horizontalAlignment: Text.AlignHCenter; text: game.modelData.name }
                        }
                        Label { y: 159; width: parent.width; text: game.modelData.name; font.pixelSize: 12 }
                        Label { y: 176; width: parent.width; color: root.feed.playing === game.modelData.id ? "#a6e3a1" : Theme.dim; font.pixelSize: 11; text: root.feed.playing === game.modelData.id ? "playing" : Feed.hours(game.modelData.total) }
                        MouseArea { id: gameArea; anchors.fill: parent; hoverEnabled: true; onClicked: Feed.play(game.modelData) }
                    }
                }
            }
        }
        Card {
            windowX: root.modelData.width - 392
            screenSize: Qt.size(root.modelData.width, root.modelData.height)
            title: "Projects"
            note: "⊞ P"
            Row {
                x: 2; spacing: 4; bottomPadding: 8
                Repeater {
                    model: {
                        DesktopEntries.applications.values // known only once the app list has loaded
                        return ["dev.zed.Zed", "prism-terminal", "prism-files", "app.zen_browser.zen", "dev.vencord.Vesktop"].map(id => Session.entryFor(id)).filter(e => e)
                    }
                    Rectangle {
                        id: tool
                        required property var modelData
                        width: 58; height: 52; radius: 14
                        color: toolArea.containsMouse ? "#1fffffff" : "transparent"
                        AppIcon { anchors.centerIn: parent; size: 38; name: tool.modelData.icon }
                        MouseArea { id: toolArea; anchors.fill: parent; hoverEnabled: true; onClicked: Session.launch(tool.modelData) }
                    }
                }
            }
            Repeater {
                model: root.feed.projects.slice(0, 4)
                Line {
                    id: project
                    required property var modelData
                    height: 36
                    onClicked: Feed.openProject(modelData)
                    Icon { x: 8; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 17; text: "\uf07b"; color: Theme.blue }
                    Label { x: 36; width: parent.width - 46; anchors.verticalCenter: parent.verticalCenter; text: project.modelData.name }
                }
            }
        }
        Card {
            windowX: root.modelData.width - 392
            screenSize: Qt.size(root.modelData.width, root.modelData.height)
            title: "GitHub"
            visible: !!root.feed.github
            note: root.feed.github?.length ? root.feed.github.length + " for you" : ""
            Repeater {
                model: (root.feed.github ?? []).slice(0, 5)
                Line {
                    id: item
                    required property var modelData
                    height: 42
                    onClicked: Quickshell.execDetached([...Session.clean, "xdg-open", modelData.url])
                    Icon { x: 8; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 17; text: ({ failed: "\uf057", review: "\uf06e", issue: "\uf192" })[item.modelData.kind]; color: ({ failed: "#f38ba8", review: "#fab387", issue: "#a6e3a1" })[item.modelData.kind] }
                    Label { x: 36; y: 5; width: parent.width - 46; textFormat: Text.PlainText; text: item.modelData.title }
                    Label { x: 36; y: 23; width: parent.width - 46; textFormat: Text.PlainText; color: Theme.dim; font.pixelSize: 11; text: item.modelData.repo + ({ failed: "  ·  failed", review: "  ·  needs your review", issue: "  ·  new issue" })[item.modelData.kind] }
                }
            }
            Label { visible: root.feed.github?.length === 0; leftPadding: 8; bottomPadding: 6; text: "Nothing needs you"; color: Theme.dim }
        }
    }
}
