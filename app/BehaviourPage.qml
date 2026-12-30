import QtQuick
import Quickshell
import Quickshell.Services.Mpris

Page {
    id: root

    readonly property var screens: Hub.value("behaviour.monitors") ?? []
    readonly property var ignored: Hub.value("behaviour.ignore") ?? []
    readonly property var players: Array.from(new Set(Mpris.players.values.map(p => p.identity).filter(n => n && !root.ignored.some(i => n.toLowerCase().includes(i.toLowerCase())))))
    property bool sure: false

    function ignore(name) {
        const clean = name.trim();
        if (clean !== "" && !ignored.some(i => i.toLowerCase() === clean.toLowerCase()))
            Hub.put("behaviour.ignore", Array.from(ignored).concat([clean]));
    }

    function screen(name) {
        const now = Array.from(screens);
        const next = now.includes(name) ? now.filter(n => n !== name) : now.concat([name]);
        Hub.put("behaviour.monitors", next.length === Quickshell.screens.length ? [] : next);
    }

    section: "behaviour"
    title: "Behaviour"
    note: "When the room appears and how much it may do"

    Group {
        title: "Coming and going"
        Toggle {
            visible: Hub.login !== "" && Hub.alone
            label: "Start when you log in"
            on: Hub.login === "on"
            onFlipped: to => Hub.atLogin(to)
        }
        Slide {
            path: "behaviour.linger"
            label: "After you pause, the room stays"
            steps: [0, 10, 30, 60, 120, 300, 600, 1200, 1800, 3600, 7200, 14400, 86400]
            show: v => {
                if (v >= 86400)
                    return "until you close the player";
                const round = (n, unit) => "for " + Number(n.toFixed(1)) + " " + unit;
                return v === 0 ? "not at all" : v < 60 ? round(v, "s") : v < 3600 ? round(v / 60, "min") : round(v / 3600, "h");
            }
        }
    }
    Group {
        title: "Videos"
        Toggle {
            path: "behaviour.videos"
            label: "Watch them on a small television"
            note: "It takes the place of the turntable while a browser or video player runs something that is not an album. The room then wears your desktop colours. Clips under a minute are left out."
        }
    }
    Group {
        title: "Movement"
        Chips {
            path: "behaviour.fps"
            label: "Frames per second"
            note: "Fewer frames need less power"
            options: [15, 24, 30, 60].map(n => ({
                        value: n,
                        label: String(n)
                    }))
        }
        Toggle {
            path: "behaviour.freeze"
            label: "Stand still behind windows"
            note: "A " + (Qt.platform.os === "osx" ? "desktop mostly covered by windows" : "tiled window in front") + " hides the lyrics and turns the room into a still picture until the next song"
        }
        Chips {
            path: "behaviour.battery"
            label: "On battery"
            note: "Calm means 12 frames per second and a slightly softer picture"
            options: [["calm", "Calm"], ["still", "Stand still"], ["full", "As usual"]].map(o => ({
                        value: o[0],
                        label: o[1]
                    }))
        }
    }
    Group {
        title: "Screens"
        Lock {
            visible: Hub.locked("behaviour.monitors")
        }
        Flow {
            width: parent.width
            spacing: 8
            Chip {
                label: "All"
                chosen: root.screens.length === 0
                usable: !Hub.locked("behaviour.monitors")
                onAct: Hub.put("behaviour.monitors", [])
            }
            Repeater {
                model: Quickshell.screens
                Chip {
                    required property var modelData
                    label: modelData.name + (modelData.model ? "  " + modelData.model : "")
                    chosen: root.screens.includes(modelData.name)
                    usable: !Hub.locked("behaviour.monitors")
                    onAct: root.screen(modelData.name)
                }
            }
        }
    }
    Group {
        title: "Players to ignore"
        note: "The room stays away while one of these plays"
        Lock {
            visible: Hub.locked("behaviour.ignore")
        }
        Flow {
            width: parent.width
            spacing: 8
            visible: root.ignored.length > 0
            Repeater {
                model: root.ignored
                Chip {
                    required property string modelData
                    label: modelData
                    icon: "close"
                    usable: !Hub.locked("behaviour.ignore")
                    onAct: Hub.put("behaviour.ignore", Array.from(root.ignored).filter(n => n !== modelData))
                }
            }
        }
        Field {
            id: name
            width: parent.width
            icon: "plus"
            hint: "Name of a player, then Enter"
            enabled: !Hub.locked("behaviour.ignore")
            onDone: {
                root.ignore(text);
                text = "";
            }
        }
        Flow {
            width: parent.width
            spacing: 8
            visible: root.players.length > 0
            Label {
                height: 36
                verticalAlignment: Text.AlignVCenter
                text: "Open now:"
                font.pixelSize: 13
                color: Hub.dim
            }
            Repeater {
                model: root.players
                Chip {
                    required property string modelData
                    label: modelData
                    icon: "plus"
                    usable: !Hub.locked("behaviour.ignore")
                    onAct: root.ignore(modelData)
                }
            }
        }
    }
    Group {
        title: "Settings file"
        note: "Everything here is saved in " + Hub.store.file.replace(Quickshell.env("HOME"), "~") + ". You can edit it by hand, your comments and code stay."
        span: 2
        Flow {
            width: parent.width
            spacing: 10
            Action {
                icon: "file"
                label: "Open the file"
                onAct: Quickshell.execDetached(["xdg-open", Hub.store.file])
            }
            Action {
                quiet: !root.sure
                strong: root.sure
                icon: "undo"
                label: root.sure ? "Yes, reset everything" : "Reset everything"
                onAct: {
                    if (root.sure)
                        Hub.store.reset();
                    root.sure = !root.sure;
                    calm.restart();
                }
            }
        }
        Timer {
            id: calm
            interval: 4000
            onTriggered: root.sure = false
        }
    }
}
