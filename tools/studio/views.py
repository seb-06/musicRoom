import math

from .canvas import *

VIEW_HEIGHT = 640


def sky(bottom=600, top=.50, low=(.80, .10)):
    at = lambda k, g: (lerp(top, low[0], k), low[1] * g, 0)
    fill(rect(0, 0, 1920, 640), lin(0, 0, 0, bottom, (0, at(0, 0)), (.45, at(.43, .2)), (.8, at(.87, .7)), (1, at(1, 1))), mark=False)


def wisps(r, count=26, reach=330, tone=.70):
    for _ in range(count):
        y = 60 + r.random() ** .8 * reach
        x, w, h = r.uniform(-200, 1900), r.uniform(160, 620), r.uniform(2.5, 9)
        pts = [(x, y)] + [(x + w * k / 6, y - h * (.5 + r.random()) * math.sin(math.pi * k / 6)) for k in range(1, 6)] + [(x + w, y)] + \
              [(x + w * k / 6, y + h * .7 * r.random() * math.sin(math.pi * k / 6)) for k in range(5, 0, -1)]
        fill(smooth(pts), (tone + .14 * (y / 400), .04, 0, r.uniform(.25, .6)), mark=False)


def shine_on_glass():
    for x, w, a in ((180, 120, .05), (330, 40, .045), (1010, 190, .05), (1240, 50, .045), (1560, 90, .04)):
        fill(poly([(x + 330, 0), (x + w + 330, 0), (x + w - 60, 640), (x - 60, 640)]), (.95, .08, 0, a), mark=False)


def bump(c, w, h):
    return lambda t: h * math.exp(-((t - c) / w) ** 2)


def ridge(seed, y0, amp, tilt=lambda t: 0, octaves=6, n=260, base=3):
    f = noise1(seed, octaves, base)
    return [(-20 + 1960 * i / n, y0 - amp * f(i / n) - tilt(i / n)) for i in range(n + 1)]


def ground(edge, tone, deep, bottom=640):
    fill(poly(edge + [(1960, bottom), (-40, bottom)]), lin(0, min(p[1] for p in edge), 0, bottom, (0, tone), (1, deep)))


def height_at(edge, x):
    for (x0, y0), (x1, y1) in zip(edge, edge[1:]):
        if x0 <= x <= x1:
            return lerp(y0, y1, (x - x0) / (x1 - x0))
    return edge[0][1] if x < edge[0][0] else edge[-1][1]


def mountain(edge, top, bottom, low, hatch, seed, dark, light=None):
    ground(edge, top, bottom, low)
    r = rng(seed)
    with clip(poly(edge + [(1960, low), (-40, low)])):
        for _ in range(hatch):
            i = r.randrange(5, len(edge) - 6)
            x, y = edge[i]
            slope = (edge[i + 5][1] - edge[i - 5][1]) / (edge[i + 5][0] - edge[i - 5][0])
            d = r.random() ** 1.5 * (low - y) * .8 + 4
            side = 1 if slope > 0 else -1
            length, w = r.uniform(12, 52), r.uniform(3, 8)
            ang = side * r.uniform(.45, .85)
            px, py = x + side * d * .55 + r.uniform(-16, 16), y + d
            dx, dy = math.cos(ang) * length * side, abs(math.sin(ang)) * length
            pts = [(px, py), (px + dx * .5 + w * .5, py + dy * .5 - w * .5), (px + dx, py + dy), (px + dx * .45 - w * .4, py + dy * .5 + w * .5)]
            fill(smooth(pts), (light if light and side < 0 else dark) + (r.uniform(.25, .6),))


def pine(x, y, h, tone, r, lean=0):
    n = max(6, int(h / 9))
    left, right = [], []
    for i in range(n):
        k = i / n
        yy = y - h * (1 - k)
        w = h * .23 * (k ** .82) * r.uniform(.72, 1.15) + .6
        xx = x + lean * (1 - k)
        drop = h / n * r.uniform(.5, 1.0)
        left += [(xx - w * .32, yy), (xx - w, yy + drop)]
        right += [(xx + w * .32, yy), (xx + w * r.uniform(.8, 1.15), yy + drop * r.uniform(.8, 1.1))]
    fill(poly([(x + lean, y - h * 1.06)] + right + [(x + h * .02, y), (x + h * .02, y + 5), (x - h * .02, y + 5), (x - h * .02, y)] + left[::-1]), tone)


def forest(edge, low, high, count, tone, bottom, deep, seed):
    r = rng(seed)
    fill(poly(edge + [(1960, bottom), (-40, bottom)]), lin(0, edge[0][1], 0, bottom, (0, tone), (1, deep)))
    for _ in range(count):
        x, y = edge[r.randrange(len(edge))]
        pine(x + r.uniform(-4, 4), y + r.uniform(4, 22), r.uniform(low, high), jitter(tone, r), r)


def ripples(r, count, top, depth, light, dark, warm=.06):
    for _ in range(count):
        k = r.random() ** 1.4
        y, w = top + 3 + k * depth, r.uniform(30, 190) * (.35 + k)
        x = r.uniform(-60, 1900)
        t = r.choice((light, light + .04, dark, dark + .02))
        fill(smooth([(x, y), (x + w / 2, y - .8 - k), (x + w, y), (x + w / 2, y + .8 + k)]), (t, warm if t >= light else 0, 0, .55))


def foliage(cx, cy, rx, ry, n, tone, r, warm=0, size=(5, 10), flat=.5):
    for _ in range(n):
        a, d = r.uniform(0, 2 * math.pi), math.sqrt(r.random())
        s = r.uniform(*size)
        fill(ell(cx + rx * d * math.cos(a), cy + ry * d * math.sin(a), s, s * flat * r.uniform(.85, 1.1), r.uniform(0, 3.14)), (tone + r.uniform(-.03, .04), warm, 0))


def cottage(x, y, w, h, wall, roof, r, chimney=True, lit=(.95, .8)):
    if chimney:
        fill(rect(x + w * .70, y - h * 1.62, w * .10, h * .6), roof)
    fill(rect(x, y - h, w, h), wall)
    fill(poly([(x - w * .08, y - h * .96), (x + w * .16, y - h * 1.62), (x + w * .84, y - h * 1.62), (x + w * 1.08, y - h * .96)]), roof)
    for k, b in zip((.18, .62), lit):
        fill(rect(x + w * k, y - h * .68, w * .18, h * .34), (max(.1, wall[0] - .14), 0, b))


