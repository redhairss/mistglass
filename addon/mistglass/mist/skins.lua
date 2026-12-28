-- Skins: other frames, bars, panels and text colours in place of the blue glass. Their pictures are in art\skins\<id>.
-- What a skin has no picture of stays the blue glass's own.
local L = require('mist.lib')
local K = { id = 'glass' }
K.order = { 'glass', 'dynamis', 'bastok', 'shadow', 'parchment', 'wyrm', 'sky', 'cathedral', 'startree', 'xiv' }
K.names = { glass = 'Blue glass', dynamis = 'Dynamis', bastok = 'Bastok', shadow = 'Shadow Lord', parchment = 'Old Parchment',
    wyrm = 'Wyrmking', sky = 'Sky Temple', cathedral = 'Sunken Cathedral', startree = 'Star Tree', xiv = 'FFXIV style' }
local SHAPES = require('mist.fancy')       -- the painted ones, whose pictures have shapes of their own
-- words (white, soft, gold), their edge and glow; well = a box to type or choose in, on = the one that's on, row = a faint row
local LOOK = {
    glass     = { { 0.95, 0.98, 1.0 }, { 0.74, 0.87, 0.97 }, { 1.0, 0.86, 0.45 }, edge = { 0.02, 0.09, 0.23 }, glow = { 0.05, 0.26, 0.52 }, well = { 0.01, 0.06, 0.13 }, on = { 0.10, 0.46, 0.66 } },
    dynamis   = { { 0.97, 0.95, 1.0 }, { 0.82, 0.78, 0.95 }, { 1.0, 0.86, 0.50 }, edge = { 0.06, 0.03, 0.14 }, glow = { 0.22, 0.08, 0.46 }, well = { 0.03, 0.02, 0.09 }, on = { 0.36, 0.20, 0.64 } },
    bastok    = { { 1.0, 0.97, 0.92 }, { 0.91, 0.83, 0.72 }, { 1.0, 0.82, 0.42 }, edge = { 0.09, 0.05, 0.02 }, glow = { 0.24, 0.12, 0.03 }, well = { 0.05, 0.04, 0.03 }, on = { 0.62, 0.28, 0.08 } },
    shadow    = { { 0.97, 0.96, 0.96 }, { 0.83, 0.80, 0.81 }, { 1.0, 0.83, 0.46 }, edge = { 0.05, 0.02, 0.02 }, glow = { 0.26, 0.03, 0.03 }, well = { 0.03, 0.02, 0.03 }, on = { 0.52, 0.08, 0.07 } },
    parchment = { { 1.0, 0.97, 0.90 }, { 0.90, 0.83, 0.70 }, { 1.0, 0.86, 0.50 }, edge = { 0.12, 0.07, 0.03 }, glow = { 0.16, 0.09, 0.04 }, well = { 0.58, 0.42, 0.24 }, on = { 0.72, 0.48, 0.22 }, ink = true },
    wyrm      = { { 1.0, 0.97, 0.93 }, { 0.87, 0.81, 0.75 }, { 1.0, 0.80, 0.42 }, edge = { 0.05, 0.03, 0.03 }, glow = { 0.30, 0.10, 0.02 }, well = { 0.03, 0.03, 0.05 }, on = { 0.62, 0.24, 0.06 } },
    sky       = { { 1.0, 0.99, 0.95 }, { 0.84, 0.90, 0.92 }, { 1.0, 0.87, 0.52 }, edge = { 0.02, 0.07, 0.11 }, glow = { 0.05, 0.28, 0.36 }, well = { 0.02, 0.07, 0.11 }, on = { 0.10, 0.48, 0.56 } },
    cathedral = { { 0.98, 0.97, 1.0 }, { 0.83, 0.82, 0.88 }, { 1.0, 0.84, 0.48 }, edge = { 0.04, 0.03, 0.06 }, glow = { 0.10, 0.12, 0.38 }, well = { 0.03, 0.03, 0.05 }, on = { 0.16, 0.30, 0.68 } },
    xiv       = { { 0.97, 0.98, 0.98 }, { 0.80, 0.83, 0.85 }, { 0.96, 0.87, 0.62 }, edge = { 0.04, 0.05, 0.07 }, glow = { 0.05, 0.17, 0.34 }, well = { 0.05, 0.05, 0.05 }, on = { 0.50, 0.38, 0.15 }, slot = { 0.10, 0.10, 0.11 } },
    startree  = { { 0.98, 1.0, 0.94 }, { 0.80, 0.90, 0.78 }, { 1.0, 0.88, 0.48 }, edge = { 0.02, 0.06, 0.04 }, glow = { 0.04, 0.24, 0.16 }, well = { 0.02, 0.05, 0.04 }, on = { 0.12, 0.46, 0.32 } },
}
-- on paper, words are ink: which of a light skin's pictures are paper, and which are not (what isn't here changes nothing)
local PAPER = { frame = true, frame_dark = true, panel = true, select = true, row_me = true, row_pick = true, row_dark = true, input = true, plaque = false, tab_on = false, tab_off = false }
local under, n = {}, 0
local function lay(x, y, w, h, paper)
    n = n + 1
    local u = under[n]
    if not u then u = {}; under[n] = u end
    u[1], u[2], u[3], u[4], u[5] = x, y, x + w, y + h, paper
