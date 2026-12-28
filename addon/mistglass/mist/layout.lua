-- Where each piece sits, how big it is, and Edit Mode (drag to move, wheel to resize).
-- x, y are kept in pixels of a 1080-line screen from the piece's anchor (0 left/top, 0.5 middle, 1 right/bottom),
-- so a layout holds its place on any resolution.
local imgui, L = require('imgui'), require('mist.lib')
local chat = require('mist.chat')
local Y = { edit = false, order = { 'party', 'target', 'status', 'map', 'chat', 'menu', 'cast', 'xp', 'help', 'macros', 'cooldowns', 'chain', 'vitals', 'radio', 'foe', 'meter', 'hate', 'dyna', 'loot', 'chat2', 'hotbar', 'bag' } }
Y.pieces = {
    party  = { name = 'Party list',   w = 820, h = 336, d = { on = true, scale = 1, alpha = 1, ax = 1, ay = 1, x = -30, y = -62, icons = 6, tp = true, gauges = true, gambit = true, frame = true, grow_up = true, plain = 0.94 } },
    target = { name = 'Target',       w = 472, h = 94,  d = { on = true, scale = 1, alpha = 1, ax = 0.5, ay = 0, x = 0, y = 40, distance = true, percent = true } },
    status = { name = 'Status icons', w = 660, h = 148, d = { on = true, scale = 1, alpha = 1, ax = 0, ay = 0, x = 34, y = 284, per_row = 12, timers = true, right = false } },
    map    = { name = 'Minimap',      w = 300, h = 436, d = { on = true, scale = 1, alpha = 1, ax = 1, ay = 0, x = -28, y = 22, range = 110, enemies = true, allies = true, cone = true, zone = true, round = true, real = true, place = true, clock = true, weather = true, pc_time = false } },
    chat   = { name = 'Chat', w = 640, h = 290, d = chat.defaults({ on = true, scale = 1, alpha = 1, ax = 0, ay = 1, x = 24, y = -62, width = 640, height = 290, size = 24,
        glass = 0.88, fade = 12, idle = 0.35, tabs = true, trim = true, stamps = false, mouse = true }) },
    menu   = { name = 'Command menu', w = 340, h = 620, d = { on = true, scale = 1, alpha = 1, ax = 0, ay = 1, x = 76, y = -372, glass = 0.96, header = true, icons = true, mouse = true, lists = true, children = true, equip = true, panes = true, editor = true, map = true, atlas = false, auction = true, npc = true } },
    cast   = { name = 'Cast bar', w = 520, h = 84, d = { on = true, scale = 1, alpha = 1, ax = 0.5, ay = 1, x = 0, y = -190 } },
    xp     = { name = 'XP bar', w = 960, h = 58, d = { on = true, scale = 1, alpha = 1, ax = 0.5, ay = 1, x = 0, y = -4, text = true, rate = true } },
    macros = { name = 'Macro bar', w = 1120, h = 84, d = { on = true, scale = 1, alpha = 1, ax = 0.5, ay = 1, x = 0, y = -66, glass = 0.96 } },
    cooldowns = { name = 'Cooldowns', w = 300, h = 216, d = { on = true, scale = 1, alpha = 1, ax = 1, ay = 0.5, x = -30, y = 30, rows = 6, abilities = true, spells = true, trusts = false, flash = true, grow_up = false, least = 0 } },
    chain  = { name = 'Skillchains', w = 430, h = 202, d = { on = true, scale = 1, alpha = 1, ax = 0.5, ay = 0, x = 0, y = 272, rows = 4, burst = true } },
    vitals = { name = 'Portrait', w = 600, h = 262, d = { on = true, scale = 1, alpha = 1, ax = 0, ay = 0, x = 14, y = 12, picture = '', zoom = 1, across = 0.5, down = 0.5, flip = false, name = true, job = true, most = true, gil = true } },
    radio  = { name = 'Radio', w = 360, h = 122, d = { on = true, scale = 1, alpha = 1, ax = 1, ay = 0, x = -350, y = 22, volume = 0.5, auto = false } },
    foe    = { name = 'Monster info', w = 472, h = 126, d = { on = true, scale = 1, alpha = 1, ax = 0.5, ay = 0, x = 0, y = 142, traits = true, weak = true, strong = true, immune = true, numbers = true } },
    meter  = { name = 'Damage', w = 340, h = 248, d = { on = true, scale = 1, alpha = 1, ax = 1, ay = 0.5, x = -350, y = 12, rows = 6, each = true, total = true, accuracy = false, stay = 30 } },
    hate   = { name = 'Enmity', w = 340, h = 180, d = { on = true, scale = 1, alpha = 1, ax = 1, ay = 0.5, x = -350, y = -220, rows = 4, numbers = false, warn = 0.8 } },
    dyna   = { name = 'Dynamis', w = 330, h = 330, d = { on = true, scale = 1, alpha = 1, ax = 0, ay = 0, x = 430, y = 440, list = true, done = true, place = true, more = true } },
    loot   = { name = 'Loot', w = 460, h = 230, d = { on = true, scale = 1.35, alpha = 1, ax = 0.5, ay = 1, x = 0, y = -315, rows = 5, stay = 5, items = true, gil = true, marks = true, others = false, grow_up = true } },
    chat2  = { name = 'Second chat', w = 640, h = 220, d = chat.defaults2({ on = false, scale = 1, alpha = 1, ax = 0, ay = 1, x = 24, y = -364, width = 640, height = 220, size = 24,
        glass = 0.88, fade = 12, idle = 0.35, tabs = true, trim = true, stamps = false, mouse = true, split = true, placed = false }) },
    hotbar = { name = 'Hotbar', w = 372, h = 124, size = function (o) return require('mist.hotbar').size(o) end,
        d = { on = true, scale = 1, alpha = 1, ax = 0.5, ay = 1, x = -93, y = -64, bars = 1, per_row = 6, names = true, keys = true, press = true, per_job = true, lock = false, tips = true } },
    bag    = { name = 'Bag space', w = 330, h = 54, size = function (o) return require('mist.bag').size(o) end,
        d = { on = true, scale = 1, alpha = 1, ax = 1, ay = 1, x = -30, y = -4, grid = true, warn = 5, satchel = false, sack = false, case = false } },
    help   = { name = 'Help line', w = 900, h = 48, d = { on = true, scale = 1, alpha = 1, ax = 0, ay = 0, x = 24, y = 14 } },
}
function Y.defaults()
    local out = { scale = 1, outline = 1, skin = 'glass', snap = true, update = { check = true, skip = '', done = '' }, prestige = { seen = false, stars = true, nudge = 0 }, autogear = { seen = false }, squad = { seen = false, button = true }, enmity = { seen = false }, dynamis = { seen = false }, rush = { on = true }, hotbars = { sets = {}, keys = {} } }
    for id, p in pairs(Y.pieces) do out[id] = {}; for k, v in pairs(p.d) do out[id][k] = v end end
    return out
