-- Dynamis: how long the run has left, and the monsters that add time, checked off as they go down. The game only says the
-- minutes now and then, so this needs a server that tells: XI: Forever Offline with Mistglass's own server file
-- (server/mistglass_dynamis.lua) answers "!mgdyna on" with "[MG:D]" lines, read here and kept out of the chat log.
local L, G = require('mist.lib'), require('mist.gamemap')
local D = { list = {}, rows = {}, tries = 0, asked = -99 }
D.TOP, D.ROW = 76, 26
local ZONES = { [39] = 1, [40] = 1, [41] = 1, [42] = 1, [134] = 1, [135] = 1, [185] = 1, [186] = 1, [187] = 1, [188] = 1 }
local function send(what) pcall(vana.chat.run, '/say !mgdyna ' .. what, nil, true) end
local function clear() D.zone, D.ends, D.list, D.plus, D.on = nil, nil, {}, nil, nil end
function D.text_in(e)
    local s = e.message
    if type(s) ~= 'string' then return false end
    local at = select(2, s:find('^[^%w%[]*%[MG:D%]'))
    if not at then return false end
    local line, now = s:sub(at + 1), os.clock()
    e.blocked = true
    if line:find('^hello') then
        clear(); D.known, D.tries, D.asked = true, 0, -99
        if D.on_known then D.on_known() end
        return true
    end
    if line:find('^off') then D.on = nil; return true end
    local zone, left = line:match('^run|(%d+)|(%d+)')
    if zone then
        zone = tonumber(zone)
        if D.zone ~= zone then clear(); D.zone = zone end
        D.on, D.ends, D.heard = true, now + tonumber(left), now
        return true
    end
    local z, id, min, done, x, y, name = line:match('^ext|(%d+)|(%d+)|(%d+)|(%d)|([-%d.]+)|([-%d.]+)|([^%c\127-\255]+)')
    if z and tonumber(z) == D.zone then
        id, done = tonumber(id), done == '1'
        local r
        for _, o in ipairs(D.list) do if o.id == id then r = o end end
        if not r then r = { id = id, done = done }; D.list[#D.list + 1] = r; table.sort(D.list, function (a, b) return a.id < b.id end) end
        if done and not r.done then D.plus = { min = tonumber(min), at = now, id = id } end
        r.min, r.done, r.x, r.y, r.name = tonumber(min), done, tonumber(x), tonumber(y), name
    end
    return true
end
-- the server says hello as you come in; asked without it when Mistglass was loaded again in the middle of a run
function D.tick(st, seen, wanted)
    local now = os.clock()
    if st.zone ~= D.here then D.here, D.tries, D.asked = st.zone, 0, -99; if D.zone ~= st.zone then clear() end end
    if not ZONES[st.zone] or not (D.known or seen) then return end
    if not wanted then if D.on then clear(); D.tries = 0; send('off') end return end
    if not D.on and D.tries < 3 and now - D.asked > 6 then D.asked, D.tries = now, D.tries + 1; send('on') end
end
function D.leave() if D.on then send('off') end end
function D.clock(s) s = math.max(0, math.floor(s)); return ('%d:%02d:%02d'):format(math.floor(s / 3600), math.floor(s / 60) % 60, s % 60) end
local function long(min) return min >= 60 and (min % 60 > 0 and ('%d h %d min'):format(min / 60, min % 60) or ('%d h'):format(min / 60)) or ('%d min'):format(min) end

local EXAMPLE = { { id = 1, name = 'Manifest Icon', min = 20, done = true, sq = '(F-9)' }, { id = 2, name = 'Avatar Icon', min = 20, sq = '(H-8)' }, { id = 3, name = 'Avatar Icon', min = 10, sq = '(I-6)' }, { id = 4, name = 'Tzee Xicu Idol', min = 30, sq = '(J-9)' } }
function D.draw(dl, x, y, k, st, o, w, h, editing)
    local now = os.clock()
    local list, left = D.list, D.ends and D.zone == st.zone and D.ends - now
    if not left then
        D.rows = {}
        if not editing then return end
        list, left = EXAMPLE, 3134
    end
    local more, rows = 0, {}
    for _, r in ipairs(list) do
        if not r.done then more = more + r.min end
        if o.list and (o.done or not r.done) then rows[#rows + 1] = r end
    end
    D.rows, D.more = rows, more
    local top = #list > 0 and o.more and D.TOP or 50
    L.image(dl, 'glass/shade', x - 22 * k, y - 12 * k, w + 44 * k, (top + #rows * D.ROW + 24) * k, 0.85)
    local c, a = L.WHITE, 1
    if left < 180 then c, a = { 1, 0.46, 0.38 }, 0.8 + 0.2 * math.sin(now * 6) elseif left < 600 then c = L.GOLD end
    L.text(dl, 'Dynamis', x, y + 6 * k, 25 * k, L.GOLD, 0, true)
    L.text(dl, D.clock(left), x + w, y, 36 * k, c, 1, true, a)
    local p = D.plus and now - D.plus.at < 8 and D.plus
    if #list > 0 and o.more then
        if p then L.text(dl, ('+%d minutes!'):format(p.min), x, y + 46 * k, 23 * k, { 0.55, 1, 0.62 }, 0, true, math.min(1, 8 - (now - p.at)))
        else L.text(dl, more > 0 and 'Can still add ' .. long(more) or 'All the extra time is yours', x, y + 47 * k, 21 * k, L.SOFT) end
    end
    for i, r in ipairs(rows) do
        local ry = y + (top + (i - 1) * D.ROW) * k
        local fresh, dim = p and p.id == r.id, r.done and 0.55 or 1
        if fresh then dim = 1 end
        local by, z = ry + 4 * k, 17 * k
        dl:AddRectFilled({ x, by }, { x + z, by + z }, L.rgba(0.01, 0.05, 0.12, 0.8), 3 * k)
        dl:AddRect({ x, by }, { x + z, by + z }, r.done and L.rgba(1, 0.80, 0.38, 0.9) or L.rgba(0.45, 0.78, 0.90, 0.85), 3 * k)
        if r.done then
            local m = L.rgba(0.55, 1, 0.62, 1)
            dl:AddLine({ x + 3 * k, by + 8 * k }, { x + 7 * k, by + 13 * k }, m, 3 * k); dl:AddLine({ x + 7 * k, by + 13 * k }, { x + 15 * k, by + 2 * k }, m, 3 * k)
        end
        L.text(dl, ('+%d'):format(r.min), x + w, ry, 22 * k, r.done and { 0.55, 1, 0.62 } or L.WHITE, 1, true, dim)
        local room = w - 74 * k
        -- (only on an area with one map: on another floor's the square would be wrong)
        local sq = o.place and (r.sq or r.x and G.zone == st.zone and #(G.all or {}) == 1 and G.square(st.zone, r.x, r.y))
        if sq then L.text(dl, sq, x + w - 46 * k, ry + 2 * k, 19 * k, L.SOFT, 1, false, dim); room = room - 58 * k end
        L.text(dl, L.cut(r.name, 22 * k, room), x + 26 * k, ry, 22 * k, L.WHITE, 0, false, dim)
    end
end
return D
