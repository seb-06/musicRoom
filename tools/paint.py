"""Paints the room. Colour channels are data: R tone, G warm light, B wood.
usage: paint.py OUTDIR [WIDTH]"""
import cairo, json, math, random, sys
import numpy as np
from PIL import Image

OUT = sys.argv[1]
W = int(sys.argv[2]) if len(sys.argv) > 2 else 2560
S = W / 1920
H = round(1080 * S)
rnd = random.Random(7)

def surf():
    s = cairo.ImageSurface(cairo.FORMAT_RGB24, W, H)
    c = cairo.Context(s)
    c.scale(S, S)
    c.set_line_cap(cairo.LINE_CAP_ROUND)
    c.set_line_join(cairo.LINE_JOIN_ROUND)
    return s, c

base_s, B = surf()
mask_s, M = surf()

def lin(x0, y0, x1, y1, *stops):
    g = cairo.LinearGradient(x0, y0, x1, y1)
    for o, c in stops:
        g.add_color_stop_rgba(o, *(tuple(c) + (1,) * (4 - len(c))))
    return g

def rad(x, y, r, *stops):
    g = cairo.RadialGradient(x, y, 0, x, y, r)
    for o, c in stops:
        g.add_color_stop_rgba(o, *(tuple(c) + (1,) * (4 - len(c))))
    return g

def src(c, paint):
    if isinstance(paint, cairo.Pattern):
        c.set_source(paint)
    else:
        c.set_source_rgba(*(tuple(paint) + (1,) * (4 - len(paint))))

INSIDE = False
LAND = False
def fill(path, paint, glow=0, mask=None, cover=0):
    B.new_path(); path(B); src(B, paint); B.fill()
    if INSIDE if mask is None else mask:
        M.new_path(); path(M); M.set_source_rgba(0, glow, cover, 1); M.fill()
    elif LAND:
        M.new_path(); path(M); M.set_source_rgb(1, 0, 0); M.fill()

def stroke(path, paint, w, mask=None):
    B.new_path(); path(B); src(B, paint); B.set_line_width(w); B.stroke()
    if INSIDE if mask is None else mask:
        M.new_path(); path(M); M.set_source_rgba(0, 0, 0, 1); M.set_line_width(w); M.stroke()
    elif LAND:
        M.new_path(); path(M); M.set_source_rgb(1, 0, 0); M.set_line_width(w); M.stroke()

def poly(pts, close=True):
    def f(c):
        c.move_to(*pts[0])
        for p in pts[1:]: c.line_to(*p)
        if close: c.close_path()
    return f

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
        if close: c.close_path()
    return f

def ell(x, y, rx, ry, rot=0):
    def f(c):
        c.save(); c.translate(x, y); c.rotate(rot); c.scale(rx, ry)
        c.new_sub_path(); c.arc(0, 0, 1, 0, 2 * math.pi); c.close_path(); c.restore()
    return f

def clipped(path, fn):
    for c in (B, M):
        c.save(); c.new_path(); path(c); c.clip()
    fn()
    for c in (B, M): c.restore()

def noise1(seed, octaves=5, base=3):
    r = np.random.default_rng(seed)
    layers = [(base * 2 ** o, r.uniform(-1, 1, base * 2 ** o + 3), 0.52 ** o) for o in range(octaves)]
    def f(t):
        v = 0
        for n, a, g in layers:
            x = min(max(t, 0), 1) * n; i = int(x); k = x - i; k = k * k * (3 - 2 * k)
            v += (a[i] * (1 - k) + a[i + 1] * k) * g
        return v
    return f

# camera ------------------------------------------------------------------
PITCH, DIST, F = math.radians(27), 130.0, 2010.0
CX, CY, TY = 960.0, 720.0, 12.0
cp, sp = math.cos(PITCH), math.sin(PITCH)
CAM = (0.0, TY + DIST * sp, -DIST * cp)

def P(x, y, z):
    dx, dy, dz = x - CAM[0], y - CAM[1], z - CAM[2]
    zc = dz * cp - dy * sp
    yc = dy * cp + dz * sp
    return (CX + F * dx / zc, CY - F * yc / zc)

def P3(pts): return poly([P(*p) for p in pts])
def circ(x, y, z, r, n=96):
    return poly([P(x + r * math.cos(a), y, z + r * math.sin(a)) for a in np.linspace(0, 2 * math.pi, n, endpoint=False)])

def rrect(x0, x1, z0, z1, y, r, n=8):
    pts = []
    for cx, cz, a0 in ((x1 - r, z1 - r, 0), (x0 + r, z1 - r, 90), (x0 + r, z0 + r, 180), (x1 - r, z0 + r, 270)):
        for i in range(n + 1):
            a = math.radians(a0 + 90 * i / n)
            pts.append((cx + r * math.cos(a), y, cz + r * math.sin(a)))
    return pts

# outside -----------------------------------------------------------------
M.set_source_rgb(1, 1, 0); M.paint()
B.set_source(lin(0, 0, 0, 600, (0, (.50, 0, 0)), (.45, (.63, .02, 0)), (.8, (.76, .07, 0)), (1, (.80, .10, 0)))); B.paint()

