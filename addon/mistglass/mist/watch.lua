-- Item watch: how many you carry of the things you're after ("Beehive Chip 7 / 12"), and a warning when what you use runs low.
-- Kept in the settings under watched.list: { id, name, n, low }: low = warn at n or fewer; otherwise n is how many you want (0: only count).
local L, P = require('mist.lib'), require('mist.panes')
local W = { data = nil, said = nil, asked = nil }
W.ROW, W.MOST = 36, 12
local BAGS = { 0, 5, 6, 7, 8, 10, 11, 12, 13, 14, 15, 16 }           -- what is with you: inventory, satchel, sack, case, wardrobes
local GREEN = { 0.55, 1, 0.62 }
local function list() return W.data and W.data.watched.list or {} end
W.list = list
local function save() if W.save then W.save() end end
local have, at = nil, -9
function W.count(id)
    local now = os.clock()
    if not have or now - at > 0.5 or now < at then
        have, at = {}, now
        for _, b in ipairs(BAGS) do
            local ok, bag = pcall(vana.game.container, b)
            for i = 1, ok and type(bag) == 'table' and (tonumber(bag.capacity) or 1) - 1 or 0 do
                local e = bag[i]
                if type(e) == 'table' and (e.id or 0) > 0 and e.id < 65535 then have[e.id] = (have[e.id] or 0) + (e.count or 1) end
            end
        end
    end
    return have[id] or 0
