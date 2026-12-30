pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../core" as Core
import "../core/weather.js" as Weather
import "../scene/palette.js" as Palette

Singleton {
    id: root

    readonly property alias store: store
    readonly property alias library: library
    readonly property var values: store.values
    readonly property bool ready: store.loaded
    property bool keys: false

    function value(path) {
        const [section, key] = path.split(".");
        return values?.[section]?.[key];
    }

    function put(path, to) {
        look(path);
        telly = path === "behaviour.videos" && to;
        store.set(path, to);
    }

    function locked(path) {
        return store.locked.includes(path);
    }

    function plain(path) {
        return store.schema[path]?.default;
    }

    // where the preview looks: centre and size in the room
    readonly property var spots: ({
            all: [960, 540, 1920, 1080],
            window: [960, 330, 1500, 640],
            lamps: [800, 250, 1300, 480],
            right: [1500, 770, 820, 500],
            left: [430, 850, 820, 460],
            table: [960, 760, 1920, 620],
            sleeves: [720, 520, 900, 560],
            turntable: [1140, 790, 900, 480],
            corner: [470, 500, 940, 720],
            telly: [1080, 560, 1280, 960],
            words: [1330, 330, 760, 520]
        })
    property string spot: "all"
    property bool telly: false

    function look(path) {
        telly = false;
        const beside = value("desk.place") === "left" ? "left" : "right";
        const at = {
            "room": "window",
            "room.lamps": "lamps",
            "desk": beside,
            "desk.place": "table",
            "desk.corner": "corner",
            "desk.mug": "right",
            "desk.books": "right",
            "desk.crate": "left",
            "covers": "sleeves",
            "covers.albums": spot,
            "covers.crate": "left",
            "covers.folder": "left",
            "covers.shuffle": "left",
            "turntable": "turntable",
            "behaviour.videos": "telly",
            "text": "words"
        };
        spot = at[path] ?? at[path.split(".")[0]] ?? "all";
    }

    Core.Settings {
        id: store
    }
    Core.Library {
        id: library
        keeper: false
        settings: root.values?.covers ?? ({
                sleeves: "none",
                crate: "plain",
                folder: "",
                shuffle: "song"
            })
        song: root.sleeved ? root.news.title : ""
        playing: root.sleeved ? root.art : ""
        album: root.record
    }
    readonly property alias moods: moods
    Core.Moods {
        id: moods
        urls: (root.sleeved ? [root.art] : []).concat(library.previous, library.crate)
        names: library.names
        pins: root.pins
    }
    readonly property var pins: value("covers.albums") ?? ({})
    readonly property string view: value("room.view") !== "album" ? value("room.view") ?? "lake" : moods.looks[art]?.view ?? "lake"

    function pin(field, to) {
        const all = Object.assign({}, pins), own = Object.assign({}, all[record]);
        if (to === "album")
            delete own[field];
        else
            own[field] = to;
        delete all[record];
        if (Object.keys(own).length > 0)
            all[record] = own;
        put("covers.albums", all);
    }

    // what is playing -------------------------------------------------------
    property var news: ({})
    property bool running: true
    readonly property string tool: decodeURIComponent(Qt.resolvedUrl("../bin/musicroom").toString().replace("file://", ""))
    readonly property bool alone: (news.host ?? (login === "" ? "" : "alone")) === "alone"
    // "on" or "off", only the program that brings everything along knows this
    property string login: ""
    function atLogin(on) {
        entry.command = [tool, "autostart", on ? "on" : "off"];
        entry.running = true;
    }
    Process {
        id: entry
        command: [root.tool, "autostart", "status"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root.login = text.trim()
        }
    }
    Process {
        id: knock
        command: [root.tool, "status"]
        running: true
        onExited: code => root.running = code === 0
    }
    function enable() {
        Quickshell.execDetached([root.tool, "start"]);
        again.start();
    }
    Timer {
        id: again
        interval: 2500
        onTriggered: knock.running = true
    }
    readonly property bool music: (news.title ?? "") !== ""
    readonly property bool video: news.video ?? false
    readonly property bool sleeved: music && !video
    readonly property string art: news.art ?? ""
    readonly property string record: news.record ?? ""
    FileView {
        id: bulletin
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/musicroom.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.news = root.parse(text())
    }

    property date now: new Date()
    Timer {
        interval: 20000
        repeat: true
        running: true
        onTriggered: root.now = new Date()
    }
    readonly property var weather: values ? Weather.outside(values.room, news.local ?? null, now) : ({})

    function parse(text) {
        try {
            return JSON.parse(text);
        } catch (e) {
            return {};
        }
    }

    readonly property var roomColors: ((values?.colour.source === "system" || video || telly ? news.theme : news.colors) ?? []).map(c => Qt.color(c))
    readonly property var palette: Palette.build(roomColors, values?.colour.strength ?? 1)
    readonly property var tones: {
        const all = {};
        for (const [letter, name] of [["a", "ambient"], ["g", "glow"], ["w", "wood"]])
            palette[name].forEach((c, i) => all[letter + i] = c);
        return all;
    }

    // look ------------------------------------------------------------------
    property var scheme: ({})
    FileView {
        path: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/dms/dms-colors.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const all = root.parse(text());
            root.scheme = all.colors?.[(all.mode ?? "dark").toLowerCase()] ?? all.colors?.dark ?? {};
        }
    }

    function light(c) {
        const f = v => v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
        return 0.2126 * f(c.r) + 0.7152 * f(c.g) + 0.0722 * f(c.b);
    }
    function readable(back, wish) {
        const contrast = c => {
            const a = light(c) + 0.05, b = light(back) + 0.05;
            return Math.max(a, b) / Math.min(a, b);
        };
        return contrast(wish) >= 4.5 ? wish : [wish, ink, bare].sort((a, b) => contrast(b) - contrast(a))[0];
    }
    function tone(name, usual) {
        return Qt.color(scheme[name] ?? usual);
    }

    component Shade: ColorAnimation {
        duration: 500
        easing.type: Easing.InOutQuad
    }
    readonly property color bare: tone("surface", "#121318")
    readonly property color ink: tone("on_surface", "#e3e1e9")
    readonly property color dim: tone("on_surface_variant", "#c6c5d0")
    readonly property color line: Qt.tint(tone("surface_container", "#1e1f25"), Qt.alpha(ink, 0.24))
    property color back: bare
    property color card: tone("surface_container", "#1e1f25")
    property color raised: Qt.tint(tone("surface_container", "#1e1f25"), Qt.alpha(ink, 0.085))
    property color accent: tone("primary", "#b9c3ff")
    property color soft: tone("secondary_container", "#434659")
    readonly property color accentInk: readable(tone("primary", "#b9c3ff"), tone("on_primary", "#212c61"))
    readonly property color softInk: readable(tone("secondary_container", "#434659"), tone("on_secondary_container", "#dfe1f9"))
    readonly property color alarm: tone("error_container", "#93000a")
    readonly property color alarmInk: readable(alarm, tone("on_error_container", "#ffdad6"))
    Behavior on back {
        Shade {}
    }
    Behavior on card {
        Shade {}
    }
    Behavior on raised {
        Shade {}
    }
    Behavior on accent {
        Shade {}
    }
    Behavior on soft {
        Shade {}
    }
    readonly property string family: "Inter Display"
}
