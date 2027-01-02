-- What is worth a mark on the maps: the places of the quests and missions you have open, and what an area has (ways out, home
-- points, shops and so on). Where they are is maps/marks.lua, made by make_marks.py from the server's own files; what you have
-- open is what the game's quest log says (packet 0x056: at every login and area change, and whenever something moves on).
local L = require('mist.lib')
local bit = require('bit')
local K = { quest = { current = {}, completed = {} }, mission = {}, version = 0, heard = false }
local data
local function all()
    if not data then
        local ok, t = pcall(dofile, L.root .. 'maps\\marks.lua')
        data = ok and type(t) == 'table' and t or { areas = {}, story = {} }
        if not ok then vana.log('mistglass marks: ' .. tostring(t)) end
    end
    return data
end
K.all = all
-- kind -> its picture, how big, which switch shows it, and whether its name is always written
K.KIND = { exit = { 'markers/exit', 20, 'exits', true }, home = { 'markers/homepoint', 30, 'travel' }, book = { 'markers/guide', 26, 'travel' }, maw = { 'markers/violet', 24, 'travel' },
    chocobo = { 'markers/gold', 20, 'travel' }, outpost = { 'markers/flag', 28, 'travel' }, auction = { 'menu/trade', 30, 'shops' }, mail = { 'menu/mail', 26, 'shops' },
    guild = { 'menu/synthesis', 28, 'shops' }, shop = { 'menu/bazaar', 24, 'shops' } }
K.LAYERS = { { 'quests', 'Open quests and missions' }, { 'starts', 'Quests you could start' }, { 'way', 'The way Wayfarer leads you' }, { 'exits', 'Ways out' }, { 'travel', 'Home points and travel' }, { 'shops', 'Shops and services' }, { 'people', 'People nearby' }, { 'grid', 'Map squares' }, { 'pins', 'My own pins' } }

---------------------------------------------------------------- what you have open
local LOGS = { [0x50] = { 'current', 'sandoria' }, [0x90] = { 'completed', 'sandoria' }, [0x58] = { 'current', 'bastok' }, [0x98] = { 'completed', 'bastok' }, [0x60] = { 'current', 'windurst' }, [0xA0] = { 'completed', 'windurst' },
    [0x68] = { 'current', 'jeuno' }, [0xA8] = { 'completed', 'jeuno' }, [0x70] = { 'current', 'other' }, [0xB0] = { 'completed', 'other' }, [0x78] = { 'current', 'outlands' }, [0xB8] = { 'completed', 'outlands' },
    [0x88] = { 'current', 'wotg' }, [0xC8] = { 'completed', 'wotg' } }
local NATION = { [0] = 'sandoria', [1] = 'bastok', [2] = 'windurst' }
local function u32(d, at) local a, b, c, e = d:byte(at + 1, at + 4); return e and a + b * 256 + c * 65536 + e * 16777216 or nil end
local function has(s, n) local b = s and s:byte(math.floor(n / 8) + 1); return b ~= nil and bit.band(b, bit.lshift(1, n % 8)) ~= 0 end
function K.packet(e)
    if e.id ~= 0x056 then return end
    local d = e.data
    local kind = d and #d >= 0x28 and u32(d, 0x24)
    if not kind then return end
    local log = LOGS[kind]
    if log then K.quest[log[1]][log[2]] = d:sub(5, 36)
    elseif kind == 0x80 then K.quest.current.toau = d:sub(5, 20); K.mission.toau, K.mission.wotg = u32(d, 0x18), u32(d, 0x1C)
    elseif kind == 0xC0 then K.quest.completed.toau = d:sub(5, 20)
    elseif kind == 0xFFFF then
        local n, now = u32(d, 4), u32(d, 8)
        for i, area in pairs(NATION) do K.mission[area] = i == n and now or nil end
        K.mission.zilart, K.mission.cop = u32(d, 0x0C), u32(d, 0x10)
    else return end
    K.heard, K.version, K.list = true, K.version + 1, nil
end
-- 'open', 'start' (not begun, not done) or nil
function K.state(key)
    local what, area, n = key:match('^(%a):(%a+):(%d+)$')
    n = tonumber(n)
    if what == 'm' then return K.mission[area] == n and 'open' or nil end
    if has(K.quest.current[area], n) then return 'open' end
    return K.quest.completed[area] and not has(K.quest.completed[area], n) and 'start' or nil
