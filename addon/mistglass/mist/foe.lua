-- What your target is: its level, how it notices you, what it's weak to, what it resists and what never works on it.
-- The data is the MobDB add-on's (by Thorny, MIT; XI: Forever Offline builds it from its own monsters): its folder has to
-- be there, but the add-on itself can be off.
local L, H = require('mist.lib'), require('mist.hate')
local bit = require('bit')
local F = { zone = nil }
F.dirs = { L.root .. '..\\mobdb\\data\\' }
pcall(function () F.dirs[2] = vana.paths.install:gsub('[\\/]+$', '') .. '\\addons\\ashita\\mobdb\\data\\' end)
pcall(function () F.dirs[3] = vana.paths.install:gsub('[\\/]+$', ''):gsub('[\\/][^\\/]+$', '') .. '\\Ashita\\addons\\mobdb\\data\\' end)

local function open(zone)
    for _, d in ipairs(F.dirs) do
        local f = io.open(d .. zone .. '.lua', 'rb')
        if f then
            local text = f:read('*a'); f:close()
            local fn = loadstring(text, '=mobdb ' .. zone)
            if fn then
                setfenv(fn, {})                   -- (only a list: it gets nothing to call)
                local ok, t = pcall(fn)
                if ok and type(t) == 'table' then return t end
            end
        end
    end
end
function F.find(zone, index, name)
    if zone ~= F.zone then
        F.zone, F.data = zone, open(zone)
        if F.data then F.ever = true end
    end
    local d = F.data
    return d and (index and d.Indices and d.Indices[index] or name and d.Names and d.Names[name]) or nil
end

local ELEMENTS = { { 'Fire', 'fire' }, { 'Ice', 'ice' }, { 'Wind', 'wind' }, { 'Earth', 'earth' }, { 'Lightning', 'thunder' }, { 'Water', 'water' }, { 'Light', 'light' }, { 'Dark', 'dark' } }
local WEAPONS = { { 'Slashing', 'Slash' }, { 'Piercing', 'Pierce' }, { 'Impact', 'Blunt' }, { 'H2H', 'Hand' } }
local IMMUNE = { { 0x01, 'Sleep' }, { 0x02, 'Gravity' }, { 0x04, 'Bind' }, { 0x08, 'Stun' }, { 0x10, 'Silence' }, { 0x20, 'Paralyze' }, { 0x40, 'Blind' }, { 0x80, 'Slow' }, { 0x100, 'Poison' },
    { 0x200, 'Elegy' }, { 0x400, 'Requiem' }, { 0x800, 'Light sleep' }, { 0x1000, 'Dark sleep' }, { 0x2000, 'Petrify' } }
local SENSES = { { 'Sight', 'sight' }, { 'Sound', 'sound' }, { 'Scent', 'scent' }, { 'Magic', 'magic' }, { 'JA', 'abilities' }, { 'Blood', 'low HP' } }

