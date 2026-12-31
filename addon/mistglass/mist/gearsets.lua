-- Gear sets: what you wear, saved under a name, for each job. Putting one on sends the packet the game's own equipment sets
-- send (0x051, everything at once); what is still wrong a moment later is sent piece by piece (0x050), as the Equipment
-- window does, and what the server still refuses is named. Drawing is in gearpage.lua.
-- A set's slot is { id, extra }, { id = 0 } for nothing there, or absent: whatever you wear there stays.
local L, G = require('mist.lib'), require('mist.locks')
local bit = require('bit')
local T = { data = nil, st = nil, note = nil }
T.SLOTS = { { 'main', 0, 'Main' }, { 'sub', 1, 'Sub' }, { 'range', 2, 'Range' }, { 'ammo', 3, 'Ammo' }, { 'head', 4, 'Head' }, { 'neck', 9, 'Neck' }, { 'ear1', 11, 'Left ear' }, { 'ear2', 12, 'Right ear' },
    { 'body', 5, 'Body' }, { 'hands', 6, 'Hands' }, { 'ring1', 13, 'Left ring' }, { 'ring2', 14, 'Right ring' }, { 'back', 15, 'Back' }, { 'waist', 10, 'Waist' }, { 'legs', 7, 'Legs' }, { 'feet', 8, 'Feet' } }
local ORDER = { 0, 1, 2, 3, 5, 4, 7, 6, 8, 9, 10, 11, 12, 13, 14, 15 }      -- (a body can take the head's place and legs the feet's: they go first)
local BAGS = { 0, 8, 10, 11, 12, 13, 14, 15, 16 }                           -- (gear is worn from these)
local KEY = {}
for _, s in ipairs(T.SLOTS) do KEY[s[2]] = s[1] end
local MOST, LONG, CHECK, JOB_WAIT = 20, 24, 1.2, 3
T.MOST, T.LONG = MOST, LONG
function T.say(t) T.note = { text = t, at = os.clock() } end

-- what you have ----------------------------------------------------------------------------------------------------------
local function real(id) return id and id > 0 and id < 65535 end
local function hex(s)                                       -- an item's own data (augments, charges), as letters the settings can keep
    if type(s) ~= 'string' then return nil end
    s = s:gsub('%z+$', '')
    return s ~= '' and (s:gsub('.', function (c) return ('%02x'):format(c:byte()) end)) or nil
