"""A monstera in a clay pot."""
import math

import cairo

from . import canvas
from .canvas import *

AT, HIGH = (-57.2, 20.0), 12.6
LIGHT = (.62, -.78)
EDGE = spline([(0, .05), (.07, -.045), (.20, -.120), (.355, -.115), (.485, -.025), (.550, .13), (.548, .32), (.490, .52), (.385, .70), (.250, .855), (.115, .965), (0, 1.07)], 12)


def lengths(pts):
    out = [0]
    for a, b in zip(pts, pts[1:]):
        out.append(out[-1] + math.dist(a, b))
    return out


RUN = lengths(EDGE)


def edge(t):
    far = min(max(t, 0), 1) * RUN[-1]
    i = next((i for i in range(1, len(RUN)) if RUN[i] >= far), len(RUN) - 1)
    k = (far - RUN[i - 1]) / (RUN[i] - RUN[i - 1])
    return lerp(EDGE[i - 1][0], EDGE[i][0], k), lerp(EDGE[i - 1][1], EDGE[i][1], k)


def between(a, b, k):
    return lerp(a[0], b[0], k), lerp(a[1], b[1], k)


def shorten(pts, by):
    """takes a length off the end"""
    pts = list(pts)
    while len(pts) > 2 and math.dist(pts[-1], pts[-2]) <= by:
        by -= math.dist(pts[-1], pts[-2])
        pts.pop()
    last = math.dist(pts[-1], pts[-2])
    return pts[:-1] + [between(pts[-1], pts[-2], min(.9, by / last))]


def corner(a, b, radius):
    """joins two runs that meet in a corner with a round bend"""
    tip = a[-1]
    a, b = shorten(a, radius), shorten(b[::-1], radius)[::-1]
    p, q = a[-1], b[0]
    return a + [between(between(p, tip, k / 6), between(tip, q, k / 6), k / 6) for k in range(1, 6)] + b


def half(r, cuts):
    """one side of a leaf from the stalk to the tip, with the fingers it is cut into"""
    slits = []
    for i in range(cuts):
        t = lerp(.25, .90, (i + .5) / cuts) + r.uniform(-.018, .018)
        m = edge(t)
        root = (0, min(.90, max(.06, m[1] - lerp(.08, .33, t))))
        slits.append(dict(t=t, root=root, mouth=m, deep=r.uniform(.40, .52) + .06 * t, wide=r.uniform(.018, .030)))
    margin = lambda a, b: [edge(lerp(a, b, i / 14)) for i in range(15)]
    line, holes, at = [], [], 0
    for s in slits:
        gap = s['wide'] * 1.15
        run = margin(at, s['t'] - gap)
        line = corner(line, run, .040) if line else run
        ahead = (edge(s['t'] + gap)[0] - edge(s['t'] - gap)[0], edge(s['t'] + gap)[1] - edge(s['t'] - gap)[1])
        way = (s['mouth'][0] - s['root'][0], s['mouth'][1] - s['root'][1])
        size = math.hypot(*way)
        way = (way[0] / size, way[1] / size)
        off = (-way[1], way[0]) if -way[1] * ahead[0] + way[0] * ahead[1] > 0 else (way[1], -way[0])
        spot = lambda k, w: (lerp(s['root'][0], s['mouth'][0], k) + off[0] * w, lerp(s['root'][1], s['mouth'][1], k) + off[1] * w)
        inner = [(s['deep'] + .05, -.55), (s['deep'], -.36), (s['deep'] - .022, 0), (s['deep'], .36), (s['deep'] + .05, .55)]
        cut = [edge(s['t'] - gap), spot(.80, -.80 * s['wide'])] + [spot(k, w * s['wide']) for k, w in inner] + [spot(.80, .80 * s['wide']), edge(s['t'] + gap)]
        line = corner(line, cut, .040)
        s['inner'], at = spot(s['deep'], 0), s['t'] + gap
        if .3 < s['t'] < .82:
            a, b = r.uniform(.036, .050) / size, r.uniform(.009, .013)
            holes.append([spot(.23 + a * math.cos(v * math.pi / 7), b * math.sin(v * math.pi / 7)) for v in range(14)])
    run = margin(at, 1)
    return (corner(line, run, .040) if line else run), slits, holes


def cast(path, strength, wooden=0):
    """a shadow that only falls on what is already there"""
    base = canvas.sheet.contexts[0]
    base.save()
    base.set_operator(cairo.OPERATOR_ATOP)
    base.new_path()
    path(base)
    base.set_source_rgba(.05, 0, wooden, strength)
    base.fill()
    base.restore()


def together(*shapes):
    def f(c):
        for shape in shapes:
            shape(c)
    return f


def turned(pts, positive):
    area = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(pts, pts[1:] + pts[:1]))
    return pts if (area > 0) == positive else pts[::-1]


