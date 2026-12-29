import math

from . import canvas, plant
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


def shade_turntable():
    shadow([(LEFT - 5, 0, NEAR - 5), (RIGHT - 1, 0, NEAR - 4), (RIGHT + 1, 0, FAR), (LEFT - 4, 0, FAR)], .62, 6)


def shade_tv():
    x0, x1, _, _, z0, z1 = CASE
    shadow([(x0 - 4, 0, z0 - 5), (x1 - 1, 0, z0 - 4), (x1 + 1, 0, z1), (x0 - 3, 0, z1)], .62, 6)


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


# turntable

TX, DECK = 10.5, 8.2
LEFT, RIGHT, NEAR, FAR = TX - 24, TX + 24, -19.0, 18.5
SPINDLE = (TX - 5.0, 11.4, 0.4)
RADIUS, PLATTER = 15.2, 15.7
PIVOT = (TX + 18.0, 10.6)
DIAL = (LEFT + 5.2, NEAR + 5.0)
BUTTONS = (LEFT + 9.4, LEFT + 12.0)
SLIDER = (RIGHT - 5.0, NEAR + 2.4, NEAR + 11.2)
FINISH = {
    'walnut': dict(front=(wood(.24, .05), wood(.32, .16), wood(.44, .42)), frame=(wood(.33, .08), wood(.42, .18), wood(.56, .44)), top=((.34, .02, .28), (.42, .06, .25), (.58, .30, .25)), rim=wood(.70, .22), grain=True),
    'oak': dict(front=(wood(.40, .04), wood(.50, .14), wood(.64, .36)), frame=(wood(.50, .04), wood(.59, .12), wood(.74, .34)), top=((.15, 0, .15), (.20, .04, .12), (.30, .22, .12)), rim=wood(.88, .20), grain=True),
    'white': dict(front=((.62, .04, .1), (.72, .10, .1), (.86, .32, .1)), top=((.80, .03, .08), (.87, .08, .06), (.95, .26, .04)), rim=(1, .16, 0)),
    'black': dict(front=((.07, 0, .1), (.10, .03, .1), (.17, .22, .1)), top=((.12, 0, .1), (.17, .04, .1), (.27, .26, .1)), rim=(.50, .22, .1)),
}


def grain(r, count, along, across, tones, wide):
    for _ in range(count):
        at, start, length = r.uniform(*across), r.uniform(along[0] - 4, along[1] - 3), r.uniform(4, 22)
        yield [(start + length * i / 6, at + .09 * math.sin(i * 1.3 + at * 3)) for i in range(7)], r.choice(tones), r.uniform(*wide)


def shine(angle, contrast=1.0, soft=1.0):
    """how bright turned metal looks, by the direction it faces, in degrees; 270 is towards us"""
    tone, warm = .40, .03
    for at, wide, more, heat in ((200, 9, .20, .03), (216, 5, .34, .05), (236, 16, -.12, 0), (262, 13, .13, .06), (284, 7, -.10, .02), (306, 11, .30, .30), (318, 5.5, .32, .50), (334, 7, -.06, .10), (348, 6, .16, .26), (20, 16, .22, .16), (60, 14, -.12, 0), (100, 18, .10, .05), (140, 13, .30, .08), (172, 12, -.12, 0)):
        k = math.exp(-(((angle - at + 180) % 360 - 180) / (wide * soft)) ** 2) / soft ** .5
        tone += more * k * contrast
        warm += heat * k
    return min(1, max(.10, tone)), min(1, warm)


def platter():
    x, _, z = SPINDLE
    low, high = DECK + .30, SPINDLE[1] - .20
    point = lambda y, r, a: P(x + r * math.cos(math.radians(a)), y, z + r * math.sin(math.radians(a)))

    def band(y0, y1, r, dark=0.0, contrast=1.0):
        up, down = [point(y1, r, a) for a in np.linspace(180, 360, 100)], [point(y0, r, a) for a in np.linspace(360, 180, 100)]
        steps = []
        for a in np.linspace(180, 360, 91):
            tone, warm = shine(a, contrast)
            steps.append(((1 - math.cos(math.radians(a - 180))) / 2, (max(.05, tone + dark), warm, .05)))
        fill(poly(up + down), lin(up[0][0], 0, up[-1][0], 0, *steps))

    def turned(y, r, paint, width):
        stroke(curve([point(y, r, a) for a in np.linspace(181, 359, 80)]), paint, width, False)
    fill(circ(x, low, z, PLATTER), (.16, 0, .1))
    band(low, high, PLATTER, .02, .80)
    r = rng(14)
    for _ in range(46):
        y, a, wide = r.uniform(low + .45, high - .55), r.uniform(182, 340), r.uniform(12, 70)
        stroke(curve([point(y, PLATTER, k) for k in np.linspace(a, min(358, a + wide), 24)]), ((.95, .30, 0) if r.random() < .5 else (.10, 0, .1)) + (r.uniform(.05, .14),), r.uniform(.6, 1.1), False)
    band(high - .46, high, PLATTER, .16, 1.15)
    band(low, low + .34, PLATTER, .04, 1.05)
    for y, paint, width in ((high - .50, (.08, 0, .1, .75), 2.0), (high - .62, (.96, .30, 0, .30), 1.1), (low + .38, (.08, 0, .1, .60), 1.7), (low + .26, (.96, .30, 0, .30), 1.0), (low + .02, (.05, 0, .1, .55), 1.6)):
        turned(y, PLATTER, paint, width)
    for a in range(360):
        tone, warm = shine(a, .95, 1.9)
        part = [point(high, PLATTER, k) for k in (a - .3, a + .5, a + 1.3)] + [point(high, 15.2, k) for k in (a + 1.3, a + .5, a - .3)]
        fill(poly(part), (min(1, tone + .20), warm, 0))
    stroke(circ(x, high, z, PLATTER), (.98, .40, 0, .55), 1.1, False)
    fill(circ(x, high + .1, z, 15.35), (.10, 0, 0))


