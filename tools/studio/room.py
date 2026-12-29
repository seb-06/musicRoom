import math

from . import canvas
from .canvas import *

FRONT, BACK = -41.0, 35.0


def add_light(x, y, rx, ry, strength):
    base = canvas.sheet.contexts[0]
    base.save()
    base.translate(x, y)
    base.scale(rx, ry)
    base.set_source(rad(0, 0, 1, (0, (.62, 1, .7, .30 * strength)), (.5, (.55, 1, .7, .13 * strength)), (1, (.5, 1, .7, 0))))
    base.arc(0, 0, 1, 0, 7)
    base.fill()
    base.restore()


# windows


def window_cabin():
    def beam(x0, x1, x2, x3):
        fill(rect(x0, 0, x1 - x0, 640), lin(0, 0, 0, 620, (0, wood(.20, .10)), (.5, wood(.17)), (1, wood(.13))))
        fill(rect(x1, 0, x2 - x1, 640), wood(.09))
        fill(rect(x2, 0, x3 - x2, 640), lin(0, 0, 0, 620, (0, wood(.32, .25)), (.6, wood(.25, .05)), (1, wood(.2))))
    beam(896, 914, 918, 926)
    beam(-30, 10, 13, 20)
    beam(1896, 1904, 1908, 1930)
    fill(rect(0, 0, 1920, 34), lin(0, 0, 0, 34, (0, wood(.10)), (1, wood(.16, .06))))
    fill(rect(0, 34, 1920, 6), wood(.30, .16))


def window_steel():
    def bar(x, w):
        fill(rect(x, 0, w, 640), (.07, 0, .1))
        fill(rect(x + w * .30, 0, w * .26, 640), (.16, 0, .1))
        fill(rect(x + w - 2.4, 0, 2.4, 640), lin(0, 0, 0, 620, (0, (.46, .30, 0)), (.6, (.30, .08, 0)), (1, (.22, 0, 0))))

    def rail(x0, x1, y, h):
        fill(rect(x0, y, x1 - x0, h), (.07, 0, .1))
        fill(rect(x0, y + h - 2.2, x1 - x0, 2.2), (.30, .12, 0))
    for y in (212, 418):
        rail(0, 910, y, 8)
        rail(1640, 1920, y, 8)
    for x in (302, 606, 1640):
        bar(x, 9)
    bar(902, 18)
    bar(-4, 18)
    bar(1906, 18)
    rail(0, 1920, 0, 26)
    for x in (12, 911, 1912):
        for y in range(52, 600, 92):
            fill(ell(x, y, 2.4, 2.4), (.34, .06, 0))


def window_panorama():
    fill(rect(0, 0, 1920, 15), lin(0, 0, 0, 15, (0, (.09, 0, .3)), (1, (.14, .03, .3))))
    fill(rect(0, 15, 1920, 2.4), (.36, .16, .3))
    for x, w, edge in ((0, 10, 10), (1910, 10, 1908)):
        fill(rect(x, 0, w, 640), (.10, 0, .3))
        fill(rect(edge, 0, 2.2, 640), (.28, .08, .3))


# sideboard


