#!/usr/bin/env python3
"""A weather source for DMS: the Open-Meteo forecast, with the rain the German radar measures right now.
stdin {"latitude": .., "longitude": ..}, stdout a forecast in the format of Open-Meteo.
The room itself passes {"name": "Berlin"} as an argument and finds the place in the answer.
The forecast is asked for to about a kilometre, the radar only for the region, ten kilometres around."""
import json
import sys
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timedelta, timezone
from math import cos, radians, sin, tan
from urllib.parse import urlencode
from urllib.request import Request, urlopen
from zlib import decompressobj

FORECAST = 'https://api.open-meteo.com/v1/forecast'
SEARCH = 'https://geocoding-api.open-meteo.com/v1/search'
RADAR = 'https://api.brightsky.dev/radar'
CURRENT = 'temperature_2m,relative_humidity_2m,apparent_temperature,is_day,precipitation,weather_code,surface_pressure,wind_speed_10m,wind_direction_10m,cloud_cover'
HOURLY = 'temperature_2m,weather_code,precipitation_probability,wind_speed_10m,apparent_temperature,relative_humidity_2m,surface_pressure,visibility,cloud_cover,uv_index,dew_point_2m,is_day'
MOST = 8 << 20
DAILY = 'sunrise,sunset,moonrise,moonset,temperature_2m_max,temperature_2m_min,weather_code,precipitation_probability_max'


def get(url, **query):
    request = Request(f'{url}?{urlencode(query)}', headers={'User-Agent': 'music-room/1', 'Accept-Encoding': 'gzip'})
    with urlopen(request, timeout=9) as reply:
        body = reply.read(MOST)
        if reply.headers.get('Content-Encoding') == 'gzip':
            body = decompressobj(31).decompress(body, MOST)
    return json.loads(body)


def forecast(latitude, longitude):
    return get(FORECAST, latitude=round(latitude, 2), longitude=round(longitude, 2), current=CURRENT, hourly=HOURLY, daily=DAILY, timezone='auto', forecast_days=7)


def place(latitude, longitude):
    """on the grid of the radar, in kilometres from the north pole"""
    turn, far = radians(longitude - 10), 11888 * tan(radians(90 - latitude) / 2)
    return far * sin(turn), far * cos(turn)


def crop(grid, x, y):
    return [row[max(0, x - 3):x + 4] for row in grid[max(0, y - 3):y + 4]]


def radar(latitude, longitude):
    now = datetime.now(timezone.utc)
    span = [(now + timedelta(minutes=m)).strftime('%Y-%m-%dT%H:%M:00Z') for m in (-10, 15)]
    region = round(latitude, 1), round(longitude, 1)
    try:
        reply = get(RADAR, lat=region[0], lon=region[1], distance=10000, format='plain', date=span[0], last_date=span[1])
        spot, here, middle = reply['latlon_position'], place(latitude, longitude), place(*region)
        x, y = (int(spot[axis] + here[i] - middle[i] + .5) for i, axis in enumerate('xy'))
        return [crop(frame['precipitation_5'], x, y) for frame in reply['radar']]
    except Exception as error:
        print(f'no radar: {error}', file=sys.stderr)
        return []


def measure(frames):
    here, wet = [], []
    for frame in frames:
        grid = [[value or 0 for value in row] for row in frame]
        if not grid or not grid[0]:
            continue
        y, x = len(grid) // 2, len(grid[0]) // 2
        close = [value for row in grid[max(0, y - 1):y + 2] for value in row[max(0, x - 1):x + 2]]
        every = [value for row in grid for value in row]
        here.append(sum(close) / len(close))
        wet.append(sum(value > 0 for value in every) / len(every))
    if not here:
        return None
    rate, share = sum(here) / len(here) * 12 / 100, sum(wet) / len(wet)
    if share == 0:
        return 0
    return max(rate, .1) if rate >= .06 or share >= .4 else None


def code(rate, was, temperature, clouds):
    if rate is None:
        return was
    if rate == 0:
        return was if was < 51 else 3 if clouds is None or clouds > 70 else 2
    if was >= 95:
        return was
    if 71 <= was <= 77 or was in (85, 86) or temperature is not None and temperature <= .5:
        return 71 if rate < .5 else 73 if rate < 2 else 75
    return 51 if rate < .3 else 53 if rate < .7 else 61 if rate < 2.5 else 63 if rate < 7.6 else 65


def find(name):
    parts = name.replace(',', ' ').split()
    try:
        latitude, longitude = map(float, parts)
        return {'name': name, 'latitude': latitude, 'longitude': longitude}
    except ValueError:
        pass
    town, _, land = (part.strip() for part in name.partition(','))
    found = get(SEARCH, name=town, count=10).get('results') or []
    near = [f for f in found if land.lower() in (f.get('country', '').lower(), f.get('country_code', '').lower(), f.get('admin1', '').lower())] if land else found
    if not near:
        sys.exit(f'no place called {name}')
    return {'name': ', '.join(filter(None, (near[0]['name'], near[0].get('country')))), 'latitude': near[0]['latitude'], 'longitude': near[0]['longitude']}


def main():
    place = json.loads(sys.argv[1]) if len(sys.argv) > 1 else json.load(sys.stdin)
    if 'latitude' not in place:
        place = find(place['name'])
    where = place['latitude'], place['longitude']
    with ThreadPoolExecutor(2) as pool:
        frames = pool.submit(radar, *where)
        result = pool.submit(forecast, *where).result()
        rate = measure(frames.result())
    now = result['current']
    now['weather_code'] = code(rate, now['weather_code'], now.get('temperature_2m'), now.get('cloud_cover'))
    if len(sys.argv) > 1:
        result['place'] = place
    json.dump(result, sys.stdout)


if __name__ == '__main__':
    main()
