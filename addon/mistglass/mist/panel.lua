-- The settings window's parts: cards with rows of switches, sliders, choices and buttons. config.lua says what is on each page.
-- A page is a list of cards { title, items, wide }; an item is { kind, id, label, help, get, set, ... }.
local imgui, L = require('imgui'), require('mist.lib')
local P = { hits = {}, scroll = 0 }
local g = {}                                       -- this frame: dl, k, the mouse, and what of the page is in view
P.g = g

function P.begin(dl, k, hover, click, mx, my)
    g.dl, g.k, g.hover, g.click, g.mx, g.my, g.top, g.foot = dl, k, hover, click, mx, my, nil, nil
    g.down = imgui.IsMouseDown(0)
    P.hits = {}
    if P.drag and not g.down then P.drag = nil end
end
function P.over(id, x, y, w, h)
    P.hits[id] = { x, y, w, h, g.top, g.foot }
    if P.drag or not g.hover or g.top and (g.my < g.top or g.my >= g.foot) then return false end
    return g.mx >= x and g.mx < x + w and g.my >= y and g.my < y + h
end
local wrapped, kept = {}, 0
function P.wrap(s, size, w)
    local key = s .. '|' .. math.floor(size * 10) .. '|' .. math.floor(w) .. '|' .. tostring(L.skin)
    if wrapped[key] then return wrapped[key] end
    if kept > 600 then wrapped, kept = {}, 0 end
    local out = {}
    for part in (s .. '\n'):gmatch('(.-)\n') do
        local line = ''
        for word in part:gmatch('%S+') do
            local try = line == '' and word or line .. ' ' .. word
            if line ~= '' and L.width(try, size) > w then out[#out + 1] = line; line = word else line = try end
        end
        out[#out + 1] = line
    end
    wrapped[key] = out; kept = kept + 1
    return out
end
local function lines(s, x, y, size, w, col)
    for i, t in ipairs(P.wrap(s, size, w)) do L.text(g.dl, t, x, y + (i - 1) * size * 1.12, size, col, 0, false, 1, true) end
end
local function tall(s, size, w) return s and #P.wrap(s, size, w) * size * 1.12 or 0 end

-- small parts -----------------------------------------------------------------------------------------------------------------
function P.edge(x, y, w, h, gold, a, r)
    local c = gold and { 1, 0.86, 0.45 } or L.tone(1.25)
    g.dl:AddRect({ x, y }, { x + w, y + h }, L.rgba(c[1], c[2], c[3], a), r or 7 * g.k)
end
function P.switch(x, y, on, over)
    local k, dl = g.k, g.dl
    local w, h, c = 50 * k, 26 * k, L.tone(1.45)
    dl:AddRectFilled({ x, y }, { x + w, y + h }, L.rgba(0.02, 0.04, 0.07, 0.85), h / 2)
    if on then
        for i = 1, 2 do dl:AddRectFilled({ x - i * k, y - i * k }, { x + w + i * k, y + h + i * k }, L.rgba(c[1], c[2], c[3], 0.18), h / 2 + i * k) end
        dl:AddRectFilled({ x + 1.5 * k, y + 1.5 * k }, { x + w - 1.5 * k, y + h - 1.5 * k }, L.rgba(c[1], c[2], c[3], 1), h / 2)
    end
    dl:AddRect({ x, y }, { x + w, y + h }, over and L.rgba(1, 0.86, 0.45, 1) or L.rgba(0.6, 0.7, 0.78, on and 0.9 or 0.55), h / 2)
    dl:AddCircleFilled({ on and x + w - h / 2 or x + h / 2, y + h / 2 }, h / 2 - 5 * k, on and L.rgba(0.96, 1, 1, 1) or L.rgba(0.58, 0.64, 0.70, 1), 20)
    return w
end
function P.button(id, label, x, y, w, h, gold, dim)
    local k, over = g.k, not dim and P.over(id, x, y, w, h)
    if dim then P.hits[id] = nil end
    L.well(g.dl, x, y, w, h, gold or over, gold and 0.95 or over and 0.7 or 0.6, 6 * k)
    if P.dark and L.laid then L.laid('glass/gauge_fill', x, y, w, math.max(13, h), 1) end      -- (light words: the bar under it is dark)
    P.edge(x, y, w, h, gold or over, dim and 0.25 or over and 1 or 0.7, 6 * k)
    L.text(g.dl, L.cut(label, 23 * k, w - 12 * k), x + w / 2, y + h / 2 - 13 * k, 23 * k, dim and L.GREY or L.WHITE, 0.5, false, 1, true)
    return over and g.click
end
function P.width(label) return L.width(label, 23 * g.k) + 36 * g.k end
-- from lo to hi along x..x+w; the value while it's pulled, and whether it changed
function P.slider(id, x, y, w, v, lo, hi)
    local k, dl, h = g.k, g.dl, 8 * g.k
    local over = P.over(id, x - 10 * k, y - 14 * k, w + 20 * k, 28 * k)
    if over and g.click then P.drag = id end
    local new
    if P.drag == id then
        local mx = imgui.GetMousePos()
        new = lo + math.max(0, math.min(1, (mx - x) / w)) * (hi - lo); v = new
    end
    local part, c = math.max(0, math.min(1, (v - lo) / (hi - lo))), L.tone(1.45)
    dl:AddRectFilled({ x, y - h / 2 }, { x + w, y + h / 2 }, L.rgba(0.02, 0.04, 0.07, 0.9), h / 2)
    if part > 0 then dl:AddRectFilled({ x, y - h / 2 }, { x + math.max(h, w * part), y + h / 2 }, L.rgba(c[1], c[2], c[3], 1), h / 2) end
    dl:AddRect({ x, y - h / 2 }, { x + w, y + h / 2 }, L.rgba(0.6, 0.7, 0.78, 0.6), h / 2)
    local cx, lit = x + w * part, over or P.drag == id
    for _, r in ipairs({ { lit and 14 or 12, 0.05, 0.05, 0.07 }, { lit and 12.5 or 10.5, 1, 0.83, 0.45 }, { lit and 9 or 7.5, c[1], c[2], c[3] } }) do
        local z = r[1] * k
        dl:AddTriangleFilled({ cx - z, y }, { cx, y - z }, { cx + z, y }, L.rgba(r[2], r[3], r[4], 1)); dl:AddTriangleFilled({ cx - z, y }, { cx + z, y }, { cx, y + z }, L.rgba(r[2], r[3], r[4], 1))
    end
    dl:AddTriangleFilled({ cx - 4 * k, y - 1 * k }, { cx, y - 5.5 * k }, { cx + 2 * k, y - 1 * k }, L.rgba(1, 1, 1, 0.7))
    return new
end

-- rows ------------------------------------------------------------------------------------------------------------------------
local SIZE, SMALL = 24, 19
local ROW = {}
ROW.switch = {
    h = function (i, w) local k = g.k; return math.max(42 * k, tall(i.label, SIZE * k, w - 66 * k) + tall(i.help, SMALL * k, w - 66 * k) + 14 * k) end,
    draw = function (i, x, y, w, h)
        local k, on, over = g.k, i.get() and true or false, P.over(i.id, x, y, w, h)
        local lh = tall(i.label, SIZE * k, w - 66 * k)
        lines(i.label, x, y + 6 * k, SIZE * k, w - 66 * k, over and L.GOLD or L.WHITE)
        if i.help then lines(i.help, x, y + 7 * k + lh, SMALL * k, w - 66 * k, L.SOFT) end
        P.switch(x + w - 50 * k, y + 8 * k, on, over)
        if over and g.click then i.set(not on); return true end
    end }
ROW.slide = {
    h = function (i, w) return (w < 460 * g.k and 68 or 42) * g.k + tall(i.help, SMALL * g.k, w) end,
    draw = function (i, x, y, w)
        local k, v = g.k, i.get()
        local slim = w < 460 * k
        local sx, sy = slim and x + 12 * k or x + w * 0.44, slim and y + 48 * k or y + 20 * k
        local sw = x + w - (slim and 12 or 84) * k - sx
        local new = P.slider(i.id, sx, sy, sw, v, i.lo, i.hi)
        local changed
        if new then
            local step = i.step or 1
            new = math.max(i.lo, math.min(i.hi, math.floor(new / step + 0.5) * step))
            if math.abs(new - v) > step / 100 then i.set(new); v, changed = new, true end
        end
        L.text(g.dl, L.cut(i.label, SIZE * k, slim and w - 90 * k or w * 0.42), x, y + 6 * k, SIZE * k, L.WHITE, 0, false, 1, true)
        L.text(g.dl, i.show and i.show(v) or tostring(math.floor(v + 0.5)), x + w, y + 6 * k, SIZE * k, L.SOFT, 1, false, 1, true)
        if i.help then lines(i.help, x, y + (slim and 66 or 40) * k, SMALL * k, w, L.SOFT) end
        return changed
    end }
ROW.choice = {                                     -- one of a few, side by side
    h = function () return 46 * g.k end,
    draw = function (i, x, y, w)
        local k, n, v, hit = g.k, #i.of, i.get(), nil
        L.text(g.dl, i.label, x, y + 8 * k, SIZE * k, L.WHITE, 0, false, 1, true)
        local widest = 0
        for _, o in ipairs(i.of) do widest = math.max(widest, L.width(o[2], SIZE * k) + 22 * k) end
        local bw = math.min(math.max(64 * k, widest), w * (n < 4 and 0.62 or 0.5) / n)
        for j, o in ipairs(i.of) do if P.button(i.id .. '.' .. j, o[2], x + w - (n - j + 1) * bw, y + 5 * k, bw - 4 * k, 34 * k, o[1] == v) and o[1] ~= v then i.set(o[1]); hit = true end end
        return hit
    end }
local function rows_of(i, w)                       -- buttons, as many beside each other as there is room for
    local out, x = { {} }, 0
    for _, b in ipairs(i.of) do
        local bw = math.min(w, P.width(b[1]))
        if x > 0 and x + bw > w then out[#out + 1] = {}; x = 0 end
        out[#out][#out[#out] + 1] = { b, x, bw }; x = x + bw + 10 * g.k
    end
    return out
end
ROW.buttons = {
    h = function (i, w) return #rows_of(i, w) * 46 * g.k end,
    draw = function (i, x, y, w)
        local hit
        for n, r in ipairs(rows_of(i, w)) do for _, b in ipairs(r) do if P.button(b[1].id or b[1][1], b[1][1], x + b[2], y + ((n - 1) * 46 + 5) * g.k, b[3], 36 * g.k, b[1].gold, b[1].dim) then b[1][2](); hit = true end end end
        return hit
    end }
ROW.note = {
    h = function (i, w) return tall(i.label, 20 * g.k, w) + 12 * g.k end,
    draw = function (i, x, y, w) lines(i.label, x, y + 5 * g.k, 20 * g.k, w, i.gold and L.GOLD or L.SOFT) end }
ROW.place = {                                      -- nine places on the screen
    h = function () return 108 * g.k end,
    draw = function (i, x, y, w)
        local k, hit = g.k, nil
        L.text(g.dl, i.label, x, y + 8 * k, SIZE * k, L.WHITE, 0, false, 1, true)
        lines(i.help, x, y + 38 * k, SMALL * k, w - 160 * k, L.SOFT)
        local z, ax, ay = 32 * k, i.get()
        for r = 0, 2 do for c = 0, 2 do
            local bx, by, on = x + w - (3 - c) * (z + 12 * k) + 12 * k, y + 4 * k + r * (z + 2 * k), ax == c / 2 and ay == r / 2
            local over = P.over(i.id .. '.' .. (r * 3 + c + 1), bx, by, z + 8 * k, z)
            L.well(g.dl, bx, by, z + 8 * k, z, on, on and 0.9 or 0.6, 4 * k); P.edge(bx, by, z + 8 * k, z, on or over, over and 1 or 0.6, 4 * k)
            local px, py = bx + (4 + c * 10) * k, by + (4 + r * 8) * k
            g.dl:AddRectFilled({ px, py }, { px + 12 * k, py + 8 * k }, L.rgba(L.SOFT[1], L.SOFT[2], L.SOFT[3], on and 1 or 0.6), 2 * k)
            if over and g.click then i.set(c / 2, r / 2); hit = true end
        end end
        return hit
    end }
ROW.custom = { h = function (i, w) return i.h(w, g.k) end, draw = function (i, x, y, w, h) return i.draw(P, g, x, y, w, h) end }

-- a page: its cards in two columns, each in the shorter one; as high as it is drawn. Returns whether anything was changed
function P.card_height(c, w)
    local h = (c.title and 50 or 16) * g.k + 12 * g.k
    for _, i in ipairs(c.items) do h = h + ROW[i.kind].h(i, w - 36 * g.k) end
    return h
end
function P.page(cards, x, y, w, h)
    local k, dl, gap = g.k, g.dl, 14 * g.k
    local half = (w - gap) / 2
    local at, spots = { 0, 0 }, {}
    for n, c in ipairs(cards) do
        if c.wide then
            local top = math.max(at[1], at[2]); local ch = P.card_height(c, w)
            spots[n] = { x, top, w, ch }; at[1], at[2] = top + ch + gap, top + ch + gap
        else
            local col = at[2] < at[1] and 2 or 1; local ch = P.card_height(c, half)
            spots[n] = { x + (col - 1) * (half + gap), at[col], half, ch }; at[col] = at[col] + ch + gap
        end
    end
    local full = math.max(at[1], at[2]) - gap
    P.most = math.max(0, full - h)
    P.scroll = math.max(0, math.min(P.most, P.scroll))
    g.top, g.foot = y, y + h
    dl:PushClipRect({ x - 4 * k, y }, { x + w + 4 * k, y + h }, true)
    local changed = false
    local ok, why = pcall(function ()              -- (the clip always comes off again)
        for n, c in ipairs(cards) do
            local cx, cy, cw, ch = spots[n][1], y + spots[n][2] - P.scroll, spots[n][3], spots[n][4]
            if cy < y + h and cy + ch > y then
                L.well(dl, cx, cy, cw, ch, false, 0.42, 9 * k); P.edge(cx, cy, cw, ch, false, 0.45, 9 * k)
                local iy = cy + 12 * k
                if c.title then L.text(dl, L.cut(c.title, 27 * k, cw - (c.go and 160 or 36) * k), cx + 18 * k, cy + 12 * k, 27 * k, L.GOLD, 0, false, 1, true); iy = cy + 48 * k end
                if c.go and P.button('go.' .. c.title, 'Open page', cx + cw - 128 * k, cy + 10 * k, 112 * k, 32 * k) then c.go() end
                for _, i in ipairs(c.items) do
                    local ih = ROW[i.kind].h(i, cw - 36 * k)
                    if iy < y + h and iy + ih > y and ROW[i.kind].draw(i, cx + 18 * k, iy, cw - 36 * k, ih) and not i.quiet then changed = i.reclaim and 'reclaim' or changed or true end
                    iy = iy + ih
                end
            end
        end
    end)
    dl:PopClipRect(); g.top, g.foot = nil, nil
    if P.most > 0 then                             -- how far down it is; pulled with the mouse too
        local bx, len = x + w + 9 * k, math.max(40 * k, h * h / (h + P.most))
        local by = y + (h - len) * P.scroll / P.most
        local over = P.over('scroll', bx - 6 * k, y, 20 * k, h)
        if over and g.click then P.drag = 'scroll' end
        if P.drag == 'scroll' then local _, my = imgui.GetMousePos(); P.scroll = math.max(0, math.min(P.most, (my - y - len / 2) / math.max(1, h - len) * P.most)) end
        dl:AddRectFilled({ bx, y }, { bx + 7 * k, y + h }, L.rgba(0, 0.01, 0.03, 0.5), 3.5 * k)
        local c = L.tone(1.45); dl:AddRectFilled({ bx, by }, { bx + 7 * k, by + len }, L.rgba(c[1], c[2], c[3], (over or P.drag == 'scroll') and 1 or 0.75), 3.5 * k)
    end
    if not ok then error(why, 0) end
    return changed
end
return P
