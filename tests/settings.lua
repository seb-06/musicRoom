local root = arg[0]:match('^(.*)/tests/') or '.'
local tool = 'lua ' .. root .. '/config/settings.lua '
local dir = io.popen('mktemp -d'):read('l')
local file, passed, failed = dir .. '/settings.lua', 0, 0

local function save(s) local f = assert(io.open(file, 'wb')) f:write(s) f:close() end
local function load_() local f = io.open(file, 'rb') if not f then return nil end local s = f:read('a') f:close() return s end
local function quote(s) return "'" .. s:gsub("'", "'\\''") .. "'" end
local function run(command, ...)
    local args = {}
    for i, a in ipairs({ ... }) do args[i] = quote(a) end
    local p = io.popen(tool .. command .. ' ' .. quote(file) .. ' ' .. table.concat(args, ' ') .. ' 2>&1')
    local out = p:read('a')
    return out:gsub('\n$', ''), p:close() == true
end
local function test(name, ok, detail)
    if ok then passed = passed + 1 return end
    failed = failed + 1
    print('FAIL ' .. name .. (detail and '\n' .. tostring(detail) or ''))
end
local function has(s, part) return s:find(part, 1, true) ~= nil end

local out, ok = run('json')
test('no file gives defaults', ok and has(out, '"view":"lake"') and not load_(), out)

out, ok = run('create')
local fresh = load_()
test('create writes the template', ok and fresh and fresh:find('^return {') and has(fresh, 'pet = "cat"'), out)
test('template has no problems', has(out, '"problems":[]') and has(out, '"locked":[]'), out)
save(fresh:gsub('"lake"', '"city"'))
run('create')
test('create leaves a file alone', has(load_(), 'view = "city"'))

