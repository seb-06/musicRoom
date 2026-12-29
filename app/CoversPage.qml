import QtQuick
import Quickshell.Widgets

Page {
    id: root

    readonly property var before: Hub.library.previous
    readonly property bool boxed: (Hub.value("desk.crate") ?? true) && !(Hub.value("desk.place") === "left" && Hub.value("desk.pet") !== "none")

    readonly property bool drawn: Hub.value("covers.drawn") ?? false
    readonly property var styles: [["painted", "Painted"], ["paper", "Cut paper"], ["comic", "Comic"], ["watercolour", "Watercolour"], ["woodcut", "Woodcut"], ["dots", "Screen print"], ["twotone", "Two-tone"], ["original", "As printed"]]

    function worn(v) {
        return v === 0 ? "brand new" : v < 0.4 ? "well kept" : v < 0.75 ? "often played" : "worn out";
    }

    section: "covers"
    title: "Covers"
    note: "The sleeves behind the current album and the records in the box"

    Group {
        title: "Sleeves behind the current one"
        Chips {
            path: "covers.sleeves"
            options: [["history", "The last two covers"], ["plain", "Plain sleeves"], ["none", "Only the current one"]].map(o => ({
                        value: o[0],
                        label: o[1]
                    }))
        }
        Row {
            spacing: 12
            visible: Hub.value("covers.sleeves") === "history"
            Repeater {
                model: [[Hub.art, "Now"], [root.before[0] ?? "", "Before"], [root.before[1] ?? "", "Before that"]]
                Column {
                    required property var modelData
                    spacing: 6
                    ClippingRectangle {
                        width: 74
                        height: 74
                        radius: 13
                        color: Hub.raised
                        Image {
                            anchors.fill: parent
                            source: modelData[0]
                            sourceSize: Qt.size(200, 200)
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                        }
                    }
                    Label {
                        width: 74
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData[1]
                        font.pixelSize: 12
                        color: Hub.dim
                    }
                }
            }
        }
        Label {
            width: parent.width
            visible: Hub.value("covers.sleeves") === "history" && root.before.length < 2
            text: "Fills up as you listen"
            font.pixelSize: 13
            color: Hub.dim
        }
    }
    Group {
        title: "Record box"
        note: !root.boxed ? "The box is not on the table right now" : Hub.value("covers.crate") === "history" ? "Goes on where the sleeves end, up to eight covers. They are still there after a restart." : ""
        Chips {
            path: "covers.crate"
            usable: root.boxed
            options: [["history", "What you played before"], ["plain", "Plain records"], ["folder", "Pictures from a folder"]].map(o => ({
                        value: o[0],
                        label: o[1]
                    }))
        }
        Action {
            visible: !root.boxed
            label: "Bring the box back"
            onAct: {
                Hub.put("desk.crate", true);
                if (Hub.value("desk.pet") !== "none")
                    Hub.put("desk.place", "right");
            }
        }
    }
    Group {
        title: "Experimental"
        span: 2
        Toggle {
            path: "covers.drawn"
            label: "Drawn covers"
            note: "Covers become album jackets made for this room, with an edge, an opening and shadows"
        }
        Loader {
            width: parent.width
            active: root.drawn
            visible: active
            sourceComponent: Tiles {
                path: "covers.style"
                least: 130
                most: 5
                ratio: 1.3
                options: [["album", "Album decides"]].concat(root.styles).map(o => ({
                            value: o[0],
                            label: o[1]
                        }))
                drawing: Item {
                    id: look
                    readonly property string which: parent?.option.value ?? "painted"
                    readonly property var parts: which === "album" ? ["painted", "comic", "woodcut"] : [which]
                    Repeater {
                        model: look.parts
                        Proof {
                            required property string modelData
                            required property int index
                            style: modelData
                            from: index / look.parts.length
                            share: 1 / look.parts.length
                            x: index * (look.width + 3) / look.parts.length
                            width: (look.width + 3) / look.parts.length - 3
                            height: look.height
                        }
                    }
                }
            }
        }
        Own {
            field: "style"
            options: root.styles
            visible: root.drawn && Hub.value("covers.style") === "album"
        }
        Between {
            path: "covers.wear"
            label: "Wear"
            note: "Every cover gets its own wear between the two handles. Bring them together to wear them all the same."
            visible: root.drawn
            show: (a, b) => root.worn(a) === root.worn(b) ? root.worn(a) : root.worn(a) + " to " + root.worn(b)
        }
    }
    Group {
        title: "Your folder"
        note: "Any pictures work, they are only read and never changed"
        span: 2
        visible: root.boxed && Hub.value("covers.crate") === "folder"
        FolderPick {
            path: "covers.folder"
        }
        Chips {
            path: "covers.shuffle"
            options: [["song", "New ones with every song"], ["never", "Always the first eight"]].map(o => ({
                        value: o[0],
                        label: o[1]
                    }))
        }
    }
}