def table():
    sill = P(0, 0, BACK)[1]
    fill(rect(0, sill - 46, 1920, 50), lin(0, sill - 46, 0, sill, (0, wood(.24, .04)), (.18, wood(.24, .04)), (.2, wood(.12)), (1, wood(.10))))
    top = [P(-120, 0, FRONT), P(120, 0, FRONT), P(120, 0, BACK), P(-120, 0, BACK)]
    fill(poly(top), lin(0, top[2][1], 0, top[0][1], (0, wood(.36, .05)), (.45, wood(.30, .02)), (1, wood(.25))))
    with clip(poly(top)):
        r = rng(3)
        for _ in range(330):
            z, x, length, a, f = r.uniform(FRONT, BACK), r.uniform(-70, 60), r.uniform(6, 46), r.uniform(.05, .6), r.uniform(0, 6)
            pts = [P(x + length * i / 8, 0, z + a * .5 * math.sin(f + i * .7)) for i in range(9)]
            stroke(curve(pts), wood(r.choice((.20, .22, .42)), .02) + (r.uniform(.25, .6),), r.uniform(.8, 2.4))
        for z in (-22, -2.5, 17):
            stroke(line(P(-120, 0, z), P(120, 0, z)), wood(.13), 2.2)
            stroke(line(P(-120, 0, z - .22), P(120, 0, z - .22)), wood(.40, .05), 1.1)
    edge = P(0, 0, FRONT)[1]
    fill(rect(0, edge, 1920, 13), wood(.40, .06))
    fill(rect(0, edge + 13, 1920, 1080 - edge - 13), lin(0, edge + 13, 0, 1080, (0, wood(.10)), (.12, wood(.17)), (1, wood(.12))))
    for x in (300, 960, 1620):
        stroke(line((x, edge + 16), (x, 1080)), wood(.07), 4)
        stroke(line((x + 4, edge + 18), (x + 4, 1080)), wood(.24), 1.4)


# lamps


def lamps_globes():
    top = [P(-120, 0, FRONT), P(120, 0, FRONT), P(120, 0, BACK), P(-120, 0, BACK)]
    with clip(poly(top)):
        add_light(1640, 760, 560, 230, 1.1)
        add_light(620, 690, 420, 150, .6)
    fill(ell(1664, 238, 58, 58), (.86, 1, 0, .20), mark=False)
    fill(ell(560, 34, 98, 98), (.86, 1, 0, .14), mark=False)
    for x, y, r in ((1772, 214, 76), (640, 6, 112)):
        stroke(line((x, 0), (x, y - r)), (.10, 0, .4), 3.4)
        fill(ell(x, y, r * 3.6, r * 3.6), rad(x, y, r * 3.6, (0, (.95, 1, 0, .34)), (.3, (.9, 1, 0, .22)), (1, (.8, 1, 0, 0))), mark=False)
        fill(ell(x, y, r, r), rad(x - r * .1, y + r * .2, r * 1.15, (0, (1, 1, 0)), (.55, (.93, 1, 0)), (1, (.78, 1, 0))), mark=GLOBE)
        fill(poly([(x - r * .2, y - r * 1.10), (x + r * .2, y - r * 1.10), (x + r * .26, y - r * .93), (x - r * .26, y - r * .93)]), wood(.24, .2))


def lamps_string():
    top = [P(-120, 0, FRONT), P(120, 0, FRONT), P(120, 0, BACK), P(-120, 0, BACK)]
    with clip(poly(top)):
        add_light(960, 700, 1100, 170, .55)
    anchors = [(-60, 30, 62), (296, 30, 74), (612, 30, 66), (911, 30, 40), (1276, 30, 38), (1644, 30, 66), (1980, 30, 0)]
    bulbs = []
    for (x0, y0, sag), (x1, y1, _) in zip(anchors, anchors[1:]):
        pts = [(lerp(x0, x1, i / 24), lerp(y0, y1, i / 24) + sag * 4 * (i / 24) * (1 - i / 24)) for i in range(25)]
        stroke(poly(pts, False), (.12, 0, .3), 2.4)
        fill(ell(x0, y0, 4, 4), (.14, 0, .3))
        n = round((x1 - x0) / 56)
        bulbs += [pts[round(24 * (i + .5) / n)] for i in range(n)]
    for x, y in bulbs:
        fill(ell(x, y + 15, 46, 46), rad(x, y + 15, 46, (0, (.95, 1, 0, .42)), (.3, (.9, 1, 0, .20)), (1, (.8, 1, 0, 0))), mark=False)
    for x, y in bulbs:
        fill(rect(x - 3, y - 1, 6, 8), (.14, 0, .3))
        fill(smooth([(x - 3.4, y + 6), (x + 3.4, y + 6), (x + 7.4, y + 15), (x, y + 24), (x - 7.4, y + 15)]), rad(x, y + 16, 11, (0, (1, 1, 0)), (1, (.86, 1, 0))), mark=GLOBE)


