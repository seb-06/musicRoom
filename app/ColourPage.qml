import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import "../core/hue.js" as Lamps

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
            note: Hub.alone ? "Only together with DankMaterialShell" : root.cover ? "While music plays, DMS makes its theme from the cover. Afterwards your own colours come back." : "Only when the colours come from the album cover"
            usable: root.cover && !Hub.alone
        }
    }
    Group {
        id: hue
        title: "Philips Hue"
        span: 2

        readonly property bool on: Hub.value("colour.hue") ?? false
        readonly property bool fixed: Hub.locked("colour.rooms")
        readonly property var chosen: Hub.value("colour.rooms") ?? []
        readonly property int following: Hub.news.showing ? Hub.news.lamps ?? 0 : 0
        property var found: []
        property string state: ""

        function choose(name) {
            const now = Array.from(chosen);
            Hub.put("colour.rooms", now.includes(name) ? now.filter(n => n !== name) : now.concat([name]));
        }

        Process {
            id: ask
            property string answer: ""
            command: [decodeURIComponent(Qt.resolvedUrl("../core/hue.sh").toString().replace("file://", "")), "lamps"]
            running: hue.on
            stdout: StdioCollector {
                onStreamFinished: ask.answer = text
            }
            onExited: code => {
                hue.state = ["found", "", "", "missing", "unpaired"][code] || "silent";
                try {
                    hue.found = code === 0 ? Lamps.rooms(Lamps.read(answer)) : [];
                } catch (e) {
                    hue.state = "silent";
                }
            }
        }

        Toggle {
            path: "colour.hue"
            label: "Let your lamps join in"
            note: "While music plays, the lamps in your chosen rooms take on the colours of the cover. Only lamps that are switched on and can show colours, and their brightness stays as it is. Afterwards each one gets its own light back, and a lamp you change yourself in between is left alone."
        }
        Lock {
            visible: hue.on && hue.fixed
        }
        Flow {
            width: parent.width
            spacing: 8
            visible: hue.on && (hue.found.length > 0 || hue.chosen.length > 0)
            Repeater {
                model: hue.found.concat(Array.from(hue.chosen).filter(n => !hue.found.some(r => r.name === n)).map(n => ({
                                name: n,
                                lamps: 0
                            })))
                Chip {
                    required property var modelData
                    label: modelData.name + (modelData.lamps > 0 ? "  " + modelData.lamps : "")
                    chosen: hue.chosen.includes(modelData.name)
                    usable: !hue.fixed
                    onAct: hue.choose(modelData.name)
                }
            }
        }
        Row {
            visible: hue.on
            width: parent.width
            spacing: 14
            Label {
                width: Math.min(implicitWidth, parent.width - (retry.visible ? retry.width + 14 : 0))
                anchors.verticalCenter: parent.verticalCenter
                font.pixelSize: 13
                color: Hub.dim
                text: ask.running ? "Looking for your lamps" : ({
                        missing: "Music Room talks to the bridge through openhue, which is not installed",
                        unpaired: "openhue does not know your bridge yet. Run \"openhue setup\" in a terminal and press the button on the bridge.",
                        silent: "The bridge does not answer",
                        found: hue.found.length === 0 ? "No lamps that can show colours" : hue.chosen.length === 0 ? "Choose the rooms, until then nothing happens" : hue.following > 0 ? hue.following + (hue.following === 1 ? " lamp is" : " lamps are") + " following the music" : ""
                    })[hue.state] ?? ""
            }
            Action {
                id: retry
                visible: !ask.running && ["missing", "unpaired", "silent"].includes(hue.state)
                anchors.verticalCenter: parent.verticalCenter
                quiet: true
                icon: hue.state === "missing" ? "file" : "undo"
                label: hue.state === "missing" ? "How to get it" : "Try again"
                onAct: hue.state === "missing" ? Quickshell.execDetached(["xdg-open", "https://www.openhue.io/cli/openhue-cli"]) : ask.running = true
            }
        }
    }
}
