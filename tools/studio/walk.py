"""The dachshund on his feet: a jointed figure, every part painted on its own."""
from contextlib import contextmanager

import cairo

from . import canvas
from .canvas import *
from .pets import DARK, SAUSAGES, SPECIES, Pose, brow, dachshund_ear, forelegs, lids, skull, spots, tone

SCALE = 2.3

# joints, in the units of the lying dog; he stands on GROUND and lies on FLOOR
GROUND, FLOOR = 52, 22
SHOULDER, ELBOW, WRIST, FRONT = (-50, -26), (-46, 6), (-53, 42), (-56, 52)
HIP, KNEE, HOCK, BACK = (116, -30), (96, 10), (129, 32), (112, 52)
THROAT, NAPE, RUMP = (-68, -28), (-122.6, -59.6), (146, -42)
SKULL, CHEEK, MOUTH, LOBE = (-90, -30), (-142, 1), (-174, 2), (-93, -57)
COLLAR = (-99, -13.6)


@contextmanager
def fading(p, a, b):
    """what is drawn inside starts to show at a and is solid from b on"""
    for c in canvas.sheet.contexts:
        c.push_group()
    yield
    for c in canvas.sheet.contexts:
        c.pop_group_to_source()
        c.mask(stops(cairo.LinearGradient(*p.spot(*a), *p.spot(*b)), ((0, (0, 0, 0, 0)), (1, (0, 0, 0, 1)))))


def coat(p, c, d=0, warm=1):
    return p.lit(-94, 159, *(tone(t, d, warm) for t in c['coat']))


def under(c):
    return tone(c['coat'][0], -.07, .5)


def sock(c, far):
    return tone(c['paw'], -.14, .7) if far else c['paw']


def trunk(p, c):
    dark, mid, light = c['coat']
    body = [(-86, -44), (-68, -53), (-42, -60), (-8, -62), (34, -59), (74, -58), (112, -63), (142, -54), (158, -32), (156, -12), (142, 2), (112, 2), (76, 5), (30, 10), (-14, 14), (-48, 17), (-76, 13), (-94, -1), (-100, -22), (-96, -36)]
    p.shape(body, coat(p, c))
    with p.inside(body):
        spots(p, c)
        p.shape([(-80, -58), (-44, -66), (30, -65), (110, -70), (160, -50), (164, -24), (142, -40), (112, -51), (70, -47), (20, -48), (-30, -46), (-60, -42)], tone(light, .05, 1, .42))
        p.shape([(-104, 8), (-84, 3), (-52, 6), (-14, 3), (30, -2), (76, -8), (120, -12), (170, -14), (170, 30), (0, 34), (-104, 30)], under(c) + (.66,))
        p.shape([(-88, 26), (-86, -8), (-66, -36), (-42, -44), (-22, -32), (-14, -8), (-20, 26)], tone(mid, .04, 1.1, .5))
        p.brush([(-44, -46), (-24, -34), (-14, -10), (-18, 12)], under(c) + (.8,), 1.9)
        if 'points' in c:
            p.shape([(-104, -14), (-93, -10), (-85, -1), (-83, 9), (-90, 16), (-104, 8)], c['points'] + (.9,))
        for x, y, w in ((10, -30, 26), (24, -22, 22), (38, -29, 20)):
            p.brush([(x, y), (x + w * .5, y + 1.6), (x + w, y)], tone(light, .10) + (.22,), 1.1)
    p.rim([(-50, -58), (-8, -62.5), (34, -59.5), (74, -58.5), (112, -63.5), (142, -54.5), (158, -33), (157, -14)])


def haunch(p, c):
    shape = [(96, -44), (124, -46), (150, -32), (159, -8), (150, 15), (130, 26), (110, 29), (94, 23), (80, 6), (78, -18)]
    with fading(p, (112, -42), (106, -8)):
        p.shape(shape, coat(p, c))
        with p.inside(shape):
            p.shape(shape, tone(c['coat'][2], 0, 1, .34))
            p.shape([(76, 30), (84, 10), (112, 16), (140, 8), (162, -14), (166, 32)], under(c) + (.42,))
    p.brush([(92, -36), (78, -18), (80, 6), (94, 23), (108, 28)], under(c) + (.85,), 1.9)


def leg(p, c, shape, far, lit, split):
    """lower legs: the coat above, socks for the coats that wear them"""
    dark, mid, light = c['coat']
    if far:
        p.shape(shape, p.lit(*lit, tone(dark, -.09, .5), tone(dark, -.03, .7)))
    else:
        p.shape(shape, coat(p, c, -.01))
    if 'points' in c:
        with p.inside(shape):
            p.shape(split, sock(c, far))
    elif not far:
        with p.inside(shape):
            p.shape(split, c['paw'] + (.55,))