# sleeves leaning on the glass


def leaning(xc, z, size, lean, yaw, roll=0):
    a, w, k = math.radians(lean), math.radians(yaw), math.radians(roll)
    corners = []
    for u, v in ((-.5, 1), (.5, 1), (.5, 0), (-.5, 0)):
        x, y = u * size, v * size
        corners.append((x * math.cos(k) + y * math.sin(k), -x * math.sin(k) + y * math.cos(k)))
    low = min(y for _, y in corners)
    return [(xc + x * math.cos(w), (y - low) * math.cos(a) + .05, z + (y - low) * math.sin(a) + x * math.sin(w)) for x, y in corners]


SLEEVES = [leaning(-27.4, 21.0, 31, 13, -7), leaning(-20.4, 24.6, 31, 11, -4.5, 1.8), leaning(-14.2, 27.6, 31, 9, -2, 3.8)]
PLAIN = ((.30, .10), (.46, .40), (.30, .05))


def sleeves(count):
    fl, fr = SLEEVES[0][3], SLEEVES[count - 1][2]
    fill(P3([(fl[0] - 1, 0, fl[2] - 7), (SLEEVES[0][2][0] + 7, 0, SLEEVES[0][2][2] - 8), (fr[0] + 7, 0, fr[2] - 4), (fr[0] + 5, 0, fr[2] + 1), fl]), wood(.05) + (.45,))
    for i in reversed(range(count)):
        (tone, warm), (a, b, c, d) = PLAIN[i], (P(*p) for p in SLEEVES[i])
        if i < count - 1:
            with clip(poly([P(*p) for p in SLEEVES[i + 1]])):
                for k in range(14):
                    g = 2 + k * 2.2
                    darken(poly([(a[0] - 40, a[1] - g * .5), (b[0] + g, b[1] - g * .4), (c[0] + g, c[1]), (d[0] - 40, d[1])]), .045)
        fill(poly([a, b, c, d]), (tone, warm, 0), mark=COVER)
        stroke(line(a, b), (min(1, tone + .34), warm, 0), 1.6)
        stroke(line(b, c), (max(0, tone - .16), 0, .2), 2.4)


# turntable

TX, DECK = 10.5, 8.2
LEFT, RIGHT, NEAR, FAR = TX - 24, TX + 24, -19.0, 18.5
SPINDLE = (TX - 5.0, 11.4, 0.4)
RADIUS = 15.2
PIVOT = (TX + 18.2, 10.6)
FINISH = {
    'walnut': dict(front=(wood(.24, .05), wood(.32, .16), wood(.44, .42)), top=((.34, .02, .28), (.42, .06, .25), (.58, .30, .25)), rim=(.74, .35, .4), grain=True),
    'oak': dict(front=(wood(.40, .04), wood(.50, .14), wood(.64, .36)), top=(wood(.46, .03), wood(.55, .10), wood(.70, .30)), rim=wood(.86, .35), grain=True, boards=True),
    'white': dict(front=((.62, .04, .1), (.72, .10, .1), (.86, .32, .1)), top=((.80, .03, .08), (.87, .08, .06), (.95, .26, .04)), rim=(1, .3, 0)),
    'black': dict(front=((.07, 0, .1), (.10, .03, .1), (.17, .22, .1)), top=((.12, 0, .1), (.17, .04, .1), (.27, .26, .1)), rim=(.55, .35, .1)),
}