end
local function got(ki)
    local ok, yes = pcall(function () return AshitaCore:GetMemoryManager():GetPlayer():HasKeyItem(ki) end)
    return ok and yes == true
end
local RANK = { m = 1, q = 2 }
-- every quest and mission you have open that has places: missions first
function K.open()
    if K.list then return K.list end
    local t = {}
    for key, s in pairs(all().story) do
        if K.state(key) == 'open' then
            local q = { key = key, name = s[1], places = {} }
            for i = 2, #s do
                local p = s[i]
                if p[7] ~= 1 then q.places[#q.places + 1] = { kind = 'quest', zone = p[1], x = p[2], y = p[3], z = p[4], what = p[5], ki = (p[6] or 0) > 0 and p[6] or nil, quest = s[1], key = key } end
            end
            if #q.places > 0 then t[#t + 1] = q end
        end
    end
    table.sort(t, function (a, b) local x, y = RANK[a.key:sub(1, 1)], RANK[b.key:sub(1, 1)]; if x ~= y then return x < y end if a.name ~= b.name then return a.name < b.name end return a.key < b.key end)
    K.list = t
    return t
end
-- how many of its places are done (only where a key item says so), and how many there are
function K.count(q) local n = 0; for _, p in ipairs(q.places) do p.done = p.ki and got(p.ki) or false; if p.done then n = n + 1 end end return n, #q.places end

---------------------------------------------------------------- one area's marks, by the switches in o; looked at again once a second
local kept = {}
function K.zone(zone, o)
    local now, sig = os.clock(), zone .. '/' .. K.version
    for _, q in ipairs(K.LAYERS) do sig = sig .. (o[q[1]] and '1' or '0') end
    if kept[o] and kept[o].sig == sig and now - kept[o].at < 1 and now >= kept[o].at then return kept[o].list end
    local t = {}
    for _, m in ipairs(all().areas[zone] or {}) do
        local k = K.KIND[m[1]]
        if k and o[k[3]] then
            local name = m[2]
            if m[1] == 'exit' then local to = vana.gamedata.zones[name]; name = to and to.name or 'Another area' end
            t[#t + 1] = { kind = m[1], name = name, x = m[3], y = m[4], z = m[5] }
        end
    end
    if o.starts and K.heard then
        for key, s in pairs(all().story) do
            for i = 2, #s do
                local p = s[i]
                if p[1] == zone and p[7] == 1 and K.state(key) == 'start' then t[#t + 1] = { kind = 'start', zone = zone, x = p[2], y = p[3], z = p[4], what = p[5], quest = s[1], name = s[1] .. ': ' .. p[5] } end
            end
        end
    end
    if o.quests then
        for _, q in ipairs(K.open()) do
            for _, p in ipairs(q.places) do
                if p.zone == zone then p.done = p.ki and got(p.ki) or false; p.name = q.name .. ': ' .. p.what; t[#t + 1] = p end
            end
        end
    end
    if o.pins and K.pins then K.pins(zone, t) end                          -- (your own: pins.lua)
    kept[o] = { sig = sig, at = now, list = t }
    return t
end
function K.picture(m)
    if m.kind == 'quest' then return m.what:find('^The fight') and 'markers/battle' or 'markers/quest', 34 end
    if m.kind == 'start' then return 'markers/npc', 22 end
    if m.kind == 'pin' then return 'markers/pin_' .. (m.color or 'gold'), 36 end
    local k = K.KIND[m.kind]
    return k[1], k[2]
end
-- a tick, for what is done
function K.tick(dl, x, y, s)
    local a, b = L.rgba(0.02, 0.10, 0.05, 1), L.rgba(0.45, 1, 0.55, 1)
    for _, c in ipairs({ { a, s * 0.26 }, { b, s * 0.13 } }) do
        dl:AddLine({ x - s * 0.34, y }, { x - s * 0.06, y + s * 0.28 }, c[1], c[2]); dl:AddLine({ x - s * 0.06, y + s * 0.28 }, { x + s * 0.40, y - s * 0.32 }, c[1], c[2])
    end
end
return K