def turntable(finish):
    style = FINISH[finish]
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
    top, r = style['top'], rng(8)
    slope = lambda tones: lin(*P(LEFT, DECK, NEAR), *P(RIGHT, DECK, FAR), (0, tones[0]), (.5, tones[1]), (1, tones[2]))
    if 'frame' in style:
        frame, wide = style['frame'], 1.75
        fill(P3(deck), slope(frame))
        inner = (LEFT + wide, RIGHT - wide, NEAR + wide, FAR - wide)
        dark, pale = max(.05, frame[1][0] - .13), min(1, frame[1][0] + .15)
        sides = (
            ([(LEFT, NEAR), (RIGHT, NEAR), (inner[1], inner[2]), (inner[0], inner[2])], 0, (LEFT, RIGHT), (NEAR, inner[2]), 26),
            ([(LEFT, FAR), (RIGHT, FAR), (inner[1], inner[3]), (inner[0], inner[3])], 0, (LEFT, RIGHT), (inner[3], FAR), 22),
            ([(LEFT, NEAR), (inner[0], inner[2]), (inner[0], inner[3]), (LEFT, FAR)], 1, (NEAR, FAR), (LEFT, inner[0]), 18),
            ([(RIGHT, NEAR), (inner[1], inner[2]), (inner[1], inner[3]), (RIGHT, FAR)], 1, (NEAR, FAR), (inner[1], RIGHT), 18),
        )
        with clip(P3(deck)):
            for corners, upright, along, across, count in sides:
                with clip(P3([(x, DECK, z) for x, z in corners])):
                    for pts, tone, w in grain(r, count, along, across, (dark, dark + .04, pale), (.8, 1.8)):
                        stroke(curve([P(v, DECK, u) if upright else P(u, DECK, v) for u, v in pts]), wood(tone, .10) + (.5,), w)
            for x, z, u, v in ((LEFT, NEAR, 0, 2), (RIGHT, NEAR, 1, 2), (LEFT, FAR, 0, 3), (RIGHT, FAR, 1, 3)):
                stroke(line(P(x, DECK, z), P(inner[u], DECK, inner[v])), wood(.10) + (.55,), 1.2)
        plate = lambda grow, y=DECK: rounded(inner[0] - grow, inner[1] + grow, inner[2] - grow, inner[3] + grow, y, .8 + grow)
        fill(P3(plate(.16)), wood(.05) + (.85,))
        fill(P3(plate(0)), slope(top))
        stroke(P3(plate(-.10)), (min(1, top[1][0] + .30), top[2][1], .1, .55), 1.2)
    else:
        fill(P3(deck), slope(top))
        stroke(P3(rounded(LEFT + 1.2, RIGHT - 1.2, NEAR + 1.2, FAR - 1.2, DECK, 1.0)), (min(1, top[1][0] + .20), .16, .2, .35), 1.2)
    stroke(poly([P(*q) for q in deck]), style['rim'] + (.72,), 2)

    rx, ry, rz = SPINDLE
    for i in range(5):
        fill(circ(rx - 1.4 + i * .25, DECK + .02, rz - 1.6 + i * .2, 16.6 - i * .25), (.08, 0, .2, .16))
    platter()

    metal = (.24, .03, .1) if finish != 'white' else (.56, .06, .05)
    px, pz = PIVOT
    fill(circ(px - .5, DECK + .02, pz - .6, 5.1), (.08, 0, .2, .40))
    dome(px, DECK, pz, 4.5, 1.3, metal, (metal[0] + .16, .14, .1), (.72, .45, .1), 6)
    x, z = DIAL
    fill(circ(x - .3, DECK + .02, z - .4, 2.35), (.08, 0, .2, .5))
    dome(x, DECK, z, 1.95, 1.0, (.40, .05, .1), (.66, .22, .05), (.88, .4, 0), 7)
    stroke(line(P(x + .25, DECK + 1.0, z + .5), P(x + .95, DECK + 1.0, z + 1.45)), (.16, 0, .1), 3)
    for x, warm in zip(BUTTONS, (.9, 0)):
        z = NEAR + 4.1
        fill(P3(rounded(x - 1.15, x + 1.05, z - 1.05, z + .85, DECK + .02, .35)), (.08, 0, .2, .55))
        dome_ = [rounded(x - .95, x + .95, z - .8, z + .8, DECK + y, .35) for y in (0, .15, .3, .45)]
        for layer in dome_:
            fill(P3(layer), (.36 if warm else .30, warm, .05))
        fill(P3(rounded(x - .95, x + .95, z - .8, z + .8, DECK + .55, .35)), (.68 if warm else .54, warm, .05))
    slider(finish)


