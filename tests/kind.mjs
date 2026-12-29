import { readFileSync } from "node:fs";

const load = (file, ...names) => new Function(readFileSync(new URL(file, import.meta.url), "utf8").replace(".pragma library", "") + `; return { ${names.join(", ")} };`)();
const { of, patience } = load("../core/kind.js", "of", "patience");
let good = 0, bad = 0;
function same(got, want, what) {
    if (JSON.stringify(got) === JSON.stringify(want))
        good++;
    else {
        bad++;
        console.log(`FAIL ${what}: got ${JSON.stringify(got)}, wanted ${JSON.stringify(want)}`);
    }
}
const kind = (p, videos = true, ignored = []) => of({ name: "org.mpris.MediaPlayer2.x Player", title: "Title", artist: "Artist", album: "Album", length: 200, preview: false, ...p }, videos, ignored);
const fox = { name: "org.mpris.MediaPlayer2.firefox.instance_1 Mozilla Firefox", album: "" };

for (const videos of [true, false]) {
    same(kind({}, videos), "music", "a normal player");
    same(kind({ album: "" }, videos), "music", "a single without an album");
    same(kind({ artist: "" }, videos), "", "nobody named");
    same(kind({ title: "" }, videos), "", "nothing playing");
    same(kind({ ...fox, album: "Album" }, videos), "music", "an album in the browser");
    same(kind({ name: "org.kde.kdeconnect Phone" }, videos), "", "the phone");
    same(kind({}, videos, ["play"]), "", "an ignored player");
    same(kind({}, videos, [" "]), "music", "an empty entry ignores nobody");
}
same(kind(fox), "video", "a video in the browser");
same(kind(fox, false), "", "videos switched off");
same(kind({ ...fox, artist: "" }), "video", "a video without a channel");
same(kind({ ...fox, length: 59 }), "clip", "a short clip");
same(kind({ ...fox, length: 60 }), "video", "a minute is enough");
same(kind({ ...fox, length: 0 }), "video", "a live stream");
same(kind({ ...fox, preview: true }), "", "a preview under the pointer");
same(kind({ name: "org.mpris.MediaPlayer2.mpv mpv", artist: "", album: "" }), "video", "a video player");
same(kind({ name: "org.mpris.MediaPlayer2.vlc VLC media player" }), "music", "an album in a video player");
same(kind({ ...fox }, true, ["FireFox"]), "", "an ignored browser");
same([patience(300), patience(0)], [3, 20], "a stream takes longer to convince");
console.log(`${good} passed, ${bad} failed`);
process.exit(bad ? 1 : 0);
