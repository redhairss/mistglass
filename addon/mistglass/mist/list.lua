-- Magic, Abilities and Items in glass, beside the command menu. The game's menu stays up behind it and keeps getting the
-- keys and the pad: we catch what it's told (up, down, select), so every key and button the player has set works here.
local L = require('mist.lib')
local A = require('mist.action')
local S = { open = nil, kinds = {}, ids = {}, memory = {}, places = {} }
local bit = require('bit')
local K = require('mist.keys')
local KIND = { magic = 'magic', abilities = 'abilities', items = 'items', trust = 'trust' }
local SPELLS = { { 'white', 'White Magic' }, { 'black', 'Black Magic' }, { 'song', 'Songs' }, { 'ninjutsu', 'Ninjutsu' }, { 'summoning', 'Summoning' },
    { 'blue', 'Blue Magic' }, { 'geomancy', 'Geomancy' }, { 'trust', 'Trust' } }
local ELEMENT = { fire = { 1, 0.55, 0.42 }, ice = { 0.62, 0.90, 1 }, wind = { 0.55, 1, 0.62 }, earth = { 0.95, 0.80, 0.45 }, lightning = { 0.86, 0.66, 1 }, water = { 0.45, 0.68, 1 }, light = { 1, 1, 0.94 }, dark = { 0.68, 0.52, 0.86 } }
-- names that only open a list of their own in the game's window; what they hold is listed here itself
local GROUPS = {}
for _, n in ipairs({ 'Phantom Roll', 'Quick Draw', 'Stratagems', 'Sambas', 'Waltzes', 'Jigs', 'Steps', 'Flourishes I', 'Flourishes II', 'Flourishes III', 'Ready', 'Blood Pact: Rage', 'Blood Pact: Ward', 'Rune Enchantment', 'Ward', 'Effusion' }) do GROUPS[n] = true end

local function has(bits, n)
    local b = bits:byte(math.floor(n / 8) + 1)
    return b ~= nil and bit.band(b, bit.lshift(1, n % 8)) ~= 0
end
local function set(names) local t = {}; for _, n in ipairs(names or {}) do t[n] = true end; return t end
-- who it's used on, as the game's own menu would have it: yourself, the enemy you're on, or pick someone
local function aim(t, st)
    if t.enemy and not (t.self or t.player_party or t.player) then
        return (st.entity and st.entity.is_monster) and '<t>' or '<stnpc>'
    end
    if t.self and not (t.player_party or t.player or t.player_alliance or t.enemy or t.npc) then return '<me>' end
    return '<stpc>'
