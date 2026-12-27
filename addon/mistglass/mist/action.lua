-- The battle's own packet (0x028), read once for every piece that wants it: who did what to whom, and what came of it.
local bit = require('bit')
local A = {}
local floor = math.floor

-- { actor, kind, id, targets = { { id, { n, msg, extra = { n, msg }, back = { n, msg } }, ... } } }; nil when it is cut short
function A.read(d)
    local pos, last = 40, #d * 8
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
    local ok, act = pcall(function ()
        local a = { actor = take(32), targets = {} }
        local targets = take(6); pos = pos + 4
        a.kind, a.id = take(4), take(32)
        pos = pos + 32
        for i = 1, targets do
            local t = { id = take(32) }
            for j = 1, take(4) do
                pos = pos + 27
                local r = { n = take(17), msg = take(10) }
                pos = pos + 31
                if take(1) == 1 then pos = pos + 10; r.extra = { n = take(17), msg = take(10) } end       -- (an additional effect, or a skillchain)
                if take(1) == 1 then pos = pos + 10; r.back = { n = take(14), msg = take(10) } end         -- (spikes, or a counter)
                t[j] = r
            end
            a.targets[i] = t
        end
        return a
    end)
    return ok and act or nil
end

-- which messages mean "that many points of damage"
local function set(...) local t = {}; for _, n in ipairs({ ... }) do t[n] = true end return t end
A.HURT = set(1, 2, 67, 77, 110, 157, 185, 187, 227, 252, 264, 265, 274, 281, 317, 352, 353, 379, 522, 576, 577, 648, 650, 747, 748, 802, 803)
A.CRIT = set(67, 353)
A.MISS = set(15, 32, 63, 354)                     -- (swings and shots that hit nothing; a shadow taking it is no miss)
A.EXTRA = set(161, 163, 229, 767, 768)
for i = 288, 302 do A.EXTRA[i] = true end         -- (skillchains that hurt)
A.BACK = set(33, 44, 132, 536)                    -- (counters, spikes and retaliation)

-- pieces ask to hear each one: fn(action)
local ears = {}
A.ears = ears
function A.hear(fn) ears[#ears + 1] = fn end
function A.packet(e)
    if e.id ~= 0x028 then return end
    local a = A.read(e.data)
    if not a then return end
    for _, fn in ipairs(ears) do pcall(fn, a) end
end

-- who counts as ours: everybody in the party and alliance, and their pets. ours[id] = { id, name, slot }
A.ours, A.people = {}, {}
function A.look(st)
    local ours, people = {}, {}
    for i = 1, 18 do
        local m = st.party and st.party.members[i]
        if m and m.active and (m.id or 0) ~= 0 then
            local who = { id = m.id, name = m.name, slot = i }
            ours[m.id], people[#people + 1] = who, who
            local e = (m.target_index or 0) ~= 0 and vana.game.entity(m.target_index)
            local pet = e and (e.pet_index or 0) ~= 0 and vana.game.entity(e.pet_index)
            if pet and (pet.id or 0) ~= 0 and not ours[pet.id] then ours[pet.id] = { id = m.id, name = m.name, slot = i, pet = pet.name or 'Pet' } end
        end
    end
    A.ours, A.people = ours, people
end
return A