def controls():
    outline = lambda pts: [[round(v, 1) for v in P(*q)] for q in pts]
    ring = lambda x, z, y, r: [(x + r * math.cos(a), y, z + r * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 28, endpoint=False)]
    x, z0, z1 = SLIDER
    out = dict(dial=outline(ring(*DIAL, DECK + 1.0, 1.95)), fader=outline(rounded(x - 2.1, x + 2.1, z0, z1, DECK, .5, 4)))
    for name, bx in zip(('start', 'stop'), BUTTONS):
        z = NEAR + 4.1
        out[name] = outline(rounded(bx - .95, bx + .95, z - .8, z + .8, DECK + .55, .35, 4))
    px, pz = PIVOT
    out['lever'] = outline([(px + 2.2, DECK + 1, pz - 5.6), (px + 5.8, DECK + 1, pz - 5.6), (px + 5.8, DECK + 5.6, pz - .2), (px + 2.2, DECK + 5.6, pz - .2)])
    return out


def slider(finish):
    x, z0, z1 = SLIDER
    pale = finish in ('white', 'walnut')
    bed, lip = ((.26, .02, .1), (.70, .30, .1)) if pale else ((.36, .04, .1), (.66, .34, .1))
    ink = (.86, .30, .05)
    outer = lambda grow: rounded(x - 2.1 - grow, x + 2.1 + grow, z0 - grow, z1 + grow, DECK + .02, .5 + grow)
    fill(P3(outer(.14)), (.06, 0, .15, .6))
    fill(P3(outer(0)), bed)
    with clip(P3(outer(0))):
        fill(P3(rounded(x - 2.1, x - 1.5, z0, z1, DECK + .02, .1)), (.05, 0, .1, .28))
        fill(P3(rounded(x - 2.1, x + 2.1, z1 - .5, z1, DECK + .02, .1)), (.05, 0, .1, .28))
    near = sorted((q for q in outer(.05) if q[2] <= z0 + .5), key=lambda q: q[0])
    stroke(poly([P(*q) for q in near], False), lip, 1.5)
    fill(P3(rounded(x - .22, x + .22, z0 + .7, z1 - .7, DECK + .03, .2)), (.03, 0, .1))
    middle = (z0 + z1) / 2
    for i in range(-3, 4):
        z = middle + i * (z1 - z0 - 2.2) / 6
        if i:
            stroke(line(P(x - 1.62, DECK, z), P(x - (.95 if i % 3 == 0 else 1.2), DECK, z)), ink + (.75,), 1.2)
    fill(P3(rounded(x - 1.75, x - 1.0, middle - .22, middle + .22, DECK + .03, .12)), (.92, 1, 0))

    k0, k1, high = middle - 2.4, middle - .5, DECK + 1.25
    fill(P3(rounded(x - 1.95, x + 1.5, k0 - .55, k1 + .1, DECK + .04, .4)), (.03, 0, .1, .6))
    a, b = x - 1.45, x + 1.45
    fill(P3([(a, DECK, k0), (b, DECK, k0), (b, high, k0), (a, high, k0)]), lin(*P(a, 0, k0), *P(b, 0, k0), (0, (.34, .06, .05)), (1, (.52, .28, .05))))
    fill(P3([(a, high, k0), (b, high, k0), (b, high, k1), (a, high, k1)]), lin(0, P(a, high, k1)[1], 0, P(a, high, k0)[1], (0, (.86, .32, 0)), (.42, (.58, .16, .05)), (.60, (.56, .14, .05)), (1, (.84, .36, 0))))
    fill(P3([(a, DECK, k0), (a, high, k0), (a, high, k1), (a, DECK, k1)]), (.22, 0, .05))
    stroke(line(P(a, high, k0), P(b, high, k0)), (.98, .40, 0), 1.6)


# mug

