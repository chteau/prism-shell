import QtQuick
import Quickshell
import Quickshell.Widgets
import "PrismIcons.js" as Prism
import "Tones.js" as Tones

// An app's icon. Prism draws the ones it knows (tools/brands.txt); any other keeps its own picture, on glass in its colour.
Item {
    id: root
    property string name
    property string picture // a ready-made image (a notification's), shown as it is
    property real size: 40
    // Some apps give a path to their icon; its name says enough. A game's window is steam_app_N, its icon steam_icon_N.
    readonly property string wanted: name.replace("steam_app_", "steam_icon_")
    readonly property string known: { const n = wanted.startsWith("/") ? wanted.split("/").pop().replace(/\.[a-z]+$/, "") : wanted; return Prism.apps.includes(n) ? n : Prism.apps.includes(n.toLowerCase()) ? n.toLowerCase() : "" }
    readonly property string other: picture || !name || known ? "" : wanted.startsWith("/") ? "file://" + wanted : Quickshell.iconPath(wanted, true)
    property string glass: Tones.known[other] ?? ""
    onOtherChanged: glass = Tones.known[other] ?? ""
    implicitWidth: size; implicitHeight: size

    Loader {
        anchors.centerIn: parent
        active: root.other && !root.glass
        sourceComponent: Canvas {
            width: 32; height: 32; opacity: 0.01
            Component.onCompleted: loadImage(root.other)
            onImageLoaded: requestPaint()
            onPaint: {
                if (!isImageLoaded(root.other)) return
                const n = Math.round(32 * Screen.devicePixelRatio), c = getContext("2d")
                c.clearRect(0, 0, 32, 32); c.drawImage(root.other, 0, 0, 32, 32)
                root.glass = Tones.known[root.other] = Tones.tile(c.getImageData(0, 0, n, n).data)
            }
        }
    }
    Image {
        visible: !root.picture
        anchors.fill: parent
        // The tile has a little air for its shadow; make up for it.
        scale: 1.1
        sourceSize: Qt.size(256, 256); mipmap: true
        source: root.picture ? "" : Theme.art + "apps/" + (root.other ? root.glass || "prism-tile" : root.known || "application-x-executable") + ".png"
    }
    ClippingRectangle {
        visible: root.other
        anchors.centerIn: parent
        width: Math.round(root.size * 0.66); height: width; radius: width * 0.24; color: "transparent"
        IconImage { anchors.fill: parent; mipmap: true; source: root.other }
    }
    IconImage { visible: root.picture; anchors.fill: parent; mipmap: true; source: root.picture }
}