def forearm(p, c, far=False):
    shape = [(-63, -2), (-50, -9), (-35, -4), (-33, 11), (-38, 25), (-43, 38), (-45, 46), (-52, 49), (-60, 46), (-62, 36), (-64, 18)]
    with fading(p, (-46, -8), (-49, 12)):
        leg(p, c, shape, far, (-64, -34), [(-70, 20), (-56, 16), (-42, 24), (-28, 20), (-28, 56), (-72, 56)])
    if not far:
        p.brush([(-62.5, 14), (-61, 34), (-60, 42)], tone(c['coat'][2], .02, 1, .5), 1.4)


def paw(p, c, far=False):
    shape = [(-65, 41), (-56, 36), (-46, 36), (-41, 43), (-42, 50), (-50, 52), (-68, 52), (-76, 49.5), (-76, 44.5), (-71, 41.5)]
    toes(p, c, shape, far, (-70, -63), 44)


def shank(p, c, far=False):
    shape = [(90, 6), (108, 0), (128, 12), (138, 27), (136, 38), (126, 40), (112, 32), (97, 24)]
    leg(p, c, shape, far, (90, 138), [(112, 44), (116, 22), (132, 14), (146, 30), (138, 46)])


def foot(p, c, far=False):
    shape = [(121, 27), (134, 25), (139, 33), (136, 45), (129, 52), (103, 52), (95, 49.5), (95, 44.5), (102, 41), (114, 40), (120, 35)]
    toes(p, c, shape, far, (101, 108), 44)


def toes(p, c, shape, far, at, y):
    base = sock(c, far)
    p.shape(shape, base)
    with p.inside(shape):
        low = min(x for x, _ in shape)
        p.shape([(low - 4, 49), (low + 14, 48), (low + 50, 49), (low + 50, 58), (low - 4, 58)], under(c) + (.40,))
    if far:
        return
    for x in at:
        p.brush([(x + 1.6, y - .5), (x - 1.2, y + 3.6), (x - .6, y + 7.4)], under(c) + (.8,), 1.2, .5)
    for i in range(3):
        p.oval(low + .4 + 6.6 * i, 50.2 + (1.2 if i else 0), 1.9, 1.2, DARK, .3)


def neck(p, c):
    a, b = THROAT, NAPE
    long = math.dist(a, b)
    ux, uy = (b[0] - a[0]) / long, (b[1] - a[1]) / long
    at = lambda u, v: (a[0] + ux * u - uy * v, a[1] + uy * u + ux * v)
    path = lambda pts: [at(*q) for q in pts]
    shape = path([(-26, 14), (-14, 21.5), (2, 25), (26, 25), (56, 24), (78, 16), (82, 0), (76, -15), (58, -23), (34, -25), (10, -28), (-14, -29), (-30, -16), (-34, 2)])
    dark, mid, _ = c['coat']
    with fading(p, at(-27, 0), at(-9, 0)):
        p.shape(shape, lin(*p.spot(*at(-20, 0)), *p.spot(*at(70, 0)), (0, tone(dark, .04)), (.5, tone(dark, .05)), (1, tone(mid, 0))))
        with p.inside(shape):
            if 'spots' in c:
                r = rng(5)
                for _ in range(20):
                    x, y = at(r.uniform(-20, 70), r.uniform(-28, 32))
                    p.oval(x, y, r.uniform(2.6, 8), r.uniform(2, 5.4), c['spots'][0] + (.8,), r.uniform(-.6, .6))
                for _ in range(10):
                    x, y = at(r.uniform(-20, 70), r.uniform(-28, 32))
                    p.oval(x, y, r.uniform(1.4, 4.2), r.uniform(1.2, 2.6), c['spots'][1] + (.7,))
            p.shape(path([(-34, 30), (-6, 15), (30, 14), (84, 13), (84, 40), (0, 50)]), tone(c['coat'][2], .02, 1, .34))
            p.shape(path([(-24, -18), (10, -19), (40, -15), (84, -12), (84, -40), (0, -46)]), under(c) + (.55,))
    p.rim(path([(-13, 21.8), (2, 25.2), (26, 25.4), (50, 24.6)]), 2)
    band = path([(17, 26.6), (27, 26.2), (31, 10), (30, -10), (24, -27.4), (13, -29), (20, -10), (21, 10)])
    p.shape(band, c['collar'])
    p.brush(path([(26, 25.6), (29.6, 10), (28.6, -10), (22.6, -26.6)]), tone(c['collar'], .16), 1.2)


def tag(p, c):
    p.oval(0, 6.4, 5.4, 5.6, (.62, .8, 0))
    p.oval(-1, 5.4, 3.6, 3.8, (.90, .75, 0))


def head(p, c):
    skull(p, c)
    brow(p, c)


