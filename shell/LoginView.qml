import QtQuick
import QtQuick.Effects
import Quickshell

// The clock, face and password field shared by the login screen and the lock screen.
Item {
    id: root
    property bool main: true
    property string picture         // softened behind the text; "<picture>-plain" is for the other screens
    property string user
    property string avatar
    property bool busy: false
    property string busyText: "Signing in…"
    property string error: ""
    property string hint
    default property alias corner: cornerRow.data
    signal submit(string text)
    function reject() { shake.start() }
    function refocus() { pass.forceActiveFocus() }

    // Fonts ship with Prism: the login account cannot read the user's own.
    FontLoader { source: Qt.resolvedUrl("fonts/Inter-Medium.otf") }
    FontLoader { id: inter; source: Qt.resolvedUrl("fonts/Inter-SemiBold.otf") }
    FontLoader { id: display; source: Qt.resolvedUrl("fonts/InterDisplay-Bold.otf") }

    // Made by session/soften.
    Image { anchors.fill: parent; source: "file://" + root.picture + (root.main ? "" : "-plain"); fillMode: Image.PreserveAspectCrop }

    Item {
        anchors.fill: parent
        visible: root.main
        SystemClock { id: clock; precision: SystemClock.Minutes }

        LoginLine {
            id: day
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: parent.height * 0.095 }
            text: Qt.formatDate(clock.date, "ddd MMM d")
            font.pixelSize: 26
            opacity: 0.92
        }
        // Glass numerals: a light gradient cut out by the text.
        Item {
            anchors { horizontalCenter: parent.horizontalCenter; top: day.bottom; topMargin: -22 }
            width: digits.implicitWidth + 40; height: digits.implicitHeight
            layer.enabled: true
            layer.effect: MultiEffect { shadowEnabled: true; shadowColor: "#000000"; shadowOpacity: 0.35; shadowBlur: 0.8; shadowVerticalOffset: 3 }
            Rectangle {
                id: sheen
                anchors.fill: parent
                visible: false
                layer.enabled: true
                gradient: Gradient {
                    GradientStop { position: 0.15; color: "#ffffff" }
                    GradientStop { position: 0.55; color: "#e6e2f4" }
                    GradientStop { position: 0.9; color: "#c9c4e6" }
                }
            }
            Text {
                id: digits
                anchors.centerIn: parent
                text: Qt.formatTime(clock.date, "H:mm")
                font { family: display.name; pixelSize: 132; weight: Font.Bold; letterSpacing: -4 }
                renderType: Text.CurveRendering
            }
            ShaderEffectSource { id: cut; anchors.fill: parent; sourceItem: digits; sourceRect: Qt.rect(-20, 0, digits.implicitWidth + 40, digits.implicitHeight); hideSource: true; visible: false }
            MultiEffect { anchors.fill: parent; source: sheen; maskEnabled: true; maskSource: cut; maskThresholdMin: 0.5; maskSpreadAtMin: 1; opacity: 0.94 }
        }

        Column {
            id: form
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: parent.height * 0.055 }
            spacing: 10
            Item {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 60; height: 60
                Rectangle {
                    id: disc
                    anchors.fill: parent; radius: 30
                    layer.enabled: true
                    gradient: Gradient { GradientStop { position: 0; color: "#b79df0" } GradientStop { position: 1; color: "#6f8fe0" } }
                }
                LoginLine { anchors.centerIn: parent; visible: face.status !== Image.Ready; text: root.user.charAt(0).toUpperCase(); font.pixelSize: 28 }
                Image {
                    id: face
                    anchors.fill: parent
                    source: root.avatar ? "file://" + root.avatar : ""
                    sourceSize: Qt.size(120, 120); fillMode: Image.PreserveAspectCrop
                    layer.enabled: true
                    layer.effect: MultiEffect { maskEnabled: true; maskSource: disc }
                }
            }
            LoginLine { anchors.horizontalCenter: parent.horizontalCenter; text: root.user; font.pixelSize: 16 }
            Rectangle {
                id: field
                property real nudge: 0
                anchors { horizontalCenter: parent.horizontalCenter; horizontalCenterOffset: nudge }
                width: 210; height: 34; radius: 17
                color: "#52ffffff"
                border { width: 1; color: "#40ffffff" }
                SequentialAnimation {
                    id: shake
                    loops: 3
                    NumberAnimation { target: field; property: "nudge"; to: 9; duration: 45 }
                    NumberAnimation { target: field; property: "nudge"; to: -9; duration: 70 }
                    NumberAnimation { target: field; property: "nudge"; to: 0; duration: 45 }
                }
                LoginLine { x: 15; anchors.verticalCenter: parent.verticalCenter; visible: !pass.text; text: root.busy ? root.busyText : "Enter Password"; opacity: 0.8; font.weight: Font.Medium }
                TextInput {
                    id: pass
                    anchors { fill: parent; leftMargin: 15; rightMargin: 34 }
                    verticalAlignment: TextInput.AlignVCenter
                    echoMode: TextInput.Password; passwordCharacter: "●"
                    color: "white"; font { family: inter.name; pixelSize: 13; letterSpacing: 2 }
                    clip: true; focus: root.main; enabled: !root.busy
                    onEnabledChanged: if (enabled) forceActiveFocus()
                    onAccepted: { root.submit(text); text = "" }
                }
                Rectangle {
                    anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
                    width: 26; height: 26; radius: 13; color: "#59ffffff"
                    visible: pass.text
                    LoginGlyph { anchors.centerIn: parent; text: "\uf061"; font.pixelSize: 17; onClicked: pass.accepted() }
                }
            }
            LoginLine { anchors.horizontalCenter: parent.horizontalCenter; text: root.error || root.hint; font { pixelSize: 12; weight: Font.Medium } opacity: root.error ? 1 : 0.85 }
        }

        Row { id: cornerRow; anchors { right: parent.right; top: parent.top; rightMargin: 24; topMargin: 14 } spacing: 22 }
    }
}
