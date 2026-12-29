import math

from .canvas import *

LIGHT = (.88, .85, .2)
DARK = (.05, 0, .25)


class Pose:
    def __init__(self, scale, origin, flip=False, seed=1):
        self.scale, self.origin, self.flip, self.r = scale, origin, flip, rng(seed)

    def at(self, pts):
        k = -self.scale if self.flip else self.scale
        return [(self.origin[0] + x * k, self.origin[1] + y * self.scale) for x, y in pts]

    def spot(self, x, y):
        return self.at([(x, y)])[0]

    def shape(self, pts, paint):
        fill(smooth(self.at(pts)), paint)

    def sharp(self, pts, paint):
        fill(poly(self.at(pts)), paint)

    def line(self, pts, paint, width):
        stroke(curve(self.at(pts)), paint, width * self.scale)

    def oval(self, x, y, rx, ry, paint, rot=0):
        px, py = self.spot(x, y)
        fill(ell(px, py, rx * self.scale, ry * self.scale, -rot if self.flip else rot), paint)

    def lit(self, x0, x1, *tones):
        a, b = self.spot(x0, 0)[0], self.spot(x1, 0)[0]
        n = len(tones) - 1
        return lin(min(a, b), 0, max(a, b), 0, *((i / n, t) for i, t in enumerate(tones)))

    def inside(self, pts):
        return clip(smooth(self.at(pts)))

    def rest_on(self, x, half, y=19, depth=22):
        px, py = self.spot(x, y)
        soft(px, py, half * self.scale, depth * self.scale, (.05, 0, .3), .68)

    def brush(self, pts, paint, width, start=.0, end=.0):
        path = spline(pts, 8)
        n = len(path) - 1
        fill(taper(self.at(path), [max(.15, width * self.scale * min(1, start + 3 * i / n, end + 3 * (1 - i / n))) for i in range(n + 1)]), paint)

    def rim(self, pts, width=2.6):
        self.brush(pts, LIGHT, width)

    def tufts(self, pts, paint, size, lean=.7, width=.55):
        path = spline(pts, 14)
        walked, last = 0, path[0]
        for a, b in zip(path, path[1:]):
            walked += math.dist(a, b)
            if walked < size * .62:
                continue
            walked = 0
            dx, dy = b[0] - a[0], b[1] - a[1]
            d = math.hypot(dx, dy) or 1
            tx, ty, nx, ny = dx / d, dy / d, dy / d, -dx / d
            s = size * self.r.uniform(.7, 1.25)
            self.sharp([(b[0] - tx * s * width - nx * s * .5, b[1] - ty * s * width - ny * s * .5),
                        (b[0] + nx * s * .8 + tx * s * lean, b[1] + ny * s * .8 + ty * s * lean),
                        (b[0] + tx * s * width - nx * s * .5, b[1] + ty * s * width - ny * s * .5)], paint)

    def hairs(self, box, count, length, angle, paints, width=.8, spread=.3):
        x0, y0, x1, y1 = box
        for _ in range(count):
            x, y, a, l = self.r.uniform(x0, x1), self.r.uniform(y0, y1), angle + self.r.uniform(-spread, spread), length * self.r.uniform(.6, 1.3)
            self.brush([(x, y), (x + math.cos(a) * l * .5, y + math.sin(a) * l * .5 - l * .08), (x + math.cos(a) * l, y + math.sin(a) * l)], self.r.choice(paints), width, .4)

    def asleep(self, pts, paint=DARK, width=2.2, lashes=3):
        self.brush(pts, paint, width, .35, .35)
        path = spline(pts, 8)
        for i in range(lashes):
            x, y = path[int(len(path) * (.12 + .16 * i))]
            self.brush([(x, y), (x - 1.2, y + 2.2), (x - 3.1, y + 3.4)], paint, width * .5, 1)


def tone(c, d=0, warm=1, alpha=None):
    out = (min(1, max(0, c[0] + d)), min(1, c[1] * warm), c[2])
    return out if alpha is None else out + (alpha,)


# dachshund

SAUSAGES = {
    'red': dict(coat=((.27, .24, .75), (.38, .42, .6), (.54, .62, .4)), ear=((.19, .16, .75), (.30, .32, .6)), paw=(.42, .44, .5), collar=(.78, .10, .05)),
    'chocolate': dict(coat=((.13, .05, .9), (.20, .13, .85), (.36, .38, .6)), ear=((.10, .04, .85), (.18, .14, .8)), paw=(.50, .56, .45), points=(.52, .58, .45), collar=(.72, .80, 0)),
    'black': dict(coat=((.07, 0, .3), (.12, .04, .3), (.25, .30, .25)), ear=((.06, 0, .3), (.13, .08, .3)), paw=(.50, .58, .4), points=(.53, .62, .35), collar=(.70, .85, 0), lid=(.36, .22, .2)),
    'cream': dict(coat=((.62, .10, .5), (.75, .22, .4), (.90, .38, .2)), ear=((.48, .16, .55), (.62, .28, .45)), paw=(.82, .24, .3), eye=(.22, .05, .4), collar=(.45, .85, 0)),
    'dapple': dict(coat=((.27, .02, .2), (.37, .06, .2), (.56, .32, .2)), ear=((.14, 0, .3), (.23, .08, .3)), paw=(.60, .52, .3), points=(.60, .54, .3), spots=((.12, 0, .25), (.62, .08, .1)), collar=(.70, .85, 0)),
}