def turntable(finish):
    style = FINISH[finish]
    shadow([(LEFT - 5, 0, NEAR - 5), (RIGHT - 1, 0, NEAR - 4), (RIGHT + 1, 0, FAR), (LEFT - 4, 0, FAR)], .62, 6)
    for x in (LEFT + 5, RIGHT - 5):
        dome(x, 0, NEAR + 4, 2.7, 1.5, (.07, 0, .2), (.1, 0, .2))
        fill(circ(x, .5, NEAR + 4, 2.75), (.20, .06, .2, .5))
    deck, floor = rounded(LEFT, RIGHT, NEAR, FAR, DECK, 1.6), rounded(LEFT, RIGHT, NEAR, FAR, 1.3, 1.6)
    body = hull([P(*p) for p in deck + floor])
    a, b, c = style['front']
    x0, x1 = P(LEFT, DECK, NEAR)[0], P(RIGHT, DECK, NEAR)[0]
    fill(poly(body), lin(x0, 0, x1, 0, (0, (a[0] * .55, 0, a[2])), (.018, (a[0] * .82, a[1], a[2])), (.045, a), (.55, b), (.955, c), (.985, (c[0] * .86, c[1] * .7, c[2])), (1, (c[0] * .6, c[1] * .3, c[2]))))
    with clip(poly(body)):
        if style.get('grain'):
            r = rng(12)
            for _ in range(80):
                y, x, length = r.uniform(1.4, DECK), r.uniform(LEFT - 4, RIGHT - 5), r.uniform(5, 26)
                pts = [P(x + length * i / 6, y + .09 * math.sin(i + x), NEAR) for i in range(7)]
                stroke(curve(pts), (max(.05, b[0] + r.choice((-.16, -.12, .18))), .1, 1, .45), r.uniform(.8, 2.2))
        low = P(0, 1.3, NEAR)[1]
        fill(rect(x0 - 20, low - 26, x1 - x0 + 40, 30), lin(0, low - 26, 0, low, (0, wood(.03) + (0,)), (1, wood(.03) + (.5,))))
    top = style['top']
    fill(P3(deck), lin(*P(LEFT, DECK, NEAR), *P(RIGHT, DECK, FAR), (0, top[0]), (.5, top[1]), (1, top[2])))
    if style.get('boards'):
        with clip(P3(deck)):
            r = rng(8)
            for _ in range(150):
                z, x, length = r.uniform(NEAR, FAR), r.uniform(LEFT - 6, RIGHT - 4), r.uniform(5, 24)
                stroke(curve([P(x + length * i / 6, DECK, z + .12 * math.sin(i + x)) for i in range(7)]), wood(top[1][0] + r.choice((-.13, -.09, .14)), .06) + (r.uniform(.25, .5),), r.uniform(.8, 1.9))
    front = [p for p in deck if p[2] <= NEAR + 1.6]
    front.sort(key=lambda p: p[0])
    stroke(poly([P(*p) for p in front], False), style['rim'], 2.4)
    stroke(P3(rounded(LEFT + .5, RIGHT - .5, NEAR + .5, FAR - .5, DECK, 1.4)), (min(1, top[1][0] + .20), .16, .2, .5), 1.3)

    rx, ry, rz = SPINDLE
    for i in range(5):
        fill(circ(rx - 1.4 + i * .25, DECK + .02, rz - 1.6 + i * .2, 16.6 - i * .25), (.08, 0, .2, .16))
    for k in range(12):
        fill(circ(rx, DECK + .3 + (ry - DECK - .5) * k / 11, rz, 15.7), (.36, .02, .05))
    arc = lambda y, r, a0, a1, n=90: [P(rx + r * math.cos(a), y, rz + r * math.sin(a)) for a in np.linspace(a0, a1, n)]
    upper, lower = arc(ry - .2, 15.7, math.pi, 2 * math.pi), arc(DECK + .3, 15.7, 2 * math.pi, math.pi)
    fill(poly(upper + lower), lin(upper[0][0], 0, upper[-1][0], 0, (0, (.30, 0, .05)), (.16, (.62, .04, 0)), (.30, (.36, 0, .05)), (.62, (.50, .15, 0)), (.80, (.90, .55, 0)), (.90, (.62, .40, 0)), (1, (.36, .1, 0))))
    for a in np.linspace(math.pi * 1.02, math.pi * 1.98, 74):
        x, y = P(rx + 15.7 * math.cos(a), DECK + 1.1, rz + 15.7 * math.sin(a))
        fill(ell(x, y, 2.3, 1.7), (.16, 0, .1, .8))
    fill(circ(rx, ry - .2, rz, 15.7), (.66, .12, 0))
    fill(circ(rx, ry - .1, rz, 15.35), (.10, 0, 0))

    metal = (.24, .03, .1) if finish != 'white' else (.56, .06, .05)
    px, pz = PIVOT
    fill(circ(px - .5, DECK + .02, pz - .6, 5.0), (.08, 0, .2, .45))
    dome(px, DECK, pz, 4.4, 1.3, metal, (metal[0] + .16, .14, .1), (.72, .45, .1), 6)
    x, z = LEFT + 4.2, NEAR + 4.2
    fill(circ(x - .2, DECK + .02, z - .3, 2.2), (.08, 0, .2, .5))
    dome(x, DECK, z, 1.9, .6, (.40, .05, .1), (.66, .22, .05), (.86, .4, 0), 4)
    for i, warm in ((0, .9), (1, 0)):
        x = LEFT + 8.2 + i * 2.5
        fill(P3(rounded(x - .95, x + .95, NEAR + 2.9, NEAR + 4.5, DECK + .02, .3)), (.10, 0, .2, .6))
        fill(P3(rounded(x - .85, x + .85, NEAR + 3.1, NEAR + 4.6, DECK + .3, .3)), (.62 if warm else .50, warm, .05))
    x = RIGHT - 3.4
    fill(P3(rounded(x - .35, x + .35, NEAR + 2.4, NEAR + 13.4, DECK + .02, .3)), (.10, 0, .2))
    for i in range(9):
        stroke(line(P(x + 1.1, DECK, NEAR + 2.8 + i * 1.28), P(x + (2.1 if i % 4 == 0 else 1.6), DECK, NEAR + 2.8 + i * 1.28)), (.75 if finish != 'white' else .40, .2, .1, .8), 1.2)
    box(x - 1.2, x + 1.2, DECK, DECK + .9, NEAR + 7.0, NEAR + 8.6, (.80, .40, 0), (.45, .2, .1))


