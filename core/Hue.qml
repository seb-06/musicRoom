import QtQuick
import Quickshell
import Quickshell.Io
import "hue.js" as Lamps

Item {
    id: root

    property bool active: false
    property var rooms: []
    property var colours: []
    readonly property string wish: active && rooms.length > 0 && colours.length > 0 ? JSON.stringify([rooms, colours.map(String)]) : ""

    property var notes: ({})
    readonly property int following: Object.keys(notes).filter(id => notes[id].set).length
    property string problem: ""
    property bool loaded: false
    property var done: null
    property int tries: 0
    readonly property string script: decodeURIComponent(Qt.resolvedUrl("hue.sh").toString().replace("file://", ""))

    onWishChanged: {
        tries = 0;
        again.stop();
        soon.restart();
    }

    function go() {
        if (!loaded || reader.running || writer.running || wish === done)
            return;
        if (wish === "" && Object.keys(notes).length === 0) {
            done = "";
            return;
        }
        reader.wish = wish;
        reader.running = true;
    }

    function note(all) {
        notes = all;
        store.setText(JSON.stringify(all));
    }

    function plan(wish, answer) {
        const lamps = Lamps.read(answer);
        if (wish === "")
            return Lamps.undress(lamps, notes);
        const [rooms, colours] = JSON.parse(wish);
        return Lamps.dress(lamps, rooms, colours.map(c => Qt.color(c)), notes);
    }

    Timer {
        id: soon
        interval: root.wish !== "" ? 2400 : root.done === null ? 8000 : 400
        onTriggered: root.go()
    }
    Timer {
        id: again
        // lamps that are off, or a bridge that is away, get another try
        interval: root.wish === "" && (root.problem === "" || root.tries >= 4) ? 300000 : 30000
        onTriggered: {
            root.done = null;
            root.go();
        }
    }

    Process {
        id: reader
        property string wish: ""
        property string answer: ""
        property var later: ({})
        command: [root.script, "lamps"]
        stdout: StdioCollector {
            onStreamFinished: reader.answer = text
        }
        onExited: code => {
            let next;
            try {
                if (code !== 0)
                    throw code;
                next = root.plan(wish, answer);
            } catch (e) {
                root.problem = e === 3 ? "missing" : e === 4 ? "unpaired" : "silent";
                if (root.problem === "silent" && (++root.tries < 4 || wish === ""))
                    again.restart();
                return;
            }
            root.problem = "";
            root.done = wish;
            // noted first, so that a restart in between does not take these colours for their own
            root.note(next.notes);
            later = next.later;
            writer.command = [root.script, "set"].concat(next.orders);
            writer.running = true;
        }
    }
    Process {
        id: writer
        onExited: code => {
            if (code === 0) {
                root.tries = 0;
                root.note(reader.later);
                if (root.done === "" && Object.keys(root.notes).length > 0)
                    again.restart();
            } else {
                root.problem = "silent";
                if (++root.tries < 4 || root.done === "")
                    again.restart();
            }
            root.go();
        }
    }

    FileView {
        id: store
        path: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/musicroom/lamps.json"
        printErrors: false
        onLoaded: {
            try {
                root.notes = JSON.parse(text());
            } catch (e) {}
            root.loaded = true;
            soon.restart();
        }
        onLoadFailed: {
            root.loaded = true;
            soon.restart();
        }
    }
}
