-- The big map: Map in the main menu opens it. The zone in engraved glass, you and your party on it, any other area's map,
-- and a way through to the game's own map for Wide Scan and your markers.
local L, S, M = require('mist.lib'), require('mist.list'), require('mist.minimap')
local K, G, W, PN = require('mist.marks'), require('mist.gamemap'), require('mist.way'), require('mist.pins')
local bit = require('bit')
local A = { open = nil }
local NEAR, FAR = 14, 1                          -- how close: times the size at which all of it fits
local index = M.index
local stick = require('mist.stick').new(function () return A.open ~= nil end)    -- (the right stick moves the map while it's up)

local function zone_name(z) local t = vana.gamedata.zones[z]; return t and t.name or 'Area ' .. z end
local function areas()
    if not A.list then
        A.list = {}
        for z in pairs(index) do local t = vana.gamedata.zones[z]; if t and (t.name or '') ~= '' then A.list[#A.list + 1] = { id = z, name = t.name } end end
        table.sort(A.list, function (a, b) if a.name ~= b.name then return a.name < b.name end return a.id < b.id end)
    end
    return A.list
end
local function opt() return A.o or {} end
local function sheet(q)                          -- the picture itself: the game's own, or ours
    q.tex, q.info, q.real = nil, nil, false
    if opt().real and q.levels[q.level] then
        local ok, t = pcall(G.sheet, q.zone, q.levels[q.level])
        if ok and t then q.tex, q.info, q.real = t.tex, t.info, true end
    end
    if not q.tex then q.info = index[q.zone]; if q.info then local ok, t = pcall(L.load, 'maps\\' .. q.zone .. '.png'); q.tex = ok and t or nil end end
end
local function picture(q, z)                     -- (a zone's picture is big: only the one that's shown is kept)
    if q.zone == z then return end
    q.zone, q.u, q.v, q.zoom, q.shown, q.mark, q.want = z, nil, nil, FAR, FAR, nil, nil
    local ok, l = pcall(G.levels, z)
    q.levels, q.level = ok and l or {}, 1
    if z == q.here and G.entry and G.zone == z then for i, e in ipairs(q.levels) do if e.floor == G.entry.floor then q.level = i end end end
    sheet(q)
end
local function spot(i, x, y) return (x - i[1]) * i[3], (i[2] - y) * i[3] end      -- a place in the world, on the picture
local function center(q, me)
    if q.info and me and q.zone == q.here then q.u, q.v = spot(q.info, me.x, me.y); q.want = { q.u, q.v } end
end

-- a list in place of the commands: each row has a name, and what choosing it does
local function open(q, title, says, list, at)
    q.back_to = q.back_to or {}
    if q.areas then q.back_to[#q.back_to + 1] = { q.areas, q.title, q.says, q.at } end
    q.areas, q.title, q.says, q.at, q.first, q.live = list, title, says, at or 1, 1, nil
end
local function shut(q) q.areas, q.back_to, q.live = nil, nil, nil end
local function go_to(q, p)                       -- a mark's area, with the mark in the middle
    picture(q, p.zone)
    if q.info then
        if q.real then                           -- (the first level that has the spot on it)
            for i = 1, #q.levels do
                q.level = i; sheet(q)
                local u, v = spot(q.info, p.x, p.y)
                if u >= 0 and v >= 0 and u <= q.info[4] and v <= q.info[5] then break end
            end
        end
        q.u, q.v = spot(q.info, p.x, p.y); q.zoom = math.max(q.zoom, 2.5); q.want = { q.u, q.v }
    end
    q.mark = p
end
-- leading there, with Wayfarer: what it says about the way, kept up to date while the list is open
local function led(list, q)
    local n = W.now
    for i, s in ipairs(n and n.steps or {}) do
        local z = s[1]
        list[#list + 1] = { name = i .. '. ' .. zone_name(z) .. (s[2] and s[3] and ': ' .. tostring(s[3]) or ''), gold = i == 1, act = function () picture(q, z) end }
    end
end
local function watch(q, make)                    -- (made anew when Wayfarer has an answer)
    q.live = function () local list, says = make(); q.areas, q.says = list, says or q.says; q.at = math.min(q.at, #list) end
    q.live_at = W.version; q.live()
end
local function one(q, s, p)
    go_to(q, p)
    open(q, p.what, '', {})
    watch(q, function ()
        local n = W.now
        local mine = n and n.zone == p.zone and n.x and math.abs(n.x - p.x) < 1 and math.abs(n.y - p.y) < 1
        local list = { mine and { name = 'Stop leading me', act = W.stop } or { name = 'Lead me there', act = function () W.go(s.name, { p }) end }, { name = 'Show it again', act = function () go_to(q, p) end } }
        if mine then led(list, q) end
        return list, W.trouble() or mine and (#(n.steps or {}) > 0 and 'The areas on the way, in order. Pick one to see its map.' or 'Follow the line.') or 'An arrow, a line on the ground and the way on the maps, by Wayfarer.'
    end)
end
local function places(q, s)
    local list, left = {}, {}
    K.count(s)
    for _, p in ipairs(s.places) do if not p.done then left[#left + 1] = p end end
    if #left > 1 then list[1] = { name = 'Lead me to the nearest', act = function ()
        W.go(s.name, left)
        open(q, s.name, '', {})
        watch(q, function () local l = { { name = W.now and 'Stop leading me' or 'Lead me to the nearest', act = function () if W.now then W.stop() else W.go(s.name, left) end end } }; led(l, q)
            return l, W.trouble() or W.now and ('To %s, %s.'):format(tostring(W.now.name), zone_name(W.now.zone)) or 'Asking Wayfarer...' end)
    end } end
    for _, p in ipairs(s.places) do list[#list + 1] = { name = zone_name(p.zone) .. ': ' .. p.what, done = p.done, gold = p.zone == q.here, act = function () one(q, s, p) end } end
    open(q, s.name, 'Pick one to see it on its map, and to be led there.', list)
end
local function quests(q)
    local list = {}
    for _, s in ipairs(K.open()) do
        local n, of = K.count(s)
        local here = false
        for _, p in ipairs(s.places) do here = here or p.zone == q.here and not p.done end
        list[#list + 1] = { name = s.name, value = n > 0 and ('%d/%d'):format(n, of) or nil, gold = here, act = function () places(q, s) end }
    end
    if W.now then table.insert(list, 1, { name = 'Stop: ' .. tostring(W.now.name), act = function () W.stop(); table.remove(q.areas, 1) end }) end
    if #list == 0 then list[1] = { name = K.heard and 'None with a known place' or 'Change areas once first', act = function () shut(q) end } end
    open(q, 'Quest places', K.heard and 'Gold: it has a place in the area you are in.' or 'The game only says what you have open when you log in or change areas.', list)
end
local function layers(q)
    local list = {}
    for i, l in ipairs(K.LAYERS) do list[i] = { name = l[2], check = function () return opt()[l[1]] end, act = function () opt()[l[1]] = not opt()[l[1]]; if A.changed then A.changed() end end } end
    open(q, 'Show', 'Confirm turns one on or off.', list)
end

-- your own pins: the list, one of them, and putting a new one down
local pins
local function pin(q, p)
    go_to(q, p)
    open(q, p.name, '', {})
    local function back() shut(q); pins(q); pin(q, p) end        -- (made anew: its name or colour is another now)
    local s, me = { name = p.name }, { zone = p.zone, x = p.x, y = p.y, z = p.z, what = p.name }
    watch(q, function ()
        local n = W.now
        local mine = n and n.zone == p.zone and n.x and math.abs(n.x - p.x) < 1 and math.abs(n.y - p.y) < 1
        local list = { mine and { name = 'Stop leading me', act = W.stop } or { name = 'Lead me there', act = function () W.go(s.name, { me }) end },
            { name = 'Show it again', act = function () go_to(q, p) end },
            { name = 'Name', act = function ()
                local t = {}
                for i, w in ipairs(PN.NAMES) do t[i] = { name = w, gold = w == p.name, act = function () PN.name(p, w); back() end } end
                open(q, 'Name', 'Pick one. For your own words: /mist, Map, My pins, or stand near it and type /mist pin name and a note.', t)
            end },
            { name = 'Colour', act = function ()
                local t, at = {}, 1
                for i, c in ipairs(PN.COLORS) do if c[1] == p.color then at = i end; t[i] = { name = c[2], pic = 'markers/pin_' .. c[1], gold = c[1] == p.color, act = function () PN.paint(p, c[1]); back() end } end
                open(q, 'Colour', 'Pick one.', t, at)
            end },
            { name = 'Take it away', act = function () PN.drop(p); q.gone = p; q.mark = nil; shut(q); pins(q) end } }
        if mine then led(list, q) end
        return list, W.trouble() or mine and 'Follow the line.' or 'Lead me there needs the Wayfarer add-on.'
    end)
end
local function put(q, x, y, z)                   -- a new one, and straight on to what can be done with it
    local p, why = PN.add(q.zone, x, y, z)
    shut(q); pins(q)
    if p then pin(q, p) else q.says = why:sub(1, 1):upper() .. why:sub(2) end
end
function pins(q)
    local t, zone = PN.sorted(q.zone)
    local list = {}
    if q.zone == q.here and q.me then list[1] = { name = 'New pin where I stand', act = function () put(q, q.me.x, q.me.y, q.me.z) end } end
    list[#list + 1] = { name = 'New pin, pick the spot', act = function () shut(q); q.pan = 'pin'; q.zoom = math.max(q.zoom, 4) end }
    if q.gone then local p = q.gone; list[#list + 1] = { name = 'Put "' .. p.name .. '" back', act = function () q.gone = nil; PN.back(p); shut(q); pins(q); pin(q, p) end } end
    for _, p in ipairs(t) do list[#list + 1] = { name = p.zone == q.zone and p.name or zone(p) .. ': ' .. p.name, gold = p.zone == q.zone, pic = 'markers/pin_' .. p.color, act = function () pin(q, p) end } end
    open(q, 'My pins', #t > 0 and 'Gold: on this map. With a mouse, right click the map to put one down there.' or 'None yet. With a mouse, right click the map to put one down there.', list)
end

local ROWS = {
    { 'Closer', function (q) A.zoom(1.5) end, 'Zoom in. Right does this from any row.' },
    { 'Farther', function (q) A.zoom(1 / 1.5) end, 'Zoom out. Left does this from any row.' },
    { 'Find me', function (q) picture(q, q.here); q.zoom = math.max(q.zoom, 4); center(q, q.me) end, 'Back to where you stand.' },
    { 'Look around', function (q) q.pan = true end, 'Move the map with the directions or the right stick. Confirm or cancel when done.' },
    { 'Quest places', quests, 'Where your open quests and missions take you, in any area.' },
    { 'Other areas', function (q) local list, at = areas(), 1; for i, a in ipairs(list) do if a.id == q.zone then at = i end end; open(q, 'Areas', 'Left and right jump twelve at a time.', list, at) end, 'Pick any area to see its map.' },
    { 'What it shows', layers, 'Turn quests, ways out, shops and the rest on or off.' },
    { 'Picture', function (q)
        if opt().real and q.real and q.level < #q.levels then q.level = q.level + 1; sheet(q)
        else opt().real = not opt().real; q.level = 1; sheet(q); if A.changed then A.changed() end end
        q.u, q.v, q.zoom, q.shown, q.want = nil, nil, FAR, FAR, nil
    end, "The game's own map, each of its levels, or Mistglass's." },
    { 'My pins', function (q) q.gone = nil; pins(q) end, 'Your own marks, with a note. Put one down, change it, or be led to it.' },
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
    if q.areas then local b = q.back_to and table.remove(q.back_to); if b then q.areas, q.title, q.says, q.at = b[1], b[2], b[3], b[4]; q.first, q.live = 1, nil else shut(q) end elseif q.pan then q.pan = nil else A.close(); S.acted = os.clock() end
end
local STEP = { up = { 0, -1 }, down = { 0, 1 }, left = { -1, 0 }, right = { 1, 0 } }
function A.act(what)
    local q = A.open
    if not q then return end
    if q.areas then
        local n = #q.areas
        if n == 0 then shut(q)
        elseif what == 'up' then q.at = (q.at - 2) % n + 1 elseif what == 'down' then q.at = q.at % n + 1
        elseif what == 'left' then q.at = math.max(1, q.at - 12) elseif what == 'right' then q.at = math.min(n, q.at + 12)
        else local r = q.areas[q.at]; if r.act then r.act() else shut(q); picture(q, r.id) end end
    elseif q.pan then
        local s = STEP[what]
        if not s then
            local new = q.pan == 'pin' and q.info and q.u
            q.pan = nil
            if new then put(q, q.u / q.info[3] + q.info[1], q.info[2] - q.v / q.info[3]) end
        elseif q.info and q.u and q.px then q.u, q.v = q.u + s[1] * 90 / q.px, q.v + s[2] * 90 / q.px end
    elseif what == 'up' then q.row = (q.row - 2) % #ROWS + 1 elseif what == 'down' then q.row = q.row % #ROWS + 1
    elseif what == 'left' then A.zoom(1 / 1.5) elseif what == 'right' then A.zoom(1.5)
    else ROWS[q.row][2](q) end
end
function A.show(host, id)
    if A.open or not A.st or not A.st.zone then return end
    local q = { row = 1, host = host, row_id = id, ids = {}, made = os.clock(), seen = os.clock(), here = A.st.zone, back = A.back }
    A.open, S.modal = q, q
    stick.clear()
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
-- the squares a guide means with (H-6), on our own picture: where the game's map has them. With several maps in one area it isn't clear whose.
function A.grid(dl, q, lx, ly, z, b, k)
    if #q.levels ~= 1 then return end
    local e, i = q.levels[1], q.info
    local s = e.scale / 5
    local function at(c, r) local u, v = spot(i, (e.x + 16 + 32 * c) / s, -(e.y + 16 + 32 * r) / s); return lx + u * z, ly + v * z end
    local line, size = L.rgba(0.62, 0.90, 1, 0.16), 20 * k
    local x0, y0 = at(0, 0); local x1, y1 = at(15, 15)
    local top, bottom, left, right = math.max(y0, b[2]), math.min(y1, b[4]), math.max(x0, b[1]), math.min(x1, b[3])
    if bottom <= top or right <= left then return end
    for n = 0, 15 do
        local cx, cy = at(n, n)
        local nx, ny = at(n + 1, n + 1)
        if cx >= left - 1 and cx <= right + 1 then dl:AddLine({ cx, top }, { cx, bottom }, line, 1) end
        if cy >= top - 1 and cy <= bottom + 1 then dl:AddLine({ left, cy }, { right, cy }, line, 1) end
        local mx, my = (cx + nx) / 2, (cy + ny) / 2
        if n < 15 and mx > left + size and mx < right - size then L.text(dl, string.char(65 + n), mx, math.max(top, b[2]) + 2 * k, size, L.SOFT, 0.5) end
        if n < 15 and my > top + size and my < bottom - size then L.text(dl, tostring(n + 1), left + 5 * k, my - size / 2, size, L.SOFT) end
    end
end
-- the marks: what is less important first, so that quests lie on top; a name is only written where there is room for it
function A.marks(dl, q, lx, ly, z, b, k, mx, my, hover)
    local taken, late, now = {}, {}, os.clock()
    local me = q.zone == q.here and q.me
    local function free(x0, y0, x1, y1)
        for _, t in ipairs(taken) do if x0 < t[3] and x1 > t[1] and y0 < t[4] and y1 > t[2] then return false end end
        taken[#taken + 1] = { x0, y0, x1, y1 }
        return true
    end
    local function put(m, name, size, gold)
        local u, v = spot(q.info, m.x, m.y)
        local cx, cy = lx + u * z, ly + v * z
        local pic, s = K.picture(m)
        s = s * k
        local foot = m.kind == 'pin' and s / 2 or 0                -- (a pin stands on its place)
        cy = cy - foot
        if cx < b[1] or cx > b[3] or cy < b[2] or cy > b[4] then return end
        local picked = q.mark and (m.pin and q.mark == m.pin or m.kind == 'quest') and q.mark.key == m.key and q.mark.x == m.x and q.mark.y == m.y
        if picked then local r = s * (0.75 + 0.18 * math.sin(now * 4)); dl:AddCircleFilled({ cx, cy }, r, L.rgba(1, 0.85, 0.35, 0.35), 32) end
        L.image(dl, pic, cx - s / 2, cy - s / 2, s, s, m.done and 0.45 or 1)
        if m.done then K.tick(dl, cx, cy, s * 0.9) end
        if name then
            local w = L.width(name, size) / 2
            local nx, ny = math.max(b[1] + w + 4 * k, math.min(b[3] - w - 4 * k, cx)), math.min(b[4] - size, cy + s / 2 + (foot > 0 and 2 * k or 0))      -- (a name stays inside the frame)
            if picked or free(nx - w, ny, nx + w, ny + size) then L.text(dl, name, nx, ny, size, m.done and L.GREY or gold and L.GOLD or L.WHITE, 0.5) end
        end
        if mx and math.abs(mx - cx) < s * 0.55 and math.abs(my - cy) < s * 0.55 then
            local up = me and me.z and m.z and m.z - me.z or 0       -- (the game counts height downwards)
            hover({ m.name .. (m.done and ', done' or '') .. (up < -10 and ', above you' or up > 10 and ', below you' or ''), cx, cy, m })
        end
    end
    local list = K.zone(q.zone, opt())
    for _, m in ipairs(list) do if m.kind == 'quest' then late[#late + 1] = m end end
    for _, m in ipairs(late) do                  -- (their names get their room first, though they are drawn last)
        local u, v = spot(q.info, m.x, m.y); local s = 34 * k
        m.says = m.quest
        local w = L.width(m.says, 25 * k) / 2
        if not free(lx + u * z - w, ly + v * z + s / 2, lx + u * z + w, ly + v * z + s / 2 + 25 * k) then m.says = nil end
    end
    for _, m in ipairs(list) do
        if m.kind ~= 'quest' and m.kind ~= 'pin' then
            local t = K.KIND[m.kind]
            put(m, (t and t[4] or q.shown >= 2.5) and (m.kind == 'start' and m.quest or m.name:gsub('^Shop: ', '')) or nil, 23 * k)
        end
    end
    for _, m in ipairs(late) do local s = m.says; taken = {}; put(m, s, 25 * k, true) end
    for _, m in ipairs(list) do if m.kind == 'pin' then put(m, m.name, 24 * k) end end
end
function A.draw(dl, st, sw, sh, scale, o)
    A.st, A.o = st, o
    local w = A.open
    if w and w.live then
        local late = W.asked ~= nil and os.clock() - W.asked > 2
        if w.live_at ~= W.version or w.late ~= late then w.live_at, w.late = W.version, late; w.live() end
    end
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
    frame(dl, q.areas and q.title or 'Map', px, top, pw, count * rh + 44 * k, k)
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
        local r, room = list[i], pw - 76 * k
        local s, size = r.name or r[1], 28 * k
        if r.pic then L.image(dl, r.pic, px + pw - 56 * k, ry + 8 * k, 30 * k, 30 * k); room = room - 30 * k end
        if r.check then L.text(dl, r.check() and 'On' or 'Off', px + pw - 30 * k, ry + 10 * k, 24 * k, r.check() and L.GOLD or L.GREY, 1); room = room - 50 * k
        elseif r.value then L.text(dl, r.value, px + pw - 30 * k, ry + 10 * k, 24 * k, L.SOFT, 1); room = room - 50 * k
        elseif r.done then K.tick(dl, px + pw - 40 * k, ry + rh / 2, 22 * k); room = room - 30 * k end
        size = math.min(size, size * room / math.max(1, L.width(s, size)))
        L.text(dl, s, px + 40 * k, ry + 8 * k, size, q.pan and i ~= 4 and L.GREY or r.done and L.GREY or q.areas and (r.gold or r.id and r.id == q.here) and L.GOLD or i == at and L.WHITE or L.SOFT)
    end
    if q.areas and first > 1 then L.image(dl, 'glass/scroll_up', px + pw / 2 - 11 * k, top + 8 * k, 22 * k, 13 * k) end
    if q.areas and first + count - 1 < #list then L.image(dl, 'glass/scroll_down', px + pw / 2 - 11 * k, top + count * rh + 24 * k, 22 * k, 13 * k) end
    if hit then q.pan = nil; if q.areas then q.at = hit else q.row = hit end; A.act('select'); if A.open ~= q then L.a = 1; return end end
    -- the map
    local x, y = px + pw + 40 * k, top
    local w, h = sw * 0.97 - x, sh - top - 90 * k
    frame(dl, zone_name(q.zone) .. (q.real and #q.levels > 1 and (', level %d of %d'):format(q.level, #q.levels) or ''), x, y, w, h, k)
    local ix, iy, iw, ih = x + 26 * k, y + 26 * k, w - 52 * k, h - 52 * k
    local tip
    if not q.tex then L.text(dl, 'There is no map of this area here.', x + w / 2, y + h / 2 - 16 * k, 30 * k, L.SOFT, 0.5)
    else
        local i = q.info
        q.shown = q.shown + (q.zoom - q.shown) * 0.2
        local z = math.min(iw / i[4], ih / i[5]) * q.shown
        q.px = z
        local over, press, turn, mx, my2, other = L.mouse('map', ix, iy, iw, ih)
        local imgui = require('imgui')
        if turn ~= 0 then A.zoom(turn > 0 and 1.25 or 0.8) end
        if over and imgui.IsMouseDown and imgui.IsMouseDown(0) and q.u then
            if q.drag then q.u, q.v = q.u - (mx - q.drag[1]) / z, q.v - (my2 - q.drag[2]) / z end
            q.drag = { mx, my2 }
        else q.drag = nil end
        local sx, sy = stick.read()
        local dt = math.min(0.1, now - (q.moved_at or now))
        q.moved_at = now
        if (sx ~= 0 or sy ~= 0) and q.u then q.want = nil; q.u, q.v = q.u + sx * 1300 * k * dt / z, q.v + sy * 1300 * k * dt / z end
        -- (on its way closer, what it goes to stays the middle)
        if q.want then if q.drag or q.pan then q.want = nil else q.u, q.v = q.want[1], q.want[2]; if math.abs(q.shown - q.zoom) < 0.02 then q.want = nil end end end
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
        local inside = { ix, iy, ix + iw, iy + ih }
        if opt().grid and not q.real then A.grid(dl, q, lx, ly, z, inside, k) end
        if opt().way ~= false then
            for pass = 1, 2 do W.line(q.zone, function (x0, y0, x1, y1)
                local u0, v0 = spot(q.info, x0, y0); local u1, v1 = spot(q.info, x1, y1)
                u0, v0, u1, v1 = lx + u0 * z, ly + v0 * z, lx + u1 * z, ly + v1 * z
                if math.min(u0, u1) > ix and math.max(u0, u1) < ix + iw and math.min(v0, v1) > iy and math.max(v0, v1) < iy + ih then
                    dl:AddLine({ u0, v0 }, { u1, v1 }, pass == 1 and L.rgba(0.05, 0.05, 0.10, 0.75) or L.rgba(1, 0.62, 0.16, 1), (pass == 1 and 8 or 4) * k)
                end
            end) end
        end
        A.marks(dl, q, lx, ly, z, inside, k, over and mx, my2, function (t) tip = t end)
        if q.zone == q.here then
            for _, p in ipairs(opt().people and people() or {}) do mark('markers/npc', p[1], p[2], 18 * k, p[3]) end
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
        if q.pan == 'pin' then                   -- where the pin comes down
            local cx, cy, r = ix + iw / 2, iy + ih / 2, 20 * k
            for pass = 1, 2 do
                local c, t = pass == 1 and L.rgba(0.02, 0.05, 0.10, 0.9) or L.rgba(1, 0.85, 0.35, 1), (pass == 1 and 7 or 3) * k
                for _, s in ipairs({ -1, 1 }) do dl:AddLine({ cx + s * 6 * k, cy }, { cx + s * r, cy }, c, t); dl:AddLine({ cx, cy + s * 6 * k }, { cx, cy + s * r }, c, t) end
            end
            L.image(dl, 'markers/pin_gold', cx - 18 * k, cy - 36 * k - math.abs(math.sin(now * 3)) * 6 * k, 36 * k, 36 * k, 0.85)
        end
        if over and (press or other) then        -- a pin under the mouse: what can be done with it. Right click anywhere else: a new one there
            local m = tip and tip[4]
            if m and m.pin then q.pan, q.drag = nil, nil; shut(q); pins(q); pin(q, m.pin)
            elseif other then q.pan = nil; put(q, (mx - lx) / z / i[3] + i[1], i[2] - (my2 - ly) / z / i[3]) end
        end
        L.image(dl, 'ui/compass_n', x + w - 74 * k, y + 34 * k, 36 * k, 36 * k)
        L.text(dl, ('%d%%'):format(q.shown * 100 + 0.5), x + w - 40 * k, y + h - 58 * k, 24 * k, L.SOFT, 1)
        if tip then L.text(dl, tip[1], tip[2], tip[3] - 44 * k, 26 * k, L.GOLD, 0.5) end
    end
    local says = q.areas and q.says or q.pan == 'pin' and 'Move the map until the cross is on the spot. Confirm puts the pin there, cancel does not.' or q.pan and 'Move the map with the directions or the right stick. Confirm or cancel when done.' or ROWS[q.row][3]
    L.image(dl, 'glass/row_dark', sw * 0.18, 18 * k, sw * 0.64, 44 * k, 0.85)
    L.text(dl, says, sw / 2, 24 * k, 28 * k, L.WHITE, 0.5)
    L.a = 1
end
return A
