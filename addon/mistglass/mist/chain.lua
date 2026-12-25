-- Skillchains on your target: what opened, when the next weapon skill counts, which of yours go on from it and what
-- they make, and what to burst with. Read from the battle's own packets (0x028), so everybody's moves count.
-- The rules are the server's (mist/moves.lua).
local bit = require('bit')
local L, V = require('mist.lib'), require('mist.moves')
local N = { on = {}, rows = {} }                  -- on[monster's id] = what's open on it
local floor = math.floor
N.PROPS = { 'Transfixion', 'Compression', 'Liquefaction', 'Scission', 'Reverberation', 'Detonation', 'Induration', 'Impaction',
    'Gravitation', 'Distortion', 'Fusion', 'Fragmentation', 'Light', 'Darkness', 'Light II', 'Darkness II' }
N.TIER = { 1, 1, 1, 1, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 4, 4 }
local BURST = { { 'light' }, { 'dark' }, { 'fire' }, { 'earth' }, { 'water' }, { 'wind' }, { 'ice' }, { 'thunder' }, { 'earth', 'dark' }, { 'ice', 'water' },
    { 'fire', 'light' }, { 'wind', 'thunder' }, { 'fire', 'wind', 'thunder', 'light' }, { 'ice', 'earth', 'water', 'dark' } }
BURST[15], BURST[16] = BURST[13], BURST[14]
local COLOR = { { 1, 0.97, 0.80 }, { 0.78, 0.60, 0.98 }, { 1, 0.52, 0.38 }, { 0.93, 0.77, 0.45 }, { 0.50, 0.72, 1 }, { 0.52, 0.95, 0.60 }, { 0.62, 0.92, 1 }, { 0.86, 0.66, 1 },
    { 0.84, 0.66, 0.50 }, { 0.52, 0.80, 1 }, { 1, 0.66, 0.40 }, { 0.84, 0.70, 1 }, { 1, 0.97, 0.80 }, { 0.78, 0.60, 0.98 } }
COLOR[15], COLOR[16] = COLOR[13], COLOR[14]
-- the message that comes with a skillchain says which one it was: 288 on when it hurts, 385 on when it heals
local SAID = {}
for i, p in ipairs({ 13, 14, 9, 12, 10, 11, 2, 3, 7, 5, 1, 4, 6, 8 }) do SAID[287 + i], SAID[384 + i] = p, p end
SAID[767], SAID[768], SAID[769], SAID[770] = 15, 16, 15, 16
local LANDED = { [110] = true, [185] = true, [187] = true, [317] = true, [802] = true }      -- the move hit (a miss opens nothing)

-- the server's rule: each open property in its order, against each of the move's in theirs; the first that fits
function N.makes(open, move)
    for _, a in ipairs(open or {}) do
        for _, b in ipairs(move or {}) do
            local r = V.CHAIN[a] and V.CHAIN[a][b]
            if r then return r end
        end
    end
end
local function plain(name) return (name:lower():gsub("['%.]", ''):gsub(' ', '_')) end
local function move(kind, id)                     -- its name and properties
    local G = vana.gamedata
    if kind == 3 then
        local w = G.weapon_skills and G.weapon_skills[id]
        return w and w.name, V.WS[id]
    elseif kind == 13 then                        -- (an avatar's or pet's move goes by its ability number)
        local a = G.abilities and G.abilities[id]
        if a and a.name then return a.name, V.NAME[plain(a.name)] end
    end
    return nil, V.MOB[id]
end

-- a move landed on a monster: said = the skillchain the game named, if any
function N.land(target, name, props, said, now)
    local s = N.on[target]
    if s and now >= s.at + s.open then s = nil end
    if said then
        local links = s and math.min(V.MOST, s.links + 1) or 1
        if said == 13 or said == 14 then          -- (Light on Light, Darkness on Darkness: the last there is)
            local r = s and N.makes(s.props, props)
            if r and r > 14 and r - 2 == said then said = r end
        end
        N.on[target] = { at = now, open = s and math.max(V.WAIT, s.open - V.LESS) or V.OPEN - V.LESS, links = links, made = said, props = { said }, name = name }
    elseif props then
        N.on[target] = { at = now, open = V.OPEN, links = 0, props = props, name = name }
    end
    for id, o in pairs(N.on) do if now > o.at + 30 then N.on[id] = nil end end
end

function N.packet(e)
    if e.id ~= 0x028 then return end
    local d, pos = e.data, 40
    local last = #d * 8
    local function take(n)
        if pos + n > last then error('short') end
        local v, m = 0, 1
        while n > 0 do                            -- (lowest bit first)
            local o = pos % 8
            local c = math.min(n, 8 - o)
            v = v + bit.band(bit.rshift(d:byte(floor(pos / 8) + 1), o), 2 ^ c - 1) * m
            m, pos, n = m * 2 ^ c, pos + c, n - c
        end
        return v
    end
    pcall(function ()
        pos = pos + 32                            -- who
        local targets = take(6); pos = pos + 4
        local kind, id = take(4), take(32)
        pos = pos + 32
        if kind ~= 3 and kind ~= 4 and kind ~= 11 and kind ~= 13 then return end
        id = id % 65536
        for _ = 1, targets do
            local target, hits = take(32), take(4)
            local hit, said = false, nil
            for _ = 1, hits do
                pos = pos + 44
                if LANDED[take(10)] then hit = true end
                pos = pos + 31
                if take(1) == 1 then pos = pos + 27; said = SAID[take(10)] or said end
                if take(1) == 1 then pos = pos + 34 end
            end
            if target >= 0x1000000 and (said or hit) then      -- (a monster: players' numbers are lower)
                local name, props = move(kind, id)
                if kind == 4 then                 -- (a spell only counts when it made one: blue magic, mostly)
                    local sp = vana.gamedata.spells and vana.gamedata.spells[id]
                    name, props = sp and sp.name, nil
                end
                N.land(target, name, props, said, os.clock())
            end
        end
    end)
end

-- your weapon skills that go on from it, the biggest first
local bits_at, mine, mine_bits = 0, {}, nil
local function yours(now)
    if now < bits_at then return mine end
    bits_at = now + 0.5
    local b = vana.game.abilities()
    if b == mine_bits then return mine end
    mine, mine_bits = {}, b
    for id, props in pairs(V.WS) do
        local w = vana.gamedata.weapon_skills and vana.gamedata.weapon_skills[id]
        local c = b and b:byte(floor(id / 8) + 1)
        if w and w.name and c and bit.band(c, bit.lshift(1, id % 8)) ~= 0 then mine[#mine + 1] = { id = id, name = w.name, props = props } end
    end
    return mine
end
function N.options(s, now)
    local list = {}
    for _, w in ipairs(yours(now)) do
        local r = N.makes(s.props, w.props)
        if r then list[#list + 1] = { name = w.name, made = r, id = w.id } end
    end
    table.sort(list, function (a, b)
        if N.TIER[a.made] ~= N.TIER[b.made] then return N.TIER[a.made] > N.TIER[b.made] end
        return a.id > b.id
    end)
    return list
end
function N.forget() N.on, N.rows, bits_at, mine_bits = {}, {}, 0, nil end

N.TOP, N.ROW = 86, 29                             -- heights: the head, and each weapon skill (for the piece's box)
local function example(now)
    return { at = now - 5, open = 9, links = 1, made = 11, props = { 11 }, name = 'Example' },
        { { name = 'Savage Blade', made = 13 }, { name = 'Swift Blade', made = 9 } }
end
local function cut(s, size, room)
    if L.width(s, size) <= room then return s end
    while #s > 3 and L.width(s .. '..', size) > room do s = s:sub(1, -2) end
    return s:gsub(' $', '') .. '..'
end
function N.draw(dl, x, y, k, st, o, w, h, editing)
    local now, s, list = os.clock(), nil, nil
    if st.zone ~= N.zone then N.zone = st.zone; N.on = {} end
    local id = st.target and st.target.active and st.entity and (st.entity.hpp or 1) > 0 and (st.target.id or st.entity.id)
    s = id and N.on[id]
    if s and now >= s.at + s.open then s = nil end
    N.shown, N.rows = s, {}
    if s then list = N.options(s, now) elseif editing then s, list = example(now) else return end
    N.rows = list
    local n = math.min(#list, o.rows)
    local gone, left = now - s.at, s.at + s.open - now
    local wait, more = V.WAIT - gone, V.CHAIN[s.made or s.props[1]] ~= nil
    local tall = N.TOP * k + n * N.ROW * k
    local a = math.min(1, left / 0.5)             -- (it fades as it closes)
    L.image(dl, 'glass/shade', x - 26 * k, y - 14 * k, w + 52 * k, tall + 28 * k, 0.88 * a)
    -- what's open, and the time
    local big, small = 28 * k, 22 * k
    local word, col
    if not more then word, col = o.burst and s.made and 'Burst' or 'Done', L.GOLD
    elseif wait > 0 then word, col = 'Wait', L.SOFT else word, col = 'Go!', L.GOLD end
    local num = ('%.1f'):format(more and wait > 0 and wait or left)
    L.text(dl, num, x + w, y, big, left < 2 and L.RED or col, 1, true, a)
    local tw = L.width('00.0', big, true)
    L.text(dl, word, x + w - tw - 8 * k, y, big, col, 1, true, a)
    local room = w - tw - 8 * k - L.width('Burst', big, true) - 14 * k
    if s.made then
        L.text(dl, N.PROPS[s.made], x, y, big, COLOR[s.made], 0, true, a)
    else
        L.text(dl, cut(s.name or 'Opened', big, room), x, y, big, L.WHITE, 0, false, a)
    end
    -- the time as a bar: dim until a weapon skill counts, then bright
    local bx, by, bh = x, y + 35 * k, math.max(3, 6 * k)
    dl:AddRectFilled({ bx, by }, { bx + w, by + bh }, L.rgba(0.01, 0.05, 0.12, 0.88 * a), 0)
    if more and wait > 0 then L.part(dl, 'glass/gauge_fill', bx, by, w, bh, left / s.open, 0.55 * a, 0.62, 0.72, 0.85)
    else L.part(dl, 'glass/gauge_fill', bx, by, w, bh, left / s.open, a, 1, 0.86, 0.45) end
    if more then                                  -- (where the wait ends)
        local mx = bx + w * (s.open - V.WAIT) / s.open
        dl:AddRectFilled({ mx - 1 * k, by - 2 * k }, { mx + 1 * k, by + bh + 2 * k }, L.rgba(1, 1, 1, 0.75 * a), 0)
    end
    -- its properties, or what to burst with
    local ry = y + 48 * k
    if s.made then
        if o.burst then
            local tx = x + L.text(dl, 'Burst', x, ry + 1 * k, small, L.SOFT, 0, false, a) + 8 * k
            for _, el in ipairs(BURST[s.made]) do L.image(dl, 'status/' .. el, tx, ry, 29 * k, 29 * k, a); tx = tx + 34 * k end
        end
        L.text(dl, 'Level ' .. N.TIER[s.made] .. (s.links > 1 and ('  x' .. s.links) or ''), x + w, ry + 1 * k, small, L.SOFT, 1, false, a)
    else
        local tx = x
        for _, p in ipairs(s.props) do tx = tx + L.text(dl, N.PROPS[p], tx, ry + 1 * k, small, COLOR[p], 0, false, a) + 14 * k end
    end
    -- yours
    local me = st.party and st.party.members[1]
    local ready = editing or (me and me.tp or 0) >= 1000
    for i = 1, n do
        local r, yy = list[i], y + N.TOP * k + (i - 1) * N.ROW * k
        local size = 24 * k
        local lv = 'Lv' .. N.TIER[r.made]
        L.text(dl, lv, x + w, yy + 2 * k, 21 * k, L.SOFT, 1, false, a)
        local rx = x + w - L.width('Lv4', 21 * k) - 10 * k
        local rw = L.text(dl, N.PROPS[r.made], rx, yy, size, COLOR[r.made], 1, false, a)
        L.text(dl, cut(r.name, size, rx - rw - x - 12 * k), x, yy, size, ready and L.WHITE or L.GREY, 0, false, a)
    end
end
return N
