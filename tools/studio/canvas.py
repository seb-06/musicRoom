import math
import random
from contextlib import contextmanager

import cairo
import numpy as np

WIDTH, HEIGHT = 1920, 1080
SCALE = 4 / 3

SKY, LAND, WATER = (1, 1, 0), (1, 0, 0), (1, 0, 1)
THING, GLOBE, COVER = (0, 0, 0), (0, 1, 0), (0, 0, 1)


class Sheet:
    def __init__(self, height=HEIGHT, outside=False):
        self.size = round(WIDTH * SCALE), round(height * SCALE)
        self.mark = SKY if outside else THING
        self.surfaces, self.contexts = [], []
        for _ in range(2):
            s = cairo.ImageSurface(cairo.FORMAT_ARGB32, *self.size)
            c = cairo.Context(s)
            c.scale(SCALE, SCALE)
            c.set_line_cap(cairo.LINE_CAP_ROUND)
            c.set_line_join(cairo.LINE_JOIN_ROUND)
            self.surfaces.append(s)
            self.contexts.append(c)
        if outside:
            c.set_source_rgb(*SKY)
            c.paint()

    def pixels(self, i):
        self.surfaces[i].flush()
        w, h = self.size
        a = np.ndarray((h, w, 4), np.uint8, self.surfaces[i].get_data()).astype(np.float32)[:, :, [2, 1, 0, 3]]
        alpha = np.maximum(a[:, :, 3:], 1)
        a[:, :, :3] = np.minimum(a[:, :, :3] * 255 / alpha, 255)
        return a


sheet = None


def begin(**options):
    global sheet
    sheet = Sheet(**options)
    return sheet


@contextmanager
def marking(mark):
    before, sheet.mark = sheet.mark, mark
    yield
    sheet.mark = before


def stops(gradient, items):
    for at, c in items:
        gradient.add_color_stop_rgba(at, *(tuple(c) + (1,) * (4 - len(c))))
    return gradient


def lin(x0, y0, x1, y1, *items):
    return stops(cairo.LinearGradient(x0, y0, x1, y1), items)


def rad(x, y, r, *items):
    return stops(cairo.RadialGradient(x, y, 0, x, y, r), items)


def ink(c, paint):
    if isinstance(paint, cairo.Pattern):
        c.set_source(paint)
    else:
        c.set_source_rgba(*(tuple(paint) + (1,) * (4 - len(paint))))


def fill(path, paint, mark=True):
    base, marks = sheet.contexts
    base.new_path()
    path(base)
    ink(base, paint)
    base.fill()
    if mark:
        marks.new_path()
        path(marks)
        marks.set_source_rgb(*(sheet.mark if mark is True else mark))
        marks.fill()


def stroke(path, paint, width, mark=True):
    base, marks = sheet.contexts
    base.new_path()
    path(base)
    ink(base, paint)
    base.set_line_width(width)
    base.stroke()
    if mark:
        marks.new_path()
        path(marks)
        marks.set_source_rgb(*(sheet.mark if mark is True else mark))
        marks.set_line_width(width)
        marks.stroke()


def darken(path, amount):
    base = sheet.contexts[0]
    base.save()
    base.set_operator(cairo.OPERATOR_ADD)
    base.new_path()
    path(base)
    base.set_source_rgba(0, 0, amount, 1)
    base.fill()
    base.restore()


@contextmanager
def clip(path):
    for c in sheet.contexts:
        c.save()
        c.new_path()
        path(c)
        c.clip()
    yield
    for c in sheet.contexts:
        c.restore()


def poly(pts, close=True):
    def f(c):
        c.move_to(*pts[0])
        for p in pts[1:]:
            c.line_to(*p)
        if close:
            c.close_path()
    return f


def line(*pts):
    return poly(pts, False)


def rect(x, y, w, h):
    return poly([(x, y), (x + w, y), (x + w, y + h), (x, y + h)])


