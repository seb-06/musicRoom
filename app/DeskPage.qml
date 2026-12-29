import QtQuick
import "../assets/layers.js" as Painted

Page {
    id: root

    readonly property string pet: Hub.value("desk.pet") ?? "none"
    readonly property var kind: Painted.data.pets[pet] ?? null
    readonly property bool aside: Hub.value("desk.place") === "left"
    readonly property var back: ["view-" + Hub.view, "window-" + Hub.value("room.window"), "table"]
    readonly property var names: ({
            tabby: "Tabby",
            black: "Black",
            cream: "Cream",
            ginger: "Ginger",
            red: "Red",
            chocolate: "Chocolate",
            dapple: "Dapple",
            tricolour: "Tricolour",
            sable: "Sable",
            grey: "Grey",
            white: "White",
            brown: "Brown"
        })

    function coat(pet) {
        const coats = Painted.data.pets[pet].coats, now = Hub.value("desk.coat");
        return coats.includes(now) ? now : coats[0];
    }

    function whole(pet, coat) {
        const body = "pet-" + pet + "-" + coat + "-right";
        return [body, body + "-ear"].filter(n => n in Painted.data.layers);
    }

    section: "desk"
    title: "Pets and table"
    note: "Who sleeps next to the turntable, and what else stands there"

    Group {
        title: "Pet"
        span: 2
        Tiles {
            path: "desk.pet"
            least: 122
            options: [["cat", "Cat"], ["dachshund", "Dachshund"], ["corgi", "Corgi"], ["rabbit", "Rabbit"], ["hedgehog", "Hedgehog"], ["none", "Nobody"]].map(o => ({
                        value: o[0],
                        label: o[1],
                        sheets: root.back.concat(o[0] === "none" || Painted.data.pets[o[0]].small ? ["books"] : [], o[0] === "none" ? [] : root.whole(o[0], root.coat(o[0]))),
                        area: Qt.rect(1440, 530, 480, 331)
                    }))
        }
    }
    Group {
        id: coats
        title: "Coat"
        visible: root.kind !== null
        Tiles {
            path: "desk.coat"
            least: 70
            most: 5
            ratio: 1.2
            options: (root.kind?.coats ?? []).map(c => {
                const box = Painted.data.layers["pet-" + root.pet + "-" + c + "-right"], w = Math.min(box[2], root.kind.small ? 300 : 330);
                return {
                    value: c,
                    label: root.names[c],
                    sheets: root.back.concat(root.kind.small ? ["books"] : [], root.whole(root.pet, c)),
                    area: Qt.rect(box[0] - 14, box[1] + box[3] / 2 - w / 2.4, w, w / 1.2)
                };
            })
        }
    }
    Group {
        title: "Place"
        visible: root.kind !== null
        Chips {
            path: "desk.place"
            options: [["right", "Right of the turntable"], ["left", "Where the record box is"]].map(o => ({
                        value: o[0],
                        label: o[1]
                    }))
        }
        Toggle {
            path: "desk.alive"
            label: "Breathe" + (root.kind?.right.root ? " and twitch an ear" : "")
            note: "Click your pet on the wallpaper to tickle it"
        }
    }
    Group {
        title: "In the corner"
        span: 2
        Tiles {
            path: "desk.corner"
            least: 130
            options: [["plant", "Plant"], ["lamp", "Desk lamp"], ["sphere", "RGB sphere"], ["none", "Nothing"]].map(o => ({
                        value: o[0],
                        label: o[1],
                        sheets: root.back.concat(o[0] === "none" ? [] : ["corner-" + o[0]]),
                        area: Qt.rect(0, 132, 800, 552)
                    }))
        }
    }
    Group {
        title: "On the table"
        note: "Click to put something away or bring it back"
        span: 2
        Grid {
            id: things
            width: parent.width
            readonly property int across: 3
            readonly property real cell: Math.min(210, (width - 16 * (across - 1)) / across)
            columns: across
            columnSpacing: 16
            rowSpacing: 14
            Repeater {
                model: [
                    {
                        path: "desk.mug",
                        label: "Coffee",
                        sheets: ["table", "mug"],
                        area: Qt.rect(1540, 812, 380, 262),
                        gone: ""
                    },
                    {
                        path: "desk.books",
                        label: "Books",
                        sheets: root.back.concat(["books"]),
                        area: Qt.rect(1440, 560, 480, 331),
                        gone: root.kind && !root.kind.small && !root.aside ? "Books, your pet is there" : ""
                    },
                    {
                        path: "desk.crate",
                        label: "Record box",
                        sheets: ["table", "crate-back", "records", "crate"],
                        area: Qt.rect(0, 640, 638, 440),
                        gone: root.kind && root.aside ? "Record box, your pet is there" : ""
                    }
                ]
                Tile {
                    id: thing
                    required property var modelData
                    readonly property bool on: Hub.value(modelData.path) ?? false
                    width: things.cell
                    label: modelData.gone || modelData.label
                    chosen: on && modelData.gone === ""
                    faded: !on || modelData.gone !== ""
                    usable: !Hub.locked(modelData.path)
                    onAct: Hub.put(modelData.path, !on)
                    Thumb {
                        anchors.fill: parent
                        sheets: thing.modelData.sheets
                        area: thing.modelData.area
                        night: Hub.weather.night ?? 0.5
                    }
                }
            }
        }
    }
}
