.pragma library

// anybody can add lyrics, and any website can name a song
const MOST = 1000000, ROWS = 3000, LONG = 400;

function rows(text) {
    return String(text ?? "").slice(0, MOST).split(/\r?\n/, ROWS * 20).map(r => r.slice(0, LONG));
}

function line(t, x, words) {
    return {
        t: t,
        x: x,
        parts: [{
                t: t,
                x: x,
                w: words ?? [],
                background: false
            }]
    };
}

// [01:02.34] words
function stamped(text) {
    const out = [], shift = Number(/^\[offset:\s*([+-]?\d+)\]/im.exec(text ?? "")?.[1] ?? 0) / 1000;
    for (const row of rows(text)) {
        const stamps = /^\s*((?:\[\d+:\d+(?:[.:]\d+)?\]\s*)+)(.*)$/.exec(row);
        if (!stamps)
            continue;
        const x = stamps[2].replace(/<\d+:\d+(?:\.\d+)?>\s*/g, "").trim();
        for (const [, m, s] of stamps[1].matchAll(/\[(\d+):(\d+(?:[.:]\d+)?)\]/g))
            out.push(line(Math.max(0, m * 60 + Number(s.replace(":", ".")) - shift), x));
    }
    return out.sort((a, b) => a.t - b.t);
}

function value(text) {
    const t = text.trim();
    if (t.length > 1 && t.startsWith("'") && t.endsWith("'"))
        return t.slice(1, -1).replace(/''/g, "'");
    if (t.length > 1 && t.startsWith('"') && t.endsWith('"')) {
        try {
            return JSON.parse(t);
        } catch (e) {
            return t.slice(1, -1);
        }
    }
    return t;
}

// the word timing of lrclib, a small and regular piece of YAML
function timed(text) {
    const out = [];
    let row = null, word = null, inside = false;
    for (const raw of rows(text)) {
        if (/^\S/.test(raw) && !raw.startsWith("-"))
            inside = raw.startsWith("lines:");
        if (!inside)
            continue;
        const field = /^(\s*)(- )?(\w+):(.*)$/.exec(raw);
        if (!field)
            continue;
        const [, , dash, name, rest] = field, deep = field[1].length;
        if (dash && deep === 0)
            out.push(row = { x: "", t: NaN, w: [] }), word = null;
        else if (dash && row)
            row.w.push(word = { x: "", t: NaN });
        const at = deep >= 2 && word ? deep === 2 && !dash ? row : word : row;
        if (!at)
            continue;
        if (name === "text")
            at.x = value(rest);
        else if (name === "start_ms")
            at.t = Number(rest) / 1000;
        else if (name === "words")
            word = null;
    }
    const good = out.filter(r => isFinite(r.t) && typeof r.x === "string");
    return good.map(r => {
        const x = r.x.trim(), whole = r.w.every(w => isFinite(w.t)) && r.w.map(w => w.x).join("").trim() === x;
        return line(r.t, x, whole ? r.w : []);
    }).sort((a, b) => a.t - b.t);
}

function read(found) {
    if (!found || found.instrumental)
        return [];
    const words = timed(found.lyricsfile);
    return (words.length > 0 ? words : stamped(found.syncedLyrics)).slice(0, ROWS);
}

// without (feat. somebody) and - Remastered 2011
function plain(title) {
    return title.slice(0, LONG).replace(/\s*[(\[](?:feat|ft|with|remaster|live|deluxe|bonus|explicit)[^)\]]*[)\]]/gi, "").replace(/\s+-\s+[^-]*(?:remaster|version|edit|mix|mono|stereo)[^-]*$/i, "").trim() || title;
}

function best(all, song) {
    const far = one => song.length > 0 && one.duration > 0 ? Math.abs(one.duration - song.length) : 2;
    return (Array.isArray(all) ? all : []).filter(one => one?.syncedLyrics && far(one) <= 3).sort((a, b) => far(a) - far(b))[0] ?? null;
}
