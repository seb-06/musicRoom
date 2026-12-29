.pragma library

// camera ------------------------------------------------------------------

// where a point of the room is in the picture, and how large a centimetre is there
function see(camera, x, y, z) {
    const dx = x - camera.eye[0], dy = y - camera.eye[1], dz = z - camera.eye[2];
    const depth = dz * camera.cos - dy * camera.sin;
    return {
        x: camera.centre[0] + camera.focal * dx / depth,
        y: camera.centre[1] - camera.focal * (dy * camera.cos + dz * camera.sin) / depth,
        size: camera.focal / depth
    };
}

// the spot on the table behind a point of the picture
function table(camera, px, py) {
    const s = (px - camera.centre[0]) / camera.focal, t = (py - camera.centre[1]) / camera.focal;
    const far = camera.eye[1] / (t * camera.cos + camera.sin);
    return {
        x: camera.eye[0] + far * s,
        z: camera.eye[2] + far * (camera.cos - t * camera.sin)
    };
}

// steps -------------------------------------------------------------------

const ORDER = {
    back: 0,
    front: 0.25,
    farBack: 0.5,
    farFront: 0.75
};
const SWING = 0.36;

function ease(t) {
    const k = Math.min(1, Math.max(0, t));
    return k * k * (3 - 2 * k);
}

// A walk counts in full cycles of all four legs. A paw stays where it was put down until its next turn.
function walk(distance, stride) {
    const far = Math.max(0.05, Math.abs(distance) / stride), ramp = Math.min(1, far), stop = far + ramp;
    const share = t => t <= 0 ? 0 : t >= stop ? 1 : t < ramp ? t * t / (2 * ramp * far) : t > stop - ramp ? 1 - (stop - t) * (stop - t) / (2 * ramp * far) : (t - ramp / 2) / far;
    const steps = {};
    let end = stop;
    for (const leg in ORDER) {
        const own = steps[leg] = [];
        for (let from = 0, start = ORDER[leg]; from < 1; start++) {
            const down = start + SWING, middle = down + (1 - SWING) / 2;
            const to = middle > stop - 0.35 ? 1 : share(middle);
            own.push({
                start: start,
                down: down,
                from: from,
                to: to
            });
            from = to;
            end = Math.max(end, down);
        }
    }
    return {
        end: end,
        share: share,
        steps: steps
    };
}

// where a leg is: the share of the way its paw has covered, how high it is and how much it tips
function step(plan, leg, t) {
    let at = 0;
    for (const s of plan.steps[leg]) {
        if (t < s.start)
            break;
        if (t < s.down) {
            const k = (t - s.start) / (s.down - s.start), size = Math.min(1, Math.abs(s.to - s.from) * 40 + 0.35);
            return {
                at: s.from + (s.to - s.from) * ease(k),
                high: Math.sin(Math.PI * Math.pow(k, 0.8)) * size,
                tip: (k < 0.6 ? -Math.sin(Math.PI * k / 0.6) : 0.45 * Math.sin(Math.PI * (k - 0.6) / 0.4)) * size
            };
        }
        at = s.to;
    }
    return {
        at: at,
        high: 0,
        tip: 0
    };
}

// figure ------------------------------------------------------------------

// flat transforms as [a, b, c, d, e, f]: x' = a x + c y + e, y' = b x + d y + f
function times(m, n) {
    return [m[0] * n[0] + m[2] * n[1], m[1] * n[0] + m[3] * n[1], m[0] * n[2] + m[2] * n[3], m[1] * n[2] + m[3] * n[3], m[0] * n[4] + m[2] * n[5] + m[4], m[1] * n[4] + m[3] * n[5] + m[5]];
}

function on(m, p) {
    return [m[0] * p[0] + m[2] * p[1] + m[4], m[1] * p[0] + m[3] * p[1] + m[5]];
}

// moves the point from onto to, turned by an angle around it
function pin(from, to, angle, wide, tall) {
    const c = Math.cos(angle), s = Math.sin(angle), w = wide ?? 1, h = tall ?? 1;
    return [c * w, s * w, -s * h, c * h, to[0] - c * w * from[0] + s * h * from[1], to[1] - s * w * from[0] - c * h * from[1]];
}

function heading(a, b) {
    return Math.atan2(b[1] - a[1], b[0] - a[0]);
}

function turned(v, angle) {
    const c = Math.cos(angle), s = Math.sin(angle);
    return [c * v[0] - s * v[1], s * v[0] + c * v[1]];
}

