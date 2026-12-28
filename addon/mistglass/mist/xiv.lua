-- The FFXIV-style skin: the pieces it draws in its own way. Slim bars that glow, wide numbers, no boxes. All of it is drawn here
-- or by make_xiv.py; none of it is Square Enix's.
local L = require('mist.lib')
local Z = { NAME = { 0.80, 0.93, 1.0 }, CORAL = { 1.0, 0.56, 0.50 }, AMBER = { 0.98, 0.84, 0.52 }, LEAF = { 0.66, 0.90, 0.52 }, SKY = { 0.55, 0.80, 1.0 } }
Z.HP, Z.MP, Z.TP, Z.EXP = { 0.50, 0.76, 0.20 }, { 0.86, 0.29, 0.52 }, { 0.93, 0.66, 0.24 }, { 0.50, 0.86, 0.84 }
local function commas(n) return (tostring(math.floor(n or 0)):reverse():gsub('(%d%d%d)', '%1,'):reverse():gsub('^,', '')) end
local function clamp(v) return math.max(0, math.min(1, v)) end

-- a bar in a slim bronze rim; also what stands in for the portrait's plate when the portrait is hidden, in any skin
function Z.capsule(dl, x, y, w, h, part, c, k, a)
    a = a or 1
    dl:AddRectFilled({ x - 3 * k, y - 3 * k }, { x + w + 3 * k, y + h + 3 * k }, L.rgba(0.05, 0.04, 0.03, 0.80 * a), h / 2 + 3 * k)
    dl:AddRectFilled({ x - 1.6 * k, y - 1.6 * k }, { x + w + 1.6 * k, y + h + 1.6 * k }, L.rgba(0.60, 0.49, 0.34, a), h / 2 + 1.6 * k)
    dl:AddRectFilled({ x, y }, { x + w, y + h }, L.rgba(0.13, 0.11, 0.09, a), h / 2)
    part = clamp(part)
    if part <= 0 then return end
    local e = x + math.max(math.min(h, w), w * part)
    dl:AddRectFilled({ x, y }, { e, y + h }, L.rgba(c[1] * 0.62, c[2] * 0.62, c[3] * 0.62, a), h / 2)
    dl:AddRectFilled({ x, y }, { e, y + h * 0.72 }, L.rgba(c[1], c[2], c[3], a), h * 0.36)
    dl:AddRectFilled({ x + h * 0.3, y + h * 0.12 }, { math.max(x + h * 0.4, e - h * 0.3), y + h * 0.32 }, L.rgba(1, 1, 1, 0.42 * a), h * 0.1)
end
-- a white bar with a coloured glow round it
function Z.line(dl, x, y, w, h, part, glow, k, a, c)
    a, c = a or 1, c or { 1, 1, 1 }
    dl:AddRectFilled({ x - 1.5 * k, y - 1.5 * k }, { x + w + 1.5 * k, y + h + 1.5 * k }, L.rgba(0.04, 0.05, 0.06, 0.72 * a), h / 2 + 1.5 * k)
    part = clamp(part)
    if part <= 0 then return end
    local e = x + math.max(math.min(h, w), w * part)
    for i = 3, 1, -1 do dl:AddRectFilled({ x - i * 1.5 * k, y - i * 1.5 * k }, { e + i * 1.5 * k, y + h + i * 1.5 * k }, L.rgba(glow[1], glow[2], glow[3], 0.17 * a), h / 2 + i * 1.5 * k) end
    dl:AddRectFilled({ x, y }, { e, y + h }, L.rgba(c[1], c[2], c[3], a), h / 2)
end
-- "517 / 1117": the first big, the most smaller; lined up on the right
local function numbers(dl, n, most, right, y, size, c, a)
    if most then right = right - L.text(dl, '/' .. most, right, y + size * 0.13, size * 0.80, L.SOFT, 1, 'wide', a) - size * 0.12 end
    L.text(dl, n, right, y, size, c, 1, 'wide', a)
end
Z.numbers = numbers

