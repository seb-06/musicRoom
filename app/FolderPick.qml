import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Widgets

Column {
    id: root

    property string path
    readonly property bool fixed: Hub.locked(path)
    readonly property string value: Hub.value(path) ?? ""
    readonly property string home: Quickshell.env("HOME")
    readonly property var picks: Hub.library.crate

    function use(folder) {
        const clean = folder.trim().replace(/(.)\/+$/, "$1");
        if (clean !== "")
            Hub.put(path, clean.startsWith(home + "/") ? "~" + clean.slice(home.length) : clean);
    }

    width: parent?.width ?? 0
    spacing: 14

    Process {
        id: chooser
        command: ["sh", "-c", 'title="Pictures for the record box"; if command -v osascript >/dev/null; then exec osascript -e "on run a" -e "POSIX path of (choose folder with prompt (item 1 of a) default location POSIX file (item 2 of a))" -e "end run" "$title" "$1"; elif command -v kdialog >/dev/null; then exec kdialog --title "$title" --getexistingdirectory "$1"; else exec zenity --file-selection --directory --title "$title" --filename "$1/"; fi', "sh", root.value === "" ? root.home : root.value.replace(/^~(?=\/|$)/, root.home)]
        stdout: StdioCollector {
            onStreamFinished: root.use(text)
        }
    }
    Process {
        id: sort
        property string dropped
        command: ["sh", "-c", 'if [ -d "$1" ]; then printf "%s" "$1"; else dirname -- "$1"; fi', "sh", dropped]
        stdout: StdioCollector {
            onStreamFinished: root.use(text)
        }
    }

    Lock {
        visible: root.fixed
    }
    Rectangle {
        width: parent.width
        height: 62
        radius: 18
        color: drop.containsDrag ? Hub.soft : Hub.raised
        border.width: drop.containsDrag ? 2 : 0
        border.color: Hub.accent
        opacity: root.fixed ? 0.5 : 1

        Icon {
            id: mark
            x: 18
            anchors.verticalCenter: parent.verticalCenter
            name: "folder"
            color: Hub.accent
        }
        Column {
            anchors.left: mark.right
            anchors.leftMargin: 14
            anchors.right: choose.left
            anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1
            Label {
                width: parent.width
                text: drop.containsDrag ? "Drop it here" : root.value || "No folder yet"
                font.weight: Font.Medium
                elide: Text.ElideMiddle
                wrapMode: Text.NoWrap
            }
            Label {
                readonly property int count: Hub.library.pictures.length
                width: parent.width
                text: root.value === "" ? "Choose one, or drop a folder here" : Hub.library.scanning ? "Looking for pictures" : count === 0 ? "No pictures in there" : count === 1 ? "1 picture" : count + " pictures, folders inside included"
                font.pixelSize: 13
                color: root.value !== "" && !Hub.library.scanning && count === 0 ? Hub.accent : Hub.dim
                elide: Text.ElideRight
                wrapMode: Text.NoWrap
            }
        }
        Action {
            id: choose
            anchors.right: parent.right
            anchors.rightMargin: 13
            anchors.verticalCenter: parent.verticalCenter
            label: root.value === "" ? "Choose folder" : "Change"
            strong: root.value === ""
            usable: !root.fixed && !chooser.running
            onAct: chooser.running = true
        }
        DropArea {
            id: drop
            anchors.fill: parent
            enabled: !root.fixed
            keys: ["text/uri-list"]
            onDropped: event => {
                if (event.urls.length === 0)
                    return;
                sort.dropped = decodeURIComponent(event.urls[0].toString().replace("file://", ""));
                sort.running = true;
            }
        }
    }
    Row {
        spacing: 10
        visible: root.picks.length > 0
        Repeater {
            model: root.picks
            ClippingRectangle {
                id: card
                required property string modelData
                width: Math.min(88, (root.width - 70) / 8)
                height: width
                radius: 12
                color: Hub.raised
                Image {
                    anchors.fill: parent
                    source: card.modelData
                    sourceSize: Qt.size(200, 200)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
            }
        }
    }
}
