import QtQuick

Rectangle {
    id: root

    property string label
    property string icon: ""
    property bool chosen: false
    property bool usable: true
    signal act

    implicitWidth: row.implicitWidth + 30
    implicitHeight: 36
    radius: 18
    opacity: usable ? 1 : 0.45
    color: chosen ? Hub.accent : press.containsMouse ? Qt.tint(Hub.raised, Qt.alpha(Hub.ink, 0.08)) : Hub.raised
    Behavior on color {
        ColorAnimation {
            duration: 140
        }
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: -4
        radius: 22
        color: "transparent"
        border.width: 2
        border.color: Hub.accent
        visible: press.ring
    }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 7
        Icon {
            visible: root.icon !== ""
            name: root.icon
            size: 17
            color: root.chosen ? Hub.accentInk : Hub.dim
            anchors.verticalCenter: parent.verticalCenter
        }
        Label {
            text: root.label
            color: root.chosen ? Hub.accentInk : Hub.ink
            font.weight: root.chosen ? Font.DemiBold : Font.Medium
            wrapMode: Text.NoWrap
        }
    }
    Press {
        id: press
        anchors.fill: parent
        enabled: root.usable
        onAct: root.act()
    }
}
