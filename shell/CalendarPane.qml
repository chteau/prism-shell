import QtQuick
import Quickshell

Column {
    id: root
    spacing: 10
    signal done
    property int chosen: now.getDate()
    readonly property date now: clock.date
    readonly property int lead: (new Date(now.getFullYear(), now.getMonth(), 1).getDay() + 6) % 7
    readonly property int days: new Date(now.getFullYear(), now.getMonth() + 1, 0).getDate()
    SystemClock { id: clock; precision: SystemClock.Seconds }

    Label {
        anchors.horizontalCenter: parent.horizontalCenter
        text: Qt.formatTime(root.now, "HH:mm:ss")
        font { pixelSize: 40; weight: Font.Light; features: { "tnum": 1 } }
    }
    Label {
        anchors.horizontalCenter: parent.horizontalCenter
        text: Qt.formatDate(root.now, "dddd d MMMM")
        color: Theme.dim
    }
    Grid {
        anchors.horizontalCenter: parent.horizontalCenter
        columns: 7
        Repeater {
            model: ["M", "T", "W", "T", "F", "S", "S"]
            Label { required property string modelData; width: 44; height: 24; text: modelData; color: Theme.dim; font.pixelSize: 11; horizontalAlignment: Text.AlignHCenter }
        }
        Repeater {
            model: root.lead + root.days
            Rectangle {
                required property int index
                readonly property int day: index - root.lead + 1
                readonly property bool today: day === root.now.getDate()
                readonly property bool kept: Session.full && day > 0 && day <= root.now.getDate() && day > root.now.getDate() - 8
                width: 44; height: 28; radius: 14
                color: today ? Theme.mauve : "transparent"
                border { width: kept && day === root.chosen && !today ? 1 : 0; color: Theme.mauve }
                MouseArea { anchors.fill: parent; enabled: parent.kept; onClicked: root.chosen = parent.day }
                Label { anchors.centerIn: parent; visible: parent.day > 0; text: parent.day; color: parent.today ? "#11111b" : Theme.text }
            }
        }
    }
    Loader {
        width: parent.width
        active: Session.full; visible: (item?.moments.length ?? 0) > 0
        sourceComponent: DayLine { day: new Date(root.now.getFullYear(), root.now.getMonth(), root.chosen); onDone: root.done() }
    }
}
