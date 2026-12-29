"""usage: python3 tests/radar.py"""
import contextlib
import importlib.util
import io
from pathlib import Path

spec = importlib.util.spec_from_file_location('radar', Path(__file__).resolve().parent.parent / 'core' / 'radar.py')
radar = importlib.util.module_from_spec(spec)
spec.loader.exec_module(radar)

good = bad = 0


def same(got, wanted, what):
    global good, bad
    if got == wanted:
        good += 1
    else:
        bad += 1
        print(f'FAIL {what}: got {got}, wanted {wanted}')


def frames(*grids):
    return list(grids)


dry = [[0] * 7 for _ in range(7)]
drizzle = [[1] * 7 for _ in range(4)] + [[0] * 7 for _ in range(3)]
corner = [[3] + [0] * 6] + [[0] * 7 for _ in range(6)]
shower = [[25] * 7 for _ in range(7)]
gaps = [[None] * 7 for _ in range(7)]

same(radar.measure([]), None, 'no frames')
same(radar.measure(frames([])), None, 'empty grid')
same(radar.measure(frames(dry, dry)), 0, 'dry')
same(radar.measure(frames(gaps)), 0, 'missing values')
same(radar.measure(frames(corner)), None, 'rain only at the edge')
same(radar.measure(frames(drizzle, drizzle)), .1, 'drizzle')
same(radar.measure(frames(shower)), 3.0, 'shower')
same(radar.measure(frames(shower, dry)), 1.5, 'passing')

for (latitude, longitude), (east, south), what in (
    ((52.5163, 13.3777), (-1.68, -1.79), 'Berlin'),
    ((50.9413, 6.9583), (-2.82, -4.98), 'Cologne'),
    ((48.1374, 11.5755), (-2.07, -4.39), 'Munich'),
    ((53.5503, 9.9920), (-.55, 5.72), 'Hamburg'),
):
    here, middle = radar.place(latitude, longitude), radar.place(round(latitude, 1), round(longitude, 1))
    same(abs(here[0] - middle[0] - east) < .05 and abs(here[1] - middle[1] - south) < .05, True, what)

asked = []


def service(url, **query):
    asked.append((url, query))
    if url == radar.RADAR:
        wet = [[900 if (x, y) == (8, 5) else 0 for x in range(21)] for y in range(21)]
        return {'latlon_position': {'x': 10.2, 'y': 10.4}, 'radar': [{'precipitation_5': wet}] * 6}
    return {}


radar.get = service
found = radar.radar(50.9413, 6.9583)
same([len(found), len(found[0]), len(found[0][0])], [6, 7, 7], 'cuts out the place')
same([(x, y) for y, row in enumerate(found[0]) for x, value in enumerate(row) if value], [(4, 3)], 'at the right spot')
same([asked[0][1]['lat'], asked[0][1]['lon']], [50.9, 7.0], 'tells the radar only the region')
radar.forecast(50.94131, 6.95832)
same([asked[1][1]['latitude'], asked[1][1]['longitude']], [50.94, 6.96], 'and the forecast about a kilometre')


def offline(url, **query):
    raise OSError('offline')


radar.get = offline
with contextlib.redirect_stderr(io.StringIO()):
    same(radar.radar(50.9, 7), [], 'no answer')

for rate, was, temperature, clouds, wanted, what in (
    (None, 3, 8, 90, 3, 'no radar keeps the forecast'),
    (0, 3, 8, 90, 3, 'dry stays overcast'),
    (0, 45, 8, 90, 45, 'dry keeps fog'),
    (0, 61, 8, 90, 3, 'forecast rain that is not there'),
    (0, 61, 8, 30, 2, 'and clearing up'),
    (0, 95, 8, None, 3, 'no thunder without rain'),
    (.1, 3, 6, 98, 51, 'drizzle the forecast misses'),
    (.1, 45, 6, 98, 51, 'drizzle in fog'),
    (.5, 3, 6, 98, 53, 'more drizzle'),
    (1.5, 51, 6, 98, 61, 'light rain'),
    (3, 61, 6, 98, 63, 'rain'),
    (12, 61, 6, 98, 65, 'heavy rain'),
    (12, 95, 20, 98, 95, 'keeps the thunderstorm'),
    (.1, 3, -2, 98, 71, 'light snow'),
    (1, 73, 2, 98, 73, 'snow'),
    (4, 85, None, 98, 75, 'heavy snow'),
    (.1, 3, None, None, 51, 'without temperature'),
):
    same(radar.code(rate, was, temperature, clouds), wanted, what)

print(f'{good} passed, {bad} failed')
raise SystemExit(bad > 0)
