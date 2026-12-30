local here = arg[0]:match('^(.*)/') or '.'
local schema = dofile(here .. '/schema.lua')

local entries, order = {}, {}
for _, section in ipairs(schema) do
    for _, entry in ipairs(section) do
        entry.path = section.key .. '.' .. entry.key
        entry.section = section.key
        entries[entry.path] = entry
        order[#order + 1] = entry
    end
end

-- json

local function encode(v)
    local t = type(v)
    if t == 'string' then
        return '"' .. v:gsub('[%c"\\]', function(c) return ('\\u%04x'):format(c:byte()) end) .. '"'
    elseif t == 'number' then
        return ('%.14g'):format(v)
    elseif t ~= 'table' then
        return tostring(v)
    end
    local out = {}
    if #v > 0 or next(v) == nil and v ~= entries then
        for _, x in ipairs(v) do out[#out + 1] = encode(x) end
        return '[' .. table.concat(out, ',') .. ']'
    end
    local keys = {}
    for k in pairs(v) do keys[#keys + 1] = k end
    table.sort(keys)
    for _, k in ipairs(keys) do out[#out + 1] = encode(k) .. ':' .. encode(v[k]) end
    return '{' .. table.concat(out, ',') .. '}'
end

local ESCAPES = { b = '\b', f = '\f', n = '\n', r = '\r', t = '\t' }

local function decode(s)
    local function value(i)
        i = s:find('%S', i)
        if not i then return nil end
        local c = s:sub(i, i)
        if c == '"' then
            local out, j = {}, i + 1
            while true do
                local a, b = s:match('^([^"\\]*)()', j)
                out[#out + 1], j = a, b
                c = s:sub(j, j)
                if c == '"' then return table.concat(out), j + 1 end
                if c ~= '\\' then return nil end
                local e = s:sub(j + 1, j + 1)
                if e == 'u' then
                    local hex = tonumber(s:match('^%x%x%x%x', j + 2) or '', 16)
                    if not hex then return nil end
                    j = j + 6
                    local low = hex >= 0xD800 and hex < 0xDC00 and tonumber(s:match('^\\u(%x%x%x%x)', j) or '', 16)
                    if low then hex, j = 0x10000 + (hex - 0xD800) * 0x400 + (low - 0xDC00), j + 6 end
                    out[#out + 1] = utf8.char(hex)
                else
                    out[#out + 1], j = ESCAPES[e] or e, j + 2
                end
            end
        elseif c == '[' then
            local out, j = {}, s:find('%S', i + 1)
            if j and s:sub(j, j) == ']' then return out, j + 1 end
            while j do
                local v
                v, j = value(j)
                if v == nil then return nil end
                out[#out + 1] = v
                j = s:find('%S', j)
                c = j and s:sub(j, j)
                if c == ']' then return out, j + 1 end
                if c ~= ',' then return nil end
                j = j + 1
            end
            return nil
        elseif c == '{' then
            local out, j = {}, s:find('%S', i + 1)
            if j and s:sub(j, j) == '}' then return out, j + 1 end
            while j do
                local key, v
                key, j = value(j)
                j = type(key) == 'string' and s:match('^%s*:()', j)
                if not j then return nil end
                v, j = value(j)
                if v == nil then return nil end
                out[key] = v
                j = s:find('%S', j)
                c = j and s:sub(j, j)
                if c == '}' then return out, j + 1 end
                if c ~= ',' then return nil end
                j = j + 1
            end
            return nil
        end
        local word = s:match('^[%w%.+-]+', i)
        if word == 'true' or word == 'false' then return word == 'true', i + #word end
        local n = word and word:find('^%-?%d') and tonumber(word)
        if n then return n, i + #word end
    end
    local v, last = value(1)
    if v ~= nil and not s:find('%S', last) then return v end
end

-- reading

local function read(path)
    local f = io.open(path, 'rb')
    if not f then return nil end
    local s = f:read('a')
    f:close()
    return s
end

local function evaluate(source, name)
    local env = { math = math, string = string, table = table, utf8 = utf8, ipairs = ipairs, pairs = pairs, next = next, select = select,
        tonumber = tonumber, tostring = tostring, type = type, os = { date = os.date, time = os.time, getenv = os.getenv } }
    local chunk, err = load(source, '@' .. name, 't', env)
    if not chunk then return nil, err end
    local co = coroutine.create(chunk)
    debug.sethook(co, function() error('takes too long', 0) end, '', 5000000)
    local ok, result = coroutine.resume(co)
    if not ok then return nil, tostring(result) end
    if type(result) ~= 'table' then return nil, name .. ': does not return a table' end
    return result
end

local function show(v)
    return type(v) == 'table' and 'a table' or type(v) == 'string' and '"' .. v .. '"' or tostring(v)
end

local check

local function looks(v)
    local out, wrong = {}, {}
    for album, look in pairs(v) do
        local good = {}
        if type(album) ~= 'string' or type(look) ~= 'table' then
            wrong[#wrong + 1] = show(album) .. ' needs a look such as { style = "comic" }'
        else
            for key, x in pairs(look) do
                local entry, why = x ~= 'album' and entries[({ style = 'covers.style', view = 'room.view' })[key]]
                if entry then
                    good[key], why = check(entry, x)
                else
                    why = x == 'album' and tostring(key) .. ' cannot be "album" here' or tostring(key) .. ' is unknown, only style and view'
                end
                if why then wrong[#wrong + 1] = show(album) .. ': ' .. why end
            end
            if next(good) then out[album] = good end
        end
    end
    table.sort(wrong)
    return out, wrong[1] and table.concat(wrong, ', ')
end

function check(entry, v)
    if entry.kind == 'pick' then
        for _, option in ipairs(entry.options) do
            if option == v then return option end
        end
        local names = {}
        for i, option in ipairs(entry.options) do names[i] = tostring(option) end
        return nil, ('%s is not one of %s'):format(show(v), table.concat(names, ', '))
    elseif entry.kind == 'flag' then
        if type(v) == 'boolean' then return v end
        return nil, show(v) .. ' is not true or false'
    elseif entry.kind == 'number' then
        if type(v) ~= 'number' or v ~= v then return nil, show(v) .. ' is not a number' end
        return math.max(entry.low, math.min(entry.high, v))
    elseif entry.kind == 'range' then
        local two = type(v) == 'number' and { v, v } or v
        if type(two) ~= 'table' or #two ~= 2 then return nil, show(v) .. ' is not two numbers' end
        for _, x in ipairs(two) do
            if type(x) ~= 'number' or x ~= x then return nil, show(x) .. ' is not a number' end
        end
        local a, b = math.max(entry.low, math.min(entry.high, two[1])), math.max(entry.low, math.min(entry.high, two[2]))
        return { math.min(a, b), math.max(a, b) }
    elseif entry.kind == 'text' then
        if type(v) == 'string' then return v end
        return nil, show(v) .. ' is not text'
    elseif entry.kind == 'albums' then
        if type(v) == 'table' then return looks(v) end
        return nil, show(v) .. ' is not a table'
    end
    if type(v) ~= 'table' then return nil, show(v) .. ' is not a list' end
    local out = {}
    for _, x in ipairs(v) do
        if type(x) ~= 'string' then return nil, show(x) .. ' is not text' end
        out[#out + 1] = x
    end
    return out
end

local function same(a, b)
    if type(a) ~= 'table' or type(b) ~= 'table' then return a == b end
    for k, v in pairs(a) do
        if not same(v, b[k]) then return false end
    end
    for k in pairs(b) do
        if a[k] == nil then return false end
    end
    return true
end

local function resolve(raw)
    local values, problems, wrong = {}, {}, {}
    for _, entry in ipairs(order) do
        local section = raw[entry.section]
        local v = type(section) == 'table' and section[entry.key]
        local good, why
        if type(section) == 'table' and section[entry.key] ~= nil then
            good, why = check(entry, v)
        elseif type(section) == 'table' and entry.was then
            good = entry.was[section[entry.was.key]]
        end
        if why then
            problems[#problems + 1] = entry.path .. ': ' .. why
            wrong[entry.path] = true
        end
        if good == nil then good = entry.default end
        values[entry.path] = good
    end
    local sections, known = {}, {}
    for _, section in ipairs(schema) do sections[section.key] = true end
    for path, entry in pairs(entries) do
        known[path] = true
        if entry.was then known[entry.section .. '.' .. entry.was.key] = true end
    end
    for key, section in pairs(raw) do
        if not sections[key] then
            problems[#problems + 1] = tostring(key) .. ': unknown section'
        elseif type(section) ~= 'table' then
            problems[#problems + 1] = key .. ': is not a table'
        else
            for k in pairs(section) do
                if not known[key .. '.' .. tostring(k)] then problems[#problems + 1] = key .. '.' .. tostring(k) .. ': unknown setting' end
            end
        end
    end
    table.sort(problems)
    return values, problems, wrong
end

-- editing

local function tokenize(s)
    local out, i, n = {}, 1, #s
    while i <= n do
        local _, e = s:find('^%s+', i)
        if e then
            i = e + 1
        elseif s:find('^%-%-', i) then
            local eq = s:match('^%-%-%[(=*)%[', i)
            _, e = s:find(eq and ']' .. eq .. ']' or '\n', i, true)
            i = (e or n) + 1
        else
            local kind, eq = 'symbol', s:match('^%[(=*)%[', i)
            if eq then
                kind = 'string'
                _, e = s:find(']' .. eq .. ']', i, true)
            elseif s:find('^["\']', i) then
                kind, e = 'string', i + 1
                local quote = s:sub(i, i)
                while e <= n and s:sub(e, e) ~= quote do e = e + (s:sub(e, e) == '\\' and 2 or 1) end
            elseif s:find('^%.?%d', i) then
                kind = 'number'
                _, e = s:find('^[%w%.]+', i)
                if s:find('^%x*[eEpP]$', e) and s:find('^[+-]%d', e + 1) then _, e = s:find('^[+-]%d+', e + 1) end
            elseif s:find('^[%a_]', i) then
                kind = 'name'
                _, e = s:find('^[%w_]+', i)
            else
                _, e = s:find('^[=~<>]=', i)
            end
            e = math.min(e or i, n)
            out[#out + 1] = { kind = kind, text = s:sub(i, e), from = i, to = e }
            i = e + 1
        end
    end
    return out
end

local OPEN = { ['('] = 1, ['{'] = 1, ['['] = 1, ['function'] = 1, ['do'] = 1, ['if'] = 1, ['repeat'] = 1 }
local CLOSE = { [')'] = 1, ['}'] = 1, [']'] = 1, ['end'] = 1, ['until'] = 1 }

local function depth(token)
    if token.kind == 'string' or token.kind == 'number' then return 0 end
    return OPEN[token.text] and 1 or CLOSE[token.text] and -1 or 0
end

local function is(token, text)
    return token and token.kind ~= 'string' and token.text == text
end

local function parse(tokens, at)
    local t = { fields = {}, from = tokens[at].from }
    local i = at + 1
    while tokens[i] and not is(tokens[i], '}') do
        local field = { start = tokens[i].from }
        if tokens[i].kind == 'name' and is(tokens[i + 1], '=') then
            field.key, i = tokens[i].text, i + 2
        elseif is(tokens[i], '[') and tokens[i + 1] and tokens[i + 1].kind == 'string' and is(tokens[i + 2], ']') and is(tokens[i + 3], '=') then
            field.key, i = load('return ' .. tokens[i + 1].text)(), i + 4
        end
        if not tokens[i] then return nil end
        local first, after = i, nil
        if is(tokens[i], '{') then
            field.table, after = parse(tokens, i)
            if not field.table then return nil end
            i = after
        end
        local level = 0
        while tokens[i] do
            local token = tokens[i]
            if level == 0 and (is(token, ',') or is(token, ';') or is(token, '}')) then break end
            level = level + depth(token)
            i = i + 1
        end
        if i ~= after then field.table = nil end
        field.from, field.to = tokens[first].from, tokens[i - 1].to
        local one, two = tokens[first], tokens[first + 1]
        field.plain = i - first == 1 and (one.kind ~= 'name' or one.text == 'true' or one.text == 'false') or i - first == 2 and is(one, '-') and two.kind == 'number'
        if field.table then
            field.plain, field.whole = true, true
            for _, x in ipairs(field.table.fields) do
                field.plain = field.plain and x.plain and not x.key and not x.table
                field.whole = field.whole and (x.plain or x.whole)
            end
        end
        if is(tokens[i], ',') or is(tokens[i], ';') then
            field.comma = tokens[i].to
            i = i + 1
        end
        t.fields[#t.fields + 1] = field
    end
    if not tokens[i] then return nil end
    t.to = tokens[i].to
    return t, i + 1
end

local function outline(source)
    local tokens, level, at = tokenize(source), 0, nil
    for i, token in ipairs(tokens) do
        if level == 0 and is(token, 'return') then at = i end
        level = level + depth(token)
    end
    if not at or not is(tokens[at + 1], '{') then return nil end
    local t, after = parse(tokens, at + 1)
    if not t or tokens[after] and not is(tokens[after], ';') then return nil end
    return t
end

local function find(t, key)
    for i = #t.fields, 1, -1 do
        if t.fields[i].key == key then return t.fields[i] end
    end
end

local function quote(s)
    return ('%q'):format(s):gsub('\\\n', '\\n'):gsub('\\9', '\\t')
end

local function sorted(t)
    local keys = {}
    for k in pairs(t) do keys[#keys + 1] = k end
    table.sort(keys)
    return keys
end

local literal
function literal(v)
    if type(v) == 'string' then return (quote(v)) end
    if type(v) == 'number' then return ('%.14g'):format(v) end
    if type(v) ~= 'table' then return tostring(v) end
    local out = {}
    for i, x in ipairs(v) do out[i] = literal(x) end
    if #out == 0 then
        for i, k in ipairs(sorted(v)) do out[i] = k .. ' = ' .. literal(v[k]) end
    end
    return #out == 0 and '{}' or '{ ' .. table.concat(out, ', ') .. ' }'
end

local function named(album, look) return ('[%s] = %s'):format(quote(album), literal(look)) end

local function value(entry, v, indent)
    if entry.kind ~= 'albums' or not next(v) then return literal(v) end
    local out = { '{' }
    for _, album in ipairs(sorted(v)) do out[#out + 1] = indent .. (indent:find('\t') and '\t' or '    ') .. named(album, v[album]) .. ',' end
    out[#out + 1] = indent .. '}'
    return table.concat(out, '\n')
end

local function line(entry, v, indent)
    local hint = entry.hint
    if entry.kind == 'pick' then
        local names = {}
        for i, option in ipairs(entry.options) do names[i] = tostring(option) end
        hint = table.concat(names, ', ')
    elseif entry.kind == 'number' then
        hint = ('%.14g to %.14g%s'):format(entry.low, entry.high, hint and ' ' .. hint or '')
    elseif entry.kind == 'range' then
        hint = ('%.14g to %.14g, %s'):format(entry.low, entry.high, hint)
    end
    return ('%s = %s,%s'):format(entry.key, value(entry, v, indent), hint and ' -- ' .. hint or '')
end

local function insert(source, t, entry_lines, bare)
    local last = t.fields[#t.fields]
    if not last and source:sub(t.from + 1, t.to - 1):find('%S') then
        local inner = source:sub(t.from + 1, t.to - 1):gsub('%s+$', '')
        local close = source:sub(1, t.to - 1):match('\n([ \t]*)$') or source:sub(1, t.from):match('([ \t]*)[^\n]*$')
        local step = inner:match('\n([ \t]+)[^\n]*$') or close .. (close:find('\t') and '\t' or '    ')
        return source:sub(1, t.from) .. inner .. '\n' .. entry_lines(step) .. '\n' .. close .. source:sub(t.to)
    end
    if not last then
        return source:sub(1, t.from) .. (bare and ' ' .. bare .. ' ' or '\n' .. entry_lines('    ') .. '\n') .. source:sub(t.to)
    end
    local eol = source:find('\n', last.to, true)
    if bare and (not eol or eol > t.to) then
        return source:sub(1, last.to) .. ', ' .. bare .. source:sub(last.comma and last.comma + 1 or last.to + 1)
    end
    local before = source:sub(1, last.start - 1)
    local indent = before:match('\n([ \t]*)[^\n]*$') or '    '
    if not last.comma then
        source = source:sub(1, last.to) .. ',' .. source:sub(last.to + 1)
        eol = eol and eol + 1
    end
    if not eol or eol > t.to + 1 then
        return source:sub(1, last.to + 1) .. '\n' .. entry_lines(indent) .. '\n' .. source:sub(last.to + 2):gsub('^%s+', '')
    end
    return source:sub(1, eol) .. entry_lines(indent) .. '\n' .. source:sub(eol + 1)
end

local function remove(source, field)
    local head, tail = source:sub(1, field.start - 1), source:sub((field.comma or field.to) + 1)
    local own, rest = head:match('\n[ \t]*$'), tail:match('^[ \t]*%-%-[^%[\n][^\n]*') or tail:match('^[ \t]*')
    if own and tail:sub(#rest + 1, #rest + 1) == '\n' then return head:sub(1, -#own - 1) .. tail:sub(#rest + 1) end
    return head .. tail:gsub('^[ \t]+', '')
end

local function adjust(source, entry, v, before)
    local names = {}
    for album in pairs(v) do names[album] = true end
    for album in pairs(before) do names[album] = true end
    for _, album in ipairs(sorted(names)) do
        if not same(v[album], before[album]) then
            local t = find(find(outline(source), entry.section).table, entry.key).table
            local field = find(t, album)
            if field and v[album] then
                source = source:sub(1, field.from - 1) .. literal(v[album]) .. source:sub(field.to + 1)
            elseif field then
                source = remove(source, field)
            else
                source = insert(source, t, function(indent) return indent .. named(album, v[album]) .. ',' end, named(album, v[album]))
            end
        end
    end
    local t = find(find(outline(source), entry.section).table, entry.key).table
    if source:sub(t.from + 1, t.to - 1):find('%S') then return source end
    return source:sub(1, t.from) .. source:sub(t.to)
end

local function simple(entry, field)
    return field.plain or entry.kind == 'albums' and field.whole
end

local function edit(source, entry, v, before)
    local root = outline(source)
    if not root then return nil end
    local section = find(root, entry.section)
    if not section then
        return insert(source, root, function(indent)
            local step = indent:find('\t') and '\t' or '    '
            return indent .. entry.section .. ' = {\n' .. indent .. step .. line(entry, v, indent .. step) .. '\n' .. indent .. '},'
        end)
    end
    if not section.table then return nil end
    local field = find(section.table, entry.key)
    local old = entry.was and find(section.table, entry.was.key)
    if not field and old then
        if not old.plain then return nil end
        return source:sub(1, old.start - 1) .. entry.key .. ' = ' .. literal(v) .. source:sub(old.to + 1)
    end
    if not field then
        return insert(source, section.table, function(indent) return indent .. line(entry, v, indent) end, entry.key .. ' = ' .. value(entry, v, ''))
    end
    if not simple(entry, field) then return nil end
    if entry.kind == 'albums' and field.table and source:sub(field.table.from + 1, field.table.to - 1):find('%S') then return adjust(source, entry, v, before) end
    local indent = source:sub(1, field.start - 1):match('([ \t]*)[^\n]*$')
    return source:sub(1, field.from - 1) .. value(entry, v, indent) .. source:sub(field.to + 1)
end

local function locked(source)
    local out, root = {}, outline(source)
    for _, entry in ipairs(order) do
        local section = root and find(root, entry.section)
        local field = section and section.table and (find(section.table, entry.key) or entry.was and find(section.table, entry.was.key))
        if not root or section and not section.table or field and not simple(entry, field) then out[#out + 1] = entry.path end
    end
    return out
end

local function template()
    local out = { 'return {' }
    for i, section in ipairs(schema) do
        if i > 1 then out[#out + 1] = '' end
        out[#out + 1] = '    ' .. section.key .. ' = {'
        for _, entry in ipairs(section) do
            for _, note in ipairs(entry.above or {}) do out[#out + 1] = '        -- ' .. note end
            out[#out + 1] = '        ' .. line(entry, entry.default, '        ')
        end
        out[#out + 1] = '    },'
    end
    out[#out + 1] = '}\n'
    return table.concat(out, '\n')
end

-- commands

local function shell(s) return "'" .. s:gsub("'", "'\\''") .. "'" end

local function fail(message)
    print(encode({ error = message }))
    os.exit(1)
end

local function follow(path)
    if canonical then return canonical(path) end
    local pipe = io.popen('readlink -m -- ' .. shell(path))
    local real = pipe:read('a'):gsub('\n$', '')
    pipe:close()
    return real
end

local function write(path, source)
    local real = follow(path)
    if real == '' then fail('cannot resolve ' .. path) end
    local temp = ('%s.%d'):format(real, math.random(1 << 40))
    if not read(real) then
        os.execute('mkdir -p -- ' .. shell(real:match('^(.*)/') or '.'))
    else
        os.execute('cp -p -- ' .. shell(real) .. ' ' .. shell(temp))
    end
    local f, err = io.open(temp, 'wb')
    if not f then fail(err) end
    f:write(source)
    if not f:close() or not os.rename(temp, real) then
        os.remove(temp)
        fail('cannot write ' .. real)
    end
end

local function report(source, name)
    local raw, err = evaluate(source, name)
    if not raw then fail(err) end
    local flat, problems, wrong = resolve(raw)
    local values = {}
    for _, entry in ipairs(order) do
        values[entry.section] = values[entry.section] or {}
        values[entry.section][entry.key] = flat[entry.path]
    end
    return { values = values, locked = locked(source), problems = problems }, flat, wrong
end

local command, path = arg[1], arg[2]
local name = path and path:match('[^/]+$')
local source = path and read(path)

if command == 'schema' then
    local out = {}
    for _, entry in ipairs(order) do
        out[entry.path] = { default = entry.default, kind = entry.kind, options = entry.options, low = entry.low, high = entry.high, coats = entry.coats }
    end
    print(encode(out))
elseif command == 'template' then
    io.write(template())
elseif command == 'json' and path then
    print(encode((report(source or template(), name))))
elseif command == 'create' and path then
    if not source then write(path, template()) end
    print(encode((report(source or template(), name))))
elseif command == 'get' and path and arg[3] then
    local entry = entries[arg[3]]
    if not entry then fail('unknown setting ' .. arg[3]) end
    local _, flat = report(source or template(), name)
    local v = flat[entry.path]
    print(entry.kind == 'albums' and encode(v) or type(v) == 'table' and table.concat(v, '\n') or tostring(v))
elseif (command == 'set' or command == 'reset') and path and (arg[3] or command == 'reset') then
    source = source or template()
    local _, before, wrong = report(source, name)
    local wanted, changed = {}, source
    local skipped = {}
    if command == 'reset' and not arg[3] then
        for _, entry in ipairs(order) do
            if wrong[entry.path] or not same(before[entry.path], entry.default) then wanted[#wanted + 1] = { entry, entry.default, true } end
        end
    end
    for i = 3, #arg do
        local key, given = arg[i]:match('^([%w%.]+)=(.*)$')
        local entry = entries[key or arg[i]]
        if not entry then fail('unknown setting ' .. (key or arg[i])) end
        local v = entry.default
        if command == 'set' then
            if not given then fail(arg[i] .. ' needs a value') end
            v = decode(given)
            if v == nil or entry.kind == 'text' and type(v) ~= 'string' then v = given end
            if entry.kind == 'list' and type(v) == 'string' then v = v == '' and {} or { v } end
            local good, why = check(entry, v)
            if why then fail(entry.path .. ': ' .. why) end
            v = good
        end
        wanted[#wanted + 1] = { entry, v }
    end
    for _, w in ipairs(wanted) do
        local entry, v, optional = table.unpack(w)
        if wrong[entry.path] or not same(before[entry.path], v) then
            local result = edit(changed, entry, v, before[entry.path])
            if result then
                changed = result
                before[entry.path] = v
            elseif optional then
                skipped[#skipped + 1] = entry.path
            else
                fail(entry.path .. ' is worked out by code in ' .. name .. ', change it there')
            end
        end
    end
    local result, after = report(changed, name)
    for _, entry in ipairs(order) do
        if not same(before[entry.path], after[entry.path]) then fail('could not change ' .. name .. ' safely, edit it by hand') end
    end
    if changed ~= read(path) then write(path, changed) end
    result.skipped = skipped
    print(encode(result))
else
    io.stderr:write('usage: settings.lua schema | template | json FILE | create FILE | get FILE KEY | set FILE KEY=VALUE ... | reset FILE [KEY ...]\n')
    os.exit(2)
end