def spots(p, c):
    if 'spots' not in c:
        return
    for _ in range(74):
        s = p.r.uniform(2.4, 9)
        p.oval(p.r.uniform(-90, 158), p.r.uniform(-62, 12), s * p.r.uniform(.8, 1.8), s * p.r.uniform(.55, 1), c['spots'][0] + (.8,), p.r.uniform(-.6, .6))
    for _ in range(40):
        p.oval(p.r.uniform(-90, 158), p.r.uniform(-60, 10), p.r.uniform(1.4, 4.6), p.r.uniform(1.2, 2.8), c['spots'][1] + (.7,))


def lying(p, c):
    dark, mid, light = c['coat']
    under, over = tone(dark, -.07, .5), tone(light, .10)
    body = [(-88, -44), (-68, -53), (-42, -60), (-8, -62), (34, -59), (74, -58), (112, -63), (142, -54), (159, -28), (157, -2), (142, 16), (100, 21), (40, 22), (-30, 22), (-70, 21), (-94, 8)]
    p.shape([(140, -36), (164, -30), (186, -12), (204, 10), (216, 17), (198, 19), (174, 8), (146, -6)], p.lit(130, 214, mid, light))
    p.rim([(150, -35), (172, -24), (190, -7), (206, 12)], 1.8)
    p.shape(body, p.lit(-94, 159, dark, mid, light))
    with p.inside(body):
        spots(p, c)
        p.shape([(-80, -58), (-44, -66), (30, -65), (110, -70), (160, -50), (164, -24), (142, -40), (112, -51), (70, -47), (20, -48), (-30, -46), (-60, -42)], tone(light, .05, 1, .42))
        p.shape([(-110, 30), (-96, 8), (-60, 6), (-14, 11), (40, 5), (90, 10), (170, 12), (170, 34), (0, 36)], under + (.72,))
        p.shape([(70, 26), (66, 0), (74, -26), (96, -42), (124, -42), (148, -24), (156, 0), (146, 26)], tone(light, 0, 1, .34))
        p.brush([(72, 20), (66, -2), (75, -27), (97, -43), (118, -44)], under + (.85,), 1.9)
        p.shape([(-86, 26), (-84, -8), (-66, -36), (-42, -44), (-22, -32), (-14, -8), (-20, 26)], tone(mid, .04, 1.1, .5))
        p.brush([(-44, -46), (-24, -34), (-14, -10), (-18, 14)], under + (.8,), 1.9)
        p.brush([(-60, -50), (-55, -34), (-57, -16)], under + (.45,), 1.2)
        for x, y, w in ((10, -30, 26), (24, -22, 22), (38, -29, 20)):
            p.brush([(x, y), (x + w * .5, y + 1.6), (x + w, y)], over + (.22,), 1.1)
    p.rim([(-50, -58), (-8, -62.5), (34, -59.5), (74, -58.5), (112, -63.5), (142, -54.5), (159, -29), (158, -8)])
    p.shape([(66, 24), (68, 14), (84, 9), (112, 9), (134, 13), (140, 22), (106, 26)], c['paw'])
    for x in (74, 81):
        p.brush([(x + 1, 13), (x - 1.5, 17), (x - 1, 22)], under + (.8,), 1.2, .5)


def forelegs(p, c):
    dark, mid, _ = c['coat']
    under = tone(dark, -.07, .5)
    p.shape([(-168, 21), (-170, 14), (-158, 9), (-132, 8), (-108, 10), (-104, 20), (-130, 23)], tone(c['paw'], -.10, .8))
    p.shape([(-184, 25), (-188, 18), (-180, 11), (-160, 8), (-116, 8), (-72, 6), (-40, 2), (-26, 12), (-34, 23), (-80, 25), (-130, 26)], c['paw'] if 'points' in c else p.lit(-184, -30, tone(c['paw'], -.03), c['paw']))
    if 'points' in c:
        with p.inside([(-184, 25), (-188, 18), (-180, 11), (-160, 8), (-116, 8), (-72, 6), (-40, 2), (-26, 12), (-34, 23), (-80, 25), (-130, 26)]):
            p.shape([(-96, 0), (-84, 14), (-92, 30), (-10, 30), (-10, -10)], mid)
    for x in (-178, -169.5, -161):
        p.brush([(x + 2, 11.5), (x - 1.6, 16), (x - .6, 23)], under + (.85,), 1.2, .5)
    for x, y in ((-187, 21), (-180, 24.4), (-171, 25.4)):
        p.oval(x, y, 1.9, 1.3, DARK, .3)


def collar(p, c):
    p.shape([(-78, -54), (-64, -57), (-52, -38), (-49, -10), (-54, 10), (-66, 15), (-62, -8), (-66, -34)], c['collar'])
    p.brush([(-65, -56), (-53, -37), (-50, -10), (-54, 9)], tone(c['collar'], .16), 1.2)
    p.oval(-58, 16, 5.4, 5.6, (.62, .8, 0))
    p.oval(-59, 15, 3.6, 3.8, (.90, .75, 0))