end
function W.in_bag()                                -- what you carry that comes in stacks and isn't watched yet
    W.count(0)
    local t = {}
    for id in pairs(have) do
        local i, on = L.itemdata(id), false
        for _, e in ipairs(list()) do on = on or e.id == id end
        if i and (i.stack or 1) > 1 and not on then t[#t + 1] = { id = id, name = i.name } end
    end
    table.sort(t, function (a, b) return a.name < b.name end)
    return t
end
local function find(id) for i, e in ipairs(list()) do if e.id == id then return e, i end end end
function W.put(id, n, low)
    local i = L.itemdata(id)
    if not i then return nil, "there's no such item." end
    local e = find(id)
    if not W.data then return nil, 'you need to be in the world for that.' end
    if not e then
        if #list() >= W.MOST then return nil, ('%d items is the most it can watch. Take one off first.'):format(W.MOST) end
        e = { id = id, name = i.name }; table.insert(W.data.watched.list, e)
    end
    e.n, e.low = math.max(0, math.min(9999, math.floor(n or 0))), low and true or false
    W.data.watch.on = true
    save()
    return e
end
function W.drop(id) local e, i = find(id); if e then table.remove(W.data.watched.list, i); save() end return e and e.name end
function W.clear() W.data.watched.list = {}; save() end
function W.phrase(e) return e.low and ('a warning at %d or fewer'):format(e.n) or e.n > 0 and ('until you have %d'):format(e.n) or 'just counted' end
-- "Beehive Chip 12", "low Shihei 30": the name is looked up, which can take a few seconds for something you don't have
function W.add(text, tell)
    text = (text or ''):gsub('%s+', ' '):gsub('^ ', ''):gsub(' $', '')
    local low = text:lower():find('^low ') ~= nil
    if low then text = text:sub(5) end
    local name, n = text:match('^(.-) (%d+)$')
    name = (name or text):gsub('^["\']', ''):gsub('["\']$', '')
    if name == '' then return tell('type an item\'s name first, and how many you want: Beehive Chip 12.') end
    W.asked = { name = name, n = tonumber(n) or low and 20 or 0, low = low, tell = tell, till = os.clock() + 20 }
    W.look()
end
function W.look()
    local a = W.asked
    if not a then return end
    local id = P.number(a.name)
    if not id then
        P.names_asked = true
        if not a.told then a.told = true; a.tell('looking up ' .. a.name .. '...') end
        if not P.names_all and os.clock() < a.till then return end
        id = P.number(a.name)
    end
    W.asked, P.names_asked = nil, nil
    if not id then return a.tell("there's no item called " .. a.name .. '. Type it the way the game does.') end
    local e, why = W.put(id, a.n, a.low)
    a.tell(e and ('watching %s: %s.'):format(e.name, W.phrase(e)) or why)
end
function W.command(rest, tell)
    local what, more = rest:match('^(%S+)%s*(.-)%s*$')
    local w = what:lower()
    if w == 'list' then
        local t = {}
        for i, e in ipairs(list()) do t[i] = ('%s (%s)'):format(e.name, W.phrase(e)) end
        return tell(#t > 0 and 'watching ' .. table.concat(t, ', ') .. '.' or 'nothing is watched yet. /mist watch Beehive Chip 12 starts one.')
    elseif w == 'clear' then W.clear(); return tell('nothing is watched any more.')
    elseif w == 'off' and more ~= '' then
        for _, e in ipairs(list()) do if e.name:lower() == more:lower() then W.drop(e.id); return tell(e.name .. ' isn\'t watched any more.') end end
        return tell("it isn't watching anything called " .. more .. '.')
    end
    W.add(rest, tell)
end
local function ammo(o)                             -- what you shoot or throw, once there isn't much left of it
    if not o.ammo then return end
    local ok, eq = pcall(vana.game.equipment)
    local s = ok and eq and eq[3]
    if not s or (s.index or 0) == 0 then return end
    local okb, bag = pcall(vana.game.container, s.container)
    local e = okb and bag and bag[s.index]
    local i = e and L.itemdata(e.id)
    if not i or (i.stack or 1) <= 1 or find(e.id) then return end
    local n = W.count(e.id)
    if n <= o.few then return { id = e.id, name = i.name, n = o.few, low = true } end
end
local had = {}
local function tools(o, t)                         -- a ninja's tools, once there aren't many of a kind you carried left
    local p = W.st and W.st.player
    if not o.ammo or not p or p.main_job ~= 13 and p.sub_job ~= 13 then return end
    W.count(0)
    for id in pairs(have) do if had[id] == nil then local i = L.listed(id); had[id] = i and i.ah_name == 'ninja_tools' and i.name or false end end
    local ids = {}
    for id, n in pairs(had) do if n and W.count(id) <= o.few and not find(id) then ids[#ids + 1] = id end end
    table.sort(ids)
    for _, id in ipairs(ids) do t[#t + 1] = { id = id, name = had[id], n = o.few, low = true } end
end
function W.rows(o)
    local t = {}
    local a = ammo(o)
    if a then t[1] = a end
    tools(o, t)
    for _, e in ipairs(list()) do t[#t + 1] = e end
    return t
end
local was, hit = {}, {}
local SAMPLE = { { id = 4099, name = 'Beehive Chip', n = 12, now = 7 }, { id = 1179, name = 'Shihei', n = 30, low = true, now = 18 } }
function W.draw(dl, x, y, k, st, o, w, h, editing)
    W.st = st
    local rows = W.rows(o)
    if #rows == 0 then if not editing then return end rows = SAMPLE end
    local n, rh, now = math.min(#rows, o.rows), W.ROW * k, os.clock()
    L.image(dl, 'glass/shade', x - 18 * k, y - 10 * k, w + 36 * k, n * rh + 20 * k, 0.85)
    for i = 1, n do
        local e, ry = rows[i], y + (i - 1) * rh
        local c = e.now or W.count(e.id)
        local done, short = not e.low and e.n > 0 and c >= e.n, e.low and c <= e.n
        if was[e.id] and c ~= was[e.id] then hit[e.id] = now end
        was[e.id] = c
        local lit = hit[e.id] and math.max(0, 1 - (now - hit[e.id]) / 0.8) or 0
        if lit > 0 then L.image(dl, 'glass/row_pick', x - 8 * k, ry, w + 16 * k, rh - 2 * k, 0.7 * lit) end
        if not L.item(dl, e.id, x, ry + 2 * k, 30 * k) then L.image(dl, 'menu/items', x, ry + 2 * k, 30 * k, 30 * k, 0.8) end
        local s = e.low and tostring(c) or e.n > 0 and ('%d / %d'):format(c, e.n) or tostring(c)
        local col = short and (c == 0 and L.RED or L.YELLOW) or done and GREEN or L.WHITE
        local sw = L.width(s, 24 * k, true)
        L.text(dl, s, x + w, ry + 4 * k, 24 * k, col, 1, true)
        local room = w - sw - 50 * k
        if short then local lw = L.width('low', 18 * k); L.text(dl, 'low', x + w - sw - 8 * k, ry + 9 * k, 18 * k, col, 1); room = room - lw - 8 * k
        elseif done then local mx, my, m = x + w - sw - 26 * k, ry + 8 * k, L.rgba(GREEN[1], GREEN[2], GREEN[3], 1); dl:AddLine({ mx, my + 9 * k }, { mx + 6 * k, my + 15 * k }, m, 3 * k); dl:AddLine({ mx + 6 * k, my + 15 * k }, { mx + 17 * k, my + 2 * k }, m, 3 * k); room = room - 26 * k end
        L.text(dl, L.cut(e.name, 22 * k, room), x + 38 * k, ry + 5 * k, 22 * k, L.WHITE)
    end
end
return W
