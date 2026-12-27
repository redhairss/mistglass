-- You, in the corner: portrait, name and job, HP, MP and TP, and your gil.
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
function V.width(o) return V.W end

local last, hurt = nil, -9
local jobs = function (id) local j = vana.gamedata.jobs[id or 0]; return j and j.short end
function V.draw(dl, x, y, k, st, o)
    local m = st.party and st.party.members[1]
    if not m then return end
    V.read()
    local W, H, now = V.W * k, PH * k, os.clock()
    local q = L.shaped('glass/vitals')
    if q then x, y = math.max(x, q.over[1] * W + 2 * k), math.max(y, q.over[2] * H + 2 * k) end   -- (horns and wings stay on the screen)
    if last and m.hp < last then hurt = now end
    last = m.hp
    local dead, low = m.hp <= 0, m.hpp <= 25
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
            local shades = { [0] = { 0.62, 0.50, 0.26 }, { 1, 0.74, 0.28 }, { 1, 0.90, 0.52 }, { 1, 0.97, 0.80 } }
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
    -- name and job above the line, gil below the bars
    local tx = x + W * 0.47
    local p = st.player
    local job = p and jobs(p.main_job)
    local right = x + W * 0.965
    if o.job and job then
        local s = job .. ' ' .. (p.main_job_level or 0)
        local sub = jobs(p.sub_job)
        if sub and (p.sub_job_level or 0) > 0 then s = s .. ' / ' .. sub .. ' ' .. p.sub_job_level end
        L.text(dl, s, tx, y + H * 0.31 - 27 * k, 23 * k, L.SOFT)
    end
    if o.name then L.text(dl, m.name, tx, y + H * 0.31 - (o.job and 60 or 36) * k, 34 * k, L.WHITE) end
    if o.gil and V.gil then
        local gy = y + H * 0.835
        local w = L.text(dl, commas(V.gil), right - 14 * k, gy + 1 * k, 27 * k, L.GOLD, 1)
        L.image(dl, 'ui/gil', right - 14 * k - w - 36 * k, gy + 1 * k, 29 * k, 29 * k)
    end
end
return V