def gulls(points, tone=.92):
    for x, y, s in points:
        stroke(curve([(x - s, y - s * .30), (x - s * .5, y - s * .42), (x, y), (x + s * .5, y - s * .46), (x + s, y - s * .24)]), (tone, .1, 0, .9), max(1.3, s * .15), mark=False)


# mountain lake


def lake():
    r = rng(7)
    sky()
    wisps(r)
    with marking(LAND):
        far = lambda t: bump(.16, .10, 120)(t) + bump(.66, .16, 60)(t) + bump(.98, .12, 100)(t)
        mountain(ridge(3, 360, 46, far), (.60, .02, 0), (.72, .05, 0), 560, 420, 1, (.54, 0, 0), (.70, .07, 0))
        mid = lambda t: bump(.02, .10, 130)(t) + bump(.36, .11, 46)(t) + bump(.90, .10, 90)(t)
        mountain(ridge(11, 425, 38, mid), (.44, 0, 0), (.58, .02, 0), 580, 420, 2, (.38, 0, 0), (.54, .05, 0))
        forest(ridge(21, 476, 14, lambda t: bump(.0, .16, 40)(t) + bump(1, .2, 46)(t), 5), 16, 40, 420, (.36, 0, 0), 580, (.46, .02, 0), 4)
        cottage(1610, 507, 46, 22, (.40, .06, 0), (.24, .02, 0), r)
    with marking(WATER):
        fill(rect(-20, 505, 1960, 135), lin(0, 505, 0, 620, (0, (.62, .06, 0)), (1, (.50, .03, 0))))
        ripples(r, 90, 505, 95, .70, .44)
        for k in range(7):
            fill(ell(1622 + r.uniform(-4, 18), 513 + k * 7, r.uniform(5, 12), 1.5), (.62, .06, .82))
    with marking(LAND):
        near = lambda x: math.exp(-(x / 420) ** 2)
        away = lambda x: math.exp(-((x - 1920) / 330) ** 2)
        shore = [(x, 520 - 26 * near(x) - 34 * away(x) + 130 * (1 - near(x)) * (1 - away(x))) for x in range(-20, 1961, 12)]
        fill(poly(shore + [(1960, 640), (-40, 640)]), lin(0, shore[0][1], 0, 640, (0, (.25, 0, 0)), (1, (.22, 0, 0))))
        r = rng(9)
        for x in [r.uniform(-20, 520) for _ in range(46)] + [r.uniform(1500, 1940) for _ in range(40)]:
            e = min(abs(x), abs(1920 - x)) / 500
            pine(x, height_at(shore, x) + r.uniform(4, 26), r.uniform(60, 130) * (1.55 - e), (.24 + .07 * e + r.uniform(-.02, .02), 0, 0), r)
        for x, h in ((455, 330), (372, 250), (1818, 390), (1905, 460), (1772, 235), (20, 420), (112, 350)):
            pine(x, 640, h, (.17, 0, 0), r)
        r = rng(5)
        stroke(curve([(1960, 40), (1850, 74), (1760, 82), (1668, 116)]), (.13, 0, 0), 8)
        for c in ((1880, 30, 130, 58, 420), (1790, 78, 84, 38, 260), (1700, 104, 54, 27, 130), (1905, 118, 66, 40, 170), (1640, 122, 26, 14, 34)):
            foliage(*c, .17, r)
    shine_on_glass()


# city


def panes(r, x, top, w, bottom, tone, lit, step, size, warm=0):
    n = max(1, int((w - 5) / step[0]))
    off = (w - n * step[0] + step[0] - size[0]) / 2
    rows = int((bottom - top - 8) / step[1])
    for j in range(rows):
        floor = r.random() < .10
        for i in range(n):
            on = r.random() < (lit * 1.9 if floor else lit)
            fill(rect(x + off + i * step[0], top + 8 + j * step[1], *size),
                 (tone + (r.uniform(-.02, .12) if on else r.uniform(-.07, .035)), warm, r.uniform(.30, 1) if on else 0))


def tower(r, x, w, top, tone, style='flat', lit=.3, step=(9, 12), size=(4.4, 6.4), haze=.12, bottom=640):
    face = lin(0, top, 0, bottom, (0, (tone, .02, 0)), (1, (tone + haze, .05, 0)))
    shade = lin(0, top, 0, bottom, (0, (tone - .055, 0, 0)), (1, (tone + haze - .04, .02, 0)))
    edge = (tone + .10, .10, 0, .8)
    if style == 'step':
        for k, (inset, rise) in enumerate(((.32, 74), (.18, 42))):
            fill(rect(x + w * inset, top - rise, w * (1 - 2 * inset), rise + 2), (tone, .02, 0))
            fill(rect(x + w * (1 - inset) - w * .12, top - rise, w * .12, rise + 2), (tone - .055, 0, 0))
            panes(r, x + w * inset, top - rise, w * (.88 - 2 * inset), top, tone, lit, step, size)
        stroke(line((x + w * .5, top - 74), (x + w * .5, top - 74 - w * .45)), (tone, 0, 0), 2.2)
    elif style == 'spire':
        for inset, rise in ((.36, 96), (.26, 62), (.12, 30)):
            fill(rect(x + w * inset, top - rise, w * (1 - 2 * inset), rise + 2), (tone, .02, 0))
            fill(rect(x + w * (1 - inset) - w * .10, top - rise, w * .10, rise + 2), (tone - .055, 0, 0))
        fill(poly([(x + w * .40, top - 95), (x + w * .5, top - 150), (x + w * .60, top - 95)]), (tone - .03, 0, 0))
        stroke(line((x + w * .5, top - 140), (x + w * .5, top - 196)), (tone, 0, 0), 2)
        fill(ell(x + w * .5, top - 197, 2.6, 2.6), (tone, .3, 1))
    elif style == 'slant':
        fill(poly([(x, top + 1), (x, top - w * .62), (x + w, top + 1)]), (tone, .02, 0))
        stroke(line((x, top - w * .62), (x + w, top)), edge, 1.6)
    elif style == 'crown':
        for i in range(5):
            fill(rect(x + w * (.06 + .19 * i), top - 20, w * .11, 22), (tone, .02, 0))
        fill(rect(x, top - 6, w, 8), (tone - .03, 0, 0))
    elif style == 'antenna':
        fill(rect(x + w * .2, top - 14, w * .45, 16), (tone - .02, 0, 0))
        stroke(line((x + w * .42, top - 12), (x + w * .42, top - 92)), (tone - .02, 0, 0), 2.4)
        stroke(line((x + w * .34, top - 40), (x + w * .50, top - 40)), (tone - .02, 0, 0), 1.6)
        fill(ell(x + w * .42, top - 93, 2.6, 2.6), (tone, .3, 1))
    fill(rect(x, top, w, bottom - top), face)
    fill(rect(x + w * .80, top, w * .20, bottom - top), shade)
    panes(r, x, top, w * .80, bottom, tone + haze * .35, lit, step, size)
    if style in ('flat', 'crown', 'antenna'):
        stroke(line((x, top), (x + w * .8, top)), edge, 1.4)


