import QtQuick

Rectangle {
    id: root

    property string label
    property string icon: ""
    property bool strong: false
    property bool quiet: false
    property bool usable: true
    readonly property color words: strong ? Hub.accentInk : quiet ? Hub.dim : Hub.softInk
    signal act

    implicitWidth: row.implicitWidth + (quiet ? 22 : 34)
    implicitHeight: 36
    radius: 18
    opacity: usable ? 1 : 0.45
    color: Qt.tint(strong ? Hub.accent : quiet ? "transparent" : Hub.soft, Qt.alpha(words, press.pressed ? 0.18 : press.containsMouse ? 0.10 : 0))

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
        spacing: 8
        Icon {
            visible: root.icon !== ""
            name: root.icon
            size: 17
            color: root.words
            anchors.verticalCenter: parent.verticalCenter
        }
        Label {
            text: root.label
            color: root.words
            font.weight: Font.DemiBold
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