def smooth(pts, close=True):
    def f(c):
        n = len(pts)
        c.move_to(*pts[0])
        for i in range(n if close else n - 1):
            p0 = pts[(i - 1) % n] if close or i > 0 else pts[i]
            p1, p2 = pts[i], pts[(i + 1) % n]
            p3 = pts[(i + 2) % n] if close or i + 2 < n else p2
            c.curve_to(p1[0] + (p2[0] - p0[0]) / 6, p1[1] + (p2[1] - p0[1]) / 6,
                       p2[0] - (p3[0] - p1[0]) / 6, p2[1] - (p3[1] - p1[1]) / 6, *p2)
        if close:
            c.close_path()
    return f


def curve(pts):
    return smooth(pts, False)


def ell(x, y, rx, ry, rot=0):
    def f(c):
        c.save()
        c.translate(x, y)
        c.rotate(rot)
        c.scale(rx, ry)
        c.new_sub_path()
        c.arc(0, 0, 1, 0, 2 * math.pi)
        c.close_path()
        c.restore()
    return f


def spline(pts, n=10):
    out = []
    for i in range(len(pts) - 1):
        p0, p1, p2, p3 = pts[max(0, i - 1)], pts[i], pts[i + 1], pts[min(len(pts) - 1, i + 2)]
        for j in range(n):
            t = j / n
            out.append(tuple(.5 * (2 * p1[c] + (p2[c] - p0[c]) * t + (2 * p0[c] - 5 * p1[c] + 4 * p2[c] - p3[c]) * t * t + (3 * p1[c] - p0[c] - 3 * p2[c] + p3[c]) * t ** 3) for c in (0, 1)))
    return out + [pts[-1]]


def taper(pts, widths):
    left, right = [], []
    for i, (x, y) in enumerate(pts):
        a, b = pts[max(0, i - 1)], pts[min(len(pts) - 1, i + 1)]
        dx, dy = b[0] - a[0], b[1] - a[1]
        d = math.hypot(dx, dy) or 1
        w = widths[i] / 2
        left.append((x - dy / d * w, y + dx / d * w))
        right.append((x + dy / d * w, y - dx / d * w))
    return smooth(left + right[::-1])


def hull(pts):
    pts = sorted(set(pts))

    def half(items):
        out = []
        for p in items:
            while len(out) > 1 and (out[-1][0] - out[-2][0]) * (p[1] - out[-2][1]) <= (out[-1][1] - out[-2][1]) * (p[0] - out[-2][0]):
                out.pop()
            out.append(p)
        return out[:-1]
    return half(pts) + half(pts[::-1])


def noise1(seed, octaves=5, base=3):
    r = np.random.default_rng(seed)
    layers = [(base * 2 ** o, r.uniform(-1, 1, base * 2 ** o + 3), 0.52 ** o) for o in range(octaves)]

    def f(t):
        v = 0
        for n, a, g in layers:
            x = min(max(t, 0), 1) * n
            i = int(x)
            k = x - i
            k = k * k * (3 - 2 * k)
            v += (a[i] * (1 - k) + a[i + 1] * k) * g
        return v
    return f


def lerp(a, b, k):
    return a + (b - a) * k


def jitter(tone, r, amount=.025):
    return (max(0, tone[0] + r.uniform(-amount, amount)),) + tuple(tone[1:])


# camera

PITCH, DISTANCE, FOCAL = math.radians(27), 130.0, 2010.0
CENTRE, AIM = (960.0, 720.0), 12.0
COS, SIN = math.cos(PITCH), math.sin(PITCH)
EYE = (0.0, AIM + DISTANCE * SIN, -DISTANCE * COS)


def P(x, y, z):
    dx, dy, dz = x - EYE[0], y - EYE[1], z - EYE[2]
    depth = dz * COS - dy * SIN
    return CENTRE[0] + FOCAL * dx / depth, CENTRE[1] - FOCAL * (dy * COS + dz * SIN) / depth


def P3(pts):
    return poly([P(*p) for p in pts])


def circ(x, y, z, r, n=96):
    return poly([P(x + r * math.cos(a), y, z + r * math.sin(a)) for a in np.linspace(0, 2 * math.pi, n, endpoint=False)])


def rounded(x0, x1, z0, z1, y, r, n=10):
    pts = []
    for cx, cz, a0 in ((x1 - r, z1 - r, 0), (x0 + r, z1 - r, 90), (x0 + r, z0 + r, 180), (x1 - r, z0 + r, 270)):
        for i in range(n + 1):
            a = math.radians(a0 + 90 * i / n)
            pts.append((cx + r * math.cos(a), y, cz + r * math.sin(a)))
    return pts