for i in range(26):
    y = 60 + rnd.random() ** .8 * 330
    x = rnd.uniform(-200, 1900); w = rnd.uniform(160, 620); h = rnd.uniform(2.5, 9)
    t = .70 + .14 * (y / 400)
    pts = [(x, y)] + [(x + w * k / 6, y - h * (0.5 + rnd.random()) * math.sin(math.pi * k / 6)) for k in range(1, 6)] + [(x + w, y)] + \
          [(x + w * k / 6, y + h * .7 * rnd.random() * math.sin(math.pi * k / 6)) for k in range(5, 0, -1)]
    fill(smooth(pts), (t, .04, 0, rnd.uniform(.25, .6)))

def ridge(seed, y0, amp, tilt=lambda t: 0, octaves=6, n=260, base=3):
    f = noise1(seed, octaves, base)
    return [(-20 + 1960 * i / n, y0 - amp * f(i / n) - tilt(i / n)) for i in range(n + 1)]

def mountain(line, top, bottom, ybot, hatch, seed, tone_hatch, light=None):
    shape = line + [(1960, ybot), (-40, ybot)]
    ymin = min(p[1] for p in line)
    fill(poly(shape), lin(0, ymin, 0, ybot, (0, top), (1, bottom)))
    r = random.Random(seed)
    def strokes():
        for _ in range(hatch):
            i = r.randrange(5, len(line) - 6)
            x, y = line[i]
            slope = (line[i + 5][1] - line[i - 5][1]) / (line[i + 5][0] - line[i - 5][0])
            d = r.random() ** 1.5 * (ybot - y) * .8 + 4
            side = 1 if slope > 0 else -1
            L = r.uniform(12, 52); w = r.uniform(3, 8)
            ang = side * r.uniform(.45, .85)
            px, py = x + side * d * .55 + r.uniform(-16, 16), y + d
            dx, dy = math.cos(ang) * L * side, abs(math.sin(ang)) * L
            pts = [(px, py), (px + dx * .5 + w * .5, py + dy * .5 - w * .5), (px + dx, py + dy), (px + dx * .45 - w * .4, py + dy * .5 + w * .5)]
            lit = light and side < 0
            tt = light if lit else tone_hatch
            fill(smooth(pts), tt + (r.uniform(.25, .6),))
    clipped(poly(shape), strokes)

LAND = True
bump = lambda c, w, h: (lambda t: h * math.exp(-((t - c) / w) ** 2))
far = lambda t: bump(.16, .10, 120)(t) + bump(.66, .16, 60)(t) + bump(.98, .12, 100)(t)
mountain(ridge(3, 360, 46, far), (.60, .02, 0), (.72, .05, 0), 560, 420, 1, (.54, 0, 0), (.70, .07, 0))
mid = lambda t: bump(.02, .10, 130)(t) + bump(.36, .11, 46)(t) + bump(.90, .10, 90)(t)
mountain(ridge(11, 425, 38, mid), (.44, 0, 0), (.58, .02, 0), 580, 420, 2, (.38, 0, 0), (.54, .05, 0))

def pine(x, y, h, tone, r, a=1.0, lean=0):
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
    pts = [(x + lean, y - h * 1.06)] + right + [(x + h * .02, y), (x + h * .02, y + 5), (x - h * .02, y + 5), (x - h * .02, y)] + left[::-1]
    fill(poly(pts), tone + (a,))

def forest(line, hmin, hmax, count, tone, ybot, tone_bot, seed):
    r = random.Random(seed)
    fill(poly(line + [(1960, ybot), (-40, ybot)]), lin(0, line[0][1], 0, ybot, (0, tone), (1, tone_bot)))
    for i in sorted(range(count), key=lambda _: r.random()):
        x, y = line[r.randrange(len(line))]
        pine(x + r.uniform(-4, 4), y + r.uniform(4, 22), r.uniform(hmin, hmax), tuple(max(0, v + r.uniform(-.025, .025)) if j == 0 else v for j, v in enumerate(tone)), r)

forest(ridge(21, 476, 14, lambda t: bump(.0, .16, 40)(t) + bump(1, .2, 46)(t), 5), 16, 40, 420, (.36, 0, 0), 580, (.46, .02, 0), 4)
fill(poly([(-20, 505), (1940, 505), (1940, 640), (-20, 640)]), lin(0, 505, 0, 620, (0, (.62, .06, 0)), (1, (.50, .03, 0))))
for i in range(90):
    y = 508 + rnd.random() ** 1.3 * 95; x = rnd.uniform(-60, 1900); w = rnd.uniform(30, 190) * (.5 + (y - 500) / 90)
    t = rnd.choice((.70, .74, .44, .46))
    fill(smooth([(x, y), (x + w / 2, y - 1.7), (x + w, y), (x + w / 2, y + 1.7)]), (t, .06 if t > .6 else 0, 0, .55))