# mug

MUG = (1716.0, 880.0)


def mug():
    x, y = MUG
    r, h = 45.0, 92.0
    for i in range(18):
        k = i / 18
        fill(ell(x - 26 + 12 * k, y + h + 2, 78 - 34 * k, 24 - 10 * k), wood(.05) + (.055,))
    stroke(ell(x + r + 4, y + 44, 19, 24), (.62, .40, .05), 10)
    stroke(ell(x + r + 4, y + 44, 19, 24), (.86, .60, .05), 2)

    def body(c):
        c.move_to(x - r, y)
        c.line_to(x - r + 5, y + h - 10)
        c.curve_to(x - r + 8, y + h + 16, x + r - 8, y + h + 16, x + r - 5, y + h - 10)
        c.line_to(x + r, y)
        c.close_path()
    fill(body, lin(x - r, 0, x + r, 0, (0, (.46, .06, .05)), (.5, (.64, .16, .05)), (1, (.90, .48, 0))))
    fill(ell(x, y, r, 17), (.93, .35, 0))
    fill(ell(x, y + 2, r - 5, 13.5), wood(.20, .08))
    fill(ell(x - 6, y + 5, r - 17, 8), wood(.34, .14))


# books


def books():
    def book(x0, x1, y0, y1, z0, z1, front, cover):
        box(x0, x1, y0, y1, z0, z1, cover, front, (front[0] * .72, front[1] * .55, front[2]))
        a, b = (x0 + .7, y0 + .42), (x1 - .35, y1 - .42)
        fill(P3([(a[0], a[1], z0), (b[0], a[1], z0), (b[0], b[1], z0), (a[0], b[1], z0)]), (.78, .16, .3))
        for k in (.3, .55, .8):
            y = lerp(a[1], b[1], k)
            stroke(line(P(a[0] + .3, y, z0), P(b[0] - .3, y, z0)), (.62, .14, .3, .7), 1)
        stroke(line(P(x0, y1, z0), P(x1, y1, z0)), (min(1, cover[0] + .2), cover[1], .1, .8), 1.4)
    shadow([(41, 0, 6), (67, 0, 6), (67, 0, 27), (41, 0, 27)], .5, 5)
    book(42.5, 66, 0, 2.6, 8, 25, (.30, .05, .1), (.36, .05, .1))
    book(44, 65, 2.6, 4.7, 9, 25, (.48, .50, .1), (.56, .52, .1))


