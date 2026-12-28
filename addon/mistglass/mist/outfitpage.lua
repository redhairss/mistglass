-- The Outfits page: your outfits on the left, the pieces of one on the right, and you in the middle, dressed in it.
local imgui = require('imgui')
local L, K, O, E = require('mist.lib'), require('mist.keys'), require('mist.outfits'), require('mist.equip')
local P = { open = nil }
local SHOWN, SURE = 11, 4
local ACTS = { 'job', 'name', 'copy', 'drop' }
local keys

function P.show()
    if P.open or not O.data then return end
    if E.open then E.close('outfits') end
    local _, n = O.find(O.data.on)
    local q = { row = n and n + 1 or 1, top = 1, made = os.clock() }
    P.open, O.note = q, nil
    if keys then keys.clear() end
    local ok, why = pcall(E.camera_on, q)
    if not ok then vana.log('mistglass outfits: ' .. tostring(why)) end
end
function P.close()
    local q = P.open
    if not q then return end
    P.open = nil
    pcall(E.camera_off, q)
end
local function rows() return #O.data.list + 2 end                           -- your real gear, the outfits, a new one
function P.chosen() local q = P.open; return q and O.data.list[q.row - 1] or nil end
local function sure(what)                                                   -- true the second time within a few seconds
    local q = P.open
    if q.sure == what and os.clock() < q.sure_until then q.sure = nil; return true end
    q.sure, q.sure_until = what, os.clock() + SURE
end
local function is_sure(what) local q = P.open; return q.sure == what and os.clock() < q.sure_until end
local function type_name(o) P.open.type = { box = { o.name }, of = o, focus = true } end
local function made(o, why)
    if not o then O.say(why); return end
    local q, _, n = P.open, O.find(o.name)
    q.row, q.side, q.item = n + 1, true, 1
    O.wear(o)
end
local function choose()                                                     -- the row of the left list
    local q, o = P.open, P.chosen()
    if o then O.wear(o) elseif q.row == 1 then O.off() else made(O.new()) end
end
local function pieces(n)
    local q, o, s = P.open, P.chosen(), O.SLOTS[n]
    local list, now = O.pieces(s[2]), o.pieces[s[1]]
    q.list, q.at, q.first = list, 1, 1
    for i, e in ipairs(list) do if e.own and now == nil or e.id == now and now ~= nil then q.at = i end end
end
local function act(what)
    local q, o = P.open, P.chosen()
    if what == 'job' then O.for_job(o, O.data.jobs[O.job() or ''] ~= o.name)
    elseif what == 'name' then type_name(o)
    elseif what == 'copy' then made(O.copy(o))
    elseif sure('drop ' .. o.name) then O.drop(o); q.side = nil; q.row = math.max(1, q.row - 1) end
end
local function go(n) if n <= #O.SLOTS then pieces(n) else act(ACTS[n - #O.SLOTS]) end end
local function put(i) local q = P.open; q.at = i; O.put(P.chosen(), O.SLOTS[q.item][1], q.list[i]) end

function P.press(what)
    local q = P.open
    if not q or q.type or os.clock() - q.made < 0.25 or os.clock() - (q.typed or -9) < 0.2 then return end
    if q.list then
        local n = #q.list
        if what == 'up' then q.at = (q.at - 2) % n + 1 elseif what == 'down' then q.at = q.at % n + 1
        elseif what == 'left' then q.at = math.max(1, q.at - 8) elseif what == 'right' then q.at = math.min(n, q.at + 8)
        elseif what == 'select' then put(q.at) elseif what == 'back' then q.list = nil end
    elseif q.side then
        local n = #O.SLOTS + #ACTS
        if what == 'up' then q.item = (q.item - 2) % n + 1 elseif what == 'down' then q.item = q.item % n + 1
        elseif what == 'left' or what == 'back' then q.side = nil
        elseif what == 'select' then go(q.item) end
    elseif what == 'up' then q.row = (q.row - 2) % rows() + 1 elseif what == 'down' then q.row = q.row % rows() + 1
    elseif what == 'right' then if P.chosen() then q.side, q.item = true, q.item or 1 end
    elseif what == 'select' then choose()
    elseif what == 'back' then P.close() end
