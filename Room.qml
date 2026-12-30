import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import "core" as Core
import "core/kind.js" as Kind
import "core/timing.js" as Timing
import "core/weather.js" as Weather
import "scene" as Scene
import "scene/palette.js" as Palette

// everything but the desktop it runs on, that part is in hosts/
Item {
    id: root

    required property var host

    Core.Settings {
        id: store
    }
    readonly property var conf: store.values
    readonly property bool lyrics: conf?.text.lyrics ?? false
    readonly property bool recolor: conf !== null && conf.colour.system && conf.colour.source === "cover" && !video

    property bool suspended: false
    readonly property bool onBattery: power.item?.low ?? false
    readonly property string thrift: onBattery ? conf?.behaviour.battery ?? "calm" : "full"
    Loader {
        id: power
        source: "core/Power.qml"
    }
    readonly property var player: host.player
    property string kind: ""
    property bool video: false
    readonly property bool playing: kind !== "" && (player?.isPlaying ?? false)
    readonly property bool endless: (conf?.behaviour.linger ?? 0) >= 86400
    readonly property bool showing: (conf?.behaviour.enabled ?? false) && !suspended && kind !== "" && (playing || endless || lingerTimer.running)
    readonly property real length: host.length
    property real progress: 0
    readonly property string named: player?.trackAlbum ? [player.trackAlbumArtist || player.trackArtist, player.trackAlbum].filter(n => n).join(": ") : ""

    // the album keeps its name until the new cover is there
    property string record: ""
    onNamedChanged: rename.restart()
    Connections {
        target: root.host
        function onArtworkChanged() {
            root.record = root.named;
        }
    }
    Timer {
        id: rename
        interval: 400
        onTriggered: root.host.artLoading ? restart() : root.record = root.named
    }

    // music or video --------------------------------------------------------
    readonly property string sort: !conf || !player ? "" : Kind.of({
        name: (player.dbusName ?? "") + " " + (player.identity ?? ""),
        title: player.trackTitle ?? "",
        artist: player.trackArtist ?? "",
        album: player.trackAlbum ?? "",
        length: length,
        preview: host.preview
    }, conf.behaviour.videos, conf.behaviour.ignore)
    readonly property string heard: [player?.dbusName, player?.trackTitle].join("\n")
    property int seconds: 0
    onSortChanged: judge()
    onHeardChanged: seconds = 0
    readonly property bool going: player?.isPlaying ?? false
    onGoingChanged: if (going)
        judge()
    onEndlessChanged: judge()
    onKindChanged: if (kind !== "")
        video = kind === "video"

    Component.onCompleted: judge()

    function judge() {
        if (sort === "clip" && kind === "video") {
            advert.start();
            return;
        }
        advert.stop();
        if (!going && !endless && !lingerTimer.running)
            kind = "";
        else if (sort !== "video" || kind !== "" || seconds >= Kind.patience(length))
            kind = sort === "clip" ? "" : sort;
    }
    Timer {
        id: advert
        interval: 45000
        onTriggered: if (root.sort === "clip")
            root.kind = "";
    }
    Timer {
        interval: 1000
        repeat: true
        running: root.sort === "video" && root.kind === "" && root.going
        onTriggered: {
            root.seconds++;
            root.judge();
        }
    }

    onPlayingChanged: playing ? lingerTimer.stop() : lingerTimer.restart()
    Timer {
        id: lingerTimer
        interval: Math.max(50, (root.conf?.behaviour.linger ?? 600) * 1000)
        onTriggered: if (!root.going && !root.endless)
            root.kind = ""
    }

    Binding {
        target: root.host
        property: "showing"
        value: root.showing
    }
    Binding {
        target: root.host
        property: "wantsLyrics"
        value: root.showing && root.lyrics
    }
    Binding {
        target: root.host
        property: "wantsWeather"
        value: root.showing && root.conf !== null && (root.conf.room.weather === "local" || root.conf.room.time === "local")
    }
    Binding {
        target: root.host
        property: "recolor"
        value: root.recolor
    }
    Binding {
        target: root.host
        property: "place"
        value: root.conf?.room.place ?? ""
    }
    function readProgress() {
        progress = length > 0 ? Math.min(1, (player?.position ?? 0) / length) : 0;
    }
    Timer {
        interval: 1000
        repeat: true
        triggeredOnStart: true
        running: root.showing
        onTriggered: root.readProgress()
    }

    // asking twice for the same thing does no harm
    function play(on) {
        if (on && player?.canPlay)
            player.play();
        else if (!on && player?.canPause)
            player.pause();
        else
            player?.togglePlaying();
    }

    function skip(forward) {
        if (forward && player?.canGoNext)
            player.next();
        else if (!forward && player?.canGoPrevious)
            player.previous();
    }

    function jump(at) {
        if (!player?.canSeek || length <= 0)
            return;
        player.position = at * length;
        progress = at;
    }

    // lyrics ----------------------------------------------------------------
    readonly property var words: host.words
    readonly property var lines: lyrics && words.synced && words.state === "ready" ? words.lines : []
    readonly property bool match: conf?.text.match ?? false
    property real late: 0
    readonly property real shift: (conf?.text.offset ?? 0) / 1000 + late
    property real lyricClock: 0
    property int lyricLine: -1
    readonly property bool counting: shift !== 0 || words.activeIndex === undefined
    readonly property bool watched: rooms.instances.some(w => w.awake)
    Timer {
        interval: root.watched ? 60 : 1000
        repeat: true
        running: root.playing && root.showing && root.lines.length > 0
        onTriggered: {
            root.lyricClock = root.words.shownTime() + root.shift;
            if (!root.counting)
                return;
            let i = -1;
            while (i + 1 < root.lines.length && root.lines[i + 1].t <= root.lyricClock + 0.05)
                i++;
            root.lyricLine = i;
        }
    }

    property int question: 0
    onLinesChanged: compareSoon()
    onMatchChanged: compareSoon()
    function compareSoon() {
        question++;
        late = match && lines.length > 0 ? Timing.usual(words.source) : 0;
        compare.interval = 1500;
        match && lines.length > 0 ? compare.restart() : compare.stop();
    }
    Timer {
        id: compare
        onTriggered: {
            root.compareSources();
            if (interval !== 1500)
                return;
            interval = 7000;
            restart();
        }
    }
    function compareSources() {
        const turn = ++question, source = words.source, ours = lines;
        host.otherLyrics(others => {
            if (turn === root.question)
                root.late = Timing.late(source, ours, others);
        });
    }

    // weather ---------------------------------------------------------------
    property date now: new Date()
    Timer {
        interval: 60000
        repeat: true
        triggeredOnStart: true
        running: root.showing
        onTriggered: root.now = new Date()
    }
    readonly property var local: {
        const sun = host.sun(now);
        const stamp = t => t && !isNaN(t.getTime()) ? t.getTime() : 0;
        return {
            code: host.sky,
            place: host.placeName,
            rise: stamp(sun?.sunrise),
            set: stamp(sun?.sunset)
        };
    }

    // covers ----------------------------------------------------------------
    readonly property string art: host.art
    readonly property bool sleeved: showing && !video
    readonly property var colors: video || conf?.colour.source === "system" ? host.colors : host.artColors
    Core.Library {
        id: library
        settings: root.conf?.covers ?? ({
                sleeves: "none",
                crate: "plain",
                folder: "",
                shuffle: "song"
            })
        song: root.sleeved ? [root.player?.trackTitle, root.player?.trackArtist].join("\n") : ""
        playing: root.sleeved ? root.art : ""
        album: root.record
    }
    readonly property bool styled: conf !== null && conf.covers.drawn && conf.covers.style === "album"
    Core.Moods {
        id: moods
        urls: !root.sleeved ? [] : (root.styled || root.conf.room.view === "album" ? [root.art] : []).concat(root.styled ? library.previous.concat(library.crate) : [])
        names: library.names
        pins: root.conf?.covers.albums ?? ({})
    }

    // lamps -----------------------------------------------------------------
    Core.Hue {
        id: hue
        active: root.showing && !root.video && (root.conf?.colour.hue ?? false)
        rooms: Array.from(root.conf?.colour.rooms ?? [])
        colours: active ? Palette.lights(root.colors, root.conf.colour.strength) : []
    }

    // settings app ----------------------------------------------------------
    readonly property var news: ({
            title: player?.trackTitle ?? "",
            artist: player?.trackArtist ?? "",
            album: player?.trackAlbum ?? "",
            record: record,
            art: kind !== "" || sort === "music" ? art : "",
            video: kind === "video",
            colors: Array.from(host.artColors ?? []).map(c => String(c)),
            theme: host.colors.map(c => String(c)),
            player: player?.identity ?? "",
            local: local,
            length: length,
            words: lines.length > 0 ? words.attributionName || words.source : "",
            late: late,
            lamps: hue.following,
            playing: playing,
            showing: showing,
            host: host.name
        })
    onNewsChanged: tell.restart()
    Timer {
        id: tell
        interval: 250
        onTriggered: bulletin.setText(JSON.stringify(root.news))
    }
    FileView {
        id: bulletin
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/musicroom.json"
        printErrors: false
    }

    readonly property string command: decodeURIComponent(Qt.resolvedUrl("bin/musicroom").toString().replace("file://", ""))

    IpcHandler {
        target: "musicRoom"
        function toggle(): string {
            root.suspended = !root.suspended;
            return root.suspended ? "off" : "on";
        }
        function settings(): void {
            Quickshell.execDetached([root.command]);
        }
        function play(): void {
            const waiting = rooms.instances.map(w => w.scene).filter(s => s?.patient), room = waiting.find(s => s.due !== "") ?? waiting[0];
            room ? room.push() : root.player?.togglePlaying();
        }
        function fetch(): string {
            const room = rooms.instances.map(w => w.scene).find(s => s?.able());
            room?.fetch(false);
            return room ? "on his way" : "asleep";
        }
        function status(): string {
            return JSON.stringify({
                showing: root.showing,
                playing: root.playing,
                kind: root.kind,
                suspended: root.suspended,
                moving: root.watched,
                battery: root.onBattery,
                player: root.player?.identity ?? "",
                lyrics: root.words.state,
                lines: root.lines.length,
                source: root.words.source,
                late: Number(root.late.toFixed(2)),
                covers: library.recent.length,
                pictures: library.pictures.length,
                host: root.host.name,
                themedArt: root.host.themedArt,
                lamps: hue.problem || hue.following,
                local: root.local,
                settings: store.error || store.problems
            });
        }
    }

    readonly property bool hyprland: !!Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE")

    // wallpaper -------------------------------------------------------------
    Variants {
        id: rooms
        model: Quickshell.screens.filter(s => !root.conf?.behaviour.monitors.length || root.conf.behaviour.monitors.includes(s.name))

        PanelWindow {
            id: win
            required property var modelData
            property bool mapped: false
            readonly property Scene.RoomScene scene: loader.item

            screen: modelData
            visible: mapped
            color: "transparent"
            WlrLayershell.namespace: "music-room"
            WlrLayershell.layer: WlrLayer.Background
            WlrLayershell.exclusionMode: ExclusionMode.Ignore
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            component Spot: Region {
                property int index
                readonly property rect area: root.showing ? loader.item?.hot[index] ?? Qt.rect(0, 0, 0, 0) : Qt.rect(0, 0, 0, 0)
                x: area.x
                y: area.y
                width: area.width
                height: area.height
            }
            mask: Region {
                Spot {
                    index: 0
                }
                Spot {
                    index: 1
                }
                Spot {
                    index: 2
                }
                Spot {
                    index: 3
                }
                Spot {
                    index: 4
                }
                Spot {
                    index: 5
                }
                Spot {
                    index: 6
                }
                Spot {
                    index: 7
                }
            }

            Connections {
                target: root
                function onShowingChanged() {
                    if (root.showing)
                        win.mapped = true;
                }
            }
            Component.onCompleted: {
                behind = covered;
                mapped = root.showing;
            }
            readonly property var monitor: root.hyprland ? Hyprland.monitorFor(modelData) : null
            readonly property bool covered: root.hyprland ? (monitor?.activeWorkspace?.toplevels?.values ?? []).some(t => !(t.lastIpcObject?.floating ?? false)) : ToplevelManager.toplevels.values.some(t => t.maximized && !t.minimized && t.screens.includes(modelData))
            property bool behind: false
            onCoveredChanged: covered ? doze.restart() : behind = false
            Timer {
                id: doze
                interval: 700
                onTriggered: win.behind = win.covered
            }
            readonly property bool awake: mapped && root.thrift !== "still" && !(behind && covered && root.conf?.behaviour.freeze) && !root.host.asleep(modelData)

            Loader {
                id: loader
                anchors.fill: parent
                active: win.mapped && root.conf !== null
                property bool settled: false
                onLoaded: settle.restart()
                onActiveChanged: if (!active)
                    settled = false
                opacity: settled && root.showing && item?.ready ? 1 : 0
                Behavior on opacity {
                    NumberAnimation {
                        duration: 1200
                        easing.type: Easing.InOutQuad
                    }
                }
                onOpacityChanged: if (opacity === 0 && !root.showing)
                    win.mapped = false

                Timer {
                    id: settle
                    interval: 350
                    onTriggered: loader.settled = true
                }

                sourceComponent: Scene.RoomScene {
                    settings: root.conf
                    video: root.video
                    playing: root.playing
                    leaving: !root.showing
                    resting: !win.awake
                    frameInterval: Math.round(1000 / root.conf.behaviour.fps)
                    saving: root.thrift === "calm"
                    artColors: root.colors
                    artUrl: root.art
                    history: library.previous
                    crateArt: library.crate
                    looks: moods.looks
                    progress: root.progress
                    length: root.length
                    canNext: root.player?.canGoNext ?? false
                    canPrevious: root.player?.canGoPrevious ?? false
                    canSeek: root.player?.canSeek ?? false
                    title: root.player?.trackTitle ?? ""
                    artist: root.player?.trackArtist ?? ""
                    album: root.player?.trackAlbum ?? ""
                    lines: root.lines
                    activeIndex: root.counting ? root.lyricLine : root.words.activeIndex
                    lyricClock: root.lyricClock
                    weather: Weather.outside(root.conf.room, root.local, root.now)
                    onToggle: on => root.play(on)
                    onNext: root.skip(true)
                    onPrevious: root.skip(false)
                    onSeek: at => root.jump(at)
                }
            }
        }
    }
}
