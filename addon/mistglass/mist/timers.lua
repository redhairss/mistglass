-- Boss timers: a bar for everything a boss of the Boss Rush or Dungeons mod does that has a clock, and what it does next at which part of
-- its health (dungeons only: Boss Rush doesn't say). Both mods tell all of it in their own chat lines; nothing is asked of the server.
local L, PLAN = require('mist.lib'), require('mist.bossplan')
local T = { bars = {}, fight = nil, plan = nil, tier = 1 }
T.ROW, T.TOP = 40, 40
local RED, GOLD, GREEN = { 1, 0.36, 0.28 }, { 1, 0.76, 0.32 }, { 0.42, 0.90, 0.52 }
-- the line, the bar's name, its words, colour, seconds when the line tells none (false: until the boss falls), the trick it is in the plan
local STARTS = {
    { ' winds up for something big!', 'charge', 'Stun it', RED, 8, 'charge' }, { ' begins to pray!', 'prayer', 'Stop the prayer', RED, 9, 'prayer' },
    { ' begins to raise ', 'raise', 'Stop the Raise', RED, 8 }, { ' slips past your tank', 'thief', 'Stun the thief', RED, 8 }, { ' turns on ', 'protect', 'Protect them', RED, 8 },
    { ' is guarded!', 'shell', 'Guard: use magic', GOLD, 15, 'shell' }, { ' is warded!', 'ward', 'Ward: use weapons', GOLD, 15, 'ward' },
    { ' attacks in a flurry', 'flurry', 'Flurry: heal the tank', GOLD, 12, 'flurry' }, { ' calls for help!', 'helpers', 'Helpers leave', GOLD, 45, 'helpers' },
    { 'The guard cracks!', 'crack', 'Weapons hit harder', GREEN, 12 }, { ' is worn out', 'tired', 'It is tired: attack', GREEN, 12 },
    { ' goes berserk!', 'rage', 'Berserk until it falls', RED, false, 'rage' } }
local ENDS = { { 'The wind-up is broken', 'charge' }, { ' lets loose!', 'charge' }, { 'The prayer is broken', 'prayer' }, { ' finishes the prayer', 'prayer' }, { 'The Raise is broken', 'raise' },
    { 'You broke it off', 'protect' }, { 'The guard cracks!', 'shell' }, { 'The ward fades', 'ward' }, { ' is worn out', 'flurry' } }
local NEXT = { charge = 'winds up', prayer = 'prays', shell = 'guards itself', ward = 'wards itself', flurry = 'flurry', helpers = 'calls helpers', rage = 'goes berserk' }

function T.clear() T.bars, T.fight, T.plan, T.mob = {}, nil, nil, nil end
function T.boss(name)                              -- a fight with this one begins (or begins again)
    T.clear(); T.fight = name
    local p = PLAN[name] and PLAN[name][T.tier]
    if p then T.plan = {}; for i, t in ipairs(p) do T.plan[i] = t end end
end
function T.place(line)                             -- "Welcome to The Fangpit (Heroic)."
    T.clear(); T.tier = line:find('(Mythic)', 1, true) and 3 or line:find('(Heroic)', 1, true) and 2 or 1
end
local function drop(id) for i = #T.bars, 1, -1 do if T.bars[i].id == id then table.remove(T.bars, i) end end end
function T.line(s)
    if not T.fight then return end
    for _, e in ipairs(ENDS) do if s:find(e[1], 1, true) then drop(e[2]) end end
    for _, r in ipairs(STARTS) do
        if s:find(r[1], 1, true) then
            local sec = r[5] and (tonumber(s:match('(%d+) seconds')) or r[5])
            drop(r[2]); local now = os.clock()
            T.bars[#T.bars + 1] = { id = r[2], text = r[3], tone = r[4], at = now, sec = sec, ends = sec and now + sec }
            for i, t in ipairs(T.plan or {}) do if t[1] == r[6] then table.remove(T.plan, i); break end end
            return
        end
    end
end
local function health()                            -- the boss's health, while it can be seen
    if not T.fight then return end
    local e = T.mob and vana.game.entity(T.mob)
    if not e or e.name ~= T.fight then
        T.mob, e = nil, nil
        if os.clock() < (T.look or 0) then return end
        T.look = os.clock() + 1
        for i = 0, vana.game.entity_count() - 1 do local x = vana.game.entity(i); if x and x.name == T.fight and (x.hpp or 0) > 0 then T.mob, e = i, x; break end end
    end
    return e and e.hpp
end
local function example(now)
    return { { text = 'Stun it', tone = RED, sec = 8, ends = now + 5 }, { text = 'Guard: use magic', tone = GOLD, sec = 15, ends = now + 11 }, { text = 'Helpers leave', tone = GOLD, sec = 45, ends = now + 32 } }, { 'prayer', 40 }, 47
end
function T.rows(o, editing)                        -- the bars, soonest first; what comes next; the health now
    local now = os.clock()
    for i = #T.bars, 1, -1 do local b = T.bars[i]; if b.ends and now >= b.ends then table.remove(T.bars, i) end end
    if editing and not T.fight then return example(now) end
    local rows = {}; for i, b in ipairs(T.bars) do rows[i] = b end
    table.sort(rows, function (a, b) local x, y = a.ends or math.huge, b.ends or math.huge; if x ~= y then return x < y end return a.id < b.id end)
    local nxt = o.next and T.plan and T.plan[1]
    return rows, nxt, nxt and health()
end
function T.draw(dl, x, y, k, st, o, w, h, editing)
    local rows, nxt, hp = T.rows(o, editing)
    local n = math.min(#rows, o.rows)
    if n == 0 and not nxt then return end
    local now, row, top = os.clock(), T.ROW * k, nxt and T.TOP * k or 0
    L.image(dl, 'glass/shade', x - 22 * k, y - 12 * k, w + 44 * k, top + n * row + 24 * k, 0.85)
    if nxt then
        local near = hp and hp - nxt[2] <= 6
        local s = hp and ('at %d%%  (now %d%%)'):format(nxt[2], hp) or ('at %d%%'):format(nxt[2])
        local sw = L.width(s, 20 * k)
        L.text(dl, s, x + w, y + 5 * k, 20 * k, near and GOLD or L.SOFT, 1)
        L.text(dl, L.cut('Next: ' .. (NEXT[nxt[1]] or nxt[1]), 23 * k, w - sw - 12 * k), x, y + 3 * k, 23 * k, near and GOLD or L.WHITE, 0, true)
    end
    for i = 1, n do
        local b, ry, bh = rows[i], y + top + (i - 1) * row, row - 6 * k
        local left = b.ends and b.ends - now
        local part, c = left and math.max(0, math.min(1, left / b.sec)) or 1, b.tone
        local hot = c == RED and 0.62 + 0.18 * math.sin(now * 8) or 0.62
        dl:AddRectFilled({ x, ry }, { x + w, ry + bh }, L.rgba(0.01, 0.05, 0.12, 0.72), 0)
        L.part(dl, 'glass/gauge_fill', x, ry, w, bh, part, hot, c[1], c[2], c[3])
        local tw = 0
        if left then local s = ('%d'):format(math.max(1, math.ceil(left))); tw = L.width(s, 25 * k, true) + 12 * k; L.text(dl, s, x + w - 8 * k, ry + 4 * k, 25 * k, L.WHITE, 1, true) end
        L.text(dl, L.cut(b.text, 23 * k, w - tw - 16 * k), x + 8 * k, ry + 5 * k, 23 * k, L.WHITE, 0, true)
    end
end
return T