def tank(x, y, s, tone):
    for dx in (-.36, -.12, .12, .36):
        stroke(line((x + dx * s, y), (x + dx * s * .9, y - s * .52)), (tone, 0, 0), 2.4)
    stroke(line((x - .36 * s, y - s * .05), (x + .34 * s, y - s * .45)), (tone, 0, 0), 1.6)
    stroke(line((x + .36 * s, y - s * .05), (x - .34 * s, y - s * .45)), (tone, 0, 0), 1.6)
    fill(rect(x - s * .42, y - s * 1.22, s * .84, s * .74), lin(x - s * .42, 0, x + s * .42, 0, (0, (tone + .12, .10, 0)), (.55, (tone + .05, .03, 0)), (1, (tone - .02, 0, 0))))
    for k in (.28, .55, .82):
        stroke(line((x - s * .42, y - s * (.48 + .74 * k)), (x + s * .42, y - s * (.48 + .74 * k))), (tone - .05, 0, 0, .8), 1.4)
    fill(poly([(x - s * .48, y - s * 1.20), (x, y - s * 1.60), (x + s * .48, y - s * 1.20)]), (tone + .02, .02, 0))


def city():
    r = rng(31)
    sky(top=.48, low=(.82, .16))
    wisps(r, 18)
    with marking(LAND):
        x = -30
        while x < 1940:
            w = r.uniform(30, 78)
            top = r.uniform(352, 430) if 880 < x < 1600 else r.uniform(262, 400)
            tower(r, x, w, top, .63, r.choice(('flat', 'flat', 'step', 'slant')), .10, (7, 10), (3, 4.4), .10)
            x += w * r.uniform(.78, 1.12)
        for x, w, top, style in ((-30, 88, 300, 'flat'), (52, 98, 262, 'step'), (158, 74, 236, 'slant'), (244, 104, 286, 'spire'), (362, 86, 318, 'crown'), (460, 116, 226, 'flat'),
                                 (590, 80, 330, 'antenna'), (682, 118, 268, 'step'), (812, 82, 352, 'flat'), (906, 84, 420, 'flat'), (1002, 116, 398, 'crown'), (1130, 88, 440, 'slant'),
                                 (1228, 120, 404, 'flat'), (1362, 92, 430, 'antenna'), (1466, 110, 392, 'flat'), (1586, 96, 348, 'crown'), (1694, 118, 366, 'flat'), (1826, 110, 330, 'step')):
            tower(r, x, w, top, .45 + r.uniform(-.025, .025), style, .22)
        fill(rect(-20, 520, 1960, 120), lin(0, 500, 0, 640, (0, (.55, .08, 0, 0)), (1, (.55, .08, 0, .55))))
        for x, w, top in ((-20, 176, 486), (136, 164, 540), (286, 222, 468), (494, 186, 520), (668, 236, 494), (890, 158, 548), (1036, 230, 520), (1254, 184, 556), (1424, 196, 524), (1606, 176, 486), (1768, 180, 452)):
            tone = .25 + r.uniform(-.02, .03)
            tower(r, x, w, top, tone, 'flat', .20, (17, 23), (9, 13), .02)
            fill(rect(x - 3, top - 7, w + 6, 9), (tone + .07, .04, 0))
            for _ in range(2):
                bx = x + r.uniform(8, max(9, w - 46))
                bh = r.uniform(12, 24)
                fill(rect(bx, top - 7 - bh, r.uniform(20, 36), bh), (tone + .02, 0, 0))
            ax = x + r.uniform(20, w - 20)
            stroke(line((ax, top - 6), (ax, top - r.uniform(34, 62))), (tone, 0, 0), 2)
        tank(1658, 482, 62, .20)
        tank(352, 464, 56, .21)
        tank(742, 490, 44, .23)
    shine_on_glass()


# coast


def cliff(r, edge, tone, foot, faces, grass=.07):
    ground_top = min(p[1] for p in edge)
    shape = edge + [(edge[-1][0] + 10, foot), (edge[0][0], foot)]
    fill(poly(shape), lin(0, ground_top, 0, foot, (0, (tone, .02, 0)), (1, (tone + .09, .05, 0))))
    with clip(poly(shape)):
        for _ in range(faces):
            x = r.uniform(edge[0][0], edge[-1][0] + 10)
            y = height_at(edge, x)
            h = (foot - y) * r.uniform(.25, .95)
            w = r.uniform(4, 15)
            dark = r.random() < .6
            fill(poly([(x, y + 4), (x + w, y + 7), (x + w * r.uniform(.6, 1.3), y + h), (x + w * r.uniform(-.1, .3), y + h * .92)]),
                 (tone - .07 if dark else tone + .12, 0 if dark else .08, 0, r.uniform(.3, .65)))
        for i in range(len(edge) - 1):
            (x0, y0), (x1, y1) = edge[i], edge[i + 1]
            if abs(y1 - y0) < abs(x1 - x0) * 1.2:
                d = 9 + 5 * math.sin(i * 1.7)
                fill(poly([(x0, y0 - 2), (x1, y1 - 2), (x1, y1 + d * .7), ((x0 + x1) / 2, y0 + d * 1.3), (x0, y0 + d * .7)]), (tone - .06, 0, 0))
        stroke(poly(edge, False), (tone + grass + .12, .10, 0, .7), 2)
    with marking(WATER):
        x = edge[0][0]
        while x < edge[-1][0] + 16:
            w = r.uniform(14, 40)
            fill(smooth([(x, foot + 1), (x + w / 2, foot - 2.2), (x + w, foot + 1), (x + w / 2, foot + 3)]), (.92, .05, 0, .8))
            x += w * .8