def leaf(x, y, length, angle, tone, warm, seed, cuts=5, bend=0.0, tilt=(1, 1), droop=.10):
    r, turn = rng(seed), math.radians(angle)

    def at(u, v):
        v += droop * abs(u)
        a = turn + bend * v
        if abs(bend) < .01:
            cx, cy = math.cos(turn) * v, math.sin(turn) * v
        else:
            cx, cy = (math.sin(a) - math.sin(turn)) / bend, (math.cos(turn) - math.cos(a)) / bend
        w = u * tilt[0 if u > 0 else 1]
        return x + length * (cx - math.sin(a) * w), y + length * (cy + math.cos(a) * w)

    sides = []
    for sign in (1, -1):
        line, slits, holes = half(r, cuts)
        flip = lambda p: (p[0] * sign, p[1])
        sides.append(dict(sign=sign, line=[at(*flip(p)) for p in line], holes=[[at(*flip(p)) for p in h] for h in holes], slits=slits, flip=flip))
    outline = turned(sides[0]['line'] + sides[1]['line'][::-1], True)
    body = together(poly(outline), *(poly(turned(h, False)) for s in sides for h in s['holes']))
    cast(poly([(px - length * .045, py + length * .065) for px, py in outline]), .42)
    middle = [at(0, i / 20 * 1.05) for i in range(21)]
    fill(body, (tone, warm, 0))
    with clip(body):
        for s in sides:
            across = (-math.sin(turn + bend * .4) * s['sign'], math.cos(turn + bend * .4) * s['sign'])
            lit = across[0] * LIGHT[0] + across[1] * LIGHT[1]
            here = lambda more, k=1: (max(.03, tone + .045 * lit + more), min(1, max(0, warm * (1 + .55 * lit) * k)), 0)
            blade = poly(s['line'] + middle[::-1])
            fill(blade, lin(*at(0, 0), *at(0, 1), (0, here(-.045)), (.45, here(0)), (1, here(.030))), False)
            stops_ = [dict(t=0, root=(0, .05), inner=(.02, .02))] + s['slits'] + [dict(t=1, root=(0, .97), inner=(0, 1.0))]
            for a, b in zip(stops_, stops_[1:]):
                mid = (a['t'] + b['t']) / 2 if a['t'] > 0 else lerp(a['t'], b['t'], .62)
                m = edge(mid)
                root = (0, min(.94, max(.05, m[1] - lerp(.08, .33, mid))))
                shade_ = [root] + [edge(lerp(mid, b['t'], i / 8)) for i in range(9)] + [b['inner'], b['root']]
                fill(poly([at(*s['flip'](p)) for p in shade_]), here(-.10)[:2] + (0, .42), False)
                rib = [between(root, m, k / 8) for k in range(9)]
                rib = [(p[0], p[1] - .035 * math.sin(k / 8 * math.pi)) for k, p in enumerate(rib)]
                fill(taper([at(*s['flip'](p)) for p in rib], [length * lerp(.013, .003, k / 8) for k in range(9)]), here(.115) + (.75,), False)
        fill(taper(middle, [length * lerp(.028, .006, i / 20) for i in range(21)]), (min(1, tone + .19), warm, 0), False)
        glint(outline, tone, warm, length)


def glint(outline, tone, warm, length):
    """a thin light along the edges that face the lamp"""
    n, run, runs = len(outline), [], []
    for i in range(n):
        (ax, ay), (bx, by) = outline[i], outline[(i + 1) % n]
        d = math.dist((ax, ay), (bx, by)) or 1
        if ((by - ay) * LIGHT[0] - (bx - ax) * LIGHT[1]) / d > .30:
            run = run or [(ax, ay)]
            run.append((bx, by))
        elif run:
            runs.append(run)
            run = []
    if run:
        runs.append(run)
    for run in runs:
        long = lengths(run)[-1]
        if long > length * .05:
            count = len(run)
            fill(taper(run, [max(1.0, length * .026 * math.sin(math.pi * (i + .6) / (count + .2)) ** .6) for i in range(count)]), (min(1, tone + .25), min(1, warm * 1.5 + .10), 0, .9), False)


def stalk(a, b, bow, width, tone, warm):
    mid = (lerp(a[0], b[0], .45) + bow[0], lerp(a[1], b[1], .55) + bow[1])
    pts = [((1 - t) ** 2 * a[0] + 2 * t * (1 - t) * mid[0] + t * t * b[0], (1 - t) ** 2 * a[1] + 2 * t * (1 - t) * mid[1] + t * t * b[1]) for t in (i / 24 for i in range(25))]
    widths = [width * lerp(1.25, .62, i / 24) for i in range(25)]
    fill(taper(pts, widths), (tone, warm, 0))
    fill(taper([(px + w * .22, py) for (px, py), w in zip(pts, widths)], [w * .30 for w in widths]), (tone + .13, min(1, warm * 1.4 + .04), 0, .8), False)


