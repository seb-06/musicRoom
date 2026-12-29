.pragma library

const HUES = {
    rose: 5,
    red: 28,
    orange: 58,
    yellow: 95,
    green: 140,
    teal: 195,
    blue: 255,
    violet: 310
};

function gap(a, b) {
    const d = Math.abs(a - b) % 360;
    return d > 180 ? 360 - d : d;
}

function ramp(v, from, to) {
    return Math.min(1, Math.max(0, (v - from) / (to - from)));
}

// shares: colours as { L, C, h }, each standing for an equal part of the cover
function read(shares) {
    const n = shares.length;
    if (n === 0)
        return null;
    const flatAt = c => [c.L, c.C * Math.cos(c.h * Math.PI / 180), c.C * Math.sin(c.h * Math.PI / 180)];
    const points = shares.map(flatAt), light = points.map(p => p[0]).sort((a, b) => a - b), strong = shares.map(c => c.C).sort((a, b) => a - b);
    const mean = light.reduce((s, v) => s + v, 0) / n;
    const at = (list, share) => list[Math.min(n - 1, Math.floor(share * n))];

    let same = 0, blocks = 0;
    for (let i = 0; i < n; i++) {
        let near = 9;
        for (let k = 0; k < n; k++)
            if (k !== i)
                near = Math.min(near, Math.hypot(points[i][0] - points[k][0], points[i][1] - points[k][1], points[i][2] - points[k][2]));
        const even = 1 - ramp(near, 0.006, 0.020);
        same += even;
        blocks += even * ramp(shares[i].C, 0.04, 0.09);
    }

    const hues = {};
    let x = 0, y = 0, sum = 0;
    for (const c of shares) {
        const weight = Math.min(c.C, 0.16) * ramp(c.C, 0.02, 0.05);
        x += weight * Math.cos(c.h * Math.PI / 180);
        y += weight * Math.sin(c.h * Math.PI / 180);
        sum += weight;
    }
    for (const name in HUES)
        hues[name] = 0;
    for (const c of shares) {
        const weight = ramp(c.C, 0.03, 0.09) / n;
        const near = Object.keys(HUES).sort((a, b) => gap(HUES[a], c.h) - gap(HUES[b], c.h)).slice(0, 2);
        const a = gap(HUES[near[0]], c.h), b = gap(HUES[near[1]], c.h);
        hues[near[0]] += weight * b / (a + b || 1);
        hues[near[1]] += weight * a / (a + b || 1);
    }
    return {
        light: mean,
        contrast: Math.sqrt(light.reduce((s, v) => s + (v - mean) * (v - mean), 0) / n),
        dark: at(light, 0.12),
        pale: at(light, 0.88),
        colour: strong.reduce((s, v) => s + v, 0) / n,
        vivid: at(strong, 0.85),
        flat: same / n,
        blocks: blocks / n,
        single: sum > 0 ? Math.hypot(x, y) / sum : 1,
        hues: hues
    };
}

function traits(m) {
    const grey = 1 - ramp(m.vivid, 0.030, 0.080), loud = ramp(m.vivid, 0.08, 0.17), h = m.hues;
    return {
        grey: grey,
        loud: loud,
        photo: 1 - ramp(m.flat, 0.30, 0.75),
        blocks: ramp(m.blocks, 0.08, 0.50),
        soft: 1 - ramp(m.contrast, 0.10, 0.22),
        hard: ramp(m.contrast, 0.17, 0.29),
        bright: ramp(m.light, 0.52, 0.80),
        dim: 1 - ramp(m.light, 0.22, 0.48),
        many: (1 - grey) * ramp(1 - m.single, 0.05, 0.40),
        one: (1 - grey) * ramp(m.single, 0.88, 0.99),
        rose: ramp(h.rose + 0.5 * h.red + 0.5 * h.violet, 0.02, 0.30),
        earth: ramp(h.orange + 0.6 * h.red + 0.5 * h.yellow, 0.03, 0.32),
        green: ramp(h.green, 0.01, 0.16),
        gold: ramp(h.yellow, 0.10, 0.45),
        blue: ramp(h.blue + h.teal, 0.02, 0.32),
        neon: ramp(h.violet + 0.5 * h.blue + 0.4 * h.rose, 0.04, 0.30)
    };
}

