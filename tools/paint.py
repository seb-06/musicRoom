"""Paints every layer into assets/ and writes the geometry the shaders share.
usage: paint.py [layer ...]"""
import json
import sys
from multiprocessing import Pool
from pathlib import Path

import numpy as np
from PIL import Image

from studio import canvas, pets, room, views
from studio.canvas import P

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / 'assets'

LAYERS = {f'view-{k}': v for k, v in views.VIEWS.items()} | room.LAYERS | {f'pet-{k}': v for k, v in pets.PETS.items()}


def paint(name):
    view, pet = name.startswith('view-'), name.startswith('pet-')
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


def geometry():
    unit = [(0, 0), (1, 0), (1, 1), (0, 1)]
    plane = lambda quad: mat(homography([P(*p) for p in quad], unit))
    sx, sy, sz = room.SPINDLE
    around = [(-10, -10), (10, -10), (10, 10), (-10, 10)]
    vec = lambda v: f'vec{len(v)}(' + ', '.join(f'{x:.9g}' for x in v) + ')'
    crate = room.crate_records()
    lines = [
        f'const mat3 SLEEVES[3] = mat3[3]({", ".join(plane(q) for q in room.SLEEVES)});',
        f'const mat3 CRATE[{len(crate)}] = mat3[{len(crate)}]({", ".join(plane(q) for q in crate)});',
        f'const mat3 RECORD = {mat(homography([P(sx + x, sy, sz + z) for x, z in around], around))};',
        f'const float RADIUS = {room.RADIUS};',
        f'const vec2 MUG = {vec(room.MUG)};',
        f'const vec2 BEACON = {vec(views.BEACON)};',
        f'const vec3 EYE = {vec(canvas.EYE)};',
        f'const vec2 CENTRE = {vec(canvas.CENTRE)};',
        f'const float FOCAL = {canvas.FOCAL};',
        f'const float COS = {canvas.COS:.9g};',
        f'const float SIN = {canvas.SIN:.9g};',
        f'const float DECK = {room.DECK};',
        f'const vec3 SPINDLE = {vec(room.SPINDLE)};',
        f'const vec2 PIVOT = {vec(room.PIVOT)};',
        f'const float PLATTER = 15.7;',
        f'const vec4 PLINTH = {vec((room.LEFT, room.RIGHT, room.NEAR, room.FAR))};',
    ]
    (ROOT / 'shaders' / 'geometry.glsl').write_text('\n'.join(lines) + '\n')


if __name__ == '__main__':
    names = sys.argv[1:] or list(LAYERS)
    ASSETS.mkdir(exist_ok=True)
    known = ASSETS / 'layers.js'
    rects = json.loads(known.read_text().split('=', 1)[1])['layers'] if known.exists() and sys.argv[1:] else {}
    with Pool() as pool:
        rects |= dict(pool.imap_unordered(paint, names))
    books = [round(a - b, 4) for a, b in zip(P(54.5, 0, 16), P(54.5, 4.7, 16))]
    known.write_text('.pragma library\nvar data = ' + json.dumps({'layers': dict(sorted(rects.items())), 'booksDown': books}, separators=(',', ':')) + '\n')
    geometry()
    print(len(names), 'layers')