local ROLE = { WAR = 1, PLD = 1, DRK = 2, MNK = 2, THF = 2, SAM = 2, NIN = 1, DRG = 2, RNG = 2, COR = 2, PUP = 2, DNC = 2, BST = 2, RUN = 1, WHM = 3, SCH = 3, BLM = 4, RDM = 4, SMN = 4, BLU = 4, GEO = 4, BRD = 3 }
local TILE = { { 0.20, 0.31, 0.62 }, { 0.50, 0.19, 0.18 }, { 0.22, 0.42, 0.20 }, { 0.42, 0.22, 0.46 }, [0] = { 0.26, 0.25, 0.24 } }
local function tile(dl, job, x, y, z, k, a)                          -- a job's square: blue guards, red strikes, green mends, purple casts
    local c = TILE[ROLE[job] or 0]
    dl:AddRectFilled({ x - 1 * k, y - 1 * k }, { x + z + 1 * k, y + z + 1 * k }, L.rgba(0.05, 0.04, 0.03, 0.85 * a), 7 * k)
    dl:AddRectFilled({ x, y }, { x + z, y + z }, L.rgba(0.84, 0.70, 0.45, a), 6 * k)
    dl:AddRectFilled({ x + 2 * k, y + 2 * k }, { x + z - 2 * k, y + z - 2 * k }, L.rgba(c[1], c[2], c[3], a), 5 * k)
    dl:AddRectFilled({ x + 3 * k, y + 3 * k }, { x + z - 3 * k, y + z * 0.45 }, L.rgba(1, 1, 1, 0.09 * a), 4 * k)
    if job then L.text(dl, job, x + z / 2, y + z / 2 - 11 * k, 20 * k, L.WHITE, 0.5, true, a) end
end
local function veil(dl, x, y, w, h, a)                               -- a dark ground that fades out to the right
    local n, from = 24, math.floor(x + w * 0.45)
    dl:AddRectFilled({ x, y }, { from, y + h }, L.rgba(0.03, 0.04, 0.05, a), 0)
    for i = 1, n do
        local t = (i - 0.5) / n
        dl:AddRectFilled({ math.floor(from + (x + w - from) * (i - 1) / n), y }, { math.floor(from + (x + w - from) * i / n), y + h }, L.rgba(0.03, 0.04, 0.05, a * (1 - t * t * (3 - 2 * t))), 0)
    end
end

