import QtQuick

Column {
    id: root

    property string path
    property string label: ""
    property var options: []
    property real least: 118
    property real ratio: 1.45
    property int most: 8
    property Component drawing: null
    property bool usable: true
    readonly property bool fixed: Hub.locked(path)
    readonly property int across: Math.max(1, Math.min(options.length, most, Math.floor((width + 16) / (least + 16))))
    readonly property real cell: Math.min(210, Math.floor((width - 16 * (across - 1)) / across))

    width: parent?.width ?? 0
    spacing: 12

    Label {
        visible: root.label !== ""
        text: root.label
        font.weight: Font.Medium
    }
    Lock {
        visible: root.fixed
    }
    Grid {
        columns: root.across
        columnSpacing: 16
        rowSpacing: 14
        Repeater {
            model: root.options
            Tile {
                id: tile
                required property var modelData
                width: root.cell
                ratio: root.ratio
                label: modelData.label
                chosen: Hub.value(root.path) === modelData.value
                usable: root.usable && !root.fixed
                onAct: Hub.put(root.path, modelData.value)

                Loader {
                    anchors.fill: parent
                    property var option: tile.modelData
                    sourceComponent: root.drawing ?? thumb
                }
            }
        }
    }
    Component {
        id: thumb
        Thumb {
            sheets: parent?.option.sheets ?? []
            area: parent?.option.area ?? Qt.rect(0, 0, 1920, 1080)
            night: Hub.weather.night ?? 0.5
        }
    }
}