// the joint between a and b for two bones
function bend(a, b, upper, lower, side) {
    const far = Math.hypot(b[0] - a[0], b[1] - a[1]) || 1, d = Math.min(far, (upper + lower) * 0.9995);
    const x = (b[0] - a[0]) / far, y = (b[1] - a[1]) / far;
    const along = (upper * upper - lower * lower + d * d) / (2 * d), off = Math.sqrt(Math.max(0, upper * upper - along * along)) * side;
    return [a[0] + x * along - y * off, a[1] + y * along + x * off];
}

const ARM = [36, 40], THIGH = [44.7, 37.7];

/* How every part lies for a pose, in units with the ground at 0 and the head on the left:
   front, rear  how far he has got up at each end, 0 to 1
   bob, nod     the body a little higher, or turned
   paws         x, y, tip of each foot
   neck         [angle, length] when nothing pulls, goal and pull for a point the mouth goes to
   head, mouth, ear, tag, tail   angles; the mouth 0 to 1
   reach is how far the neck stretches, lobe where the ear hangs */
function pose(rig, s) {
    const j = rig.joints, high = rig.ground - rig.floor, out = {};
    const mid = [(j.shoulder[0] + j.hip[0]) / 2, (j.shoulder[1] + j.hip[1]) / 2];
    const tilt = Math.atan2((s.front - s.rear) * high, j.hip[0] - j.shoulder[0]) + s.nod;
    const trunk = out.trunk = pin(mid, [mid[0], mid[1] - rig.floor - high * (s.front + s.rear) / 2 - s.bob], tilt);

    for (const far of [false, true]) {
        const name = part => far ? "far-" + part : part;
        const fore = s.paws[far ? "farFront" : "front"], hind = s.paws[far ? "farBack" : "back"];
        const wrist = turned([j.wrist[0] - j.front[0], j.wrist[1] - j.front[1]], fore.tip).map((v, i) => v + [fore.x, fore.y][i]);
        const elbow = bend(on(trunk, j.shoulder), wrist, ARM[0], ARM[1], -1);
        out[name("forearm")] = pin(j.wrist, wrist, heading(elbow, wrist) - heading(j.elbow, j.wrist));
        out[name("paw")] = pin(j.front, [fore.x, fore.y], fore.tip);
        const hock = turned([j.hock[0] - j.back[0], j.hock[1] - j.back[1]], hind.tip).map((v, i) => v + [hind.x, hind.y][i]);
        const hip = on(trunk, j.hip), knee = bend(hip, hock, THIGH[0], THIGH[1], 1);
        if (!far)
            out.haunch = pin(j.hip, hip, heading(hip, knee) - heading(j.hip, j.knee));
        out[name("shank")] = pin(j.hock, hock, heading(knee, hock) - heading(j.knee, j.hock));
        out[name("foot")] = pin(j.back, [hind.x, hind.y], hind.tip);
    }

    const throat = on(trunk, j.throat);
    let nape = [throat[0] - Math.cos(s.neck[0]) * s.neck[1], throat[1] - Math.sin(s.neck[0]) * s.neck[1]];
    if (s.pull > 0) {
        const jaws = turned([j.mouth[0] - j.skull[0], j.mouth[1] - j.skull[1]], s.head);
        nape = nape.map((v, i) => v + (s.goal[i] - jaws[i] - v) * s.pull);
    }
    const rest = Math.hypot(j.nape[0] - j.throat[0], j.nape[1] - j.throat[1]), long = Math.hypot(nape[0] - throat[0], nape[1] - throat[1]);
    out.reach = long / rest;
    const home = heading(j.throat, j.nape), slim = 0.5 + 0.5 * ease((long - 20) / 26);
    out.neck = times(pin([0, 0], throat, heading(throat, nape), long / rest, slim), pin(j.throat, [0, 0], -home));
    out.tag = pin([0, 0], on(out.neck, j.collar), s.tag);

    const head = out.head = out.eye = out.lid = pin(j.skull, nape, s.head);
    out.jaw = times(head, pin(j.cheek, j.cheek, 0.07 - 0.36 * s.mouth));
    out.ear = times(head, pin(j.lobe, j.lobe, s.ear - s.head));
    out.tail = pin(j.rump, on(trunk, j.rump), tilt + s.tail);
    out.lobe = on(head, j.lobe);
    return out;
}