def skull(p, c):
    dark, mid, light = c['coat']
    under = tone(dark, -.07, .5)
    head = [(-80, -58), (-100, -67), (-120, -65), (-133, -56), (-143, -46), (-157, -40), (-172, -34), (-187, -27), (-197, -20), (-200, -12), (-196, -4), (-184, 2), (-162, 8), (-138, 11), (-112, 13), (-88, 11), (-72, -2), (-66, -26), (-70, -46)]
    p.shape(head, p.lit(-200, -66, tone(mid, -.02), tone(mid, .06, 1.1)))
    with p.inside(head):
        if 'points' in c:
            p.shape([(-206, -26), (-182, -28), (-162, -22), (-148, -10), (-128, -2), (-112, 2), (-112, 20), (-200, 16)], c['points'])
            p.oval(-133, -50, 6.6, 3.8, c['points'], -.6)
        p.shape([(-126, -70), (-136, -54), (-146, -44), (-172, -33), (-198, -20), (-190, -18), (-168, -26), (-146, -35), (-130, -42), (-112, -56), (-100, -72)], tone(light, .04, 1, .40))
        p.shape([(-198, -3), (-186, -1), (-170, 2.4), (-152, 1.6), (-140, -4), (-134, 2), (-140, 8), (-110, 8), (-84, 4), (-80, 20), (-196, 18)], under + (.55,))
        p.shape([(-120, -6), (-104, -14), (-86, -10), (-76, 2), (-90, 12), (-112, 9)], tone(mid, .06, 1, .4))
        p.shape([(-138, -40), (-128, -45), (-116, -43), (-110, -36), (-120, -32), (-132, -33)], tone(mid, .08, 1.05, .75))
    p.brush([(-193, -4), (-184, .6), (-170, 3.2), (-154, 2.6), (-143, -2), (-138, -8)], DARK, 1.7, .5)
    p.brush([(-140, -10), (-136, -9), (-134, -5)], DARK, 1.1, .4)
    for x, y in ((-178, -13), (-171, -9), (-168, -15), (-161, -10), (-175, -7)):
        p.oval(x, y, .9, .7, under + (.8,))
    p.shape([(-202, -14), (-198, -22), (-189, -24), (-183, -18), (-185, -10), (-192, -6), (-199, -8)], (.07, 0, .15))
    p.shape([(-199, -17), (-195, -21), (-189, -21), (-190, -18), (-195, -17)], (.52, .18, .05, .9))
    p.brush([(-198, -11), (-194, -12.6), (-190, -10.6)], (.01, 0, .1), 1.4, .5)


def lids(p, c):
    p.asleep([(-135, -35.5), (-129, -31.6), (-121, -31.4), (-114, -35)], c.get('eye', DARK if 'lid' not in c else c['lid']))


def brow(p, c):
    mid = c['coat'][1]
    p.brush([(-137, -42), (-128, -47), (-117, -45), (-111, -40)], tone(mid, .16, 1.2, .7), 1.1)
    p.rim([(-104, -67.5), (-120, -65.5), (-133, -56.5), (-143, -46.5), (-157, -40.5), (-172, -34.5), (-186, -27.6)], 1.7 if not p.flip else 2.6)


def dachshund(p, coat):
    c = SAUSAGES[coat]
    p.rest_on(-20, 196)
    for part in (lying, forelegs, collar, skull, lids, brow):
        part(p, c)


def dachshund_ear(p, coat):
    a, b = SAUSAGES[coat]['ear']
    ear = [(-106, -61), (-94, -66), (-80, -61), (-69, -45), (-61, -22), (-57, 2), (-61, 19), (-73, 28), (-88, 24), (-98, 10), (-105, -10), (-110, -36)]
    p.shape([(x + 3.4, y + 2.4) for x, y in ear], (.04, 0, .3, .38))
    p.shape(ear, p.lit(-110, -57, a, b))
    with p.inside(ear):
        p.shape([(-112, -64), (-96, -60), (-92, -34), (-90, -6), (-84, 20), (-100, 26), (-116, -10)], tone(a, -.05, .7, .6))
        p.brush([(-90, -58), (-80, -38), (-74, -14), (-72, 10)], tone(b, .10, 1.1, .35), 2.6)
        p.brush([(-80, -52), (-70, -30), (-66, -8)], tone(b, .10, 1.1, .3), 1.8)
    p.rim([(-94, -66.4), (-80, -61.4), (-69, -45.4), (-61, -22), (-57, 2), (-60, 16)] if not p.flip else [(-94, -66.4), (-106, -61.4), (-110, -36), (-105, -10), (-98, 9)], 1.9)


# cat

CATS = {
    'tabby': dict(coat=((.22, .05, .55), (.31, .20, .5), (.46, .50, .35)), mark=(.12, .03, .5), chest=(.52, .22, .35), inner=(.48, .52, .2)),
    'black': dict(coat=((.07, 0, .3), (.12, .05, .3), (.24, .30, .25)), chest=(.16, .08, .3), inner=(.34, .36, .2), lid=(.60, .5, 0), nose=(.30, .24, .1)),
    'cream': dict(coat=((.62, .06, .35), (.76, .16, .30), (.92, .32, .15)), chest=(.95, .18, .1), inner=(.62, .50, .2), eye=(.22, .05, .4)),
    'ginger': dict(coat=((.42, .54, .4), (.55, .64, .35), (.72, .74, .2)), mark=(.32, .52, .45), chest=(.86, .40, .2), inner=(.62, .66, .1), eye=(.14, .1, .5)),
}


