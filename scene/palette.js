.pragma library

function toLch(c) {
    const f = v => v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
    const r = f(c.r), g = f(c.g), b = f(c.b);
    const l = Math.cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b);
    const m = Math.cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
    const s = Math.cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
    const A = 1.9779984951 * l - 2.428592205 * m + 0.4505937099 * s;
    const B = 0.0259040371 * l + 0.7827717662 * m - 0.808675766 * s;
    return {
        L: 0.2104542553 * l + 0.793617785 * m - 0.0040720468 * s,
        C: Math.hypot(A, B),
        h: (Math.atan2(B, A) * 180 / Math.PI + 360) % 360
    };
}

function linear(L, C, h) {
    const a = C * Math.cos(h * Math.PI / 180), b = C * Math.sin(h * Math.PI / 180);
    const l = Math.pow(L + 0.3963377774 * a + 0.2158037573 * b, 3);
    const m = Math.pow(L - 0.1055613458 * a - 0.0638541728 * b, 3);
    const s = Math.pow(L - 0.0894841775 * a - 1.291485548 * b, 3);
    return [4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s, -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s, -0.0041960863 * l - 0.7034186147 * m + 1.707614701 * s];
}

function color(L, C, h) {
    let rgb = linear(L, C, h);
    for (let i = 0; i < 24 && rgb.some(v => v < -0.001 || v > 1.001); i++) {
        C *= 0.9;
        rgb = linear(L, C, h);
    }
    const g = rgb.map(v => Math.min(1, Math.max(0, v))).map(v => v <= 0.0031308 ? v * 12.92 : 1.055 * Math.pow(v, 1 / 2.4) - 0.055);
    return Qt.rgba(g[0], g[1], g[2], 1);
}

function gap(a, b) {
    const d = Math.abs(a - b) % 360;
    return d > 180 ? 360 - d : d;
}

function turn(from, to, amount) {
    return (from + (((to - from + 540) % 360) - 180) * amount + 360) % 360;
}

function build(colors, strength) {
    const k = strength ?? 1;
    const lch = (colors || []).map(toLch);
    const lively = lch.filter(c => c.L > 0.12 && c.L < 0.96 && c.C > 0.025);
    let base = 215, baseC = 0.045, accent = 48, accentC = 0.13;

    if (lch.length > 0 && lively.length === 0) {
        const mean = lch.reduce((n, c) => n + c.L, 0) / lch.length;
        base = 250;
        baseC = 0.010;
        accent = 70;
        accentC = mean > 0.5 ? 0.045 : 0.065;
    } else if (lively.length > 0) {
        let best = -1;
        for (let h = 0; h < 360; h += 6) {
            const score = lively.reduce((n, c) => n + Math.min(c.C, 0.12) * Math.exp(-Math.pow(gap(c.h, h) / 26, 2)), 0);
            if (score > best) {
                best = score;
                base = h;
            }
        }
        const near = lively.filter(c => gap(c.h, base) < 40);
        baseC = Math.min(0.068, Math.max(0.022, near.reduce((n, c) => n + c.C, 0) / near.length * 0.62));

        let top = null, topScore = -1;
        for (const c of lively) {
            const score = c.C * (0.55 + Math.min(1, gap(c.h, base) / 90)) * (0.4 + Math.min(1, c.L / 0.65));
            if (score > topScore) {
                topScore = score;
                top = c;
            }
        }
        accent = top.h;
        accentC = Math.min(0.165, Math.max(0.085, top.C * 1.05));
        if (gap(accent, base) < 32) {
            const cooler = [(accent + 50) % 360, (accent + 310) % 360].sort((a, b) => gap(a, 255) - gap(b, 255))[0];
            base = cooler;
            baseC *= 0.85;
        }
    }
    baseC *= k;
    accentC *= k;
    const timber = turn(50, accent, 0.45);
    return {
        ambient: [[0.17, 0.70], [0.31, 0.92], [0.50, 0.95], [0.67, 0.75], [0.87, 0.40]].map(s => color(s[0], baseC * s[1], base)),
        glow: [[0.30, 0.55], [0.54, 0.95], [0.73, 1.0], [0.83, 0.82], [0.93, 0.42]].map(s => color(s[0], accentC * s[1], turn(accent, 85, s[0] > 0.8 && gap(accent, 85) < 70 ? 0.25 : 0))),
        wood: [[0.17, 0.25], [0.31, 0.50], [0.46, 0.68], [0.63, 0.75], [0.82, 0.60]].map(s => color(s[0], 0.095 * s[1] * Math.min(1, 0.35 * Math.min(1, k) + accentC * 5), timber)),
    };
}

function lights(colors, strength) {
    const k = Math.min(1, strength ?? 1), out = [];
    const lively = (colors || []).map(toLch).filter(c => c.C > 0.045 && c.L > 0.18).sort((a, b) => b.C * (0.4 + b.L) - a.C * (0.4 + a.L));
    for (const c of lively)
        if (out.length < 3 && out.every(o => gap(o.h, c.h) > 36))
            out.push(c);
    if (out.length === 0)
        return [[0.84, 0.050, 75], [0.80, 0.030, 40], [0.80, 0.025, 255]].map(s => color(s[0], s[1] * k, s[2]));
    for (const side of [30, 330])
        if (out.length < 3)
            out.push({
                C: out[0].C * 0.9,
                h: (out[0].h + side) % 360
            });
    return out.map(c => color(0.72, Math.min(0.19, Math.max(0.10, c.C * 1.25)) * k, c.h));
}

function sample(ramp, t) {
    const x = Math.min(1, Math.max(0, t)) * 4, i = Math.min(3, Math.floor(x)), k = x - i;
    const a = ramp[i], b = ramp[i + 1];
    return Qt.rgba(a.r + (b.r - a.r) * k, a.g + (b.g - a.g) * k, a.b + (b.b - a.b) * k, 1);
}

function tone(palette, t, warm) {
    const x = Math.min(0.9999, Math.max(0, t)) * 4, i = Math.floor(x);
    const at = ramp => ["r", "g", "b"].map(k => ramp[i][k] + (ramp[i + 1][k] - ramp[i][k]) * (x - i));
    const cool = at(palette.ambient), lit = at(palette.glow);
    return Qt.rgba(...cool.map((v, k) => v + (lit[k] - v) * warm), 1);
}
