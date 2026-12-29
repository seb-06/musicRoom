import QtQuick

Page {
    id: root

    section: "turntable"
    title: "Turntable"
    note: "How it looks and what happens when you touch it"

    Group {
        title: "Finish"
        note: Hub.value("behaviour.videos") ? "The television for videos gets the same one" : ""
        span: 2
        Tiles {
            path: "turntable.finish"
            least: 150
            options: [["walnut", "Walnut"], ["oak", "Oak"], ["white", "White lacquer"], ["black", "Black lacquer"]].map(o => ({
                        value: o[0],
                        label: o[1],
                        sheets: ["table", "shade-turntable", "turntable-" + o[0]],
                        area: Qt.rect(676, 770, 392, 270)
                    }))
        }
    }
    Group {
        title: "Record"
        Tiles {
            path: "turntable.vinyl"
            least: 78
            ratio: 1
            options: [["black", "Black"], ["coloured", "Coloured"], ["marbled", "Marbled"], ["picture", "Picture disc"]].map((o, i) => ({
                        value: o[0],
                        label: o[1],
                        style: i
                    }))
            drawing: Item {
                Disc {
                    anchors.fill: parent
                    anchors.margins: 7
                    vinyl: parent.parent?.option.style ?? 0
                    turning: true
                }
            }
        }
    }
    Group {
        title: "Tonearm"
        Tiles {
            path: "turntable.arm"
            least: 110
            options: [["curved", "Curved"], ["straight", "Straight"]].map(o => ({
                        value: o[0],
                        label: o[1]
                    }))
            drawing: ArmThumb {
                curved: parent?.option.value === "curved"
            }
        }
    }
    Group {
        title: "Speed"
        note: "Only how fast the record turns, not the music"
        Chips {
            path: "turntable.rpm"
            options: [33, 45, 78].map(n => ({
                        value: n,
                        label: n + " rpm"
                    }))
        }
    }
    Group {
        title: "Touch"
        Toggle {
            path: "turntable.click"
            label: "Click the record to play or pause"
        }
        Toggle {
            path: "turntable.remote"
            label: "Buttons and dials open the player"
            note: "Play, pause and skip on a small panel that goes away by itself"
        }
        Toggle {
            path: "turntable.needle"
            label: "The music waits for the needle"
            note: "It stops when the arm lifts and starts when the needle lands. Only for what you click in the room"
        }
    }
}