end
function Y.fill(data)                         -- settings saved by an older version get the new options
    if data.version == nil then               -- 0.1's looks, redrawn in 0.2
        data.outline = nil
        if type(data.party) == 'table' then data.party.plain, data.party.icons = nil, nil end
        if type(data.target) == 'table' and data.target.y == 66 then data.target.y = 40 end
        data.version = 2
    end
    if data.version < 3 then                  -- 0.8: shops, NPCs and trades can be drawn now
        if type(data.menu) == 'table' then data.menu.npc = nil end
        for _, n in ipairs({ 'trade', 'gift', 'handover', 'moneyctr' }) do
            if type(data.kept) == 'table' then data.kept[n] = nil end
            if type(data.panes) == 'table' then data.panes[n] = nil end
        end
        data.version = 3
    end
    if data.version < 4 then                  -- 0.8: the minimap shows the game's own maps, in a slim ring
        if type(data.map) == 'table' then data.map.round = nil end
        data.version = 4
    end
    if data.version < 5 then                  -- 0.10: the portrait has the top left corner; icons nobody moved make room
        local s = data.status
        if type(s) == 'table' and s.ax == 0 and s.ay == 0 and s.x == 34 and s.y == 70 then s.y = 284 end
        data.version = 5
    end
    local t = data.target
    if data.chain == nil and type(t) == 'table' and type(t.y) == 'number' and (t.ay == 0 or t.ay == nil) then      -- 0.11: skillchains start under your target, wherever you put it
        data.chain = { ax = t.ax, ay = 0, x = t.x, y = math.floor(t.y + 94 * (data.scale or 1) * (t.scale or 1) + 12) }
    end
    if data.foe == nil and type(t) == 'table' and type(t.y) == 'number' and (t.ay == 0 or t.ay == nil) then        -- 0.14: monster info goes under the target; skillchains nobody moved from there make room
        local s, c = data.scale or 1, data.chain
        local under = t.y + 94 * s * (t.scale or 1)
        data.foe = { ax = t.ax, ay = 0, x = t.x, y = math.floor(under + 8) }
        if type(c) == 'table' and c.ay == 0 and c.ax == (t.ax or c.ax) and c.x == (t.x or c.x) and math.abs((c.y or 0) - under - 12) < 16 then c.y = math.floor(under + 8 + 126 * s + 8) end
    end
    for k, v in pairs(Y.defaults()) do
        if type(v) == 'table' then
            if type(data[k]) ~= 'table' then data[k] = {} end
            for a, b in pairs(v) do if type(data[k][a]) ~= type(b) then data[k][a] = b end end
        elseif type(data[k]) ~= type(v) then data[k] = v end
    end
end
-- the second chat's first place: against the first one, wherever that is
function Y.beside(data)
    local a, b = data.chat, data.chat2
    if not b.on or b.placed then return end
    local s = data.scale * a.scale
    b.placed, b.scale, b.width, b.size, b.ax, b.x = true, a.scale, a.width, a.size, a.ax, a.x
    b.ay = a.ay == 0 and 0 or 1
    if a.ay == 0 then b.y = math.floor(a.y + a.height * s + 12)
    else
        local foot = a.ay == 1 and a.y or -math.floor((1080 - a.height * s) / 2 - a.y)
        b.y = math.floor(foot - a.height * s - 12)
    end
