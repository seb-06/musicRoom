import QtQuick

Item {
    id: root

    property var sections: []
    property string current
    property bool tight: false
    signal pick(string key)

    Row {
        id: brand
        x: root.tight ? (root.width - 40) / 2 : 14
        y: 22
        spacing: 13
        Disc {
            width: 40
            height: 40
            turning: Hub.news.playing ?? false
        }
        Label {
            visible: !root.tight
            anchors.verticalCenter: parent.verticalCenter
            text: "Music Room"
            font.pixelSize: 18
            font.weight: Font.Bold
            wrapMode: Text.NoWrap
        }
    }

    Column {
        x: 8
        y: 86
        width: parent.width - 16
        spacing: 4
        Repeater {
            model: root.sections
            Rectangle {
                id: entry
                required property var modelData
                readonly property bool here: root.current === modelData.key
                width: parent.width
                height: 44
                radius: 15
                color: here ? Hub.soft : press.containsMouse ? Hub.card : "transparent"
                border.width: press.ring ? 2 : 0
                border.color: Hub.accent
                Behavior on color {
                    ColorAnimation {
                        duration: 140
                    }
                }
                Icon {
                    id: mark
                    x: root.tight ? (parent.width - width) / 2 : 14
                    anchors.verticalCenter: parent.verticalCenter
                    name: entry.modelData.icon
                    color: entry.here ? Hub.softInk : Hub.dim
                }
                Label {
                    visible: !root.tight
                    x: 50
                    anchors.verticalCenter: parent.verticalCenter
                    text: entry.modelData.label
                    font.weight: entry.here ? Font.DemiBold : Font.Medium
                    color: entry.here ? Hub.softInk : Hub.dim
                    wrapMode: Text.NoWrap
                }
                Press {
                    id: press
                    anchors.fill: parent
                    onAct: root.pick(entry.modelData.key)
                }
            }
        }
    }

    Item {
        id: power
        readonly property bool on: Hub.value("behaviour.enabled") ?? true
        x: 8
        width: parent.width - 16
        height: 52
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 14
        Label {
            visible: !root.tight
            x: 14
            anchors.verticalCenter: parent.verticalCenter
            text: power.on ? "Room is on" : "Room is off"
            font.weight: Font.Medium
            wrapMode: Text.NoWrap
        }
        Knob {
            anchors.verticalCenter: parent.verticalCenter
            x: root.tight ? (parent.width - width) / 2 : parent.width - width - 12
            on: power.on
            hover: press.containsMouse
        }
        Rectangle {
            anchors.fill: parent
            radius: 16
            color: "transparent"
            border.width: 2
            border.color: Hub.accent
            visible: press.ring
        }
        Press {
            id: press
            anchors.fill: parent
            enabled: !Hub.locked("behaviour.enabled")
            onAct: Hub.put("behaviour.enabled", !power.on)
        }
    }
}