def cat(p, coat):
    c = CATS[coat]
    dark, mid, light = c['coat']
    under = tone(dark, -.08, .4)
    body = [(-128, 8), (-136, -22), (-116, -60), (-66, -88), (-4, -96), (60, -84), (110, -52), (130, -12), (114, 14), (40, 22), (-60, 21)]
    p.rest_on(0, 162, 16)
    fur = p.lit(-141, 130, dark, mid, light)
    p.shape(body, fur)
    p.tufts([(-116, -61), (-66, -89), (-4, -97), (60, -85), (110, -53), (130, -14)], fur, 5, .9)
    with p.inside([(x * 1.03, y * 1.04) for x, y in body]):
        p.shape([(-100, -72), (-50, -100), (10, -104), (80, -84), (134, -34), (140, 0), (118, -30), (78, -62), (20, -78), (-40, -74)], tone(light, .05, 1, .34))
        if 'mark' in c:
            for x, w, d in ((-58, 8, 34), (-30, 9, 44), (0, 10, 50), (30, 10, 48), (58, 9, 42), (84, 8, 34)):
                top = -96 + abs(x) ** 1.7 * .013
                p.brush([(x, top - 6), (x + 7, top + d * .4), (x + 5, top + d)], c['mark'] + (.85,), w, .8, -.1)
            for x, w, d in ((-44, 4, 22), (-14, 4, 28), (16, 4, 30), (45, 4, 26), (72, 4, 22)):
                top = -96 + abs(x) ** 1.7 * .013
                p.brush([(x, top - 4), (x + 6, top + d * .5), (x + 5, top + d)], c['mark'] + (.55,), w, .8, -.1)
        p.shape([(48, 26), (42, -10), (62, -42), (96, -46), (124, -20), (130, 10), (112, 28)], tone(light, 0, 1, .32))
        p.brush([(50, 12), (43, -12), (62, -43), (88, -48)], under + (.7,), 2.2)
        p.shape([(-130, 30), (-120, 6), (-40, 2), (50, 6), (140, 4), (140, 34)], under + (.55,))
        p.hairs((-90, -80, 116, -10), 70, 9, .35, (tone(light, .08, 1, .35), tone(dark, -.05, 1, .35)), 1)
    p.rim([(-66, -90), (-4, -98.4), (60, -86.4), (110, -54), (131, -16)], 3)
    tail = spline([(108, -40), (127, -16), (119, 9), (92, 24), (40, 30), (-20, 28), (-60, 18)], 10)
    last = len(tail) - 1
    grow = lambda t: 24 * min(1, .16 + t * 3.4) ** .8 * min(1, (.06 + (1 - t) * 7)) ** .5
    fill(taper(p.at(tail), [grow(i / last) * p.scale for i in range(last + 1)]), p.lit(-70, 130, tone(dark, -.02), mid))
    if 'mark' in c:
        for (x, y), k in zip(((104, 19), (80, 27), (54, 29), (28, 30), (2, 29.6), (-24, 28)), (6, 6, 6, 6, 6, 6)):
            slant = 3 if x < 90 else 7
            p.brush([(x - slant, y - 11), (x + 1, y), (x - 1, y + 11)], c['mark'] + (.8,), k, .6, .6)
    p.brush([(121, -4), (110, 11), (84, 18), (40, 21), (-10, 19)], tone(light, .04, 1, .6), 2)
    p.shape([(-120, 24), (-122, 13), (-104, 7), (-74, 8), (-60, 16), (-70, 26), (-98, 28)], tone(c['chest'], -.06))
    for x in (-112, -104):
        p.brush([(x + 1, 12), (x - 1, 17), (x, 24)], under + (.7,), 1.4, .5)
    head = [(-152, -8), (-151, -34), (-138, -50), (-110, -56), (-82, -50), (-66, -30), (-64, -8), (-76, 9), (-98, 18), (-120, 18), (-142, 9)]
    skin = p.lit(-152, -64, tone(dark, .02), tone(mid, .03))
    p.shape(head, skin)
    p.tufts([(-142, 10), (-152, -8), (-152, -30)], skin, 5, -.4)
    p.tufts([(-66, -30), (-63, -8), (-76, 10)], skin, 5, .4)
    with p.inside(head):
        if 'mark' in c:
            for x, y, w in ((-118, -55, 3.4), (-109, -57, 3.8), (-100, -55, 3.4)):
                p.brush([(x, y), (x + (x + 109) * -.10, y + 9), (x + (x + 109) * -.25, y + 17)], c['mark'] + (.85,), w, .8)
            for s in (-1, 1):
                for y in (-14, -5):
                    p.brush([(-109 + s * 44, y - 2), (-109 + s * 34, y + 1), (-109 + s * 27, y)], c['mark'] + (.7,), 2.4, .6)
        p.shape([(-134, 2), (-122, -8), (-109, -11), (-96, -8), (-84, 2), (-90, 24), (-128, 24)], tone(c['chest'], 0, 1, .85))
    eye = c.get('lid', c.get('eye', DARK))
    p.asleep([(-140, -19), (-134, -14.4), (-127, -14.2), (-121, -17.6)], eye, 2.2, 2)
    p.asleep([(-97, -17.6), (-91, -14.2), (-84, -14.4), (-78, -19)], eye, 2.2, 0)
    for s in (0, 1, 2):
        p.brush([(-82 + s * 2, -15.4 - s * 1.2), (-80 + s * 2.4, -13), (-77.4 + s * 2.6, -12.4)], eye, 1.1, 1)
    p.shape([(-113.6, -7), (-109, -8.4), (-104.4, -7), (-109, -2.4)], c.get('nose', (.60, .62, .1)))
    p.brush([(-109, -3), (-110, 2.4), (-115, 4.6), (-119, 3)], DARK, 1.3, .6)
    p.brush([(-109, -3), (-108, 2.4), (-103, 4.6), (-99, 3)], DARK, 1.3, .6)
    for s in (-1, 1):
        for y0, y1 in ((-1, -5), (2, 2), (5, 9)):
            p.brush([(-109 + s * 13, y0), (-109 + s * 32, (y0 + y1) / 2 - 1), (-109 + s * 52, y1)], (.90, .12, .1, .6), .9, 1)


