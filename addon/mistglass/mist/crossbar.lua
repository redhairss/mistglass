-- The cross hotbar: the hotbar for a controller, the way FFXIV has it. Hold L2 or R2 and press the D-pad or one of the four
-- buttons; both together are eight more. L1 and R1 go through the sets meanwhile. Its boxes are the hotbar's own (mist/hotbar.lua),
-- from 101 on: 24 to a set, so what can be put on one, the cooldowns, each job's own and the saved setups are all the same.
local bit = require('bit')
local L, K, B = require('mist.lib'), require('mist.keys'), require('mist.hotbar')
local C = { on = false, free = false, pad = 'ps' }
C.FIRST, C.EACH, C.SETS = 100, 24, 4
-- a group's eight: D-pad left, up, right, down, then the left, top, right and bottom button
local DPAD = { [27000] = 1, [0] = 2, [9000] = 3, [18000] = 4 }
local DFACE = { [48] = 5, [51] = 6, [50] = 7, [49] = 8 }                    -- (a PlayStation pad as itself: square, cross, circle, triangle)
local XFACE = { [2] = 1, [0] = 2, [3] = 3, [1] = 4, [14] = 5, [15] = 6, [13] = 7, [12] = 8 }
local WORDS = { ps = { 'Square', 'Triangle', 'Circle', 'Cross' }, xbox = { 'X', 'Y', 'B', 'A' }, switch = { 'Y', 'X', 'A', 'B' } }
local SHOULDER = { ps = { 'L2', 'R2', 'L1', 'R1' }, xbox = { 'LT', 'RT', 'LB', 'RB' }, switch = { 'ZL', 'ZR', 'L', 'R' } }
local WAY = { 'Left', 'Up', 'Right', 'Down' }
local W, H, GAP = 186, 124, 14                                               -- one diamond, and the room between things
local MID, TOP = 74, 26

function C.size() return W * 4 + GAP * 2 + MID, H + TOP end
local function opts() return B.data and B.data.crossbar end
function C.set() local o = opts(); return o and math.max(1, math.min(o.sets, o.set)) or 1 end
function C.box(group, n) return C.FIRST + (C.set() - 1) * C.EACH + (group - 1) * 8 + n end
local function look() local o = opts(); return o and o.look ~= 'auto' and o.look or C.pad end
local function shoulder(n) local o, s = opts(), SHOULDER[look()]; return o and o.open == 'one' and s[n > 2 and n - 2 or n + 2] or s[n] end
function C.label(i)                                                          -- "L2 + Triangle"
    local n = (i - C.FIRST - 1) % C.EACH
    local g, b = math.floor(n / 8) + 1, n % 8 + 1
    return (g == 3 and shoulder(1) .. ' + ' .. shoulder(2) or shoulder(g)) .. ' + ' .. (b < 5 and WAY[b] or WORDS[look()][b - 4])
end
B.pad_label = C.label

-- the buttons ----------------------------------------------------------------------------------------------------------------
local held, took = { {}, {} }, {}                                            -- the two that open it, by which way they came; presses that were ours
local function down(n) return next(held[n]) ~= nil end
function C.group() local a, b = down(1), down(2); return a and b and opts().both and 3 or a and b and C.last or a and 1 or b and 2 or nil end
local function live() return C.on and C.free and not B.pick and os.clock() - (C.drawn or -9) < 0.3 end
function C.holding() return live() and C.group() ~= nil end
K.cross = C.holding
local function fighting() local ok, s = pcall(function () return (select(7, vana.game.self())) end); return ok and s == 1 end
function C.say(t) C.said, C.said_at = t, os.clock() end
local function hit(n)
    local i, now = C.box(C.group(), n), os.clock()
    if C.hit_i == i and now - (C.hit_at or -9) < 0.12 then return end         -- (one press can come both ways)
    C.hit_i, C.hit_at = i, now
    local o = opts()
    if C.swap then
        local from = C.swap
        C.swap, C.said = nil, nil
        if from ~= i then local a, b = B.get(from), B.get(i); B.put(i, a); B.put(from, b) end
    elseif C.change then C.change, C.said = nil, nil; B.edit(i)
    elseif B.get(i) then B.press(i)
    elseif o.ask and not o.lock and not fighting() then B.edit(i) end