Z.ROW, Z.PW, Z.PH = 59, 540, 59 * 6 + 32
local hit = {}
function Z.party(dl, bx, by, k, st, opt, rows, boss, H, editing)
    local now, me, rh = os.clock(), rows[1], Z.ROW * k
    local x, y = bx + 12 * k, by + 30 * k + (opt.grow_up and (6 - #rows) * rh or 0)
    if opt.frame then veil(dl, bx, y - 32 * k, Z.PW * k, #rows * rh + 34 * k, 0.55 * opt.plain) end
    H.pick(dl, 'glass/row_pick', bx, y, Z.PW * k, rh, rows, opt, editing)
    L.text(dl, 'PARTY', x, y - 28 * k, 19 * k, L.GOLD, 0, 'wide')
    for i, m in ipairs(rows) do
        local ry, here = y + (i - 1) * rh, m.zone == me.zone
        local a = here and 1 or 0.55
        if st.target and st.target.active and m.target_index ~= 0 and st.target.index == m.target_index then L.image(dl, 'glass/row_pick', bx, ry - 4 * k, Z.PW * k, rh - 1 * k, 0.8) end
        local h = hit[m.id] or { hp = m.hp, at = -9 }; hit[m.id] = h
        if m.hp < h.hp and here then h.at = now end
        h.hp = m.hp
        local red = math.max(0, 1 - (now - h.at) / 0.6)
        if red > 0 then L.image(dl, 'glass/row_pick', bx, ry - 4 * k, Z.PW * k, rh - 1 * k, red * 0.9, 1, 0.25, 0.2) end
        local job, level = tonumber(m.main_job) or 0, tonumber(m.main_job_level) or 0
        if i == 1 and job == 0 and st.player then job, level = st.player.main_job or 0, st.player.main_job_level or 0 end
        local j = job > 0 and vana.gamedata.jobs[job]
        tile(dl, j and j.short or nil, x, ry + 2 * k, 44 * k, k, a)
        local nx = x + 58 * k
        if boss == m.id then L.image(dl, 'markers/leader', nx, ry + 5 * k, 20 * k, 16 * k, a); nx = nx + 25 * k
        elseif i > 1 and opt.gambit then L.image(dl, 'ui/gambit_g', nx - 2 * k, ry + 4 * k, 26 * k, 20 * k, a); nx = nx + 27 * k end
        local hx, hw, mx, mw, tx, tw = x + 58 * k, 186 * k, x + 260 * k, 138 * k, x + 414 * k, 106 * k
        local lv = level > 0 and 'Lv' .. level or nil
        local room = hx + hw - nx - (lv and L.width(lv, 18 * k) + 8 * k or 0)
        L.text(dl, L.cut(m.name, 27 * k, room), nx, ry - 1 * k, 27 * k, m.hpp == 0 and here and L.RED or Z.NAME, 0, false, a)
        if lv then L.text(dl, lv, hx + hw, ry + 7 * k, 18 * k, L.SOFT, 1, false, a) end
        if here then
            local list, z = (i == 1) and st.mine or H.buffs[m.id] or {}, 24 * k
            local step = math.min(z + 3 * k, 262 * k / math.max(1, opt.icons))
            for n = 1, math.min(#list, opt.icons) do H.icon(dl, list[n], mx + (n - 1) * step, ry, z, a) end
            local ly, ny = ry + 27 * k, ry + 34 * k
            local hc = m.hpp <= 25 and { 1, 0.62, 0.56 } or m.hpp <= 50 and { 1, 0.93, 0.70 } or { 1, 1, 1 }
            if opt.gauges then Z.line(dl, hx, ly, hw, 6 * k, L.ease('hpp' .. m.id, m.hpp / 100, 7), m.hpp <= 25 and { 1, 0.25, 0.20 } or { 0.45, 0.85, 0.35 }, k, a, hc) end
            numbers(dl, math.floor(L.ease('hp' .. m.id, m.hp, 9) + 0.5), (i == 1 and st.hp_max) or m.hp_max, hx + hw, ny, 21 * k, m.hpp <= 25 and L.RED or m.hpp <= 50 and L.YELLOW or L.WHITE, a)
            if m.mp > 0 or m.mpp > 0 then
                if opt.gauges then Z.line(dl, mx, ly, mw, 6 * k, L.ease('mpp' .. m.id, m.mpp / 100, 7), { 0.35, 0.62, 1 }, k, a) end
                numbers(dl, math.floor(L.ease('mp' .. m.id, m.mp, 9) + 0.5), nil, mx + mw, ny, 21 * k, m.mpp <= 25 and L.YELLOW or L.WHITE, a)
            end
            if opt.tp then                                           -- TP: a third for each 1000
                local tp = L.ease('tp' .. m.id, m.tp, 7)
                for s = 0, 2 do local g = (tw - 8 * k) / 3; Z.line(dl, tx + s * (g + 4 * k), ly, g, 6 * k, tp / 1000 - s, { 1, 0.70, 0.25 }, k, a, tp >= (s + 1) * 1000 - 0.5 and { 1, 0.90, 0.58 } or { 0.80, 0.70, 0.50 }) end
                numbers(dl, m.tp, nil, tx + tw, ny, 21 * k, m.tp >= 1000 and L.GOLD or L.SOFT, a)
            end
        else L.text(dl, 'Away', hx, ry + 25 * k, 21 * k, L.SOFT, 0, false, a) end
    end
end

Z.TW, Z.TH = 640, 62
local ghost = {}
function Z.target(dl, x, y, k, st, opt)
    local t, e = st.target, st.entity
    local foe, p, w = e.is_monster, e.hpp or 0, Z.TW * k
    local c = foe and (e.claimed and Z.CORAL or Z.AMBER) or e.is_pc and Z.SKY or Z.LEAF
    local show = foe or e.is_pc or p < 100
    local soft = { c[1] * 0.45 + 0.55, c[2] * 0.45 + 0.55, c[3] * 0.45 + 0.55 }
    local far = opt.distance and not e.is_self and ('%.1f'):format(e.distance_yalms or 0) or nil
    local right = x + w - (t.locked and 26 * k or 0)
    if opt.percent and show then right = right - L.text(dl, p .. '%', right, y + 7 * k, 23 * k, soft, 1, 'wide') - 14 * k end
    if far then right = right - L.text(dl, far, right, y + 9 * k, 20 * k, L.SOFT, 1, 'wide') - 10 * k end
    L.text(dl, L.cut(e.name, 31 * k, right - x), x, y, 31 * k, soft)
    if t.locked then L.image(dl, 'markers/lock', x + w - 17 * k, y + 8 * k, 17 * k, 22 * k) end
    if not show then return end
    local key = st.target.index
    if ghost.key ~= key then ghost.key, ghost.v, ghost.slow = key, p / 100, p / 100 end
    ghost.v = L.ease('foe' .. key, p / 100, 12)
    ghost.slow = math.max(ghost.v, L.ease('foeslow' .. key, p / 100, 2.2))
    local by, h = y + 40 * k, 10 * k
    dl:AddRectFilled({ x - 3 * k, by - 3 * k }, { x + w + 3 * k, by + h + 3 * k }, L.rgba(0.05, 0.03, 0.03, 0.55), h / 2 + 3 * k)
    dl:AddRectFilled({ x - 1.5 * k, by - 1.5 * k }, { x + w + 1.5 * k, by + h + 1.5 * k }, L.rgba(c[1] * 0.62, c[2] * 0.62, c[3] * 0.62, 1), h / 2 + 1.5 * k)
    dl:AddRectFilled({ x, by }, { x + w, by + h }, L.rgba(c[1] * 0.20, c[2] * 0.20, c[3] * 0.20, 1), h / 2)
    if ghost.slow > 0.004 then dl:AddRectFilled({ x, by }, { x + math.max(h, w * ghost.slow), by + h }, L.rgba(1, 0.95, 0.88, 0.75), h / 2) end
    if p > 0 then
        local z = x + math.max(h, w * ghost.v)
        dl:AddRectFilled({ x, by }, { z, by + h }, L.rgba(c[1], c[2], c[3], 1), h / 2)
        dl:AddRectFilled({ x + 3 * k, by + 1.5 * k }, { math.max(x + 4 * k, z - 3 * k), by + 4 * k }, L.rgba(1, 1, 1, 0.35), 1.2 * k)
    end
end

-- HP, MP and TP: each { word, now, most, part, colour, colour of the number }, side by side (no portrait) or one under another
function Z.bars(dl, x, y, w, k, rows, stacked)
    local gap = 22 * k
    local bw = stacked and w or (w - gap * 2) / 3
    for i, r in ipairs(rows) do
        local bx, by = stacked and x or x + (i - 1) * (bw + gap), stacked and y + (i - 1) * 49 * k or y
        Z.capsule(dl, bx, by, bw, 13 * k, r[4], r[5], k)
        if r[7] then local c = r[7]; Z.capsule(dl, bx, by, bw, 13 * k, c[1], c[2], k) end
        L.text(dl, r[1], bx + 4 * k, by + 17 * k, 21 * k, L.SOFT, 0, 'wide')
        numbers(dl, r[2], r[3], bx + bw - 4 * k, by + 15 * k, 26 * k, r[6])
    end
end
function Z.cast(dl, x, y, k, w, label, right, part, broke)
    local c = broke and { 1, 0.38, 0.32 } or { 0.96, 0.88, 0.62 }
    L.text(dl, broke and 'INTERRUPTED' or 'CASTING', x + 6 * k, y + 14 * k, 18 * k, broke and L.RED or L.GOLD, 0, 'wide')
    L.text(dl, label, x + w - 6 * k, y + 4 * k, 29 * k, Z.NAME, 1)
    Z.capsule(dl, x + 4 * k, y + 40 * k, w - 8 * k, 14 * k, part, c, k)
    if part > 0.02 and part < 1 then local e = x + 4 * k + (w - 8 * k) * part; dl:AddRectFilled({ e - 3 * k, y + 38 * k }, { e, y + 56 * k }, L.rgba(1, 1, 1, 0.8), 1 * k) end
    L.text(dl, right, x + w - 6 * k, y + 58 * k, 20 * k, L.SOFT, 1, 'wide')
end
function Z.xp(dl, x, y, k, w, part, limit, lit)
    local ix, iw, by, h = x + w * 0.02, w * 0.96, y + 8 * k, 7 * k
    local c = limit and { 0.80, 0.66, 1 } or Z.EXP
    Z.capsule(dl, ix, by, iw, h, part, c, k)
    if lit > 0 then dl:AddRectFilled({ ix, by }, { ix + math.max(h, iw * part), by + h }, L.rgba(1, 0.92, 0.6, lit * 0.8), h / 2) end
    if part > 0.01 and part < 1 then                                 -- a small star where it has got to
        local sx, sy = ix + iw * part, by + h / 2
        dl:AddCircleFilled({ sx, sy }, 5 * k, L.rgba(1, 0.92, 0.66, 0.35), 16)
        for _, r in ipairs({ { 12, 1.6 }, { 1.6, 8 } }) do
            dl:AddTriangleFilled({ sx - r[1] * k, sy }, { sx, sy - r[2] * k }, { sx + r[1] * k, sy }, L.rgba(1, 0.97, 0.84, 0.95))
            dl:AddTriangleFilled({ sx - r[1] * k, sy }, { sx, sy + r[2] * k }, { sx + r[1] * k, sy }, L.rgba(1, 0.97, 0.84, 0.95))
        end
    end
    return ix, iw, y + 21 * k
end
function Z.north(dl, cx, cy, k) L.text(dl, 'N', cx, cy - 18 * k, 33 * k, { 1, 0.48, 0.42 }, 0.5, 'wide') end
Z.commas = commas
return Z