shore = [(x, 520 - 26 * math.exp(-((x - 0) / 420) ** 2) - 34 * math.exp(-((x - 1920) / 330) ** 2) + 26 * (1 - math.exp(-((x - 0) / 420) ** 2)) * (1 - math.exp(-((x - 1920) / 330) ** 2)) * 5) for x in range(-20, 1961, 12)]
forest(shore, 40, 96, 0, (.25, 0, 0), 640, (.22, 0, 0), 5)
r5 = random.Random(9)
for x in sorted([r5.uniform(-20, 520) for _ in range(46)] + [r5.uniform(1500, 1940) for _ in range(40)], key=lambda _: r5.random()):
    e = min(abs(x), abs(1920 - x)) / 500
    pine(x, shore[max(0, min(len(shore) - 1, int((x + 20) / 12)))][1] + r5.uniform(4, 26), r5.uniform(60, 130) * (1.55 - e), (.24 + .07 * e + r5.uniform(-.02, .02), 0, 0), r5)
for x, h in ((455, 330), (372, 250), (1818, 390), (1905, 460), (1772, 235), (20, 420), (112, 350)):
    pine(x, 640, h, (.17, 0, 0), r5)

# branch with leaves hanging in from the top right
def leaves(cx, cy, rx, ry, n, tone, r):
    for _ in range(n):
        a = r.uniform(0, 2 * math.pi); d = math.sqrt(r.random())
        x, y = cx + rx * d * math.cos(a), cy + ry * d * math.sin(a)
        fill(ell(x, y, r.uniform(5, 10), r.uniform(2.6, 4.6), r.uniform(0, 3.14)), (tone + r.uniform(-.03, .04), 0, 0))
r6 = random.Random(5)
stroke(smooth([(1960, 40), (1850, 74), (1760, 82), (1668, 116)], False), (.13, 0, .1), 8)
for c in ((1880, 30, 130, 58, 420), (1790, 78, 84, 38, 260), (1700, 104, 54, 27, 130), (1905, 118, 66, 40, 170), (1640, 122, 26, 14, 34)):
    leaves(*c, .17, r6)

LAND = False
# slanted light on the glass
for x, w, a in ((180, 120, .05), (330, 40, .045), (1010, 190, .05), (1240, 50, .045), (1560, 90, .04)):
    fill(poly([(x + 330, 0), (x + w + 330, 0), (x + w - 60, 640), (x - 60, 640)]), (.95, .08, 0, a))

# inside ------------------------------------------------------------------
INSIDE = True
WOOD = lambda t, g=0: (t, g, 1)

def beam(x0, x1, x2, x3):
    fill(poly([(x0, 0), (x1, 0), (x1, 640), (x0, 640)]), lin(0, 0, 0, 620, (0, WOOD(.20, .10)), (.5, WOOD(.17)), (1, WOOD(.13))))
    fill(poly([(x1, 0), (x2, 0), (x2, 640), (x1, 640)]), WOOD(.09))
    fill(poly([(x2, 0), (x3, 0), (x3, 640), (x2, 640)]), lin(0, 0, 0, 620, (0, WOOD(.32, .25)), (.6, WOOD(.25, .05)), (1, WOOD(.2))))
beam(896, 914, 918, 926)
beam(-30, 10, 13, 20)
beam(1896, 1904, 1908, 1930)
fill(poly([(0, 0), (1920, 0), (1920, 34), (0, 34)]), lin(0, 0, 0, 34, (0, WOOD(.10)), (1, WOOD(.16, .06))))
fill(poly([(0, 34), (1920, 34), (1920, 40), (0, 40)]), WOOD(.30, .16))

ZF, ZB = -41.0, 35.0
yb = P(0, 0, ZB)[1]
fill(poly([(0, yb - 46), (1920, yb - 46), (1920, yb + 4), (0, yb + 4)]), lin(0, yb - 46, 0, yb, (0, WOOD(.24, .04)), (.18, WOOD(.24, .04)), (.2, WOOD(.12)), (1, WOOD(.10))))

# sideboard top, grain runs along the board
top = [P(-120, 0, ZF), P(120, 0, ZF), P(120, 0, ZB), P(-120, 0, ZB)]
fill(poly(top), lin(0, top[2][1], 0, top[0][1], (0, WOOD(.36, .05)), (.45, WOOD(.30, .02)), (1, WOOD(.25))))
def grain():
    r = random.Random(3)
    for _ in range(330):
        z = r.uniform(ZF, ZB); x = r.uniform(-70, 60); L = r.uniform(6, 46); a = r.uniform(.05, .6)
        f = r.uniform(0, 6)
        pts = [P(x + L * i / 8, 0, z + a * .5 * math.sin(f + i * .7)) for i in range(9)]
        stroke(smooth(pts, False), WOOD(r.choice((.20, .22, .42)), .02) + (r.uniform(.25, .6),), r.uniform(.8, 2.4))
    for z in (-22, -2.5, 17):
        stroke(poly([P(-120, 0, z), P(120, 0, z)], False), WOOD(.13), 2.2)
        stroke(poly([P(-120, 0, z - .22), P(120, 0, z - .22)], False), WOOD(.40, .05), 1.1)
