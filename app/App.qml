import QtQuick
import Quickshell

FocusScope {
    id: root

    property string current: "room"
    property var visited: ["room"]
    readonly property bool tight: width < 900
    readonly property bool wide: width >= 1560 && width > height * 1.25
    readonly property var sections: [
        {
            key: "room",
            label: "Room",
            icon: "room",
            page: "RoomPage.qml"
        },
        {
            key: "desk",
            label: "Pets and table",
            icon: "desk",
            page: "DeskPage.qml"
        },
        {
            key: "covers",
            label: "Covers",
            icon: "covers",
            page: "CoversPage.qml"
        },
        {
            key: "turntable",
            label: "Turntable",
            icon: "turntable",
            page: "TurntablePage.qml"
        },
        {
            key: "text",
            label: "Lyrics",
            icon: "text",
            page: "LyricsPage.qml"
        },
        {
            key: "colour",
            label: "Colours",
            icon: "colour",
            page: "ColourPage.qml"
        },
        {
            key: "behaviour",
            label: "Behaviour",
            icon: "behaviour",
            page: "BehaviourPage.qml"
        }
    ]

    function open(key) {
        if (!sections.some(s => s.key === key))
            return;
        if (!visited.includes(key))
            visited = visited.concat([key]);
        current = key;
        Hub.look(key);
    }

    focus: true
    Component.onCompleted: Hub.look(current)
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab)
            Hub.keys = true;
        const n = event.key - Qt.Key_1;
        if (event.modifiers & Qt.ControlModifier && n >= 0 && n < sections.length) {
            open(sections[n].key);
            event.accepted = true;
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Hub.back
    }

    Side {
        id: side
        width: root.tight ? 72 : 218
        height: parent.height
        sections: root.sections
        current: root.current
        tight: root.tight
        onPick: key => root.open(key)
    }

    Item {
        id: stage
        x: side.width + 6
        y: 14
        width: parent.width - x - 14
        height: parent.height - y

        Preview {
            id: preview
            x: root.wide ? parent.width - width : 0
            width: root.wide ? Math.min(parent.width - 700, height * 16 / 9) : parent.width
            height: root.wide ? parent.height - 14 : Math.max(180, Math.min(width * 9 / 16, parent.height * 0.40))
        }

        Item {
            id: body
            y: root.wide ? 0 : preview.height + 16
            width: root.wide ? preview.x - 18 : parent.width
            height: parent.height - y

            Column {
                id: notices
                width: parent.width - 14
                spacing: 10
                Notice {
                    width: parent.width
                    visible: !Hub.running
                    title: "Music Room is not running"
                    readonly property bool barred: Quickshell.env("MUSICROOM_BARRED") === "yes"
                    text: barred ? "This desktop does not let programs draw the wallpaper. GNOME is one of them. It works on Hyprland, KDE Plasma, Sway and niri." : "You can change everything here, but the wallpaper only appears once it runs."
                    button: barred ? "" : "Turn it on"
                    onAct: Hub.enable()
                }
                Notice {
                    width: parent.width
                    visible: Hub.store.error !== ""
                    alarm: true
                    title: "There is a mistake in settings.lua, so nothing is saved right now"
                    text: Hub.store.error.replace(Hub.store.file, "settings.lua")
                    button: "Open the file"
                    onAct: Quickshell.execDetached(["xdg-open", Hub.store.file])
                }
                Notice {
                    width: parent.width
                    visible: Hub.store.error === "" && Hub.store.problems.length > 0
                    title: "Some values in settings.lua do not fit, the usual ones are used instead"
                    text: Hub.store.problems.join("\n")
                    button: "Open the file"
                    onAct: Quickshell.execDetached(["xdg-open", Hub.store.file])
                }
            }

            Repeater {
                model: root.sections
                Loader {
                    id: slot
                    required property var modelData
                    readonly property bool here: root.current === modelData.key
                    y: notices.height > 0 ? notices.height + 16 : 0
                    width: body.width
                    height: body.height - y
                    active: Hub.ready && root.visited.includes(modelData.key)
                    source: Qt.resolvedUrl(modelData.page)
                    visible: opacity > 0
                    enabled: here
                    opacity: here ? 1 : 0
                    Behavior on opacity {
                        NumberAnimation {
                            duration: slot.here ? 220 : 0
                        }
                    }
                }
            }
        }
    }
}
