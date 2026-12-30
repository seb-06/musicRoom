import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Wayland

Host {
    id: root
    name: "alone"

    function file(name) {
        return decodeURIComponent(Qt.resolvedUrl("../core/" + name).toString().replace("file://", ""));
    }

    // player ----------------------------------------------------------------
    readonly property var players: Mpris.players.values.filter(p => !p.dbusName.endsWith(".playerctld"))
    readonly property string activity: players.map(p => p.dbusName + p.playbackState + (p.trackTitle !== "")).join("\n")
    onActivityChanged: Qt.callLater(choose)
    Component.onCompleted: choose()
    function choose() {
        const named = players.filter(p => p.trackTitle), now = players.includes(player) ? player : null;
        if (now?.isPlaying && now.trackTitle)
            return;
        player = named.find(p => p.isPlaying) ?? now ?? named.find(p => p.playbackState === MprisPlaybackState.Paused) ?? null;
    }
    length: player?.lengthSupported && player.length > 1 ? player.length : 0
    readonly property string page: String(player?.metadata?.["xesam:url"] ?? "")
    preview: /firefox/i.test(player?.identity ?? "") && /^https?:\/\/(www\.)?youtube\.com\/?($|\?|#)/i.test(page)

    // cover -----------------------------------------------------------------
    readonly property string cover: {
        const named = String(player?.trackArtUrl || (player?.metadata?.["mpris:artUrl"] ?? ""));
        const clip = named === "" && page.match(/(?:youtube\.com\/.*[?&]v=|youtu\.be\/)([\w-]{11})(?![\w-])/);
        return clip ? "https://img.youtube.com/vi/" + clip[1] + "/hqdefault.jpg" : named;
    }
    readonly property string song: [player?.dbusName, player?.trackTitle, player?.trackArtist, player?.trackAlbum].join("\n")
    property int turn: 0
    property var reading: null
    onCoverChanged: lookSoon()
    onSongChanged: lookSoon()
    function lookSoon() {
        artLoading = true;
        look.restart();
    }
    function publish(url, colours) {
        artLoading = false;
        if (url === art)
            return;
        artColors = colours;
        art = url;
        artworkChanged();
    }
    // titles and covers rarely arrive together
    Timer {
        id: look
        interval: root.cover === "" ? 1500 : 250
        onTriggered: {
            root.turn++;
            if (root.cover === "") {
                root.publish("", []);
                return;
            }
            fetcher.running = false;
            fetcher.turn = root.turn;
            fetcher.command = [root.file("covers.sh"), "fetch", root.cover.startsWith("file://") ? decodeURIComponent(root.cover.slice(7)) : root.cover];
            fetcher.running = true;
        }
    }
    Process {
        id: fetcher
        property int turn: 0
        stdout: StdioCollector {
            onStreamFinished: {
                if (fetcher.turn !== root.turn || look.running)
                    return;
                const path = text.trim();
                if (path === "") {
                    root.publish("", []);
                    return;
                }
                const url = "file://" + path.split("/").map(encodeURIComponent).join("/");
                if (url === root.art) {
                    root.artLoading = false;
                    return;
                }
                root.reading?.destroy();
                root.reading = reader.createObject(root, {
                    source: url,
                    key: url
                });
                patience.restart();
            }
        }
    }
    function read(colours) {
        const url = reading.key;
        patience.stop();
        reading.destroy();
        reading = null;
        if (!look.running)
            publish(url, colours);
    }
    Component {
        id: reader
        ColorQuantizer {
            property string key
            depth: 4
            rescaleSize: 64
            onColorsChanged: if (root.reading === this)
                root.read(Array.from(colors))
        }
    }
    Timer {
        id: patience
        interval: 4000
        onTriggered: if (root.reading)
            root.read([])
    }

    // lyrics ----------------------------------------------------------------
    words: Lyrics {
        active: root.wantsLyrics
        player: root.player
        length: root.length
    }

    // weather ---------------------------------------------------------------
    property var forecast: null
    sky: forecast?.current?.weather_code ?? null
    placeName: forecast?.place?.name ?? ""
    property real asked: 0
    readonly property bool asks: wantsWeather && place.trim() !== ""
    onAsksChanged: if (asks && Date.now() - asked > 600000)
        ask()
    onPlaceChanged: {
        forecast = null;
        asked = 0;
        typing.restart();
    }
    Timer {
        id: typing
        interval: 1500
        onTriggered: if (root.asks)
            root.ask()
    }
    Timer {
        interval: root.forecast ? 900000 : 120000
        repeat: true
        running: root.asks
        onTriggered: root.ask()
    }
    function ask() {
        asked = Date.now();
        radar.running = false;
        radar.wanted = place;
        radar.command = ["python3", file("radar.py"), JSON.stringify(forecast?.place ?? {
                name: place.trim()
            })];
        radar.running = true;
    }
    Process {
        id: radar
        property string wanted
        stdout: StdioCollector {
            onStreamFinished: {
                if (radar.wanted !== root.place)
                    return;
                try {
                    root.forecast = JSON.parse(text);
                } catch (e) {}
            }
        }
    }
    function sun(date) {
        const daily = forecast?.daily, away = forecast?.utc_offset_seconds;
        if (!daily)
            return null;
        const there = new Date(date.getTime() + away * 1000).toISOString().slice(0, 10), day = daily.time.indexOf(there);
        const stamp = text => new Date(Date.parse(text + ":00Z") - away * 1000);
        return day < 0 ? null : {
            sunrise: stamp(daily.sunrise[day]),
            sunset: stamp(daily.sunset[day])
        };
    }

    // colours ---------------------------------------------------------------
    SystemPalette {
        id: desktop
    }
    colors: [desktop.highlight, Qt.hsla((desktop.highlight.hslHue + 0.08) % 1, 0.45, 0.55, 1), Qt.hsla((desktop.highlight.hslHue + 0.9) % 1, 0.5, 0.6, 1), desktop.window, desktop.base]

    function asleep(screen) {
        return ToplevelManager.toplevels.values.some(t => t.fullscreen && t.activated && t.screens.includes(screen));
    }
}
