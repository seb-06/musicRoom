.pragma library

const WATCHED = /firefox|librewolf|waterfox|floorp|zen|chrom|brave|vivaldi|opera|edge|mpv|vlc|celluloid|haruna|smplayer|totem|showtime|clapper|kodi|jellyfin|plex|stremio|freetube|safari|iina|quicktime|apple\.tv|thebrowser|orion/;
const SHORT = 60;

// music, video, clip (a video too short to bother) or nothing
function of(p, videos, ignored) {
    const name = p.name.toLowerCase();
    if (p.title === "" || /kdeconnect/.test(name) || ignored.some(w => w.trim() !== "" && name.includes(w.trim().toLowerCase())))
        return "";
    if (p.artist !== "" && (p.album !== "" || !WATCHED.test(name)))
        return "music";
    if (!videos || p.preview || !WATCHED.test(name))
        return "";
    return p.length > 0 && p.length < SHORT ? "clip" : "video";
}

// how long a video has to run before the room comes for it
function patience(length) {
    return length > 0 ? 3 : 20;
}
