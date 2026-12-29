import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.Common
import qs.Services
import qs.Modules.Plugins

PluginComponent {
    id: root

    readonly property bool recolor: pluginData.recolor ?? true
    readonly property bool lyrics: pluginData.lyrics ?? true
    readonly property string sky: pluginData.sky ?? "local"
    readonly property int linger: Number(pluginData.linger ?? 20)

    property bool suspended: false
    property int coveredInterval: 0
    readonly property var player: MprisController.activePlayer
    readonly property bool musical: isMusic(player)
    readonly property bool playing: musical && player.isPlaying
    readonly property bool showing: !suspended && (playing || (musical && lingerTimer.running))
    readonly property real length: MprisController.activePlayerStableLength || player?.length || 0
    property real progress: 0

    function isMusic(p) {
        if (!p || !p.trackTitle || !p.trackArtist)
            return false;
        const name = ((p.dbusName ?? "") + " " + (p.identity ?? "")).toLowerCase();
        if (/kdeconnect/.test(name))
            return false;
        if (/firefox|zen|chrom|brave|vivaldi|opera|edge|mpv|vlc|celluloid|haruna/.test(name))
            return (p.trackAlbum ?? "") !== "";
        return true;
    }

    onPlayingChanged: playing ? lingerTimer.stop() : lingerTimer.restart()
    Timer {
        id: lingerTimer
        interval: root.linger * 1000
    }

    property bool positionHeld: false
    onShowingChanged: {
        if (showing !== positionHeld) {
            positionHeld = showing;
            showing ? MprisController.addPositionRef() : MprisController.removePositionRef();
        }
        retheme.restart();
    }
    Timer {
        interval: 1000
        repeat: true
        triggeredOnStart: true
        running: root.showing
        onTriggered: root.progress = root.length > 0 ? Math.min(1, (root.player?.position ?? 0) / root.length) : 0
    }

    LyricsSubscription {
        active: root.showing && root.lyrics
    }
    readonly property var words: LyricsService.controller
    readonly property var lyricLines: root.lyrics && words.synced && words.state === "ready" ? words.lines : []
    property real lyricClock: 0
    Timer {
        interval: 60
        repeat: true
        running: root.playing && root.showing && root.lyricLines.length > 0
        onTriggered: root.lyricClock = root.words.shownTime()
    }

    // weather ---------------------------------------------------------------
    property bool weatherHeld: false
    readonly property bool wantsWeather: showing && sky === "local"
    onWantsWeatherChanged: holdWeather(wantsWeather)
    function holdWeather(hold) {
        if (hold === weatherHeld)
            return;
        weatherHeld = hold;
        hold ? WeatherService.addRef() : WeatherService.removeRef();
    }

    property string forced: ""
    property date now: new Date()
    Timer {
        interval: 60000
        repeat: true
        triggeredOnStart: true
        running: root.showing
        onTriggered: root.now = new Date()
    }
    readonly property var conditions: conditionsFor(forced !== "" ? forced : sky, WeatherService.weather, now)

    function nightAt(date, fallbackDay) {
        const sun = WeatherService.getSunTimes(date);
        if (!sun?.sunrise || !sun?.sunset || isNaN(sun.sunrise.getTime()) || isNaN(sun.sunset.getTime()))
            return fallbackDay ? 0 : 1;
        const up = Math.min(date - sun.sunrise, sun.sunset - date) / 60000;
        return Math.min(1, Math.max(0, 0.5 - up / 80));
    }

    function conditionsFor(mode, weather, date) {
        const base = {
            rain: 1,
            snow: 0,
            fog: 0,
            cloud: 0.2,
            night: 0.5,
            thunder: false,
            moon: ((date.getTime() / 86400000 - 10962.76) / 29.530588853 % 1 + 1) % 1
        };
        if (mode === "rain")
            return base;
        const local = mode === "local";
        if (local && !weather?.available)
            return base;
        const code = local ? weather.wCode : Number(mode);
        const with_ = extra => Object.assign({}, base, {
                rain: 0,
                night: nightAt(date, weather?.isDay ?? true)
            }, extra);
        if (code <= 1)
            return with_({ cloud: 0 });
        if (code === 2)
            return with_({ cloud: 0.35 });
        if (code === 3)
            return with_({ cloud: 0.95 });
        if (code === 45 || code === 48)
            return with_({ cloud: 0.8, fog: 1 });
        if (code >= 51 && code <= 57)
            return with_({ cloud: 0.8, rain: 0.55, fog: 0.15 });
        if ([61, 66, 80].includes(code))
            return with_({ cloud: 0.8, rain: 0.8 });
        if ([63, 81].includes(code))
            return with_({ cloud: 0.9, rain: 1.2 });
        if ([65, 67, 82].includes(code))
            return with_({ cloud: 1, rain: 1.8, fog: 0.15 });
        if ((code >= 71 && code <= 77) || code === 85 || code === 86)
            return with_({ cloud: 0.9, snow: [71, 77, 85].includes(code) ? 0.7 : 1, fog: 0.2 });
        if (code >= 95)
            return with_({ cloud: 1, rain: 1.8, fog: 0.15, thunder: true });
        return with_({ cloud: 0.5 });
    }

    // system colours --------------------------------------------------------
    readonly property string art: TrackArtService.resolvedArtUrl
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

    IpcHandler {
        target: "musicRoom"
        function toggle(): string {
            root.suspended = !root.suspended;
            return root.suspended ? "off" : "on";
        }
        function weather(code: string): string {
            root.forced = code === "local" ? "" : code;
            return JSON.stringify(root.conditions);
        }
        function pace(covered: int): string {
            root.coveredInterval = covered;
            return String(covered);
        }
        function status(): string {
            return JSON.stringify({
                showing: root.showing,
                playing: root.playing,
                lyrics: root.words.state,
                lines: root.lyricLines.length,
                themedArt: root.themedArt,
                weather: WeatherService.weather?.available ? WeatherService.weather.wCode : -1,
                conditions: root.conditions
            });
        }
    }

    Variants {
        model: Quickshell.screens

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
            mask: Region {
                x: (win.width - 1920 * unit) / 2 + 790 * unit
                y: (win.height - 1080 * unit) / 2 + 625 * unit
                width: root.showing ? 500 * unit : 0
                height: root.showing ? 270 * unit : 0
                readonly property real unit: Math.max(win.width / 1920, win.height / 1080)
            }

            Connections {
                target: root
                function onShowingChanged() {
                    if (root.showing)
                        win.mapped = true;
                }
            }
            Component.onCompleted: mapped = root.showing
            readonly property var monitor: Hyprland.monitorFor(modelData)
            readonly property bool covered: (monitor?.activeWorkspace?.toplevels?.values ?? []).some(t => !(t.lastIpcObject?.floating ?? false))

            Loader {
                id: loader
                anchors.fill: parent
                active: win.mapped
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

                sourceComponent: RoomScene {
                    playing: root.playing
                    animate: win.mapped && (!win.covered || root.coveredInterval > 0) && !IdleService.isShellLocked && !IdleService.monitorsOff && !CompositorService.fullscreenToplevelOnScreen(win.modelData)
                    frameInterval: win.covered ? root.coveredInterval : 33
                    artColors: TrackArtService.artwork.colors
                    artUrl: root.art
                    progress: root.progress
                    title: root.player?.trackTitle ?? ""
                    artist: [root.player?.trackArtist, root.player?.trackAlbum].filter(t => t).join(" · ")
                    lines: root.lyricLines
                    activeIndex: root.words.activeIndex
                    lyricClock: root.lyricClock
                    showLyrics: root.lyrics
                    weather: root.conditions
                    onRecordClicked: root.player?.togglePlaying()
                }
            }
        }
    }
}