end
local function flip(by)
    local o, now = opts(), os.clock()
    if o.sets < 2 or now - (C.flipped or -9) < 0.12 then return end
    C.flipped = now
    o.set = (C.set() - 1 + by) % o.sets + 1
    if B.save then B.save() end
end
local function change()                                                      -- Create / Share / Back while it's held: the next box is changed, not used
    local now = os.clock()
    if now - (C.changed or -9) < 0.12 then return end
    C.changed = now
    if opts().lock then return C.say('The cross hotbar is locked, in /mist.') end
    if C.change or C.swap then C.change, C.swap, C.said = nil, nil, nil else C.change = true end
end
local function open(n, on, from)
    if not on then local was = held[n][from]; held[n][from] = nil; return was end
    if not C.on then return end
    if not down(n) then C.last = n end
    held[n][from] = true
    return true
end
-- one button: what it is ('open', which), ('box', which), ('flip', by) or ('change'); true: the game doesn't hear it
local function button(key, on, what, which, from)
    if what == 'open' then return open(which, on, from) or nil end
    if not on then local was = took[key]; took[key] = nil; return was end
    if took[key] then return true end
    if not C.holding() then return end
    took[key] = true
    if what == 'box' then hit(which) elseif what == 'flip' then flip(which) else change() end
    return true
end
local function role(a, b)                                                    -- L2 and R2 open it, L1 and R1 flip; or the other way round
    local one = opts() and opts().open == 'one'
    if a then return one and 'flip' or 'open', one and (a == 1 and -1 or 1) or a end
    return one and 'open' or 'flip', one and b or (b == 1 and -1 or 1)