# joint of the blade, seen from the earth: right, up, length, direction, tone, warmth, seed, fingers, bend, tilt
BACK = [
    ((-78, 372), 176, 106, .135, .03, 4, 6, .22, (.98, .80)),
    ((176, 300), 150, 42, .185, .12, 9, 5, .38, (.74, 1)),
    ((66, 396), 182, 70, .165, .08, 2, 6, .20, (.80, 1)),
    ((-150, 236), 150, 152, .130, .02, 7, 5, -.34, (1, .72)),
]
FRONT = [
    ((-92, 252), 164, 124, .190, .05, 12, 5, -.16, (1, .84)),
    ((132, 226), 146, 54, .250, .20, 15, 5, .26, (.86, 1)),
    ((14, 300), 180, 92, .225, .12, 21, 6, .10, (.92, 1)),
    ((-76, 118), 96, 146, .215, .06, 30, 3, -.30, (1, .82)),
    ((84, 116), 88, 30, .275, .22, 33, 0, .45, (.84, 1)),
]


def pot():
    x, z = AT

    def clay(dark, warm=1.0):
        def paint(up, left, right):
            t = lambda tone, w: wood(min(1, max(.04, tone + dark + .16 * max(0, up))), w * warm)
            return lin(left, 0, right, 0, (0, t(.20, .06)), (.10, t(.25, .10)), (.50, t(.38, .26)), (.78, t(.58, .50)), (.90, t(.52, .42)), (1, t(.36, .24)))
        return paint
    cx, cy, rx, ry = hoop(x, 0, z, 9.2)
    fill(ell(cx - 12, cy + 5, rx * 1.10, ry * 1.12), wood(.05) + (.42,))
    lathe(x, z, [(0, 6.6), (.3, 7.6)] + round_off(1.3, 8.7, .25, 4), clay(.02))
    fill(ell(*hoop(x, 1.1, z, 7.7)), wood(.14, .05))
    fill(ell(*hoop(x, 1.0, z, 6.6)), wood(.07))
    wall = lambda y: 5.5 + 1.9 * (max(0, y - .8) / 11) ** .86
    lathe(x, z, [(y, wall(y)) for y in np.linspace(.8, 11, 6)], clay(0))
    r = rng(5)
    for _ in range(46):
        k, y = r.uniform(12, 168), r.uniform(1.8, 10.2)
        fill(ell(*bow(hoop(x, y, z, wall(y)), k, k, 1)[0], r.uniform(1.5, 6), r.uniform(.5, 1.0)), wood(r.choice((.18, .24, .66)), .2) + (r.uniform(.08, .24),), False)
    for y in (3.9, 4.6):
        groove = hoop(x, y, z, wall(y))
        fill(taper(bow(groove, 4, 176), [2.4] * 40), wood(.15, .05) + (.55,), False)
        fill(taper([(px, py + 1.9) for px, py in bow(groove, 4, 120)], [1.2] * 40), wood(.76, .55) + (.45,), False)
    shade_ = lambda y: bow(hoop(x, y, z, wall(y)), 0, 180)
    fill(poly(shade_(10.6) + shade_(8.6)[::-1]), wood(.08, .02) + (.42,), False)
    lathe(x, z, [(9.9, 7.7), (10.1, 8.05)] + round_off(HIGH, 8.2, .22, 5), clay(.05), wood(.66, .50))
    fill(ell(*hoop(x, HIGH, z, 7.1)), wood(.13, .04))
    soil = hoop(x, HIGH - 1.0, z, 6.9)
    with clip(ell(*hoop(x, HIGH, z, 7.1))):
        fill(ell(*soil), wood(.085))
        for _ in range(80):
            k, d = r.uniform(0, 2 * math.pi), math.sqrt(r.uniform(0, 1))
            fill(ell(soil[0] + soil[2] * d * math.cos(k), soil[1] + soil[3] * d * math.sin(k), r.uniform(1, 3.6), r.uniform(.7, 1.8)), wood(r.choice((.04, .15, .22)), .06) + (.8,), False)
    lit = bow(hoop(x, HIGH, z, 7.95), -28, 78)
    fill(taper(lit, [3.4 * math.sin(math.pi * (i + .5) / 40) + .3 for i in range(40)]), wood(.94, .66), False)


def monstera():
    x, y, _, _ = hoop(AT[0], HIGH - 1.0, AT[1], 1)
    pot()
    r = rng(17)
    place = lambda joint: (x + joint[0], y - joint[1])
    for joint, *_ in BACK:
        root = (x + joint[0] * .10 + r.uniform(-8, 8), y + r.uniform(-7, 1))
        stalk(root, place(joint), (joint[0] * -.28, -26), 7.0, .115, .02)
    for joint, *rest in BACK:
        leaf(*place(joint), *rest)
    for joint, *_ in FRONT:
        root = (x + joint[0] * .14 + r.uniform(-9, 9), y + r.uniform(0, 9))
        stalk(root, place(joint), (joint[0] * -.24, -18), 7.6, .165, .06)
    for joint, *rest in FRONT:
        leaf(*place(joint), *rest)