def cat_ear(p, coat, far=False):
    c = CATS[coat]
    dark, mid, _ = c['coat']
    if far:
        p.shape([(-147, -36), (-151, -62), (-148, -76), (-138, -70), (-122, -52)], tone(dark, .02))
        p.shape([(-143, -42), (-146, -62), (-144, -68), (-137, -62), (-128, -52)], c['inner'])
        return
    p.shape([(-98, -52), (-82, -70), (-71, -78), (-66, -66), (-66, -36), (-78, -40)], tone(mid, -.03))
    p.shape([(-90, -51), (-80, -64), (-73, -70), (-70, -62), (-70, -44), (-79, -46)], c['inner'])
    for x in (-86, -81, -77):
        p.brush([(x, -44), (x + 2.4, -52), (x + 5, -58)], tone(c['chest'], .05, 1, .8), 1.5, .8)
    p.rim([(-82, -70.6), (-71, -78.6), (-65.6, -66), (-65.6, -44)], 1.8)


# corgi

CORGIS = {
    'red': dict(coat=((.42, .46, .5), (.55, .56, .4), (.72, .68, .25)), face=((.48, .50, .45), (.60, .58, .35)), ear=(.42, .46, .5)),
    'tricolour': dict(coat=((.08, 0, .3), (.13, .05, .3), (.27, .32, .25)), face=((.46, .50, .45), (.52, .54, .4)), ear=(.10, .02, .3)),
    'sable': dict(coat=((.27, .20, .6), (.40, .36, .5), (.60, .58, .3)), face=((.38, .32, .55), (.50, .46, .4)), ear=(.23, .14, .6)),
}
SNOW = ((.78, .05, .1), (.90, .12, .06), (.98, .22, .03))


def corgi(p, coat):
    c = CORGIS[coat]
    dark, mid, light = c['coat']
    under = tone(dark, -.08, .5)
    body = [(-70, 20), (-96, -12), (-86, -52), (-48, -78), (6, -86), (62, -84), (110, -66), (134, -30), (130, 4), (108, 21), (30, 24)]
    p.rest_on(-10, 178)
    fur = p.lit(-92, 134, dark, mid, light)
    p.shape(body, fur)
    p.tufts([(-60, -72), (-20, -84), (30, -87), (80, -80), (116, -60), (134, -28)], fur, 5, .9)
    with p.inside([(x * 1.03, y * 1.03) for x, y in body]):
        p.shape([(-80, -66), (-30, -94), (40, -98), (110, -80), (144, -30), (128, -34), (100, -60), (50, -70), (0, -70), (-40, -60)], tone(light, .05, 1, .36))
        p.shape([(86, 32), (88, -4), (104, -32), (130, -42), (150, -10), (138, 32)], SNOW[0])
        p.tufts([(88, 20), (89, -6), (105, -33), (128, -43)], SNOW[0], 6, .2)
        p.shape([(44, 32), (40, -8), (60, -40), (94, -38), (110, -2), (102, 32)], tone(mid, .03, 1, .92))
        p.brush([(43, 22), (41, -10), (61, -41), (90, -40)], under + (.75,), 2.2)
        p.hairs((-60, -76, 108, -14), 80, 11, .3, (tone(light, .08, 1, .4), under + (.35,)), 1.2)
        p.shape([(-100, 34), (-80, 6), (0, 4), (60, 10), (150, 8), (150, 36)], under + (.5,))
    p.rim([(-48, -80), (6, -88.4), (62, -86.4), (110, -68), (135, -31)], 2.9)
    p.shape([(36, 25), (40, 13), (68, 8), (100, 14), (104, 23), (74, 27)], p.lit(36, 104, SNOW[0], SNOW[1]))
    for x in (47, 56):
        p.brush([(x + 1, 13), (x - 2, 18), (x - 1, 24)], (.46, .04, .2, .8), 1.4, .5)
    bib = [(-54, 23), (-88, 6), (-92, -34), (-66, -58), (-40, -44), (-28, -14), (-32, 20)]
    white = p.lit(-92, -28, SNOW[0], SNOW[1])
    p.shape(bib, white)
    p.tufts([(-58, -56), (-40, -44), (-27, -14), (-31, 18)], white, 8, .9)
    with p.inside(bib):
        p.hairs((-76, -44, -36, 14), 34, 14, 1.25, (SNOW[2] + (.9,), (.62, .04, .15, .55)), 1.7)
    p.shape([(-134, 22), (-136, 14), (-120, 9), (-96, 10), (-92, 20), (-112, 24)], tone(SNOW[0], -.14))
    p.shape([(-160, 25), (-163, 16), (-148, 9), (-104, 8), (-62, 6), (-36, 8), (-34, 22), (-80, 27), (-130, 27)], p.lit(-160, -34, SNOW[0], SNOW[1]))
    for x in (-153, -144.5, -136):
        p.brush([(x + 2, 11.5), (x - 1.4, 17), (x - .4, 25)], (.46, .04, .2, .85), 1.3, .5)
    head = [(-142, -54), (-120, -69), (-90, -69), (-66, -53), (-57, -24), (-70, 2), (-102, 13), (-136, 13), (-160, 6), (-172, -6), (-166, -20), (-150, -32)]
    p.shape(head, p.lit(-160, -58, c['face'][0], c['face'][1]))
    with p.inside(head):
        p.shape([(-136, -74), (-126, -76), (-127, -44), (-136, -28), (-152, -22), (-150, -40)], SNOW[1])
        p.shape([(-180, -14), (-160, -28), (-140, -26), (-122, -12), (-100, 0), (-78, -4), (-58, -24), (-52, 4), (-90, 24), (-180, 20)], p.lit(-172, -60, SNOW[0], SNOW[1]))
        p.shape([(-180, 5), (-150, 6), (-120, 9), (-90, 9), (-64, 0), (-64, 22), (-180, 24)], (.46, .03, .2, .42))
        p.shape([(-122, -40), (-110, -46), (-98, -42), (-94, -34), (-106, -30), (-118, -32)], tone(c['face'][1], .06, 1, .7))
    p.tufts([(-60, -30), (-57, -18), (-68, 2), (-90, 11)], SNOW[1], 6, .5)
    for x, y in ((-152, -11), (-146, -7), (-143, -13), (-138, -8)):
        p.oval(x, y, 1, .8, (.40, .04, .2, .8))
    p.shape([(-175, -9), (-171, -16), (-163, -17), (-158, -12), (-161, -6), (-168, -3)], (.07, 0, .15))
    p.shape([(-172, -11), (-169, -14.6), (-164, -14.6), (-165, -12), (-169, -11)], (.52, .18, .05, .9))
    p.brush([(-167, -3), (-162, 2.6), (-150, 5), (-138, 2), (-133, -4)], DARK, 1.6, .5)
    p.asleep([(-153, -31), (-149, -28), (-144, -28.4)], DARK, 1.9, 0)
    p.asleep([(-120, -31), (-114, -26.8), (-105, -26.6), (-98, -30.6)], DARK, 2.2)
    p.rim([(-90, -69.6), (-66, -53.6), (-57, -26)] if not p.flip else [(-96, -70), (-120, -69.6), (-140, -56), (-150, -33), (-166, -20.6)], 2)