-- the monster's entry in words: { level, traits, weak = {..}, strong = {..}, immune }
function F.read(m, level)
    local r = { weak = {}, strong = {} }
    if level then r.level = 'Lv ' .. level
    elseif m and (m.Level or (m.MaxLevel or 0) > 0) then
        r.level = 'Lv ' .. (m.Level or m.MinLevel == m.MaxLevel and m.MaxLevel or ('%d-%d'):format(m.MinLevel, m.MaxLevel))
    end
    if not m then return r end
    r.nm = m.Notorious
    local t, s = {}, {}
    t[1] = m.Aggro and 'Attacks on ' or 'Peaceful'
    if m.Aggro then for _, x in ipairs(SENSES) do if m[x[1]] then s[#s + 1] = x[2] end end; t[1] = #s > 0 and 'Attacks on ' .. table.concat(s, ', ') or 'Attacks' end
    if m.TrueSight then t[#t + 1] = 'sees through Invisible' end
    if m.Link then t[#t + 1] = 'links' end
    r.traits, r.aggro = table.concat(t, ', '), m.Aggro
    for _, list in ipairs({ WEAPONS, ELEMENTS }) do
        for i, x in ipairs(list) do
            local v = (m.Modifiers or {})[x[1]] or 1
            if v ~= 1 then local to = v > 1 and r.weak or r.strong; to[#to + 1] = { v = v, icon = list == ELEMENTS and x[2] or nil, word = list == WEAPONS and x[2] or nil, i = i + (list == ELEMENTS and 10 or 0) } end
        end
    end
    table.sort(r.weak, function (a, b) if a.v ~= b.v then return a.v > b.v end return a.i < b.i end)
    table.sort(r.strong, function (a, b) if a.v ~= b.v then return a.v < b.v end return a.i < b.i end)
    s = {}
    for _, x in ipairs(IMMUNE) do if bit.band(m.Immunities or 0, x[1]) ~= 0 then s[#s + 1] = x[2] end end
    r.immune = #s > 0 and table.concat(s, ', ') or nil
    return r
end

local EXAMPLE = { Aggro = true, Link = true, Sound = true, MinLevel = 34, MaxLevel = 37, Immunities = 0x11, Modifiers = { Impact = 1.25, Piercing = 0.5, Fire = 1.25, Ice = 1.15, Dark = 0.5, Water = 0.85 } }
local kept = {}
function F.draw(dl, x, y, k, st, o, w, h, editing)
    local e, t = st.entity, st.target
    F.shown = nil
    local m, r
    if e and e.is_monster and t and t.active then
        m = F.find(st.zone, t.index, e.name)
        local lv = H.level(t.id or e.id, t.index)
        if kept.m ~= m or kept.lv ~= lv or not kept.r then kept = { m = m, lv = lv, r = F.read(m, lv) } end
        r = kept.r
        if not r.level and not m then r = nil end
    end
    if not r then
        if not editing then return end
        r = F.read(EXAMPLE)
    end
    F.shown = r
    local lines, small = {}, 21 * k
    if o.weak and #r.weak > 0 then lines[#lines + 1] = { 'Weak', r.weak, { 0.62, 1, 0.66 } } end
    if o.strong and #r.strong > 0 then lines[#lines + 1] = { 'Resists', r.strong, { 1, 0.62, 0.55 } } end
    if o.immune and r.immune then lines[#lines + 1] = { 'Immune', r.immune } end
    L.image(dl, 'glass/shade', x - 26 * k, y - 10 * k, w + 52 * k, (32 + #lines * 31 + 18) * k, 0.85)
    local tx = x
    if r.level then tx = tx + L.text(dl, r.level, x, y, 25 * k, L.WHITE, 0, true) + 12 * k end
    if r.nm then tx = tx + L.text(dl, 'NM', tx, y, 25 * k, L.GOLD, 0, true) + 12 * k end
    if o.traits and r.traits then L.text(dl, L.cut(r.traits, small, x + w - tx), tx, y + 3 * k, small, r.aggro and { 1, 0.78, 0.68 } or L.SOFT) end
    local side = 74 * k; for _, l in ipairs(lines) do side = math.max(side, L.width(l[1], small) + 10 * k) end
    for i, l in ipairs(lines) do
        local ly = y + (32 + (i - 1) * 31) * k
        L.text(dl, l[1], x, ly + 3 * k, small, L.SOFT)
        local px, stop = x + side, x + w
        if type(l[2]) == 'string' then L.text(dl, L.cut(l[2], small, stop - px), px, ly + 3 * k, small, L.YELLOW)
        else
            for _, v in ipairs(l[2]) do
                local pct = ('%+d%%'):format(math.floor((v.v - 1) * 100 + 0.5))
                local need = (v.icon and 29 * k or L.width(v.word, small) + 5 * k) + (o.numbers and L.width(pct, 18 * k) or 0)
                if px + need > stop then L.text(dl, '..', px, ly + 3 * k, small, L.SOFT); break end
                if v.icon then L.image(dl, 'status/' .. v.icon, px, ly, 27 * k, 27 * k); px = px + 29 * k
                else px = px + L.text(dl, v.word, px, ly + 3 * k, small, L.WHITE) + 5 * k end
                if o.numbers then px = px + L.text(dl, pct, px, ly + 5 * k, 18 * k, l[3]) end
                px = px + 10 * k
            end
        end
    end
end
return F
