-- Outfits: how you look, apart from what you wear. It is the game's own Style Lock (/lockstyleset), with names in place of
-- set numbers. The game keeps the look until you change jobs; this puts it back on. Drawing is in outfitpage.lua.
-- An outfit's slot is a piece's id, 0 for nothing there, or absent: your own gear shows.
local L = require('mist.lib')
local bit = require('bit')
local O = { data = nil, st = nil, refused = {}, note = nil }
O.SLOTS = { { 'head', 4, 'Head' }, { 'body', 5, 'Body' }, { 'hands', 6, 'Hands' }, { 'legs', 7, 'Legs' }, { 'feet', 8, 'Feet' }, { 'main', 0, 'Main' }, { 'sub', 1, 'Sub' }, { 'range', 2, 'Range' } }
local ORDER = { 6, 7, 8, 1, 2, 3, 4, 5 }                        -- (the main weapon has to be the first one named)
local BAGS = { 0, 1, 2, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16 }      -- (all but the temporary items and the Recycle Bin)
local MOST, LONG = 30, 24
local GEAR_WAIT, JOB_WAIT, ZONE_WAIT, BAG_WAIT, GAP = 2, 3, 4, 20, 0.4
O.MOST, O.LONG = MOST, LONG

local function real(id) return id and id > 0 and id < 65535 end
local function weapon(slot) return slot <= 2 end
function O.say(t) O.note = { text = t, at = os.clock() } end

-- what you have ----------------------------------------------------------------------------------------------------------
function O.worn(slot)
    local eq = vana.game.equipment()
    local at = eq and eq[slot]
    if not at or (at.index or 0) == 0 then return nil end
    local bag = vana.game.container(at.container)
    local e = bag and bag[at.index]
    return e and real(e.id) and e.id or nil
end
local owned, owned_at = {}, -99
function O.owned(fresh)
    if not fresh and os.clock() - owned_at < 1 then return owned end
    local t = {}
    for _, b in ipairs(BAGS) do
        local bag = vana.game.container(b)
        for n = 1, bag and (bag.capacity or 1) - 1 or 0 do local e = bag[n]; if e and real(e.id) then t[e.id] = true end end
    end
    owned, owned_at = t, os.clock()
    return t
end
local function kind(i) return i and ((i.shield_size or 0) > 0 and 'shield' or (i.skill or 0) > 0 and i.skill) or nil end
-- one of your jobs has to be able to wear it, and your race
function O.can(i)
    local st = O.st or {}
    local p, all = st.player or {}, vana.game.jobs and vana.game.jobs() or nil
    if (st.race or 0) > 0 and i.races and bit.band(i.races, bit.lshift(1, st.race)) == 0 then return false end
    for j = 1, 22 do
        if bit.band(i.jobs or 0, bit.lshift(1, j)) ~= 0 then
            local level = all and all[j] and all[j].level or 0
            if j == p.main_job then level = math.max(level, p.main_job_level or 0) end
            if level > 0 and (i.level or 0) <= level then return true end
        end
    end
    return false
end
-- it fits the slot; a weapon also has to be of the kind you hold
local function fits(i, slot)
    if not i or bit.band(i.slots or 0, bit.lshift(1, slot)) == 0 then return false end
    if not weapon(slot) then return true end
    local mine = O.worn(slot)
    local k = mine and kind(L.itemdata(mine, true))
    return k ~= nil and k == kind(i)
