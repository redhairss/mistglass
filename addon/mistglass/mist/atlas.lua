-- The big map: Map in the main menu opens it. The zone in engraved glass, you and your party on it, any other area's map,
-- and a way through to the game's own map for Wide Scan and your markers.
local L, S, M = require('mist.lib'), require('mist.list'), require('mist.minimap')
local bit = require('bit')
local A = { open = nil }
local NEAR, FAR = 14, 1                          -- how close: times the size at which all of it fits
local index = M.index

local function zone_name(z) local t = vana.gamedata.zones[z]; return t and t.name or 'Area ' .. z end
local function areas()
    if not A.list then
        A.list = {}
        for z in pairs(index) do local t = vana.gamedata.zones[z]; if t and (t.name or '') ~= '' then A.list[#A.list + 1] = { id = z, name = t.name } end end
        table.sort(A.list, function (a, b) if a.name ~= b.name then return a.name < b.name end return a.id < b.id end)
    end
    return A.list
end
local function picture(q, z)                     -- (a zone's picture is big: only the one that's shown is kept)
    if q.zone == z then return end
    q.zone, q.tex, q.info, q.u, q.v, q.zoom, q.shown = z, nil, index[z], nil, nil, FAR, FAR
    if q.info then local ok, t = pcall(L.load, 'maps\\' .. z .. '.png'); q.tex = ok and t or nil end
end
local function spot(i, x, y) return (x - i[1]) * i[3], (i[2] - y) * i[3] end      -- a place in the world, on the picture
local function center(q, me)
    if q.info and me and q.zone == q.here then q.u, q.v = spot(q.info, me.x, me.y) end
end

local ROWS = {
    { 'Closer', function (q) A.zoom(1.5) end, 'Zoom in. Right does this from any row.' },
    { 'Farther', function (q) A.zoom(1 / 1.5) end, 'Zoom out. Left does this from any row.' },
    { 'Find me', function (q) picture(q, q.here); q.zoom = math.max(q.zoom, 4); center(q, q.me) end, 'Back to where you stand.' },
    { 'Look around', function (q) q.pan = true end, 'Move the map with the directions. Confirm or cancel when done.' },
    { 'Other areas', function (q) q.areas, q.at, q.first = areas(), 1, 1; for i, a in ipairs(q.areas) do if a.id == q.zone then q.at = i end end end, 'Pick any area to see its map.' },
    { 'Wide Scan, markers', function (q) A.close('the game\'s own'); S.pass(q.host, q.row_id) end, 'Opens the game\'s own map, which has those.' },
}
function A.zoom(by)
    local q = A.open
    if q then
        if q.zoom == FAR and by > 1 then center(q, q.me) end
        q.zoom = math.max(FAR, math.min(NEAR, q.zoom * by))
    end
end
local function off(ids) for _, id in ipairs(ids) do pcall(vana.gameui.off, id) end end
function A.close(why)
    local q = A.open
    if not q then return end
    A.open, S.modal = nil, nil
    off(q.ids)
    vana.log('mistglass map: closed, ' .. (why or 'cancel'))
end
function A.back()
    local q = A.open
    if not q then return end
    if q.areas then q.areas = nil elseif q.pan then q.pan = nil else A.close(); S.acted = os.clock() end
end
local STEP = { up = { 0, -1 }, down = { 0, 1 }, left = { -1, 0 }, right = { 1, 0 } }
function A.act(what)
    local q = A.open
    if not q then return end
    if q.areas then
        local n = #q.areas
        if n == 0 then q.areas = nil
        elseif what == 'up' then q.at = (q.at - 2) % n + 1 elseif what == 'down' then q.at = q.at % n + 1
        elseif what == 'left' then q.at = math.max(1, q.at - 12) elseif what == 'right' then q.at = math.min(n, q.at + 12)
        else picture(q, q.areas[q.at].id); q.areas = nil end
    elseif q.pan then
        local s = STEP[what]
        if not s then q.pan = nil
        elseif q.info and q.u and q.px then q.u, q.v = q.u + s[1] * 90 / q.px, q.v + s[2] * 90 / q.px end
    elseif what == 'up' then q.row = (q.row - 2) % #ROWS + 1 elseif what == 'down' then q.row = q.row % #ROWS + 1
    elseif what == 'left' then A.zoom(1 / 1.5) elseif what == 'right' then A.zoom(1.5)
    else ROWS[q.row][2](q) end
end
function A.show(host, id)
    if A.open or not A.st or not A.st.zone then return end
    local q = { row = 1, host = host, row_id = id, ids = {}, made = os.clock(), seen = os.clock(), here = A.st.zone, back = A.back }
    A.open, S.modal = q, q
    picture(q, q.here)
    for _, what in ipairs({ 'up', 'down', 'left', 'right', 'select' }) do
        local ok, t = pcall(vana.gameui.catch, 'main_menu', L.side(what), function () if A.open == q and os.clock() - q.made > 0.05 then A.act(what) end end)
        if ok and t then q.ids[#q.ids + 1] = t end
    end
    vana.log('mistglass map: open, zone ' .. tostring(q.here) .. (q.tex and '' or ', no picture'))
end
vana.on('unload', function () A.close('unloaded') end)

-- the people who can be talked to nearby, looked at now and then
local folk, folk_at = {}, -9
local function people()
    if os.clock() - folk_at < 1 then return folk end
    folk, folk_at = {}, os.clock()
    pcall(function ()
        local ent = AshitaCore:GetMemoryManager():GetEntity()
        local i = 0
        while i < 0x8FF do
            i = i == 0x3FF and 0x700 or i + 1   -- (0x400 to 0x6FF are players; from 0x700 on: people a server adds while it runs)
            local f = ent:GetSpawnFlags(i)
            if f and bit.band(f, 0x02) ~= 0 and bit.band(f, 0x10) == 0 and (ent:GetRenderFlags0(i) or 0) ~= 0 then
                local n = ent:GetName(i)
                if n and n:match('^%a') then folk[#folk + 1] = { ent:GetLocalPositionX(i), ent:GetLocalPositionY(i), n } end
            end
        end
    end)
    return folk
end
local function frame(dl, title, x, y, w, h, k)
    L.shadow(dl, x, y, w, h, k); L.frame(dl, 'glass/frame', x, y, w, h, 0.155, 0.16, 46 * k, 0.078, 0.96)
    if title then
        local tw = math.min(w - 20 * k, math.max(260 * k, L.width(title, 28 * k) + 110 * k))
        L.three(dl, 'glass/plaque', x + (w - tw) / 2, y - 44 * k, tw, 60 * k, 0.23, 0.85); L.text(dl, title, x + w / 2, y - 30 * k, 28 * k, L.WHITE, 0.5)
    end
end
function A.draw(dl, st, sw, sh, scale)
    A.st = st
    local q = A.open
    if not q then return end
    local now, up = os.clock(), false
    for _, n in ipairs({ 'menuwind', 'socialme' }) do local ok, w = pcall(vana.gameui.window, n); if ok and w and not w.closing then up = true end end
    if up then q.seen = now elseif now - q.seen > 0.4 then A.close('the menu closed'); return end
    if st.zone ~= q.here then A.close('another zone'); return end
    q.me = st.me
    local k = sh / 1080 * math.max(0.72, math.min(1.15, scale * 1.2))
    L.a = math.min(1, (now - q.made) / 0.2)
    dl:AddRectFilled({ 0, 0 }, { sw, sh }, L.rgba(0.01, 0.04, 0.10, 0.55), 0)
    -- the commands, or the list of areas
    local pw, rh, px, top = 380 * k, 48 * k, sw * 0.03, 120 * k
    local list = q.areas or ROWS
    local at, count = q.areas and q.at or q.row, math.min(#list, q.areas and 14 or #ROWS)
    if q.areas then q.first = math.max(1, math.min(#list - count + 1, math.max(at - count + 1, math.min(q.first, at)))) end
    local first = q.areas and q.first or 1
    frame(dl, q.areas and 'Areas' or 'Map', px, top, pw, count * rh + 44 * k, k)
    local hover, click, wheel, _, my = L.mouse('map rows', px, top + 22 * k, pw, count * rh)
    if q.areas and wheel ~= 0 then q.at = math.max(1, math.min(#list, q.at + (wheel > 0 and -3 or 3))) end
    if not q.pan then L.three(dl, 'glass/select', px - 10 * k, top + 22 * k + L.ease(q.areas and 'areas' or 'atlas', at - first, 24) * rh - 3 * k, pw + 20 * k, rh + 6 * k, 0.11, 1.38, 0.92 + 0.08 * math.sin(now * 4)) end
    local hit
    for i = first, math.min(#list, first + count - 1) do
        local ry = top + 22 * k + (i - first) * rh
        if hover and my >= ry and my < ry + rh then
            if i ~= at then L.image(dl, 'glass/row_pick', px + 14 * k, ry, pw - 28 * k, rh, 0.5) end
            if click then hit = i end
        end
        local s, size = list[i].name or list[i][1], 28 * k
        size = math.min(size, size * (pw - 76 * k) / math.max(1, L.width(s, size)))
        L.text(dl, s, px + 40 * k, ry + 8 * k, size, q.pan and i ~= 4 and L.GREY or q.areas and list[i].id == q.here and L.GOLD or i == at and L.WHITE or L.SOFT)
    end
    if q.areas and first > 1 then L.image(dl, 'glass/scroll_up', px + pw / 2 - 11 * k, top + 8 * k, 22 * k, 13 * k) end
    if q.areas and first + count - 1 < #list then L.image(dl, 'glass/scroll_down', px + pw / 2 - 11 * k, top + count * rh + 24 * k, 22 * k, 13 * k) end
    if hit then q.pan = nil; if q.areas then q.at = hit else q.row = hit end; A.act('select'); if A.open ~= q then L.a = 1; return end end
    -- the map
    local x, y = px + pw + 40 * k, top
    local w, h = sw * 0.97 - x, sh - top - 90 * k
    frame(dl, zone_name(q.zone), x, y, w, h, k)
    local ix, iy, iw, ih = x + 26 * k, y + 26 * k, w - 52 * k, h - 52 * k
    local tip
    if not q.tex then L.text(dl, 'There is no map of this area here.', x + w / 2, y + h / 2 - 16 * k, 30 * k, L.SOFT, 0.5)
    else
        local i = q.info
        q.shown = q.shown + (q.zoom - q.shown) * 0.2
        local z = math.min(iw / i[4], ih / i[5]) * q.shown
        q.px = z
        local over, _, turn, mx, my2 = L.mouse('map', ix, iy, iw, ih)
        local imgui = require('imgui')
        if turn ~= 0 then A.zoom(turn > 0 and 1.25 or 0.8) end
        if over and imgui.IsMouseDown and imgui.IsMouseDown(0) and q.u then
            if q.drag then q.u, q.v = q.u - (mx - q.drag[1]) / z, q.v - (my2 - q.drag[2]) / z end
            q.drag = { mx, my2 }
        else q.drag = nil end
        -- its edges stay at the panel's, and it stands in the middle where it's smaller
        local hw, hh = iw / z / 2, ih / z / 2
        q.u = hw * 2 >= i[4] and i[4] / 2 or math.max(hw, math.min(i[4] - hw, q.u or i[4] / 2))
        q.v = hh * 2 >= i[5] and i[5] / 2 or math.max(hh, math.min(i[5] - hh, q.v or i[5] / 2))
        local lx, ly = ix + iw / 2 - q.u * z, iy + ih / 2 - q.v * z
        local x0, y0, x1, y1 = math.max(ix, lx), math.max(iy, ly), math.min(ix + iw, lx + i[4] * z), math.min(iy + ih, ly + i[5] * z)
        dl:AddImage(q.tex.ptr, { x0, y0 }, { x1, y1 }, { (x0 - lx) / z / i[4], (y0 - ly) / z / i[5] }, { (x1 - lx) / z / i[4], (y1 - ly) / z / i[5] }, L.rgba(1, 1, 1, 1))
        local function mark(name, wx, wy, size, says)
            local u, v = spot(i, wx, wy)
            local cx, cy = lx + u * z, ly + v * z
            if cx < ix or cx > ix + iw or cy < iy or cy > iy + ih then return nil end
            L.image(dl, name, cx - size / 2, cy - size / 2, size, size)
            if says and over and math.abs(mx - cx) < size * 0.6 and math.abs(my2 - cy) < size * 0.6 then tip = { says, cx, cy } end
            return cx, cy
        end
        if q.zone == q.here then
            for _, p in ipairs(people()) do mark('markers/npc', p[1], p[2], 18 * k, p[3]) end
            for _, f in ipairs(M.enemies(200)) do mark('markers/enemy', f[1], f[2], 15 * k) end
            for _, m in ipairs(st.mates or {}) do mark('ui/map_ally', m.x, m.y, 24 * k, m.name) end
            if st.me then
                local cx, cy = mark('ui/map_player', st.me.x, st.me.y, 36 * k)
                if cx then
                    local a, r = st.me.heading or 0, 46 * k
                    dl:AddTriangleFilled({ cx, cy }, { cx + math.cos(a - 0.45) * r, cy + math.sin(a - 0.45) * r }, { cx + math.cos(a + 0.45) * r, cy + math.sin(a + 0.45) * r }, L.rgba(0.62, 1, 0.76, 0.34))
                end
            end
        end
        L.image(dl, 'ui/compass_n', x + w - 74 * k, y + 34 * k, 36 * k, 36 * k)
        L.text(dl, ('%d%%'):format(q.shown * 100 + 0.5), x + w - 40 * k, y + h - 58 * k, 24 * k, L.SOFT, 1)
        if tip then L.text(dl, tip[1], tip[2], tip[3] - 44 * k, 26 * k, L.GOLD, 0.5) end
    end
    local says = q.areas and 'Left and right jump twelve at a time.' or q.pan and ROWS[4][3] or ROWS[q.row][3]
    L.image(dl, 'glass/row_dark', sw * 0.18, 18 * k, sw * 0.64, 44 * k, 0.85)
    L.text(dl, says, sw / 2, 24 * k, 28 * k, L.WHITE, 0.5)
    L.a = 1
end
return A