end
T.hex = hex
function T.bytes(h) return type(h) == 'string' and h:gsub('%x%x', function (c) return string.char(tonumber(c, 16)) end) .. ('\0'):rep(28 - #h / 2) or nil end      -- (and back)
function T.worn(slot)
    local eq = vana.game.equipment()
    local at = eq and eq[slot]
    if not at or (at.index or 0) == 0 then return nil end
    local bag = vana.game.container(at.container)
    local e = bag and bag[at.index]
    return e and real(e.id) and { id = e.id, index = at.index, bag = at.container, extra = hex(e.extra) } or nil
end
local function carried()
    local t = {}
    for _, b in ipairs(BAGS) do
        local bag = vana.game.container(b)
        for n = 1, bag and (bag.capacity or 1) - 1 or 0 do
            local e = bag[n]
            if e and real(e.id) then t[e.id] = t[e.id] or {}; table.insert(t[e.id], { id = e.id, index = n, bag = b, extra = hex(e.extra) }) end
        end
    end
    return t
end
local have, have_at = {}, -99
function T.has(id) if os.clock() - have_at > 1 then have, have_at = carried(), os.clock() end return have[id] ~= nil end

-- the sets ---------------------------------------------------------------------------------------------------------------
function T.job() local p = T.st and T.st.player; local j = p and vana.gamedata.jobs[p.main_job or 0]; return j and j.short or nil end
local NONE = { list = {}, auto = '' }
function T.mine(make)                                       -- the sets of the job you're on
    local j = T.job()
    if not j or not T.data then return NONE end
    if make and not T.data.jobs[j] then T.data.jobs[j] = { list = {}, auto = '' } end
    return T.data.jobs[j] or NONE
end
function T.find(name)
    name = (name or ''):lower()
    for n, o in ipairs(T.mine().list) do if o.name:lower() == name then return o, n end end
end
local function save() if T.save then T.save() end end
local function clean(s) return ((s or ''):gsub('[%z\1-\31\127-\255"]', ''):gsub('%s+', ' '):gsub('^ ', ''):sub(1, LONG):gsub(' $', '')) end
local function free_name(base) local n = 1; while T.find(base .. ' ' .. n) do n = n + 1 end return base .. ' ' .. n end
local WORDS = { list = true, save = true }
local function unused(name, but)
    name = clean(name)
    if name == '' then return nil, 'Type a name first.' end
    if WORDS[name:lower():match('^%S+')] then return nil, '"' .. name .. '" starts with a command, so it can\'t be a name.' end
    local o = T.find(name)
    if o and o ~= but then return nil, 'There already is a set called "' .. o.name .. '".' end
    return name
end
local function wearing()
    local p = {}
    for _, s in ipairs(T.SLOTS) do local e = T.worn(s[2]); p[s[1]] = e and { id = e.id, extra = e.extra } or { id = 0 } end
    return p
end
local function add(name, pieces)
    local m = T.mine(true)
    if m == NONE then return nil, 'Gear sets need you in the world.' end
    if #m.list >= MOST then return nil, 'That is the most sets there is room for on one job.' end
    local o = { name = name, pieces = pieces }
    m.list[#m.list + 1] = o
    save()
    return o
end
function T.new(name)                                        -- from what you wear now
    local why
    if name and name ~= '' then name, why = unused(name) else name = free_name('Set') end
    if not name then return nil, why end
    return add(name, wearing())
end
function T.update(o) o.pieces = wearing(); save() end
function T.copy(o)
    local p = {}
    for k, v in pairs(o.pieces) do p[k] = { id = v.id, extra = v.extra } end
    return add(free_name((o.name:sub(1, LONG - 3):gsub(' $', ''))), p)
end
function T.adopt(s)                                         -- somebody else's, from a share code: for the job it was made on
    if not T.data then return nil, 'Gear sets need you in the world.' end
    local m = T.data.jobs[s.job] or { list = {}, auto = '' }
    if #m.list >= MOST then return nil, 'That is the most sets there is room for on one job.' end
    local function taken(n) for _, o in ipairs(m.list) do if o.name:lower() == n:lower() then return true end end end
    local base = clean(s.name)
    if base == '' or WORDS[base:lower():match('^%S+')] then base = 'Shared' end
    local name, n = base, 2
    while taken(name) do name = base:sub(1, LONG - 3):gsub(' $', '') .. ' ' .. n; n = n + 1 end
    T.data.jobs[s.job] = m
    m.list[#m.list + 1] = { name = name, pieces = s.pieces }
    save()
    return name
end
function T.rename(o, name)
    local good, why = unused(name, o)
    if not good then return nil, why end
    local m = T.mine()
    if m.auto == o.name then m.auto = good end
    o.name = good
    save()
    return good
end
function T.drop(o)
    local m, _, n = T.mine(), T.find(o.name)
    if not n then return end
    if m.auto == o.name then m.auto = '' end
    table.remove(m.list, n)
    save()
end
function T.for_job(o, on) local m = T.mine(); if m ~= NONE then m.auto = on and o.name or ''; save() end end
function T.is_on(o)
    for _, s in ipairs(T.SLOTS) do
        local p = o.pieces[s[1]]
        if p then local e = T.worn(s[2]); if (e and e.id or 0) ~= p.id then return false end end
    end
    return true
end
function T.put(o, key, piece)                               -- a piece for a slot of it; one you wear changes on you too
    local on = T.is_on(o)
    if piece.own then o.pieces[key] = nil else o.pieces[key] = { id = piece.id, extra = hex(piece.extra) } end
    save()
    if on then T.wear(o) end
end

-- putting one on ---------------------------------------------------------------------------------------------------------
-- where each piece is: the very one that was saved if it's there, or another of its kind (a ring that was used isn't quite
-- the same any more). No piece is taken for two slots. want[slot] = where, or false for nothing there
function T.resolve(o)
    local p, all, want, used, bad = T.st.player, carried(), {}, {}, {}
    local todo = {}
    for _, s in ipairs(T.SLOTS) do
        local e, slot = o.pieces[s[1]], s[2]
        if e and e.id == 0 then want[slot] = false
        elseif e then
            local i = L.itemdata(e.id)
            if not all[e.id] then bad[#bad + 1] = { id = e.id, why = 'gone' }
            elseif i and ((i.level or 0) > (p.main_job_level or 0) or bit.band(i.jobs or 0, bit.lshift(1, p.main_job)) == 0) then bad[#bad + 1] = { id = e.id, why = 'level' }
            else todo[#todo + 1] = { slot = slot, e = e, on = T.worn(slot) } end
        end
    end
    for pass = 1, 4 do                                      -- the same one and worn there; the same one; its kind and worn there; its kind
        for _, t in ipairs(todo) do
            if not want[t.slot] then
                for _, c in ipairs(all[t.e.id]) do
                    local at = c.bag * 1000 + c.index
                    if not used[at] and (pass > 2 or c.extra == t.e.extra) and (pass % 2 == 0 or t.on and t.on.bag == c.bag and t.on.index == c.index) then want[t.slot] = c; used[at] = true; break end
                end
            end
        end
    end
    for _, t in ipairs(todo) do if not want[t.slot] then bad[#bad + 1] = { id = t.e.id, why = 'gone' } end end
    return want, bad
end
local function whole(list)                                  -- everything at once
    if #list == 0 then return end
    local t = { '\0\0\0\0', string.char(#list, 0, 0, 0) }
    for n = 1, 16 do local e = list[n]; t[#t + 1] = e and string.char(e[2] and e[2].index or 0, e[1], e[2] and e[2].bag or 0, 0) or '\0\0\0\0' end
    vana.packets.inject(false, 0x051, table.concat(t))
end
local function single(list) for _, e in ipairs(list) do vana.packets.inject(false, 0x050, '\0\0\0\0' .. string.char(e[2] and e[2].index or 0, e[1], e[2] and e[2].bag or 0, 0)) end end
local told = {}                                             -- what was just sent: the game may not show it yet
local function wrong(want, slot)
    local w, e = want[slot], T.worn(slot)
    if w == nil then return false end
    if w == false then return e ~= nil end
    return not e or e.index ~= w.index or e.bag ~= w.bag
end
local function apply(want, send, fresh)
    local now, off, on, change, first = os.clock(), {}, {}, {}, {}
    for _, slot in ipairs(ORDER) do if want[slot] ~= nil and (wrong(want, slot) or fresh and now - (told[slot] or -9) < CHECK) then change[slot] = true end end
    if change[0] and want[1] then change[1] = true end       -- (another main weapon can take the other hand's down, and a bow the arrows)
    if change[2] and want[3] then change[3] = true end
    for _, slot in ipairs(ORDER) do
        if change[slot] then
            if want[slot] == false then first[slot] = true
            else                                            -- (a piece has to leave its other slot first: rings that change places)
                on[#on + 1] = { slot, want[slot] }
                for other = 0, 15 do local e = other ~= slot and T.worn(other); if e and e.index == want[slot].index and e.bag == want[slot].bag then first[other] = true; if other == 0 and want[1] and not change[1] then on[#on + 1] = { 1, want[1] } end end end
            end
            told[slot] = now
        end
    end
    for _, slot in ipairs(ORDER) do if first[slot] then off[#off + 1] = { slot } end end
    send(off); send(on)
    return #off + #on > 0
end
local function names(list, why)
    local t, n = {}, 0
    for _, b in ipairs(list) do if b.why == why then n = n + 1; if n <= 3 then local i = L.itemdata(b.id); t[n] = i and i.name or 'a piece' end end end
    return n > 0 and table.concat(t, ', ') .. (n > 3 and (' and %d more'):format(n - 3) or '') or nil
end
local task, due, locks = nil, nil, nil
-- nil when all is well, or what did not go
function T.wear(o)
    local st = T.st
    if not st or not st.player or (st.player.main_job or 0) == 0 then return 'Gear sets need you in the world.' end
    if st.event == true then T.say('You can\'t change gear right now.'); return T.note.text end
    due = nil
    local want, bad = T.resolve(o)
    apply(want, whole, true)
    task = { want = want, at = os.clock() + CHECK, try = 1, name = o.name }
    if G.shown() and T.data.lock then locks = { o = o, at = os.clock() + CHECK * 2 + 0.2 } end
    local gone, level = names(bad, 'gone'), names(bad, 'level')
    local t = (gone and 'Not with you: ' .. gone .. '.' or '') .. (gone and level and ' ' or '') .. (level and 'You can\'t wear this now: ' .. level .. '.' or '')
    T.note = nil
    if t ~= '' then T.say(t); return t end
end
-- auto-gear picks for every slot again: its locks come off
function T.auto()
    task, due, locks = nil, nil, { off = true, at = os.clock() }
    T.say('Auto-gear picks for you again.')
end
local function lock_step(now)
    if not G.shown() then locks = nil; return end
    if now < locks.at then return end
    locks.at = now + 0.3                                    -- (one line at a time: the server counts how fast you talk)
    for _, slot in ipairs(ORDER) do
        if locks.off then if G.locked(slot) then G.toggle(slot); return end
        elseif locks.o.pieces[KEY[slot]] and not G.locked(slot) then G.toggle(slot); return end
    end
    if locks.off then pcall(vana.chat.run, '/say !autogear now', nil, true) else G.ask() end      -- (asking also tells it what the locked slots hold now)
    locks = nil
end
function T.tick(st)
    local p, now = st.player, os.clock()
    T.st = st
    if not T.data or not p or (p.main_job or 0) == 0 then return end
    if T.who ~= st.name then T.who, T.main = st.name, p.main_job; task, due, locks, told = nil, nil, nil, {} end
    if T.main ~= p.main_job then
        T.main, task, locks, told = p.main_job, nil, nil, {}
        due = T.find(T.mine().auto) and now + JOB_WAIT or nil
    end
    if due and now >= due then local o = T.find(T.mine().auto); due = nil; if o then local why = T.wear(o); if why and T.tell then T.tell(why) end end end
    if task and now >= task.at then
        local left = {}
        for _, slot in ipairs(ORDER) do if wrong(task.want, slot) then left[#left + 1] = slot end end
        if #left == 0 then task = nil
        elseif task.try == 1 then task.try, task.at = 2, now + CHECK; apply(task.want, single)
        else
            local t = {}
            for _, slot in ipairs(left) do local w = task.want[slot]; local i = w and L.itemdata(w.id); t[#t + 1] = { id = w and w.id or 0, why = 'no' }; if not i then t[#t].id = -1 end end
            T.say('The server would not change: ' .. names(t, 'no') .. '.')
            if T.tell then T.tell(T.note.text) end
            task = nil
        end
    end
    if locks and not task then G.tick(); lock_step(now) end
end

-- /mist set ...
local warned = {}
function T.command(rest)                                    -- what to say, or nil: a set that goes on whole says nothing (macros)
    if rest:lower() == 'list' then
        local t, m = {}, T.mine()
        for n, o in ipairs(m.list) do t[n] = o.name .. (m.auto == o.name and ' (goes on by itself)' or '') end
        return #t > 0 and 'gear sets for ' .. T.job() .. ': ' .. table.concat(t, ', ') .. '.' or 'no gear sets for this job yet. /mist sets makes them.'
    end
    local name = rest:match('^[Ss][Aa][Vv][Ee]%s+(.+)$') or rest:lower() == 'save' and ''
    if name then
        local o = T.find(clean(name))
        if o then T.update(o); return '"' .. o.name .. '" is what you wear now.' end
        local made, why = T.new(name)
        return made and 'what you wear is saved as "' .. made.name .. '" for ' .. T.job() .. '.' or why
    end
    local o = T.find(clean(rest))
    if not o then return 'there is no gear set called "' .. rest .. '" for ' .. (T.job() or 'this job') .. '. /mist set list names them.' end
    local why = T.wear(o)
    if why and warned[o] == why then return nil end          -- (said once, not at every press of a macro)
    warned[o] = why
    return why
end
return T