clipped(poly(top), grain)
# warm pools of light from the lamps
def pool(x, y, rx, ry, a):
    B.save(); B.translate(x, y); B.scale(rx, ry); B.set_operator(cairo.OPERATOR_ADD)
    B.set_source(rad(0, 0, 1, (0, (.13 * a, .34 * a, 0)), (.5, (.05 * a, .15 * a, 0)), (1, (0, 0, 0)))); B.arc(0, 0, 1, 0, 7); B.fill(); B.restore()
def pools():
    pool(1640, 760, 560, 230, 1.1); pool(620, 690, 420, 150, .6)
clipped(poly(top), pools)
yf = P(0, 0, ZF)[1]
fill(poly([(0, yf), (1920, yf), (1920, yf + 13), (0, yf + 13)]), WOOD(.40, .06))
fill(poly([(0, yf + 13), (1920, yf + 13), (1920, 1080), (0, 1080)]), lin(0, yf + 13, 0, 1080, (0, WOOD(.10)), (.12, WOOD(.17)), (1, WOOD(.12))))
for x in (300, 960, 1620):
    stroke(poly([(x, yf + 16), (x, 1080)], False), WOOD(.07), 4)
    stroke(poly([(x + 4, yf + 18), (x + 4, 1080)], False), WOOD(.24), 1.4)

def shadow(pts, a=.5, spread=5):
    n = 26; e = 1 - (1 - a) ** (1 / n)
    cx = sum(p[0] for p in pts) / len(pts); cz = sum(p[2] for p in pts) / len(pts)
    for i in range(n):
        k = .90 + .034 * spread * i / n
        fill(P3([(cx + (x - cx) * k, y, cz + (z - cz) * k) for x, y, z in pts]), WOOD(.05) + (e,))

def box(x0, x1, y0, y1, z0, z1, topc, front, side=None):
    if x1 < 0 and side: fill(P3([(x1, y0, z0), (x1, y0, z1), (x1, y1, z1), (x1, y1, z0)]), side)
    if x0 > 0 and side: fill(P3([(x0, y0, z0), (x0, y0, z1), (x0, y1, z1), (x0, y1, z0)]), side)
    fill(P3([(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0)]), front)
    fill(P3([(x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1)]), topc)

# sleeves leaning on the glass
def sleeve(xc, zb, size, lean, yaw, shift=0):
    l, w = math.radians(lean), math.radians(yaw)
    out = []
    for u, v in ((0, 1), (1, 1), (1, 0), (0, 0)):
        x = (u - .5) * size; h = v * size
        out.append((xc + x * math.cos(w), h * math.cos(l) + .05, zb + h * math.sin(l) + x * math.sin(w)))
    return out
SL = sleeve(-25.5, 21.5, 31, 13, -7)
for dx, dz, yaw, tone, g in ((9.5, 5.2, -2, .30, .05), (4.6, 3.0, -5, .46, .40)):
    q = sleeve(-25.5 + dx, 21.5 + dz, 31, 13, yaw)
    fill(P3(q), (tone, g, .15))
    a, b_, c_, d = q
    stroke(P3([a, b_]), (tone + .22, g, .1), 2)
    mid_ = [((p[0] + b_[0]) / 2, (p[1] + b_[1]) / 2, (p[2] + b_[2]) / 2) for p in (a, c_)]
    stroke(P3([b_, c_]), (tone - .12, g * .5, .15), 2.4)
fill(P3([(SL[3][0] - 1, 0, SL[3][2] - 7), (SL[2][0] + 7, 0, SL[2][2] - 8), (SL[2][0] + 6, 0, SL[2][2] + 1), SL[3]]), WOOD(.05) + (.45,))
fill(P3(SL), (.30, .10, .1), cover=1)

# turntable
TX = 10.5
x0, x1, z0, z1, HP = TX - 24, TX + 24, -19.0, 18.5, 8.2
shadow([(x0 - 5, 0, z0 - 5), (x1 - 1, 0, z0 - 4), (x1 + 1, 0, z1), (x0 - 4, 0, z1)], .62, 6)
for fx in (x0 + 5, x1 - 5):
    box(fx - 2.4, fx + 2.4, 0, 1.6, z0 + 1, z0 + 4, (.1, 0, .2), (.07, 0, .2))
front = [P(x0, 1.3, z0), P(x1, 1.3, z0), P(x1, HP, z0), P(x0, HP, z0)]
fill(poly(front), lin(front[0][0], 0, front[1][0], 0, (0, WOOD(.24, .05)), (.55, WOOD(.32, .16)), (1, WOOD(.44, .42))))
def fgrain():
    r = random.Random(12)
    for _ in range(70):
        y = r.uniform(1.4, HP); x = r.uniform(x0 - 4, x1 - 5); L = r.uniform(5, 26)
        pts = [P(x + L * i / 6, y + .09 * math.sin(i + x), z0) for i in range(7)]
        stroke(smooth(pts, False), WOOD(r.choice((.16, .2, .5)), .1) + (.45,), r.uniform(.8, 2.2))