end
local function laid(name, x, y, w, h, a)
    if a and a < 0.2 then return end
    local piece = name:match('^glass/(.+)$')
    if piece == 'gauge_fill' then if h > 12 then lay(x, y, w, h, false) end
    elseif piece == 'row_pick' and n > 0 and under[n][5] == false and x >= under[n][1] - 1 and y >= under[n][2] - 1 and x + w <= under[n][3] + 1 and y + h <= under[n][4] + 1 then
        return                                 -- (a glow over a leather button: it's still leather)
    elseif piece and PAPER[piece] ~= nil then lay(x, y, w, h, PAPER[piece]) end
end
local function paper(x, y)
    for i = n, 1, -1 do local u = under[i]; if x >= u[1] and x <= u[3] and y >= u[2] and y <= u[4] then return u[5] end end
    return false
end
-- a colour made for dark glass, as ink: whites turn dark brown, greys a paler brown, colours keep their hue and get deep
local INK, PALE = { 0.20, 0.11, 0.05 }, { 0.52, 0.42, 0.31 }
function K.ink(c)
    local hi, lo = math.max(c[1], c[2], c[3]), math.min(c[1], c[2], c[3])
    if hi - lo < 0.28 then
        local t = math.max(0, math.min(1, (hi - 0.62) / 0.3))
        return { PALE[1] + (INK[1] - PALE[1]) * t, PALE[2] + (INK[2] - PALE[2]) * t, PALE[3] + (INK[3] - PALE[3]) * t }
    end
    local o, light = {}, 0
    for i = 1, 3 do o[i] = math.max(0, (c[i] - lo) / (hi - lo)) end           -- (its hue at its fullest)
    light = 0.30 * o[1] + 0.59 * o[2] + 0.11 * o[3]
    local v = math.min(0.68, 0.24 / math.max(0.1, light))                     -- (yellow and green look brighter: darker, so as easy to read)
    for i = 1, 3 do o[i] = 0.03 + o[i] * v end
    return o
end
function K.use(id)
    if not LOOK[id] then id = 'glass' end
    n = 0                                      -- (a new frame)
    if id == K.id then return end
    local l = LOOK[id]
    K.id = id
    for i, c in ipairs({ L.WHITE, L.SOFT, L.GOLD }) do for j = 1, 3 do c[j] = l[i][j] end end
    L.edge, L.glow, L.skin = l.edge, l.glow, id ~= 'glass' and id or nil
    L.laid, L.paper, L.ink = l.ink and laid or nil, l.ink and paper or nil, l.ink and K.ink or nil
    L.fancy = SHAPES[id]
    L.xiv = id == 'xiv' and require('mist.xiv') or nil          -- (this one draws some pieces its own way)
    L.reskin()
end
-- the skin's own colour, that much brighter: switches, sliders and thin edges
function L.tone(f)
    local c = LOOK[K.id].on
    return { math.min(1, c[1] * f), math.min(1, c[2] * f), math.min(1, c[3] * f) }
end
-- a box to type or choose in; on = the one that's chosen, a = how strong
function L.well(dl, x, y, w, h, on, a, r)
    local l = LOOK[K.id]
    local c = on and l.on or l.well
    if l.ink then a = on and 0.62 or a * 0.45; lay(x, y, w, h, true) end
    dl:AddRectFilled({ x, y }, { x + w, y + h }, L.rgba(c[1], c[2], c[3], a), r)
end
-- the hotbar's tray round its boxes (x, y, w, h = the boxes' own place), and one box
local TRAYS = require('mist.trays')
function L.tray_of() return TRAYS[K.id] end
function L.tray(dl, x, y, w, h, k)
    local q = TRAYS[K.id]
    if not q then return end
    local s = 62 * k / q.each
    L.shape(dl, 'glass/tray', q, x, y, w, h, s)
    local j, t = q.side, q.side and h > 80 * k and L.get('glass/tray_side')
    if t then
        local jw, jh, out = j[1] * s, j[2] * s, (q.box[1] - j[3]) * s
        local jy, c = y + h / 2 - jh / 2, L.rgba(1, 1, 1)
        dl:AddImage(t.ptr, { x - out, jy }, { x - out + jw, jy + jh }, { 0, 0 }, { 1, 1 }, c)
        dl:AddImage(t.ptr, { x + w + out - jw, jy }, { x + w + out, jy + jh }, { 1, 0 }, { 0, 1 }, c)
    end
end
-- (always dark inside, on paper and marble too: the icons and the light words on it are made for that)
function L.slot(dl, x, y, z, filled, k)
    local l = LOOK[K.id]
    local c = l.slot or l.edge
    if l.ink then lay(x, y, z, z, false) end
    dl:AddRectFilled({ x + 2 * k, y + 2 * k }, { x + z - 2 * k, y + z - 2 * k }, L.rgba(c[1], c[2], c[3], filled and 0.86 or 0.55), 5 * k)
end
-- a skin by the word typed for it
function K.find(s)
    s = (s or ''):lower():gsub('[^%a]', '')
    if s == '' then return nil end
    for _, id in ipairs(K.order) do if id == s or K.names[id]:lower():gsub('[^%a]', ''):find(s, 1, true) then return id end end
end
return K