end
function C.dinput(e)
    local b, s = e.button, tonumber(e.state) or 0
    if b == 32 then
        local n = DPAD[s]
        if s >= 0 and s < 36000 then                                         -- (pressed, or rolled on to the next one)
            if took.pov then if n and n ~= took.pov and C.holding() then took.pov = n; hit(n) elseif not C.holding() then took.pov = nil; return end return true end
            if not C.holding() or C.pov then C.pov = true; return end        -- (the game saw it go down: it's the game's until it's let go)
            took.pov = n or 0
            if n then hit(n) end
            return true
        end
        local was = took.pov
        took.pov, C.pov = nil, nil
        return was and true or nil
    end
    if not b or b < 48 or b > 63 then return end
    local on = s >= 128
    if on then C.pad = 'ps' end
    if b == 54 or b == 55 then local w, n = role(b - 53); return button('d' .. b, on, w, n, 'd') end
    if b == 52 or b == 53 then local w, n = role(nil, b - 51); return button('d' .. b, on, w, n, 'd') end
    if b == 56 then return button('d56', on, 'change') end
    if DFACE[b] then return button('d' .. b, on, 'box', DFACE[b]) end
end
function C.xinput(e)
    local b, s = e.button, tonumber(e.state) or 0
    if b == 16 or b == 17 then
        local w, n = role(b - 15)
        local on = s > (took['t' .. b] and 20 or 50)                          -- (a trigger says how far it's pressed)
        took['t' .. b] = on or nil
        if on and not C.seen_ps then C.pad = 'xbox' end
        local r = button('x' .. b, on, w, n, 'x')
        return r or C.on and w == 'open' and s > 0 or nil                     -- (pressed a little: not the game's either)
    end
    local on = s ~= 0
    if b == 8 or b == 9 then local w, n = role(nil, b - 7); return button('x' .. b, on, w, n, 'x') end
    if b == 5 then return button('x5', on, 'change') end
    if XFACE[b] then return button('x' .. b, on, 'box', XFACE[b]) end
end
function C.let_go() held, took, C.pov = { {}, {} }, {}, nil end
function C.events()
    vana.on('dinput_button', function (e) if (e.button or 0) >= 48 and (tonumber(e.state) or 0) >= 128 then C.seen_ps = true end return C.dinput(e) end)
    vana.on('xinput_button', C.xinput)
end
B.swap_from = function (i) C.swap = i end

-- drawing ----------------------------------------------------------------------------------------------------------------------
local COLOR = { ps = { { 0.95, 0.55, 0.80 }, { 0.40, 0.88, 0.72 }, { 1, 0.45, 0.42 }, { 0.50, 0.70, 1 } }, xbox = { { 0.40, 0.66, 1 }, { 1, 0.84, 0.32 }, { 1, 0.42, 0.38 }, { 0.48, 0.90, 0.44 } }, switch = { { 0.9, 0.9, 0.9 }, { 0.9, 0.9, 0.9 }, { 0.9, 0.9, 0.9 }, { 0.9, 0.9, 0.9 } } }
local function ring(dl, x, y, r, c, w) for i = 0, 15 do local a, b = i / 8 * math.pi, (i + 1) / 8 * math.pi; dl:AddLine({ x + r * math.cos(a), y + r * math.sin(a) }, { x + r * math.cos(b), y + r * math.sin(b) }, c, w) end end
function C.glyph(dl, n, x, y, r, a)                                          -- a button's sign, r from its middle
    dl:AddCircleFilled({ x, y }, r, L.rgba(0.02, 0.04, 0.09, 0.85 * a))
    if n < 5 then
        local c, q = L.rgba(0.93, 0.95, 1, a), r * 0.55
        local dx, dy = ({ -1, 0, 1, 0 })[n], ({ 0, -1, 0, 1 })[n]
        dl:AddTriangleFilled({ x + dx * q, y + dy * q }, { x - dx * q * 0.7 - dy * q, y - dy * q * 0.7 + dx * q }, { x - dx * q * 0.7 + dy * q, y - dy * q * 0.7 - dx * q }, c)
        return
    end
    local kind = look()
    local q = COLOR[kind][n - 4]
    local c, w = L.rgba(q[1], q[2], q[3], a), math.max(1.5, r * 0.2)
    if kind ~= 'ps' then L.text(dl, WORDS[kind][n - 4], x, y - r * 0.86, r * 1.6, q, 0.5, true, a); return end
    local s = r * 0.5
    if n == 5 then for _, l in ipairs({ { -s, -s, s, -s }, { s, -s, s, s }, { s, s, -s, s }, { -s, s, -s, -s } }) do dl:AddLine({ x + l[1], y + l[2] }, { x + l[3], y + l[4] }, c, w) end
    elseif n == 6 then local t = r * 0.62; for _, l in ipairs({ { 0, -t, t * 0.9, t * 0.6 }, { t * 0.9, t * 0.6, -t * 0.9, t * 0.6 }, { -t * 0.9, t * 0.6, 0, -t } }) do dl:AddLine({ x + l[1], y + l[2] }, { x + l[3], y + l[4] }, c, w) end
    elseif n == 7 then ring(dl, x, y, r * 0.55, c, w)
    else dl:AddLine({ x - s, y - s }, { x + s, y + s }, c, w); dl:AddLine({ x + s, y - s }, { x - s, y + s }, c, w) end
end
-- where the eight of a group are, in units: left, top, right and bottom of each diamond
local AT = { { 0, 31 }, { 62, 0 }, { 124, 31 }, { 62, 62 } }
local function place(n) local p = AT[(n - 1) % 4 + 1]; return p[1] + (n > 4 and W + GAP / 2 or 0), p[2] end
local function group(dl, g, x, y, k, o, now, lit, over)
    local a = L.a
    local gw = W * 2 + GAP / 2
    if lit then                                                              -- (a glow in the skin's own colour, softer to the outside)
        local c, beat = L.tone(1.7), 0.85 + 0.15 * math.sin(now * 5)
        for i = 0, 3 do local m = (6 - i * 2) * k; dl:AddRectFilled({ x - m, y - m }, { x + gw * k + m, y + H * k + m }, L.rgba(c[1], c[2], c[3], 0.085 * beat), (14 - i * 2) * k) end
        local g = L.GOLD
        for n = 1, 8 do local px, py = place(n); dl:AddRectFilled({ x + (px - 1) * k, y + (py - 1) * k }, { x + (px + 63) * k, y + (py + 63) * k }, L.rgba(g[1], g[2], g[3], 0.55 * beat), 8 * k) end
    end
    for n = 1, 8 do
        local i = C.box(g, n)
        local px, py = place(n)
        px, py = x + (px + 2) * k, y + (py + 2) * k
        B.box(dl, i, px, py, (B.BOX - 4) * k, k, o, now, over == i or (C.swap == i), false)
        if o.keys then C.glyph(dl, n, px + 11 * k, py + 11 * k, 9 * k, (lit or not C.group()) and 1 or 0.6) end
    end
    L.a = a
end
local function shown(o, editing) return editing or not o.hide or C.group() ~= nil or B.pick ~= nil and B.pick.i > C.FIRST or C.change or C.swap ~= nil end
-- the skin's frame round it, before every other piece (as the hotbar's tray)
function C.draw_frame(dl, x, y, k, st, o, w, h, editing) if o.frame and shown(o, editing) then L.tray(dl, x, y + TOP * k, w, H * k, k) end end
local function plate(dl, t, x, y, k, on)                                      -- L2, R2: on a small plate of the skin's
    local w = math.max(78 * k, L.width(t, 20 * k) + 34 * k)
    L.image(dl, on and 'glass/tab_on' or 'glass/tab_off', x - w / 2, y, w, 27 * k)
    if on then L.image(dl, 'glass/row_pick', x - w / 2, y, w, 27 * k, 0.8) end
    L.text(dl, t, x, y + 3 * k, 20 * k, on and L.GOLD or L.SOFT, 0.5, true)
end
local function middle(dl, x, top, k, o, now, framed)
    if o.sets < 2 then return end
    local e = L.edge
    if framed then dl:AddRectFilled({ x - 30 * k, top + 14 * k }, { x + 30 * k, top + 104 * k }, L.rgba(e[1], e[2], e[3], 0.72), 9 * k) end
    L.text(dl, 'SET', x, top + 22 * k, 17 * k, L.SOFT, 0.5)
    L.text(dl, C.set(), x, top + 36 * k, 40 * k, now - (C.flipped or -9) < 0.6 and L.GOLD or L.WHITE, 0.5, true)
    local g = L.GOLD
    for s = 1, o.sets do local on = s == C.set(); dl:AddCircleFilled({ x + (s - (o.sets + 1) / 2) * 13 * k, top + 90 * k }, (on and 4 or 3) * k, on and L.rgba(g[1], g[2], g[3], 1) or L.rgba(0.8, 0.86, 0.95, C.used(s) and 0.8 or 0.3)) end
end
function C.used(set) for i = C.FIRST + (set - 1) * C.EACH + 1, C.FIRST + set * C.EACH do if B.get(i) then return true end end return false end
function C.draw(dl, x, y, k, st, o, w, h, editing)
    local now = os.clock()
    C.drawn = now
    B.st = st
    B.look(st, now)
    C.at = { x = x, y = y, w = w, h = h, k = k }
    if B.hot and B.hot > C.FIRST then B.hot = nil end
    local g = C.group()
    if not shown(o, editing) then return end
    local framed = o.frame and L.tray_of() ~= nil
    local a, top = L.a, y + TOP * k
    local side = (W * 2 + GAP / 2) * k
    local where = { { x, top }, { x + w - side, top }, { x + (w - side) / 2, top } }
    local groups = g == 3 and { 3 } or { 1, 2 }                               -- (both held: their eight come up in the middle, as in FFXIV)
    local hover, click, _, mx, my, right = false, false, 0, 0, 0, false
    if not editing then hover, click, _, mx, my, right = L.mouse('crossbar', x, y, w, h) end
    local over
    if hover then for _, q in ipairs(groups) do for n = 1, 8 do local px, py = place(n); px, py = where[q][1] + px * k, top + py * k; if mx >= px and mx < px + 62 * k and my >= py and my < py + 62 * k then over = C.box(q, n) end end end end
    if g == 3 and not framed then
        L.a = a * 0.25
        for q = 1, 2 do for n = 1, 8 do local px, py = place(n); L.slot(dl, where[q][1] + (px + 2) * k, top + (py + 2) * k, 58 * k, false, k) end end
        L.a = a
        dl:AddRectFilled({ where[3][1] - 6 * k, top - 5 * k }, { where[3][1] + side + 6 * k, top + (H + 5) * k }, L.rgba(0.02, 0.05, 0.11, 0.9), 12 * k)
    end
    for _, q in ipairs(groups) do
        L.a = (g and g ~= q) and a * 0.55 or a
        group(dl, q, where[q][1], top, k, o, now, g == q, over)
        local t = q == 3 and shoulder(1) .. ' + ' .. shoulder(2) or shoulder(q)
        plate(dl, t, where[q][1] + side / 2, y - (framed and 5 or 2) * k, k, g == q)
        L.a = a
    end
    if g ~= 3 then                                                           -- the set, in the middle
        middle(dl, x + w / 2, top, k, o, now, framed)
    end
    if editing then return end
    local empty = true
    for s = 1, o.sets do if C.used(s) then empty = false end end
    local t = C.swap and 'Hold ' .. shoulder(1) .. ' or ' .. shoulder(2) .. ' and press the box to swap with' or C.change and 'Now press the box you want to change' or C.said and now - C.said_at < 3 and C.said or empty and 'Hold ' .. shoulder(1) .. ' or ' .. shoulder(2) .. ' and press a button to put something there' or nil
    if t then
        local tw = L.width(t, 23 * k) + 50 * k
        dl:AddRectFilled({ x + (w - tw) / 2, y - 38 * k }, { x + (w + tw) / 2, y - 6 * k }, L.rgba(0.02, 0.05, 0.11, 0.85), 8 * k)
        L.text(dl, t, x + w / 2, y - 35 * k, 23 * k, L.GOLD, 0.5)
    end
    if over and not B.pick then
        if C.swap and click then local from = C.swap; C.swap = nil; local p, q = B.get(from), B.get(over); B.put(over, p); B.put(from, q)
        elseif (right or click and (C.change or not B.get(over))) and not o.lock then C.change = nil; B.edit(over)
        elseif click then B.press(over)
        elseif B.get(over) then B.hot = over end
    end
end
-- only to look at: for the settings
function C.preview(dl, x, y, w, h, k, o)
    local bw, q = C.size(), o.frame and L.tray_of()
    local s = q and 62 / q.each or 0
    local ex, et, eb = q and q.edge[1] * s or 0, math.max(TOP, q and q.edge[2] * s or 0), q and q.edge[3] * s or 0
    k = math.min(k, w / (bw + ex * 2), h / (H + et + eb))
    local x0, top, side = x + (w - bw * k) / 2, y + (h - (H + et + eb) * k) / 2 + et * k, (W * 2 + GAP / 2) * k
    if q then L.tray(dl, x0, top, bw * k, H * k, k) end
    for q = 1, 2 do local gx = q == 1 and x0 or x0 + bw * k - side; group(dl, q, gx, top, k, o, os.clock(), false); plate(dl, shoulder(q), gx + side / 2, top - 31 * k, k, false) end
    middle(dl, x + w / 2, top, k, o, os.clock(), q)
end
return C