end
function Y.reset(data, id)
    local d = Y.defaults()
    if id then data[id] = d[id] else for k, v in pairs(d) do if k ~= 'hotbars' then data[k] = v end end end      -- (what you put on the hotbar stays)
end
function Y.box(data, id, sw, sh)              -- left, top, width, height, pixels per unit
    local p, o, u = Y.pieces[id], data[id], sh / 1080
    local k = u * data.scale * o.scale
    if p.size then local a, b = p.size(o); p = { w = a, h = b } end
    local w, h = (o.width or p.w) * k, (o.height or (id == 'cooldowns' and o.rows * 36) or (id == 'chain' and 86 + o.rows * 29) or ((id == 'meter' or id == 'hate') and 44 + o.rows * 34) or p.h) * k
    local x, y = (sw - w) * o.ax + o.x * u, (sh - h) * o.ay + o.y * u
    return math.max(0, math.min(math.max(0, sw - w), x)), math.max(0, math.min(math.max(0, sh - h), y)), w, h, k
end
function Y.place(data, id, x, y, sw, sh)      -- put its corner at x, y; the anchor becomes the nearest part of the screen
    local o, u = data[id], sh / 1080
    local _, _, w, h = Y.box(data, id, sw, sh)
    x, y = math.max(0, math.min(sw - w, x)), math.max(0, math.min(sh - h, y))
    local function side(mid, full) return mid < full / 3 and 0 or mid > full * 2 / 3 and 1 or 0.5 end
    o.ax, o.ay = side(x + w / 2, sw), side(y + h / 2, sh)
    o.x = math.floor((x - (sw - w) * o.ax) / u + 0.5)
    o.y = math.floor((y - (sh - h) * o.ay) / u + 0.5)
end
local function snap(v, size, full, u)         -- a 10 px grid; the screen's middle and edges pull a little
    local mid = (full - size) / 2
    if math.abs(v - mid) < 12 * u then return mid end
    if v < 12 * u then return 0 elseif full - size - v < 12 * u then return full - size end
    return math.floor(v / (10 * u) + 0.5) * 10 * u
end

local FLAGS = 1 + 2 + 4 + 8 + 16 + 32 + 128 + 256     -- no title, resize, move, scroll bar, wheel scroll, collapse, background, saving
local drag
function Y.edit_mode(data, sw, sh, save)
    local dl, u = imgui.GetForegroundDrawList(), sh / 1080
    dl:AddRectFilled({ sw / 2 - 1, 0 }, { sw / 2 + 1, sh }, L.rgba(0.5, 0.9, 1, 0.25), 0)
    for _, id in ipairs(Y.order) do
        local x, y, w, h = Y.box(data, id, sw, sh)
        imgui.SetNextWindowPos({ x, y }, 1); imgui.SetNextWindowSize({ w, h }, 1)
        imgui.PushStyleVar(ImGuiStyleVar_WindowPadding, { 0, 0 })
        if imgui.Begin('Mistglass move ' .. id, { true }, FLAGS) then
            imgui.InvisibleButton('grab', { w, h })
            local hover, held = imgui.IsItemHovered(), imgui.IsItemActive()
            if held then
                if not drag or drag.id ~= id then drag = { id = id, x = x, y = y } end
                local dx, dy = imgui.GetMouseDragDelta(0, 0)
                local nx, ny = drag.x + dx, drag.y + dy
                if data.snap then nx, ny = snap(nx, w, sw, u), snap(ny, h, sh, u) end
                if dx ~= 0 or dy ~= 0 then Y.place(data, id, nx, ny, sw, sh) end
            elseif drag and drag.id == id then drag = nil; save() end
            local wheel = hover and imgui.GetIO().MouseWheel or 0
            if wheel ~= 0 then
                data[id].scale = math.max(0.4, math.min(2.5, math.floor((data[id].scale + (wheel > 0 and 0.05 or -0.05)) * 20 + 0.5) / 20))
                save()
            end
            local c = (hover or held) and { 1, 0.86, 0.45 } or { 0.5, 0.9, 1 }
            dl:AddRectFilled({ x, y }, { x + w, y + h }, L.rgba(c[1], c[2], c[3], data[id].on and 0.14 or 0.05), 6)
            dl:AddRect({ x, y }, { x + w, y + h }, L.rgba(c[1], c[2], c[3], 0.95), 6)
            L.text(dl, ('%s  %d%%%s'):format(Y.pieces[id].name, data[id].scale * 100 + 0.5, data[id].on and '' or '  (off)'), x + w / 2, y + h / 2 - 13 * u, 26 * u, L.WHITE, 0.5, true)
        end
        imgui.End()
        imgui.PopStyleVar(1)
    end
end
return Y
