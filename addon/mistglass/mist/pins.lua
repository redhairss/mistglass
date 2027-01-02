-- Your own pins on the maps: a place, a short note and a colour. Put down from the full map (My pins, or a right click) or with
-- /mist pin. Kept in the settings under pins.list: { zone, x, y, z, name, color }; z is nil where the height isn't known.
local L, K = require('mist.lib'), require('mist.marks')
local N = { data = nil }
N.MOST, N.LONG = 200, 40
N.COLORS = { { 'gold', 'Gold' }, { 'red', 'Red' }, { 'green', 'Green' }, { 'blue', 'Blue' }, { 'violet', 'Violet' }, { 'white', 'White' } }
N.NAMES = { 'Camp', 'Good hunting', 'Notorious monster', 'Chest or coffer', 'Mining', 'Logging', 'Harvesting', 'Fishing', 'Come back here', 'Danger', 'Meeting place', 'Way through', 'Pin' }
local function save() K.version = K.version + 1; if N.save then N.save() end end
local function list() return N.data and N.data.pins.list or {} end
N.list = list
function N.clean(s) return ((s or ''):gsub('[%z\1-\31\127-\255"]', ''):gsub('%s+', ' '):gsub('^ ', ''):sub(1, N.LONG):gsub(' $', '')) end
function N.add(zone, x, y, z, name)
    if not N.data then return nil, 'you need to be in the world for that.' end
    if #list() >= N.MOST then return nil, ('%d pins is the most there is room for. Take one off first.'):format(N.MOST) end
    local function r(v) return v and math.floor(v * 10 + 0.5) / 10 or nil end
    name = N.clean(name)
    if name == '' then local n = 1; for _, p in ipairs(list()) do n = math.max(n, (tonumber(p.name:match('^Pin (%d+)$')) or 0) + 1) end; name = 'Pin ' .. n end
    local p = { zone = zone, x = r(x), y = r(y), z = r(z), name = name, color = 'gold' }
    table.insert(N.data.pins.list, p)
    save()
    return p
end
function N.drop(p) for i, q in ipairs(list()) do if q == p then table.remove(N.data.pins.list, i); save(); return true end end end
function N.name(p, name) name = N.clean(name); if name == '' then return nil, 'Type a name first.' end p.name = name; save(); return name end
function N.paint(p, color) p.color = color; save() end
function N.back(p) table.insert(N.data.pins.list, p); save() end      -- (one that was just taken off)
-- as the maps draw them: marks like any other
function N.marks(zone, t)
    for _, p in ipairs(list()) do if p.zone == zone then t[#t + 1] = { kind = 'pin', zone = p.zone, x = p.x, y = p.y, z = p.z, name = p.name, what = p.name, color = p.color, pin = p } end end
end
K.pins = N.marks
-- the nearest one in this area, and how far
function N.near(zone, x, y)
    local best, far
    for _, p in ipairs(list()) do if p.zone == zone then local d = (p.x - x) ^ 2 + (p.y - y) ^ 2; if not far or d < far then best, far = p, d end end end
    return best, far and math.sqrt(far)
end
function N.sorted(here)                            -- this area's first, then by area and name
    local t = {}
    for i, p in ipairs(list()) do t[i] = p end
    local function zone(p) local z = vana.gamedata.zones[p.zone]; return z and z.name or 'Area ' .. p.zone end
    table.sort(t, function (a, b)
        if (a.zone == here) ~= (b.zone == here) then return a.zone == here end
        local x, y = zone(a), zone(b)
        if x ~= y then return x < y end
        if a.name ~= b.name then return a.name < b.name end
        return a.x == b.x and a.y < b.y or a.x < b.x
    end)
    return t, zone
end
-- /mist pin [note], pin off, pin name NOTE, pin list
function N.command(rest, st, me, tell)
    local what, more = (rest or ''):match('^%s*(%S*)%s*(.-)%s*$')
    what = what:lower()
    if what == 'list' and more == '' then
        local t, zone = N.sorted(st.zone)
        if #t == 0 then return tell('no pins yet. /mist pin and a note puts one where you stand.') end
        for i = 1, math.min(#t, 12) do tell(zone(t[i]) .. ': ' .. t[i].name) end
        return #t > 12 and tell(('and %d more. My pins, on the full map, has them all.'):format(#t - 12)) or nil
    end
    if not st.on or not me then return tell('a pin needs you in the world.') end
    if what == 'off' and more == '' or what == 'name' and more ~= '' then
        local p, far = N.near(st.zone, me.x, me.y)
        if not p or far > 50 then return tell('there is no pin of yours near you.') end
        if what == 'off' then N.drop(p); return tell('the pin "' .. p.name .. '" is gone.') end
        return tell('the pin is called "' .. (N.name(p, more) or p.name) .. '" now.')
    end
    local p, why = N.add(st.zone, me.x, me.y, me.z, rest)
    tell(p and ('pin "%s" put down where you stand. /mist pin off takes it away again.'):format(p.name) or why)
end
return N
