import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    property string title: ""
    property string note: ""
    property int span: 1
    default property alias content: body.data

    Layout.fillWidth: true
    Layout.fillHeight: true
    Layout.preferredWidth: 10
    Layout.columnSpan: Math.min(span, parent?.columns ?? 1)
    implicitHeight: body.implicitHeight + (head.visible ? head.implicitHeight + 16 : 0) + 40
    radius: 22
    color: Hub.card

    Column {
        id: head
        x: 20
        y: 20
        width: parent.width - 40
        spacing: 3
        visible: root.title !== ""
        Label {
            width: parent.width
            text: root.title
            font.pixelSize: 16
            font.weight: Font.Bold
        }
        Label {
            width: parent.width
            visible: text !== ""
            text: root.note
            font.pixelSize: 13
            color: Hub.dim
        }
    }
    Column {
        id: body
        x: 20
        y: head.visible ? head.y + head.implicitHeight + 16 : 20
        width: parent.width - 40
        spacing: 20
    }
}
