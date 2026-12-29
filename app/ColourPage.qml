import QtQuick
import Quickshell.Widgets

Page {
    id: root

    readonly property bool cover: Hub.value("colour.source") === "cover"

    section: "colour"
    title: "Colours"
    note: "Where the colours of the room come from"

    Group {
        title: "Palette"
        span: 2
        Chips {
            path: "colour.source"
            options: [["cover", "Album cover"], ["system", "Desktop theme"]].map(o => ({
                        value: o[0],
                        label: o[1]
                    }))
        }
        ClippingRectangle {
            width: parent.width
            height: 44
            radius: 14
            color: Hub.raised
            Row {
                anchors.fill: parent
                Repeater {
                    model: Hub.palette.ambient.concat(Hub.palette.wood, Hub.palette.glow)
                    Rectangle {
                        required property color modelData
                        width: parent.width / 15
                        height: parent.height
                        color: modelData
                    }
                }
            }
        }
    }
    Group {
        title: "Mood"
        Slide {
            path: "colour.strength"
            label: "Strength"
            from: 0
            to: 1.6
            step: 0.05
            show: v => v === 0 ? "grey" : Math.round(v * 100) + " %"
        }
        Slide {
            path: "colour.grain"
            label: "Film grain"
            from: 0
            to: 3
            step: 0.1
            show: v => v === 0 ? "none" : Math.round(v * 100) + " %"
        }
    }
    Group {
        title: "Desktop"
        Toggle {
            path: "colour.system"
            label: "Colour the whole desktop too"
            note: root.cover ? "While music plays, DMS makes its theme from the cover. Afterwards your own colours come back." : "Only when the colours come from the album cover"
            usable: root.cover
        }
    }
}