def corgi_ear(p, coat, far=False):
    c = CORGIS[coat]['ear']
    if far:
        p.shape([(-141, -48), (-151, -82), (-147, -106), (-138, -110), (-126, -94), (-110, -62)], tone(c, -.04))
        p.shape([(-136, -56), (-143, -82), (-140, -97), (-132, -90), (-120, -64)], (.60, .44, .2))
        return
    p.shape([(-108, -60), (-96, -96), (-82, -114), (-72, -112), (-64, -90), (-66, -50), (-84, -54)], c)
    p.shape([(-98, -62), (-90, -88), (-80, -102), (-74, -98), (-72, -80), (-75, -58), (-86, -58)], (.66, .46, .2))
    for x in (-92, -86, -81):
        p.brush([(x, -56), (x + 2.6, -68), (x + 5, -78)], (.90, .30, .1, .7), 1.8, .8)
    p.rim([(-82, -114.6), (-71.6, -112.6), (-63.6, -90), (-65.6, -56)], 2)


# rabbit

RABBITS = {
    'grey': dict(coat=((.38, .01, .1), (.50, .06, .1), (.70, .32, .1)), ear=((.36, .01, .1), (.50, .10, .1)), belly=(.78, .06, .1)),
    'white': dict(coat=((.70, .02, .1), (.83, .08, .06), (.97, .26, .03)), ear=((.66, .03, .1), (.82, .14, .1)), belly=(.95, .10, .05), eye=(.28, .2, .2)),
    'brown': dict(coat=((.26, .10, .8), (.37, .24, .7), (.56, .50, .4)), ear=((.24, .10, .8), (.38, .26, .6)), belly=(.74, .16, .3)),
}


