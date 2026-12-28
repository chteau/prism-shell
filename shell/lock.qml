//@ pragma AppId prism-lock
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import Quickshell.Wayland

// Lock screen, its own process so that nothing else in Prism can take it down. Started by session/lock.
// If it dies the compositor keeps the screen locked and session/lock starts it again.
ShellRoot {
    id: root
    property string error: ""
    property string secret: ""
    signal rejected
    Component.onCompleted: Quickshell.watchFiles = false

    PamContext {
        id: pam
        config: "swaylock"
        onPamMessage: if (responseRequired) { respond(root.secret); root.secret = "" }
        onCompleted: result => {
            root.secret = ""
            if (result === PamResult.Success) { lock.locked = false; leave.start(); return }
            root.error = result === PamResult.MaxTries ? "Too many tries. Wait a moment." : "Wrong password. Try again."
            root.rejected()
        }
        onError: { root.secret = ""; root.error = "The password could not be checked. Try again."; root.rejected() }
    }
    function submit(text) { if (pam.active || !text) return; error = ""; secret = text; pam.start() }

    // Exit code 42 is only ever reached after the right password. The pause lets the unlock reach the compositor.
    Timer { id: leave; interval: 150; onTriggered: Qt.exit(42) }
    Process { id: secured; command: ["touch", Quickshell.env("PRISM_LOCK_READY") || "/dev/null"] }

    WlSessionLock {
        id: lock
        locked: true
        onSecureChanged: if (secure) secured.running = true
        WlSessionLockSurface {
            color: "black"
            LoginView {
                id: view
                anchors.fill: parent
                picture: Quickshell.env("PRISM_LOCK_PICTURE")
                user: Quickshell.env("USER"); avatar: Quickshell.env("PRISM_AVATAR") || ""
                busy: pam.active; busyText: "Checking…"; error: root.error; hint: "Enter your password to unlock"
                onSubmit: text => root.submit(text)
                Connections { target: root; function onRejected() { view.reject() } }
                LoginGlyph { text: "\uf186"; onClicked: Quickshell.execDetached(["systemctl", "suspend"]) }
            }
        }
    }
}
