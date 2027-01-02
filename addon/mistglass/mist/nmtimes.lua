-- NM timers: when a notorious monster falls near you, the time is noted and the piece counts down to when it can
-- be back. How long each stays away is maps/nm_times.lua, made by tools/make_nm_times.py from the server's own files:
-- timed ones have a soonest and a latest time; lottery ones only a soonest, from then on they can take a stand-in's place.
-- Kept in the settings: nmlist = { list = { { id, name, zone, kind, at, lo, hi, note, up }, ... }, beat }, times as os.time().
local L = require('mist.lib')
local bit = require('bit')
local N = { data = nil, st = nil }
N.ROW, N.TOP, N.MOST = 52, 34, 20
local KEEP, GAP = 3 * 3600, 180                    -- (gone from the list this long after the last moment; away longer than GAP: out of the game)
local GREEN = { 0.55, 1, 0.62 }
local function save() if N.save then N.save() end end
local rows
local function known(id)
    if not rows then
        rows = {}
        local ok, t = pcall(dofile, L.root .. 'maps\\nm_times.lua')
        if not ok then vana.log('mistglass monster times: ' .. tostring(t)) end
        for _, r in ipairs(ok and type(t) == 'table' and t or {}) do for _, i in ipairs(r[6]) do rows[i] = r end end
    end
    return rows[id]
end
N.known = known
local function list() return N.data and N.data.nmlist.list or {} end
N.list = list
-- the three settings of the server that change a wait, when it runs on this PC: read from its own file, else what it starts with
function N.rules()
    if N.read_rules then return N.read_rules end
    local r, text = { mode = nil, timed = 1, lottery = 1 }, nil
    local S = L.root:find('\\', 1, true) and '\\' or '/'
    for _, up in ipairs({ '..' .. S .. '..' .. S .. '..' .. S, '..' .. S .. '..' .. S .. '..' .. S .. '..' .. S }) do
        local f = not text and io.open(L.root .. up .. 'server' .. S .. 'settings' .. S .. 'main.lua', 'rb')
        if f then text = f:read('*a'); f:close() end
    end
    if text then
        local function n(key) return tonumber(text:match('\n%s*' .. key .. '%s*=%s*(%-?[%d.]+)')) end
        r.here, r.mode = true, n('NM_TIMER_MODE') or 1
        local t, l = n('NM_TIMED_RESPAWN') or 1, n('NM_LOTTERY_COOLDOWN') or 1
        r.timed, r.lottery = t > 0 and t or 1, l >= 0 and l or 1
    end
    N.read_rules = r
    return r
end
-- what happens to a timed wait while you are out of the game: 'stop' (it goes on where it was), 'run', or 'over' (it starts anew)
function N.away()
    local r = N.rules()
    if r.mode then return r.mode == 0 and 'over' or r.mode == 2 and 'run' or 'stop' end
    return N.data and N.data.nms.pause == false and 'run' or 'stop'
