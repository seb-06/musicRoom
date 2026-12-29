import QtQuick

Column {
    id: root

    property string path
    property string label: ""
    property var options: []
    property bool usable: true
    readonly property bool fixed: Hub.locked(path)

    width: parent?.width ?? 0
    spacing: 10

    Label {
        visible: root.label !== ""
        text: root.label
        font.weight: Font.Medium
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
