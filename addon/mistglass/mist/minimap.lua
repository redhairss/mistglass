-- The minimap: the zone's walkable land as blue glass with a glowing coast, north up, you in the middle.
local L = require('mist.lib')
local index = dofile(L.root .. 'maps\\index.lua')
local G, K, W = require('mist.gamemap'), require('mist.marks'), require('mist.way')
local M = { index = index, zone = nil, tex = nil, foes = {}, at = -9, told = 0, said = {} }

local function load_zone(zone)
    if M.zone == zone then return end
    M.zone, M.tex, M.foes, M.told, M.said = zone, nil, {}, 0, {}
    M.info = index[zone]
    if M.info then
        local ok, t = pcall(L.load, 'maps\\' .. zone .. '.png')
        M.tex = ok and t or nil
    end
end
-- monsters nearby, looked at a few times a second
local function foes(range)
    local now = os.clock()
    if now - M.at < 0.3 then return M.foes end
    M.at = now
    local ent, out = AshitaCore:GetMemoryManager():GetEntity(), {}
    local i = 0
    while i < 0x8FF do
        i = i == 0x3FF and 0x700 or i + 1       -- (0x400 to 0x6FF are players; from 0x700 on: monsters a server adds while it runs, like dungeon and Boss Rush ones)
        local f = ent:GetSpawnFlags(i)
        local on = f and bit.band(f, 0x10) ~= 0 and (ent:GetHPPercent(i) or 0) > 0 and (ent:GetRenderFlags0(i) or 0) ~= 0
            and (ent:GetDistance(i) or 1e9) < range * range * 2
        if on then out[#out + 1] = { ent:GetLocalPositionX(i), ent:GetLocalPositionY(i), i } end
        -- what the game says about the first few of those a server added, for the log: a missing dot can be looked up there
        if i >= 0x700 and f and f ~= 0 and M.told < 6 and not M.said[i] and (ent:GetName(i) or '') ~= '' then
            M.told, M.said[i] = M.told + 1, true
            vana.log(('mistglass minimap: added %s index %X flags %X hp %s render %X distance %.0f at %.0f %.0f: %s'):format(ent:GetName(i), i, f, tostring(ent:GetHPPercent(i)),
                ent:GetRenderFlags0(i) or 0, math.sqrt(math.max(0, ent:GetDistance(i) or 0)), ent:GetLocalPositionX(i) or 0, ent:GetLocalPositionY(i) or 0, on and 'dot' or 'no dot'))
        end
    end
    M.foes = out
    return out
end

M.enemies = foes

function M.draw(dl, bx, by, k, st, opt)
    local me = st.me
    if not me or not st.zone then return end
    load_zone(st.zone)
    local tex, info, real = M.tex, M.info, nil
    if (opt.real or opt.place) and not G.broken then
        local ok, got = pcall(G.get, st.zone, me.x, me.y, me.z or 0)
        if not ok then G.broken = true; vana.log('mistglass minimap: the game\'s maps can\'t be read: ' .. tostring(got)) end
        if ok and got and opt.real then tex, info, real = got.tex, got.info, true end
    end
    local range = opt.range
    local half = 150 * k
    local q = opt.round and L.shaped('glass/ring')
    if q then                                      -- (wings, spires and so on stay on the screen)
        local r = half * 0.93 * 1.10
        local sw = vana.ui.screen()
        by = math.max(by, r - 26 * k - half + q.over[2] * 2 * r + 2 * k)
        bx = math.min(bx, sw - half - r - q.over[3] * 2 * r - 2 * k)
        bx = math.max(bx, r - half + q.over[1] * 2 * r + 2 * k)
    end
    local cx, cy = bx + half, by + 26 * k + half
    if opt.round then half = half * 0.93; dl:AddCircleFilled({ cx, cy }, half * 1.01, L.rgba(0.02, 0.07, 0.15, 0.72), 64) end
    local ppy = half / range                       -- screen pixels per yalm
    if tex then
        local i = info
        local u0, v0 = (me.x - i[1]) * i[3] / i[4], (i[2] - me.y) * i[3] / i[5]
        local du, dv = i[3] / i[4] / ppy, i[3] / i[5] / ppy
        local function part(x0, y0, x1, y1, a)     -- a piece of the map, kept inside the picture
            local lx, ly = cx - u0 / du, cy - v0 / dv
            local rx, ry = cx + (1 - u0) / du, cy + (1 - v0) / dv
            x0, y0, x1, y1 = math.max(x0, lx), math.max(y0, ly), math.min(x1, rx), math.min(y1, ry)
            if x1 <= x0 or y1 <= y0 then return end
            dl:AddImage(tex.ptr, { x0, y0 }, { x1, y1 }, { u0 + (x0 - cx) * du, v0 + (y0 - cy) * dv },
                { u0 + (x1 - cx) * du, v0 + (y1 - cy) * dv }, L.rgba(1, 1, 1, a))
        end
        if opt.round then                          -- a circle, cut from thin strips
            local n = 160                          -- (even steps round the rim)
            for r = 0, n - 1 do
                local y0, y1 = -half * math.cos(math.pi * r / n), -half * math.cos(math.pi * (r + 1) / n)
                local c = math.sqrt(math.max(0, half * half - math.max(math.abs(y0), math.abs(y1)) ^ 2))
                part(cx - c, cy + y0, cx + c, cy + y1, 1)
            end
        else
        local rings, band = 10, half * 0.026       -- soft edges: thin frames, fainter outwards
        local inner = half - rings * band
        part(cx - inner, cy - inner, cx + inner, cy + inner, 1)
        for r = 1, rings do
            local a, p, q = 1 - r / (rings + 1), inner + (r - 1) * band, inner + r * band
            part(cx - q, cy - q, cx + q, cy - p, a); part(cx - q, cy + p, cx + q, cy + q, a)
            part(cx - q, cy - p, cx - p, cy + p, a); part(cx + p, cy - p, cx + q, cy + p, a)
        end
        end
    end
    local function dot(name, x, y, z, clamp, stands)        -- (stands: its foot is the place, not its middle)
        local px, py = (x - me.x) * ppy, (me.y - y) * ppy
        local far, lim = math.max(math.abs(px), math.abs(py)), half * (opt.round and 0.91 or 0.94)
        if opt.round then far = math.sqrt(px * px + py * py) end
        if far > lim then
            if not clamp then return end
            px, py = px * lim / far, py * lim / far
        end
        L.image(dl, name, cx + px - z / 2, cy + py - (stands and z or z / 2), z, z, far > lim and 0.6 or 1)
    end
    if opt.way ~= false then                       -- the way there, as far as the rim
        local lim = half * 0.93
        local function inside(x, y) if opt.round then return x * x + y * y < lim * lim end return math.abs(x) < lim and math.abs(y) < lim end
        for pass = 1, 2 do
            W.line(st.zone, function (x0, y0, x1, y1)
                x0, y0, x1, y1 = (x0 - me.x) * ppy, (me.y - y0) * ppy, (x1 - me.x) * ppy, (me.y - y1) * ppy
                if inside(x0, y0) and inside(x1, y1) then dl:AddLine({ cx + x0, cy + y0 }, { cx + x1, cy + y1 }, pass == 1 and L.rgba(0.05, 0.05, 0.10, 0.75) or L.rgba(1, 0.62, 0.16, 1), (pass == 1 and 6 or 3) * k) end
            end)
        end
    end
    for _, m in ipairs(K.zone(st.zone, opt)) do      -- (what is done is on the big map only)
        if m.kind ~= 'start' and not m.done then local pic, size = K.picture(m); dot(pic, m.x, m.y, size * 0.72 * k, m.kind == 'quest', m.kind == 'pin') end
    end
    for _, m in ipairs(opt.allies and st.mates or {}) do dot('ui/map_ally', m.x, m.y, 15 * k, true) end
    -- the way you face: 0 is east, turning clockwise
    local h, n, reach = me.heading or 0, 12, 62 * k
    for i = 0, opt.cone and n - 1 or -1 do
        local a0, a1 = h - 0.52 + 1.04 * i / n, h - 0.52 + 1.04 * (i + 1) / n
        for s = 1, 3 do
            local r = reach * s / 3
            dl:AddTriangleFilled({ cx, cy }, { cx + math.cos(a0) * r, cy + math.sin(a0) * r }, { cx + math.cos(a1) * r, cy + math.sin(a1) * r },
                real and L.rgba(0.05, 0.42, 0.62, 0.17) or L.rgba(0.62, 1, 0.76, 0.17))
        end
    end
    L.image(dl, 'ui/map_player', cx - 13 * k, cy - 13 * k, 26 * k, 26 * k)
    -- enemies go over your own marker: it covers some 9 yalms, and in a fight they all stand in there
    if opt.enemies then
        local aim, found = st.target and st.target.active and st.target.index or nil, false
        for _, f in ipairs(foes(range)) do
            found = found or f[3] == aim
            dot('markers/enemy', f[1], f[2], (f[3] == aim and 17 or 11) * k)
        end
        local e = st.entity                        -- (the one you have targeted always has its dot)
        if aim and not found and e and e.is_monster and (e.hpp or 0) > 0 and e.x and e.y then dot('markers/enemy', e.x, e.y, 17 * k) end
    end
    if opt.round then local r = half * 1.10; L.image(dl, 'glass/ring', cx - r, cy - r, r * 2, r * 2) end
    if L.xiv and opt.round then L.xiv.north(dl, cx, cy - half * 1.03, k) else L.image(dl, 'ui/compass_n', cx - 13 * k, cy - (opt.round and half * 1.03 or half) - (opt.round and 13 or 24) * k, 26 * k, 26 * k) end
    require('mist.sky').draw(dl, cx, by + (q and q.label or 330) * k, k, st, opt, not G.broken and G.square(st.zone, me.x, me.y) or nil)
end
return M
