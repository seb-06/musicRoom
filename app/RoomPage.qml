import QtQuick

Page {
    id: root

    readonly property var views: [["lake", "Lake"], ["city", "City"], ["coast", "Coast"], ["japan", "Japan"], ["hills", "Hills"], ["desert", "Desert"]]
    readonly property string frame: "window-" + Hub.value("room.window")
    readonly property string sky: {
        const code = Hub.news.local?.code;
        if (code === undefined || code === null)
            return !Hub.alone ? "DMS has no weather for your place yet, so it stays mild outside" : (Hub.value("room.place") ?? "") === "" ? "Enter your town for the weather outside" : "No weather for this place yet, so it stays mild outside";
        const word = code <= 1 ? "clear" : code === 2 ? "a few clouds" : code === 3 ? "overcast" : code <= 48 ? "fog" : code <= 57 ? "drizzle" : code <= 67 || (code >= 80 && code <= 82) ? "rain" : code <= 86 ? "snow" : "a thunderstorm";
        return (Hub.news.local?.place || "Where you are") + ": " + word;
    }

    section: "room"
    title: "Room"
    note: "What the window shows and how the room is lit"

    Group {
        title: "View"
        span: 2
        Tiles {
            path: "room.view"
            least: 112
            options: root.views.concat([["album", "Album decides"]]).map(o => ({
                        value: o[0],
                        label: o[1]
                    }))
            drawing: Item {
                id: look
                readonly property string which: parent?.option.value ?? ""
                Repeater {
                    model: look.which === "album" ? ["lake", "city", "japan"] : [look.which]
                    Thumb {
                        required property string modelData
                        required property int index
                        readonly property int parts: look.which === "album" ? 3 : 1
                        x: index * (look.width + 3) / parts
                        width: (look.width + 3) / parts - 3
                        height: look.height
                        sheets: ["view-" + modelData]
                        area: parts > 1 ? Qt.rect([1350, 1050, 1000][index], 0, 300, 640) : Qt.rect(960, 0, 928, 640)
                        night: Hub.weather.night ?? 0.5
                    }
                }
            }
        }
        Own {
            field: "view"
            options: root.views
            visible: Hub.value("room.view") === "album"
        }
    }
    Group {
        title: "Window"
        Tiles {
            path: "room.window"
            least: 96
            options: [["cabin", "Cabin"], ["steel", "Steel"], ["panorama", "Panorama"]].map(o => ({
                        value: o[0],
                        label: o[1],
                        sheets: ["view-" + Hub.view, "window-" + o[0]],
                        area: Qt.rect(440, 0, 930, 641)
                    }))
        }
    }
    Group {
        title: "Lights"
        Tiles {
            path: "room.lamps"
            least: 96
            options: [["globes", "Globes"], ["string", "String lights"], ["none", "None"]].map(o => ({
                        value: o[0],
                        label: o[1],
                        sheets: ["view-" + Hub.view, root.frame].concat(o[0] === "none" ? [] : ["lamps-" + o[0]]),
                        area: Qt.rect(330, 0, 620, 427)
                    }))
        }
    }
    Group {
        title: "Weather"
        note: root.sky
        Chips {
            path: "room.weather"
            options: [["local", "Like outside"], ["clear", "Clear"], ["cloudy", "Some clouds"], ["overcast", "Overcast"], ["fog", "Fog"], ["drizzle", "Drizzle"], ["rain", "Rain"], ["storm", "Thunderstorm"], ["snow", "Snow"]].map(o => ({
                        value: o[0],
                        label: o[1]
                    }))
        }
        Field {
            id: town
            width: Math.min(parent.width, 320)
            visible: Hub.alone
            enabled: !Hub.locked("room.place")
            hint: "Your town, such as Berlin"
            readonly property string saved: Hub.value("room.place") ?? ""
            onSavedChanged: if (!busy)
                text = saved
            Component.onCompleted: text = saved
            onDone: Hub.put("room.place", text.trim())
            onAway: text = saved
            onBusyChanged: if (!busy)
                done()
        }
    }
    Group {
        title: "Time of day"
        note: "Like outside follows sunrise and sunset, with the real phase of the moon"
        Chips {
            path: "room.time"
            options: [["local", "Like outside"], ["day", "Day"], ["dusk", "Dusk"], ["night", "Night"]].map(o => ({
                        value: o[0],
                        label: o[1]
                    }))
        }
    }
}