end
local function find(id) for i, t in ipairs(list()) do if t.id == id then return t, i end end end
function N.drop(id) local _, i = find(id); if i then table.remove(N.data.nmlist.list, i); save() end end
function N.clear() if N.data then N.data.nmlist.list = {}; save() end end
function N.fell(id, name)
    local r = known(id)
    if not r or not N.data then return end
    local rules, now = N.rules(), os.time()
    local by = r[1] == 'l' and rules.lottery or rules.timed
    local lo, hi = math.floor(r[2] * by), math.floor(r[3] * by)
    if r[1] == 't' then lo, hi = math.max(60, lo), math.max(60, hi) end
    local zone = math.floor(id / 4096) % 4096
    local t = find(id)
    if not t then
        t = { id = id }
        local all = N.data.nmlist.list
        local other = r[4]:match('^or (.+)') or r[4]:match('^then (.+)')
        if other then                              -- (two that take turns: one wait for both)
            for i = #all, 1, -1 do if all[i].zone == zone and all[i].name:sub(1, #other) == other then table.remove(all, i) end end
        end
        all[#all + 1] = t
        if #all > N.MOST then table.remove(all, 1) end
    end
    t.name, t.zone, t.kind, t.at, t.lo, t.hi, t.note, t.up, t.told = name or r[5], zone, r[1], now, lo, hi, r[4], nil, nil
    N.data.nmlist.beat = now
    save()
    return t
end
local function u32(d, at) local a, b, c, e = d:byte(at + 1, at + 4); return e and a + b * 256 + c * 65536 + e * 16777216 or 0 end
local last, last_at = nil, -9
function N.packet(e)                               -- the game's own "defeats" (6) and "falls to the ground" (20)
    local d = e.data
    if e.id ~= 0x029 or type(d) ~= 'string' or #d < 0x1A or not N.data or not N.data.nms.on then return end
    local msg = (d:byte(0x19) + d:byte(0x1A) * 256) % 32768
    if msg ~= 6 and msg ~= 20 then return end
    local id = u32(d, 0x08)
    if id == last and os.clock() - last_at < 5 then return end
    if not known(id) then return end
    last, last_at = id, os.clock()
    local ok, m = pcall(vana.game.entity, id % 4096)
    N.fell(id, ok and m and m.id == id and m.name ~= '' and m.name or nil)
end
-- 'wait' (until the soonest), 'open' (it can be back), 'late' (the latest has passed) or 'up' (seen alive), and the seconds left
function N.state(t, now)
    now = now or os.time()
    if t.up then return 'up', 0 end
    local a, b = t.at + t.lo - now, t.at + t.hi - now
    if a > 0 then return 'wait', a, b end
    if t.kind == 'l' then return 'open', 0 end
    if b > 0 then return 'open', b end
    return 'late', 0
end
local looked, first = -9, true
function N.tick(st)
    N.st = st
    local now = os.clock()
    if not N.data or now - looked < 1 and now >= looked then return end
    looked = now
    local q, time, changed = N.data.nmlist, os.time(), false
    if #q.list == 0 then q.beat = time; return end
    local gap = time - (tonumber(q.beat) or time)
    if gap > GAP then                              -- (you were out of the game: what a timed wait does then is the server's rule)
        local away = N.away()
        for i = #q.list, 1, -1 do
            local t = q.list[i]
            if t.kind == 't' and not t.up then if away == 'stop' then t.at = t.at + gap elseif away == 'over' then table.remove(q.list, i) end end
        end
        changed = true
    end
    if gap >= 60 or gap < 0 then changed = true end
    for i = #q.list, 1, -1 do
        local t = q.list[i]
        if t.zone == st.zone then                  -- seen alive again: it's up; seen no more after that: somebody else's, or it went
            local ok, e = pcall(vana.game.entity, t.id % 4096)
            local alive = ok and e and e.id == t.id and (e.hpp or 0) > 0 and (e.render_flags == nil or bit.band(e.render_flags, 0x200) ~= 0)
            if alive and time - t.at > 30 and not t.up then t.up, changed = time, true; if N.data.nms.tell and N.say then N.say(t.name .. ' is up.') end end
        end
        local what = N.state(t, time)
        if what == 'open' and not t.told then
            t.told, changed = true, true
            if N.data.nms.tell and N.say then N.say(('%s can be back in %s.'):format(t.name, N.place(t.zone))) end
        end
        if t.up and time - t.up > 900 or time - t.at - math.max(t.lo, t.hi) > KEEP then table.remove(q.list, i); changed = true end
    end
    if changed then q.beat = time; save() end
end
function N.place(zone) local z = vana.gamedata.zones[zone]; return z and z.name or 'Area ' .. zone end
function N.long(s)                                 -- "21 h 05 m", "12 m", and the last minutes to the second
    s = math.max(0, math.floor(s))
    if s < 600 then return ('%d:%02d'):format(math.floor(s / 60), s % 60) end
    local m = math.floor((s + 59) / 60)
    return m >= 2880 and ('%d d %d h'):format(math.floor(m / 1440), math.floor(m % 1440 / 60)) or m >= 60 and ('%d h %02d m'):format(math.floor(m / 60), m % 60) or m .. ' m'
end
-- what is said about one: the big words, the small ones, and a colour
function N.words(t, now)
    local what, a, b = N.state(t, now)
    local more = (t.note or '') ~= '' and t.note or nil
    if what == 'up' then return 'It is up', nil, GREEN end
    if what == 'wait' then return N.long(a), t.kind == 't' and b > a and 'at most ' .. N.long(b) or t.kind == 'l' and 'then by chance' or more, L.WHITE end
    if what == 'open' then return 'can be back', t.kind == 't' and 'at most ' .. N.long(a) or more or 'when a stand-in falls', L.GOLD end
    return 'should be back', more, L.GOLD
end
function N.sorted()
    local t, now, here = {}, os.time(), N.st and N.st.zone
    for i, q in ipairs(list()) do t[i] = q end
    local function key(q) local what, a = N.state(q, now); return what == 'up' and -2 or what ~= 'wait' and -1 or a end
    local only = N.data and N.data.nms.here
    if only then for i = #t, 1, -1 do if t[i].zone ~= here then table.remove(t, i) end end end
    table.sort(t, function (a, b) local x, y = key(a), key(b); if x ~= y then return x < y end return a.id < b.id end)
    return t
end
local function samples() local n = os.time(); return { { id = 1, name = 'Leaping Lizzy', zone = 107, kind = 'l', at = n - 4000, lo = 3600, hi = 3600, note = '' }, { id = 2, name = 'Morbolger', zone = 193, kind = 't', at = n - 9000, lo = 75600, hi = 86400, note = '' } } end
function N.draw(dl, x, y, k, st, o, w, h, editing)
    N.st = st
    local t = N.sorted()
    if #t == 0 then if not editing then return end t = samples() end
    local n, now, rh = math.min(#t, o.rows), os.time(), N.ROW * k
    local more = #t - n
    L.image(dl, 'glass/shade', x - 18 * k, y - 8 * k, w + 36 * k, N.TOP * k + n * rh + (more > 0 and 24 or 0) * k + 14 * k, 0.85)
    L.text(dl, 'NM timers', x, y, 22 * k, L.GOLD, 0, true)
    for i = 1, n do
        local q, ry = t[i], y + N.TOP * k + (i - 1) * rh
        local big, small, col = N.words(q, now)
        local what, a = N.state(q, now)
        local bw = L.width(big, 22 * k, true)
        L.text(dl, big, x + w, ry, 22 * k, col, 1, true)
        L.text(dl, L.cut(q.name, 22 * k, w - bw - 12 * k), x, ry, 22 * k, q.zone == st.zone and L.WHITE or L.SOFT)
        local sw = small and L.width(small, 18 * k) or 0
        if small then L.text(dl, small, x + w, ry + 23 * k, 18 * k, L.SOFT, 1) end
        L.text(dl, L.cut(N.place(q.zone), 18 * k, w - sw - 12 * k), x, ry + 23 * k, 18 * k, L.GREY)
        local part = what == 'wait' and q.lo > 0 and 1 - a / q.lo or 1
        L.image(dl, 'glass/line_empty', x, ry + 44 * k, w, 4 * k, 0.8)
        L.part(dl, 'glass/line_fill', x, ry + 44 * k, w, 4 * k, math.max(0, math.min(1, part)), 1, col[1], col[2], col[3])
    end
    if more > 0 then L.text(dl, ('and %d more: /mist nms list'):format(more), x + w, y + N.TOP * k + n * rh, 18 * k, L.SOFT, 1) end
end
function N.command(rest, tell)
    local w = (rest or ''):lower():match('^%s*(.-)%s*$')
    if w == 'clear' then N.clear(); return tell('no monsters are timed any more.') end
    if w ~= 'list' then return tell('/mist nms list, /mist nms clear. Only /mist nms turns the piece on or off.') end
    local t = N.sorted()
    if #t == 0 then return tell('no timers yet. One starts when a notorious monster falls near you.') end
    for _, q in ipairs(t) do local big, small = N.words(q); tell(('%s, %s: %s%s'):format(q.name, N.place(q.zone), big, small and ' (' .. small .. ')' or '')) end
end
return N