save(fresh)
out, ok = run('set', 'desk.pet=dachshund', 'desk.coat="red"', 'text.size=1.15', 'desk.mug=false', 'behaviour.monitors=["DP-3","DP-4"]')
local s = load_()
test('set several', ok and has(s, 'pet = "dachshund", -- cat, dachshund') and has(s, 'coat = "red",') and has(s, 'size = 1.15, -- 0.7') and has(s, 'mug = false,') and has(s, 'monitors = { "DP-3", "DP-4" }, -- empty'), out .. s)
local a, b = {}, {}
for l in fresh:gmatch('[^\n]*') do a[#a + 1] = l end
for l in s:gmatch('[^\n]*') do b[#b + 1] = l end
local differ = 0
for i = 1, math.max(#a, #b) do if a[i] ~= b[i] then differ = differ + 1 end end
test('only five lines changed', differ == 5 and #a == #b, differ)
test('get', run('get', 'desk.pet') == 'dachshund' and run('get', 'text.size') == '1.15' and run('get', 'behaviour.monitors') == 'DP-3\nDP-4')
run('reset', 'desk.pet')
test('reset one', run('get', 'desk.pet') == 'cat' and run('get', 'desk.coat') == 'red')
run('reset')
test('reset all gives the template back', load_() == fresh, load_())

local mine = [==[
-- my file { with = "traps" }
local wet = os.date("%u") == "1" -- , }
--[[ return { room = {} } ]]
return {
	room = { view = wet and "city" or "lake", --[[ keep , me ]] lamps = 'string' };
	["desk"] = {
		pet   = "corgi"   -- good dog, }
		;mug = false
	},
	text = {font = [[Inter]],size=1.2},
	colour = {
		strength = -0 + 0.5, grain = 2 },
	behaviour = (function() return { linger = 5 } end)(),
}
]==]
save(mine)
out, ok = run('json')
test('own code runs', ok and has(out, '"linger":5') and has(out, '"pet":"corgi"') and has(out, '"strength":0.5'), out)
test('code is locked', has(out, '"room.view"') and has(out, '"behaviour.linger"') and has(out, '"behaviour.fps"') and has(out, '"colour.strength"') and not has(out, '"desk.pet"') and not has(out, '"room.window"'), out)
out, ok = run('set', 'desk.pet=cat', 'room.lamps=none', 'text.font=Fira Sans "Bold"', 'colour.grain=0', 'desk.corner=none', 'room.window=steel', 'covers.sleeves=plain', 'text.size=0.9')
s = load_()
test('edits around own code', ok, out)
for _, part in ipairs({ '-- my file { with = "traps" }', '--[[ return { room = {} } ]]', '--[[ keep , me ]]', 'view = wet and "city" or "lake"', "lamps = \"none\", window = \"steel\" };", '-- good dog, }', 'pet   = "cat"', 'font = "Fira Sans \\"Bold\\"",size=0.9}', 'grain = 0 }', '\t\tcorner = "none", -- plant, lamp, sphere, none\n', 'sleeves = "plain", -- history, plain, none', '(function() return { linger = 5 } end)()' }) do
    test('keeps ' .. part, has(s, part), s)
end
test('still loads', load(s) ~= nil and run('get', 'covers.sleeves') == 'plain' and run('get', 'desk.corner') == 'none' and run('get', 'desk.mug') == 'false', s)
out, ok = run('set', 'room.view=hills')
test('refuses to overwrite code', not ok and has(out, 'worked out by code') and load_() == s, out)
out, ok = run('set', 'behaviour.linger=9')
test('refuses a computed section', not ok and load_() == s, out)
out, ok = run('reset')
test('reset all skips code', ok and has(out, '"skipped":["behaviour.linger","colour.strength"]') or has(out, '"skipped":["colour.strength","behaviour.linger"]'), out)

for name, text in pairs({ ['one line'] = 'return { desk = { pet = "cat" } }', ['no comma'] = 'return {\n  desk = {\n    pet = "cat"\n  }\n}\n', ['empty'] = 'return {}', ['empty section'] = 'return { desk = {} }', ['empty lines'] = 'return {\n}\n',
    ['tight end'] = 'return {\n  desk = {\n    pet = "cat" } }' }) do
    save(text)
    out, ok = run('set', 'desk.pet=rabbit', 'desk.books=false', 'room.view=japan')
    test('insert into ' .. name, ok and run('get', 'desk.pet') == 'rabbit' and run('get', 'desk.books') == 'false' and run('get', 'room.view') == 'japan' and has(run('json'), '"problems":[]'), out .. '\n' .. load_())
end

save('return { room = { view = "moon", lamps = 3 }, desk = { mug = "yes" }, text = { size = 9 }, pets = {}, colour = { tint = 1 } }')
out = run('json')
test('bad values fall back', has(out, '"view":"lake"') and has(out, '"mug":true') and has(out, '"size":1.4'), out)
test('bad values are named', has(out, 'room.view: \\u0022moon\\u0022 is not one of') and has(out, 'desk.mug') and has(out, 'pets: unknown section') and has(out, 'colour.tint: unknown setting'), out)
run('set', 'room.view=lake')
test('a bad value can be replaced by the default', has(load_(), 'view = "lake"'), load_())

for name, text in pairs({ syntax = 'return { room = { view = "city" }', number = 'return 5', loop = 'while true do end', crash = 'return { room = nil .. "x" }', nothing = '' , files = 'return { room = { view = io.open("/etc/passwd"):read("l") } }', shell = 'os.execute("true") return {}' }) do
    save(text)
    out, ok = run('json')
    test('reports ' .. name, not ok and out:find('^{"error":"') , out)
    run('set', 'room.view=city')
    test('leaves ' .. name .. ' alone', load_() == text)
end

save(fresh)
for _, bad in ipairs({ 'room.view=moon', 'desk.mug=maybe', 'text.size=big', 'nope.nope=1', 'desk', 'desk.pet' }) do
    out, ok = run('set', bad)
    test('refuses ' .. bad, not ok and load_() == fresh, out)
end
run('set', [[covers.folder="/home/a b/It's \"mine\"/caf\u00e9 \\ x"]])
test('odd characters survive', run('get', 'covers.folder') == [[/home/a b/It's "mine"/café \ x]], load_())
run('set', 'text.font=true')
test('text that looks like something else', run('get', 'text.font') == 'true' and has(load_(), 'font = "true"'), load_())

save(fresh)
test('hints of the new settings', has(fresh, 'crate = "history", -- history, plain, folder') and has(fresh, 'drawn = false, -- experimental') and has(fresh, 'style = "painted", -- painted, paper, comic') and has(fresh, 'wear = { 0.2, 0.7 }, -- 0 to 1, every cover') and has(fresh, 'match = true, -- compare') and has(fresh, 'needle = false, -- the music waits for the needle') and has(fresh, 'linger = 600, -- 0 to 86400 seconds'), fresh)
for given, want in pairs({ ['[0.1,0.9]'] = '0.1, 0.9', ['0.4'] = '0.4, 0.4', ['[0.8,0.3]'] = '0.3, 0.8', ['[-1,3]'] = '0, 1', ['[1,1]'] = '1, 1' }) do
    out, ok = run('set', 'covers.wear=' .. given)
    test('range ' .. given, ok and has(load_(), 'wear = { ' .. want .. ' }, -- 0 to 1') and run('get', 'covers.wear') == want:gsub(', ', '\n'), out)
end
run('reset', 'covers.wear')
test('range goes back', load_() == fresh, load_())
for _, bad in ipairs({ 'covers.wear=much', 'covers.wear=[0.1]', 'covers.wear=[0.1,0.2,0.3]', 'covers.wear=["a","b"]', 'covers.wear=true', 'covers.style=oil' }) do
    out, ok = run('set', bad)
    test('refuses ' .. bad, not ok and load_() == fresh, out)
end
save('return { covers = { wear = 0.5 } }')
out = run('json')
test('one number is a range too', has(out, '"wear":[0.5,0.5]') and has(out, '"problems":[]') and has(out, '"locked":[]'), out)
run('set', 'covers.wear=[0.5,0.6]')
test('one number becomes two', load_() == 'return { covers = { wear = { 0.5, 0.6 } } }', load_())
save('return { covers = { wear = { 0.2 }, style = 3 } }')
out = run('json')
test('half a range falls back', has(out, '"wear":[0.2,0.7]') and has(out, 'covers.wear: a table is not two numbers') and has(out, 'covers.style: 3 is not one of'), out)
save('local much = 0.3 return { covers = { wear = { 0, much } } }')
out = run('json')
test('a range from code is locked', has(out, '"wear":[0,0.3]') and has(out, '"locked":["covers.wear"]'), out)

local older = fresh:gsub('        drawn = [^\n]*\n', ''):gsub('        style = [^\n]*\n', ''):gsub('        wear = [^\n]*\n', ''):gsub('        albums = [^\n]*\n', ''):gsub('        match = [^\n]*\n', '')
save(older)
out = run('json')
test('an older file gets the defaults', not has(older, 'drawn') and has(out, '"drawn":false') and has(out, '"style":"painted"') and has(out, '"wear":[0.2,0.7]') and has(out, '"match":true') and has(out, '"problems":[]'), out)
out, ok = run('set', 'covers.drawn=true', 'covers.style=woodcut', 'covers.wear=[0.3,0.3]', 'text.match=false', 'behaviour.linger=86400')
s = load_()
test('new settings find their place', ok and s:find('shuffle = "song",[^\n]*\n        drawn = true, %-%- experimental\n        style = "woodcut",[^\n]*\n        wear = { 0.3, 0.3 },[^\n]*\n    },') and s:find('offset = 0,[^\n]*\n        match = false,') and has(s, 'linger = 86400,') and has(run('json'), '"problems":[]'), s)

-- the corner that used to be the plant
save('return {\n    desk = {\n        plant = false, -- gone\n        mug = true,\n    },\n}\n')
out = run('json')
test('an older plant still counts', has(out, '"corner":"none"') and has(out, '"problems":[]') and has(out, '"locked":[]'), out)
run('set', 'desk.corner=lamp')
test('the corner takes its line', has(load_(), '        corner = "lamp", -- gone\n        mug = true,') and not has(load_(), 'plant'), load_())
save('return { desk = { plant = true, corner = "sphere" } }')
test('the corner comes first', run('get', 'desk.corner') == 'sphere')
save('return { desk = { plant = os.getenv("NOBODY") == nil } }')
out = run('json')
test('an older plant from code is locked', has(out, '"corner":"plant"') and has(out, '"locked":["desk.corner"]'), out)
out, ok = run('set', 'desk.corner=lamp')
test('and stays', not ok and has(load_(), 'os.getenv'), out)

-- albums with a look of their own
save(fresh)
out, ok = run('set', [[covers.albums={"Somebody: \"Loud\"":{"style":"comic","view":"city"},"Ann\u00e9e: Eins":{"view":"japan"}}]])
s = load_()
test('albums are written line by line', ok and has(s, '        albums = {\n            ["Année: Eins"] = { view = "japan" },\n            ["Somebody: \\"Loud\\""] = { style = "comic", view = "city" },\n        }, -- their own look'), out .. s)
test('albums are read', run('get', 'covers.albums') == [[{"Année: Eins":{"view":"japan"},"Somebody: \u0022Loud\u0022":{"style":"comic","view":"city"}}]], run('get', 'covers.albums'))
save((s:gsub('(view = "japan" },)', '%1 -- blossoms')))
out, ok = run('set', [[covers.albums={"Somebody: \"Loud\"":{"style":"dots"},"Ann\u00e9e: Eins":{"view":"japan"},"New: One":{"style":"paper"}}]])
s = load_()
test('albums change one by one', ok and has(s, '["Année: Eins"] = { view = "japan" }, -- blossoms\n            ["Somebody: \\"Loud\\""] = { style = "dots" },\n            ["New: One"] = { style = "paper" },\n        }, -- their'), out .. s)
out, ok = run('set', [[covers.albums={"New: One":{"style":"paper"}}]])
s = load_()
test('albums leave with their line', ok and has(s, 'albums = {\n            ["New: One"] = { style = "paper" },\n        }, -- their'), out .. s)
out, ok = run('set', 'covers.albums={}')
test('the last album leaves', ok and run('get', 'covers.albums') == '[]' and has(run('json'), '"problems":[]') and load_() == fresh, out .. load_())
run('set', [[covers.albums={"A: B":{"style":"comic"}}]])
test('and one can come back', run('get', 'covers.albums') == [[{"A: B":{"style":"comic"}}]] and has(run('json'), '"locked":[]'), load_())
run('reset', 'covers.albums')
test('albums go back', run('get', 'covers.albums') == '[]')
save('return { covers = { albums = { ["A: B"] = { style = "comic" }, ["C: D"] = { view = "city" } } } }')
out, ok = run('set', [[covers.albums={"C: D":{"view":"lake"},"E: F":{"view":"hills"}}]])
test('albums on one line', ok and load_() == 'return { covers = { albums = { ["C: D"] = { view = "lake" }, ["E: F"] = { view = "hills" } } } }', load_())
run('set', 'covers.albums={}')
test('and all leave together', load_() == 'return { covers = { albums = {} } }', load_())
save('return {\n    covers = {\n        albums = {\n            -- mine\n            ["A: B"] = { style = "comic" },\n        },\n    },\n}\n')
run('set', 'covers.albums={}')
test('a note between albums stays', has(load_(), 'albums = {\n            -- mine\n        },') and has(run('json'), '"problems":[]'), load_())
save('return {\n\tcovers = {\n\t\twear = 0.5,\n\t},\n}\n')
out, ok = run('set', [[covers.albums={"A: B":{"style":"comic"}}]])
test('albums with tabs', ok and has(load_(), '\t\talbums = {\n\t\t\t["A: B"] = { style = "comic" },\n\t\t}, -- their'), load_())
save('return { covers = { albums = { ["A: B"] = { style = "comik" }, ["C: D"] = { style = "dots", view = "city", size = 2 }, Plain = { view = "lake" }, [3] = {} } } }')
out = run('json')
test('good albums survive bad ones', has(out, '"albums":{"C: D":{"style":"dots","view":"city"},"Plain":{"view":"lake"}}') and has(out, 'comik') and has(out, 'size is unknown') and has(out, '3 needs a look'), out)
local mixed = load_()
save('return {\n    covers = {\n        albums = {\n            -- ["X: Y"] = { style = "comic" },\n        },\n    },\n}\n')
out, ok = run('set', [[covers.albums={"A: B":{"style":"dots"}}]])
test('notes in an empty table stay', ok and has(load_(), 'albums = {\n            -- ["X: Y"] = { style = "comic" },\n            ["A: B"] = { style = "dots" },\n        },'), out .. load_())
save('return {\n    desk = {\n        -- later\n    },\n}\n')
run('set', 'desk.pet=corgi')
test('also in a section', has(load_(), '    desk = {\n        -- later\n        pet = "corgi",'), load_())
save('return { covers = { albums = { ["A: B"] = { view = "album", style = "dots" } } } }')
out = run('json')
test('an album cannot let the album decide', has(out, '"albums":{"A: B":{"style":"dots"}}') and has(out, 'cannot be'), out)
save('local loud = { style = "comic" } return { covers = { albums = { ["A: B"] = loud } } }')
out = run('json')
test('albums from code are locked', has(out, '"albums":{"A: B":{"style":"comic"}}') and has(out, '"locked":["covers.albums"]'), out)
save(fresh)
for _, bad in ipairs({ 'covers.albums=comic', 'covers.albums={"A":{"style":"oil"}}', 'covers.albums={"A":{"size":3}}', 'covers.albums={"A":3}', 'covers.albums={"A" {}}', 'covers.albums={"A":{"style":"comic"}' }) do
    out, ok = run('set', bad)
    test('refuses ' .. bad, not ok and load_() == fresh, out)
end

save(fresh)
os.execute('cd ' .. dir .. ' && mv settings.lua real.lua && chmod 600 real.lua && ln -s real.lua settings.lua')
run('set', 'desk.pet=hedgehog')
local link = io.popen('readlink ' .. file .. '; stat -c %a ' .. dir .. '/real.lua; ls ' .. dir .. ' | wc -l'):read('a')
test('links and permissions stay', link == 'real.lua\n600\n2\n' and run('get', 'desk.pet') == 'hedgehog', link)

local layers = io.open(root .. '/assets/layers.js'):read('a')
local schema = io.popen(tool .. 'schema'):read('a')
for pet, coats in layers:match('"pets":(.*)'):gmatch('"(%l+)":{"coats":(%b[])') do
    test('coats of ' .. pet, has(schema, '"' .. pet .. '":' .. coats:gsub(' ', '')), schema)
end

os.execute('rm -r ' .. quote(dir))
print(passed .. ' passed, ' .. failed .. ' failed')
os.exit(failed == 0)