def steps(r, x0, x1, y0, y1, drop, foot, n=26):
    f = noise1(r.randrange(999), 4, 4)
    pts = [(lerp(x0, x1, i / n), lerp(y0, y1, i / n) - 9 * f(i / n)) for i in range(n + 1)]
    x, y = pts[-1]
    while y < foot - 6:
        a = r.uniform(.2, .45) * drop
        pts += [(x + r.uniform(1, 5), min(foot, y + a)), (x + r.uniform(7, 16), min(foot, y + a + 3))]
        x, y = pts[-1]
    return pts


def sail(x, y, s):
    fill(poly([(x - s * .34, y - s * .08), (x + s * .36, y - s * .08), (x + s * .24, y + s * .06), (x - s * .24, y + s * .06)]), (.26, .1, 0))
    fill(poly([(x, y - s), (x, y - s * .14), (x - s * .40, y - s * .14)]), (.93, .10, 0))
    fill(poly([(x + s * .04, y - s * .92), (x + s * .04, y - s * .14), (x + s * .34, y - s * .14)]), (.84, .20, 0))


def coast():
    r = rng(12)
    top = 424
    sky(bottom=470, low=(.86, .15))
    wisps(r, 24, 300, .72)
    gulls(((196, 128, 17), (250, 158, 12), (300, 116, 10), (822, 196, 13), (860, 176, 9)))
    with marking(WATER):
        fill(rect(-20, top, 1960, 216), lin(0, top, 0, 640, (0, (.74, .09, 0)), (.14, (.63, .05, 0)), (1, (.40, 0, 0))))
        ripples(r, 210, top, 200, .74, .42, .08)
    with marking(LAND):
        cliff(r, steps(r, -20, 812, 384, 398, 9, 430), .63, 430, 60, .03)
        cliff(r, steps(r, -20, 566, 330, 372, 26, 442), .51, 442, 90)
        for x, w, y in ((640, 26, 398), (690, 16, 414)):
            fill(poly([(x, 446), (x + w * .12, y + 6), (x + w * .5, y), (x + w * .86, y + 9), (x + w * 1.05, 446)]), lin(0, y, 0, 446, (0, (.46, .02, 0)), (1, (.56, .04, 0))))
        cliff(r, steps(r, -20, 342, 246, 318, 58, 470), .36, 470, 110)
    sail_at = ((1540, 448, 40), (1010, 432, 17), (742, 440, 26))
    with marking(LAND):
        for s in sail_at:
            sail(*s)
        rock = steps(rng(3), -1940, -1566, 470, 520, 44, 610, 20)
        rock = [(-x, y) for x, y in rock[::-1]]
        fill(poly(rock + [(1960, 640), (rock[0][0] - 12, 640)]), lin(0, 470, 0, 640, (0, (.30, .02, 0)), (1, (.24, 0, 0))))
        with clip(poly(rock + [(1960, 640), (rock[0][0] - 12, 640)])):
            for _ in range(80):
                x = r.uniform(1540, 1930)
                y = height_at(rock, x)
                w, h = r.uniform(5, 18), r.uniform(20, 110)
                fill(poly([(x, y + 3), (x + w, y + 6), (x + w * .9, y + h), (x + w * .1, y + h * .9)]), (r.choice((.22, .24, .42)), .03, 0, r.uniform(.3, .6)))
        stroke(poly(rock, False), (.52, .16, 0, .8), 2.4)
        lx, ly = 1660, height_at(rock, 1660) + 3
        body = lambda k0, k1: poly([(lx - 20 + 7 * k0, ly - 150 * k0), (lx + 20 - 7 * k0, ly - 150 * k0), (lx + 20 - 7 * k1, ly - 150 * k1), (lx - 20 + 7 * k1, ly - 150 * k1)])
        for i in range(5):
            stripe = i % 2 == 1
            a, b = ((.56, .80), (.40, .72)) if stripe else ((.94, .12), (.66, .06))
            fill(body(i / 5, (i + 1) / 5), lin(lx - 20, 0, lx + 20, 0, (0, (a[0], a[1], 0)), (.45, (a[0], a[1], 0)), (1, (b[0], b[1], 0))))
        fill(rect(lx - 18, ly - 156, 36, 6), (.24, 0, 0))
        fill(rect(lx - 10, ly - 178, 20, 22), (.80, .4, 1))
        for dx in (-10, 0, 10):
            stroke(line((lx + dx, ly - 156), (lx + dx, ly - 178)), (.22, 0, 0), 1.6)
        fill(poly([(lx - 14, ly - 177), (lx, ly - 194), (lx + 14, ly - 177)]), (.40, .72, 0))
        fill(rect(lx - 4, ly - 60, 7, 11), (.20, 0, .9))
        cottage(1712, height_at(rock, 1730) + 6, 74, 32, (.78, .10, 0), (.40, .60, 0), r)
        for _ in range(230):
            x = r.choice((r.uniform(1575, 1920), r.uniform(1700, 1920)))
            y = height_at(rock, x) + r.uniform(2, 8)
            stroke(curve([(x, y), (x + r.uniform(-2, 5), y - r.uniform(5, 12)), (x + r.uniform(2, 10), y - r.uniform(9, 18))]), (r.choice((.20, .26, .44)), .05, 0, .9), 1.4)
    shine_on_glass()


# mount fuji


def canopy(edge, x0, x1, tone, r, size=(7, 15), warm=0, rows=2, gap=9):
    x = x0
    while x < x1:
        y = height_at(edge, x)
        for k in range(rows):
            s = r.uniform(*size)
            fill(ell(x + r.uniform(-3, 3), y + k * size[0] * .9 + r.uniform(-2, 3), s, s * .78), (tone + r.uniform(-.02, .03) - k * .012, warm, 0))
        x += r.uniform(gap * .6, gap * 1.3)


