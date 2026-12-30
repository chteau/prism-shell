import QtQuick
import QtQuick3D
import QtQuick3D.AssetUtils

// A 3D model on a slow turntable; drag to turn it, scroll to come closer.
Item {
    id: root
    property alias source: model.source
    property real zoom: 1
    View3D {
        anchors.fill: parent
        environment: SceneEnvironment { backgroundMode: SceneEnvironment.Transparent; antialiasingMode: SceneEnvironment.MSAA; antialiasingQuality: SceneEnvironment.High }
        PerspectiveCamera { z: 420 / root.zoom; y: 60; eulerRotation.x: -8 }
        DirectionalLight { eulerRotation: Qt.vector3d(-35, -40, 0); brightness: 1.6; ambientColor: "#6a6a80" }
        DirectionalLight { eulerRotation: Qt.vector3d(-10, 140, 0); color: "#cba6f7"; brightness: 0.9 }
        Node {
            id: table
            RuntimeLoader {
                id: model
                // Whatever its size, it fills the same space, turning around its middle.
                readonly property vector3d low: bounds.minimum
                readonly property vector3d high: bounds.maximum
                readonly property real fit: 220 / Math.max(0.0001, high.x - low.x, high.y - low.y, high.z - low.z)
                scale: Qt.vector3d(fit, fit, fit)
                position: Qt.vector3d(-(low.x + high.x) / 2 * fit, -(low.y + high.y) / 2 * fit, -(low.z + high.z) / 2 * fit)
            }
        }
    }
    FrameAnimation { running: root.visible && !hand.pressed && model.status === RuntimeLoader.Success; onTriggered: table.eulerRotation.y += frameTime * 22 }
    MouseArea {
        id: hand
        anchors.fill: parent
        property point last
        onPressed: e => last = Qt.point(e.x, e.y)
        onPositionChanged: e => { table.eulerRotation.y += (e.x - last.x) * 0.5; table.eulerRotation.x = Math.max(-80, Math.min(80, table.eulerRotation.x + (e.y - last.y) * 0.4)); last = Qt.point(e.x, e.y) }
        onWheel: e => root.zoom = Math.max(0.4, Math.min(5, root.zoom * (e.angleDelta.y > 0 ? 1.12 : 0.89)))
    }
    Label { anchors.centerIn: parent; visible: model.status === RuntimeLoader.Error; text: "This model cannot be shown"; color: Theme.dim }
}
