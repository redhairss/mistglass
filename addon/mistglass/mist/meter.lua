-- Damage: what everybody in your party has done in this fight, and how much that is a second. Read from the battle's own
-- packets, so squad mates, Trusts and pets count (a pet's goes to its owner; a skillchain's to whoever closed it).
-- Damage over time (Poison, Dia, Bio, helixes) is never told to the game, so it can't be counted.
local L, A = require('mist.lib'), require('mist.action')
local M = { rows = {} }
M.GAP = 15                                        -- seconds without a blow: that fight is over
M.TOP, M.ROW = 44, 34                             -- heights: the head, and each row (for the piece's box)
local fight
function M.reset() fight = nil; M.rows = {} end
M.each = true                                     -- start over with each fight (the setting; kept here for the packets)

local function person(who)
    local p = fight.by[who.id]
    if not p then p = { id = who.id, name = who.name, dmg = 0, hits = 0, misses = 0, crits = 0, best = 0 }; fight.by[who.id] = p end
    p.name = who.name or p.name
    return p
end
local function start(now)
    if fight and M.each and now - fight.last > M.GAP then fight = nil end
    fight = fight or { by = {}, time = 0, last = now, total = 0 }
end
local function hurt(who, n, now)
    if n <= 0 then return end
    if M.on_hurt then M.on_hurt(who, n) end
    start(now)
    local gap = now - fight.last
    if gap <= M.GAP then fight.time = fight.time + gap end       -- (walking to the next one isn't fighting)
    fight.last = now
    local p = person(who)
    p.dmg, fight.total, p.best = p.dmg + n, fight.total + n, math.max(p.best, n)
end
function M.action(a)
    local now, who = os.clock(), A.ours[a.actor]
    local swing = a.kind == 1 or a.kind == 2
    for _, t in ipairs(a.targets) do
        local foe = t.id >= 0x1000000 and not A.ours[t.id]
        for _, r in ipairs(t) do
            if who and foe then
                if A.HURT[r.msg] then
                    hurt(who, r.n, now)
                    if swing and not who.pet and fight then local p = person(who); p.hits = p.hits + 1; if A.CRIT[r.msg] then p.crits = p.crits + 1 end end
                elseif swing and not who.pet and A.MISS[r.msg] then start(now); local p = person(who); p.misses = p.misses + 1 end
                if r.extra and A.EXTRA[r.extra.msg] then hurt(who, r.extra.n, now) end
            elseif not who and A.ours[t.id] and r.back and A.BACK[r.back.msg] then hurt(A.ours[t.id], r.back.n, now) end      -- (they hit us, and it hurt them)
        end
    end
end
A.hear(M.action)

function M.list()
    local list = {}
    if not fight then return list, 0, 0, 0 end
    local time = math.max(1, fight.time)
    for _, p in pairs(fight.by) do
        p.dps, p.share = p.dmg / time, fight.total > 0 and p.dmg / fight.total or 0
        p.acc = p.hits + p.misses > 0 and p.hits / (p.hits + p.misses) or nil
        if p.dmg > 0 then list[#list + 1] = p end
    end
    table.sort(list, function (a, b) if a.dmg ~= b.dmg then return a.dmg > b.dmg end return a.id < b.id end)
    return list, fight.total, time, fight.last
end
function M.short(n)                               -- 950, 12,345, 1.23m
    if n >= 1000000 then return ('%.2fm'):format(n / 1000000) end
    local s = tostring(math.floor(n + 0.5))
    return (s:gsub('^(%d+)(%d%d%d)$', '%1,%2'))
end
local function rate(n) return n < 100 and ('%.1f'):format(n) or M.short(n) end
local EXAMPLE = { { id = 1, name = 'Adventurer', dmg = 5240, dps = 87.3, share = 0.52, acc = 0.94 }, { id = 2, name = 'Aldric', dmg = 3110, dps = 51.8, share = 0.31, acc = 0.88 }, { id = 3, name = 'Mirelle', dmg = 1720, dps = 28.7, share = 0.17 } }

function M.draw(dl, x, y, k, st, o, w, h, editing)
    M.each = o.each
    local now = os.clock()
    local list, total, time, last = M.list()
    local a = 1
    if #list > 0 and o.stay > 0 then a = math.min(1, (last + o.stay - now) / 1.5) end      -- (it goes a while after the last blow)
    if #list == 0 or a <= 0 then
        M.rows = {}
        if not editing then return end
        list, total, time, a = EXAMPLE, 10070, 60, 1
    end
    M.rows = list
    local n = math.min(#list, o.rows)
    L.image(dl, 'glass/shade', x - 22 * k, y - 12 * k, w + 44 * k, (M.TOP + n * M.ROW + 22) * k, 0.85 * a)
    L.text(dl, 'Damage', x, y, 25 * k, L.GOLD, 0, true, a)
    L.text(dl, ('%d:%02d'):format(math.floor(time / 60), math.floor(time % 60)), x + w, y + 2 * k, 21 * k, L.SOFT, 1, false, a)
    if o.total then L.text(dl, M.short(total), x + w - 62 * k, y + 2 * k, 21 * k, L.WHITE, 1, false, a) end
    local me = st.party and st.party.members[1]
    for i = 1, n do
        local p, ry = list[i], y + (M.TOP + (i - 1) * M.ROW) * k
        local mine = me and p.id == me.id or editing and p.id == 1
        dl:AddRectFilled({ x, ry }, { x + w, ry + (M.ROW - 4) * k }, L.rgba(0.01, 0.05, 0.12, 0.72 * a), 0)
        local c = mine and { 1, 0.80, 0.38 } or { 0.36, 0.74, 0.92 }
        L.part(dl, 'glass/gauge_fill', x, ry, w, (M.ROW - 4) * k, L.ease('dmg' .. p.id, p.dmg / math.max(1, list[1].dmg), 8), 0.62 * a, c[1], c[2], c[3])
        local rx, ty = x + w - 8 * k, ry + 3 * k
        L.text(dl, ('%d%%'):format(p.share * 100 + 0.5), rx, ty + 1 * k, 19 * k, L.SOFT, 1, false, a)
        L.text(dl, rate(p.dps), rx - 48 * k, ty - 1 * k, 23 * k, L.WHITE, 1, true, a)
        local room = w - 146 * k
        if o.accuracy then
            if p.acc then L.text(dl, ('%d%% hit'):format(p.acc * 100 + 0.5), rx - 118 * k, ty + 2 * k, 17 * k, L.SOFT, 1, false, a) end
            room = room - 62 * k
        end
        L.text(dl, L.cut(p.name, 22 * k, room), x + 8 * k, ty, 22 * k, L.WHITE, 0, false, a)
    end
end
return M
