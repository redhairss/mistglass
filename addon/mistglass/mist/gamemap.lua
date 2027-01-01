-- The game's own maps for the minimap, map packs included: read from your files, nothing is shipped. Which map a spot is on
-- and how it lies comes from the game's map table and its floor check, found in memory the way boussole (loonsies) and
-- YunaUI do it (both GPL-3.0).
local ffi, bit = require('ffi'), require('bit')
local L = require('mist.lib')
local G = { files = dofile(L.root .. 'maps\\files.lua'), at = -9 }
pcall(ffi.cdef, 'typedef int32_t (__thiscall* MIST_floor_f)(void*, float, float, float);')

-- memory: 14 bytes a map. zone, floor, scale, picture, and where the picture's corner is
local function find(pattern, off) local ok, a = pcall(ashita.memory.find, 'FFXiMain.dll', 0, pattern, off, 0); return ok and a and a ~= 0 and a or nil end
function G.entries(zone)
    if G.table == nil then
        local a = find('8A0D????????5333C05684C95774??8A5424188B7424148B7C2410B9', 0)
        local t = a and ashita.memory.read_uint32(a + 0x1C)
        G.table = t and t ~= 0 and t or false
    end
    local out = {}
    if not G.table then return out end
    for i = 0, 1999 do
        local b = G.table + i * 14
        local z, pic = ashita.memory.read_uint16(b), ashita.memory.read_uint16(b + 8)
        if z == 0 and pic == 0 and i > 10 then break end
        if z == zone then
            local s = ashita.memory.read_uint8(b + 5)
            out[#out + 1] = { floor = ashita.memory.read_uint8(b + 2), scale = math.abs(s >= 128 and s - 256 or s), pic = pic, x = ashita.memory.read_int16(b + 10), y = ashita.memory.read_int16(b + 12) }
        end
    end
    return out
end
function G.floor(x, y, z)
    if G.check == nil then
        G.check = false
        local f, t = find('8B542408568D4424108BF18B4C2410508B44240C', 0), find('8B7424148B4424108B7C240C8B0D', 14)
        if f and t then G.check, G.this = ffi.cast('MIST_floor_f', f), t end
    end
    if not G.check then return 0 end
    local a = ashita.memory.read_uint32(G.this)
    local this = a and a ~= 0 and ashita.memory.read_uint32(a) or 0
    if this == 0 then return nil end                                -- (not in the world yet)
    return tonumber(G.check(ffi.cast('void*', this), x, z, y))
end

-- files: a map pack's first (XIPivot's list, lowest number wins), then the game's
function G.packs()
    if G.list then return G.list end
    G.list = {}
    local base = L.root:match('^(.*)[\\/]addons[\\/]') or L.root      -- Ashita's folder: the add-on is in its addons
    local f = io.open(base .. '\\config\\pivot\\pivot.ini', 'r')
    if not f then return G.list end
    local root, section, names = nil, '', {}
    for l in f:lines() do
        l = l:gsub('[\r\n]', '')
        section = l:match('^%s*%[(.-)%]') or section
        if section == 'settings' then root = l:match('^%s*root_path%s*=%s*(.-)%s*$') or root end
        local n, name = l:match('^%s*(%d+)%s*=%s*(.-)%s*$')
        if section == 'overlays' and n and name ~= '' then names[#names + 1] = { tonumber(n), name } end
    end
    f:close()
    table.sort(names, function (a, b) return a[1] < b[1] end)
    root = (root or base .. '\\polplugins\\DATs'):gsub('[\\/]+$', '')
    for _, n in ipairs(names) do G.list[#G.list + 1] = root .. '\\' .. n[2] .. '\\' end
    return G.list
end
local function read(id)
    local path = G.files.files[id]
    if not path then return nil end
    path = path:gsub('/', '\\') .. '.DAT'
    local from = {}
    for _, p in ipairs(G.packs()) do from[#from + 1] = p end
    from[#from + 1] = (vana.paths.game or ''):gsub('[\\/]+$', '') .. '\\'
    for _, p in ipairs(from) do
        local f = io.open(p .. path, 'rb')
        if f then local d = f:read('*a'); f:close(); local pic = d and G.picture(d); if pic then return pic, p end end
    end
end
local function u32(s, at) local a, b, c, d = s:byte(at + 1, at + 4); return d and a + b * 256 + c * 65536 + d * 16777216 or 0 end
local function le(...) local t = { ... }; for i, v in ipairs(t) do t[i] = string.char(v % 256, math.floor(v / 256) % 256, math.floor(v / 65536) % 256, math.floor(v / 16777216) % 256) end return table.concat(t) end
-- a map file's picture, as a file Direct3D can read: 256 colours as a BMP, a compressed one as a DDS
function G.picture(d)
    local w, h = u32(d, 69), u32(d, 73)
    if u32(d, 65) ~= 40 or w < 64 or w > 4096 or h < 64 or h > 4096 then return nil end
    if d:sub(106, 109) == '3TXD' then
        local n = w * h
        if #d < 117 + n then return nil end
        local b = ffi.new('uint8_t[?]', n)
        ffi.copy(b, d:sub(118, 117 + n), n)
        for i = 0, n - 16, 16 do ffi.fill(b + i, 8, 255) end        -- (its see-through part is half there: a map is solid)
        return 'DDS ' .. le(124, 0x81007, h, w, n, 0, 0) .. ('\0'):rep(44) .. le(32, 4) .. 'DXT3' .. le(0, 0, 0, 0, 0, 0x1000, 0, 0, 0, 0) .. ffi.string(b, n)
    end
    if d:byte(80) ~= 8 or #d < 1133 + w * h then return nil end
    return 'BM' .. le(1078 + w * h, 0, 1078, 40, w, h) .. '\1\0\8\0' .. le(0, w * h, 0, 0, 256, 0) .. d:sub(110, 1133) .. d:sub(1134, 1133 + w * h)
end

-- the map for a spot: { texture, how it lies } or nil. Looked at twice a second; read again only when it's another map.
function G.number(zone, e)
    local list, id = (G.files.zones[zone] or {})[e.floor], 5312 + e.pic
    if not list then return G.files.files[id] and id or nil end     -- (a zone that borrows another's map)
    for _, i in ipairs(list) do if i == id then return i end end
    return list[1]
end
-- your square on that map, as the game's <pos> writes it: 15 a side, 32 of its 512 pixels each, from the 16th
function G.square(zone, x, y)
    local e = zone == G.zone and G.entry
    if not e then return nil end
    local k = e.scale / 5
    local c, r = math.floor((x * k - e.x - 16) / 32), math.floor((-y * k - e.y - 16) / 32) + 1
    return c >= 0 and c <= 14 and r >= 1 and r <= 15 and ('(%s-%d)'):format(string.char(65 + c), r) or nil
end
-- for the big map: every level of an area (each floor once), and one level's picture with how it lies
function G.levels(zone)
    local out, seen = {}, {}
    for _, e in ipairs(G.entries(zone)) do if e.scale ~= 0 and not seen[e.floor] then seen[e.floor] = true; out[#out + 1] = e end end
    table.sort(out, function (a, b) return a.floor < b.floor end)
    return out
end
function G.sheet(zone, e)
    local id = G.number(zone, e)
    local pic = id and read(id)
    local tex = pic and L.texture(pic)
    local k = e.scale / 5
    return tex and { tex = tex, info = { e.x / k, -e.y / k, k, 512, 512 } } or nil
end
function G.get(zone, x, y, z)
    if zone == G.zone and os.clock() - G.at < 0.5 then return G.now end
    G.at = os.clock()
    if zone ~= G.zone then G.zone, G.now, G.key, G.entry, G.all = zone, nil, nil, nil, G.entries(zone) end
    if #G.all == 0 then return nil end
    local floor = G.floor(x, y, z)
    if not floor then return G.now end
    local e
    for _, m in ipairs(G.all) do if m.floor == floor then e = m; break end end
    e = e or G.all[1]
    if e.scale == 0 then G.entry = nil; return nil end
    G.entry = e
    if G.key == e.floor then return G.now end
    G.key, G.now = e.floor, nil
    local id = G.number(zone, e)
    local pic, from = nil, nil
    if id then pic, from = read(id) end
    local tex = pic and L.texture(pic)
    vana.log(('mistglass minimap: zone %d floor %d, %s'):format(zone, e.floor, tex and G.files.files[id] .. ' from ' .. from or 'no map of the game\'s (' .. tostring(id) .. ')'))
    if tex then
        local k = e.scale / 5                                       -- the map's 512 squares to a yalm
        G.now = { tex = tex, info = { e.x / k, -e.y / k, k, 512, 512 } }
    end
    return G.now
end
return G
