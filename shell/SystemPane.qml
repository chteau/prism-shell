import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.SystemTray
import Quickshell.Widgets

Column {
    id: root
    spacing: 12
    property bool gameMode
    signal gameModeToggled
    property real cpu: 0
    property real ram: 0
    property var gpu: [0, 0, 1, 0]
    property var last: [0, 0]

    component Stat: Row {
        id: stat
        property string name
        property string detail
        property real value
        width: parent.width
        spacing: 12
        Label { width: 40; text: stat.name; color: Theme.dim; anchors.verticalCenter: parent.verticalCenter }
        Bar { width: parent.width - 184; value: stat.value; anchors.verticalCenter: parent.verticalCenter }
        Label { width: 120; text: stat.detail; horizontalAlignment: Text.AlignRight }
    }
    component Toggle: Rectangle {
        id: toggle
        property string name
        property string icon
        property bool on
        signal clicked
        width: parent.width; height: 44; radius: 22
        color: area.containsMouse ? "#24ffffff" : "#14ffffff"
        Icon { x: 16; anchors.verticalCenter: parent.verticalCenter; text: toggle.icon; color: toggle.on ? Theme.mauve : Theme.dim }
        Label { x: 48; anchors.verticalCenter: parent.verticalCenter; text: toggle.name }
        Rectangle {
            anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
            width: 38; height: 22; radius: 11
            color: toggle.on ? Theme.blue : "#33ffffff"
            Rectangle { x: toggle.on ? 19 : 3; y: 3; width: 16; height: 16; radius: 8; color: "white"; Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } } }
        }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: toggle.clicked() }
    }
    component GnomeSetting: Process {
        property string schema
        property string key
        property bool value
        command: ["/usr/bin/gsettings", "get", schema, key]
        running: true
        stdout: SplitParser { onRead: line => value = line === "true" }
        function flip() { value = !value; exec(["/usr/bin/gsettings", "set", schema, key, String(value)]) }
    }
    GnomeSetting { id: banners; schema: "org.gnome.desktop.notifications"; key: "show-banners" }
    GnomeSetting { id: night; schema: "org.gnome.settings-daemon.plugins.color"; key: "night-light-enabled" }

    Stat { name: "CPU"; value: root.cpu; detail: Math.round(root.cpu * 100) + "%" }
    Stat { name: "RAM"; value: root.ram; detail: Math.round(root.ram * 100) + "%" }
    Stat { name: "GPU"; value: root.gpu[0] / 100; detail: root.gpu[0] + "%  " + root.gpu[3] + "°C" }
    Stat { name: "VRAM"; value: root.gpu[1] / root.gpu[2]; detail: (root.gpu[1] / 1024).toFixed(1) + " / " + (root.gpu[2] / 1024).toFixed(0) + " GB" }

    Toggle { name: "Do not disturb"; icon: "\uf1f6"; on: Session.full ? Notifs.dnd : !banners.value; onClicked: Session.full ? Notifs.dnd = !Notifs.dnd : banners.flip() }
    Toggle { visible: !Session.full; name: "Night light"; icon: "\uf186"; on: night.value; onClicked: night.flip() }
    Toggle { name: "Game mode (hide the shell)"; icon: "\uf11b"; on: root.gameMode; onClicked: root.gameModeToggled() }

    Label { visible: Session.full; text: "PRISM EFFECTS"; color: Theme.dim; font { pixelSize: 11; weight: Font.DemiBold } }
    Flow {
        id: effects
        visible: Session.full
        width: parent.width; spacing: 8
        property var on: ({})
        Process {
            id: change
            running: Session.full
            command: [Quickshell.shellPath("effects"), "state"]
            stdout: StdioCollector { onStreamFinished: { try { effects.on = JSON.parse(text) } catch (e) {} } }
        }
        Repeater {
            model: [["light", "Refraction"], ["edges", "Spectrum"], ["ripple", "Ripple"], ["living", "Living"], ["bars", "Title bars"], ["icons", "Icons"]]
            Rectangle {
                id: chip
                required property var modelData
                readonly property bool on: effects.on[modelData[0]] ?? false
                width: Math.floor((effects.width - 16) / 3); height: 38; radius: 19
                color: on ? Theme.tint(Theme.mauve, 0.22) : chipArea.containsMouse ? "#24ffffff" : "#14ffffff"
                border { width: on ? 1 : 0; color: Theme.tint(Theme.mauve, 0.6) }
                Label { anchors.centerIn: parent; text: chip.modelData[1]; color: chip.on ? Theme.text : Theme.dim }
                MouseArea { id: chipArea; anchors.fill: parent; hoverEnabled: true; onClicked: if (!change.running) change.exec([Quickshell.shellPath("effects"), chip.modelData[0], "toggle"]) }
            }
        }
    }
    Label { visible: Session.full; text: "APP ICONS"; color: Theme.dim; font { pixelSize: 11; weight: Font.DemiBold } }
    Rectangle {
        id: colours
        visible: Session.full
        width: parent.width; height: 46; radius: 23; color: "#14ffffff"
        Rectangle {
            x: Theme.mono ? parent.width / 2 : 4; y: 4; width: parent.width / 2 - 4; height: 38; radius: 19
            color: Theme.tint(Theme.mauve, 0.22); border { width: 1; color: Theme.tint(Theme.mauve, 0.6) }
            Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        }
        Repeater {
            model: ["Coloured", "Monochrome"]
            Item {
                id: half
                required property string modelData
                required property int index
                x: index * colours.width / 2; width: colours.width / 2; height: colours.height
                Label { anchors.centerIn: parent; text: half.modelData; color: Theme.mono === (half.index === 1) ? Theme.text : Theme.dim }
                MouseArea { anchors.fill: parent; onClicked: if (!change.running) change.exec([Quickshell.shellPath("effects"), "mono", half.index ? "on" : "off"]) }
            }
        }
    }

    // Apps running in the background (tray icons). Click opens, right click shows the menu.
    Row {
        visible: Session.full && SystemTray.items.values.length > 0
        spacing: 6
        Label { text: "Background apps"; color: Theme.dim; anchors.verticalCenter: parent.verticalCenter; rightPadding: 8 }
        Repeater {
            model: Session.full ? SystemTray.items : []
            Rectangle {
                id: item
                required property var modelData
                width: 36; height: 36; radius: 18
                color: itemArea.containsMouse ? "#24ffffff" : "transparent"
                IconImage { anchors.centerIn: parent; implicitSize: 20; source: item.modelData.icon }
                MouseArea {
                    id: itemArea
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: e => {
                        if (e.button === Qt.LeftButton && !item.modelData.onlyMenu) item.modelData.activate()
                        else if (item.modelData.hasMenu) { const p = item.mapToItem(null, 0, 36); item.modelData.display(item.QsWindow.window, p.x, p.y) }
                    }
                }
            }
        }
    }

    FileView {
        id: stat
        path: "/proc/stat"
        onLoaded: {
            const f = text().split("\n")[0].trim().split(/\s+/).slice(1, 9).map(Number)
            const total = f.reduce((a, b) => a + b, 0), idle = f[3] + f[4]
            if (root.last[0]) root.cpu = 1 - (idle - root.last[1]) / Math.max(1, total - root.last[0])
            root.last = [total, idle]
        }
    }
    FileView {
        id: mem
        path: "/proc/meminfo"
        onLoaded: {
            const kb = k => Number(text().match(new RegExp(k + ":\\s+(\\d+)"))[1])
            root.ram = 1 - kb("MemAvailable") / kb("MemTotal")
        }
    }
    Process {
        id: smi
        command: ["nvidia-smi", "--query-gpu=utilization.gpu,memory.used,memory.total,temperature.gpu", "--format=csv,noheader,nounits"]
        stdout: SplitParser { onRead: line => root.gpu = line.split(",").map(Number) }
    }
    Timer {
        interval: 2000; repeat: true; running: true; triggeredOnStart: true
        onTriggered: { stat.reload(); mem.reload(); smi.running = true }
    }
}
