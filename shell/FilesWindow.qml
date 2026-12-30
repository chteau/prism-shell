import QtQuick
import QtQuick.Controls.Basic as C
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io

FloatingWindow {
    id: win
    readonly property string home: Quickshell.env("HOME")
    property string path: Quickshell.env("PRISM_FILES_PATH") || home
    property var back: []
    property var forward: []
    property var entries: []
    property var selected: []
    property string renaming: ""
    property string problem: ""
    property var drives: []
    property bool peeking: false

    title: path === home ? "Home" : path.split("/").pop() || "/"
    color: "transparent"
    implicitWidth: 1080
    implicitHeight: 700
    minimumSize: Qt.size(560, 360)
    onClosed: Qt.quit()

    function url(p) { return "file://" + p.split("/").map(encodeURIComponent).join("/") }
    function show(p) { search.text = ""; selected = []; renaming = ""; problem = ""; path = p; grid.forceActiveFocus() }
    function go(p) { if (p === path) return; back = [...back, path]; forward = []; show(p) }
    function goBack() { if (!back.length) return; const p = back[back.length - 1]; back = back.slice(0, -1); forward = [path, ...forward]; show(p) }
    function goForward() { if (!forward.length) return; const p = forward[0]; forward = forward.slice(1); back = [...back, path]; show(p) }
    function goUp() { if (path !== "/") go(path.replace(/\/[^/]*$/, "") || "/") }
    function open(e) { if (e.dir) go(e.path); else Quickshell.execDetached([...Session.clean, "gio", "open", e.path]) }
    function pick(e, add) { selected = !add ? [e.path] : selected.includes(e.path) ? selected.filter(p => p !== e.path) : [...selected, e.path] }
    function run(...args) { if (op.running) return; problem = ""; op.command = args; op.running = true }
    function act(...args) { run(Quickshell.shellPath("files-op"), ...args) }
    function trash() { if (selected.length) run("gio", "trash", "--", ...selected); selected = [] }
    // The format GNOME's Files understands too, so copy and paste works between the two.
    function copy(verb) { if (selected.length) Quickshell.execDetached(["wl-copy", "--type", "x-special/gnome-copied-files", [verb, ...selected.map(url)].join("\n")]) }
    function paste() { clip.running = true }
    function rebuild() {
        const q = search.text.toLowerCase(), list = []
        for (let i = 0; i < folder.count; i++) {
            const name = folder.get(i, "fileName")
            if (q && !name.toLowerCase().includes(q)) continue
            const dir = folder.get(i, "fileIsDir")
            list.push({ name: name, path: folder.get(i, "filePath"), dir: dir, suffix: dir ? "" : String(folder.get(i, "fileSuffix")).toLowerCase(), size: folder.get(i, "fileSize") })
        }
        entries = list
        selected = selected.filter(p => list.some(e => e.path === p))
    }

    FolderListModel {
        id: folder
        folder: win.url(win.path)
        showDirsFirst: true
        showHidden: false
        caseSensitive: false
        sortCaseSensitive: false
        onStatusChanged: if (status === FolderListModel.Ready) Qt.callLater(win.rebuild)
        onCountChanged: Qt.callLater(win.rebuild)
        onDataChanged: Qt.callLater(win.rebuild)
        onModelReset: Qt.callLater(win.rebuild)
    }
    Process { id: op; stderr: StdioCollector { onStreamFinished: win.problem = text.trim().split("\n").pop() } }
    Process {
        id: clip
        command: ["wl-paste", "--no-newline", "--type", "x-special/gnome-copied-files"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n"), paths = lines.slice(1).filter(l => l.startsWith("file://")).map(l => decodeURIComponent(l.trim().slice(7)))
                if (!paths.length) return
                win.act(lines[0] === "cut" ? "move" : "copy", win.path, ...paths)
                if (lines[0] === "cut") Quickshell.execDetached(["wl-copy", "--clear"])
            }
        }
    }
    Process {
        running: true
        command: ["findmnt", "-rno", "TARGET"]
        stdout: StdioCollector { onStreamFinished: win.drives = text.trim().split("\n").filter(t => /^\/(mnt|media|run\/media)\//.test(t)).map(t => t.replace(/\\x20/g, " ")) }
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: Session.blur ? "#b8161624" : "#f2161624" }
            GradientStop { position: 1; color: Session.blur ? "#a00e0e18" : "#f20e0e18" }
        }
    }

    // Title bar: drag to move, double-click to maximise.
    Item {
        id: bar
        anchors { left: parent.left; right: parent.right; top: parent.top }
        height: 44 // the same as every other title bar, see tools/make-bars
        MouseArea {
            anchors.fill: parent
            property point from
            onPressed: e => from = Qt.point(e.x, e.y)
            onPositionChanged: e => { if (Math.abs(e.x - from.x) + Math.abs(e.y - from.y) > 6) win.startSystemMove() }
            onDoubleClicked: win.maximized = !win.maximized
        }
        ShaderEffect {
            anchors.fill: parent
            fragmentShader: Quickshell.shellPath("shaders/opal.frag.qsb")
        }
        Row {
            anchors { left: parent.left; leftMargin: 18; verticalCenter: parent.verticalCenter }
            spacing: 9
            Repeater {
                model: [{ name: "close", run: () => Qt.quit() }, { name: "minimize", run: () => win.minimized = true }, { name: "maximize", run: () => win.maximized = !win.maximized }]
                Image {
                    required property var modelData
                    width: 16; height: 16; sourceSize: Qt.size(32, 32)
                    source: Quickshell.shellPath("../session/bars/" + modelData.name + ".svg")
                    opacity: dot.containsMouse ? 1 : 0.82
                    MouseArea { id: dot; anchors { fill: parent; margins: -4 } hoverEnabled: true; onClicked: parent.modelData.run() }
                }
            }
        }
        Row {
            anchors { left: parent.left; leftMargin: 196; verticalCenter: parent.verticalCenter }
            IconButton { icon: "\uf053"; iconSize: 17; implicitWidth: 32; implicitHeight: 32; opacity: win.back.length ? 1 : 0.35; onClicked: win.goBack() }
            IconButton { icon: "\uf054"; iconSize: 17; implicitWidth: 32; implicitHeight: 32; opacity: win.forward.length ? 1 : 0.35; onClicked: win.goForward() }
            IconButton { icon: "\uf062"; iconSize: 17; implicitWidth: 32; implicitHeight: 32; opacity: win.path !== "/" ? 1 : 0.35; onClicked: win.goUp() }
        }
        Row {
            id: crumbs
            anchors { left: parent.left; leftMargin: 316; verticalCenter: parent.verticalCenter }
            readonly property var parts: {
                const inHome = win.path === win.home || win.path.startsWith(win.home + "/")
                let at = inHome ? win.home : ""
                const out = [{ name: inHome ? "Home" : "Computer", path: at || "/" }]
                for (const n of win.path.slice(at.length).split("/").filter(n => n)) out.push({ name: n, path: at += "/" + n })
                return out.slice(-Math.max(1, Math.floor((bar.width - 530) / 130)))
            }
            Repeater {
                model: crumbs.parts
                Rectangle {
                    id: crumb
                    required property var modelData
                    required property int index
                    readonly property bool last: index === crumbs.parts.length - 1
                    width: Math.min(190, Math.max(60, bar.width - 540), name.implicitWidth + 20); height: 30; radius: 15
                    color: crumbArea.containsMouse ? Theme.faint : "transparent"
                    Label { id: name; anchors { fill: parent; leftMargin: 10; rightMargin: 10 } verticalAlignment: Text.AlignVCenter; text: (crumb.index ? "›  " : "") + crumb.modelData.name; color: crumb.last ? Theme.text : Theme.dim; font { pixelSize: 14; bold: crumb.last } }
                    MouseArea { id: crumbArea; anchors.fill: parent; hoverEnabled: true; onClicked: win.go(crumb.modelData.path) }
                }
            }
        }
        Rectangle {
            anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
            width: Math.min(190, bar.width * 0.24); height: 30; radius: 15; color: "#1fffffff"
            border { width: 1; color: search.activeFocus ? Theme.tint(Theme.mauve, 0.50) : "#1fffffff" }
            Icon { anchors { left: parent.left; leftMargin: 11; verticalCenter: parent.verticalCenter } text: "\uf002"; color: Theme.dim; font.pixelSize: 14 }
            Label { anchors { left: parent.left; leftMargin: 33; verticalCenter: parent.verticalCenter } visible: !search.text; text: "Search"; color: Theme.dim }
            TextInput {
                id: search
                anchors { fill: parent; leftMargin: 33; rightMargin: 14 }
                verticalAlignment: Text.AlignVCenter
                color: Theme.text; selectionColor: Theme.mauve; clip: true
                font { family: "Fira Sans"; pixelSize: 13 }
                onTextChanged: win.rebuild()
                Keys.onEscapePressed: { text = ""; grid.forceActiveFocus() }
                Keys.onReturnPressed: if (win.entries.length) win.open(win.entries[0])
            }
        }
    }

    Rectangle {
        id: side
        anchors { left: parent.left; top: bar.bottom; bottom: parent.bottom; margins: 10 }
        width: 170; radius: 16; color: "#12ffffff"
        border { width: 1; color: "#17ffffff" }
        Column {
            anchors { fill: parent; margins: 8 }
            spacing: 2
            Repeater {
                model: [["\uf015", "Home", win.home], ...[["\uf108", "Desktop"], ["\uf15c", "Documents"], ["\uf019", "Downloads"], ["\uf001", "Music"], ["\uf03e", "Pictures"], ["\uf008", "Videos"]].map(p => [...p, win.home + "/" + p[1]]),
                    ["\uf1f8", "Trash", win.home + "/.local/share/Trash/files"], ["\uf0a0", "Computer", "/"], ...win.drives.map(d => ["\uf0a0", d.split("/").pop(), d])]
                Rectangle {
                    id: place
                    required property var modelData
                    readonly property bool here: win.path === modelData[2]
                    width: parent.width; height: 34; radius: 10
                    color: here ? Theme.tint(Theme.mauve, 0.20) : placeArea.containsMouse ? Theme.faint : "transparent"
                    Icon { x: 8; anchors.verticalCenter: parent.verticalCenter; width: 22; font.pixelSize: 17; text: place.modelData[0]; color: place.here ? Theme.mauve : Theme.dim }
                    Label { anchors { left: parent.left; leftMargin: 38; right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter } text: place.modelData[1] }
                    MouseArea { id: placeArea; anchors.fill: parent; hoverEnabled: true; onClicked: win.go(place.modelData[2]) }
                }
            }
        }
    }

    GridView {
        id: grid
        anchors { left: side.right; right: parent.right; top: bar.bottom; bottom: status.top; leftMargin: 12; rightMargin: 6; topMargin: 10 }
        clip: true
        focus: true
        cellWidth: Math.floor((width - 10) / Math.max(1, Math.floor((width - 10) / 128)))
        cellHeight: 124
        model: win.entries
        boundsBehavior: Flickable.StopAtBounds
        C.ScrollBar.vertical: C.ScrollBar { width: 8; contentItem: Rectangle { radius: 4; color: "#40ffffff" } }
        onCurrentIndexChanged: if (activeFocus && keys && entriesAt(currentIndex)) win.pick(entriesAt(currentIndex), false)
        property bool keys: false
        function entriesAt(i) { return win.entries[i] }
        Keys.onPressed: e => {
            const ctrl = e.modifiers & Qt.ControlModifier, one = win.entries.find(x => x.path === win.selected[0])
            keys = [Qt.Key_Left, Qt.Key_Right, Qt.Key_Up, Qt.Key_Down].includes(e.key)
            if (e.modifiers & Qt.AltModifier) {
                if (e.key === Qt.Key_Left) win.goBack(); else if (e.key === Qt.Key_Right) win.goForward(); else if (e.key === Qt.Key_Up) win.goUp(); else return
            }
            else if (keys) return
            else if (ctrl && e.key === Qt.Key_C) win.copy("copy")
            else if (ctrl && e.key === Qt.Key_X) win.copy("cut")
            else if (ctrl && e.key === Qt.Key_V) win.paste()
            else if (ctrl && e.key === Qt.Key_A) win.selected = win.entries.map(x => x.path)
            else if (ctrl && e.key === Qt.Key_H) folder.showHidden = !folder.showHidden
            else if (ctrl && e.key === Qt.Key_F) search.forceActiveFocus()
            else if (ctrl && (e.key === Qt.Key_W || e.key === Qt.Key_Q)) Qt.quit()
            else if (e.key === Qt.Key_Delete) win.trash()
            else if (e.key === Qt.Key_F2 && one) win.renaming = one.path
            else if (e.key === Qt.Key_F11) win.fullscreen = !win.fullscreen
            else if (e.key === Qt.Key_Backspace) win.goUp()
            else if (e.key === Qt.Key_Space && !ctrl && win.selected.length) win.peeking = !win.peeking
            else if (e.key === Qt.Key_Escape) { if (win.peeking) win.peeking = false; else win.selected = [] }
            else if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && one) win.open(one)
            else if (!ctrl && e.text.trim()) { search.forceActiveFocus(); search.text = e.text }
            else return
            e.accepted = true
        }
        MouseArea {
            parent: grid
            anchors.fill: parent
            z: -1
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.BackButton | Qt.ForwardButton
            onClicked: e => {
                grid.forceActiveFocus()
                if (e.button === Qt.BackButton) return win.goBack()
                if (e.button === Qt.ForwardButton) return win.goForward()
                win.selected = []
                if (e.button === Qt.RightButton) menu.show(mapToItem(menuLayer, e.x, e.y))
            }
        }
        DropArea {
            parent: grid
            anchors.fill: parent
            keys: ["text/uri-list"]
            onDropped: d => {
                const paths = d.urls.map(u => decodeURIComponent(String(u).replace("file://", ""))).filter(p => p.startsWith("/") && p.replace(/\/[^/]*$/, "") !== win.path)
                if (paths.length) win.act("copy", win.path, ...paths)
                d.accept(Qt.CopyAction)
            }
        }
        delegate: Item {
            id: cell
            required property var modelData
            required property int index
            readonly property bool chosen: win.selected.includes(modelData.path)
            width: grid.cellWidth; height: grid.cellHeight
            Drag.dragType: Drag.Automatic
            Drag.supportedActions: Qt.CopyAction
            Drag.mimeData: ({ "text/uri-list": (chosen ? win.selected : [modelData.path]).map(win.url).join("\r\n") })
            Rectangle {
                anchors { fill: parent; margins: 4 }
                radius: 14
                color: cell.chosen ? Theme.tint(Theme.mauve, 0.20) : area.containsMouse ? "#14ffffff" : "transparent"
                border { width: cell.chosen ? 1 : 0; color: Theme.tint(Theme.mauve, 0.40) }
            }
            FileIcon {
                y: 10
                anchors.horizontalCenter: parent.horizontalCenter
                folder: cell.modelData.dir; suffix: cell.modelData.suffix; path: cell.modelData.path
                scale: area.pressed ? 0.95 : 1
                Behavior on scale { NumberAnimation { duration: 90 } }
            }
            Label {
                visible: win.renaming !== cell.modelData.path
                y: 90; x: 10; width: parent.width - 20
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap; maximumLineCount: 2; lineHeight: 0.9
                text: cell.modelData.name
            }
            MouseArea {
                id: area
                anchors { fill: parent; margins: 4 }
                hoverEnabled: true
                preventStealing: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                property point from
                onPressed: e => { from = Qt.point(e.x, e.y); grid.forceActiveFocus(); grid.keys = false; grid.currentIndex = cell.index }
                onPositionChanged: e => { if ((pressedButtons & Qt.LeftButton) && Math.abs(e.x - from.x) + Math.abs(e.y - from.y) > 12) cell.Drag.active = true }
                onReleased: cell.Drag.active = false
                onCanceled: cell.Drag.active = false
                onClicked: e => {
                    if (e.button === Qt.LeftButton) return win.pick(cell.modelData, e.modifiers & Qt.ControlModifier)
                    if (!cell.chosen) win.pick(cell.modelData, false)
                    menu.show(mapToItem(menuLayer, e.x, e.y))
                }
                onDoubleClicked: e => { if (e.button === Qt.LeftButton) win.open(cell.modelData) }
            }
            Loader {
                active: win.renaming === cell.modelData.path
                y: 82; x: 8; width: parent.width - 16; height: 26
                sourceComponent: Rectangle {
                    radius: 8; color: "#e611111b"; border { width: 1; color: Theme.mauve }
                    TextInput {
                        anchors { fill: parent; margins: 5 }
                        clip: true; color: Theme.text; selectionColor: Theme.tint(Theme.mauve, 0.50)
                        font { family: "Fira Sans"; pixelSize: 13 }
                        text: cell.modelData.name
                        Component.onCompleted: { forceActiveFocus(); const dot = text.lastIndexOf("."); select(0, cell.modelData.dir || dot < 1 ? text.length : dot) }
                        Keys.onEscapePressed: { win.renaming = ""; grid.forceActiveFocus() }
                        Keys.onReturnPressed: { const to = text; win.renaming = ""; if (to !== cell.modelData.name) win.act("rename", cell.modelData.path, to); grid.forceActiveFocus() }
                    }
                }
            }
        }
    }
    Label { anchors.centerIn: grid; visible: !win.entries.length && folder.status === FolderListModel.Ready; text: search.text ? "Nothing matches" : "This folder is empty"; color: Theme.dim; font.pixelSize: 15 }

    Item {
        id: status
        anchors { left: side.right; right: parent.right; bottom: parent.bottom }
        height: 30
        Label {
            anchors { left: parent.left; leftMargin: 18; right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
            color: win.problem ? "#f38ba8" : Theme.dim
            font.pixelSize: 12
            text: win.problem || (op.running ? "Working…" : win.selected.length ? win.selected.length + " selected" : win.entries.length + (win.entries.length === 1 ? " item" : " items"))
        }
    }

    Item {
        id: menuLayer
        anchors.fill: parent
        z: 2
        MouseArea { anchors.fill: parent; visible: menu.visible; acceptedButtons: Qt.AllButtons; onPressed: menu.visible = false }
        Rectangle {
            id: menu
            visible: false
            width: 210; height: items.implicitHeight + 12; radius: 14
            color: "#f0181826"
            border { width: 1; color: Theme.tint(Theme.mauve, 0.25) }
            function show(p) { x = Math.min(p.x, menuLayer.width - width - 8); y = Math.min(p.y, menuLayer.height - height - 8); visible = true }
            readonly property var one: win.selected.length === 1 ? win.entries.find(e => e.path === win.selected[0]) : null
            Column {
                id: items
                anchors { fill: parent; margins: 6 }
                Repeater {
                    model: win.selected.length ? [
                        ...(menu.one ? [["Open", "Enter", () => win.open(menu.one)], ["Look inside", "Space", () => win.peeking = true]] : []),
                        ["Copy", "Ctrl C", () => win.copy("copy")], ["Cut", "Ctrl X", () => win.copy("cut")],
                        ...(menu.one ? [["Rename", "F2", () => win.renaming = win.selected[0]]] : []),
                        ["Move to trash", "Del", () => win.trash()]
                    ] : [
                        ["New folder", "", () => win.act("mkdir", win.path)], ["Paste", "Ctrl V", () => win.paste()],
                        ["Open terminal here", "", () => Session.terminal(win.path)],
                        [folder.showHidden ? "Hide hidden files" : "Show hidden files", "Ctrl H", () => folder.showHidden = !folder.showHidden]
                    ]
                    Rectangle {
                        id: line
                        required property var modelData
                        width: parent.width; height: 32; radius: 9
                        color: lineArea.containsMouse ? Theme.tint(Theme.mauve, 0.20) : "transparent"
                        Label { anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter } text: line.modelData[0] }
                        Label { anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } text: line.modelData[1]; color: Theme.dim; font.pixelSize: 11 }
                        MouseArea { id: lineArea; anchors.fill: parent; hoverEnabled: true; onClicked: { const run = line.modelData[2]; menu.visible = false; run() } }
                    }
                }
            }
        }
    }
    Peek {
        anchors.fill: parent
        entry: win.peeking ? win.entries.find(e => e.path === win.selected[0]) ?? null : null
        onClosed: { win.peeking = false; grid.forceActiveFocus() }
        onLaunch: { const e = entry; win.peeking = false; win.open(e) }
    }
}
