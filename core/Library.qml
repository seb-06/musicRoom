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
    property var sorted: []
    property bool settled: false
    property var pictures: []
    property var picks: []
    property real scanned: 0
    property bool scanning: false

    readonly property var before: keeper ? sorted : playing === "" ? recent : recent.slice(1)
    readonly property var previous: before.slice(0, 2)
    readonly property var crate: settings.crate === "folder" ? picks : settings.crate === "history" ? before.slice(settings.sleeves === "history" ? 2 : 0).slice(0, 8) : []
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
        store.restart();
        if (folder === "" || song === "" || shuffle === "never")
            return;
        if (Date.now() - scanned > 300000)
            scan();
        else
            deal();
    }
    onPlayingChanged: store.restart()

    Timer {
        id: store
        interval: root.keeper ? (root.settled ? 1200 : 50) : 2400
        onTriggered: {
            if (root.keeper && root.song === "")
                return;
            root.settled = true;
            history.running = false;
            history.current = root.playing.startsWith("file://");
            history.command = root.keeper && history.current ? [root.script, "remember", decodeURIComponent(root.playing.slice(7)), String(root.keep)] : [root.script, "recent", String(root.keep)];
            history.running = true;
        }
    }

    Process {
        id: history
        property bool current: false
        command: [root.script, "recent", String(root.keep)]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const list = root.lines(text);
                if (list.length > 0)
                    root.recent = list;
                if (root.settled)
                    root.sorted = history.current && list.length > 0 ? list.slice(1) : root.recent;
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
