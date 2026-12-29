import QtQuick

Rectangle {
    id: root

    property string title
    property string text
    property string button: ""
    property bool alarm: false
    readonly property color words: alarm ? Hub.alarmInk : Hub.softInk
    signal act

    implicitHeight: visible ? Math.max(58, column.implicitHeight + 26) : 0
    radius: 18
    color: alarm ? Hub.alarm : Hub.soft

    Icon {
        id: mark
        x: 18
        anchors.verticalCenter: parent.verticalCenter
        name: "warn"
        color: root.words
    }
    Column {
        id: column
        anchors.left: mark.right
        anchors.leftMargin: 14
        anchors.right: go.visible ? go.left : parent.right
        anchors.rightMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        Label {
            width: parent.width
            text: root.title
            font.weight: Font.DemiBold
            color: root.words
        }
        Label {
            width: parent.width
            visible: text !== ""
            text: root.text
            font.pixelSize: 13
            color: root.words
            maximumLineCount: 4
            elide: Text.ElideRight
        }
    }
    Action {
        id: go
        visible: root.button !== ""
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        label: root.button
        strong: true
        onAct: root.act()
    }
}
