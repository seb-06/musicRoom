import QtQuick

Rectangle {
    id: root

    property bool on: false
    property bool hover: false

    implicitWidth: 46
    implicitHeight: 26
    radius: 13
    color: on ? Hub.accent : "transparent"
    border.width: on ? 0 : 2
    border.color: hover ? Hub.dim : Hub.line
    Behavior on color {
        ColorAnimation {
            duration: 160
        }
    }

    Rectangle {
        property real size: root.on ? 18 : 12
        x: root.on ? root.width - width - 4 : 7
        anchors.verticalCenter: parent.verticalCenter
        width: size
        height: size
        radius: size / 2
        color: root.on ? Hub.accentInk : Hub.dim
        Behavior on x {
            NumberAnimation {
                duration: 180
                easing.type: Easing.OutCubic
            }
        }
        Behavior on size {
            NumberAnimation {
                duration: 180
            }
        }
    }
}