MUG = (1752.0, 868.0)


def mug():
    x, y = MUG
    r, h = 72.0, 146.0
    for i in range(20):
        k = i / 20
        fill(ell(x - 40 + 18 * k, y + h + 4, 122 - 52 * k, 38 - 16 * k), wood(.05) + (.055,))
    grip = ell(x + r + 6, y + 68, 31, 39)
    stroke(grip, (.60, .38, .05), 17)
    stroke(ell(x + r + 5, y + 66, 32, 40), (.88, .60, .05), 3)

    def body(c):
        c.move_to(x - r, y)
        c.line_to(x - r + 7, y + h - 16)
        c.curve_to(x - r + 12, y + h + 26, x + r - 12, y + h + 26, x + r - 7, y + h - 16)
        c.line_to(x + r, y)
        c.close_path()
    fill(body, lin(x - r, 0, x + r, 0, (0, (.46, .06, .05)), (.5, (.64, .16, .05)), (1, (.90, .48, 0))))
    fill(ell(x, y, r, 27), (.93, .35, 0))
    fill(ell(x, y + 3, r - 7, 21.5), wood(.20, .08))
    fill(ell(x - 9, y + 8, r - 27, 12.5), wood(.34, .14))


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


# desk lamp

HEAD, AIMED = P(-47.5, 43.0, 19.5), math.radians(50)
SHADE = 112.0


def cable(x, z):
    """off to the left, so that nothing has to stand in front of it"""
    lead = [P(x + dx, .1, z + dz) for dx, dz in ((-1, 5), (-8, 8.5), (-13, 7), (-19, 9.5), (-26, 9))]
    stroke(curve([(px - 1, py + 3) for px, py in lead]), wood(.05) + (.35,), 5)
    stroke(curve(lead), (.13, 0, .15), 4)
    stroke(curve([(px, py - 1.1) for px, py in lead]), (.40, .10, .1, .7), 1.1)


def desk_lamp():
    x, z = -57.0, 20.0
    metal, shine = (.15, 0, .15), (.44, .22, .1)

    def paint(up, left, right):
        t = lambda tone, warm: (min(1, max(.03, tone + .10 * up)), warm, .15)
        return lin(left, 0, right, 0, (0, t(.07, 0)), (.30, t(.12, .01)), (.64, t(.18, .03)), (.82, t(.34, .16)), (.93, t(.24, .08)), (1, t(.12, .02)))
    cable(x, z)
    cx, cy, rx, ry = hoop(x, 0, z, 8.6)
    fill(ell(cx - 10, cy + 5, rx * 1.10, ry * 1.17), wood(.05) + (.44,))
    fill(ell(*hoop(x, .1, z, 8.2)), (.03, 0, .2))
    lathe(x, z, [(.3, 8.1), (.45, 8.5)] + round_off(1.9, 8.6, .8, 14), paint, lin(cx - rx, 0, cx + rx, 0, (0, (.15, .01, .15)), (.55, (.20, .04, .15)), (1, (.30, .13, .12))))
    stroke(curve(bow(hoop(x, 1.9, z, 7.8), 8, 172)), (.46, .24, .1, .75), 1.4)
    lathe(x, z, [(1.9, 2.5), (2.2, 2.3)] + round_off(3.4, 2.2, .7, 10), paint, (.24, .06, .15))
    foot, knee, neck = hoop(x, 3.4, z, 1)[:2], P(-64.5, 25.5, 20.0), HEAD

    def arm(a, b, gap):
        dx, dy = b[0] - a[0], b[1] - a[1]
        d = math.hypot(dx, dy)
        nx, ny = -dy / d * gap, dx / d * gap
        for s in (-1, 1):
            p, q = (a[0] + nx * s, a[1] + ny * s), (b[0] + nx * s, b[1] + ny * s)
            stroke(line(p, q), metal, 6.5)
            stroke(line((p[0] - 1.2 * s * nx / gap, p[1] - 1.2), (q[0] - 1.2 * s * nx / gap, q[1] - 1.2)), shine + (.8,), 1.6)
        coil = [(a[0] + dx * (.12 + .26 * i / 22) + nx * 1.1 * (-1) ** i, a[1] + dy * (.12 + .26 * i / 22) + ny * 1.1 * (-1) ** i) for i in range(23)]
        stroke(line(*coil), (.36, .12, .1), 2.2)
    arm(foot, knee, 6.0)
    arm(knee, neck, 5.4)
    for (cx, cy), r in ((foot, 11), (knee, 13)):
        fill(ell(cx, cy, r, r), metal)
        fill(ell(cx, cy, r * .52, r * .52), (.58, .7, .05))

    c, s = math.cos(AIMED), math.sin(AIMED)
    at = lambda along, across: (neck[0] + along * c - across * s, neck[1] + along * s + across * c)
    mouth = at(SHADE, 0)
    rim = lambda grow: ell(*mouth, 19 + grow * .5, 66 + grow, AIMED)
    side = [(-20, 13), (-12, 19), (6, 23), (22, 30), (52, 50), (88, 62), (SHADE, 66)]
    fill(rim(0), (.40, .95, 0))
    fill(poly(spline([at(a, -w) for a, w in side]) + spline([at(a, w) for a, w in side])[::-1]), lin(*at(40, 62), *at(40, -62), (0, (.30, .92, 0)), (.35, (.44, .95, 0)), (.72, (.60, .95, 0)), (1, (.74, .92, 0))))
    fill(poly(spline([at(a, -w) for a, w in side[:3]]) + spline([at(a, w) for a, w in side[:3]])[::-1]), lin(*at(0, 23), *at(0, -23), (0, (.12, 0, .1)), (1, (.40, .25, .1))))
    stroke(curve([at(a, -w * .93) for a, w in side[2:]]), (.92, .85, 0, .75), 2.6)
    fill(rim(0), (.30, .95, 0))
    fill(rim(-5), rad(*mouth, 60, (0, (1, 1, 0)), (.55, (.96, 1, 0)), (1, (.80, 1, 0))), mark=GLOBE)


