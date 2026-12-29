"""Paints every layer into assets/ and writes the geometry the shaders share.
usage: paint.py [layer ...]"""
import json
import math
import sys
from multiprocessing import Pool
from pathlib import Path

import numpy as np
from PIL import Image

from studio import canvas, pets, room, views, walk
from studio.canvas import P

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / 'assets'

LAYERS = {f'view-{k}': v for k, v in views.VIEWS.items()} | room.LAYERS | pets.layers() | walk.layers()


def paint(name):
    view, pet = name.startswith('view-'), name.startswith(('pet-', 'walk-'))
    sheet = canvas.begin(height=views.VIEW_HEIGHT, outside=True) if view else canvas.begin()
    LAYERS[name]()
    picture, mask = sheet.pixels(0), sheet.pixels(1)
    ys, xs = np.nonzero((picture[:, :, 3] > 0) | (mask[:, :, 3] > 0))
    x0, x1, y0, y1 = max(0, xs.min() - 1), xs.max() + 2, max(0, ys.min() - 1), ys.max() + 2
    for a, suffix in ((picture, ''),) if pet else ((picture, ''), (mask, '-mask')):
        a = a[y0:y1, x0:x1]
        if view and not suffix:
            a[:, :, :3] += np.random.default_rng(1).uniform(-.5, .5, a[:, :, :3].shape)
        a = np.clip(a + .5, 0, 255).astype(np.uint8)
        Image.fromarray(a[:, :, :3] if view else a).save(ASSETS / f'{name}{suffix}.png', optimize=True)
    h, w = picture[y0:y1, x0:x1].shape[:2]
    return name, [round(float(v) / canvas.SCALE, 4) for v in (x0, y0, w, h)]


def homography(points, targets):
    a, b = [], []
    for (x, y), (u, v) in zip(points, targets):
        a += [[x, y, 1, 0, 0, 0, -u * x, -u * y], [0, 0, 0, x, y, 1, -v * x, -v * y]]
        b += [u, v]
    return np.append(np.linalg.solve(np.array(a, float), np.array(b, float)), 1).reshape(3, 3)


def mat(h):
    return 'mat3(' + ', '.join(f'{v:.9g}' for v in h.T.flatten()) + ')'


def tube():
    corners = [P(*p) for p in room.tube_corners()]
    xs, ys = zip(*corners)
    box = [math.floor(min(xs)), math.floor(min(ys)), math.ceil(max(xs)), math.ceil(max(ys))]
    plane = homography(corners, [(0, 0), (1, 0), (1, 1), (0, 1)])
    return {'plane': [float(f'{v:.9g}') for v in plane.flatten()], 'bulge': room.BULGE, 'box': [box[0], box[1], box[2] - box[0], box[3] - box[1]]}


def around(quads, more):
    xs, ys = zip(*(P(*p) for q in quads for p in q))
    x, y = math.floor(min(xs)) - more, math.floor(min(ys)) - more
    return [x, y, math.ceil(max(xs)) + more - x, math.ceil(max(ys)) + more - y]


def rim():
    sx, sy, sz = room.SPINDLE
    band = [P(sx + room.PLATTER * math.cos(a), y, sz + room.PLATTER * math.sin(a)) for a in np.linspace(math.pi, 2 * math.pi, 60) for y in (room.DECK + .3, sy - .2)]
    xs, ys = zip(*band)
    return round(min(xs) - 2), round(min(ys) - 2), round(max(xs) + 2), round(max(ys) + 2)


def geometry():
    unit = [(0, 0), (1, 0), (1, 1), (0, 1)]
    plane = lambda quad: mat(homography([P(*p) for p in quad], unit))
    sx, sy, sz = room.SPINDLE
    ring = [(-10, -10), (10, -10), (10, 10), (-10, 10)]
    vec = lambda v: f'vec{len(v)}(' + ', '.join(f'{x:.9g}' for x in v) + ')'
    crate = room.crate_records()
    pairs = lambda tones: f'vec2[{len(tones)}](' + ', '.join(vec(t) for t in tones) + ')'
    head, turn = room.HEAD, room.AIMED
    lines = [
        f'const mat3 SLEEVES[3] = mat3[3]({", ".join(plane(q) for q in room.SLEEVES)});',
        f'const mat3 CRATE[{len(crate)}] = mat3[{len(crate)}]({", ".join(plane(q) for q in crate)});',
        f'const vec2 PLAIN[3] = {pairs(room.PLAIN)};',
        f'const vec2 TONES[{len(crate)}] = {pairs(room.TONES)};',
        f'const mat3 RECORD = {mat(homography([P(sx + x, sy, sz + z) for x, z in ring], ring))};',
        f'const float RADIUS = {room.RADIUS};',
        f'const vec2 MUG = {vec(room.MUG)};',
        f'const vec3 BALL = {vec((*room.BALL, room.ROUND))};',
        f'const vec4 LAMP = {vec((head[0] + room.SHADE * math.cos(turn), head[1] + room.SHADE * math.sin(turn), math.cos(turn), math.sin(turn)))};',
        f'const mat3 SCREEN = {plane(room.tube_corners())};',
        f'const vec2 SCREEN_SIZE = {vec((room.TUBE[1] - room.TUBE[0], room.TUBE[3] - room.TUBE[2]))};',
        f'const vec4 SCREEN_BOX = {vec(tube()["box"])};',
        f'const float BULGE = {room.BULGE};',
        f'const vec2 BEACON = {vec(views.BEACON)};',
        f'const vec3 EYE = {vec(canvas.EYE)};',
        f'const vec2 CENTRE = {vec(canvas.CENTRE)};',
        f'const float FOCAL = {canvas.FOCAL};',
        f'const float COS = {canvas.COS:.9g};',
        f'const float SIN = {canvas.SIN:.9g};',
        f'const float DECK = {room.DECK};',
        f'const vec3 SPINDLE = {vec(room.SPINDLE)};',
        f'const vec2 PIVOT = {vec(room.PIVOT)};',
        f'const float PLATTER = {room.PLATTER};',
        f'const vec4 RIM = {vec(rim())};',
        f'const vec4 PLINTH = {vec((room.LEFT, room.RIGHT, room.NEAR, room.FAR))};',
    ]
    (ROOT / 'shaders' / 'geometry.glsl').write_text('\n'.join(lines) + '\n')


if __name__ == '__main__':
    names = sys.argv[1:] or list(LAYERS)
    ASSETS.mkdir(exist_ok=True)
    known = ASSETS / 'layers.js'
    rects = json.loads(known.read_text().split('=', 1)[1])['layers'] if known.exists() and sys.argv[1:] else {}
    rects = {name: rect for name, rect in rects.items() if name in LAYERS}
    with Pool() as pool:
        rects |= dict(pool.imap_unordered(paint, names))
    known.write_text('.pragma library\nvar data = ' + json.dumps({'layers': dict(sorted(rects.items())), 'pets': pets.facts(), 'walk': walk.facts(), 'sharp': round(canvas.SCALE, 6), 'camera': {'eye': canvas.EYE, 'centre': canvas.CENTRE, 'focal': canvas.FOCAL, 'cos': canvas.COS, 'sin': canvas.SIN}, 'controls': room.controls(), 'plain': {'standing': room.PLAIN, 'boxed': room.TONES}, 'jackets': {'standing': around(room.SLEEVES, 26), 'boxed': around(room.crate_records(), 16)}, 'tube': tube(), 'booksHigh': round(P(54.5, 0, 16)[1] - P(54.5, 4.7, 16)[1], 1)}, separators=(',', ':')) + '\n')
    geometry()
    print(len(names), 'layers')
