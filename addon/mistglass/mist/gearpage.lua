-- The Gear sets page: this job's sets on the left, the sixteen pieces of one on the right, and you in the middle.
local imgui = require('imgui')
local L, K, T, E, G, C = require('mist.lib'), require('mist.keys'), require('mist.gearsets'), require('mist.equip'), require('mist.locks'), require('mist.tip')
local P = { open = nil }
local SHOWN, SURE = 11, 4
local ACTS = { 'now', 'job', 'name', 'copy', 'drop' }
local keys

local function rows()                                                       -- auto-gear's own choice where there is auto-gear, the sets, a new one
    local t = {}
    if G.shown() then t[1] = { auto = true } end
    for _, o in ipairs(T.mine().list) do t[#t + 1] = { set = o } end
    t[#t + 1] = { new = true }
    return t
end
local function row_of(o) for n, r in ipairs(rows()) do if r.set == o then return n end end return 1 end
function P.show()
    if P.open or not T.data then return end
    if E.open then E.close('gear sets') end
    local q = { row = 1, top = 1, made = os.clock() }
    P.open, T.note = q, nil
    for n, r in ipairs(rows()) do if r.set and T.is_on(r.set) then q.row = n; break end end
    G.ask()
    if keys then keys.clear() end
    local ok, why = pcall(E.camera_on, q)
    if not ok then vana.log('mistglass gear sets: ' .. tostring(why)) end
end
function P.close()
    local q = P.open
    if not q then return end
    P.open = nil
    pcall(E.camera_off, q)
end
function P.chosen() local q = P.open; local r = q and rows()[q.row]; return r and r.set or nil end
local function sure(what)                                                   -- true the second time within a few seconds
    local q = P.open
    if q.sure == what and os.clock() < q.sure_until then q.sure = nil; return true end
    q.sure, q.sure_until = what, os.clock() + SURE
end
local function is_sure(what) local q = P.open; return q.sure == what and os.clock() < q.sure_until end
local function made(o, why)
    if not o then T.say(why); return end
    local q = P.open
    q.row, q.side, q.item = row_of(o), true, q.item or 1
end
local function choose()                                                     -- the row of the left list
    local r = rows()[P.open.row]
    if r.set then if not T.wear(r.set) then T.say('You wear "' .. r.set.name .. '" now.') end
    elseif r.new then made(T.new()); if P.chosen() then T.say('Saved. Give it a name, or change any piece of it.'); P.open.item = #T.SLOTS + 3 end
    elseif sure('auto') then T.auto() end
end
local function pieces(n)
    local q, o, s = P.open, P.chosen(), T.SLOTS[n]
    local ok, all = pcall(E.fits, s[2], T.st, true)
    if not ok then vana.log('mistglass gear sets: ' .. tostring(all)); all = {} end
    local list, seen, now = { { own = true, name = 'Leave it as it is' }, { id = 0, name = 'Nothing' } }, {}, o.pieces[s[1]]
    q.at, q.first = now == nil and 1 or 2, 1
    for _, e in ipairs(all) do
        local hex = T.hex(e.extra)
        local key = e.id .. ':' .. (hex or '')
        if not seen[key] then
            seen[key] = true
            list[#list + 1] = e
            if now and now.id == e.id and (now.extra == hex or not q.near) then q.at = #list; q.near = now.extra == hex end
        end
    end
    q.near, q.list = nil, list
end
local function act(what)
    local q, o = P.open, P.chosen()
    if what == 'now' then if T.is_on(o) then T.say('You wear exactly this already.') elseif sure('now ' .. o.name) then T.update(o); T.say('"' .. o.name .. '" is what you wear now.') end
    elseif what == 'job' then T.for_job(o, T.mine().auto ~= o.name)
    elseif what == 'name' then q.type = { box = { o.name }, of = o, focus = true }
    elseif what == 'copy' then made(T.copy(o))
    elseif sure('drop ' .. o.name) then T.drop(o); q.side = nil; q.row = math.max(1, q.row - 1) end
end
local function go(n) if n <= #T.SLOTS then pieces(n) else act(ACTS[n - #T.SLOTS]) end end
local function put(i) local q = P.open; T.put(P.chosen(), T.SLOTS[q.item][1], q.list[i]); q.list = nil end

function P.press(what)
    local q = P.open
    if not q or q.type or os.clock() - q.made < 0.25 or os.clock() - (q.typed or -9) < 0.2 then return end
    if q.list then
        local n = #q.list
        if what == 'up' then q.at = (q.at - 2) % n + 1 elseif what == 'down' then q.at = q.at % n + 1
        elseif what == 'left' then q.at = math.max(1, q.at - 8) elseif what == 'right' then q.at = math.min(n, q.at + 8)
        elseif what == 'select' then put(q.at) elseif what == 'back' then q.list = nil end
    elseif q.side then
        local n = #T.SLOTS + #ACTS
        if what == 'up' then q.item = (q.item - 2) % n + 1 elseif what == 'down' then q.item = q.item % n + 1
        elseif what == 'left' or what == 'back' then q.side = nil
        elseif what == 'select' then go(q.item) end
    elseif what == 'up' then q.row = (q.row - 2) % #rows() + 1 elseif what == 'down' then q.row = q.row % #rows() + 1
    elseif what == 'right' then if P.chosen() then q.side, q.item = true, q.item or 1 end
    elseif what == 'select' then choose()
    elseif what == 'back' then P.close() end
end
function P.events()
    E.sets = P.show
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
    if imgui.Begin('Mistglass gear set name', { true }, INPUT) then
        if t.focus then t.focus = nil; imgui.SetKeyboardFocusHere() end
        imgui.PushItemWidth(w)
        done = L.typed('##mistgearset', t.box, T.LONG + 1)
        imgui.PopItemWidth()
        if t.live and not imgui.IsItemActive() and not done then done = true end      -- (a click elsewhere keeps what was typed)
        if imgui.IsItemActive() then t.live = true end
    end
    imgui.End(); imgui.PopStyleColor(2); imgui.PopStyleVar(1)
    if done then
        q.type, q.typed = nil, os.clock()
        if t.box[1] ~= t.of.name then local ok, why = T.rename(t.of, t.box[1]); if not ok then T.say(why) end end
    end
end
local HELP = { now = 'Saves what you wear right now over this set. It takes two presses.', job = 'This set goes on by itself whenever you change to this job.', name = 'Give it another name.', copy = 'A second one to change, this one stays.', drop = 'Gone for good. It takes two presses.' }
local function help(q)
    if T.note and os.clock() - T.note.at < 6 then return T.note.text end
    if q.type then return 'Type a name, then press Enter.' end
    if q.list then
        local e = q.list[q.at]
        if e.own then return 'This set leaves alone what you wear there.' elseif e.id == 0 then return 'This set takes off what you wear there.' end
        local i = L.itemdata(e.id)
        return i and (i.description or ''):gsub('%s+', ' ') or e.name
    end
    local r = rows()[q.row]
    if q.side and r.set then return HELP[ACTS[q.item - #T.SLOTS]] or 'Pick what this set puts there.' end
    if r.auto then return 'Auto-gear picks your gear again. Every slot is unlocked, so it takes two presses.' end
    return r.set and 'Confirm puts it on. Right changes its pieces.' or 'A new set for this job, from what you wear now.'
end
local function changes(q)                                                   -- the piece in the list against the one the set has
    local e, now = q.list[q.at], P.chosen().pieces[T.SLOTS[q.item][1]]
    if e.own or not now then return nil end
    local from
    for _, c in ipairs(q.list) do if c.id == now.id and (T.hex(c.extra) == now.extra or not from) then from = c end end
    if not from and now.id > 0 then return nil end
    local function piece(c) return c and c.id > 0 and c or nil end
    if q.diff_at ~= q.at then
        local t = {}
        for _, d in ipairs(E.compare(piece(from), piece(e))) do t[#t + 1] = ('%s %s%s'):format(d.name, (math.abs(d.by) % 1 < 0.005 and '%+d' or '%+.1f'):format(d.by), d.percent and '%' or '') end
        q.diff_at, q.diff = q.at, #t > 0 and table.concat(t, ',  ') or 'No change to your numbers.'
    end
    return q.diff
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
    if not ok then vana.log('mistglass gear sets: camera, ' .. tostring(why)); E.camera_off(q) end
    local all = rows()
    q.row = math.max(1, math.min(#all, q.row))
    local o = P.chosen()
    if not o then q.side, q.list, q.type = nil, nil, nil end
    if q.shown ~= o then q.shown, q.list, q.type = o, nil, nil end          -- (a job change brings other sets)
    if not q.list then q.diff_at = nil end
    local k = sh / 1080 * math.max(0.72, math.min(1, scale * 1.2))
    L.a = math.min(1, (now - q.made) / 0.25)
    local dark, none = L.rgba(0.01, 0.04, 0.10, 0.66), L.rgba(0.01, 0.04, 0.10, 0)
    dl:AddRectFilledMultiColor({ 0, 0 }, { sw * 0.36, sh }, dark, none, none, dark)
    dl:AddRectFilledMultiColor({ sw * 0.64, 0 }, { sw, sh }, none, dark, dark, none)
    local w, lh, rh, ah = 480 * k, 48 * k, 38 * k, 38 * k
    local full = #T.SLOTS * rh + #ACTS * ah + 58 * k
    local y = math.max(112 * k, (sh - full) / 2)
    local x1, x2 = sw * 0.045, sw * 0.955 - w
    local hits, places = {}, {}
    local function hit(x, hy, hw, hh, fn) hits[#hits + 1] = { x, hy, x + hw, hy + hh, fn } end
    local mx, my = imgui.GetMousePos()
    mx, my = mx or -1, my or -1
    local function row_pick(x, ry, h) if not q.type and mx >= x and mx < x + w and my >= ry and my < ry + h then L.image(dl, 'glass/row_pick', x + 14 * k, ry, w - 28 * k, h, 0.5) end end
    local function bar(x, ry, h, soft) L.three(dl, 'glass/select', x - 10 * k, ry - 3 * k, w + 20 * k, h + 6 * k, 0.11, 1.38, soft and 0.6 or 0.92 + 0.08 * math.sin(now * 4)) end

    local over, chosen                                                       -- the piece the mouse is on, and the one the keys are on
    local function under(x, ry, h) return not q.type and mx >= x and mx < x + w and my >= ry and my < ry + h end
    -- the left side: the sets, or the pieces for a slot
    local n = q.list and #q.list or #all
    local count = math.min(n, SHOWN)
    local h = count * lh + 44 * k
    local at = q.list and q.at or q.row
    local first = math.max(1, math.min(n - count + 1, math.max(at - count + 1, math.min(q.list and q.first or q.top, at))))
    if q.list then q.first = first else q.top = first end
    box(dl, q.list and T.SLOTS[q.item][3] or (T.job() or '') .. ' gear sets', x1, y, w, h, k)
    bar(x1, y + 22 * k + (at - first) * lh, lh, q.side and not q.list)
    for i = first, first + count - 1 do
        local ry = y + 22 * k + (i - first) * lh
        if i ~= at then row_pick(x1, ry, lh) end
        local col = i == at and L.WHITE or L.SOFT
        if q.list then
            local e, has = q.list[i], o.pieces[T.SLOTS[q.item][1]]
            local mine = e.own and has == nil or has and not e.own and e.id == has.id and (e.id == 0 or T.hex(e.extra) == has.extra)
            if e.id == 0 then L.image(dl, 'menu/exit', x1 + 50 * k, ry + 7 * k, 34 * k, 34 * k) elseif e.own then L.image(dl, 'menu/equipment', x1 + 50 * k, ry + 7 * k, 34 * k, 34 * k) else L.item(dl, e.id, x1 + 50 * k, ry + 6 * k, 36 * k) end
            if (e.id or 0) > 0 then local card = { e, x1 + w + 22 * k, ry - 10 * k, 1 }; if under(x1, ry, lh) then over = card end; if i == at then chosen = card end end
            L.text(dl, L.cut(e.name, 28 * k, w - 230 * k), x1 + 98 * k, ry + 8 * k, 28 * k, col)
            if mine then L.text(dl, 'In set', x1 + w - 54 * k, ry + 11 * k, 23 * k, L.GOLD, 1) elseif e.level then L.text(dl, 'Lv ' .. e.level, x1 + w - 54 * k, ry + 11 * k, 23 * k, L.SOFT, 1) end
            hit(x1, ry, w, lh, function () if q.at == i then put(i) else q.at = i end end)      -- (the first click shows what changes)
        else
            local r = all[i]
            local on = r.set and T.is_on(r.set)
            local tag = r.set and (on and 'Worn' or '') .. (T.mine().auto == r.set.name and (on and ', ' or '') .. 'by itself' or '') or ''
            local t = r.auto and (is_sure('auto') and 'Again: unlock every slot' or 'Auto-gear\'s choice') or r.set and r.set.name or 'New set'
            L.text(dl, L.cut(t, 28 * k, w - 118 * k - L.width(tag, 22 * k)), x1 + 50 * k, ry + 8 * k, 28 * k, r.auto and is_sure('auto') and L.YELLOW or r.new and i ~= at and L.GOLD or col)
            L.text(dl, tag, x1 + w - 50 * k, ry + 12 * k, 22 * k, on and L.GOLD or L.SOFT, 1)
            hit(x1, ry, w, lh, function () q.row, q.side = i, nil; choose() end)
        end
    end
    places[1] = { x1, y, x1 + w, y + h, function (step) if q.list then q.at = math.max(1, math.min(#q.list, q.at + step)) else q.row, q.side = math.max(1, math.min(#all, q.row + step)), nil end end }
    if first > 1 then L.image(dl, 'glass/scroll_up', x1 + w / 2 - 11 * k, y + 8 * k, 22 * k, 13 * k) end
    if first + count - 1 < n then L.image(dl, 'glass/scroll_down', x1 + w / 2 - 11 * k, y + h - 21 * k, 22 * k, 13 * k) end

    -- the right side: the chosen one's pieces, and what can be done with it
    if o then
        box(dl, o.name, x2, y, w, full, k)
        local ry = y + 22 * k
        for i, s in ipairs(T.SLOTS) do
            local e, mine = o.pieces[s[1]], q.side and q.item == i
            local item = e and e.id > 0 and L.itemdata(e.id)
            if mine then bar(x2, ry, rh, q.list) else row_pick(x2, ry, rh) end
            L.text(dl, s[3], x2 + 50 * k, ry + 9 * k, 21 * k, L.GOLD)
            if item then L.item(dl, e.id, x2 + 146 * k, ry + 3 * k, 32 * k) end
            if item then local card = { { id = e.id, extra = T.bytes(e.extra) }, x2 - 22 * k, ry - 10 * k, 2 }; if under(x2, ry, rh) then over = card end; if mine and not q.list then chosen = card end end
            local gone = item and not T.has(e.id)
            local t = gone and item.name .. ' (not with you)' or item and item.name or e and e.id == 0 and 'Nothing' or e and 'Unknown piece' or 'As it is'
            L.text(dl, L.cut(t, 25 * k, w - 236 * k), x2 + 188 * k, ry + 7 * k, 25 * k, item and not gone and (mine and L.WHITE or L.SOFT) or L.GREY)
            hit(x2, ry, w, rh, function () q.side, q.item = true, i; pieces(i) end)
            ry = ry + rh
        end
        L.three(dl, 'glass/line_gold', x2 + 40 * k, ry + 4 * k, w - 80 * k, 4 * k, 0.1, 6)
        ry = ry + 14 * k
        for i, a in ipairs(ACTS) do
            local m = #T.SLOTS + i
            local mine, asks = q.side and q.item == m and not q.list, a == 'drop' and is_sure('drop ' .. o.name) or a == 'now' and is_sure('now ' .. o.name)
            if mine then bar(x2, ry, ah) else row_pick(x2, ry, ah) end
            local t = a == 'now' and (asks and 'Again: save over it' or 'Save what I wear now') or a == 'job' and 'Wear it when I change to ' .. (T.job() or 'this job') or a == 'name' and 'Rename' or a == 'copy' and 'Copy' or asks and 'Again: delete it' or 'Delete'
            L.text(dl, t, x2 + 50 * k, ry + 6 * k, 25 * k, asks and L.YELLOW or mine and L.WHITE or L.SOFT)
            if a == 'job' then local on = T.mine().auto == o.name; L.text(dl, on and 'Yes' or 'No', x2 + w - 50 * k, ry + 6 * k, 25 * k, on and L.GOLD or L.GREY, 1) end
            if a == 'name' and q.type then q.type.at = { x2 + 150 * k, ry + 4 * k, w - 200 * k, ah - 6 * k } end
            hit(x2, ry, w, ah, function () q.side, q.item, q.list = true, m, nil; act(a) end)
            ry = ry + ah
        end
        places[2] = { x2, y, x2 + w, y + full }
    end

    local t = C.pick(q, q.row .. ':' .. (q.side and q.item or '') .. ':' .. (q.list and q.at or ''), over, chosen)
    if t and not q.type then C.draw(dl, t[1], t[2], t[3], t[4], 72 * k, sh - 72 * k, k) end
    -- what it does, above; what changes or the keys, below
    local size = 28 * k
    L.image(dl, 'glass/row_dark', sw * 0.18, 18 * k, sw * 0.64, 44 * k, 0.85)
    L.text(dl, L.cut(help(q), size, sw * 0.6), sw / 2, 24 * k, size, L.WHITE, 0.5)
    local diff = q.list and changes(q)
    L.image(dl, 'glass/row_dark', sw * 0.24, sh - 58 * k, sw * 0.52, 38 * k, 0.8)
    L.text(dl, L.cut(diff or 'Confirm: choose.   Cancel: back.   In a macro: /mist set and its name.', 22 * k, sw * 0.5), sw / 2, sh - 51 * k, 22 * k, diff and L.WHITE or L.SOFT, 0.5)

    local hover, click, wheel, cx, cy = L.mouse('gear sets', 0, 0, sw, sh)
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
