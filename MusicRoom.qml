import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.Common
import qs.Services
import qs.Modules.Plugins
import "core" as Core
import "core/timing.js" as Timing
import "core/weather.js" as Weather
import "scene" as Scene

PluginComponent {
    id: root

    Core.Settings {
        id: store
    }
    readonly property var conf: store.values
    readonly property bool lyrics: conf?.text.lyrics ?? false
    readonly property bool recolor: conf !== null && conf.colour.system && conf.colour.source === "cover"

    property bool suspended: false
    readonly property var player: MprisController.activePlayer
    readonly property bool musical: isMusic(player)
    readonly property bool playing: musical && player.isPlaying
    readonly property bool endless: (conf?.behaviour.linger ?? 0) >= 86400
    readonly property bool showing: (conf?.behaviour.enabled ?? false) && !suspended && musical && (playing || endless || lingerTimer.running)
    readonly property real length: MprisController.activePlayerStableLength || player?.length || 0
    property real progress: 0

    function isMusic(p) {
        if (!conf || !p || !p.trackTitle)
            return false;
        const name = ((p.dbusName ?? "") + " " + (p.identity ?? "")).toLowerCase();
        if (/kdeconnect/.test(name) || conf.behaviour.ignore.some(w => w.trim() !== "" && name.includes(w.trim().toLowerCase())))
            return false;
        if (conf.behaviour.videos)
            return true;
        if (!p.trackArtist)
            return false;
        if (/firefox|zen|chrom|brave|vivaldi|opera|edge|mpv|vlc|celluloid|haruna/.test(name))
            return (p.trackAlbum ?? "") !== "";
        return true;
    }

    onPlayingChanged: playing ? lingerTimer.stop() : lingerTimer.restart()
    Timer {
        id: lingerTimer
        interval: Math.max(50, (root.conf?.behaviour.linger ?? 600) * 1000)
    }

    property bool positionHeld: false
    onShowingChanged: {
        if (showing !== positionHeld) {
            positionHeld = showing;
            showing ? MprisController.addPositionRef() : MprisController.removePositionRef();
        }
        retheme.restart();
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
    LyricsSubscription {
        active: root.showing && root.lyrics
    }
    readonly property var words: LyricsService.controller
    readonly property var lines: lyrics && words.synced && words.state === "ready" ? words.lines : []
    readonly property bool match: conf?.text.match ?? false
    property real late: 0
    readonly property real shift: (conf?.text.offset ?? 0) / 1000 + late
    property real lyricClock: 0
    property int lyricLine: -1
    readonly property bool watched: rooms.instances.some(w => w.awake)
    Timer {
        interval: root.watched ? 60 : 1000
        repeat: true
        running: root.playing && root.showing && root.lines.length > 0
        onTriggered: {
            root.lyricClock = root.words.shownTime() + root.shift;
            if (root.shift === 0)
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
        const turn = ++question, source = words.source, ours = lines, others = [];
        const ask = (method, more, then) => DMSService.sendRequest(method, Object.assign({}, words.requestedQuery, {
                allowNetwork: false
            }, more), reply => {
                if (turn === root.question)
                    then(reply.error ? {} : reply.result ?? {});
            });
        ask("lyrics.choices", {}, known => {
            const rest = known.chosen ? [] : (known.choices ?? []).filter(c => c.source !== source && !c.problem);
            let open = rest.length;
            for (const choice of rest)
                ask("lyrics.get", {
                    providers: [choice.source]
                }, found => {
                    others.push({
                        source: choice.source,
                        lines: found.synced ?? []
                    });
                    if (--open === 0)
                        root.late = Timing.late(source, ours, others);
                });
        });
    }

    // weather ---------------------------------------------------------------
    property bool weatherHeld: false
    readonly property bool wantsWeather: showing && conf !== null && (conf.room.weather === "local" || conf.room.time === "local")
    onWantsWeatherChanged: holdWeather(wantsWeather)
    function holdWeather(hold) {
        if (hold === weatherHeld)
            return;
        weatherHeld = hold;
        hold ? WeatherService.addRef() : WeatherService.removeRef();
    }

    property date now: new Date()
    Timer {
        interval: 60000
        repeat: true
        triggeredOnStart: true
        running: root.showing
        onTriggered: root.now = new Date()
    }
    readonly property var local: {
        const weather = WeatherService.weather, sun = WeatherService.getSunTimes(now);
        const stamp = t => t && !isNaN(t.getTime()) ? t.getTime() : 0;
        return {
            code: weather?.available ? weather.wCode : null,
            rise: stamp(sun?.sunrise),
            set: stamp(sun?.sunset)
        };
    }

    // covers ----------------------------------------------------------------
    readonly property string art: TrackArtService.resolvedArtUrl
    readonly property var colors: conf?.colour.source === "system" ? [Theme.primary, Theme.secondary, Theme.tertiary, Theme.surfaceContainer, Theme.surface] : TrackArtService.artwork.colors
    Core.Library {
        id: library
        settings: root.conf?.covers ?? ({
                sleeves: "none",
                crate: "plain",
                folder: "",
                shuffle: "song"
            })
        song: root.showing ? [root.player?.trackTitle, root.player?.trackArtist].join("\n") : ""
        playing: root.showing ? root.art : ""
    }

    // system colours --------------------------------------------------------
    property string themedArt: ""
    property string themedKey: ""
    onArtChanged: retheme.restart()
    onRecolorChanged: retheme.restart()

    Timer {
        id: retheme
        interval: 2200
        onTriggered: root.syncTheme()
    }

    function syncTheme() {
        const want = showing && recolor && Theme.currentTheme === Theme.dynamic && art.startsWith("file://") ? decodeURIComponent(art.slice(7)) : "";
        if (want === themedArt || (showing && recolor && want === ""))
            return;
        if (Theme.workerRunning) {
            retheme.restart();
            return;
        }
        themedArt = want;
        if (want === "") {
            themedKey = "";
            Theme.generateSystemThemesFromCurrentTheme();
            return;
        }
        Theme.setDesiredTheme("image", want, Theme.isLightMode, SettingsData.iconTheme, SettingsData.matugenScheme, null);
        themedKey = Theme.workerRunning ? Theme._matugenRunKey : CacheData.matugenAppliedKey;
    }

    Connections {
        target: Theme
        function onMatugenCompleted(mode, result) {
            if (root.themedArt === "" || result === "error" || Theme._matugenRunKey === root.themedKey)
                return;
            root.themedArt = "";
            retheme.restart();
        }
    }

    Component.onDestruction: {
        if (positionHeld)
            MprisController.removePositionRef();
        holdWeather(false);
        if (themedArt !== "")
            Theme.generateSystemThemesFromCurrentTheme();
    }

    // settings app ----------------------------------------------------------
    readonly property var news: ({
            title: player?.trackTitle ?? "",
            artist: player?.trackArtist ?? "",
            album: player?.trackAlbum ?? "",
            art: musical ? art : "",
            colors: Array.from(TrackArtService.artwork.colors ?? []).map(c => String(c)),
            theme: [Theme.primary, Theme.secondary, Theme.tertiary, Theme.surfaceContainer, Theme.surface].map(c => String(c)),
            player: player?.identity ?? "",
            local: local,
            length: length,
            words: lines.length > 0 ? words.attributionName || words.source : "",
            late: late,
            playing: playing,
            showing: showing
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
        function status(): string {
            return JSON.stringify({
                showing: root.showing,
                playing: root.playing,
                suspended: root.suspended,
                player: root.player?.identity ?? "",
                lyrics: root.words.state,
                lines: root.lines.length,
                source: root.words.source,
                late: Number(root.late.toFixed(2)),
                covers: library.recent.length,
                pictures: library.pictures.length,
                themedArt: root.themedArt,
                local: root.local,
                settings: store.error || store.problems
            });
        }
    }

    // wallpaper -------------------------------------------------------------
    Variants {
        id: rooms
        model: Quickshell.screens.filter(s => !root.conf?.behaviour.monitors.length || root.conf.behaviour.monitors.includes(s.name))

        PanelWindow {
            id: win
            required property var modelData
            property bool mapped: false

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
            readonly property var monitor: Hyprland.monitorFor(modelData)
            readonly property bool covered: (monitor?.activeWorkspace?.toplevels?.values ?? []).some(t => !(t.lastIpcObject?.floating ?? false))
            property bool behind: false
            onCoveredChanged: covered ? doze.restart() : behind = false
            Timer {
                id: doze
                interval: 700
                onTriggered: win.behind = win.covered
            }
            readonly property bool awake: mapped && !(behind && covered && root.conf?.behaviour.freeze) && !IdleService.isShellLocked && !IdleService.monitorsOff && !CompositorService.fullscreenToplevelOnScreen(modelData)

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
                    playing: root.playing
                    resting: !win.awake
                    frameInterval: Math.round(1000 / root.conf.behaviour.fps)
                    artColors: root.colors
                    artUrl: root.art
                    history: library.previous
                    crateArt: library.crate
                    progress: root.progress
                    length: root.length
                    canNext: root.player?.canGoNext ?? false
                    canPrevious: root.player?.canGoPrevious ?? false
                    canSeek: root.player?.canSeek ?? false
                    title: root.player?.trackTitle ?? ""
                    artist: root.player?.trackArtist ?? ""
                    album: root.player?.trackAlbum ?? ""
                    lines: root.lines
                    activeIndex: root.shift === 0 ? root.words.activeIndex : root.lyricLine
                    lyricClock: root.lyricClock
                    weather: Weather.outside(root.conf.room, root.local, root.now)
                    onToggle: root.player?.togglePlaying()
                    onNext: root.skip(true)
                    onPrevious: root.skip(false)
                    onSeek: at => root.jump(at)
                }
            }
        }
    }
}
