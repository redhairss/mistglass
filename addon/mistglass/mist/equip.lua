-- The equipment screen: your character in the middle (the game's own model, the camera brought round to its front), the
-- sixteen slots at its sides, what you can wear, and what a change would do before you make it.
local L, S, G, C = require('mist.lib'), require('mist.list'), require('mist.locks'), require('mist.tip')
local bit = require('bit')
local E = { open = nil }
-- the game's slot numbers, as the two columns show them
local NAMES = { [0] = 'Main', 'Sub', 'Range', 'Ammo', 'Head', 'Body', 'Hands', 'Legs', 'Feet', 'Neck', 'Waist', 'Left ear', 'Right ear', 'Left ring', 'Right ring', 'Back' }
local SIDES = { { 0, 1, 2, 3, 11, 12, 13, 14 }, { 4, 9, 5, 6, 15, 10, 7, 8 } }
local BAGS = { 0, 8, 10, 11, 12, 13, 14, 15, 16 }              -- the inventory and the wardrobes: gear is worn from these
local HEIGHT = { 1.85, 1.75, 2.1, 1.95, 1.05, 1.05, 1.7, 2.3 } -- by race, in yalms

local function worn(slot)
    local eq = vana.game.equipment()
    local at = eq and eq[slot]
    if not at or (at.index or 0) == 0 then return nil end
    local bag = vana.game.container(at.container)
    local e = bag and bag[at.index]
    return e and (e.id or 0) > 0 and e.id < 65535 and { id = e.id, index = at.index, bag = at.container, extra = e.extra } or nil
end
local function name(e) local i = e and L.itemdata(e.id); return i and i.name or nil end
-- what fits the slot and this character: job, level, race
function E.fits(slot, st, all)                               -- (all: for a gear set, so what you wear elsewhere counts too)
    local p, out, race = st.player, {}, (E.me or {}).race or 0
    local used = {}
    for s = 0, 15 do local w = worn(s); if w then used[w.bag * 1000 + w.index] = s end end
    local two = false
    for _, j in ipairs({ { p.main_job, p.main_job_level }, { p.sub_job, p.sub_job_level } }) do   -- a second weapon needs Dual Wield
        local need = ({ [13] = 10, [19] = 20, [6] = 83, [16] = 80 })[j[1] or 0]
        if need and (j[2] or 0) >= need then two = true end
    end
    for _, b in ipairs(BAGS) do
        local bag = vana.game.container(b)
        for n = 1, bag and (bag.capacity or 1) - 1 or 0 do
            local e = bag[n]
            local i = e and (e.id or 0) > 0 and e.id < 65535 and L.itemdata(e.id)
            if i and i.slots and bit.band(i.slots, bit.lshift(1, slot)) ~= 0 and (i.level or 0) <= p.main_job_level
                and bit.band(i.jobs or 0, bit.lshift(1, p.main_job)) ~= 0 and (race == 0 or bit.band(i.races or 510, bit.lshift(1, race)) ~= 0)
                and not (slot == 1 and bit.band(i.slots, 1) ~= 0 and not two) then
                local on = used[b * 1000 + n]
                if all or on == nil or on == slot then out[#out + 1] = { id = e.id, index = n, bag = b, extra = e.extra, name = i.name, level = i.level or 0, on = on == slot, about = i.description } end
            end
        end
    end
    table.sort(out, function (a, c) if a.level ~= c.level then return a.level > c.level end if a.name ~= c.name then return a.name < c.name end return a.bag * 1000 + a.index < c.bag * 1000 + c.index end)
    if not all and worn(slot) then table.insert(out, 1, { none = true, name = 'Take off' }) end
    return out
end
-- an item's numbers, augments counted: { [label] = { value, percent } }
local cache = {}
local WORDS = { DEF = 'Defense', ATT = 'Attack', ACC = 'Accuracy', RATT = 'Ranged Attack', RACC = 'Ranged Accuracy', EVA = 'Evasion', MATT = 'Magic Attack', MACC = 'Magic Accuracy' }
C.words = WORDS
local function numbers(e)
    if not e or e.none or e.lock then return {} end
    local key = e.id .. ':' .. tostring(e.extra)
    if cache[key] then return cache[key] end
    local out, i = {}, L.itemdata(e.id) or {}
    local function add(label, v, percent) local o = out[label] or { 0, percent }; o[1] = o[1] + v; out[label] = o end
    if (i.damage or 0) > 0 then add('Damage', i.damage) end
    if (i.delay or 0) > 0 then add('Delay', i.delay) end
    local ok, s = pcall(vana.gamedata.item_stats, { id = e.id, extra = e.extra })
    s = ok and s or nil
    for _, set in ipairs({ s and s.mods or i.mods or {}, s and s.augments or {} }) do
        for n, v in pairs(set) do
            local how = s and s.stats and s.stats[n] or {}
            if type(v) == 'number' then add(WORDS[n] or how.label or n, v / (how.unit or 1), how.percent) end
        end
    end
    if s then cache[key] = out end                       -- (not kept while the game is still reading its files)
    return out
end
-- what changes going from one to the other, biggest names first
local FIRST = { Damage = 1, Delay = 2, Defense = 3, HP = 4, MP = 5, STR = 6, DEX = 7, VIT = 8, AGI = 9, INT = 10, MND = 11, CHR = 12, Attack = 13, Accuracy = 14 }
function E.compare(from, to)
    local a, b, out, seen = numbers(from), numbers(to), {}, {}
    for _, t in ipairs({ a, b }) do for n, v in pairs(t) do
        if not seen[n] then
            seen[n] = true
            local d = (b[n] and b[n][1] or 0) - (a[n] and a[n][1] or 0)
            if math.abs(d) > 0.004 then out[#out + 1] = { name = n, by = d, percent = v[2], good = (d > 0) == (n ~= 'Delay') } end
        end
    end end
    table.sort(out, function (x, y) local p, q = FIRST[x.name] or 99, FIRST[y.name] or 99; if p ~= q then return p < q end return x.name < y.name end)
    return out
end
-- worn or taken off with the packet the game's own Equipment window sends
local function wear(slot, e)
    vana.packets.inject(false, 0x050, '\0\0\0\0' .. string.char(e.none and 0 or e.index, slot, e.none and 0 or e.bag, 0))
end

-- the camera -----------------------------------------------------------------------------------------------------------
local function me()
    local p = vana.game.party()
    local m = p and p.members[1]
    return m and m.target_index and vana.game.entity(m.target_index) or nil
end
local function camera_on(q)
    local s = vana.camera and vana.camera.state()
    if not s then return end
    if s.on then q.theirs = true; return end                   -- (the player is flying it themselves: left alone)
    local ok, why = vana.camera.free(true)
    if ok then q.cam, q.turn, q.dist, q.shut = true, 0.32, 4.2, 6 else vana.log('mistglass equip: no camera, ' .. tostring(why)) end
end
local function camera_off(q) if q.cam then q.cam = nil; pcall(vana.camera.hold, false); pcall(vana.camera.free, false) end end
-- how much stands between the camera and you, seen from an angle: your party and anyone near
local function crowd(st)
    local out, seen, mine = {}, {}, st.party and st.party.members[1].target_index
    for i = 2, 6 do
        local p = st.party and st.party.members[i]
        local e = p and p.active and (p.target_index or 0) ~= 0 and vana.game.entity(p.target_index)
        if e then seen[p.target_index] = true; out[#out + 1] = { e.x, e.y } end
    end
    pcall(function ()
        local ent = AshitaCore:GetMemoryManager():GetEntity()
        for i = 1, 0x8FF do
            if i ~= mine and not seen[i] and (ent:GetRenderFlags0(i) or 0) ~= 0 and (ent:GetDistance(i) or 1e9) < 64 then out[#out + 1] = { ent:GetLocalPositionX(i), ent:GetLocalPositionY(i) } end
        end
    end)
    return out
end
local function blocked(list, m, turn, reach)
    local a, sum = (m.heading or 0) + turn, 0
    local dx, dy = math.cos(a), -math.sin(a)
    for _, e in ipairs(list) do
        local ex, ey = e[1] - m.x, e[2] - m.y
        local along, side = ex * dx + ey * dy, math.abs(ey * dx - ex * dy)
        if along > 0.15 and along < reach + 0.6 and side < 1.1 then sum = sum + 1.1 - side + 0.2 end
    end
    return sum
end
E.blocked = blocked
local ANGLES = { 0.32, -0.32, 0.65, -0.65, 1.0, -1.0, 1.35, -1.35, 1.8, -1.8, 2.4, -2.4, 3.1 }
local function clear_view(q, m)
    local list = crowd(E.st)
    local here = blocked(list, m, q.aim or q.turn, q.dist)
    if here == 0 then return end
    local best, least = nil, here - 0.15                          -- (it moves only for a view that's really better)
    for _, t in ipairs(ANGLES) do local b = blocked(list, m, t, q.dist); if b < least - 0.001 then best, least = t, b end end
    if best then q.aim = best end
end

local function camera(q, sh)
    if not q.cam then return end
    if q.shut > 0 then q.shut = q.shut - 1; vana.chat.run('/freecam close') end       -- (its own controls stay away)
    local s, m = vana.camera.state(), me()
    if not s.on then q.cam = nil; return end
    if not s.have or not m then return end
    if not s.hold then vana.camera.hold(true) end
    local tall = HEIGHT[m.race or 0] or 1.9
    if not q.dragged and os.clock() >= (q.look or 0) then
        local first = not q.look
        q.look = os.clock() + 0.4
        clear_view(q, m)
        if first and q.aim then q.turn = q.aim end                -- (the first view is a clear one already)
    end
    if q.dragged then q.aim = nil elseif q.aim then q.turn = q.turn + (q.aim - q.turn) * 0.08 end
    local a = (m.heading or 0) + q.turn                         -- 0 is east and it turns clockwise: in front of the face is (cos, -sin)
    local dx, dy = math.cos(a), -math.sin(a)
    q.near = q.near or q.dist
    q.near = q.near + (q.dist - q.near) * 0.14
    vana.camera.set_pose(m.x + dx * q.near, m.z - tall * 0.50, m.y + dy * q.near, math.atan2(-dy, -dx), 0)
    q.frames = (q.frames or 0) + 1
    if q.frames < 4 or not vana.world then return end
    -- its size on the screen, whatever the field of view: seven tenths of the height
    local ok, _, top = pcall(vana.world.to_screen, m.x, m.y, m.z - tall)
    local ok2, _, foot = pcall(vana.world.to_screen, m.x, m.y, m.z)
    if ok and ok2 and top and foot and math.abs(foot - top) > 5 then
        local want = q.near * math.abs(foot - top) / (sh * 0.62) * (q.zoom or 1)
        q.dist = math.max(1.2, math.min(12, want))
        if not q.told then q.told = true; vana.log(('mistglass equip: camera at %.1f yalms, character %d to %d of %d'):format(q.near, top, foot, sh)) end
    end
    -- a wall in between: round to where the view is clear, for the first second
    if not q.dragged and q.frames % 12 == 0 and q.frames < 100 and vana.world.visible then
        local good, clear = pcall(vana.world.visible, m.x, m.y, m.z - tall * 0.6)
        if good and clear == false then q.aim = (q.aim or q.turn) + 0.7 end
    end
end

E.camera, E.camera_on, E.camera_off = camera, camera_on, camera_off           -- (the Outfits page looks at you the same way)

-- opening, keys --------------------------------------------------------------------------------------------------------
local function off(ids) for _, id in ipairs(ids) do pcall(vana.gameui.off, id) end end
function E.close(why)
    local q = E.open
    if not q then return end
    E.open, S.modal = nil, nil
    camera_off(q); off(q.ids)
    vana.log('mistglass equip: closed, ' .. (why or 'cancel'))
end
local function slot() local q = E.open; return SIDES[q.side][q.row] end          -- (nil on the two buttons, the row under both sides)
function E.back()
    local q = E.open
    if not q then return end
    if q.list then q.list = nil else
        E.close()
        S.acted = os.clock()
    end
end
function E.act(what)
    local q = E.open
    if not q then return end
    if q.list then
        local n = #q.list
        if what == 'up' then q.at = (q.at - 2) % n + 1 elseif what == 'down' then q.at = q.at % n + 1
        elseif what == 'left' then q.at = math.max(1, q.at - 8) elseif what == 'right' then q.at = math.min(n, q.at + 8)
        elseif what == 'select' then
            local e = q.list[q.at]
            if e and e.lock then G.toggle(slot()) elseif e and not e.on then wear(slot(), e); q.flash = os.clock() end
            q.list = nil
        end
    elseif what == 'up' or what == 'down' then local n = (E.outfits or E.sets) and 9 or 8; q.row = what == 'up' and (q.row - 2) % n + 1 or q.row % n + 1
    elseif q.row == 9 then if what == 'select' then (q.side == 1 and E.sets or E.outfits)() elseif what == 'left' or what == 'right' then q.side = 3 - q.side end
    elseif what == 'left' or what == 'right' then q.side = 3 - q.side
    elseif what == 'select' then
        local ok, list = pcall(E.fits, slot(), E.st)
        if not ok then vana.log('mistglass equip: ' .. tostring(list)); list = {} end
        q.at, q.first, q.none = 1, 1, nil
        if G.shown() and (#list > 0 or worn(slot())) then          -- auto-gear's lock on top, never the one picked first
            table.insert(list, 1, { lock = true, name = G.locked(slot()) and 'Unlock this slot' or 'Lock this slot' })
            q.at = list[2] and 2 or 1
        end
        for i, e in ipairs(list) do if e.on then q.at = i end end
        if #list > 0 then q.list, q.born = list, os.clock() else q.none = os.clock() end
    end
end
-- The game's menu behind tells us its keys. Should it not get them while the camera is away, the key itself is taken.
local KEYS = { [0x26] = 'up', [0x28] = 'down', [0x25] = 'left', [0x27] = 'right', [0x0D] = 'select' }
local PAD = { [0] = 'up', [9000] = 'right', [18000] = 'down', [27000] = 'left' }
local function raw(what) local q = E.open; if q then q.raw[#q.raw + 1] = { what = what, at = os.clock() } end end
function E.show()
    if E.open or not E.st then return end
    local q = { side = 1, row = 1, ids = {}, raw = {}, heard = {}, made = os.clock(), born = os.clock(), seen = os.clock(), back = E.back }
    E.open, S.modal = q, q
    for _, what in ipairs({ 'up', 'down', 'left', 'right', 'select' }) do
        local ok, id = pcall(vana.gameui.catch, 'main_menu', L.side(what), function ()
            if E.open == q and os.clock() - q.made > 0.05 then q.heard[what] = os.clock(); E.act(what) end
        end)
        if ok and id then q.ids[#q.ids + 1] = id end
    end
    local ok, why = pcall(camera_on, q)
    if not ok then vana.log('mistglass equip: ' .. tostring(why)) end
    G.ask()
    vana.log('mistglass equip: open')
end
function E.events()
    vana.on('key', function (vk, lp) if E.open and KEYS[vk] and bit.band(lp, 0x80000000) == 0 and not (vana.chat.input and select(2, vana.chat.input())) then raw(KEYS[vk]) end end)
    vana.on('dinput_button', function (e)
        if not E.open then return end
        if e.button == 32 and PAD[e.state] then raw(PAD[e.state])
        elseif (e.button or 0) >= 48 and (e.state or 0) >= 128 then
            local ok, b = pcall(vana.gamepad.bindings)
            if e.button == 48 + (ok and b and tonumber(b.confirm) and b.confirm >= 0 and b.confirm or 1) then raw('select') end
        end
    end)
    vana.on('unload', function () E.close('unloaded') end)
end
local function keys(q)
    local now = os.clock()
    for i = #q.raw, 1, -1 do
        local r = q.raw[i]
        if q.heard[r.what] and q.heard[r.what] >= r.at - 0.05 then table.remove(q.raw, i)      -- the menu heard it
        elseif now - r.at > 0.12 then table.remove(q.raw, i); if r.at - q.made > 0.15 then E.act(r.what) end end
    end
end

-- drawing --------------------------------------------------------------------------------------------------------------
local function fit(s, size, w) while #s > 4 and L.width(s, size) > w do s = s:sub(1, -2); if L.width(s .. '..', size) <= w then return s .. '..' end end return s end
local function plaque(dl, t, x, y, w, k) L.three(dl, 'glass/plaque', x + 44 * k, y - 44 * k, w - 88 * k, 60 * k, 0.23, 0.85); L.text(dl, t, x + w / 2, y - 30 * k, 28 * k, L.WHITE, 0.5) end
local function box(dl, x, y, w, h, k) L.shadow(dl, x, y, w, h, k); L.frame(dl, 'glass/frame', x, y, w, h, 0.155, 0.16, 46 * k, 0.078, 0.94) end
local function signed(d, percent) local n = math.abs(d) % 1 < 0.005 and ('%+d'):format(d) or ('%+.1f'):format(d); return n .. (percent and '%' or '') end
function E.help()
    local q = E.open
    if not q then return nil end
    if q.none and os.clock() - q.none < 1.8 then return 'You have nothing you can wear there.' end
    if q.row == 9 then return q.side == 1 and 'Gear sets: save what you wear and swap it in one go, for each job.' or 'Outfits: how you look, whatever you wear.' end
    local e = q.list and q.list[q.at] or worn(slot())
    if e and e.none then return 'Take off what you wear there.' end
    if e and e.lock then return G.locked(slot()) and 'Auto-gear may change this slot again.' or 'Auto-gear will leave this slot alone until you unlock it.' end
    local i = e and L.itemdata(e.id)
    return i and ((i.description or '') ~= '' and i.description:gsub('%s+', ' ') or i.name) or 'Nothing worn there.'
end
function E.draw(dl, st, sw, sh, scale)
    local q = E.open
    E.st, E.me = st, me()
    if not q then return end
    local now = os.clock()
    -- it goes when the menu behind it does
    local up = false
    for _, n in ipairs({ 'menuwind', 'socialme' }) do local ok, w = pcall(vana.gameui.window, n); if ok and w and not w.closing then up = true end end
    if up then q.seen = now elseif now - q.seen > 0.4 then E.close('the menu closed'); return end
    keys(q); G.tick()
    if E.open ~= q then return end
    local ok, why = pcall(camera, q, sh)
    if not ok then vana.log('mistglass equip: camera, ' .. tostring(why)); camera_off(q) end
    local k = sh / 1080 * math.max(0.72, math.min(1.15, scale * 1.2))
    local a = math.min(1, (now - q.made) / 0.25)
    L.a = a
    local dark, none = L.rgba(0.01, 0.04, 0.10, 0.66), L.rgba(0.01, 0.04, 0.10, 0)     -- the world dims toward both sides, the character stays bright
    dl:AddRectFilledMultiColor({ 0, 0 }, { sw * 0.36, sh }, dark, none, none, dark)
    dl:AddRectFilledMultiColor({ sw * 0.64, 0 }, { sw, sh }, none, dark, dark, none)
    local w, rh = 460 * k, 62 * k
    local h = 8 * rh + 44 * k
    local y = math.max(80 * k, (sh - h) / 2 - 50 * k)
    local X = { sw * 0.045, sw * 0.955 - w }
    -- the middle: drag to turn, wheel to come closer
    local mx, mw = X[1] + w + 50 * k, X[2] - X[1] - w - 100 * k
    if q.cam and mw > 50 then
        local hover, _, wheel = L.mouse('turn', mx, sh * 0.12, mw, sh * 0.62)
        local imgui = require('imgui')
        if hover and imgui.IsMouseDown and imgui.IsMouseDown(0) then
            local px = imgui.GetMousePos()
            if q.drag then q.turn = q.turn + (px - q.drag) * 0.009; q.dragged = true end
            q.drag = px
        else q.drag = nil end
        if wheel ~= 0 then q.zoom = math.max(0.45, math.min(1.7, (q.zoom or 1) * (wheel > 0 and 0.9 or 1.1))) end
    end
    local over, chosen                                           -- the piece the mouse is on, and the one the keys are on
    local hidden = q.list and 3 - q.side or 0                     -- the list takes the other side's place
    for side = 1, 2 do if side ~= hidden then
        local x = X[side]
        box(dl, x, y, w, h, k)
        plaque(dl, side == 1 and 'Arms & Jewels' or 'Armor', x, y, w, k)
        local hover, click, _, mx2, my = L.mouse('slots' .. side, x, y + 22 * k, w, 8 * rh)
        local locks = G.shown()
        for r = 1, 8 do
            local s, ry = SIDES[side][r], y + 22 * k + (r - 1) * rh
            local on = q.side == side and q.row == r
            if on then L.three(dl, 'glass/select', x - 10 * k, ry - 2 * k, w + 20 * k, rh + 4 * k, 0.11, 1.38, q.list and 0.6 or 0.92 + 0.08 * math.sin(now * 4)) end
            local at_lock = locks and hover and my >= ry and my < ry + rh and mx2 >= x + w - 114 * k
            if at_lock then
                if click then q.side, q.row, q.list = side, r, nil; G.toggle(s) end
            elseif hover and my >= ry and my < ry + rh then
                if not on then L.image(dl, 'glass/row_pick', x + 14 * k, ry, w - 28 * k, rh, 0.5) end
                if click then q.side, q.row, q.list = side, r, nil; E.act('select') end
            end
            local e = worn(s)
            local n = name(e)
            if e then
                local card = { e, side == 1 and x + w + 22 * k or x - 22 * k, ry - 10 * k, side }
                if hover and my >= ry and my < ry + rh then over = card end
                if on and not q.list then chosen = card end
            end
            dl:AddRectFilled({ x + 50 * k, ry + 9 * k }, { x + 94 * k, ry + 53 * k }, L.rgba(0.01, 0.05, 0.11, 0.65), 5 * k)
            if e then L.item(dl, e.id, x + 51 * k, ry + 10 * k, 42 * k) end
            L.text(dl, NAMES[s], x + 108 * k, ry + 6 * k, 21 * k, L.GOLD)
            L.text(dl, n and fit(n, 28 * k, w - (locks and 222 or 160) * k) or 'Empty', x + 108 * k, ry + 25 * k, 28 * k, n and (on and L.WHITE or L.SOFT) or L.GREY)
            if locks then G.draw(dl, x + w - 84 * k, ry + rh / 2, 34 * k, G.locked(s), at_lock) end
        end
    end end
    if q.list then
        local x, n, lh = X[3 - q.side], #q.list, 48 * k
        local count = math.min(n, 10)
        q.first = math.max(1, math.min(n - count + 1, math.max(q.at - count + 1, math.min(q.first, q.at))))
        local ph = count * lh + 44 * k
        box(dl, x, y, w, ph, k); plaque(dl, NAMES[slot()], x, y, w, k)
        local hover, click, wheel, _, my = L.mouse('gear', x, y + 22 * k, w, count * lh)
        if wheel ~= 0 then q.at = math.max(1, math.min(n, q.at + (wheel > 0 and -1 or 1))) end
        local pick
        L.three(dl, 'glass/select', x - 10 * k, y + 22 * k + L.ease('gear' .. slot(), q.at - q.first, 24) * lh - 3 * k, w + 20 * k, lh + 6 * k, 0.11, 1.38)
        for i = q.first, q.first + count - 1 do
            local e, ry = q.list[i], y + 22 * k + (i - q.first) * lh
            if hover and my >= ry and my < ry + lh then
                if i ~= q.at then L.image(dl, 'glass/row_pick', x + 14 * k, ry, w - 28 * k, lh, 0.5) end
                if click then pick = i end
            end
            if e.id then
                local side = 3 - q.side
                local card = { e, side == 1 and x + w + 22 * k or x - 22 * k, ry - 10 * k, side }
                if hover and my >= ry and my < ry + lh then over = card; if i ~= q.at then card[5] = E.compare(worn(slot()), e) end end
                if i == q.at then chosen = card end
            end
            if e.lock then G.draw(dl, x + 67 * k, ry + lh / 2, 32 * k, G.locked(slot()), true) elseif e.none then L.image(dl, 'menu/exit', x + 50 * k, ry + 7 * k, 34 * k, 34 * k) else L.item(dl, e.id, x + 50 * k, ry + 6 * k, 36 * k) end
            L.text(dl, fit(e.name, 28 * k, w - 220 * k), x + 98 * k, ry + 8 * k, 28 * k, i == q.at and L.WHITE or L.SOFT)
            if e.on then L.text(dl, 'Worn', x + w - 54 * k, ry + 11 * k, 23 * k, L.GOLD, 1) elseif not e.none and not e.lock then L.text(dl, 'Lv ' .. e.level, x + w - 54 * k, ry + 11 * k, 23 * k, L.SOFT, 1) end
        end
        if q.first > 1 then L.image(dl, 'glass/scroll_up', x + w / 2 - 11 * k, y + 8 * k, 22 * k, 13 * k) end
        if q.first + count - 1 < n then L.image(dl, 'glass/scroll_down', x + w / 2 - 11 * k, y + ph - 21 * k, 22 * k, 13 * k) end
        if pick then if pick == q.at then E.act('select') else q.at = pick end end      -- the first click shows what changes, the second wears it
    end
    -- the foot: what you have, or what would change
    local pw, ph = math.min(sw * 0.62, 1060 * k), 138 * k
    local x, py, p = (sw - pw) / 2, sh - 138 * k - 26 * k, st.player or {}
    box(dl, x, py, pw, ph, k)
    if not q.list then
        for side, b in ipairs({ { 'Gear sets', E.sets }, { 'Outfits', E.outfits } }) do
            local bw, bh, on = 230 * k, 44 * k, q.row == 9 and q.side == side
            local bx, by = sw / 2 + (side == 1 and -bw - 8 * k or 8 * k), py - 62 * k
            local hover, click = L.mouse(b[1] .. ' button', bx, by, bw, bh)
            L.image(dl, on and 'glass/tab_on' or 'glass/tab_off', bx, by, bw, bh)
            if on or hover then L.image(dl, 'glass/row_pick', bx, by, bw, bh, on and 0.8 or 0.5) end
            L.text(dl, b[1], bx + bw / 2, by + 8 * k, 26 * k, on and L.WHITE or L.SOFT, 0.5)
            if click then L.a = 1; b[2](); return end
        end
    end
    local e = q.list and q.list[q.at]
    if e and e.lock then L.text(dl, E.help(), x + pw / 2, py + 50 * k, 30 * k, L.SOFT, 0.5)
    elseif e then
        local diff = E.compare(worn(slot()), e)
        if e.on or #diff == 0 then L.text(dl, e.on and 'You are wearing this.' or 'No change to your numbers.', x + pw / 2, py + 50 * k, 30 * k, L.SOFT, 0.5) end
        local cw = (pw - 80 * k) / 4
        for i = 1, e.on and 0 or math.min(12, #diff) do
            local d, cx, cy = diff[i], x + 40 * k + ((i - 1) % 4) * cw, py + 22 * k + math.floor((i - 1) / 4) * 32 * k
            local v = signed(d.by, d.percent)
            L.text(dl, fit(d.name, 24 * k, cw - 110 * k), cx, cy, 24 * k, L.SOFT)
            L.text(dl, v, cx + cw - 46 * k, cy - 1 * k, 26 * k, d.good and { 0.50, 1, 0.62 } or L.RED, 1)
        end
    else
        local s, m = p.stats or {}, p.stat_modifiers or {}
        local top = { { 'HP', p.hp_max }, { 'MP', p.mp_max }, { 'Attack', p.attack }, { 'Defense', p.defense } }
        for i, t in ipairs(top) do
            local cx = x + 44 * k + (i - 1) * (pw - 88 * k) / 4
            L.text(dl, t[1], cx, py + 25 * k, 25 * k, L.GOLD); L.text(dl, t[2] or '-', cx + (pw - 88 * k) / 4 - 34 * k, py + 20 * k, 33 * k, L.WHITE, 1)
        end
        L.three(dl, 'glass/line_gold', x + 40 * k, py + 65 * k, pw - 80 * k, 4 * k, 0.1, 6)
        for i, n in ipairs({ 'str', 'dex', 'vit', 'agi', 'int', 'mnd', 'chr' }) do
            local cw = (pw - 88 * k) / 7
            local cx = x + 44 * k + (i - 1) * cw
            local lw = L.text(dl, n:upper(), cx, py + 82 * k, 23 * k, L.SOFT)
            local plus = m[n] or 0
            local vw = L.text(dl, s[n] or '-', cx + lw + 8 * k, py + 79 * k, L.fit(s[n] or '-', 28 * k, cw - lw - (plus ~= 0 and 58 or 16) * k), L.WHITE)
            if plus ~= 0 then L.text(dl, ('%+d'):format(plus), cx + lw + vw + 14 * k, py + 82 * k, L.fit(('%+d'):format(plus), 23 * k, cw - lw - vw - 20 * k), plus > 0 and { 0.50, 1, 0.62 } or L.RED) end
        end
    end
    local t = C.pick(q, q.side .. ':' .. q.row .. ':' .. (q.list and q.at or ''), over, chosen)
    if t then C.draw(dl, t[1], t[2], t[3], t[4], 72 * k, py - (q.list and 14 or 72) * k, k, t[5]) end
    local says = E.help()
    if says then
        local size = 28 * k
        L.image(dl, 'glass/row_dark', sw * 0.18, 18 * k, sw * 0.64, 44 * k, 0.85)
        L.text(dl, fit(says, size, sw * 0.6), sw / 2, 24 * k, size, L.WHITE, 0.5)
    end
    L.a = 1
end
return E