clipped(poly(front), fgrain)
if x0 > -99:
    pass
topq = rrect(x0, x1, z0, z1, HP, 1.6)
fill(P3(topq), lin(*P(x0, HP, z0), *P(x1, HP, z1), (0, (.34, .02, .28)), (.5, (.42, .06, .25)), (1, (.58, .30, .25))))
stroke(P3(rrect(x0 + .5, x1 - .5, z0 + .5, z1 - .5, HP, 1.4)), (.60, .16, .25, .6), 1.4)
stroke(poly([P(x0 + 1, HP, z0), P(x1 - 1, HP, z0)], False), (.74, .35, .4), 2.6)

RX, RZ, RY, RR = TX - 5.0, 0.4, 11.4, 15.2
for i in range(5):
    fill(circ(RX - 1.4 + i * .25, HP + .02, RZ - 1.6 + i * .2, 16.6 - i * .25), (.08, 0, .2, .16))
for k in range(12):
    y = HP + .3 + (RY - HP - .5) * k / 11
    fill(circ(RX, y, RZ, 15.7), (.36, .02, .05))
def rim():
    pts_t = [P(RX + 15.7 * math.cos(a), RY - .2, RZ + 15.7 * math.sin(a)) for a in np.linspace(math.pi, 2 * math.pi, 90)]
    pts_b = [P(RX + 15.7 * math.cos(a), HP + .3, RZ + 15.7 * math.sin(a)) for a in np.linspace(2 * math.pi, math.pi, 90)]
    fill(poly(pts_t + pts_b), lin(pts_t[0][0], 0, pts_t[-1][0], 0, (0, (.30, 0, .05)), (.16, (.62, .04, 0)), (.30, (.36, 0, .05)), (.62, (.50, .15, 0)), (.80, (.90, .55, 0)), (.90, (.62, .40, 0)), (1, (.36, .1, 0))))
    for a in np.linspace(math.pi * 1.02, math.pi * 1.98, 74):
        p = P(RX + 15.7 * math.cos(a), HP + 1.1, RZ + 15.7 * math.sin(a))
        fill(ell(p[0], p[1], 2.3, 1.7), (.16, 0, .1, .8))
rim()
fill(circ(RX, RY - .2, RZ, 15.7), (.66, .12, 0))
fill(circ(RX, RY - .1, RZ, 15.35), (.10, 0, 0))

# arm base, start button and pitch slider
PX, PZ = TX + 18.2, 10.6
fill(circ(PX - .5, HP + .02, PZ - .6, 5.0), (.12, 0, .2, .45))
for k in range(6): fill(circ(PX, HP + .25 * k, PZ, 4.4), (.24, .03, .1))
fill(circ(PX, HP + 1.5, PZ, 4.4), (.42, .16, .1))
stroke(circ(PX, HP + 1.5, PZ, 4.4), (.70, .45, .1), 1.4)
for k in range(8): fill(circ(PX, HP + 1.5 + .28 * k, PZ, 2.3), (.18, .02, .1))
fill(circ(PX, HP + 3.7, PZ, 2.3), (.34, .12, .1))
for bx, r_ in ((x0 + 4.2, 1.9),):
    fill(circ(bx - .2, HP + .02, z0 + 4.2 - .3, r_ + .3), (.12, 0, .2, .5))
    for k in range(4): fill(circ(bx, HP + .15 * k, z0 + 4.2, r_), (.4, .05, .1))
    fill(circ(bx, HP + .6, z0 + 4.2, r_), (.66, .22, .05))
sx = x1 - 4.4
fill(P3(rrect(sx - .35, sx + .35, z0 + 3, z0 + 14, HP + .02, .3)), (.10, 0, .2))
for i in range(9):
    stroke(P3([(sx + 1.1, HP, z0 + 3.4 + i * 1.28), (sx + (2.1 if i % 4 == 0 else 1.6), HP, z0 + 3.4 + i * 1.28)]), (.75, .2, .1, .8), 1.2)
box(sx - 1.2, sx + 1.2, HP, HP + .9, z0 + 7.6, z0 + 9.2, (.80, .40, .0), (.45, .2, .1))
rest = (sx - 1.6, HP, 1.0)

# mug
MX, MY, MR, MH = 1716.0, 880.0, 45.0, 92.0
for i in range(18):
    k = i / 18
    fill(ell(MX - 26 + 12 * k, MY + MH + 2, 78 - 34 * k, 24 - 10 * k), WOOD(.05) + (.055,))
stroke(ell(MX + MR + 4, MY + 44, 19, 24), (.62, .40, .05), 10)
stroke(ell(MX + MR + 4, MY + 44, 19, 24), (.86, .60, .05), 2)
def mugbody(c):
    c.move_to(MX - MR, MY); c.line_to(MX - MR + 5, MY + MH - 10)
    c.curve_to(MX - MR + 8, MY + MH + 16, MX + MR - 8, MY + MH + 16, MX + MR - 5, MY + MH - 10)
    c.line_to(MX + MR, MY); c.close_path()