def wood(tone, warm=0, amount=1):
    return tone, warm, amount


def shadow(pts, strength=.5, spread=5):
    n = 26
    each = 1 - (1 - strength) ** (1 / n)
    cx = sum(p[0] for p in pts) / len(pts)
    cz = sum(p[2] for p in pts) / len(pts)
    for i in range(n):
        k = .90 + .034 * spread * i / n
        fill(P3([(cx + (x - cx) * k, y, cz + (z - cz) * k) for x, y, z in pts]), wood(.05) + (each,))


def box(x0, x1, y0, y1, z0, z1, top, front, side=None):
    if x1 < 0 and side:
        fill(P3([(x1, y0, z0), (x1, y0, z1), (x1, y1, z1), (x1, y1, z0)]), side)
    if x0 > 0 and side:
        fill(P3([(x0, y0, z0), (x0, y0, z1), (x0, y1, z1), (x0, y1, z0)]), side)
    fill(P3([(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0)]), front)
    fill(P3([(x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1)]), top)


def soft(x, y, rx, ry, paint, strength):
    for c, colour in zip(sheet.contexts, (paint, sheet.mark)):
        c.save()
        c.translate(x, y)
        c.scale(rx, ry)
        if c is sheet.contexts[0]:
            c.set_source(rad(0, 0, 1, (0, paint + (strength,)), (.55, paint + (strength * .82,)), (.8, paint + (strength * .34,)), (1, paint + (0,))))
        else:
            c.set_source_rgb(*colour)
        c.new_sub_path()
        c.arc(0, 0, 1, 0, 2 * math.pi)
        c.fill()
        c.restore()


def dome(x, y, z, r, height, side, top, edge=None, steps=10):
    for k in range(steps):
        fill(circ(x, y + height * k / steps, z, r), side)
    fill(circ(x, y + height, z, r), top)
    if edge:
        stroke(circ(x, y + height, z, r), edge, 1.4)


def hoop(x, y, z, r):
    """a level ring for round things: seen straight on and always above its foot, so nothing leans near the edge of the picture"""
    dy, dz = y - EYE[1], z - EYE[2]
    wide = r * FOCAL / (dz * COS - dy * SIN)
    return P(x, 0, z)[0], P(x, y, z)[1], wide, wide * -dy / math.hypot(dy, dz)


@contextmanager
def shaped(path):
    """everything drawn inside is cut to this outline in one go, which keeps the edge smooth"""
    for c in sheet.contexts:
        c.push_group()
    yield
    for c in sheet.contexts:
        c.pop_group_to_source()
        c.new_path()
        path(c)
        c.fill()


def lathe(x, z, profile, paint, lid=None):
    """turns a bulging profile of (height, radius) around an upright axis; paint gets how much a part faces up, and its place"""
    wider = lambda ring: (ring[0], ring[1], ring[2] + 1.5, ring[3] + 1.5)
    rings = [hoop(x, y, z, r) for y, r in profile]
    with shaped(poly(hull([p for ring in rings for p in bow(ring, 0, 360, 120)]))):
        for (y0, r0), (y1, r1), low, high in zip(profile, profile[1:], rings, rings[1:]):
            wide = max(low[2], high[2])
            fill(poly(hull(bow(wider(low), 0, 360, 90) + bow(wider(high), 0, 360, 90))), paint((r0 - r1) / math.hypot(y1 - y0, r1 - r0), low[0] - wide, low[0] + wide))
        if lid:
            fill(ell(*rings[-1]), lid)


def round_off(y, r, size, n=8):
    """the last bit of a profile that ends in a round edge"""
    return [(y - size + size * math.sin(k / n * math.pi / 2), r - size + size * math.cos(k / n * math.pi / 2)) for k in range(n + 1)]


def bow(hoop_, a0, a1, n=40):
    """part of a hoop, in degrees, 90 is the front"""
    cx, cy, rx, ry = hoop_
    return [(cx + rx * math.cos(math.radians(a)), cy + ry * math.sin(math.radians(a))) for a in np.linspace(a0, a1, n)]


rng = random.Random