def rabbit(p, coat):
    c = RABBITS[coat]
    dark, mid, light = c['coat']
    under = tone(dark, -.09, .6)
    body = [(-70, 20), (-92, -14), (-80, -58), (-40, -86), (10, -98), (62, -90), (98, -60), (113, -18), (103, 12), (70, 23), (0, 24)]
    p.rest_on(6, 142, 18, 18)
    p.oval(113, -6, 19, 17, c['belly'])
    p.tufts([(104, -22), (124, -18), (131, -4), (122, 9)], c['belly'], 6, .3)
    fur = p.lit(-92, 113, dark, mid, light)
    p.shape(body, fur)
    p.tufts([(-40, -87), (10, -99), (62, -91), (98, -61), (113, -20)], fur, 4, .9)
    with p.inside([(x * 1.02, y * 1.03) for x, y in body]):
        p.shape([(-50, -92), (20, -108), (90, -84), (122, -20), (104, -34), (70, -66), (10, -78), (-30, -72)], tone(light, .05, 1, .36))
        p.shape([(20, 32), (10, -8), (32, -46), (72, -52), (104, -20), (110, 32)], tone(light, 0, 1, .34))
        p.brush([(16, 18), (11, -12), (33, -47), (66, -53)], under + (.65,), 2)
        p.shape([(-90, 32), (-60, 6), (0, 6), (60, 10), (124, 6), (124, 34)], under + (.45,))
        p.hairs((-60, -86, 100, -4), 90, 8, .5, (tone(light, .08, 1, .4), under + (.35,)), 1)
    p.rim([(-30, -89.6), (10, -99.6), (62, -91.6), (98, -61.4), (114, -20)], 2.7)
    p.shape([(4, 25), (10, 14), (44, 10), (82, 14), (88, 23), (50, 27)], p.lit(4, 88, mid, light))
    p.shape([(-108, -58), (-90, -80), (-50, -106), (-12, -121), (3, -113), (-9, -96), (-46, -72), (-82, -50)], p.lit(-108, 3, c['ear'][0], tone(c['ear'][1], -.05)))
    p.rim([(-90, -80.6), (-50, -106.6), (-12, -121.6), (2, -114)], 1.7)
    head = [(-137, -18), (-131, -44), (-109, -61), (-80, -59), (-58, -41), (-53, -12), (-68, 11), (-98, 19), (-126, 10)]
    p.shape(head, p.lit(-137, -53, tone(dark, .04), tone(mid, .06)))
    with p.inside(head):
        p.shape([(-146, -12), (-128, -22), (-113, -10), (-98, 4), (-74, 6), (-68, 26), (-144, 26)], c['belly'])
        p.shape([(-114, -34), (-103, -39), (-91, -36), (-88, -27), (-102, -24), (-112, -26)], tone(mid, .10, 1, .6))
        p.hairs((-110, -54, -62, -2), 30, 6, .5, (tone(light, .06, 1, .4), under + (.3,)), .9)
    p.asleep([(-111, -26), (-105, -21.8), (-97, -21.6), (-91, -25.4)], c.get('eye', DARK))
    p.shape([(-138, -20), (-133, -23.4), (-127.4, -20.6), (-130, -15.6), (-135.4, -15.4)], (.60, .62, .1))
    p.brush([(-132, -15), (-130, -9.6), (-124, -7), (-118, -8.6)], (.14, .05, .3), 1.3, .6)
    for y0, y1 in ((-11, -15), (-8, -7), (-5, 2)):
        p.brush([(-124, y0), (-140, (y0 + y1) / 2 - 1), (-158, y1)], (.94, .12, .1, .6), .8, 1)
    p.shape([(-114, 25), (-116, 16), (-96, 11), (-66, 14), (-60, 23), (-86, 28)], p.lit(-114, -60, tone(mid, -.02), tone(mid, .06)))


def rabbit_ear(p, coat, far=False):
    a, b = RABBITS[coat]['ear']
    ear = [(-96, -50), (-78, -67), (-36, -86), (6, -93), (22, -82), (8, -67), (-34, -51), (-76, -36)]
    p.shape([(x + 2, y + 4) for x, y in ear], (.05, 0, .2, .30))
    p.shape(ear, p.lit(-96, 22, a, b))
    p.shape([(-80, -51), (-62, -61), (-28, -75), (5, -81), (11, -75), (-26, -60), (-62, -45)], (.62, .50, .15))
    p.rim([(-78, -67.6), (-36, -86.6), (6, -93.6), (22, -83)], 1.8)


# hedgehog

HEDGEHOGS = {
    'brown': dict(coat=((.13, .03, .8), (.22, .12, .7), (.36, .36, .5)), tips=((.62, .30, .4), (.50, .16, .5), (.80, .46, .2)), face=((.56, .20, .5), (.70, .30, .35))),
    'grey': dict(coat=((.14, 0, .2), (.24, .04, .2), (.40, .30, .15)), tips=((.70, .06, .1), (.54, .03, .1), (.90, .30, .05)), face=((.68, .06, .2), (.82, .16, .15))),
}


