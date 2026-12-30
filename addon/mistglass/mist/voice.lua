-- The narrator: calls out what a boss does and what to do about it. Every voice is one file, voice/<who>.wav, and voicemap.lua says where
-- each line is in it. It plays on Windows' own player under a name of its own, so the radio goes on. What matters more goes first:
-- a line in a hurry cuts off anything less, a notice cuts off a move's name, and what may not cut in waits a moment for its turn.
local RD, AT = require('mist.radio'), require('mist.voicemap')
local V = { data = nil }
V.WHO = { { 'moogle', 'Moogle' }, { 'taru', 'Tarutaru' }, { 'galka', 'Galka' }, { 'mithra', 'Mithra' }, { 'elvaan', 'Elvaan' },
    { 'goblin', 'Goblin' }, { 'shadow', 'Dark lord' }, { 'announcer', 'Announcer' }, { 'grump', 'Grumpy moogle' }, { 'lady', 'Calm lady' } }
V.MOVE, V.NOTE, V.NOW = 1, 2, 3            -- how pressing
V.SAMPLE = { 'stun', 'm_bombtoss', 'hit', 'helpers', 'crack', 'win' }
local AGAIN, PATIENCE = 3, 2.5             -- seconds before the same words again; the longest a line waits for its turn
local open, now_on, next_up, reel, said, unknown = nil, nil, nil, {}, {}, {}

local function shut() if open then RD.mci('close mistvoice') end open, now_on = nil, nil end
local function ready(who)
    if open == who then return true end
    if V.bad == who then return false end
    shut()
    local path = addon.path:gsub('/', '\\'):gsub('\\+$', '') .. '\\voice\\' .. who .. '.wav'
    if not AT[who] or not RD.mci('open "' .. path .. '" type mpegvideo alias mistvoice') then
        V.bad = who; vana.log('mistglass voice: ' .. who .. ' could not be opened: ' .. path); return false
    end
    open, V.bad = who, nil
    RD.mci('set mistvoice time format milliseconds')
    vana.log('mistglass voice: ' .. who .. ' is ready')
    return true
end
local function play(id, level)
    local o = V.data
    if not ready(o.who) then return false end
    local at = AT[o.who][id]
    if not at then return false end
    RD.mci('setaudio mistvoice volume to ' .. math.floor(o.volume * 1000 + 0.5))
    if not RD.mci('play mistvoice from ' .. at[1]) then now_on = nil; return false end
    now_on = { level = level, ends = os.clock() + (at[2] - at[1]) / 1000 + 0.1 }
    return true
end
function V.say(id, level)
    local o, now = V.data, os.clock()
    if not o or not o.on or #reel > 0 or not id then return false end
    if level == V.MOVE and o.talk == 'warnings' then return false end
    if said[id] and now - said[id] < AGAIN then return false end
    said[id] = now
    if now_on and now < now_on.ends and level <= now_on.level and level > V.MOVE then
        if not next_up or level >= next_up.level then next_up = { id = id, level = level, till = now + PATIENCE } end
        return true
    end
    if now_on and now < now_on.ends and level < now_on.level then return false end
    return play(id, level)
end
function V.move(name)                        -- a boss readies this
    local id = 'm_' .. name:lower():gsub('[^%w]', '')
    if AT.moogle[id] then return V.say(id, V.MOVE) end
    if not unknown[id] then unknown[id] = true; vana.log('mistglass voice: no line yet for ' .. name) end
    return false
end
local function show(list)
    reel, next_up = {}, nil
    for i, id in ipairs(list) do reel[i] = id end
    if now_on then now_on.ends = 0 end                   -- (the next tick stops it)
end
function V.test() show(V.SAMPLE) end         -- a few lines one after the other, also while it's off
function V.pick(who)
    for i, w in ipairs(V.WHO) do
        if who == w[1] or who == w[2]:lower() or tonumber(who) == i then V.data.who, V.bad = w[1], nil; show({ 'stun' }); return w[2] end
    end
end
function V.tick(data)
    V.data = data
    if not AT[data.who] then data.who = 'moogle' end     -- (0.35.0's first test had other names)
    local now = os.clock()
    local free = not now_on or now >= now_on.ends
    if now_on and free and not now_on.done then now_on.done = true; RD.mci('stop mistvoice') end   -- (told where to stop, Wine's player runs on into the next line)
    if reel[1] then
        if free then play(table.remove(reel, 1), V.NOW); if now_on then now_on.ends = now_on.ends + 0.3 end end
    elseif next_up then
        if now > next_up.till then next_up = nil elseif free and data.on then local n = next_up; next_up = nil; play(n.id, n.level) end
    elseif data.on then ready(data.who)
    elseif open and free then shut() end
end
function V.close() shut(); next_up, reel, said, V.bad = nil, {}, {}, nil end
return V