fill(mugbody, lin(MX - MR, 0, MX + MR, 0, (0, (.46, .06, .05)), (.5, (.64, .16, .05)), (1, (.90, .48, 0))))
fill(ell(MX, MY, MR, 17), (.93, .35, 0))
fill(ell(MX, MY + 2, MR - 5, 13.5), WOOD(.20, .08))
fill(ell(MX - 6, MY + 5, MR - 17, 8), WOOD(.34, .14))

# books under a sleeping cat
def book(x0, x1, y0, y1, z0, z1, c, cover):
    spine = (c[0] * .72, c[1] * .55, c[2])
    box(x0, x1, y0, y1, z0, z1, cover, c, spine)
    q0, q1 = (x0 + .7, y0 + .42), (x1 - .35, y1 - .42)
    fill(P3([(q0[0], q0[1], z0), (q1[0], q0[1], z0), (q1[0], q1[1], z0), (q0[0], q1[1], z0)]), (.78, .16, .3))
    for k in (.3, .55, .8):
        yy = q0[1] + (q1[1] - q0[1]) * k
        stroke(P3([(q0[0] + .3, yy, z0), (q1[0] - .3, yy, z0)]), (.62, .14, .3, .7), 1)
    stroke(P3([(x0, y1, z0), (x1, y1, z0)]), (min(1, cover[0] + .2), cover[1], .1, .8), 1.4)
shadow([(41, 0, 6), (67, 0, 6), (67, 0, 27), (41, 0, 27)], .5, 5)
book(42.5, 66, 0, 2.6, 8, 25, (.30, .05, .1), (.36, .05, .1))
book(44, 65, 2.6, 4.7, 9, 25, (.48, .50, .1), (.56, .52, .1))
cx, cy = P(54.5, 4.7, 16)
cat = [(-128, 6), (-134, -26), (-112, -62), (-62, -86), (0, -92), (62, -80), (112, -48), (128, -10), (112, 14), (40, 22), (-60, 20)]
ct = lambda pts: [(cx + x * .92, cy + y * .92) for x, y in pts]
fill(ell(cx, cy + 14, 134, 20), (.1, 0, .2, .5))
fill(smooth(ct(cat)), lin(cx - 130, cy - 60, cx + 120, cy, (0, (.22, .05, .55)), (.6, (.30, .22, .5)), (1, (.46, .55, .35))))
def catmarks():
    for x, k in ((-20, 1), (8, 1.05), (36, 1), (64, .85)):
        fill(smooth(ct([(x - 6, -96), (x + 6, -96), (x + 14 * k, -52 * k), (x + 6, -36 * k)])), (.14, .03, .5, .75))
clipped(smooth(ct(cat)), catmarks)
stroke(smooth(ct([(-60, -87), (0, -93), (62, -81), (112, -49), (128, -12)]), False), (.86, .85, .2), 3.4)
tail = smooth(ct([(122, 0), (100, 24), (40, 30), (-30, 26), (-66, 14)]), False)
stroke(tail, (.18, .05, .55), 23); stroke(smooth(ct([(120, -6), (98, 15), (40, 20), (-20, 17)]), False), (.40, .40, .4), 3)
head = [(-150, -4), (-146, -36), (-128, -48), (-100, -50), (-74, -42), (-62, -16), (-74, 8), (-104, 18), (-136, 14)]
for ear in ([(-146, -32), (-146, -68), (-118, -48)], [(-96, -50), (-74, -72), (-68, -34)]):
    fill(poly(ct(ear)), (.24, .10, .55))
fill(poly(ct([(-141, -38), (-142, -58), (-126, -47)])), (.40, .45, .2))
fill(smooth(ct(head)), lin(cx - 150, cy, cx - 60, cy, (0, (.24, .06, .55)), (1, (.32, .20, .5))))
for ex in (-128, -92):
    stroke(smooth(ct([(ex - 9, -14), (ex, -9), (ex + 9, -14)]), False), (.06, 0, .2), 2.6)
fill(poly(ct([(-114, -5), (-106, -5), (-110, 0)])), (.60, .55, .1))
for y in (-2, 4):
    for s_ in (-1, 1):
        stroke(poly(ct([(-110 + s_ * 16, y), (-110 + s_ * 44, y - 3 + (y > 0) * 7)]), False), (.70, .1, .2, .5), 1)