# plant


def plant():
    def leaf(x, y, length, ang, tone, g):
        half = [(0, 0), (.20, -.10), (.42, -.06), (.52, .16), (.50, .40), (.38, .64), (.20, .84), (0, 1.0)]

        def at(t):
            i = min(int(t * 7), 6)
            k = t * 7 - i
            a, b = half[i], half[i + 1]
            k = k * k * (3 - 2 * k) * .4 + k * .6
            return lerp(a[0], b[0], k), lerp(a[1], b[1], k)

        def side(sign):
            pts = []
            for i in range(45):
                t = i / 44
                px, py = at(t)
                cut = max(0, 1 - min(abs(t - c) for c in (.40, .53, .66, .79)) / .030) * .60 if .3 < t < .9 else 0
                pts.append((sign * px * (1 - cut), py - cut * .10))
            return pts
        ca, sa = math.cos(ang), math.sin(ang)
        tr = lambda p: (x + length * (p[0] * ca - p[1] * sa), y + length * (p[0] * sa + p[1] * ca))
        fill(poly([tr(p) for p in side(1) + side(-1)[::-1]]), (tone, g, 0))
        fill(poly([tr(p) for p in side(1)] + [tr((0, 0))]), (tone + .055, min(1, g * 1.5 + .02), 0))
        stroke(line(tr((0, 0)), tr((0, .96))), (tone + .16, g, 0, .9), 1.8)
        for t in (.18, .34, .50, .66):
            for s in (-1, 1):
                stroke(line(tr((0, t)), tr((s * .30 * (1.1 - t * .5), t + .16))), (tone + .11, g, 0, .55), 1.1)
    x, y = P(-55, 0, 20)
    fill(ell(x, y - 4, 118, 26), wood(.05) + (.5,))
    stems = [(-150, -250, 150, 1.2, .17), (-88, -372, 165, .55, .20), (12, -430, 160, -.1, .19), (118, -352, 158, -.62, .23), (156, -236, 138, -1.15, .25),
             (-190, -150, 120, 1.55, .15), (70, -262, 138, -.42, .27), (-40, -268, 142, .32, .25), (-96, -140, 104, .95, .24)]
    for dx, dy, length, a, t in stems:
        stroke(curve([(x + dx * .08, y - 92), (x + dx * .35, y - 110 + dy * .55), (x + dx, y - 110 + dy)]), (.20, .02, 0), 5)
    for dx, dy, length, a, t in stems:
        leaf(x + dx, y - 110 + dy, length, a, t, .02 + max(0, dx) / 900)
    fill(poly([(x - 74, y - 104), (x + 74, y - 104), (x + 56, y + 4), (x - 56, y + 4)]), lin(x - 74, 0, x + 74, 0, (0, wood(.26, .18)), (.6, wood(.40, .40)), (1, wood(.52, .55))))
    fill(poly([(x - 81, y - 118), (x + 81, y - 118), (x + 79, y - 92), (x - 79, y - 92)]), lin(x - 80, 0, x + 80, 0, (0, wood(.32, .22)), (1, wood(.62, .6))))
    fill(ell(x, y - 117, 81, 10), wood(.10))