end
-- Your mounts: each is a key item, in the order of the game's own table. The game's words first: a server can have put in others.
local MOUNTS, FIRST = 63, 3072
local function player() return AshitaCore:GetMemoryManager():GetPlayer() end
local function mounts()
    local c, known = { name = 'Mounts', key = 'mounts', rows = {} }, vana.gamedata.mounts or {}
    for id = 0, MOUNTS do
        local ok, mine = pcall(function () return player():HasKeyItem(FIRST + id) end)
        if ok and mine == true then
            local function words(what) local good, s = pcall(function () return AshitaCore:GetResourceManager():GetString('mounts.' .. what, id) end); s = good and type(s) == 'string' and s:gsub('%z.*', ''):gsub('%s+', ' ') or ''; return s ~= '' and not s:find('[^\32-\126]') and not s:find('"', 1, true) and s or nil end
            local t = known[id] or {}
            local name = words('names') or t.name
            if name then c.rows[#c.rows + 1] = { id = id, name = name, order = id, about = words('descriptions') or t.description, mount = true, lines = { ('/mount "%s"'):format(name) } } end
        end
    end
    return c
end
local build = {}
function build.magic(st)
    local bits, p, cats = vana.game.spells(), st.player, {}
    if not bits or not p then return cats end
    local function can(job, level, s)
        local need = s.jobs and s.jobs[job]
        return need and (level >= need or (need > 99 and level >= 99))
    end
    for _, c in ipairs(SPELLS) do cats[#cats + 1] = { key = c[1], name = c[2], rows = {} }; cats[c[1]] = cats[#cats] end
    for id, s in pairs(vana.gamedata.spells) do
        local c = cats[s.type]
        if c and s.name and has(bits, id) and (s.type == 'trust' or can(p.main_job, p.main_job_level, s) or can(p.sub_job, p.sub_job_level or 0, s)) then
            c.rows[#c.rows + 1] = { id = id, name = s.name, mp = s.mp or 0, order = s.menu_index or id, about = s.description, spell = id, element = s.element, targets = set(s.target_names), cmd = '/ma' }
        end
    end
    return cats
end
function build.trust(st)
    for _, c in ipairs(build.magic(st)) do if c.key == 'trust' then return { c } end end
    return {}
end
function build.abilities()
    local bits = vana.game.abilities()
    if not bits then return {} end
    local ja, ws, pet, tr = { name = 'Job Abilities', key = 'ja', rows = {} }, { name = 'Weapon Skills', key = 'ws', rows = {} }, { name = 'Pet Commands', key = 'pet', rows = {} }, { name = 'Job Traits', key = 'traits', rows = {} }
    for id, a in pairs(vana.gamedata.abilities) do
        if a.name and has(bits, id + 512) and not GROUPS[a.name] then
            local c = id >= 512 and pet or ja
            c.rows[#c.rows + 1] = { id = id, name = a.name, order = (a.level or 0) * 2000 + id, about = a.description, timer = a.recast_id, tp = (a.tp or 0) < 5000 and a.tp or 0, targets = set(a.target_names), cmd = id >= 512 and '/pet' or '/ja' }
        end
    end
    for id, w in pairs(vana.gamedata.weapon_skills) do
        if id < 512 and w.name and has(bits, id) then ws.rows[#ws.rows + 1] = { id = id, name = w.name, order = (w.skill_level or 0) * 2000 + id, about = w.description, tp = 1000, targets = { enemy = true }, cmd = '/ws' } end
    end
    for id, t in pairs(vana.gamedata.traits) do
        if id < 256 and t.name and has(bits, id + 1536) then tr.rows[#tr.rows + 1] = { id = id, name = t.display or t.name, order = id, about = t.description, passive = true } end
    end
    return { ja, ws, pet, mounts(), tr }
end
function build.items()
    local rows, seen = {}, {}
    local function add(e, worn)
        local i = e and (e.id or 0) > 0 and e.id < 65535 and L.itemdata(e.id)
        if not i or not i.name then return end
        if not (i.category == 'usable' or (worn and (i.max_charges or 0) > 0)) then return end
        if seen[e.id] then seen[e.id].count = seen[e.id].count + (e.count or 1); return end
        local t = i.use_targets or i.targets or 1
        local names = type(t) == 'number' and { self = bit.band(t, 1) ~= 0, player_party = bit.band(t, 2) ~= 0 or nil, player = bit.band(t, 8) ~= 0 or nil, enemy = bit.band(t, 32) ~= 0 or nil } or { self = true }
        local r = { id = e.id, name = i.name, order = e.id, about = i.description, count = e.count or 1, targets = names, cmd = '/item' }
        seen[e.id] = r; rows[#rows + 1] = r
    end
    for _, bag in ipairs({ 0, 3 }) do for _, e in pairs(vana.game.container(bag) or {}) do if type(e) == 'table' then add(e) end end end
    for _, where in pairs(vana.game.equipment() or {}) do
        if type(where) == 'table' and (where.index or 0) ~= 0 then add((vana.game.container(where.container) or {})[where.index], true) end
    end
    return { { name = 'Items', key = 'items', rows = rows } }
end
-- the categories that hold something, each in the game's order
function S.build(kind, st)
    local out = {}
    for _, c in ipairs(build[kind](st)) do
        if #c.rows > 0 then
            table.sort(c.rows, function (a, b) if a.order ~= b.order then return a.order < b.order end return a.id < b.id end)
            out[#out + 1] = c
        end
    end
    return out
end
-- why it can't be used now: 'mp', 'tp', 'wait' (and seconds left), or nil
local function state(r, st, recast)
    if r.passive then return nil end
    if r.mount then
        local ok, left = pcall(function () return player():GetMountRecast() end)
        if ok and (tonumber(left) or 0) > 0 then return 'wait', math.ceil(left / 60) end
        return nil
    end
    local me = st.party and st.party.members[1] or {}
    local left = recast and ((r.spell and recast.spells and recast.spells[r.spell]) or (r.timer and recast.abilities and recast.abilities[r.timer]))
    if left and left > 0 then return 'wait', math.ceil(left / 60) end
    if (r.mp or 0) > 0 and (me.mp or 0) < r.mp then return 'mp' end
    if (r.tp or 0) > 0 and (me.tp or 0) < r.tp then return 'tp' end
end
local last_st = {}
local function rows() local o = S.open; return o.cat and o.cats[o.cat].rows or o.cats end
local function remember()
    local o = S.open
    local r = o and rows()[o.at]
    if r then local key = o.kind .. (o.cat and o.cats[o.cat].key or ''); S.memory[key], S.places[key] = r.id or r.key, o.at end
end
local function recall()
    local o = S.open
    local key = o.kind .. (o.cat and o.cats[o.cat].key or '')
    local want, found = S.memory[key], false
    o.at, o.born = 1, os.clock()
    for i, r in ipairs(rows()) do if want ~= nil and (r.id or r.key) == want then o.at, found = i, true end end
    if want ~= nil and not found and o.kind == 'items' then o.at = math.max(1, math.min(#rows(), S.places[key] or 1)) end   -- (the last one used up: what stands there now)
end
local function off(list) for _, id in ipairs(list) do pcall(vana.gameui.off, id) end end
function S.close(why)
    if not S.open then return end
    if why then vana.log('mistglass list: closed, ' .. why) end
    remember(); off(S.open.ids); S.open = nil
end
function S.back()
    local o = S.open
    if not o then return end
    if o.cat and #o.cats > 1 then remember(); o.cat = nil; recall() else S.close('cancel') end
end
function S.move(n, stop)
    local o = S.open
    if not o then return end
    local c = #rows()
    if c == 0 then return end
    if stop then o.at = math.max(1, math.min(c, o.at + n)) else o.at = (o.at - 1 + n) % c + 1 end
end
-- The game opens its command menu on the first row every time. After something was used from a list, the menu's cursor goes back
-- to that list's row: on the row before it, then the game's own "down", so nothing is chosen. Only for a while and on the
-- same target, and never once you've moved the cursor yourself: for a new enemy the first row is Attack, as always.
local function target() local ok, t = pcall(vana.game.target); return ok and t and t.active and t.index or 0 end   -- (asked now: what we have can be a moment old)
local AGAIN = 30
local menu_up, going
function S.again(m, o)
    local now, up = os.clock(), m and m.name == 'playermo'
    if not up then menu_up, going = false, nil; return end
    if not menu_up then
        menu_up = true
        local u = S.used
        going = o.again ~= false and o.lists and u and u.host == m.name and now - u.at < AGAIN and u.target == target() and { kind = u.kind, at = now } or nil
    end
    if not going or S.pending then return end
    local cur, to
    for i, r in ipairs(m.rows) do
        if r.cursor then cur = i end
        if KIND[r.text:lower()] == going.kind and not r.disabled then to = i end
    end
    if cur ~= 1 or S.open or now - going.at > 0.5 then going = nil; return end       -- (there already, or moved by the player)
    if not to or to < 2 or not m.focused then return end                             -- (its words can come a moment later)
    local ok, took = pcall(vana.gameui.press, m.name, m.rows[to - 1].id, L.side('down'))
    if ok and took then going = nil end
end
function S.choose()
    local o = S.open
    local r = o and rows()[o.at]
    if not r then return end
    if not o.cat then remember(); o.cat = o.at; recall(); return end
    local why, left = state(r, last_st, vana.game.recasts())
    if r.passive or why then
        o.no, o.no_at = r.passive and 'It works by itself.' or why == 'wait' and ('Ready again in %d:%02d.'):format(math.floor(left / 60), left % 60) or why == 'mp' and 'Not enough MP.' or 'Not enough TP.', os.clock()
        return
    end
    local host = o.host
    local on = r.lines and '<me>' or aim(r.targets, last_st)        -- (a mount is for nobody else, and its command takes no target)
    S.pending = { name = r.name, line = r.lines and r.lines[1] or ('%s "%s" %s'):format(r.cmd, r.name, on), host = host, at = os.clock() }
    S.used = { kind = o.kind, host = host, at = os.clock(), target = target() }
    S.close(); S.acted = os.clock()
    -- on the enemy you're on, or on yourself: done at once, while the command menu closes. Where you still pick somebody, the
    -- menu closes first (S.tick), because its cancel key would call off the picking.
    if on == '<t>' or on == '<me>' then S.send(S.pending) end
end
function S.show(kind, host, row)
    S.close()
    local ok, cats = pcall(S.build, kind, last_st)
    if not ok then vana.log('mistglass list: ' .. tostring(cats)); cats = {} end
    S.open = { kind = kind, host = host, row = row, cats = cats, at = 1, ids = {}, born = os.clock(), made = os.clock(), first = 1 }
    if #cats == 1 then S.open.cat = 1 end
    recall()
    local mine = S.open
    local function hear(event, fn)
        local good, id = pcall(vana.gameui.catch, host, L.side(event), function () if S.open == mine then fn() end end)
        if good and id then mine.ids[#mine.ids + 1] = id end
    end
    hear('up', function () S.move(-1) end); hear('down', function () S.move(1) end); hear('select', S.choose)
    hear('left', function () S.move(-8, true) end); hear('right', function () S.move(8, true) end)
end
-- a press on one of our rows, kept from the game
function S.pressed(host, id)
    -- (one press can reach us twice, once for the list and once for the row under it: the press that used a spell never opens the list again)
    if S.open or S.modal or S.pending or (S.acted and os.clock() - S.acted < 0.15) or not S.kinds[id] or S.host ~= host then return end
    if S.kinds[id] == 'map' then require('mist.atlas').show(host, id); return end
    if S.kinds[id] == 'equipment' then require('mist.equip').show(); return end
    S.show(S.kinds[id], host, id)
    vana.log(('mistglass list: %s open on %s row %d, %d kinds, %d rows'):format(S.open.kind, host, id, #S.open.cats, #rows()))
end
-- the game's own action for a row we take: our catches are let go for a moment
function S.pass(host, id)
    off(S.ids)
    for _, t in ipairs(S.old or {}) do off(t.ids) end
    S.ids, S.old, S.sig, S.kinds, S.passing = {}, {}, nil, {}, os.clock() + 1
    L.press(host, id)
end
-- each frame, with the menu that's up: which of its rows open our lists, and closing with it.
-- A press reaches us a frame after it's made, so what was caught a moment ago stays caught until it has.
function S.follow(m, o)
    local want, sig, now = {}, '', os.clock()
    if S.passing and now < S.passing then return end               -- (a press of ours on its way to the game itself)
    if m and m.name ~= 'socialme' and (o.lists or S.equip_on or S.map_on) then
        for _, r in ipairs(m.rows) do
            local kind = KIND[r.text:lower()]
            if not o.lists or (kind == 'items' and m.name ~= 'playermo') then kind = nil end   -- (the main menu's Items is the whole bag: the game's own, for now)
            if r.text == 'Equipment' and m.name == 'menuwind' and S.equip_on then kind = 'equipment' end
            if r.text == 'Map' and m.name == 'menuwind' and S.map_on then kind = 'map' end
            if kind and not r.disabled then want[r.id] = kind; sig = sig .. m.name .. r.id .. kind end
        end
    end
    S.old = S.old or {}
    for i = #S.old, 1, -1 do if now - S.old[i].at > 0.3 then off(S.old[i].ids); table.remove(S.old, i) end end
    if sig ~= S.sig then
        if not S.changed then S.changed = now end
        if sig ~= '' or now - S.changed > 0.3 then           -- (the menu gone for a frame isn't gone)
            S.old[#S.old + 1] = { ids = S.ids, at = now }
            S.ids, S.sig, S.kinds, S.host, S.changed = {}, sig, want, m and m.name, nil
            for id in pairs(want) do
                local host = m.name
                local ok, t = pcall(vana.gameui.catch, host, 'select', id, function () S.pressed(host, id) end)
                if ok and t then S.ids[#S.ids + 1] = t else vana.log('mistglass list: ' .. tostring(t)) end
            end
        end
    else S.changed = nil end
    if S.open then
        if m and m.name == S.open.host and o.lists then S.open.seen = now
        elseif not o.lists or now - (S.open.seen or S.open.born) > 0.25 then S.close('its menu closed') end
    end
end
function S.release()
    S.close(); off(S.ids)
    for _, t in ipairs(S.old or {}) do off(t.ids) end
    S.ids, S.sig, S.kinds, S.pending, S.old = {}, nil, {}, nil, {}
end
function S.send(p)
    p.sent = os.clock()
    S.timing = { name = p.name, at = p.at, sent = p.sent }
    vana.chat.run(p.line)
end
-- for the log: how long from the press until it was sent, and until the server answered that you do something
local MINE = { [3] = true, [6] = true, [7] = true, [8] = true, [14] = true, [15] = true }
A.hear(function (a)
    local t, me = S.timing, last_st.party and last_st.party.members[1] and last_st.party.members[1].id
    if not t or not me or a.actor ~= me or not MINE[a.kind] then return end
    S.timing = nil
    local now = os.clock()
    if now - t.at < 8 then vana.log(('mistglass timing: %s sent after %d ms, begun after %d ms'):format(t.name, (t.sent - t.at) * 1000, (now - t.at) * 1000)) end
end)
-- the command menu is told to close; a spell or ability that waits for that goes off once it's gone
function S.tick(st)
    last_st = st
    local p = S.pending
    if not p then return end
    local ok, w = pcall(vana.gameui.window, p.host)
    local up, age = ok and w and not w.closing, os.clock() - p.at
    if up and age < 1.5 then                       -- told to close until it has: it refuses while it's still taking the press before
        if not p.told or os.clock() - p.told > 0.25 then
            local good, took = pcall(vana.gameui.press, p.host, nil, 'cancel')
            if good and took then p.told = os.clock() end
        end
        return
    end
    S.pending, S.acted = nil, os.clock()
    if not p.sent then S.send(p) end
end
-- the cancel key and button step back one list; the game hears them again once they're let go
local held = {}
local function cancel(from, down)
    if not down then local was = held[from]; held[from] = nil; return was or false end
    if held[from] then return true end
    local top = S.modal or S.open
    if not top or os.clock() - top.made < 0.15 then return false end
    if vana.chat.input then local _, typing = vana.chat.input(); if typing then return false end end
    held[from] = true
    if not S.backed or os.clock() - S.backed > 0.08 then S.backed = os.clock(); if S.modal then S.modal.back() else S.back() end end   -- (one press can come several ways)
    return true
end
S.cancel = cancel
function S.events()
    local ffi = require('ffi')
    vana.on('key', function (vk, lp)
        if vk ~= 0x1B then return end
        local up = bit.band(lp, 0x80000000) ~= 0
        if cancel('key', not up) and not up then return true end
    end)
    vana.on('key_data', function (e) if e.key == 0x01 and cancel('data', e.down and true or false) and e.down then return true end end)
    vana.on('key_state', function (e)
        pcall(function ()
            local keys = ffi.cast('uint8_t*', e.data_raw)
            if cancel('state', keys[1] >= 128) then keys[1] = 0 end
        end)
    end)
    local function button(xinput)
        local ok, b = pcall(vana.gamepad.bindings)
        local n = ok and b and tonumber(b.cancel) or -1
        if xinput then return (n >= 12 and n <= 15) and n or 13 end
        return 48 + ((n >= 0 and n < 32) and n or 2)
    end
    vana.on('dinput_button', function (e) if (e.button or 0) >= 48 and (S.open or S.modal or held.pad) and e.button == button(false) then local down = (e.state or 0) >= 128; if down and K.cross and K.cross() then return end if cancel('pad', down) and down then return true end end end)
    vana.on('xinput_button', function (e) if (S.open or S.modal or held.xpad) and e.button == button(true) then local down = (e.state or 0) ~= 0; if down and K.cross and K.cross() then return end if cancel('xpad', down) and down then return true end end end)
end
local ICON = { magic = 'menu/magic', abilities = 'menu/abilities', items = 'menu/items', trust = 'menu/party' }
local L_PLAIN = { 1, 1, 1 }
local function clock(s) return s >= 60 and ('%d:%02d'):format(math.floor(s / 60), s % 60) or s .. 's' end
function S.help()
    local o = S.open
    local r = o and rows()[o.at]
    if not r then return nil end
    if o.no and os.clock() - o.no_at < 1.6 then return o.no end
    if not o.cat then return r.name .. ': ' .. #r.rows .. '.' end
    return r.about and r.about ~= '' and (r.about:gsub('%s+', ' ')) or r.name
end
function S.draw(dl, x, bottom, k, st, o, menu_x)
    local q = S.open
    local list, now, rh, w = rows(), os.clock(), 40 * k, 470 * k
    local sw, sh = vana.ui.screen()
    if x + w + 40 * k > sw then x = math.max(8, menu_x - w - 6 * k) end       -- no room on the right: the left
    local count = math.max(1, math.min(#list, math.min(12, math.max(3, math.floor((sh - 140 * k) / rh)))))
    if q.at < q.first then q.first = q.at elseif q.at > q.first + count - 1 then q.first = q.at - count + 1 end
    q.first = math.max(1, math.min(q.first, #list - count + 1))
    local ph = count * rh + 44 * k
    -- level with the command menu's foot, wherever that has been moved; kept on the screen
    local top, base = math.min(math.max(bottom - ph, 60 * k), sh - ph - 12 * k), L.a
    local open = math.min(1, (now - q.born) / 0.14)
    L.a = base * open
    x = x - (1 - open) * 22 * k
    L.shadow(dl, x, top, w, ph, k)
    L.frame(dl, 'glass/frame', x, top, w, ph, 0.155, 0.16, 46 * k, 0.078, o.glass)
    local title = q.cat and q.cats[q.cat].name or (q.kind == 'magic' and 'Magic' or q.kind == 'items' and 'Items' or q.kind == 'trust' and 'Trust' or 'Abilities')
    L.three(dl, 'glass/plaque', x + 60 * k, top - 44 * k, w - 120 * k, 60 * k, 0.23, 0.85)
    L.text(dl, title, x + w / 2, top - 30 * k, 28 * k, L.WHITE, 0.5)
    local y0 = top + 22 * k
    local hover, click, wheel, _, my = false, false, 0, 0, 0
    if o.mouse then hover, click, wheel, _, my = L.mouse('list', x, y0, w, count * rh) end
    if wheel ~= 0 then S.move(wheel > 0 and -1 or 1, true) end
    local sy = y0 + L.ease('list' .. q.kind .. (q.cat or 0), q.at - q.first, 24) * rh
    if #list > 0 then L.three(dl, 'glass/select', x - 6 * k, sy - 4 * k, w + 12 * k, rh + 8 * k, 0.11, 1.38, 0.92 + 0.08 * math.sin(now * 4)) end
    local recast, hit = vana.game.recasts(), nil
    for i = q.first, math.min(#list, q.first + count - 1) do
        local r, ry = list[i], y0 + (i - q.first) * rh
        if hover and my >= ry and my < ry + rh then
            if i ~= q.at then L.image(dl, 'glass/row_pick', x + 14 * k, ry, w - 28 * k, rh, 0.55) end
            if click then hit = i end
        end
        local why, left, value, col
        if not q.cat then value, col = tostring(#r.rows), L.SOFT
        else
            why, left = state(r, st, recast)
            if why == 'wait' then value, col = clock(left), L.YELLOW
            elseif r.count then value, col = 'x' .. r.count, L.SOFT
            elseif (r.mp or 0) > 0 then value, col = r.mp .. ' MP', why == 'mp' and L.RED or L.SOFT
            elseif (r.tp or 0) > 0 and r.cmd ~= '/ws' then value, col = r.tp .. ' TP', why and L.RED or L.SOFT end
        end
        local dim, c = why and 0.45 or 1, r.element and ELEMENT[r.element]
        local pic = not q.cat and ICON[q.kind] or r.cmd == '/ws' and 'menu/attack' or r.passive and 'menu/status' or ICON[q.kind]
        c = c or L_PLAIN
        L.image(dl, pic, x + 34 * k, ry + 4 * k, 32 * k, 32 * k, dim, c[1], c[2], c[3])       -- (a spell's in its element's colour)
        L.text(dl, r.name, x + 76 * k, ry + 4 * k, 29 * k, why and L.GREY or i == q.at and L.WHITE or L.SOFT)
        if i == q.at and q.no and now - q.no_at < 0.35 then L.image(dl, 'glass/row_pick', x + 14 * k, ry, w - 28 * k, rh, 1 - (now - q.no_at) / 0.35, 1, 0.3, 0.25) end
        if value then L.text(dl, value, x + w - 32 * k, ry + 6 * k, 25 * k, col, 1) end
    end
    if #list == 0 then L.text(dl, 'Nothing to use right now', x + w / 2, y0 + 5 * k, 27 * k, L.GREY, 0.5) end
    L.image(dl, 'ui/cursor_hand', x - 44 * k + math.sin(now * 5) * 3 * k, sy + 3 * k, 50 * k, 34 * k)
    if q.first > 1 then L.image(dl, 'glass/scroll_up', x + w / 2 - 11 * k, top + 8 * k, 22 * k, 13 * k) end
    if q.first + count - 1 < #list then L.image(dl, 'glass/scroll_down', x + w / 2 - 11 * k, top + ph - 21 * k, 22 * k, 13 * k) end
    L.a = base
    if hit then q.at = hit; S.choose() end
end
return S
