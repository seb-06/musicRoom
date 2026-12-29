import QtQuick
import Quickshell.Widgets

Item {
    id: root

    property string label
    property bool chosen: false
    property bool usable: true
    property bool faded: false
    property real ratio: 1.45
    default property alias picture: frame.data
    signal act

    implicitHeight: width / ratio + 26
    opacity: usable ? 1 : 0.45

    ClippingRectangle {
        id: frame
        width: parent.width
        height: Math.round(width / root.ratio)
        radius: 15
        color: Hub.raised
        opacity: root.faded ? 0.38 : 1
        scale: press.pressed ? 0.97 : 1
        Behavior on opacity {
            NumberAnimation {
                duration: 180
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: 120
            }
        }
    }
    Rectangle {
        anchors.fill: frame
        anchors.margins: -4
        radius: 19
        color: "transparent"
        border.width: 2.5
        border.color: root.chosen ? Hub.accent : press.ring ? Hub.ink : Hub.line
        opacity: root.chosen || press.ring || press.containsMouse ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: 140
            }
        }
    }
    Rectangle {
        anchors.right: frame.right
        anchors.top: frame.top
        anchors.margins: 8
        width: 22
        height: 22
        radius: 11
        color: Hub.accent
        scale: root.chosen ? 1 : 0
        Behavior on scale {
            NumberAnimation {
                duration: 200
                easing.type: Easing.OutBack
            }
        }
        Icon {
            anchors.centerIn: parent
            name: "check"
            size: 14
            weight: 3
            color: Hub.accentInk
        }
    }
    Label {
        anchors.bottom: parent.bottom
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: root.label
        font.pixelSize: 13
        font.weight: root.chosen ? Font.DemiBold : Font.Medium
        color: root.chosen ? Hub.ink : Hub.dim
        elide: Text.ElideRight
        wrapMode: Text.NoWrap
    }
    Press {
        id: press
        anchors.fill: parent
        enabled: root.usable
        onAct: root.act()
    }
}
