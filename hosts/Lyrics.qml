import QtQuick
import "../core/lyrics.js" as Words

// lyrics from lrclib.net
Item {
    id: root

    property bool active: false
    property var player: null
    property real length: 0

    property string state: "idle"
    property var lines: []
    property string source: ""
    readonly property string attributionName: source === "lrclib" ? "LRCLIB" : ""
    readonly property bool synced: lines.length > 0
    readonly property string embedded: String(player?.metadata?.["xesam:asText"] ?? "")

    readonly property var song: ({
            title: (player?.trackTitle ?? "").slice(0, Words.LONG),
            artist: (player?.trackArtist ?? "").slice(0, Words.LONG),
            album: (player?.trackAlbum ?? "").slice(0, Words.LONG),
            length: Math.round(length)
        })
    readonly property string key: JSON.stringify([song.title, song.artist, song.album])
    property var known: ({})
    property int turn: 0

    onKeyChanged: {
        turn++;
        show("idle", [], "");
        soon.restart();
    }
    onActiveChanged: if (active && state !== "ready")
        soon.restart()
    // a length that comes late helps when nothing was found without it
    onLengthChanged: if (length > 0 && state === "none") {
        delete known[key];
        soon.restart();
    }

    function shownTime() {
        return player?.position ?? 0;
    }

    function show(how, what, from) {
        lines = what;
        source = from;
        state = how;
    }

    Timer {
        id: soon
        interval: 600
        onTriggered: root.look()
    }
    Timer {
        id: again
        interval: 60000
        onTriggered: if (root.state === "error")
            root.look()
    }

    function look() {
        if (!active || song.title === "")
            return;
        const own = Words.stamped(embedded);
        if (own.length > 0) {
            show("ready", own, "player");
            return;
        }
        if (song.artist === "") {
            show("none", [], "");
            return;
        }
        if (known[key]) {
            show(known[key].length > 0 ? "ready" : "none", known[key], "lrclib");
            return;
        }
        const mine = ++turn, wanted = key, asked = song;
        state = "loading";
        const take = found => {
            if (Object.keys(known).length > 60)
                known = {};
            known[wanted] = found;
            if (mine === turn)
                show(found.length > 0 ? "ready" : "none", found, "lrclib");
        };
        const fail = () => {
            if (mine !== turn)
                return;
            state = "error";
            again.restart();
        };
        get("get", Object.assign({
            track_name: asked.title,
            artist_name: asked.artist
        }, asked.album ? {
            album_name: asked.album
        } : {}, asked.length > 0 ? {
            duration: asked.length
        } : {}), one => {
            const found = Words.read(one);
            if (found.length > 0 || one?.instrumental) {
                take(found);
                return;
            }
            get("search", {
                track_name: Words.plain(asked.title),
                artist_name: asked.artist
            }, all => take(Words.read(Words.best(all, asked))), fail);
        }, fail);
    }

    function get(what, query, then, fail) {
        const request = new XMLHttpRequest();
        request.onreadystatechange = () => {
            if (request.readyState !== XMLHttpRequest.DONE)
                return;
            if ((request.status !== 200 && request.status !== 404) || request.responseText.length > 5 * Words.MOST) {
                fail();
                return;
            }
            let reply = null;
            try {
                reply = request.status === 200 ? JSON.parse(request.responseText) : null;
            } catch (e) {}
            then(reply);
        };
        request.open("GET", "https://lrclib.net/api/" + what + "?" + Object.keys(query).map(k => k + "=" + encodeURIComponent(query[k])).join("&"));
        request.setRequestHeader("User-Agent", "music-room/1");
        request.send();
    }
}