end
function O.pieces(slot)
    local out = {}
    for id in pairs(O.owned(true)) do
        local i = L.itemdata(id, true)
        if i and fits(i, slot) and O.can(i) then out[#out + 1] = { id = id, name = i.name, level = i.level or 0 } end
    end
    table.sort(out, function (a, b) if a.level ~= b.level then return a.level > b.level end if a.name ~= b.name then return a.name < b.name end return a.id < b.id end)
    if not weapon(slot) then table.insert(out, 1, { id = 0, name = 'Nothing' }) end
    table.insert(out, 1, { own = true, name = weapon(slot) and 'My own weapon' or 'My own gear' })
    return out
end

-- the outfits ------------------------------------------------------------------------------------------------------------
function O.find(name)
    name = (name or ''):lower()
    for n, o in ipairs(O.data.list) do if o.name:lower() == name then return o, n end end
end
function O.on() return O.data.on ~= '' and O.find(O.data.on) or nil end
local function save() if O.save then O.save() end end
local function clean(s) return ((s or ''):gsub('[%z\1-\31\127-\255]', ''):gsub('%s+', ' '):gsub('^ ', ''):sub(1, LONG):gsub(' $', '')) end
local function free_name(base) local n = 1; while O.find(base .. ' ' .. n) do n = n + 1 end return base .. ' ' .. n end
local function unused(name, but)
    name = clean(name)
    if name == '' then return nil, 'Type a name first.' end
    if name:lower() == 'off' or name:lower() == 'list' or name:lower() == 'save' then return nil, '"' .. name .. '" is a command, so it can\'t be a name.' end
    local o = O.find(name)
    if o and o ~= but then return nil, 'There already is an outfit called "' .. o.name .. '".' end
    return name
end
function O.new(name)                                  -- from what you wear now: the armor as it is, your own weapons
    if #O.data.list >= MOST then return nil, 'That is the most outfits there is room for.' end
    local why
    if name and name ~= '' then name, why = unused(name) else name = free_name('Outfit') end
    if not name then return nil, why end
    local o = { name = name, pieces = {} }
    for _, s in ipairs(O.SLOTS) do if not weapon(s[2]) then o.pieces[s[1]] = O.worn(s[2]) or 0 end end
    O.data.list[#O.data.list + 1] = o
    save()
    return o
end
function O.copy(o)
    if #O.data.list >= MOST then return nil, 'That is the most outfits there is room for.' end
    local c = { name = free_name(o.name:sub(1, LONG - 3):gsub(' $', '')), pieces = {} }
    for k, v in pairs(o.pieces) do c.pieces[k] = v end
    O.data.list[#O.data.list + 1] = c
    save()
    return c
end
function O.rename(o, name)
    local good, why = unused(name, o)
    if not good then return nil, why end
    for j, n in pairs(O.data.jobs) do if n == o.name then O.data.jobs[j] = good end end
    if O.data.on == o.name then O.data.on = good end
    o.name = good
    save()
    return good
end
function O.drop(o)
    local _, n = O.find(o.name)
    if not n then return end
    if O.data.on == o.name then O.off() end
    for j, name in pairs(O.data.jobs) do if name == o.name then O.data.jobs[j] = nil end end
    table.remove(O.data.list, n)
    save()
end
function O.job() local p = O.st and O.st.player; local j = p and vana.gamedata.jobs[p.main_job or 0]; return j and j.short or nil end
function O.jobs_of(o) local t = {}; for j, n in pairs(O.data.jobs) do if n == o.name then t[#t + 1] = j end end table.sort(t); return t end
function O.for_job(o, on) local j = O.job(); if j then O.data.jobs[j] = on and o.name or nil; save() end end

-- telling the game -------------------------------------------------------------------------------------------------------
-- what the outfit comes to right now, a word for all of it (told again only when that changes), and what you no longer have
function O.build(o)
    local out, word, lost, mine = {}, {}, nil, O.owned()
    for _, n in ipairs(ORDER) do
        local key, slot = O.SLOTS[n][1], O.SLOTS[n][2]
        local id = tonumber(o.pieces[key])
        if id and id > 0 then
            if not mine[id] then lost = lost or id; id = nil
            elseif O.refused[id] then id = nil
            else local i = L.itemdata(id, true); if not (fits(i, slot) and O.can(i)) then id = nil end end
        elseif id and weapon(slot) then id = nil end
        if id then out[#out + 1] = { slot, id }; word[#word + 1] = slot .. '=' .. id
        else word[#word + 1] = slot .. '~' .. (O.worn(slot) or 0) end      -- (your own piece shows as it was when the look was set, so a change of it is told too)
    end
    return out, table.concat(word, ' '), lost
end
local function u16(n) return string.char(n % 256, math.floor(n / 256) % 256) end
local function send(mode, list)
    local t = { '\0\0\0\0', string.char(#list, mode, 0, 0) }
    for n = 1, 16 do local e = list[n]; t[#t + 1] = e and '\0' .. string.char(e[1]) .. '\0\0' .. u16(e[2]) .. '\0\0' or ('\0'):rep(8) end
    vana.packets.inject(false, 0x053, table.concat(t))
    O.last = os.clock()
end
local sent, coming, due, settle = nil, nil, 0, 0      -- what the game was told, what it will be told, when; and when the bags should be there
local function soon(wait) sent, coming, due = nil, nil, os.clock() + wait end
function O.wear(o) O.data.on, O.refused = o.name, {}; save(); O.now() end
function O.now() sent, coming, due, O.quick = nil, nil, math.max(os.clock(), (O.last or -9) + GAP), true end
function O.off()
    if O.data.on == '' then return end
    O.data.on = ''; sent, coming = nil, nil
    save(); send(0, {})
end
function O.put(o, key, piece)                         -- a piece for a slot of it; you see it at once
    if piece.own then o.pieces[key] = nil else o.pieces[key] = piece.id end
    O.refused[piece.id or 0] = nil
    if O.data.on == o.name then save(); O.now() else O.wear(o) end
end

local was = nil                                       -- { on, at }: a look put away a moment ago, by the game or by you
function O.tick(st)
    local d, p, now = O.data, st.player, os.clock()
    O.st = st
    if not d or not p or (p.main_job or 0) == 0 then return end
    if O.who ~= st.name then O.who, O.main, O.sub, O.zone, settle = st.name, p.main_job, p.sub_job, st.zone, now + BAG_WAIT; soon(ZONE_WAIT) end
    if O.zone ~= st.zone then O.zone, settle = st.zone, now + BAG_WAIT; O.refused = {}; soon(ZONE_WAIT) end
    if O.main ~= p.main_job or O.sub ~= p.sub_job then                      -- (the server takes every look off)
        if was and now - was.at < 5 then d.on = was.on end                   -- (that was the job change, not you)
        was = nil
        local mine = O.main ~= p.main_job and d.jobs[O.job() or ''] or nil
        O.main, O.sub, O.refused, O.changed = p.main_job, p.sub_job, {}, now
        if mine and O.find(mine) then d.on = O.find(mine).name elseif not d.keep then d.on = '' end
        soon(JOB_WAIT); save()
    end
    local o = O.on()
    if not o then if d.on ~= '' then d.on = ''; save() end return end
    if now < due or not O.quick and now < (O.next or 0) then return end
    if not O.quick then O.next = now + 0.5 end
    local list, word, lost = O.build(o)
    if word == sent then O.quick = nil; return end
    if lost and now < settle then return end                                 -- (its bag may still be on the way)
    if not O.quick and sent and coming ~= word then coming, due = word, now + GEAR_WAIT; return end      -- (gear that changes and changes back is not told)
    O.quick, coming, sent = nil, nil, word
    send(3, list)
end
-- the game's own Style Lock, used by you: ours steps back
function O.packet_out(e)
    if e.id ~= 0x053 or e.injected or not O.data or type(e.data) ~= 'string' then return end
    local mode = e.data:byte(6)
    if mode == 0 and os.clock() - (O.changed or -99) < 5 then soon(JOB_WAIT); return end      -- (the job change's own)
    if (mode == 0 or mode == 3 or mode == 4) and O.data.on ~= '' then was = { on = O.data.on, at = os.clock() }; O.data.on = ''; save() end
end
-- pieces the server would not show
function O.packet_in(e)
    if e.id ~= 0x11C or type(e.data) ~= 'string' or not O.data or O.data.on == '' then return end
    local first
    for n = 0, math.min(16, e.data:byte(5) or 0) - 1 do
        local a, b = e.data:byte(9 + n * 2, 10 + n * 2)
        local id = a and b and a + b * 256 or 0
        if real(id) and not O.refused[id] then O.refused[id] = true; first = first or id end
    end
    if first then local i = L.itemdata(first, true); O.say('The server would not show ' .. (i and i.name or 'a piece') .. ', so your own gear shows there.'); O.now() end
end
function O.events() vana.on('packet_out', O.packet_out); vana.on('packet_in', O.packet_in) end

-- /mist outfit ...
function O.command(rest)
    local what = rest:lower()
    if what == 'off' then O.off(); return 'your real gear shows again.' end
    if what == 'list' then
        local t = {}
        for n, o in ipairs(O.data.list) do local j = O.jobs_of(o); t[n] = o.name .. (#j > 0 and ' (' .. table.concat(j, ', ') .. ')' or '') end
        return #t > 0 and 'outfits: ' .. table.concat(t, ', ') .. '.' or 'no outfits yet. /mist outfits makes them.'
    end
    local name = rest:match('^[Ss][Aa][Vv][Ee]%s*(.*)$')
    if name then
        local o, why = O.new(name)
        if not o then return why end
        O.wear(o)
        return 'what you wear is saved as "' .. o.name .. '".'
    end
    local o = O.find(rest)
    if not o then return 'there is no outfit called "' .. rest .. '". /mist outfit list names them.' end
    O.wear(o)
    return 'you look like "' .. o.name .. '" now.'
end
return O
