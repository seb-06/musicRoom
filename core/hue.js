.pragma library

function linear(v) {
    return v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
}

function away(a, b) {
    return Math.hypot(a.x - b.x, a.y - b.y);
}

// the nearest point that a lamp with these corners can show
function inside(p, corners) {
    const side = (a, b) => (b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x);
    const pairs = corners.map((a, i) => [a, corners[(i + 1) % 3]]), sides = pairs.map(s => side(...s));
    if (sides.every(s => s >= 0) || sides.every(s => s <= 0))
        return p;
    return pairs.map(([a, b]) => {
        const dx = b.x - a.x, dy = b.y - a.y, t = Math.min(1, Math.max(0, ((p.x - a.x) * dx + (p.y - a.y) * dy) / (dx * dx + dy * dy || 1)));
        return {
            x: a.x + dx * t,
            y: a.y + dy * t
        };
    }).sort((a, b) => away(p, a) - away(p, b))[0];
}

// a colour as lamps want it
function point(c, gamut) {
    const r = linear(c.r), g = linear(c.g), b = linear(c.b);
    const X = 0.4124 * r + 0.3576 * g + 0.1805 * b, Y = 0.2126 * r + 0.7152 * g + 0.0722 * b, Z = 0.0193 * r + 0.1192 * g + 0.9505 * b;
    const sum = X + Y + Z, wish = sum === 0 ? {
        x: 0.3127,
        y: 0.3290
    } : {
        x: X / sum,
        y: Y / sum
    };
    const at = gamut?.red && gamut.green && gamut.blue ? inside(wish, [gamut.red, gamut.green, gamut.blue]) : wish;
    return {
        x: Math.round(at.x * 10000) / 10000,
        y: Math.round(at.y * 10000) / 10000
    };
}

// what matters of the answer of "openhue get light --json"
function read(text) {
    return (JSON.parse(text) ?? []).filter(l => /^[0-9a-f-]{8,40}$/i.test(l.Id)).map(l => {
        const d = l.HueData ?? {}, xy = d.color?.xy, warmth = d.color_temperature;
        const now = xy ? {
            x: xy.x,
            y: xy.y
        } : null;
        if (now && warmth?.mirek_valid && warmth.mirek)
            now.mirek = warmth.mirek;
        return {
            id: l.Id,
            room: l.Parent?.Parent?.Name ?? "",
            on: d.on?.on ?? false,
            busy: (d.mode ?? "normal") !== "normal" || (d.effects?.status ?? "no_effect") !== "no_effect" || d.dynamics?.status === "dynamic_palette" || (d.gradient?.points ?? []).length > 1,
            gamut: d.color?.gamut ?? null,
            now: now
        };
    });
}

function rooms(lamps) {
    const count = {};
    for (const l of lamps)
        if (l.now && l.room !== "")
            count[l.room] = (count[l.room] ?? 0) + 1;
    return Object.keys(count).sort().map(name => ({
                name: name,
                lamps: count[name]
            }));
}

function orders(wishes) {
    const groups = {}, out = [];
    for (const [id, to] of wishes) {
        const key = to.mirek ? "ct " + Math.min(500, Math.max(153, to.mirek)) : "xy " + to.x + " " + to.y;
        (groups[key] = groups[key] ?? []).push(id);
    }
    for (const key in groups)
        for (let i = 0; i < groups[key].length; i += 10)
            out.push([key].concat(groups[key].slice(i, i + 10)).join(" "));
    return out;
}

function ours(lamp, note) {
    return !!note?.set && lamp.now !== null && [note.set, note.before].some(c => c && away(lamp.now, c) < 0.025);
}

// notes: lamp -> { was: its own light, set: the colour it gets, before: what it shows until then },
// or { left: true } once somebody changed it by hand. The later notes hold once the orders went through.
function dress(lamps, chosen, colours, notes) {
    const next = {}, later = {}, wishes = [], turn = {};
    for (const lamp of lamps.slice().sort((a, b) => a.id < b.id ? -1 : 1)) {
        const note = notes[lamp.id], mine = ours(lamp, note);
        if (!lamp.now)
            continue;
        if (!chosen.includes(lamp.room)) {
            if (mine && !lamp.busy)
                back(lamp, note, wishes, next, later);
            continue;
        }
        turn[lamp.room] = (turn[lamp.room] ?? -1) + 1;
        if (note && !mine) {
            next[lamp.id] = later[lamp.id] = {
                left: true
            };
        } else if (lamp.on && !lamp.busy) {
            const to = point(colours[turn[lamp.room] % colours.length], lamp.gamut);
            next[lamp.id] = later[lamp.id] = {
                was: mine ? note.was : lamp.now,
                set: to
            };
            if (!mine || away(lamp.now, to) > 0.002) {
                next[lamp.id] = Object.assign({
                    before: lamp.now
                }, later[lamp.id]);
                wishes.push([lamp.id, to]);
            }
        } else if (mine) {
            next[lamp.id] = later[lamp.id] = note;
        }
    }
    return {
        notes: next,
        later: later,
        orders: orders(wishes)
    };
}

// a lamp that is off may not listen: it is asked once, and again when it is on
function back(lamp, note, wishes, next, later) {
    next[lamp.id] = note;
    if (!lamp.on)
        later[lamp.id] = Object.assign({}, note, {
            asked: true
        });
    if (lamp.on || !note.asked)
        wishes.push([lamp.id, note.was]);
}

function undress(lamps, notes) {
    const next = {}, later = {}, wishes = [];
    for (const lamp of lamps)
        if (!lamp.busy && ours(lamp, notes[lamp.id]))
            back(lamp, notes[lamp.id], wishes, next, later);
    return {
        notes: next,
        later: later,
        orders: orders(wishes)
    };
}