end
function P.events()
    E.outfits = P.show
    keys = K.new(function () return P.open ~= nil and not P.open.type and os.clock() - (P.drawn or -99) < 0.3 end, P.press, { up = true, down = true, left = true, right = true, select = true, back = true })
    local function typing() return P.open and P.open.type end
    vana.on('key_data', function (e)                                        -- (a name being typed doesn't reach the game; Escape leaves it as it was)
        if not typing() or not e.down then return end
        if e.key == 0x01 then P.open.type, P.open.typed = nil, os.clock() end
        return true
    end)
    vana.on('key_state', function (e) if typing() then pcall(function () local all = require('ffi').cast('uint8_t*', e.data_raw); for i = 0, 255 do all[i] = 0 end end) end end)
    vana.on('unload', P.close)
end

-- drawing ----------------------------------------------------------------------------------------------------------------
local INPUT = 1 + 2 + 4 + 8 + 16 + 32 + 128 + 256
local function name_box(q, x, y, w, h)
    local t, done = q.type, nil
    imgui.SetNextWindowPos({ x, y }, 1); imgui.SetNextWindowSize({ w, h }, 1)
    imgui.PushStyleVar(ImGuiStyleVar_WindowPadding, { 0, 0 })
    imgui.PushStyleColor(7, { 0.02, 0.12, 0.22, 0.98 }); imgui.PushStyleColor(0, { 0.95, 0.98, 1, 1 })
    if imgui.Begin('Mistglass outfit name', { true }, INPUT) then
        if t.focus then t.focus = nil; imgui.SetKeyboardFocusHere() end
        imgui.PushItemWidth(w)
        done = L.typed('##mistoutfit', t.box, O.LONG + 1)
        imgui.PopItemWidth()
        if t.live and not imgui.IsItemActive() and not done then done = true end      -- (a click elsewhere keeps what was typed)
        if imgui.IsItemActive() then t.live = true end
    end
    imgui.End(); imgui.PopStyleColor(2); imgui.PopStyleVar(1)
    if done then
        q.type, q.typed = nil, os.clock()
        if t.box[1] ~= t.of.name then local ok, why = O.rename(t.of, t.box[1]); if not ok then O.say(why) end end
    end
end
local function help(q)
    if O.note and os.clock() - O.note.at < 6 then return O.note.text end
    local o, s = P.chosen(), O.SLOTS[q.item or 1]
    if q.type then return 'Type a name, then press Enter.' end
    if q.list then
        local e = q.list[q.at]
        if e.own then return 'What you really wear there shows.' elseif e.id == 0 then return 'Nothing shows there, whatever you wear.' end
        local i = L.itemdata(e.id, true)
        return i and (i.description or ''):gsub('%s+', ' ') or e.name
    end
    if q.side and o then
        if not s then
            local a = ACTS[q.item - #O.SLOTS]
            return a == 'job' and 'This outfit goes on by itself whenever you change to this job.' or a == 'name' and 'Give it another name.' or a == 'copy' and 'A second one to change, this one stays.' or 'Gone for good. It takes two presses.'
        end
        return s[2] <= 2 and 'A weapon can only look like another one of its own kind.' or 'Pick what shows there.'
    end
    return o and 'Confirm wears it. Right changes its pieces.' or q.row == 1 and 'No outfit: you look like what you wear.' or 'A new outfit, from the armor you wear now.'
end
local function box(dl, t, x, y, w, h, k)
    L.shadow(dl, x, y, w, h, k); L.frame(dl, 'glass/frame', x, y, w, h, 0.155, 0.16, 46 * k, 0.078, 0.94)
    L.three(dl, 'glass/plaque', x + 44 * k, y - 44 * k, w - 88 * k, 60 * k, 0.23, 0.85)
    L.text(dl, L.cut(t, 28 * k, w - 170 * k), x + w / 2, y - 30 * k, 28 * k, L.WHITE, 0.5)
end
function P.draw(dl, st, sw, sh, scale)
    local q = P.open
    if not q then return end
    local now = os.clock()
    P.drawn = now
    if keys then keys.tick() end
    q = P.open
    if not q then return end
    local ok, why = pcall(E.camera, q, sh)
    if not ok then vana.log('mistglass outfits: camera, ' .. tostring(why)); E.camera_off(q) end
    q.row = math.max(1, math.min(rows(), q.row))
    local o = P.chosen()
    if not o then q.side, q.list, q.type = nil, nil, nil end
    local k = sh / 1080 * math.max(0.72, math.min(1.15, scale * 1.2))
    L.a = math.min(1, (now - q.made) / 0.25)
    local dark, none = L.rgba(0.01, 0.04, 0.10, 0.66), L.rgba(0.01, 0.04, 0.10, 0)
    dl:AddRectFilledMultiColor({ 0, 0 }, { sw * 0.36, sh }, dark, none, none, dark)
    dl:AddRectFilledMultiColor({ sw * 0.64, 0 }, { sw, sh }, none, dark, dark, none)
    local w, lh, rh, ah = 460 * k, 48 * k, 58 * k, 42 * k
    local full = #O.SLOTS * rh + #ACTS * ah + 60 * k
    local y = math.max(80 * k, (sh - full) / 2)
    local x1, x2 = sw * 0.045, sw * 0.955 - w
    local hits, places = {}, {}
    local function hit(x, hy, hw, hh, fn) hits[#hits + 1] = { x, hy, x + hw, hy + hh, fn } end
    local mx, my = imgui.GetMousePos()
    mx, my = mx or -1, my or -1
    local function over(x, oy, ow, oh) return not q.type and mx >= x and mx < x + ow and my >= oy and my < oy + oh end
    local function bar(x, ry, h, soft) L.three(dl, 'glass/select', x - 10 * k, ry - 3 * k, w + 20 * k, h + 6 * k, 0.11, 1.38, soft and 0.6 or 0.92 + 0.08 * math.sin(now * 4)) end
    local function row_pick(x, ry, h) if over(x, ry, w, h) then L.image(dl, 'glass/row_pick', x + 14 * k, ry, w - 28 * k, h, 0.5) end end
    local function arrows(x, first, n, h) if first > 1 then L.image(dl, 'glass/scroll_up', x + w / 2 - 11 * k, y + 8 * k, 22 * k, 13 * k) end if first + SHOWN - 1 < n then L.image(dl, 'glass/scroll_down', x + w / 2 - 11 * k, y + h - 21 * k, 22 * k, 13 * k) end end

    -- the left side: the outfits, or the pieces for a slot
    local n = q.list and #q.list or rows()
    local count = math.min(n, SHOWN)
    local h = count * lh + 44 * k
    local at = q.list and q.at or q.row
    local first = math.max(1, math.min(n - count + 1, math.max(at - count + 1, math.min(q.list and q.first or q.top, at))))
    if q.list then q.first = first else q.top = first end
    box(dl, q.list and O.SLOTS[q.item][3] or 'Outfits', x1, y, w, h, k)
    bar(x1, y + 22 * k + (at - first) * lh, lh, q.side and not q.list)
    for i = first, first + count - 1 do
        local ry = y + 22 * k + (i - first) * lh
        if i ~= at then row_pick(x1, ry, lh) end
        local col = i == at and L.WHITE or L.SOFT
        if q.list then
            local e = q.list[i]
            local now_on = o.pieces[O.SLOTS[q.item][1]]
            if e.id == 0 then L.image(dl, 'menu/exit', x1 + 50 * k, ry + 7 * k, 34 * k, 34 * k) elseif e.own then L.image(dl, 'menu/equipment', x1 + 50 * k, ry + 7 * k, 34 * k, 34 * k) else L.item(dl, e.id, x1 + 50 * k, ry + 6 * k, 36 * k) end
            L.text(dl, L.cut(e.name, 28 * k, w - 220 * k), x1 + 98 * k, ry + 8 * k, 28 * k, col)
            if e.own and now_on == nil or e.id and e.id == now_on then L.text(dl, 'On', x1 + w - 54 * k, ry + 11 * k, 23 * k, L.GOLD, 1) elseif e.level then L.text(dl, 'Lv ' .. e.level, x1 + w - 54 * k, ry + 11 * k, 23 * k, L.SOFT, 1) end
            hit(x1, ry, w, lh, function () put(i) end)
        else
            local f = O.data.list[i - 1]
            local on = f and f.name == O.data.on or i == 1 and O.data.on == ''
            local jobs = f and table.concat(O.jobs_of(f), ' ') or ''
            if on then jobs = 'On' .. (jobs ~= '' and '  ' .. jobs or '') end
            jobs = L.cut(jobs, 22 * k, 150 * k)
            L.text(dl, L.cut(i == 1 and 'My real gear' or f and f.name or 'New outfit', 28 * k, w - 118 * k - L.width(jobs, 22 * k)), x1 + 50 * k, ry + 8 * k, 28 * k, i == rows() and i ~= at and L.GOLD or col)
            L.text(dl, jobs, x1 + w - 50 * k, ry + 12 * k, 22 * k, on and L.GOLD or L.SOFT, 1)
            hit(x1, ry, w, lh, function () q.row, q.side = i, nil; choose() end)
        end
    end
    places[1] = { x1, y, x1 + w, y + h, function (step) if q.list then q.at = math.max(1, math.min(#q.list, q.at + step)) else q.row, q.side = math.max(1, math.min(rows(), q.row + step)), nil end end }
    arrows(x1, first, n, h)

    -- the right side: the chosen one's pieces, and what can be done with it
    if o then
        box(dl, o.name, x2, y, w, full, k)
        local ry = y + 22 * k
        for i, s in ipairs(O.SLOTS) do
            local id = o.pieces[s[1]]
            local item = id and id > 0 and L.itemdata(id, true)
            if q.side and q.item == i then bar(x2, ry, rh, q.list) else row_pick(x2, ry, rh) end
            dl:AddRectFilled({ x2 + 50 * k, ry + 7 * k }, { x2 + 94 * k, ry + 51 * k }, L.rgba(0.01, 0.05, 0.11, 0.65), 5 * k)
            if item then L.item(dl, id, x2 + 51 * k, ry + 8 * k, 42 * k) end
            local gone = item and not O.owned()[id]
            L.text(dl, s[3], x2 + 108 * k, ry + 4 * k, 20 * k, L.GOLD)
            L.text(dl, L.cut(gone and item.name .. ' (not with you)' or item and item.name or id == 0 and 'Nothing' or id and 'Unknown piece' or i > 5 and 'My own weapon' or 'My own gear', 26 * k, w - 160 * k), x2 + 108 * k, ry + 24 * k, 26 * k, item and not gone and (q.side and q.item == i and L.WHITE or L.SOFT) or L.GREY)
            hit(x2, ry, w, rh, function () q.side, q.item = true, i; pieces(i) end)
            ry = ry + rh
        end
        L.three(dl, 'glass/line_gold', x2 + 40 * k, ry + 4 * k, w - 80 * k, 4 * k, 0.1, 6)
        ry = ry + 14 * k
        local job = O.job() or 'this job'
        for i, a in ipairs(ACTS) do
            local m = #O.SLOTS + i
            local mine = q.side and q.item == m and not q.list
            if mine then bar(x2, ry, ah) else row_pick(x2, ry, ah) end
            local t = a == 'job' and 'Wear it on ' .. job or a == 'name' and 'Rename' or a == 'copy' and 'Copy' or is_sure('drop ' .. o.name) and 'Again: delete it' or 'Delete'
            L.text(dl, t, x2 + 50 * k, ry + 7 * k, 26 * k, a == 'drop' and is_sure('drop ' .. o.name) and L.YELLOW or mine and L.WHITE or L.SOFT)
            if a == 'job' then local on = O.data.jobs[O.job() or ''] == o.name; L.text(dl, on and 'Yes' or 'No', x2 + w - 50 * k, ry + 7 * k, 26 * k, on and L.GOLD or L.GREY, 1) end
            if a == 'name' and q.type then q.type.at = { x2 + 150 * k, ry + 5 * k, w - 200 * k, ah - 8 * k } end
            hit(x2, ry, w, ah, function () q.side, q.item, q.list = true, m, nil; act(a) end)
            ry = ry + ah
        end
        places[2] = { x2, y, x2 + w, y + full }
    end

    -- what it does, above; the keys, below
    local size = 28 * k
    L.image(dl, 'glass/row_dark', sw * 0.18, 18 * k, sw * 0.64, 44 * k, 0.85)
    L.text(dl, L.cut(help(q), size, sw * 0.6), sw / 2, 24 * k, size, L.WHITE, 0.5)
    L.image(dl, 'glass/row_dark', sw * 0.30, sh - 58 * k, sw * 0.40, 38 * k, 0.8)
    L.text(dl, L.cut('Confirm: choose.   Cancel: back.   Drag to turn, wheel to come closer.', 22 * k, sw * 0.38), sw / 2, sh - 51 * k, 22 * k, L.SOFT, 0.5)

    local hover, click, wheel, cx, cy = L.mouse('outfits', 0, 0, sw, sh)
    if q.type then
        if q.type.at then name_box(q, unpack(q.type.at)) end                 -- (over the mouse's window; a click elsewhere ends it)
        L.a = 1
        return
    end
    local function on(p) return p and cx >= p[1] and cx < p[3] and cy >= p[2] and cy < p[4] end
    local free = hover and not on(places[1]) and not on(places[2])
    if q.cam and hover and imgui.IsMouseDown and imgui.IsMouseDown(0) and (q.drag or free) then      -- the middle: drag to turn
        if q.drag then q.turn = q.turn + (cx - q.drag) * 0.009; q.dragged = q.dragged or cx ~= q.drag end
        q.drag = cx
    else q.drag = nil end
    if wheel ~= 0 then
        if on(places[1]) then places[1][5](wheel > 0 and -1 or 1)
        elseif free then q.zoom = math.max(0.45, math.min(1.7, (q.zoom or 1) * (wheel > 0 and 0.9 or 1.1))) end
    end
    if click then for _, b in ipairs(hits) do if on(b) then b[5](); break end end end
    L.a = 1
end
return P
