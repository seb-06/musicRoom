import QtQuick

Tint {
    id: root

    property string art: Hub.art
    property real vinyl: 0
    property real spin: 0
    property bool turning: false
    property var cover: Image {
        source: root.art
        sourceSize: Qt.size(192, 192)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        visible: false
    }

    fragmentShader: Qt.resolvedUrl("../shaders/disc.frag.qsb")

    NumberAnimation on spin {
        running: root.turning && root.visible
        from: root.spin
        to: root.spin + Math.PI * 2
        duration: 1800
        loops: Animation.Infinite
    }
}
