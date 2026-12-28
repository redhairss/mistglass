-- You, in the corner: portrait, name and job, HP, MP and TP. Your gil is a piece of its own.
local L, F = require('mist.lib'), require('mist.portrait')
local V = { gil = nil }
V.W, V.H = 600, 262
local PH = 600 / 2.4521                               -- the plate's own height
-- where the plate's openings are, as parts of the picture (make_portraits.py prints them)
local FACE = { 0.0315, 0.0922, 0.3825, 0.906 }
local BARS = { { 0.3812, 0.4619 }, { 0.5559, 0.6365 }, { 0.7296, 0.8112 } }
local BX0, BX1 = 0.444, 0.949

local function commas(n) return (tostring(math.floor(n or 0)):reverse():gsub('(%d%d%d)', '%1,'):reverse():gsub('^,', '')) end
local looked = 0
function V.read()                                     -- (gil is the first thing in your bag)
    local now = os.clock()
    if now - looked < 0.5 and now >= looked then return end
    looked = now
    local ok, bag = pcall(vana.game.container, 0)
    local e = ok and bag and (bag[0] or bag['0'])
    if e and e.id == 65535 then V.gil = e.count or 0; return end
    for _, i in pairs(ok and type(bag) == 'table' and bag or {}) do if type(i) == 'table' and i.id == 65535 then V.gil = i.count or 0; return end end
end
function V.reset() V.gil, looked = nil, 0 end
function V.size(o) if not o.face then return 640, 48 end return V.W, V.H end

local last, hurt = nil, -9
local SHADES = { [0] = { 0.62, 0.50, 0.26 }, { 1, 0.74, 0.28 }, { 1, 0.90, 0.52 }, { 1, 0.97, 0.80 } }
local AMBER = { [0] = { 0.70, 0.47, 0.18 }, { 0.92, 0.62, 0.20 }, { 1, 0.78, 0.36 }, { 1, 0.90, 0.60 } }
local jobs = function (id) local j = vana.gamedata.jobs[id or 0]; return j and j.short end
local function job_line(p)
    local job = p and jobs(p.main_job)
    if not job then return nil end
    local s, sub = job .. ' ' .. (p.main_job_level or 0), jobs(p.sub_job)
    if sub and (p.sub_job_level or 0) > 0 then s = s .. ' / ' .. sub .. ' ' .. p.sub_job_level end
    return s
end
-- HP, MP and TP for the slim bars (see Z.bars in xiv.lua)
local function slim_rows(st, o, m)
    local Z = require('mist.xiv')
    local low, tp = m.hpp <= 25, L.ease('vtp', m.tp, 7)
    local step = math.min(2, math.floor(tp / 1000))
    local part, c, under = tp / 1000 - step, AMBER[step == 0 and 0 or step + 1], step > 0 and { 1, AMBER[step] } or nil
    if tp >= 2999.5 then part, c, under = 1, AMBER[3], nil end
    local r = {
        { 'HP', math.floor(L.ease('vn1', m.hp, 9) + 0.5), o.most and (st.hp_max or m.hp_max) or nil, L.ease('vhp', m.hpp / 100, 7), low and { 0.92, 0.28, 0.24 } or m.hpp <= 50 and { 0.92, 0.72, 0.24 } or Z.HP, low and L.RED or m.hpp <= 50 and L.YELLOW or L.WHITE },
        { 'MP', math.floor(L.ease('vn2', m.mp, 9) + 0.5), o.most and st.player and (st.player.mp_max or 0) > 0 and st.player.mp_max or nil, L.ease('vmp', m.mpp / 100, 7), Z.MP, m.mp > 0 and m.mpp <= 25 and L.YELLOW or L.WHITE },
        { 'TP', m.tp, nil, part, c, m.tp >= 1000 and L.GOLD or L.WHITE } }
    if under then r[3][7] = { part, c }; r[3][4], r[3][5] = 1, under[2] end               -- (a fuller bar runs over the one before it)
    return r
end
function V.slim(dl, x, y, k, st, o, m) require('mist.xiv').bars(dl, x + 4 * k, y + 4 * k, 632 * k, k, slim_rows(st, o, m)) end
function V.beside(dl, x, y, W, H, k, st, o, m)           -- the FFXIV-style skin: name, job and slim bars beside the portrait
    local bx, bw = x + W * 0.425, W * 0.545
    if o.name then L.text(dl, m.name, bx, y + H * 0.07, 34 * k, require('mist.xiv').NAME) end
    local s = o.job and job_line(st.player)
    if s then L.text(dl, s, o.name and bx + bw or bx, y + H * 0.07 + 10 * k, 23 * k, L.SOFT, o.name and 1 or 0) end
    require('mist.xiv').bars(dl, bx, y + H * 0.275, bw, k, slim_rows(st, o, m), true)
