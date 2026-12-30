import QtQuick

// Search box of the launcher-like panes. Arrow keys and Enter are passed on as signals.
Rectangle {
    id: root
    property alias text: input.text
    property string hint
    property string glyph: "\uf002"
    signal step(int dx, int dy)
    signal accepted
    signal removed
    height: 42; radius: 21; color: "#1fffffff"
    Icon { x: 14; anchors.verticalCenter: parent.verticalCenter; text: root.glyph; font.pixelSize: 20; color: Theme.dim }
    Label { anchors.fill: input; verticalAlignment: Text.AlignVCenter; visible: !input.text; text: root.hint; color: Theme.dim; font.pixelSize: 15 }
    TextInput {
        id: input
        anchors { fill: parent; leftMargin: 44; rightMargin: 16 }
        verticalAlignment: TextInput.AlignVCenter
        color: Theme.text; selectionColor: Theme.mauve
        font { family: "Fira Sans"; pixelSize: 15 }
        clip: true; focus: true
        Component.onCompleted: forceActiveFocus()
        Keys.onDownPressed: root.step(0, 1)
        Keys.onUpPressed: root.step(0, -1)
        Keys.onLeftPressed: e => { if (text) e.accepted = false; else root.step(-1, 0) }
        Keys.onRightPressed: e => { if (text) e.accepted = false; else root.step(1, 0) }
        Keys.onDeletePressed: e => { if (text) e.accepted = false; else root.removed() }
        onAccepted: root.accepted()
    }
}