def pagoda(x, y, s, r):
    w, h, base = 52 * s, 33 * s, y
    fill(rect(x - w * .92, y - 7 * s, w * 1.84, 9 * s), (.40, .05, 0))
    y -= 7 * s
    for i in range(5):
        k = 1 - i * .125
        bw, bh, rw = w * .62 * k, h * (.62 - i * .02), w * 1.16 * k
        fill(rect(x - bw, y - bh, bw * 2, bh), lin(x - bw, 0, x + bw, 0, (0, (.50, .85, 0)), (1, (.36, .70, 0))))
        for c in (-.52, 0, .52):
            fill(rect(x + bw * c - bw * .15, y - bh * .82, bw * .30, bh * .60), (.30, .3, .80 - i * .06))
        stroke(line((x - bw, y - bh * .16), (x + bw, y - bh * .16)), (.72, .5, 0), 1.6 * s)
        y -= bh
        rise = h * .40
        fill(smooth([(x - rw, y - rise * .10), (x - rw * .62, y + rise * .16), (x, y + rise * .20), (x + rw * .62, y + rise * .16), (x + rw, y - rise * .10),
                     (x + rw * .56, y - rise * .42), (x + rw * .40, y - rise * .86), (x - rw * .40, y - rise * .86), (x - rw * .56, y - rise * .42)]), lin(0, y - rise, 0, y + rise * .2, (0, (.30, .06, 0)), (1, (.17, 0, 0))))
        stroke(curve([(x - rw, y - rise * .12), (x - rw * .62, y + rise * .13), (x, y + rise * .17), (x + rw * .62, y + rise * .13), (x + rw, y - rise * .12)]), (.62, .35, 0), 1.5 * s)
        y -= rise * .66
    stroke(line((x, y + 2), (x, y - 30 * s)), (.28, .1, 0), 2.4 * s)
    for k in range(4):
        fill(ell(x, y - (7 + k * 5) * s, (5 - k * .8) * s, 1.5 * s), (.46, .3, 0))


def torii(x, y, s, a=1):
    red, dark = (.48, .85, 0, a), (.24, .2, 0, a)
    for d in (-1, 1):
        fill(poly([(x + d * 25 * s - 3 * s, y), (x + d * 22 * s - 2.6 * s, y - 62 * s), (x + d * 22 * s + 2.6 * s, y - 62 * s), (x + d * 25 * s + 3 * s, y)]), red)
        fill(rect(x + d * 25 * s - 4 * s, y - 7 * s, 8 * s, 7 * s), dark)
    fill(rect(x - 30 * s, y - 49 * s, 60 * s, 5 * s), red)
    fill(smooth([(x - 41 * s, y - 68 * s), (x, y - 63 * s), (x + 41 * s, y - 68 * s), (x + 38 * s, y - 60 * s), (x, y - 57 * s), (x - 38 * s, y - 60 * s)]), red)
    stroke(curve([(x - 42 * s, y - 70 * s), (x, y - 65 * s), (x + 42 * s, y - 70 * s)]), dark, 4 * s)