# record crate

CRATE = (-57.5, -31.0, -30.5, -8.5)
RECORDS = 8


def crate_records():
    r = rng(21)
    x0, x1, z0, _ = CRATE
    out = []
    for i in range(RECORDS):
        z, tall, back = z0 + 1.9 + i * 2.45, 19.4 + r.uniform(-.25, .3) + i * .16, 2.2 + i * .20
        dx, tilt = r.uniform(-.35, .35), r.uniform(-.28, .28)
        a, b = x0 + 1.6 + dx, x1 - 1.6 + dx
        out.append([(a, tall + tilt, z + back), (b, tall - tilt, z + back), (b, 1, z), (a, 1, z)])
    return out


def crate():
    r = rng(22)
    x0, x1, z0, z1 = CRATE
    deep = 9.0
    shadow([(x0 - 3, 0, z0 - 3), (x1 + 3, 0, z0 - 3), (x1 + 1, 0, z1), (x0, 0, z1)], .55, 5)
    fill(P3([(x0, 0, z1), (x1, 0, z1), (x1, deep, z1), (x0, deep, z1)]), wood(.16))
    fill(P3([(x0, 0, z0), (x1, 0, z0), (x1, deep, z1), (x0, deep, z1)]), wood(.05))
    tones = ((.40, .06), (.62, .55), (.30, .02), (.70, .14), (.46, .50), (.24, 0), (.54, .10), (.36, .42))
    for i, q in reversed(list(enumerate(crate_records()))):
        (tone, warm), pts = tones[i], [P(*p) for p in q]
        a, b, c, d = pts
        h = 44 if i else 170
        fill(poly(pts), lin(0, a[1], 0, a[1] + h, (0, (tone, warm, 0)), (.35, (tone, warm, .05 if i else 0)), (1, (tone, warm, .78 if i else .30))), mark=COVER)
        stroke(line(a, b), (min(1, tone + .34), warm * .8, .1), 1.8)
        stroke(line(b, c), (max(.03, tone - .2), 0, .2), 1.6)
    for k in range(2):
        y0, y1 = k * 4.7 + .2, k * 4.7 + 4.3
        fill(P3([(x1, y0, z0), (x1, y0, z1), (x1, y1, z1), (x1, y1, z0)]), lin(*P(x1, y0, z0), *P(x1, y0, z1), (0, wood(.44, .24)), (1, wood(.34, .16))))
        fill(P3([(x1, y1, z0), (x1, y1, z1), (x1 - .8, y1, z1), (x1 - .8, y1, z0)]), wood(.56, .22))
        face = [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0)]
        fill(P3(face), lin(*P(*face[0]), *P(*face[1]), (0, wood(.24, .02)), (1, wood(.36, .14))))
        for _ in range(12):
            y, x, length = r.uniform(y0 + .4, y1 - .4), r.uniform(x0 + .5, x1 - 8), r.uniform(3, 7.5)
            stroke(line(P(x, y, z0), P(x + length, y + .1, z0)), wood(r.choice((.18, .46))) + (.5,), 1.2)
        stroke(line(P(*face[3]), P(*face[2])), wood(.52, .16), 1.8)
    for x in (x0 + 1.1, x1 - 1.1):
        for k in range(2):
            for dy in (1.3, 3.1):
                fill(ell(*P(x, k * 4.7 + dy, z0), 2.2, 2.2), (.10, 0, .4))


LAYERS = {
    'window-cabin': window_cabin, 'window-steel': window_steel, 'window-panorama': window_panorama,
    'table': table,
    'lamps-globes': lamps_globes, 'lamps-string': lamps_string,
    'sleeves-one': lambda: sleeves(1), 'sleeves-three': lambda: sleeves(3),
    'plant': plant,
    **{f'turntable-{name}': (lambda n: lambda: turntable(n))(name) for name in FINISH},
    'books': books, 'mug': mug, 'crate': crate,
}