# monstera
def leaf(x, y, L, ang, tone, g, r):
    """heart outline with notches cut from the edge toward the rib"""
    half = [(0, 0), (.20, -.10), (.42, -.06), (.52, .16), (.50, .40), (.38, .64), (.20, .84), (0, 1.0)]
    outline = []
    n = 44
    def at(t):
        i = min(int(t * 7), 6); k = t * 7 - i
        a, b_ = half[i], half[i + 1]; k = k * k * (3 - 2 * k) * .4 + k * .6
        return a[0] + (b_[0] - a[0]) * k, a[1] + (b_[1] - a[1]) * k
    cuts = (.40, .53, .66, .79)
    def side(sgn):
        pts = []
        for i in range(n + 1):
            t = i / n; px, py = at(t); d = min(abs(t - c) for c in cuts)
            dep = max(0, 1 - d / .030) * .60 if .3 < t < .9 else 0
            pts.append((sgn * px * (1 - dep), py - dep * .10))
        return pts
    shape = side(1) + side(-1)[::-1]
    ca, sa = math.cos(ang), math.sin(ang)
    tr_ = lambda p: (x + L * (p[0] * ca - p[1] * sa), y + L * (p[0] * sa + p[1] * ca))
    fill(poly([tr_(p) for p in shape]), (tone, g, 0))
    fill(poly([tr_(p) for p in side(1)] + [tr_((0, 0))]), (tone + .055, min(1, g * 1.5 + .02), 0))
    stroke(poly([tr_((0, 0)), tr_((0, .96))], False), (tone + .16, g, 0, .9), 1.8)
    for t in (.18, .34, .50, .66):
        for s_ in (-1, 1):
            stroke(poly([tr_((0, t)), tr_((s_ * .30 * (1.1 - t * .5), t + .16))], False), (tone + .11, g, 0, .55), 1.1)
px, py = P(-53, 0, 20)
fill(ell(px, py - 4, 118, 26), WOOD(.05) + (.5,))
rl = random.Random(4)
stems = [(-150, -250, 150, 1.2, .17), (-88, -372, 165, .55, .20), (12, -430, 160, -.1, .19), (118, -352, 158, -.62, .23), (156, -236, 138, -1.15, .25),
         (-190, -150, 120, 1.55, .15), (70, -262, 138, -.42, .27), (-40, -268, 142, .32, .25), (-96, -140, 104, .95, .24)]
for sx_, sy, L, a, t in stems:
    X, Y = px + sx_, py - 110 + sy
    stroke(smooth([(px + sx_ * .08, py - 92), (px + sx_ * .35, py - 110 + sy * .55), (X, Y)], False), (.20, .02, 0), 5)
for sx_, sy, L, a, t in stems:
    leaf(px + sx_, py - 110 + sy, L, a, t, .02 + max(0, sx_) / 900, rl)
fill(poly([(px - 74, py - 104), (px + 74, py - 104), (px + 56, py + 4), (px - 56, py + 4)]), lin(px - 74, 0, px + 74, 0, (0, WOOD(.26, .18)), (.6, WOOD(.40, .40)), (1, WOOD(.52, .55))))
fill(poly([(px - 81, py - 118), (px + 81, py - 118), (px + 79, py - 92), (px - 79, py - 92)]), lin(px - 80, 0, px + 80, 0, (0, WOOD(.32, .22)), (1, WOOD(.62, .6))))
fill(ell(px, py - 117, 81, 10), WOOD(.10))

# record crate
qx0, qx1, qz0, qz1, qh = -62, -36, -30, -9, 13
shadow([(qx0 - 3, 0, qz0 - 3), (qx1 + 3, 0, qz0 - 3), (qx1 + 1, 0, qz1), (qx0, 0, qz1)], .55, 5)
fill(P3([(qx0, qh, qz0), (qx1, qh, qz0), (qx1, qh, qz1), (qx0, qh, qz1)]), WOOD(.06))
rc = random.Random(21)
for i in range(13):
    z = qz1 - 1.2 - i * 1.35
    t, g = rc.choice(((.28, 0), (.40, .05), (.52, .08), (.34, .4), (.62, .55), (.22, 0), (.70, .12), (.46, .5)))
    yy = 19.5 + rc.uniform(-.7, .8); ln = 1.4 + i * .12
    q = [(qx0 + 1.2, 2, z), (qx1 - 1.2, 2, z), (qx1 - 1.2, yy, z + ln), (qx0 + 1.2, yy, z + ln)]
    fill(P3(q), (t, g, .12)); stroke(P3([q[3], q[2]]), (min(1, t + .28), g, .1), 1.8)
