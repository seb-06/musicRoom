import QtQuick

Item {
    id: root
    default property alias content: inner.data
    property alias color: back.color
    property real radius: 0

    Item {
        id: inner
        anchors.fill: parent
        layer.enabled: root.radius > 0
        layer.smooth: true
        layer.effect: ShaderEffect {
            readonly property vector2d size: Qt.vector2d(width, height)
            readonly property real radius: Math.min(root.radius, width / 2, height / 2)
            fragmentShader: Qt.resolvedUrl("clip.frag.qsb")
        }
        Rectangle {
            id: back
            anchors.fill: parent
            color: "white"
        }
    }
}