def eye(p, c):
    x, y = -125.4, -36.6
    p.oval(x + .6, y + .8, 7.6, 6.6, tone(c['coat'][0], -.05, .6, .7), .1)
    p.oval(x, y, 6.3, 5.7, (.03, 0, .15), .1)
    p.oval(x - .4, y + 1.4, 4.3, 3.4, (.24, .45, .5, .75), .1)
    p.oval(x - .6, y + .3, 3.1, 3.2, (.01, 0, .1))
    p.oval(x - 2.2, y - 2.3, 1.75, 1.6, (1, .15, 0))
    p.oval(x + 2.3, y + 2.2, .8, .7, (.9, .2, 0, .7))
    p.brush([(-133.6, -36.2), (-129, -42), (-121.4, -42.6), (-116.6, -37.4)], DARK, 2, .35, .35)


def lid(p, c):
    lids(p, c)


def jaw(p, c):
    p.shape([(-186, -2), (-164, 1), (-140, -4), (-132, 2), (-142, 9), (-166, 8), (-182, 4)], (.22, .55, .2))
    p.shape([(-190, 0), (-184, 2.4), (-164, 5.4), (-146, 3), (-134, -1), (-130, 8), (-142, 13), (-164, 11.6), (-182, 7.4), (-190, 4)], tone(c['points'], -.10, .85) if 'points' in c else tone(c['coat'][1], -.05))


def tail(p, c):
    _, mid, light = c['coat']
    p.shape([(134, -50), (158, -51), (184, -56), (205, -68), (223, -86), (218, -66), (200, -47), (174, -36), (138, -31)], p.lit(134, 222, tone(mid, .04), light))
    p.rim([(150, -51), (184, -56.4), (205, -68.4), (222, -85)], 1.8)


def shade(p, c):
    p.rest_on(0, 196, 0)


def print_(p, c):
    p.rest_on(0, 21, 0, 5.4)


far = lambda part: lambda p, c: part(p, c, True)
PARTS = {
    'trunk': (trunk, (-106, -70, 166, 24)), 'haunch': (haunch, (72, -52, 166, 34)), 'neck': (neck, (-154, -106, -28, 10)), 'head': (head, (-208, -73, -60, 18)),
    'ear': (None, (-117, -72, -50, 36)), 'forelegs': (forelegs, (-194, -4, -22, 30)), 'tail': (tail, (128, -92, 229, -26)),
    'forearm': (forearm, (-69, -13, -28, 53)), 'paw': (paw, (-82, 32, -37, 56)), 'shank': (shank, (84, -4, 142, 44)), 'foot': (foot, (90, 21, 143, 56)),
    'far-forearm': (far(forearm), (-69, -13, -28, 53)), 'far-paw': (far(paw), (-82, 32, -37, 56)), 'far-shank': (far(shank), (84, -4, 142, 44)), 'far-foot': (far(foot), (90, 21, 143, 56)),
    'jaw': (jaw, (-194, -9, -126, 17)), 'eye': (eye, (-137, -47, -111, -26)), 'lid': (lid, (-141, -40, -109, -24)), 'tag': (tag, (-8, -2, 8, 15)),
    'print': (print_, (-22, -7, 22, 7)), 'shade': (shade, (-198, -24, 198, 24)),
}
SOFT = {'print': 1.0, 'shade': .6}


def cells():
    """where every part has its place on the sheet, in whole pixels, and how large a unit is there"""
    whole = lambda v: math.ceil(v * canvas.SCALE - 1e-6) / canvas.SCALE
    out, x, y, tall = {}, 3, 3, 0
    for name, (_, (x0, y0, x1, y1)) in PARTS.items():
        k = SOFT.get(name, SCALE)
        w, h = whole((x1 - x0) * k), whole((y1 - y0) * k)
        if x + w > canvas.WIDTH - 3:
            x, y, tall = 3, whole(y + tall + 6), 0
        out[name] = (x, y, w, h, k)
        x, tall = whole(x + w + 6), max(tall, h)
    return out


def sheet(name, flip):
    for part, (x, y, w, h, k) in cells().items():
        draw, (x0, y0, _, _) = PARTS[part]
        p = Pose(k, (x + w + x0 * k if flip else x - x0 * k, y - y0 * k), flip, 7)
        with clip(rect(x, y, w, h)):
            if draw:
                draw(p, SAUSAGES[name])
            else:
                dachshund_ear(p, name)


def layers():
    return {f'walk-{name}-{spot}': lambda name=name, spot=spot: sheet(name, spot == 'left') for name in SAUSAGES for spot in ('right', 'left')}


def facts():
    joints = dict(shoulder=SHOULDER, elbow=ELBOW, wrist=WRIST, front=FRONT, hip=HIP, knee=KNEE, hock=HOCK, back=BACK, throat=THROAT, nape=NAPE, rump=RUMP, skull=SKULL, cheek=CHEEK, mouth=MOUTH, lobe=LOBE, collar=COLLAR)
    beds = {spot: [SPECIES['dachshund'][spot][0], *SPECIES['dachshund'][spot][1]] for spot in ('right', 'left')}
    return dict(ground=GROUND, floor=FLOOR, beds=beds, joints=joints, parts={name: [*(round(v, 3) for v in cell), *PARTS[name][1][:2]] for name, cell in cells().items()})
