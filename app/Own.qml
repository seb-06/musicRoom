import QtQuick

Column {
    id: root

    property string field
    property var options: []
    readonly property string own: Hub.pins[Hub.record]?.[field] ?? ""
    readonly property var mood: Hub.moods.found[Hub.art]
    readonly property string now: own || mood?.[field] || ""
    readonly property string why: own !== "" ? "because you chose it" : mood?.[field + "Why"] ? "because " + mood[field + "Why"] : ""

    width: parent?.width ?? 0
    spacing: 10

    Column {
        width: parent.width
        spacing: 2
        Label {
            width: parent.width
            text: !Hub.sleeved ? "No music is playing" : "Now playing: " + (Hub.news.album || Hub.news.title)
            font.weight: Font.Medium
            elide: Text.ElideRight
            wrapMode: Text.NoWrap
        }
        Label {
            width: parent.width
            text: !Hub.sleeved ? "While music plays, you can give a single album its own look here" : [root.options.find(o => o[0] === root.now)?.[1], root.why].filter(t => t).join(", ") + (Hub.record === "" ? ". This player does not name the album, so it cannot get a look of its own." : "")
            font.pixelSize: 13
            color: Hub.dim
        }
    }
    Lock {
        visible: Hub.locked("covers.albums")
    }
    Flow {
        width: parent.width
        spacing: 8
        visible: Hub.sleeved && Hub.record !== ""
        Repeater {
            model: [["album", "Album decides"]].concat(root.options)
            Chip {
                required property var modelData
                label: modelData[1]
                chosen: (root.own || "album") === modelData[0]
                usable: !Hub.locked("covers.albums")
                onAct: Hub.pin(root.field, modelData[0])
            }
        }
    }
}
