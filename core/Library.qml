import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    property var settings
    property string song: ""
    property string playing: ""
    property bool keeper: true

    readonly property int keep: 24
    property var recent: []
    property var pictures: []
    property var picks: []
    property real scanned: 0
    property bool scanning: false

    readonly property var before: playing === "" ? recent : recent.slice(1)
    readonly property var previous: before.slice(0, 2)
    readonly property var crate: settings.crate === "folder" ? picks : settings.crate === "history" ? before.slice(2, 10) : []
    readonly property string folder: settings.crate === "folder" ? settings.folder : ""
    readonly property string shuffle: settings.shuffle
    readonly property string script: decodeURIComponent(Qt.resolvedUrl("covers.sh").toString().replace("file://", ""))

    function lines(text) {
        return text.split("\n").filter(l => l !== "").map(l => "file://" + l.split("/").map(encodeURIComponent).join("/"));
    }

    function deal() {
        if (shuffle === "never") {
            picks = pictures.slice(0, 8);
            return;
        }
        const from = pictures.slice(), out = [];
        while (out.length < 8 && from.length > 0)
            out.push(from.splice(Math.floor(Math.random() * from.length), 1)[0]);
        picks = out;
    }

    function scan() {
        finder.running = false;
        if (folder === "") {
            pictures = [];
            picks = [];
            return;
        }
        scanning = true;
        finder.command = [script, "folder", folder.replace(/^~(?=\/|$)/, Quickshell.env("HOME"))];
        finder.running = true;
    }

    onFolderChanged: scan()
    onShuffleChanged: deal()
    onSongChanged: {
        if (folder === "" || song === "" || shuffle === "never")
            return;
        if (Date.now() - scanned > 300000)
            scan();
        else
            deal();
    }
    onPlayingChanged: if (playing !== "")
        store.restart()

    Timer {
        id: store
        interval: root.keeper ? 1200 : 2400
        onTriggered: {
            if (!root.playing.startsWith("file://"))
                return;
            history.running = false;
            history.command = root.keeper ? [root.script, "remember", decodeURIComponent(root.playing.slice(7)), String(root.keep)] : [root.script, "recent", String(root.keep)];
            history.running = true;
        }
    }

    Process {
        id: history
        command: [root.script, "recent", String(root.keep)]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const list = root.lines(text);
                if (list.length > 0)
                    root.recent = list;
            }
        }
    }

    Process {
        id: finder
        stdout: StdioCollector {
            onStreamFinished: {
                root.pictures = root.lines(text);
                root.scanned = Date.now();
                root.scanning = false;
                root.deal();
            }
        }
    }
}
