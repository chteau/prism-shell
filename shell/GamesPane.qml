import QtQuick
import Quickshell.Widgets

Column {
    id: root
    signal done
    spacing: 14
    property int current: 0
    readonly property var games: Feed.info.games.filter(g => g.name.toLowerCase().includes(search.text.trim().toLowerCase()))
    onGamesChanged: current = Math.max(0, Math.min(current, games.length - 1))
    function play(g) { if (g) { Feed.play(g); done() } }
    PaneSearch { id: search; width: parent.width; hint: "Play a game"; onStep: (dx, dy) => root.current = Math.max(0, Math.min(root.games.length - 1, root.current + dx + dy * 5)); onAccepted: root.play(root.games[root.current]) }
    GridView {
        id: grid
        width: parent.width; height: Math.min(2, Math.max(1, Math.ceil(root.games.length / 5))) * cellHeight
        cellWidth: Math.floor(width / 5); cellHeight: 252
        clip: true; model: root.games; currentIndex: root.current
        delegate: Item {
            id: cell
            required property var modelData
            required property int index
            readonly property bool chosen: index === root.current
            width: grid.cellWidth; height: grid.cellHeight
            ClippingRectangle {
                x: 6; y: 4; width: 134; height: 201; radius: 14; color: "#22ffffff"
                border { width: cell.chosen ? 2 : 0; color: Theme.mauve }
                Image { anchors.fill: parent; asynchronous: true; sourceSize.width: 300; fillMode: Image.PreserveAspectCrop; source: cell.modelData.art ? "file://" + cell.modelData.art : "" }
            }
            Label { x: 8; y: 211; width: 130; text: cell.modelData.name; font.weight: cell.chosen ? Font.DemiBold : Font.Normal }
            Label { x: 8; y: 230; width: 130; color: Theme.dim; font.pixelSize: 11; text: Feed.info.playing === cell.modelData.id ? "playing" : cell.modelData.recent ? Feed.hours(cell.modelData.recent) + " in 2 weeks" : Feed.hours(cell.modelData.total) }
            MouseArea { anchors.fill: parent; hoverEnabled: true; onPositionChanged: root.current = cell.index; onClicked: root.play(cell.modelData) }
        }
    }
    Label { visible: !root.games.length; text: "No installed game matches"; color: Theme.dim }
}
