import QtQuick

Column {
    id: root

    property string path
    property string label: ""
    property string note: ""
    property var options: []
    property bool usable: true
    readonly property bool fixed: Hub.locked(path)

    width: parent?.width ?? 0
    spacing: 10

    Column {
        visible: root.label !== ""
        width: parent.width
        spacing: 2
        Label {
            text: root.label
            font.weight: Font.Medium
        }
        Label {
            visible: root.note !== ""
            width: parent.width
            text: root.note
            color: Hub.dim
            font.pixelSize: 13
            wrapMode: Text.WordWrap
        }
    }
    Lock {
        visible: root.fixed
    }
    Flow {
        width: parent.width
        spacing: 8
        Repeater {
            model: root.options
            Chip {
                required property var modelData
                label: modelData.label
                icon: modelData.icon ?? ""
                chosen: Hub.value(root.path) === modelData.value
                usable: root.usable && !root.fixed
                onAct: Hub.put(root.path, modelData.value)
            }
        }
    }
}