q = [(qx0 + 1.2, 2, qz0 + 1.6), (qx1 - 1.2, 2, qz0 + 1.6), (qx1 - 1.2, 19.6, qz0 + 5), (qx0 + 1.2, 19.6, qz0 + 5)]
fill(P3(q), lin(*P(*q[3]), *P(*q[1]), (0, (.40, .06, .1)), (1, (.26, .02, .1)))); stroke(P3([q[3], q[2]]), (.70, .15, .1), 2)
def qp(u, v): return P(*[(q[3][i] * (1 - u) + q[2][i] * u) * (1 - v) + (q[0][i] * (1 - u) + q[1][i] * u) * v for i in range(3)])
fill(poly([qp(.5 + .20 * math.cos(a), .30 + .26 * math.sin(a)) for a in np.linspace(0, 6.28, 50)]), (.74, .62, 0))
fill(poly([qp(0, .30 + .05), qp(1, .30 - .02), qp(1, .5), qp(0, .5)]), (.32, .04, .1, .9))
fill(poly([qp(0, .42), qp(1, .36), qp(1, .5), qp(0, .5)]), (.18, .0, .1))
for k in range(3):
    y0, y1 = k * 4.5 + .2, k * 4.5 + 4.1
    fill(P3([(qx1, y0, qz0), (qx1, y0, qz1), (qx1, y1, qz1), (qx1, y1, qz0)]), WOOD(.40, .22))
    f = [(qx0, y0, qz0), (qx1, y0, qz0), (qx1, y1, qz0), (qx0, y1, qz0)]
    fill(P3(f), lin(*P(*f[0]), *P(*f[1]), (0, WOOD(.24, .02)), (1, WOOD(.34, .12))))
    stroke(P3([f[3], f[2]]), WOOD(.50, .14), 1.7)
    for _ in range(8):
        y = rc.uniform(y0 + .4, y1 - .4); x = rc.uniform(qx0 + .5, qx1 - 8); L = rc.uniform(3, 7.5)
        stroke(poly([P(x, y, qz0), P(x + L, y + .1, qz0)], False), WOOD(rc.choice((.18, .46))) + (.5,), 1.2)
for x in (qx0 + 1.1, qx1 - 1.1):
    for k in range(3):
        p = P(x, k * 4.5 + 2.2, qz0); fill(ell(p[0], p[1], 2.3, 2.3), (.10, 0, .4))

# pendant lamps
def lamp(x, y, r, cord):
    stroke(poly([(x, 0), (x, y - r)], False), (.10, 0, .4), 3.4)
    fill(ell(x, y, r * 3.6, r * 3.6), rad(x, y, r * 3.6, (0, (.95, 1, 0, .34)), (.3, (.9, 1, 0, .22)), (1, (.8, 1, 0, 0))), mask=False)
    fill(ell(x, y, r, r), rad(x - r * .1, y + r * .2, r * 1.15, (0, (1, 1, 0)), (.55, (.93, 1, 0)), (1, (.78, 1, 0))), glow=1)
    fill(poly([(x - r * .2, y - r * 1.10), (x + r * .2, y - r * 1.10), (x + r * .26, y - r * .93), (x - r * .26, y - r * .93)]), WOOD(.24, .2))
fill(ell(1664, 238, 58, 58), (.86, 1, 0, .20), mask=False)
fill(ell(560, 34, 98, 98), (.86, 1, 0, .14), mask=False)
lamp(1772, 214, 76, 0)
lamp(640, 6, 112, 0)


# output ------------------------------------------------------------------
def arr(s):
    s.flush()
    a = np.ndarray((H, W, 4), np.uint8, s.get_data())
    return a[:, :, [2, 1, 0]].copy()
base = arr(base_s).astype(np.float32)
gen = np.random.default_rng(1)
yy_, xx_ = np.mgrid[0:H, 0:W]
vig = 1 - .20 * np.clip(np.hypot((xx_ / W - .5) * 1.25, (yy_ / H - .5) * 1.1) * 1.55 - .45, 0, 1)
base[:, :, 0] *= vig
base += gen.uniform(-.5, .5, base.shape)
Image.fromarray(np.clip(base + .5, 0, 255).astype(np.uint8)).save(f"{OUT}/room.png", optimize=True)
Image.fromarray(arr(mask_s)).save(f"{OUT}/mask.png", optimize=True)
def homography(srcs, dsts):
    A, b = [], []
    for (x, y), (u, v) in zip(srcs, dsts):
        A += [[x, y, 1, 0, 0, 0, -u * x, -u * y], [0, 0, 0, x, y, 1, -v * x, -v * y]]; b += [u, v]
    return np.append(np.linalg.solve(np.array(A, float), np.array(b, float)), 1).reshape(3, 3)
def glsl(name, h):
    return f"const mat3 {name} = mat3(" + ", ".join(f"{v:.9g}" for v in h.T.flatten()) + ");\n"
sq = [(RX - 10, RZ - 10), (RX + 10, RZ - 10), (RX + 10, RZ + 10), (RX - 10, RZ + 10)]
with open(f"{OUT}/../shaders/geometry.glsl", "w") as f:
    f.write(glsl("SLEEVE", homography([P(*p) for p in SL], [(0, 0), (1, 0), (1, 1), (0, 1)])))
    f.write(glsl("RECORD", homography([P(x, RY, z) for x, z in sq], [(x - RX, z - RZ) for x, z in sq])))
    f.write(f"const float RADIUS = {RR};\nconst vec2 MUG = vec2({MX}, {MY});\n")
json.dump({"pitch": 27, "cam": CAM, "f": F, "cx": CX, "cy": CY, "sleeve": [P(*p) for p in SL],
           "record": [RX, RY, RZ, RR], "pivot": [PX, HP + 4.4, PZ], "rest": [sx - 1.4, HP, -8], "mug": [MX, MY],
           "plinth": [x0, x1, z0, z1, HP]}, open(f"{OUT}/geometry.json", "w"), indent=1)
print(open(f"{OUT}/geometry.json").read())
