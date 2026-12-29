import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    readonly property string file: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/musicroom/settings.lua"
    readonly property string tool: decodeURIComponent(Qt.resolvedUrl("../config/settings.lua").toString().replace("file://", ""))

    property var values: null
    property var schema: ({})
    property var locked: []
    property var problems: []
    property string error: ""
    readonly property bool loaded: values !== null
    signal saved

    property var pending: ({})
    property bool resetting: false
    readonly property bool waiting: Object.keys(pending).length > 0 || resetting

    function get(path) {
        const [section, key] = path.split(".");
        return values[section][key];
    }

    function place(path, value) {
        const [section, key] = path.split(".");
        values = Object.assign({}, values, {
            [section]: Object.assign({}, values[section], {
                [key]: value
            })
        });
    }

    function set(path, value) {
        if (!loaded || locked.includes(path))
            return;
        const now = JSON.stringify(value);
        if (JSON.stringify(get(path)) === now)
            return;
        place(path, value);
        pending = Object.assign({}, pending, {
            [path]: now
        });
        later.restart();
    }

    function change(all) {
        for (const path in all)
            set(path, all[path]);
    }

    function reset() {
        pending = {};
        resetting = true;
        for (const path in schema)
            if (!locked.includes(path))
                place(path, schema[path].default);
        later.restart();
    }

    function flush() {
        if (!waiting || writer.running)
            return;
        writer.command = ["lua", tool, resetting ? "reset" : "set", file].concat(resetting ? [] : Object.keys(pending).map(p => p + "=" + pending[p]));
        resetting = false;
        pending = {};
        writer.running = true;
    }

    function take(text) {
        let out = null;
        try {
            out = JSON.parse(text);
        } catch (e) {
            error = text.trim() || "lua did not answer, is it installed?";
        }
        if (!out)
            return false;
        error = out.error ?? "";
        if (error !== "")
            return false;
        locked = out.locked;
        problems = out.problems;
        if (!waiting && JSON.stringify(out.values) !== JSON.stringify(values))
            values = out.values;
        return true;
    }

    Timer {
        id: later
        interval: 140
        onTriggered: root.flush()
    }

    Timer {
        id: settle
        interval: 60
        onTriggered: {
            if (root.waiting || writer.running)
                return;
            reader.running = false;
            reader.running = true;
        }
    }

    Process {
        command: ["lua", root.tool, "create", root.file]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                if (!root.take(text))
                    fallback.running = true;
                watcher.path = root.file;
            }
        }
    }

    Process {
        id: fallback
        command: ["lua", root.tool, "json", "/dev/null/none"]
        stdout: StdioCollector {
            onStreamFinished: {
                const error = root.error;
                root.take(text);
                root.error = error;
            }
        }
    }

    Process {
        command: ["lua", root.tool, "schema"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root.schema = JSON.parse(text || "{}")
        }
    }

    Process {
        id: reader
        command: ["lua", root.tool, "json", root.file]
        stdout: StdioCollector {
            onStreamFinished: if (text !== "")
                root.take(text)
        }
    }

    Process {
        id: writer
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.take(text))
                    root.saved();
                else
                    settle.restart();
            }
        }
        onExited: if (root.waiting)
            later.restart()
    }

    FileView {
        id: watcher
        watchChanges: true
        printErrors: false
        onFileChanged: {
            reload();
            settle.restart();
        }
    }
}
