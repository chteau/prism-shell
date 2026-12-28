import QtQuick
import Quickshell
import Quickshell.Services.Greetd
import Quickshell.Wayland

// Login screen. Runs inside its own niri, started by greetd as an unprivileged user.
ShellRoot {
    id: root
    // Both lists come from greeter/choices.
    readonly property var users: JSON.parse(Quickshell.env("PRISM_USERS") || "[]")
    readonly property var sessions: JSON.parse(Quickshell.env("PRISM_SESSIONS") || "[]")
    property int who: 0
    readonly property string user: users[who]
    property int choice: 0
    property string error: ""
    property bool busy: false
    property string secret: ""
    signal rejected

    function submit(text) {
        if (busy || !text) return
        busy = true; error = ""; secret = text
        Greetd.createSession(user)
    }
    function fail(message) { error = message; busy = false; secret = ""; rejected() }
    Connections {
        target: Greetd
        function onAuthMessage(message, isError, responseRequired, echoResponse) {
            if (isError) root.error = message
            if (responseRequired) { Greetd.respond(root.secret); root.secret = "" }
        }
        function onAuthFailure(message) { root.fail("Wrong password. Try again.") }
        // After a wrong password, greetd also fails to close the attempt: nothing to tell.
        function onError(message) { if (root.busy) root.fail(message) }
        function onReadyToLaunch() { Greetd.launch(root.sessions[root.choice].command) }
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            readonly property bool main: modelData === (Quickshell.screens.find(s => s.name.startsWith("DP")) ?? Quickshell.screens[0])
            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.keyboardFocus: main ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            color: "black"
            LoginView {
                id: view
                anchors.fill: parent
                main: win.main
                picture: Quickshell.env("PRISM_WALLPAPER_SHARP")
                user: root.user; avatar: root.who ? "" : Quickshell.env("PRISM_AVATAR") || ""
                busy: root.busy; error: root.error; hint: "Your password is required to log in"
                onSubmit: text => root.submit(text)
                Connections { target: root; function onRejected() { view.reject() } }
                LoginLine {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: root.users.length > 1
                    text: "Switch user"
                    MouseArea { anchors { fill: parent; margins: -8 } onClicked: if (!root.busy) { root.who = (root.who + 1) % root.users.length; root.error = ""; view.refocus() } }
                }
                LoginLine {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.sessions[root.choice].name
                    MouseArea { anchors { fill: parent; margins: -8 } onClicked: { root.choice = (root.choice + 1) % root.sessions.length; view.refocus() } }
                }
                Repeater {
                    model: [["\uf186", "suspend"], ["\uf021", "reboot"], ["\uf011", "poweroff"]]
                    LoginGlyph { required property var modelData; anchors.verticalCenter: parent.verticalCenter; text: modelData[0]; onClicked: Quickshell.execDetached(["systemctl", modelData[1]]) }
                }
            }
        }
    }
}