def hedgehog(p, coat):
    c = HEDGEHOGS[coat]
    body = [(-64, 18), (-84, -10), (-76, -48), (-44, -78), (4, -90), (52, -78), (86, -44), (96, -6), (84, 18), (20, 24)]
    p.rest_on(-8, 124, 18, 18)
    root = (-84, 26)

    def spine(x, y, length, paint, width):
        a = math.atan2(y - root[1], x - root[0]) + .34
        p.sharp([(x - math.sin(a) * width, y + math.cos(a) * width), (x + math.cos(a) * length, y + math.sin(a) * length), (x + math.sin(a) * width, y - math.cos(a) * width)], paint)
    shade = p.lit(-90, 100, *c['coat'])
    outline = [body[i] for i in range(1, 8)]
    for (x0, y0), (x1, y1) in zip(outline, outline[1:]):
        for i in range(13):
            t, k = (i + p.r.uniform(-.3, .3)) / 13, p.r.uniform(.90, .97)
            spine(lerp(x0, x1, t) * k, lerp(y0, y1, t) * k - 3, p.r.uniform(18, 27), shade, 2.4)
    p.shape(body, shade)
    with p.inside(body):
        quills = [(p.r.uniform(-84, 98), p.r.uniform(-92, 22)) for _ in range(760)]
        for x, y in sorted(quills, key=lambda q: math.dist(q, root), reverse=True):
            tip = p.r.choice(c['tips'])
            side = (90 - x if p.flip else x + 90) / 180
            glow = side * .7 + (20 - y) / 110 * .3
            spine(x, y, p.r.uniform(13, 21), (c['coat'][0][0] * .8, 0, .4, .55), 2.2)
            spine(x, y, p.r.uniform(12, 19), (tip[0] * (.45 + .55 * glow), tip[1] * glow, tip[2], .85), 1.05)
        p.oval(6, 26, 104, 16, (.04, 0, .3, .35))
    p.shape([(16, 26), (20, 15), (44, 12), (62, 17), (62, 25), (40, 28)], c['face'][0])
    p.oval(-66, -36, 10, 11, c['face'][0], -.3)
    p.oval(-65, -35, 5.8, 7, (.46, .40, .3), -.3)
    face = [(-60, -34), (-80, -34), (-98, -20), (-118, -6), (-129, 2), (-123, 11), (-100, 17), (-66, 20), (-48, 8), (-46, -16)]
    p.shape(face, p.lit(-126, -46, c['face'][0], c['face'][1]))
    with p.inside(face):
        p.hairs((-72, -34, -46, 14), 44, 9, 0, (c['tips'][0] + (.8,), c['coat'][1] + (.5,)), 1.4, .5)
        p.shape([(-130, 8), (-110, 12), (-80, 13), (-50, 6), (-50, 26), (-126, 24)], tone(c['face'][0], -.18, .6, .4))
    p.oval(-127, 1.6, 6, 5.2, (.06, 0, .2))
    p.oval(-128.6, -.4, 2.2, 1.4, (.70, .2, .1))
    p.asleep([(-100, -10), (-95.4, -6.6), (-90, -6.6), (-86, -9.6)], DARK, 1.9)
    p.brush([(-122, 9), (-112, 11), (-102, 8)], (.14, .05, .3), 1.4, .5)
    p.shape([(-92, 25), (-94, 17), (-78, 13), (-58, 16), (-56, 24), (-74, 27)], c['face'][0])


BOOKS, TABLE, CORNER = P(54.5, 4.7, 16), (1700.0, 772.0), (0.0, 0.0)
SPECIES = {
    'cat': dict(coats=CATS, body=cat, ear=cat_ear, far=True, root=(-80, -46), reach=34, twitch=13, flick=(5.2, 6.5), chest=(10, 120), calm=.10, breath=5.6, swell=.040,
                right=(1.66, (1788, 776)), left=(1.92, (404, 900))),
    'dachshund': dict(coats=SAUSAGES, body=dachshund, ear=dachshund_ear, root=(-93, -57), reach=88, twitch=-15, flick=(2.3, 4.2), chest=(14, 112), calm=.16, breath=7.6, swell=.055,
                      right=(2.04, (1938, 786)), left=(2.36, (222, 920))),
    'corgi': dict(coats=CORGIS, body=corgi, ear=corgi_ear, far=True, root=(-86, -58), reach=58, twitch=10, flick=(4.4, 6.2), chest=(20, 110), calm=.14, breath=6.6, swell=.045,
                  right=(2.24, (1922, 784)), left=(2.60, (242, 918))),
    'rabbit': dict(coats=RABBITS, body=rabbit, ear=rabbit_ear, root=(-84, -50), reach=110, twitch=-8, flick=(3.0, 5.0), chest=(20, 96), calm=.20, breath=3.8, swell=.035,
                   right=(1.24, (1716, 718)), left=(1.56, (430, 900))),
    'hedgehog': dict(coats=HEDGEHOGS, body=hedgehog, chest=(10, 90), calm=.10, breath=4.6, swell=.040,
                     right=(1.34, (1712, 716)), left=(1.60, (430, 902))),
}
SMALL = ('rabbit', 'hedgehog')


def layers():
    out = {}
    for name, s in SPECIES.items():
        for spot in ('right', 'left'):
            scale, origin = s[spot]
            pose = lambda scale=scale, origin=origin, spot=spot: Pose(scale, origin, spot == 'left', 7)
            for coat in s['coats']:
                def body(s=s, coat=coat, pose=pose):
                    p = pose()
                    if s.get('far'):
                        s['ear'](p, coat, True)
                    s['body'](p, coat)
                out[f'pet-{name}-{coat}-{spot}'] = body
                if 'ear' in s:
                    out[f'pet-{name}-{coat}-{spot}-ear'] = lambda s=s, coat=coat, pose=pose: s['ear'](pose(), coat)
    return out


def facts():
    out = {}
    for name, s in SPECIES.items():
        out[name] = dict(coats=list(s['coats']), small=name in SMALL, breath=s['breath'], swell=s['swell'], flick=s.get('flick', (1, 1)))
        for spot in ('right', 'left'):
            p = Pose(*s[spot], spot == 'left')
            x, y = p.spot(s['chest'][0], 21)
            spec = dict(chest=[round(x, 1), round(s['chest'][1] * p.scale, 1), round(y, 1), s['calm']])
            if 'ear' in s:
                spec |= dict(root=[round(v, 1) for v in p.spot(*s['root'])], reach=round(s['reach'] * p.scale, 1), twitch=-s['twitch'] if p.flip else s['twitch'])
            out[name][spot] = spec
    return out
