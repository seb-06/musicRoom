local function pick(key, ...) return { key = key, kind = 'pick', default = (...), options = { ... } } end
local function flag(key, default, hint) return { key = key, kind = 'flag', default = default, hint = hint } end
local function number(key, default, low, high, hint) return { key = key, kind = 'number', default = default, low = low, high = high, hint = hint } end
local function range(key, from, to, low, high, hint) return { key = key, kind = 'range', default = { from, to }, low = low, high = high, hint = hint } end
local function text(key, default, hint) return { key = key, kind = 'text', default = default, hint = hint } end
local function list(key, hint) return { key = key, kind = 'list', default = {}, hint = hint } end

local coats = {
    cat = { 'tabby', 'black', 'cream', 'ginger' },
    dachshund = { 'red', 'chocolate', 'black', 'cream', 'dapple' },
    corgi = { 'red', 'tricolour', 'sable' },
    rabbit = { 'grey', 'white', 'brown' },
    hedgehog = { 'brown', 'grey' },
}
local pets = { 'cat', 'dachshund', 'corgi', 'rabbit', 'hedgehog' }
local coat = text('coat', 'tabby')
coat.above = {}
for i, pet in ipairs(pets) do coat.above[i] = pet .. ': ' .. table.concat(coats[pet], ', ') end
coat.coats = coats

return {
    { key = 'room',
        pick('view', 'lake', 'city', 'coast', 'japan', 'hills', 'desert', 'album'),
        pick('window', 'cabin', 'steel', 'panorama'),
        pick('lamps', 'globes', 'string', 'none'),
        pick('weather', 'local', 'clear', 'cloudy', 'overcast', 'fog', 'drizzle', 'rain', 'storm', 'snow'),
        pick('time', 'local', 'day', 'dusk', 'night'),
        text('place', '', 'your town, such as "Berlin", DMS knows it already'),
    },
    { key = 'desk',
        pick('pet', 'cat', 'dachshund', 'corgi', 'rabbit', 'hedgehog', 'none'),
        coat,
        pick('place', 'right', 'left'),
        flag('alive', true),
        flag('books', true),
        { key = 'corner', kind = 'pick', default = 'plant', options = { 'plant', 'lamp', 'sphere', 'none' }, was = { key = 'plant', [true] = 'plant', [false] = 'none' } },
        flag('mug', true),
        flag('crate', true),
    },
    { key = 'covers',
        pick('sleeves', 'history', 'plain', 'none'),
        pick('crate', 'history', 'plain', 'folder'),
        text('folder', '', 'pictures for the record box'),
        pick('shuffle', 'song', 'never'),
        flag('drawn', false, 'experimental'),
        pick('style', 'painted', 'paper', 'comic', 'watercolour', 'woodcut', 'dots', 'twotone', 'original', 'album'),
        range('wear', 0.2, 0.7, 0, 1, 'every cover gets its own in between'),
        { key = 'albums', kind = 'albums', default = {}, hint = 'their own look where the album decides, such as ["Artist: Album"] = { style = "comic", view = "city" }' },
    },
    { key = 'turntable',
        pick('finish', 'walnut', 'oak', 'white', 'black'),
        pick('vinyl', 'black', 'coloured', 'marbled', 'picture'),
        pick('arm', 'curved', 'straight'),
        { key = 'rpm', kind = 'pick', default = 33, options = { 33, 45, 78 } },
        flag('click', true),
        flag('remote', true),
        flag('needle', false, 'the music waits for the needle'),
    },
    { key = 'text',
        flag('lyrics', true),
        flag('karaoke', true),
        flag('title', true),
        flag('progress', true),
        number('size', 1, 0.7, 1.4),
        text('font', 'Inter Display'),
        number('depth', 0, 0, 1, 'letters with a solid edge'),
        pick('align', 'left', 'centre', 'right'),
        flag('match', true, 'compare the timing with other lyrics sources'),
        number('offset', 0, -3000, 3000, 'ms'),
    },
    { key = 'colour',
        flag('system', true),
        pick('source', 'cover', 'system'),
        number('strength', 1, 0, 1.6),
        number('grain', 1, 0, 3),
        flag('hue', false, 'Philips Hue lamps join in, needs openhue'),
        list('rooms', 'rooms whose lamps may join in, such as "Living room"'),
    },
    { key = 'behaviour',
        flag('enabled', true),
        number('linger', 600, 0, 86400, 'seconds, the maximum means until the player is closed'),
        number('fps', 30, 10, 60),
        flag('freeze', true),
        pick('battery', 'calm', 'still', 'full'),
        flag('videos', false),
        list('monitors', 'empty for all, else names such as "DP-3"'),
        list('ignore', 'players, such as "spotify"'),
    },
}