end
function V.draw(dl, x, y, k, st, o)
    local m = st.party and st.party.members[1]
    if not m then return end
    if not o.face then return V.slim(dl, x, y, k, st, o, m) end
    local W, H, now = V.W * k, PH * k, os.clock()
    local q = L.shaped('glass/vitals')
    if q then x, y = math.max(x, q.over[1] * W + 2 * k), math.max(y, q.over[2] * H + 2 * k) end   -- (horns and wings stay on the screen)
    if last and m.hp < last then hurt = now end
    last = m.hp
    local dead, low = m.hp <= 0, m.hpp <= 25
    if L.xiv then local fx, fy, fw, fh = x + W * FACE[1], y + H * FACE[2], W * (FACE[3] - FACE[1]), H * (FACE[4] - FACE[2]); for i, c in ipairs({ { 0.05, 0.04, 0.03 }, { 0.62, 0.50, 0.33 }, { 0.86, 0.73, 0.48 } }) do local g = (8 - i * 2) * k; dl:AddRectFilled({ fx - g, fy - g }, { fx + fw + g, fy + fh + g }, L.rgba(c[1], c[2], c[3], 1), g) end end
    L.image(dl, 'glass/shade', x + W * 0.33, y + H * 0.02, W * 0.70, H * 1.02, 0.75)
    -- the portrait
    local fx, fy = x + W * FACE[1], y + H * FACE[2]
    local fw, fh = W * (FACE[3] - FACE[1]), H * (FACE[4] - FACE[2])
    dl:AddRectFilled({ fx, fy }, { fx + fw, fy + fh }, L.rgba(0.02, 0.09, 0.17, 1), 0)
    local which = F.which(o.picture, st.name, st.race)
    local tex = F.get('plate', which, fh * math.max(1, o.zoom))
    if not tex and which:sub(1, 5) == 'mine/' then tex = F.get('spare', F.which('', nil, st.race), fh) end   -- (a picture that can't be read: a ready-made one)
    if tex then
        local u0, v0, u1, v1 = F.crop(tex, o.zoom, o.across, o.down)
        if o.flip then u0, u1 = u1, u0 end
        local red = math.max(0, 1 - (now - hurt) / 0.6)
        if low and not dead then red = math.max(red, 0.30 + 0.25 * math.sin(now * 5)) end
        local c = dead and 0.35 or 1
        dl:AddImage(tex.ptr, { fx, fy }, { fx + fw, fy + fh }, { u0, v0 }, { u1, v1 }, L.rgba(c, c * (1 - red * 0.6), c * (1 - red * 0.6), 1))
    end
    if L.xiv then return V.beside(dl, x, y, W, H, k, st, o, m) end
    -- the bars
    local bx, bw = x + W * BX0, W * (BX1 - BX0)
    local full = st.hp_max or m.hp_max
    local ready = m.tp >= 1000
    local rows = {
        { 'HP', m.hp, full, L.ease('vhp', m.hpp / 100, 7), low and { 1, 0.40, 0.34 } or m.hpp <= 50 and { 1, 0.80, 0.36 } or { 0.42, 0.90, 0.56 } },
        { 'MP', m.mp, st.player and st.player.mp_max, L.ease('vmp', m.mpp / 100, 7), { 0.45, 0.70, 1 } },
        { 'TP', m.tp, nil, 0, { 1, 0.80, 0.34 } } }
    for i, r in ipairs(rows) do
        local by, bh = y + H * BARS[i][1], H * (BARS[i][2] - BARS[i][1])
        dl:AddRectFilled({ bx, by }, { bx + bw, by + bh }, L.rgba(0.02, 0.06, 0.13, 0.90), bh / 2)
        if i < 3 then L.part(dl, 'glass/gauge_fill', bx, by, bw, bh, r[4], 1, r[5][1], r[5][2], r[5][3])
        else                                          -- TP: one full bar for each 1000, each brighter than the last
            local tp = L.ease('vtp', m.tp, 7)
            local step = math.min(2, math.floor(tp / 1000))
            local shades = SHADES
            if step > 0 then local c = shades[step]; L.part(dl, 'glass/gauge_fill', bx, by, bw, bh, 1, 1, c[1], c[2], c[3]) end
            local c, part = shades[step == 0 and 0 or step + 1], tp / 1000 - step
            if tp >= 2999.5 then c, part = shades[3], 1 end
            L.part(dl, 'glass/gauge_fill', bx, by, bw, bh, part, tp >= 1000 and 0.88 + 0.12 * math.sin(now * 3) or 1, c[1], c[2], c[3])
        end
    end
    L.image(dl, 'glass/vitals', x, y, W, H)
    for i, r in ipairs(rows) do
        local by, bh = y + H * BARS[i][1], H * (BARS[i][2] - BARS[i][1])
        local ty = by + bh / 2 - 14 * k
        L.text(dl, r[1], bx + 16 * k, ty + 2 * k, 23 * k, L.SOFT)
        local right = bx + bw - 16 * k
        if o.most and r[3] and r[3] > 0 then right = right - L.text(dl, '/ ' .. r[3], right, ty + 3 * k, 21 * k, L.SOFT, 1) - 6 * k end
        local c = i == 1 and (low and L.RED or m.hpp <= 50 and L.YELLOW) or i == 2 and m.mp > 0 and m.mpp <= 25 and L.YELLOW or i == 3 and ready and L.GOLD or L.WHITE
        L.text(dl, i == 3 and m.tp or math.floor(L.ease('vn' .. i, r[2], 9) + 0.5), right, ty - 1 * k, 28 * k, c, 1)
    end
    -- name and job above the line
    local tx = x + W * 0.47
    local s = o.job and job_line(st.player)
    if s then
        L.text(dl, s, tx, y + H * 0.31 - 27 * k, 23 * k, L.SOFT)
    end
    if o.name then L.text(dl, m.name, tx, y + H * 0.31 - (o.job and 60 or 36) * k, 34 * k, L.WHITE) end
end
-- your gil, lined up on the right of its place
function V.draw_gil(dl, x, y, k, st, o, w, h, editing)
    if not (st.party and st.party.members[1]) then return end
    V.read()
    local n = V.gil or editing and 0
    if not n then return end
    local right, s = x + w - 8 * k, commas(n)
    local tw = L.width(s, 27 * k)
    L.image(dl, 'glass/shade', right - tw - 56 * k, y - 6 * k, tw + 76 * k, h + 12 * k, 0.7)
    L.text(dl, s, right, y + 4 * k, 27 * k, L.GOLD, 1)
    L.image(dl, 'ui/gil', right - tw - 36 * k, y + 4 * k, 29 * k, 29 * k)
end
return V
