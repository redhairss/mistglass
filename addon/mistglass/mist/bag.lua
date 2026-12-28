-- How full your inventory is: a little square for each place in it, and the number. Other bags can be counted under it.
local L = require('mist.lib')
local G = { seen = {} }
G.MORE = { { 'satchel', 5, 'Satchel' }, { 'sack', 6, 'Sack' }, { 'case', 7, 'Case' } }
G.COLS, G.CELL, G.LINE = 20, 9, 26
-- a bag's { used, room, [place] = true }, or nil while the game can't say (or you don't have that bag)
function G.count(id)
    local ok, b = pcall(vana.game.container, id)
    local room = ok and type(b) == 'table' and (tonumber(b.capacity) or 0) - 1 or 0
    if room < 1 then return nil end
    local t = { used = 0, room = room }
    for i = 1, room do
        local e = b[i]
        if type(e) == 'table' and (e.id or 0) > 0 and e.id < 65535 then t.used = t.used + 1; t[i] = true end
    end
    return t
end
function G.extra(o) local n = 0; for _, m in ipairs(G.MORE) do if o[m[1]] then n = n + 1 end end return n end
function G.size(o) return o.grid and 330 or 170, 54 + G.extra(o) * G.LINE end
local function color(t, o)
    local free = t.room - t.used
    return free <= 0 and L.RED or free <= o.warn and L.YELLOW or L.WHITE
end
function G.draw(dl, x, y, k, st, o, w, h, editing)
    local now = os.clock()
    if not G.at or now - G.at > 0.5 or now < G.at then
        G.at, G.seen = now, { G.count(0) or false }
        for i, m in ipairs(G.MORE) do G.seen[i + 1] = o[m[1]] and G.count(m[2]) or false end
    end
    local t = G.seen[1]
    if not t then if not editing then return end t = { used = 0, room = 80 } end
    L.image(dl, 'glass/shade', x - 18 * k, y - 8 * k, w + 36 * k, h + 16 * k, 0.8)
    local c, z = color(t, o), 38 * k
    L.image(dl, 'menu/items', x + 4 * k, y + 8 * k, z, z)
    L.text(dl, t.used .. '/' .. t.room, x + 52 * k, y + 10 * k, 31 * k, c, 0, true)
    if o.grid then                                                  -- (it fills from the first square: which place a thing is in says nothing)
        local g, gx = G.CELL * k, x + 146 * k
        local rows = math.ceil(t.room / G.COLS)
        local gy = y + 27 * k - rows * g / 2
        for i = 1, t.room do
            local cx, cy = gx + (i - 1) % G.COLS * g, gy + math.floor((i - 1) / G.COLS) * g
            local full = i <= t.used
            dl:AddRectFilled({ cx, cy }, { cx + g - math.max(1, 1.6 * k), cy + g - math.max(1, 1.6 * k) },
                full and L.rgba(c == L.WHITE and 0.45 or c[1], c == L.WHITE and 0.88 or c[2], c == L.WHITE and 1 or c[3], 0.95) or L.rgba(0.02, 0.07, 0.14, 0.75), 0)
        end
    end
    local n = 0
    for i, m in ipairs(G.MORE) do
        if o[m[1]] then
            local b, ry = G.seen[i + 1], y + 52 * k + n * G.LINE * k
            L.text(dl, m[3], x + 52 * k, ry, 22 * k, L.SOFT)
            L.text(dl, b and b.used .. '/' .. b.room or '-', x + w - 10 * k, ry, 22 * k, b and color(b, o) or L.GREY, 1)
            n = n + 1
        end
    end
end
return G
