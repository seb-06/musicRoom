.pragma library

const CODES = {
    clear: 0,
    cloudy: 2,
    overcast: 3,
    fog: 45,
    drizzle: 53,
    rain: 63,
    storm: 95,
    snow: 75
};
const HOUR = 3600000;

function sky(code) {
    const of = extra => Object.assign({
            rain: 0,
            snow: 0,
            fog: 0,
            cloud: 0.35,
            thunder: false
        }, extra);
    if (code === 0 || code === 1)
        return of({ cloud: 0 });
    if (code === 3)
        return of({ cloud: 0.95 });
    if (code === 45 || code === 48)
        return of({ cloud: 0.8, fog: 1 });
    if (code >= 51 && code <= 57)
        return of({ cloud: 0.8, rain: 0.55, fog: 0.15 });
    if ([61, 66, 80].includes(code))
        return of({ cloud: 0.8, rain: 0.8 });
    if ([63, 81].includes(code))
        return of({ cloud: 0.9, rain: 1.2 });
    if ([65, 67, 82].includes(code))
        return of({ cloud: 1, rain: 1.8, fog: 0.15 });
    if ((code >= 71 && code <= 77) || code === 85 || code === 86)
        return of({ cloud: 0.9, snow: [71, 77, 85].includes(code) ? 0.7 : 1, fog: 0.2 });
    if (code >= 95)
        return of({ cloud: 1, rain: 1.8, fog: 0.15, thunder: true });
    return of({});
}

function arc(f) {
    const x = Math.min(1, Math.max(0, f));
    return Qt.point(90 + 760 * x, 330 - 215 * Math.sin(Math.PI * x));
}

function outside(room, local, date) {
    const now = date.getTime();
    const result = sky(room.weather === "local" ? local?.code ?? 2 : CODES[room.weather]);
    result.moon = ((now / 86400000 - 10962.76) / 29.530588853 % 1 + 1) % 1;

    if (room.time !== "local") {
        result.night = { day: 0, dusk: 0.36, night: 1 }[room.time];
        result.orb = room.time === "dusk" ? Qt.point(268, 262) : Qt.point(398, 150);
        return result;
    }
    const midnight = new Date(date.getFullYear(), date.getMonth(), date.getDate()).getTime();
    const rise = local?.rise || midnight + 6.5 * HOUR, set = local?.set || midnight + 19.5 * HOUR;
    const dark = 24 * HOUR - (set - rise);
    result.night = Math.min(1, Math.max(0, 0.5 - Math.min(now - rise, set - now) / 60000 / 80));
    result.orb = now >= rise && now <= set ? arc((now - rise) / (set - rise)) : arc((now > set ? now - set : now - set + 24 * HOUR) / dark);
    return result;
}