def japan():
    r = rng(17)
    cx, peak, base, reach = 520, 138, 452, 250
    slope = noise1(8, 6, 6)
    side = lambda d: base - (base - peak) * math.exp(-max(0, abs(d) - 26) / reach)
    edge = [(x, side(x - cx) + 5 * slope((x + 40) / 2000) * min(1, abs(x - cx) / 60)) for x in range(-40, 1965, 5)]
    sky(low=(.86, .18))
    wisps(r, 20, 260)
    with marking(LAND):
        fill(poly(edge + [(1960, 640), (-40, 640)]), lin(0, peak, 0, base + 30, (0, (.44, .02, 0)), (1, (.68, .09, 0))))
        with clip(poly(edge + [(1960, 640), (-40, 640)])):
            for _ in range(150):
                d = r.uniform(-1, 1) ** 3 * 560
                k0, k1 = r.uniform(.10, .5), r.uniform(.5, .95)
                sgn = 1 if d > 0 else -1
                pts = [(cx + d * k ** 1.25 + sgn * 12, side(d * k ** 1.25) + 20 * k + r.uniform(4, 60) * k) for k in (k0, (k0 + k1) / 2, k1)]
                stroke(curve(pts), (.40 if d > 0 else .60, .02, 0, r.uniform(.15, .40)), r.uniform(2, 6))
            low, d = [], -176
            while d < 176:
                gap = r.uniform(9, 30)
                drip = gap * r.uniform(1.0, 2.6) * (1 - .4 * abs(d) / 176)
                line_y = side(176) - 22 - 26 * (abs(d) / 176) ** 2
                low += [(cx + d, line_y + r.uniform(-12, 5)), (cx + (d + gap * .30) * 1.02, line_y + drip * .55), (cx + (d + gap * .52) * (1 + drip * .0026), line_y + drip),
                        (cx + (d + gap * .70) * 1.02, line_y + drip * .45)]
                d += gap
            snow = [(cx - 190, side(190) - 14)] + low + [(cx + 190, side(190) - 14), (cx + 60, peak - 20), (cx - 60, peak - 20)]
            fill(poly(snow), lin(cx - 150, 0, cx + 160, 0, (0, (.97, .06, 0)), (.46, (.95, .06, 0)), (.60, (.82, .02, 0)), (1, (.76, .02, 0))))
            for _ in range(34):
                d = r.uniform(-130, 150)
                y0 = side(d) + r.uniform(0, 30)
                stroke(line((cx + d * .8, y0), (cx + d * 1.05, y0 + r.uniform(14, 46))), (.62, 0, 0, r.uniform(.2, .5)), r.uniform(1.4, 3.6))
        for x, y, w, h, a in ((330, 356, 380, 13, .62), (610, 330, 300, 10, .5), (760, 372, 420, 15, .66), (180, 392, 330, 12, .6), (1010, 402, 380, 11, .5)):
            fill(smooth([(x - w / 2, y), (x - w * .28, y - h * .7), (x - w * .05, y - h * .35), (x + w * .16, y - h), (x + w * .36, y - h * .4), (x + w / 2, y), (x + w * .2, y + h * .5), (x - w * .2, y + h * .4)]), (.88, .10, 0, a), mark=False)
        hills = lambda s, y, a, c: [(x, y - a * noise1(s, 4, 4)((x + 40) / 2000) - c(x)) for x in range(-40, 1965, 8)]
        back = hills(41, 442, 20, lambda x: 34 * math.exp(-((x - 1300) / 330) ** 2) + 30 * math.exp(-((x + 40) / 300) ** 2))
        ground(back, (.50, .02, 0), (.60, .04, 0), 520)
        canopy(back, -30, 1940, .49, r, (5, 10), rows=2, gap=8)
        front = hills(43, 478, 12, lambda x: 22 * math.exp(-((x - 60) / 260) ** 2) + 26 * math.exp(-((x - 1880) / 380) ** 2))
        ground(front, (.37, .01, 0), (.44, .02, 0), 520)
        canopy(front, -30, 1940, .365, r, (5, 11), rows=3, gap=7)
        town = [r.gauss(r.choice((150, 760, 1130, 1380)), 90) for _ in range(120)]
        for x in town:
            fill(rect(x, 497 + r.uniform(-8, 3), r.uniform(2.4, 4.4), 2.8), (.42, .03, r.uniform(.35, 1)))
    with marking(WATER):
        fill(rect(-20, 504, 1960, 136), lin(0, 504, 0, 640, (0, (.70, .11, 0)), (1, (.47, .02, 0))))
        for x in range(cx - 330, cx + 330, 6):
            d = (504 - side(x - cx)) * .30
            fill(rect(x, 505, 6.4, max(0, d - 22 + r.uniform(-3, 3))), (.60, .05, 0, .34))
        ripples(r, 120, 504, 120, .78, .46, .10)
        for x in town[::2]:
            b = r.uniform(.3, .9)
            for k in range(r.randrange(2, 7)):
                fill(ell(x + r.uniform(-2, 2), 507 + k * 5.4, r.uniform(2, 5.5), 1.1), (.52 - .02 * k, .06, b, .8 - .1 * k))
    torii(1470, 556, 1.05)
    with marking(WATER):
        for k in range(9):
            for d in (-26, 26):
                fill(ell(1470 + d + r.uniform(-2, 2), 560 + k * 7, 6 - k * .3, 1.7), (.46, .75, 0, .6 - k * .05))
        fill(ell(1470, 608, 40, 2), (.46, .75, 0, .32))
    with marking(LAND):
        near = [(x, 640 - 172 / (1 + math.exp(-(x - 1590) / 32)) + 7 * noise1(5, 4, 8)((x + 40) / 2000)) for x in range(1440, 1965, 6)]
        fill(poly(near + [(1960, 660), (1440, 660)]), lin(0, 470, 0, 640, (0, (.27, .02, 0)), (1, (.20, 0, 0))))
        pagoda(1664, 476, 1.0, r)
        canopy(near, 1540, 1950, .255, r, (9, 19), rows=5, gap=9)
        for x, y, s in ((1610, 492, 20), (1716, 474, 24), (1760, 500, 30), (1846, 470, 30), (1900, 500, 34), (1560, 566, 24)):
            foliage(x, y, s * 1.2, s * .72, 60, .66, r, .55, (4, 8), .8)
            foliage(x - s * .2, y - s * .24, s * .9, s * .5, 36, .84, r, .45, (3, 7), .8)
        r = rng(6)
        limbs = ([(1960, 12), (1866, 52), (1770, 64), (1690, 92), (1612, 126)], [(1830, 58), (1800, 104), (1812, 140)], [(1730, 78), (1676, 60), (1620, 66)],
                 [(-30, 50), (70, 82), (160, 80), (252, 112)], [(90, 84), (130, 124), (188, 146)])
        for pts, w in zip(limbs, (9, 5, 4, 8, 4)):
            fill(taper(pts, [lerp(w, 1.6, i / (len(pts) - 1)) for i in range(len(pts))]), (.15, .02, 0))
        for x, y, a, b, n in ((1890, 34, 74, 34, 210), (1800, 70, 62, 30, 170), (1716, 84, 50, 25, 130), (1640, 112, 40, 22, 90), (1812, 132, 34, 22, 70), (1640, 62, 34, 18, 60),
                              (20, 62, 66, 32, 170), (118, 84, 52, 26, 130), (214, 106, 44, 22, 90), (172, 142, 34, 18, 60)):
            foliage(x, y + 6, a, b, n // 2, .60, r, .62, (4, 8), .8)
            foliage(x, y, a, b, n, .80, r, .50, (3.4, 7.4), .82)
            foliage(x - a * .1, y - b * .3, a * .7, b * .6, n // 3, .94, r, .32, (2.6, 5.4), .82)
    shine_on_glass()


# rolling hills


def swell(parts, y0):
    return [(x, y0 - sum(a * math.sin(x / w + p) for a, w, p in parts)) for x in range(-40, 1965, 6)]


def cypress(x, y, h, tone, w=.13):
    w *= h
    fill(smooth([(x, y - h), (x + w * .62, y - h * .60), (x + w, y - h * .26), (x + w * .5, y), (x - w * .5, y), (x - w, y - h * .26), (x - w * .62, y - h * .60)]), tone)
    fill(smooth([(x + w * .05, y - h * .97), (x + w * .62, y - h * .60), (x + w, y - h * .26), (x + w * .5, y), (x + w * .1, y - h * .02), (x + w * .34, y - h * .4)]), (tone[0] - .045, tone[1], 0))


def rows(edge, x0, x1, depth, count, tone, r, slant=.5, width=2.4):
    for i in range(count):
        k = i / count
        a = lerp(x0, x1, k)
        pts = [(a + slant * depth * t * (k - .4) * 2.4, height_at(edge, a) + 5 + depth * t) for t in (0, .33, .66, 1)]
        stroke(curve(pts), tone, width)


def hills():
    r = rng(23)
    sky(low=(.86, .20), bottom=520)
    wisps(r, 22, 300, .74)
    gulls(((236, 150, 11), (276, 170, 8), (212, 178, 7)), .5)
    with marking(LAND):
        ground(ridge(51, 372, 30, lambda t: bump(.22, .16, 58)(t) + bump(.78, .2, 34)(t), 5), (.68, .06, 0), (.78, .10, 0), 480)
        ground(ridge(52, 408, 18, lambda t: bump(.5, .2, 20)(t), 4), (.60, .05, 0), (.70, .09, 0), 520)
        one = swell(((20, 210, .4), (9, 90, 1.8)), 432)
        ground(one, (.53, .07, 0), (.62, .10, 0), 560)
        rows(one, 60, 330, 44, 15, (.46, .03, 0, .8), r)
        rows(one, 1110, 1330, 40, 13, (.46, .03, 0, .8), r)
        for x in (420, 436, 452, 470, 700, 716, 1010, 1380, 1394, 1410):
            cypress(x, height_at(one, x) + 5, r.uniform(26, 40), (.38, .02, 0))
        for x in (560, 590, 880, 1240, 1500, 1530):
            fill(ell(x, height_at(one, x) - 4, r.uniform(9, 15), r.uniform(7, 10)), (.40 + r.uniform(-.02, .03), .03, 0))
        two = swell(((30, 250, 3.1), (10, 120, .3)), 480)
        ground(two, (.43, .06, 0), (.52, .08, 0), 600)
        rows(two, 520, 900, 60, 19, (.36, .02, 0, .85), r)
        rows(two, 1190, 1440, 50, 13, (.50, .12, 0, .7), r)
        hx, hy = 1642, height_at(two, 1690) + 8
        for x, h in ((1604, 84), (1622, 104), (1822, 92), (1842, 116), (1864, 88)):
            cypress(x, hy + 4, h, (.25, .02, 0))
        cottage(hx, hy, 92, 38, (.76, .16, 0), (.48, .70, 0), r, False)
        cottage(hx + 88, hy + 1, 66, 30, (.70, .14, 0), (.44, .66, 0), r, True, (.7, .95))
        fill(rect(hx + 60, hy - 76, 34, 76), lin(hx + 60, 0, hx + 94, 0, (0, (.80, .18, 0)), (1, (.64, .12, 0))))
        fill(poly([(hx + 55, hy - 75), (hx + 77, hy - 95), (hx + 99, hy - 75)]), (.48, .70, 0))
        fill(rect(hx + 72, hy - 62, 9, 14), (.4, 0, .85))
        for x in (120, 140, 162, 330, 960, 976, 1000):
            cypress(x, height_at(two, x) + 6, r.uniform(48, 78), (.30, .02, 0))
        three = swell(((26, 300, 1.2), (14, 140, 2.2)), 540)
        ground(three, (.33, .04, 0), (.40, .06, 0), 640)
        road = [(1716, hy + 4, 7), (1706, hy + 26, 12), (1610, hy + 50, 20), (1500, hy + 72, 30), (1520, hy + 100, 44), (1660, hy + 140, 70), (1740, 660, 96)]
        fill(taper([p[:2] for p in road], [p[2] for p in road]), (.66, .16, 0))
        for x, dy, h in ((1560, 48, 62), (1470, 60, 74), (1462, 92, 92), (1596, 126, 112), (1590, 76, 70), (1660, 100, 88), (1786, 112, 118)):
            cypress(x, hy + dy + 8, h, (.21, .01, 0))
        rows(three, 60, 560, 110, 17, (.24, .01, 0, .9), r, .9, 5)
        rows(three, 660, 1290, 110, 19, (.24, .01, 0, .9), r, .9, 5)
        four = swell(((20, 260, 4.4), (8, 110, 1)), 608)
        ground(four, (.22, .02, 0), (.20, 0, 0), 660)
        for _ in range(420):
            x = r.uniform(-20, 1940)
            y = height_at(four, x) + r.uniform(-1, 5)
            stroke(curve([(x, y), (x + r.uniform(-3, 5), y - r.uniform(6, 14)), (x + r.uniform(-2, 10), y - r.uniform(12, 24))]), (r.choice((.20, .24, .34)), .05, 0), 1.5)
        cypress(70, 640, 330, (.18, 0, 0), .11)
        cypress(146, 640, 246, (.20, 0, 0), .11)
    shine_on_glass()


# desert


def butte(r, x0, x1, top, foot, tone, caps=1, warm=.10):
    w, h = x1 - x0, foot - top
    crest = [(x0 + w * .22, top + h * .06), (x0 + w * .26, top + r.uniform(0, 6))]
    n = 7
    for i in range(1, n):
        x = lerp(x0 + w * .26, x1 - w * .26, i / n)
        crest += [(x, top + r.uniform(-4, 7)), (x + 5, top + r.uniform(-2, 9))]
    crest += [(x1 - w * .26, top + r.uniform(0, 6)), (x1 - w * .21, top + h * .08)]
    left = [(x0 - w * .10, foot), (x0 + w * .10, top + h * .62), (x0 + w * .17, top + h * .48), (x0 + w * .19, top + h * .2)]
    right = [(x1 - w * .18, top + h * .22), (x1 - w * .16, top + h * .50), (x1 - w * .08, top + h * .64), (x1 + w * .12, foot)]
    shape = left + crest + right
    fill(poly(shape), lin(x0, 0, x1, 0, (0, (tone + .07, warm * 1.9, 0)), (.42, (tone + .03, warm, 0)), (.62, (tone - .05, 0, 0)), (1, (tone - .07, 0, 0))))
    with clip(poly(shape)):
        for k in (.10, .17, .30, .36, .52):
            y = top + h * k
            pts = [(lerp(x0, x1, i / 8), y + r.uniform(-3, 3)) for i in range(9)]
            stroke(curve(pts), (tone - .08, 0, 0, .55), r.uniform(1.6, 4))
        for _ in range(int(w / 7)):
            x = r.uniform(x0 + w * .18, x1 - w * .18)
            y = top + h * r.uniform(.05, .34)
            hh = h * r.uniform(.08, .26)
            fill(poly([(x, y), (x + r.uniform(3, 9), y + 3), (x + r.uniform(2, 7), y + hh), (x - 1, y + hh)]), (tone - .09, 0, 0, .6))
        for _ in range(int(w / 5)):
            x = r.uniform(x0, x1)
            y = top + h * r.uniform(.60, .90)
            d = 1 if x > (x0 + x1) / 2 else -1
            stroke(line((x, y), (x + d * r.uniform(5, 16), y + r.uniform(10, 34))), (tone + r.choice((-.06, .06)), .04, 0, .5), 1.6)
        fill(rect(x0 - w, foot - h * .30, w * 3, h * .32), lin(0, foot - h * .30, 0, foot, (0, (.76, .14, 0, 0)), (1, (.76, .14, 0, .55))))


def dune(x0, xp, x1, foot, peak, tone, warm=.18):
    h = foot - peak
    left = [(x0, foot), (lerp(x0, xp, .34), foot - h * .22), (lerp(x0, xp, .70), foot - h * .72), (xp, peak)]
    right = [(lerp(xp, x1, .22), peak + h * .24), (lerp(xp, x1, .55), peak + h * .72), (x1, foot)]
    spine = [(xp, peak), (xp + (x1 - xp) * .10, peak + h * .22), (xp - (xp - x0) * .05, peak + h * .52), (xp + (x1 - xp) * .12, peak + h * .86), (xp - (xp - x0) * .02, foot + h * .30)]
    fill(poly(left[:1] + [p for p in curve_points(left)] + curve_points(right) + [(x1, 700), (x0, 700)]), lin(0, peak, 0, foot + h * .4, (0, (tone + .08, warm + .06, 0)), (1, (tone, warm * .7, 0))))
    fill(poly(curve_points([(xp, peak)] + right) + [(x1, foot + h * .30)] + curve_points(spine)[::-1]), lin(0, peak, 0, foot + h * .3, (0, (tone - .15, .03, 0)), (1, (tone - .07, .06, 0, .0))))
    stroke(curve(left), (tone + .18, warm + .1, 0, .6), 1.6)


def curve_points(pts, n=10):
    out = []
    for i in range(len(pts) - 1):
        p0, p1, p2, p3 = pts[max(0, i - 1)], pts[i], pts[i + 1], pts[min(len(pts) - 1, i + 2)]
        for j in range(n):
            t = j / n
            out.append(tuple(.5 * (2 * p1[c] + (p2[c] - p0[c]) * t + (2 * p0[c] - 5 * p1[c] + 4 * p2[c] - p3[c]) * t * t + (3 * p1[c] - p0[c] - 3 * p2[c] + p3[c]) * t ** 3) for c in (0, 1)))
    return out + [pts[-1]]


def shrub(x, y, s, tone, r):
    pts = [(x - s, y), (x - s * .8, y - s * r.uniform(.4, .7)), (x - s * .2, y - s * r.uniform(.7, 1)), (x + s * .4, y - s * r.uniform(.6, .9)), (x + s * .9, y - s * r.uniform(.3, .5)), (x + s, y)]
    fill(poly(curve_points(pts, 5)), tone)
    fill(ell(x + s * .3, y + 1, s * 1.5, s * .16), (tone[0], 0, 0, .35))


def saguaro(x, y, h, tone, arms):
    w = h * .115
    limbs = [([(x, y + 4), (x, y - h + w / 2)], w)]
    for side, at, out, up in arms:
        ay = y - h * at
        limbs.append(([(x, ay), (x + side * h * out * .7, ay + h * .015), (x + side * h * out, ay - h * .07), (x + side * h * out, ay - h * up)], w * .74))
    for pts, t in limbs:
        stroke(curve(pts), tone, t)
    for pts, t in limbs:
        for k in (-.26, .02, .28):
            stroke(curve([(px + t * k, py + (0 if i else -2)) for i, (px, py) in enumerate(pts)]), (tone[0] + (.13 if k < 0 else .05), .10 if k < 0 else .02, 0, .75), max(1, t * .07))


def desert():
    r = rng(29)
    sky(low=(.90, .30), bottom=470, top=.50)
    wisps(r, 20, 260, .74)
    with marking(LAND):
        ground(ridge(61, 398, 16, lambda t: bump(.40, .06, 20)(t) + bump(.70, .10, 26)(t), 4), (.68, .12, 0), (.78, .16, 0), 470)
        for x0, x1, t in ((566, 676, 332), (1010, 1130, 362), (1176, 1226, 352), (1380, 1530, 356)):
            butte(r, x0, x1, t, 446, .60, warm=.12)
        fill(rect(-20, 440, 1960, 200), lin(0, 440, 0, 640, (0, (.76, .18, 0)), (1, (.60, .12, 0))))
        butte(r, 84, 400, 196, 462, .46, warm=.16)
        butte(r, 640, 846, 246, 460, .47, warm=.16)
        butte(r, 1590, 1720, 300, 462, .46, warm=.16)
        for _ in range(64):
            k = r.random() ** 1.6
            shrub(r.gauss(r.choice((210, 700, 1130, 1500, 1720)), 110), 466 + k * 44, 3.5 + 8 * k, (.50 - .10 * k, .06, 0), r)
        dune(-140, 250, 620, 566, 508, .62)
        dune(1180, 1480, 1980, 560, 500, .62)
        dune(470, 860, 1330, 570, 514, .60)
        dune(-260, 60, 420, 640, 562, .50)
        dune(300, 640, 1120, 640, 566, .50)
        dune(1000, 1300, 1720, 640, 560, .50)
        dune(1560, 1800, 2200, 640, 552, .48)
        saguaro(330, 540, 96, (.34, .02, 0), ((-1, .42, .20, .30), (1, .52, .19, .24)))
        saguaro(996, 530, 58, (.38, .03, 0), ((1, .45, .20, .28),))
        saguaro(1846, 588, 236, (.21, 0, 0), ((-1, .40, .19, .30), (1, .50, .17, .26)))
        saguaro(1636, 566, 132, (.25, .01, 0), ((1, .42, .21, .32), (-1, .55, .18, .18)))
        saguaro(92, 640, 400, (.18, 0, 0), ((1, .46, .18, .26), (-1, .58, .15, .20)))
        for x, y, s, t in ((1750, 590, 34, .19), (1560, 600, 26, .22), (220, 600, 40, .18), (1890, 612, 40, .17), (700, 600, 26, .26), (1290, 606, 22, .26), (480, 590, 24, .26)):
            for a in np.linspace(-1.35, 1.35, 13):
                l = s * r.uniform(.8, 1.1)
                stroke(curve([(x, y), (x + math.sin(a) * l * .5, y - math.cos(a) * l * .6), (x + math.sin(a) * l, y - math.cos(a) * l * .86)]), (t + r.uniform(0, .08), .04, 0), s * .075)
        for x, y, s in ((1700, 604, 20), (1500, 612, 15), (430, 606, 18), (930, 604, 14)):
            fill(smooth([(x - s, y), (x - s * .7, y - s * .6), (x + s * .1, y - s * .8), (x + s * .9, y - s * .3), (x + s, y)]), lin(x - s, 0, x + s, 0, (0, (.50, .14, 0)), (1, (.28, .02, 0))))
    shine_on_glass()


VIEWS = {'lake': lake, 'city': city, 'coast': coast, 'japan': japan, 'hills': hills, 'desert': desert}
