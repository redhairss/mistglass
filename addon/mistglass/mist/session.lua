-- This session: EXP, gil and items since you logged in, and how long the next level takes at this pace.
local L, B, V, O = require('mist.lib'), require('mist.bars'), require('mist.vitals'), require('mist.loot')
local S = { now = nil }
S.TOP, S.ROW = 42, 30
local function commas(n) return (n < 0 and '-' or '') .. B.commas(math.abs(n)) end
function S.over() S.now = nil end                  -- logged out, or asked for
local function mine(st)
    if not S.now or S.now.who ~= st.name then
        S.now = { who = st.name, at = os.clock(), exp = 0, limit = 0, levels = 0, items = 0, got = {} }
        V.reset()
    end
    return S.now
end
function S.gain(n, kind, levels) local s = S.now; if s then if kind == 'Limit' then s.limit = s.limit + n else s.exp = s.exp + n end s.levels = s.levels + (levels or 0) end end
B.on_gain = S.gain
function S.got(g)                                  -- something in your bag, or gil (loot.lua reads the line)
    local s = S.now
    if not s or g.who or g.gil or g.key then return end
    s.items = s.items + g.n
    O.tally(s.got, g)
end
function S.tick(st)
    local s = mine(st)
    if os.clock() - s.at < 3 then return end       -- (your bag comes a moment after you do)
    V.read()
    if V.gil then s.gil0 = s.gil0 or V.gil; s.gil = V.gil - s.gil0 end
end
local function clock(t) t = math.floor(t); return t >= 3600 and ('%d:%02d:%02d'):format(math.floor(t / 3600), math.floor(t / 60) % 60, t % 60) or ('%d:%02d'):format(math.floor(t / 60), t % 60) end
local function long(sec)
    local m = math.max(1, math.floor(sec / 60 + 0.5))
    return m < 60 and m .. ' min' or ('%d h %02d min'):format(math.floor(m / 60), m % 60)
end
function S.rows(st, o)
    local s, t = mine(st), {}
    local p, rate = st.player, B.rate()
    if o.exp then
        if s.exp > 0 or s.limit == 0 then t[#t + 1] = { 'EXP', '+' .. commas(s.exp) } end
        if s.limit > 0 then t[#t + 1] = { 'Limit points', '+' .. commas(s.limit) } end
        if s.levels > 0 then t[#t + 1] = { 'Levels', '+' .. s.levels } end
        if rate then t[#t + 1] = { 'An hour', commas(math.floor(rate)) } end
    end
    if o.next and p and rate and rate > 0 then
        local cur, need, kind = B.points(p)
        if need > 1 and cur < need then t[#t + 1] = { kind == 'Limit' and 'Next merit' or 'Next level', long((need - cur) / rate * 3600) } end
    end
    if o.gil then local g = s.gil or 0; t[#t + 1] = { 'Gil', (g >= 0 and '+' or '') .. commas(g), g < 0 and L.RED or L.GOLD } end
    if o.items then
        t[#t + 1] = { 'Items', tostring(s.items) }
        O.settle(s.got)
        for i = 1, math.min(#s.got, o.last) do t[#t + 1] = { s.got[i].name, 'x' .. s.got[i].n, L.SOFT, true } end
    end
    return t, os.clock() - s.at
end
function S.draw(dl, x, y, k, st, o, w, h)
    local rows, time = S.rows(st, o)
    L.image(dl, 'glass/shade', x - 20 * k, y - 10 * k, w + 40 * k, (S.TOP + #rows * S.ROW + 20) * k, 0.85)
    L.text(dl, 'This session', x, y + 2 * k, 25 * k, L.GOLD, 0, true)
    L.text(dl, clock(time), x + w, y + 4 * k, 22 * k, L.SOFT, 1)
    for i, r in ipairs(rows) do
        local ry, dx = y + (S.TOP + (i - 1) * S.ROW) * k, r[4] and 16 * k or 0
        local sw = L.width(r[2], 22 * k, true)
        L.text(dl, r[2], x + w, ry, 22 * k, r[3] or L.WHITE, 1, true)
        L.text(dl, L.cut(r[1], (r[4] and 20 or 22) * k, w - sw - dx - 12 * k), x + dx, ry, (r[4] and 20 or 22) * k, L.SOFT)
    end
end
return S