# glowing globe

BASE = (-56.6, 20.0)
SEAT, GLASS = (3.5, 5.3), 10.8
BALL, ROUND = (lambda h: (h[:2], h[2]))(hoop(BASE[0], SEAT[0] + math.sqrt(GLASS ** 2 - SEAT[1] ** 2), BASE[1], GLASS))


def globe():
    x, z = BASE

    def matt(dark):
        def paint(up, left, right):
            t = lambda tone, warm: (min(1, max(.04, tone + dark + .14 * up)), warm, .12)
            return lin(left, 0, right, 0, (0, t(.30, .02)), (.12, t(.38, .03)), (.50, t(.54, .06)), (.76, t(.70, .16)), (.90, t(.62, .12)), (1, t(.44, .06)))
        return paint
    cable(x, z)
    cx, cy, rx, ry = hoop(x, 0, z, 7.6)
    fill(ell(cx - 9, cy + 5, rx * 1.10, ry * 1.16), wood(.05) + (.44,))
    fill(ell(*hoop(x, .15, z, 6.7)), (.06, 0, .2))
    lathe(x, z, [(.35, 6.6), (.5, 6.95), (.85, 7.2)] + round_off(3.6, 7.2, .85, 16), matt(0), (.80, .20, .1))
    fill(ell(*hoop(x, 3.6, z, SEAT[1] + .35)), (.98, 1, 0))
    cx, cy, rx, ry = hoop(x, 1.75, z, 7.2)
    px, py = cx + rx * math.cos(math.radians(62)), cy + ry * math.sin(math.radians(62))
    stroke(ell(px, py, 5.2, 4.8), (.26, .02, .1, .8), 1.5)
    fill(ell(px, py, 1.6, 1.5), (.98, 1, 0))
    fill(ell(*BALL, ROUND, ROUND), rad(BALL[0], BALL[1] + ROUND * .2, ROUND * 1.2, (0, (1, 1, 0)), (.6, (.88, 1, 0)), (1, (.50, .8, 0))), mark=GLOBE)


# small television

CASE = (-14.0, 30.5, 3.4, 31.6, -12.0, 8.0)
TUBE = (-11.5, 18.5, 6.2, 28.7)
BULGE = 0.14


def upright(x0, x1, y0, y1, z, r, n=10):
    pts = []
    for cx, cy, a0 in ((x1 - r, y1 - r, 0), (x0 + r, y1 - r, 90), (x0 + r, y0 + r, 180), (x1 - r, y0 + r, 270)):
        for i in range(n + 1):
            a = math.radians(a0 + 90 * i / n)
            pts.append((cx + r * math.cos(a), cy + r * math.sin(a), z))
    return pts


def tube_corners():
    x0, x1, y0, y1 = TUBE
    return [(x0, y1, CASE[4]), (x1, y1, CASE[4]), (x1, y0, CASE[4]), (x0, y0, CASE[4])]