const STYLES = {
    painted: [-0.04, [t => 0.85 * t.photo * (1 - 0.8 * t.grey) * (1 - 0.4 * t.loud), "the cover looks like a photo"], [t => 0.25 * (1 - t.grey) * (1 - t.loud), "the colours are natural"]],
    paper: [0.20, [t => 1.15 * t.blocks, "the cover has large flat colours"], [t => 0.25 * t.one * (1 - t.photo), "the cover is simple and clear"]],
    comic: [0.23, [t => 1.20 * t.many * (0.35 + 0.65 * t.loud), "the cover has many bright colours"], [t => 0.45 * t.hard * t.loud, "the cover is loud and full of contrast"]],
    watercolour: [-0.12, [t => 0.75 * t.bright * (1 - 0.7 * t.loud), "the cover is light"], [t => 0.40 * t.soft * (1 - t.dim) * (1 - 0.5 * t.loud), "the cover is soft"]],
    woodcut: [-0.14, [t => 0.80 * t.grey * t.hard, "the cover is black and white with strong contrast"], [t => 0.25 * t.grey * t.photo, "the cover has hardly any colour"]],
    dots: [0.21, [t => 1.30 * t.loud * t.one, "one strong colour carries the cover"], [t => 0.45 * t.loud * t.photo, "the cover is loud"]],
    twotone: [-0.34, [t => 0.60 * t.grey * (1 - t.hard), "the cover has hardly any colour"], [t => 0.45 * t.dim * (1 - t.loud), "the cover is dark"]]
};

const VIEWS = {
    lake: [-0.06, [t => 0.60 * t.blue * (1 - t.bright), "the cover is cool and calm"], [t => 0.45 * t.grey * (1 - t.dim) * (1 - t.bright), "the cover is quiet"], [t => 0.25 * t.green, "there is green in the cover"]],
    city: [-0.16, [t => 0.65 * t.dim, "the cover is dark"], [t => 0.55 * t.neon * (1 - t.bright), "the cover glows like neon"], [t => 0.30 * t.grey * t.hard, "the cover is black and white"]],
    coast: [-0.05, [t => 0.80 * t.blue * (0.4 + 0.6 * t.bright), "the cover is bright and blue"], [t => 0.50 * t.bright * t.grey, "the cover is bright and clear"]],
    japan: [0.05, [t => 0.85 * t.rose, "there is red and pink in the cover"], [t => 0.25 * t.bright * t.soft, "the cover is delicate"]],
    hills: [0.19, [t => 0.95 * t.green, "there is green in the cover"], [t => 0.60 * t.gold * (0.4 + 0.6 * t.bright), "the cover is sunny and yellow"], [t => 0.35 * t.bright * t.earth, "the cover is warm and light"]],
    desert: [0.02, [t => 0.80 * t.earth * (1 - 0.4 * t.dim), "the cover is warm and sandy"], [t => 0.20 * t.photo * t.earth, "the cover is warm"]]
};

function best(kinds, t, seed) {
    let top = null;
    Object.keys(kinds).forEach((name, i) => {
        const [start, ...reasons] = kinds[name], points = reasons.map(r => r[0](t));
        const chance = Math.abs(Math.sin(seed * 91.7 + i * 12.9898) * 43758.5453) % 1;
        const score = start + points.reduce((s, v) => s + v, 0) + 0.10 * (chance - 0.5);
        const most = Math.max(...points);
        if (!top || score > top.score)
            top = {
                name: name,
                score: score,
                why: most < 0.10 ? "nothing else fits better" : reasons[points.indexOf(most)][1]
            };
    });
    return top;
}

function guess(key) {
    const views = Object.keys(VIEWS);
    let sum = 7;
    for (let i = 0; i < key.length; i++)
        sum = (sum * 31 + key.charCodeAt(i)) % 65521;
    return {
        style: "painted",
        view: views[sum % views.length]
    };
}

function choose(shares) {
    const m = read(shares);
    if (!m)
        return null;
    const t = traits(m), seed = shares.reduce((s, c) => s + c.L, 0);
    const style = best(STYLES, t, seed), view = best(VIEWS, t, seed + 5);
    return {
        style: style.name,
        styleWhy: style.why,
        view: view.name,
        viewWhy: view.why
    };
}
