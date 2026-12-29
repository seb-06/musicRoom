.pragma library

const TOGETHER = 0.25;
const ENOUGH = 0.12;
const LATE = {
    kugou: 0.23
};

function usual(source) {
    return LATE[source] ?? 0;
}

function starts(lines) {
    const out = {};
    for (const line of lines ?? []) {
        const key = line.x.toLowerCase().replace(/[\s!-\/:-@\[-`{-~‘’“”…。、！？・]+/g, "");
        if (key.length > 3 && out[key] === undefined)
            out[key] = line.t;
    }
    return out;
}

function middle(list) {
    const sorted = list.slice().sort((a, b) => a - b);
    return sorted[sorted.length >> 1];
}

function gap(ours, theirs) {
    const a = starts(ours), b = starts(theirs);
    const gaps = Object.keys(a).filter(key => b[key] !== undefined).map(key => b[key] - a[key]);
    if (gaps.length < 5)
        return null;
    const at = middle(gaps);
    return middle(gaps.map(g => Math.abs(g - at))) > 0.3 ? null : at;
}

function late(source, lines, others) {
    const gaps = [0];
    for (const other of others) {
        const at = gap(lines, other.lines);
        if (at !== null)
            gaps.push(at + usual(source) - usual(other.source));
    }
    const groups = gaps.map(from => gaps.filter(g => g >= from && g <= from + TOGETHER));
    const own = Math.max(...groups.filter(group => group.includes(0)).map(group => group.length));
    const best = groups.reduce((a, b) => b.length > a.length ? b : a);
    const at = best.length > own ? middle(best) : 0;
    return usual(source) - (Math.abs(at) < ENOUGH ? 0 : at);
}