def television(finish):
    style = FINISH[finish]
    x0, x1, y0, y1, z0, z1 = CASE
    a, b, c = style['front']
    wooden = style.get('grain')
    leg, shine = (wood(.24, .06), wood(.50, .28)) if wooden else ((.12, 0, .15), (.42, .24, .1))
    for x, lean, z in ((x0 + 6, -2.0, z1 - 2), (x1 - 6, 2.0, z1 - 2), (x0 + 5, -2.4, z0 + 3), (x1 - 5, 2.4, z0 + 3)):
        top, low = P(x, y0 + 1, z), P(x + lean, 0, z)
        fill(poly([(top[0] - 13, top[1]), (top[0] + 13, top[1]), (low[0] + 7, low[1]), (low[0] - 7, low[1])]), leg)
        stroke(line((top[0] + 8, top[1]), (low[0] + 4, low[1])), shine + (.8,), 2.4)

    front, back = upright(x0, x1, y0, y1, z0, 3.4), upright(x0 + 1.2, x1 - 1.2, y0 + 1, y1 - .6, z1, 3.0)
    roof = style['top'] if not wooden else style['frame']
    body = hull([P(*q) for q in front + back])
    mast = (8.1, y1 - .5, 1.0)
    fill(poly(body), lin(*P(x0, y1, z1), *P(x1, y1, z0), (0, (roof[0][0] * .82,) + roof[0][1:]), (.5, roof[1]), (1, roof[2])))
    with clip(poly(body)):
        if wooden:
            r, dark, pale = rng(31), max(.05, roof[1][0] - .13), min(1, roof[1][0] + .15)
            for pts, tone, w in grain(r, 90, (x0, x1), (z0, z1), (dark, dark + .04, pale), (.8, 1.8)):
                stroke(curve([P(u, y1, v) for u, v in pts]), wood(tone, .10) + (.5,), w)
        edge = [P(*q) for q in upright(x0, x1, y0, y1, z0 + .9, 3.4)]
        stroke(poly(edge), (.05, 0, .2, .35), 5)
    fill(P3([(mast[0] - .8 + 4.9 * math.cos(a), y1, mast[2] - 1.2 + 4.2 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 60, endpoint=False)]), wood(.04) + (.35,))

    face = P3(front)
    fill(face, lin(*P(x0, 0, z0), *P(x1, 0, z0), (0, (a[0] * .82,) + a[1:]), (.3, b), (1, c)))
    with clip(face):
        if wooden:
            r = rng(12)
            for _ in range(130):
                y, x, length = r.uniform(y0, y1), r.uniform(x0 - 4, x1 - 5), r.uniform(5, 26)
                stroke(curve([P(x + length * i / 6, y + .09 * math.sin(i + x), z0) for i in range(7)]), (max(.05, b[0] + r.choice((-.16, -.12, .18))), .1, 1, .45), r.uniform(.8, 2.2))
        low = P(0, y0, z0)[1]
        fill(rect(P(x0, y0, z0)[0] - 30, low - 34, 900, 40), lin(0, low - 34, 0, low, (0, wood(.03) + (0,)), (1, wood(.03) + (.45,))))
    stroke(poly([P(*q) for q in front]), style['rim'] + (.72,), 2)

    tx0, tx1, ty0, ty1 = TUBE
    plate = (.13, 0, .1) if finish != 'black' else (.24, .05, .1)
    lit = (min(1, plate[0] + .32), .20, .1)
    outer = upright(tx0 - 1.3, x1 - 1.3, ty0 - 1.2, ty1 + 1.3, z0, 2.6)
    fill(P3([(q[0] - .15, q[1] + .18, z0) for q in upright(tx0 - 1.45, x1 - 1.15, ty0 - 1.35, ty1 + 1.45, z0, 2.7)]), wood(.03) + (.7,))
    fill(P3(outer), lin(*P(tx0, ty1, z0), *P(x1, ty0, z0), (0, plate), (.6, (plate[0] + .05, .03, .1)), (1, (plate[0] + .11, .08, .1))))
    stroke(P3(upright(tx0 - 1.2, x1 - 1.4, ty0 - 1.1, ty1 + 1.2, z0, 2.5)), lit + (.55,), 1.4)
    fill(P3(upright(tx0 - .55, tx1 + .55, ty0 - .5, ty1 + .5, z0, 3.1)), (.03, 0, .1))
    stroke(P3(upright(tx0 - .55, tx1 + .55, ty0 - .5, ty1 + .5, z0, 3.1)), lit + (.6,), 1.8)
    fill(P3(upright(tx0, tx1, ty0, ty1, z0, 2.8)), (.09, 0, 0))

    px, dial = (tx1 + x1) / 2 - .4, lambda x, y, r: [(x + r * math.cos(t), y + r * math.sin(t), z0) for t in np.linspace(0, 2 * math.pi, 60, endpoint=False)]
    for y, r, turn in ((25.4, 2.7, 58), (18.6, 2.7, -28)):
        fill(P3(dial(px - .25, y - .55, r + .35)), (.02, 0, .1, .6))
        fill(P3(dial(px, y, r + .30)), (.32, .06, .1))
        for k in range(12):
            t = math.radians(k * 30)
            stroke(line(P(px + (r + .05) * math.cos(t), y + (r + .05) * math.sin(t), z0), P(px + (r + .28) * math.cos(t), y + (r + .28) * math.sin(t), z0)), (.86, .4, .1, .8), 1.5)
        for k in range(6):
            fill(P3([(q[0] - .05 * k * .2, q[1] + .09 * k, z0) for q in dial(px, y - .1, r - .25)]), (.36 + .02 * k, .05, .1))
        fill(P3([(q[0], q[1] + .5, z0) for q in dial(px, y - .1, r - .25)]), lin(*P(px - r, y, z0), *P(px + r, y, z0), (0, (.50, .08, .1)), (1, (.84, .36, .05))))
        t = math.radians(turn)
        stroke(line(P(px + .5 * math.cos(t), y + .4 + .5 * math.sin(t), z0), P(px + (r - .7) * math.cos(t), y + .4 + (r - .7) * math.sin(t), z0)), (.14, 0, .1), 5)
    for k in range(6):
        y = 7.6 + k * 1.05
        stroke(line(P(px - 2.7, y, z0), P(px + 2.7, y, z0)), (.02, 0, .1), 6)
        stroke(line(P(px - 2.7, y - .22, z0), P(px + 2.7, y - .22, z0)), lit + (.4,), 1.2)
    fill(ell(*P(px + 2.2, 14.6, z0), 4.6, 4.2), (.95, 1, 0))

    bx, by = P(*mast)
    for side, tip in ((-1, (-208, -268)), (1, (150, -302))):
        end = bx + tip[0], by - 20 + tip[1]
        stroke(line((bx + side * 9, by - 18), end), (.20, .02, .1), 5.4)
        stroke(line((bx + side * 9 + 1.2, by - 19), (end[0] + 1.2, end[1])), (.74, .42, .05), 1.8)
        stroke(line((bx + side * 9, by - 18), (bx + side * 9 + (end[0] - bx - side * 9) * .42, by - 18 + (end[1] - by + 18) * .42)), (.30, .06, .1), 7.6)
        fill(ell(*end, 6.4, 6.4), (.72, .95, 0))
    dome(mast[0], y1, mast[2], 3.6, 1.9, (.10, 0, .1), (.24, .06, .1), (.50, .28, .1))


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


