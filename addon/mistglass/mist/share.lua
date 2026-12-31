-- Share codes: your layout, a hotbar setup or a gear set as text to paste somewhere, and back again.
-- MIST1.<L, H or G>.<base64>.<check>. A code comes from somebody else, so nothing in it is trusted: only known options, inside the
-- limits their sliders have, and nothing that runs a command is put on the hotbar before you have seen it.
local bit = require('bit')
local X = {}
local ABC = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
X.LONGEST = 60000
local function b64(s)
    local t = {}
    for i = 1, #s, 3 do
        local a, b, c = s:byte(i, i + 2)
        local n = a * 65536 + (b or 0) * 256 + (c or 0)
        for j = 1, b and (c and 4 or 3) or 2 do local v = math.floor(n / 64 ^ (4 - j)) % 64; t[#t + 1] = ABC:sub(v + 1, v + 1) end
    end
    return table.concat(t)
end
local VALUE = {}
for i = 1, 64 do VALUE[ABC:byte(i)] = i - 1 end
local function unb64(s)
    local t, n, bits = {}, 0, 0
    for i = 1, #s do
        local v = VALUE[s:byte(i)]
        if not v then return nil end
        n, bits = n * 64 + v, bits + 6
        if bits >= 8 then bits = bits - 8; t[#t + 1] = string.char(math.floor(n / 2 ^ bits) % 256); n = n % 2 ^ bits end
    end
    return table.concat(t)
end
local function check(s)
    local a, b = 1, 0
    for i = 1, #s do a = (a + s:byte(i)) % 65521; b = (b + a) % 65521 end
    return ('%04x%04x'):format(b, a)
end
-- plain values only: text, numbers, yes or no, and tables of them
local function pack(v)
    local k = type(v)
    if k == 'string' then return 's' .. #v .. ':' .. v elseif k == 'number' then return 'n' .. ('%.6g'):format(v) .. ';' elseif k == 'boolean' then return v and 'y' or 'x' end
    local keys, t = {}, { '{' }
    for a, b in pairs(v) do if type(b) ~= 'function' and type(b) ~= 'userdata' then keys[#keys + 1] = a end end
    table.sort(keys, function (a, b) if type(a) ~= type(b) then return type(a) == 'number' end return a < b end)
    for _, a in ipairs(keys) do t[#t + 1] = pack(a) .. pack(v[a]) end
    t[#t + 1] = '}'
    return table.concat(t)
end
local function unpack_(s)
    local at, count = 1, 0
    local function read(deep)
        count = count + 1
        if deep > 8 or count > 20000 then error('too big', 0) end
        local c = s:sub(at, at); at = at + 1
        if c == 's' then
            local n = s:match('^(%d+):', at)
            if not n or #n > 5 then error('text', 0) end
            at = at + #n + 1
            local v = s:sub(at, at + tonumber(n) - 1)
            if #v ~= tonumber(n) then error('short', 0) end
            at = at + #v
            return v
        elseif c == 'n' then
            local n = s:match('^([^;]+);', at)
            local v = n and #n < 24 and tonumber(n)
            if not v or v ~= v or v == math.huge or v == -math.huge then error('number', 0) end
            at = at + #n + 1
            return v
        elseif c == 'y' then return true elseif c == 'x' then return false
        elseif c == '{' then
            local t = {}
            while s:sub(at, at) ~= '}' do
                if at > #s then error('end', 0) end
                local k = read(deep + 1)
                if type(k) ~= 'string' and type(k) ~= 'number' then error('key', 0) end
                t[k] = read(deep + 1)
            end
            at = at + 1
            return t
        end
        error('what', 0)
    end
    local v = read(1)
    if at ~= #s + 1 then error('more', 0) end
    return v
end
function X.write(kind, v) local s = pack(v); return ('MIST1.%s.%s.%s'):format(kind, b64(s), check(kind .. s)) end
function X.read(code)                              -- its kind and what is in it, or nil and why
    code = tostring(code or ''):gsub('[%s`]', '')
    if #code > X.LONGEST then return nil, 'That is too long for a share code.' end
    local v, kind, body, sum = code:match('^MIST(%d+)%.(%a)%.([%w+/]+)%.(%x+)$')
    if not v then return nil, code:find('^MIST%d') and 'That code isn\'t whole. Copy all of it, from MIST to the last letter.' or 'There is no share code in the clipboard. Copy one first: it starts with MIST.' end
    if v ~= '1' then return nil, 'That code is from a newer Mistglass. Update yours first.' end
    local s = unb64(body)
    if not s or check(kind .. s) ~= sum then return nil, 'That code is damaged. Copy all of it again.' end
    local ok, t = pcall(unpack_, s)
    if not ok or type(t) ~= 'table' then return nil, 'That code can\'t be read.' end
    if kind ~= 'L' and kind ~= 'H' and kind ~= 'G' then return nil, 'That code is from a newer Mistglass. Update yours first.' end
    return kind, t
end
local function words(s, most) return type(s) == 'string' and (s:gsub('[^\32-\126]', ''):gsub('^%s+', ''):sub(1, most):gsub('%s+$', '')) or '' end
local function copy(v) if type(v) ~= 'table' then return v end local t = {}; for a, b in pairs(v) do t[a] = copy(b) end return t end

-- the layout: only what isn't as it first was --------------------------------------------------------------------------------
local ROOT = { 'scale', 'outline', 'font', 'words', 'skin' }
local PRIVATE = { ['vitals.picture'] = true, ['radio.volume'] = true, ['radio.auto'] = true, ['radio.on'] = true, ['crossbar.set'] = true }      -- (a file of yours, and what isn't looks: neither given nor taken)
function X.layout(data)
    local Y = require('mist.layout')
    local d, out = Y.defaults(), { all = {} }
    for _, k in ipairs(ROOT) do out.all[k] = data[k] end
    for _, id in ipairs(Y.order) do
        local t = {}
        for k, v in pairs(d[id]) do if not PRIVATE[id .. '.' .. k] and type(data[id][k]) == type(v) and data[id][k] ~= v then t[k] = data[id][k] end end
        if next(t) then out[id] = t end
    end
    return X.write('L', out)
end
local function clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end
local BOUNDS = { x = { -4000, 4000 }, y = { -4000, 4000 }, ax = { 0, 1 }, ay = { 0, 1 }, scale = { 0.4, 2.5 }, alpha = { 0.1, 1 }, width = { 200, 1900 }, height = { 100, 1000 } }
local LOOKS = { ['talk.style'] = { skin = true, bubble = true, cinema = true, retro = true }, ['crossbar.look'] = { auto = true, ps = true, xbox = true, switch = true } }
function X.use_layout(data, t)                     -- what was there before is kept for Undo
    local Y, L, K, C = require('mist.layout'), require('mist.lib'), require('mist.skins'), require('mist.config')
    local d, was = Y.defaults(), { before = data.before and copy(data.before) or nil }
    for _, k in ipairs(ROOT) do was[k] = data[k] end
    for _, id in ipairs(Y.order) do was[id] = copy(data[id]) end
    local all = type(t.all) == 'table' and t.all or {}
    if type(all.scale) == 'number' then data.scale = clamp(all.scale, 0.5, 2) end
    if type(all.words) == 'number' then data.words = clamp(all.words, 0.8, 1.5) end
    if type(all.outline) == 'number' then data.outline = clamp(all.outline, 0, 2) end
    for _, f in ipairs(L.FONTS) do if f[1] == all.font then data.font = all.font end end
    if type(all.skin) == 'string' and K.names[all.skin] then data.skin = all.skin end
    data.before = nil
    for _, id in ipairs(Y.order) do
        local o, new = data[id], type(t[id]) == 'table' and t[id] or {}
        local rows = {}
        for _, c in ipairs(C.options(data, id)) do for _, i in ipairs(c.items) do if i.id and i.get then rows[i.id] = i end end end
        for k, v in pairs(d[id]) do
            if not PRIVATE[id .. '.' .. k] then
                o[k] = v
                local n, i, key = new[k], rows[id .. '.' .. k], id .. '.' .. k
                if type(n) == type(v) then
                    if type(n) == 'boolean' then o[k] = n
                    elseif BOUNDS[k] and type(n) == 'number' then o[k] = clamp(n, BOUNDS[k][1], BOUNDS[k][2])
                    elseif LOOKS[key] then if LOOKS[key][n] then o[k] = n end
                    elseif i and i.kind == 'slide' then o[k] = n; local got = i.get(); if got < i.lo or got > i.hi then i.set(clamp(got, i.lo, i.hi)) end
                    elseif i and i.kind == 'choice' then for _, c in ipairs(i.of) do if c[1] == n then o[k] = n end end end
                end
            end
        end
    end
    X.was = was
end
function X.undo(data)
    if not X.was then return false end
    data.before = X.was.before
    for k, v in pairs(X.was) do if k ~= 'before' then data[k] = v end end
    X.was = nil
    return true
end

-- a hotbar setup --------------------------------------------------------------------------------------------------------------
function X.hotbar(s) return X.write('H', { name = s.name, job = s.job, boxes = s.boxes or {} }) end
local CMDS = { ['/ma'] = true, ['/ja'] = true, ['/ws'] = true, ['/pet'] = true, ['/item'] = true, ['/ra'] = true }
function X.read_hotbar(t)                          -- cleaned: a setup, and every line in it that is a macro or a command
    local s, lines, n = { name = words(t.name, 24), boxes = {} }, {}, 0
    s.job = type(t.job) == 'string' and t.job:match('^%u%u%u$') or nil
    if s.name == '' then s.name = 'Shared' end
    for k, b in pairs(type(t.boxes) == 'table' and t.boxes or {}) do
        local i = type(k) == 'string' and tonumber(k:match('^b(%d%d?%d?)$'))
        if i and i >= 1 and i <= 200 and type(b) == 'table' then
            local box
            if type(b.lines) == 'table' then
                box = { name = words(b.name, 40), lines = {} }
                for j = 1, 6 do local l = words(b.lines[j], 120); if l ~= '' then box.lines[#box.lines + 1] = l end end
                if #box.lines == 0 then box = nil else lines[#lines + 1] = { i, box.name, box.lines } end
            elseif CMDS[b.cmd] and type(b.name) == 'string' then
                local name = words(b.name, 40):gsub('"', '')
                box = { cmd = b.cmd, name = name, id = type(b.id) == 'number' and clamp(math.floor(b.id), 1, 65534) or nil, worn = b.worn == true or nil,
                    on = type(b.on) == 'string' and (b.on == 'auto' or b.on:match('^<%w+>$')) and b.on or 'auto' }
                local w = type(b.who) == 'table' and b.who or {}
                box.who = { enemy = w.enemy == true, self = w.self == true, ally = w.ally == true }
                if name == '' then box = nil end
            end
            if box then s.boxes['b' .. i] = box; n = n + 1 end
        end
    end
    table.sort(lines, function (a, b) return a[1] < b[1] end)
    if n == 0 then return nil, 'There is nothing in that hotbar.' end
    s.n = n
    return s, lines
end

-- a gear set ------------------------------------------------------------------------------------------------------------------
function X.gear(job, o)
    local p = {}
    for k, e in pairs(o.pieces) do p[k] = e.id end   -- (which item; what is on yours, like augments, stays yours)
    return X.write('G', { job = job, name = o.name, pieces = p })
end
function X.read_gear(t)
    local G = require('mist.gearsets')
    local s = { job = type(t.job) == 'string' and t.job:match('^%u%u%u$'), name = words(t.name, G.LONG):gsub('"', ''), pieces = {} }
    if not s.job then return nil, 'That gear set doesn\'t say which job it is for.' end
    if s.name == '' then s.name = 'Shared' end
    local n = 0
    for _, q in ipairs(G.SLOTS) do local id = type(t.pieces) == 'table' and t.pieces[q[1]]; if type(id) == 'number' and id >= 0 and id < 65535 then s.pieces[q[1]] = { id = math.floor(id) }; n = n + 1 end end
    if n == 0 then return nil, 'There is nothing in that gear set.' end
    return s
end
return X