TONES = ((.40, .06), (.62, .55), (.30, .02), (.70, .14), (.46, .50), (.24, 0), (.54, .10), (.36, .42))


def plank(at, long, high, tones, r, count, turn=lin):
    """one board: at(u, v) places a point of it, u runs with the grain"""
    face = [at(0, 0), at(long, 0), at(long, high), at(0, high)]
    fill(poly(face), turn(*at(0, 0), *at(long, 0), (0, tones[0]), (.55, tones[1]), (1, tones[2])))
    tone, warm = tones[1][0], tones[1][1]
    with clip(poly(face)):
        knot = (long * r.uniform(.25, .75), high * r.uniform(.35, .65))
        push = lambda u, v: v + (.42 if v >= knot[1] else -.42) * math.exp(-((u - knot[0]) / 1.5) ** 2 - ((v - knot[1]) / .9) ** 2)
        for _ in range(count):
            v, start, length = r.uniform(.05, high - .05), r.uniform(-4, long - 3), r.uniform(4, 17)
            pts = [at(u, push(u, v) + .07 * math.sin(i * .9 + v * 4)) for i, u in ((i, start + length * i / 12) for i in range(13))]
            pale = r.random() < .36
            stroke(curve(pts), (min(1, max(.05, tone + (.17 if pale else -r.uniform(.10, .15)))), warm if pale else .06, 1, r.uniform(.30, .52)), r.uniform(.8, 2.2), False)
        for k, dark in ((1.0, .30), (.62, .40), (.30, .55)):
            ring = [at(knot[0] + .62 * k * math.cos(a), knot[1] + .30 * k * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 24, endpoint=False)]
            fill(smooth(ring), wood(max(.05, tone - .20), .04) + (dark,), False)
        edge = [at(0, 0), at(long, 0), at(long, .55), at(0, .55)]
        (x0, y0), (x1, y1) = at(long / 2, .55), at(long / 2, 0)
        fill(poly(edge), lin(x0, y0, x1, y1, (0, wood(.04) + (0,)), (1, wood(.04) + (.38,))), False)


def crate_back():
    x0, x1, z0, z1 = CRATE
    shadow([(x0 - 3, 0, z0 - 3), (x1 + 3, 0, z0 - 3), (x1 + 1, 0, z1), (x0, 0, z1)], .55, 5)
    fill(P3([(x0, 0, z0), (x1, 0, z0), (x1, 9, z1), (x0, 9, z1)]), wood(.05))
    r = rng(31)
    for y0, y1 in BOARDS:
        plank(lambda u, v: P(x0 + u, y0 + v, z1), x1 - x0, y1 - y0, (wood(.13, .02), wood(.16, .03), wood(.20, .05)), r, 14)
    fill(P3([(x0, BOARDS[1][1], z1), (x1, BOARDS[1][1], z1), (x1, BOARDS[1][1], z1 + THICK), (x0, BOARDS[1][1], z1 + THICK)]), lin(*P(x0, 9, z1), *P(x1, 9, z1), (0, wood(.34, .10)), (1, wood(.52, .24))))


BOARDS, THICK = ((.2, 4.4), (4.95, 9.3)), .95


def crate():
    x0, x1, z0, z1 = CRATE
    r = rng(22)
    inner = P3([(x1, .2, z0), (x1, .2, z1), (x1, 9.2, z1), (x1, 9.2, z0)])
    fill(inner, wood(.06))
    fill(P3([(x0, .2, z0), (x1, .2, z0), (x1, 9.2, z0), (x0, 9.2, z0)]), wood(.05))
    for y0, y1 in BOARDS:
        high = y1 - y0
        plank(lambda u, v: P(x1, y0 + v, z0 + u), z1 - z0 + THICK, high, (wood(.47, .28), wood(.41, .22), wood(.33, .15)), r, 46)
        top = [(x1, y1, z0), (x1, y1, z1 + THICK), (x1 - THICK, y1, z1 + THICK), (x1 - THICK, y1, z0)]
        fill(P3(top), lin(*P(*top[0]), *P(*top[1]), (0, wood(.66, .36)), (1, wood(.48, .22))))
        with clip(P3(top)):
            for _ in range(16):
                off, start = r.uniform(.1, THICK - .1), r.uniform(z0, z1 - 4)
                stroke(line(P(x1 - off, y1, start), P(x1 - off + r.uniform(-.05, .05), y1, start + r.uniform(3, 9))), wood(r.choice((.36, .42, .74)), .16) + (.5,), r.uniform(.8, 1.7), False)
        end = [(x1, y0, z0), (x1, y0, z0 + THICK), (x1, y1, z0 + THICK), (x1, y1, z0)]
        fill(P3(end), wood(.36, .16))
        with clip(P3(end)):
            for k in range(1, 9):
                ring = [(x1, y0 - .8 + .62 * k * math.sin(a), z0 + THICK * .5 + .62 * k * math.cos(a)) for a in np.linspace(.2, math.pi - .2, 20)]
                stroke(curve([P(*q) for q in ring]), wood(.22, .06) + (.55,), 1.2, False)
        stroke(line(P(x1, y0, z0 + THICK), P(x1, y1, z0 + THICK)), wood(.14, .03) + (.75,), 1.5, False)
        plank(lambda u, v: P(x0 + u, y0 + v, z0), x1 - x0, high, (wood(.25, .05), wood(.33, .12), wood(.43, .22)), r, 52)
        lip = [(x0, y1, z0), (x1, y1, z0), (x1, y1, z0 + THICK), (x0, y1, z0 + THICK)]
        fill(P3(lip), lin(*P(*lip[0]), *P(*lip[1]), (0, wood(.44, .14)), (1, wood(.64, .32))))
        with clip(P3(lip)):
            for _ in range(16):
                off, start = r.uniform(.1, THICK - .1), r.uniform(x0, x1 - 4)
                stroke(line(P(start, y1, z0 + off), P(start + r.uniform(4, 11), y1, z0 + off)), wood(r.choice((.30, .36, .70)), .14) + (.5,), r.uniform(.8, 1.7), False)
        stroke(line(P(x0, y1, z0), P(x1, y1, z0)), wood(.72, .36), 1.5, False)
        stroke(line(P(x1, y1, z0), P(x1, y1, z1 + THICK)), wood(.80, .44), 1.5, False)
        stroke(line(P(x1, y0 + .1, z0), P(x1, y1, z0)), wood(.70, .40) + (.8,), 1.5, False)
        for dy in (1.15, 3.05):
            nx, ny = P(x1 - .62, y0 + dy, z0)
            fill(ell(nx, ny, 3.1, 3.0), wood(.12, .04), False)
            fill(ell(nx, ny, 2.3, 2.2), (.40, .12, .1), False)
            fill(ell(nx + .7, ny - .8, .9, .8), (.92, .40, 0), False)


LAYERS = {
    'window-cabin': window_cabin, 'window-steel': window_steel, 'window-panorama': window_panorama,
    'table': table, 'shade-turntable': shade_turntable, 'shade-tv': shade_tv,
    'lamps-globes': lamps_globes, 'lamps-string': lamps_string,
    'sleeves-one': lambda: sleeves(1), 'sleeves-three': lambda: sleeves(3),
    'corner-plant': plant.monstera, 'corner-lamp': desk_lamp, 'corner-sphere': globe,
    **{f'turntable-{name}': (lambda n: lambda: turntable(n))(name) for name in FINISH},
    **{f'tv-{name}': (lambda n: lambda: television(n))(name) for name in FINISH},
    'books': books, 'mug': mug, 'crate-back': crate_back, 'crate': crate,
}
