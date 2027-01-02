-- Where each piece sits, how big it is, and Edit Mode (drag to move, wheel to resize).
-- x, y are kept in pixels of a 1080-line screen from the piece's anchor (0 left/top, 0.5 middle, 1 right/bottom),
-- so a layout holds its place on any resolution.
local imgui, L = require('imgui'), require('mist.lib')
local chat = require('mist.chat')
local Y = { edit = false, order = { 'party', 'target', 'status', 'map', 'chat', 'menu', 'cast', 'xp', 'help', 'macros', 'cooldowns', 'chain', 'vitals', 'radio', 'foe', 'meter', 'hate', 'dyna', 'timers', 'loot', 'buffs', 'watch', 'session', 'chat2', 'hotbar', 'crossbar', 'bag', 'gil', 'talk', 'nms', 'puppet' } }
Y.pieces = {
    party  = { name = 'Party list',   w = 820, h = 336, size = function () if L.xiv then return L.xiv.PW, L.xiv.PH end return 820, 336 end, d = { on = true, scale = 1, alpha = 1, ax = 1, ay = 1, x = -30, y = -62, icons = 6, tp = true, gauges = true, gambit = true, frame = true, click = true, grow_up = true, plain = 0.94 } },
    target = { name = 'Target',       w = 472, h = 94, size = function () if L.xiv then return L.xiv.TW, L.xiv.TH end return 472, 94 end,  d = { on = true, scale = 1, alpha = 1, ax = 0.5, ay = 0, x = 0, y = 40, distance = true, percent = true } },
    status = { name = 'Status icons', w = 660, h = 148, d = { on = true, scale = 1, alpha = 1, ax = 0, ay = 0, x = 34, y = 284, per_row = 12, timers = true, tips = true, right = false } },
    map    = { name = 'Minimap',      w = 300, h = 436, d = { on = true, scale = 1, alpha = 1, ax = 1, ay = 0, x = -28, y = 22, range = 110, enemies = true, allies = true, cone = true, zone = true, round = true, real = true, place = true, quests = true, way = true, exits = true, travel = true, shops = false, clock = true, weather = true, pc_time = false, pins = true } },
    chat   = { name = 'Chat', w = 640, h = 290, d = chat.defaults({ on = true, scale = 1, alpha = 1, ax = 0, ay = 1, x = 24, y = -62, width = 640, height = 290, size = 24,
        glass = 0.88, fade = 12, idle = 0.35, tabs = true, trim = true, stamps = false, mouse = true }) },
    menu   = { name = 'Command menu', w = 340, h = 620, d = { on = true, scale = 1, alpha = 1, ax = 0, ay = 1, x = 76, y = -372, glass = 0.96, header = true, icons = true, mouse = true, lists = true, again = true, children = true, equip = true, cards = true, panes = true, editor = true, map = true, atlas = false, auction = true, npc = true, sell = true, give = true } },
    cast   = { name = 'Cast bar', w = 520, h = 84, d = { on = true, scale = 1, alpha = 1, ax = 0.5, ay = 1, x = 0, y = -236 } },
    xp     = { name = 'XP bar', w = 960, h = 58, d = { on = true, scale = 1, alpha = 1, ax = 0.5, ay = 1, x = 0, y = -4, text = true, rate = true } },
    macros = { name = 'Macro bar', w = 1120, h = 84, d = { on = true, scale = 1, alpha = 1, ax = 0.5, ay = 1, x = 0, y = -66, glass = 0.96 } },
    cooldowns = { name = 'Cooldowns', w = 300, h = 216, d = { on = true, scale = 1, alpha = 1, ax = 1, ay = 0.5, x = -30, y = 30, rows = 6, abilities = true, spells = true, trusts = false, flash = true, grow_up = false, least = 0 } },
    chain  = { name = 'Skillchains', w = 430, h = 202, d = { on = true, scale = 1, alpha = 1, ax = 0.5, ay = 0, x = 0, y = 272, rows = 4, burst = true } },
    vitals = { name = 'Portrait', w = 600, h = 262, size = function (o) return require('mist.vitals').size(o) end, d = { on = true, face = true, scale = 1, alpha = 1, ax = 0, ay = 0, x = 14, y = 12, picture = '', zoom = 1, across = 0.5, down = 0.5, flip = false, name = true, job = true, most = true } },
    gil    = { name = 'Gil', w = 220, h = 38, d = { on = true, scale = 1, alpha = 1, ax = 0, ay = 0, x = 367, y = 213, follow = true } },
    radio  = { name = 'Radio', w = 360, h = 122, d = { on = true, scale = 1, alpha = 1, ax = 1, ay = 0, x = -350, y = 22, volume = 0.5, auto = false, scenes = true } },
    foe    = { name = 'Monster info', w = 472, h = 126, d = { on = true, scale = 1, alpha = 1, ax = 0.5, ay = 0, x = 0, y = 142, traits = true, weak = true, strong = true, immune = true, numbers = true } },
    meter  = { name = 'Damage', w = 340, h = 248, d = { on = true, scale = 1, alpha = 1, ax = 1, ay = 0.5, x = -350, y = 12, rows = 6, each = true, total = true, accuracy = false, stay = 30 } },
    hate   = { name = 'Enmity', w = 340, h = 180, d = { on = true, scale = 1, alpha = 1, ax = 1, ay = 0.5, x = -350, y = -220, rows = 4, numbers = false, warn = 0.8 } },
    dyna   = { name = 'Dynamis', w = 330, h = 330, d = { on = true, scale = 1, alpha = 1, ax = 0, ay = 0, x = 430, y = 440, list = true, done = true, place = true, more = true } },
    timers = { name = 'Boss timers', w = 380, h = 180, d = { on = true, scale = 1, alpha = 1, ax = 0.5, ay = 0.5, x = -470, y = -110, rows = 5, next = true } },
    loot   = { name = 'Loot', w = 460, h = 230, d = { on = true, scale = 1.35, alpha = 1, ax = 0.5, ay = 1, x = 0, y = -345, rows = 5, stay = 5, items = true, gil = true, marks = true, others = false, grow_up = true } },
    buffs  = { name = 'Missing buffs', w = 384, h = 80, d = { on = true, scale = 1, alpha = 1, ax = 0, ay = 0, x = 20, y = 446, warn = 30, town = true, fight = false } },
    watch  = { name = 'Item watch', w = 300, h = 180, size = function (o) return 300, o.rows * require('mist.watch').ROW end, d = { on = true, scale = 1, alpha = 1, ax = 0, ay = 0, x = 34, y = 540, rows = 5, ammo = true, few = 20 } },
    session = { name = 'This session', w = 300, h = 252, d = { on = false, scale = 1, alpha = 1, ax = 1, ay = 0, x = -350, y = 160, exp = true, next = true, gil = true, items = true, last = 3 } },
    chat2  = { name = 'Second chat', w = 640, h = 220, d = chat.defaults2({ on = false, scale = 1, alpha = 1, ax = 0, ay = 1, x = 24, y = -364, width = 640, height = 220, size = 24,
        glass = 0.88, fade = 12, idle = 0.35, tabs = true, trim = true, stamps = false, mouse = true, split = true, placed = false }) },
    hotbar = { name = 'Hotbar', w = 372, h = 124, size = function (o) return require('mist.hotbar').size(o) end,
        d = { on = true, scale = 0.85, alpha = 1, ax = 0.5, ay = 1, x = -93, y = -92, bars = 1, per_row = 6, names = true, keys = true, press = true, per_job = true, lock = false, tips = true, tray = true } },
    crossbar = { name = 'Cross hotbar', w = 832, h = 150, size = function () return require('mist.crossbar').size() end,
        d = { on = false, scale = 0.85, alpha = 1, ax = 0.5, ay = 1, x = 0, y = -76, names = true, keys = true, frame = true, both = true, hide = false, ask = true, lock = false, sets = 2, set = 1, open = 'two', look = 'auto', placed = false } },
    bag    = { name = 'Bag space', w = 330, h = 54, size = function (o) return require('mist.bag').size(o) end,
        d = { on = true, scale = 1, alpha = 1, ax = 1, ay = 1, x = -30, y = -4, grid = true, warn = 5, satchel = false, sack = false, case = false } },
    talk   = { name = 'NPC speech', w = 900, h = 190, d = { on = false, scale = 1, alpha = 1, ax = 0.5, ay = 1, x = 0, y = -250, style = 'skin', size = 28, glass = 0.96, speed = 60, stay = 8, faces = true, system = true, fights = false, chat = true, alone = false } },
    nms    = { name = 'NM timers', w = 300, h = 204, size = function (o) local N = require('mist.nmtimes'); return 300, N.TOP + o.rows * N.ROW + 14 end, d = { on = true, scale = 1, alpha = 1, ax = 0, ay = 0, x = 360, y = 530, rows = 3, here = false, tell = true, pause = true } },
    puppet = { name = 'Automaton', w = 300, h = 150, d = { on = true, scale = 1, alpha = 1, ax = 0, ay = 0, x = 668, y = 580, risk = true, warn = 10 } },
    help   = { name = 'Help line', w = 900, h = 48, d = { on = true, scale = 1, alpha = 1, ax = 0, ay = 0, x = 24, y = 14 } },
}
function Y.defaults()
    local out = { news = '', wanted = {}, watched = { list = {} }, pins = { list = {} }, nmlist = { list = {}, beat = 0 }, summary = { on = true, stay = 60 }, marks = { quests = true, way = true, starts = false, exits = true, travel = true, shops = true, people = true, grid = true, real = false, pins = true }, welcome = '', scale = 1, outline = 1, font = 'Sans', words = 1, skin = 'glass', snap = true, scenes = true, update = { check = true, skip = '', done = '' }, prestige = { seen = false, stars = true, nudge = 0 }, autogear = { seen = false }, squad = { seen = false, button = true }, enmity = { seen = false }, dynamis = { seen = false }, rush = { on = true }, voice = { on = false, who = 'moogle', talk = 'all', volume = 0.9 }, speak = { on = false, auto = false, where = 'quests', volume = 0.9, gap = 0.6 }, hotbars = { sets = {}, keys = {}, saved = {} }, outfits = { list = {}, jobs = {}, on = '', keep = true }, gearsets = { jobs = {}, lock = true } }
    for id, p in pairs(Y.pieces) do out[id] = {}; for k, v in pairs(p.d) do out[id][k] = v end end
    local SH = require('mist.shortcuts'); out.keys, out.aim = SH.defaults(), SH.aims()
    return out
end
function Y.boxes(data)                        -- the hotbar's boxes, as 'b1', 'b2', ... (up to 0.22 they were '1', '2', ..., which came back as numbers and weren't found)
    local h = data.hotbars
    if type(h) ~= 'table' then return end
    local all = { type(h.keys) == 'table' and h.keys or nil }
    for _, t in pairs(type(h.sets) == 'table' and h.sets or {}) do if type(t) == 'table' then all[#all + 1] = t end end
    for _, t in ipairs(all) do
        local old
        for k, v in pairs(t) do local n = tonumber(k); if n then old = old or {}; old[#old + 1] = { k, n, v } end end
        if old then table.sort(old, function (a, b) return type(a[1]) == 'string' and type(b[1]) ~= 'string' end)      -- (both there: the text one was put there later)
        for _, o in ipairs(old) do t[o[1]] = nil; local id = 'b' .. o[2]; if t[id] == nil then t[id] = o[3] end end end
    end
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
    if data.version < 6 then                  -- 0.21: the hotbar's tray needs a little room; what nobody moved makes it
        local b, c, l = data.hotbar, data.cast, data.loot
        if type(b) == 'table' and b.on and b.ax == 0.5 and b.ay == 1 and b.x == -93 and b.y == -64 and b.scale == 1 then
            b.y, b.scale = -92, 0.85
            if type(c) == 'table' and c.ax == 0.5 and c.ay == 1 and c.x == 0 and c.y == -190 then c.y = -236 end
            if type(l) == 'table' and l.ax == 0.5 and l.ay == 1 and l.x == 0 and l.y == -315 then l.y = -345 end
        end
        data.version = 6
    end
    if type(data.crossbar) == 'table' and data.crossbar.tray ~= nil then local c = data.crossbar; c.tray, c.placed, c.x, c.y, c.scale = nil, false, 0, -76, 0.85 end      -- (tried before it had a frame: it finds its place again, with room for that)
    Y.boxes(data)
    local v = data.vitals
    if data.gil == nil and type(v) == 'table' then                 -- 0.21: gil is a piece of its own; it stays under the portrait until it's moved
        data.gil = { on = v.on ~= false and v.gil ~= false, scale = v.scale, alpha = v.alpha }
        v.gil = nil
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
-- the cross hotbar's first place: between what stands left and right of it at the bottom, over the XP bar. A party list nobody moved goes up for it
function Y.settle(data, sw, sh)
    local o, p, x = data.crossbar, data.party, data.xp
    if not o.on or o.placed then return end
    o.placed = true
    if data.before or o.x ~= 0 or o.y ~= -76 or o.scale ~= 0.85 then return end
    if p.on and p.ax == 1 and p.ay == 1 and p.x == -30 and p.y == -62 then p.y = -230 end
    local u, foot = sh / 1080, sh - 12 * sh / 1080
    if x.on then local _, xy = Y.box(data, 'xp', sw, sh); if xy > sh * 0.8 then foot = xy - 6 * u end end
    local lo, hi = 0, sw
    for _, id in ipairs({ 'chat', 'chat2', 'party', 'bag', 'gil' }) do
        if data[id].on then
            local l, t, w, h = Y.box(data, id, sw, sh)
            if t < foot and t + h > foot - 150 * u then if l + w / 2 < sw / 2 then lo = math.max(lo, l + w) else hi = math.min(hi, l) end end
        end
    end
    local q = o.frame and L.tray_of()                                        -- (the frame stands out round the boxes)
    local s = q and 62 / q.each or 0
    local wide = Y.pieces.crossbar.size() + (q and q.edge[1] * s * 2 or 0)
    o.scale = math.floor(math.max(0.6, math.min(1.2, 0.8 / data.scale, (hi - lo) * 0.98 / (wide * u * data.scale))) * 100) / 100
    o.x, o.y = math.floor(((lo + hi) / 2 - sw / 2) / u), -math.floor((sh - foot) / u + (q and q.edge[3] * s * o.scale * data.scale or 0))
end
-- every piece where FFXIV has it, and back again to how it was. What is on or off stays so.
local XIV = {
    party = { 0, 0, 20, 20, 1, grow_up = false }, target = { 0.5, 0, -74, 58, 1 }, status = { 0.5, 0, -64, 128, 1, right = false }, map = { 1, 0, -28, 22, 1 },
    foe = { 0, 0, 20, 424, 1 }, chain = { 0.5, 0, 0, 284, 1 }, help = { 0.5, 0, 0, 4, 1 }, menu = { 0, 0.5, 590, 10, 1 },
    chat = { 0, 1, 24, -14, 1, width = 560, height = 290 }, chat2 = { 0, 1, 24, -316, 1, width = 560 },
    vitals = { 0.5, 1, 0, -54, 1, face = false }, hotbar = { 0.5, 1, 0, -114, 0.92, bars = 2, per_row = 12 }, crossbar = { 0.5, 1, 0, -108, 0.92 }, macros = { 0.5, 1, 0, -112, 0.7 }, xp = { 0.5, 1, 0, -4, 0.72 },
    cast = { 0.5, 1, 0, -246, 1 }, loot = { 0.5, 1, 0, -345, 1.35 }, bag = { 1, 1, -20, -8, 1 }, gil = { 1, 1, -20, -64, 1, follow = false }, buffs = { 0, 0, 20, 562, 1 }, watch = { 1, 1, -30, -130, 1 }, session = { 1, 0, -350, 160, 1 }, nms = { 0, 0, 424, 520, 1 }, puppet = { 0, 0, 34, 632, 1 }, talk = { 0.5, 1, 0, -290, 1 },
}
function Y.xiv(data)
    local was, s = data.before or {}, data.scale
    for id, p in pairs(XIV) do
        local o, keep = data[id], {}
        local new = { ax = p[1], ay = p[2], x = math.floor(p[3] * s + 0.5), y = math.floor(p[4] * s + 0.5), scale = p[5] }
        for k, v in pairs(p) do if type(k) == 'string' then new[k] = v end end
        for k, v in pairs(new) do keep[k] = o[k]; o[k] = v end
        if not data.before then was[id] = keep end
    end
    data.before = was                          -- (pressed twice, it still goes back to your own)
end
function Y.back(data)
    if type(data.before) ~= 'table' then return false end
    for id, p in pairs(data.before) do if XIV[id] and type(data[id]) == 'table' then for k, v in pairs(p) do data[id][k] = v end end end
    data.before = nil
    return true
end
function Y.reset(data, id)
    local d = Y.defaults()
    if not id then data.before = nil end
    if id then data[id] = d[id] else for k, v in pairs(d) do if k ~= 'hotbars' and k ~= 'outfits' and k ~= 'gearsets' and k ~= 'keys' and k ~= 'wanted' and k ~= 'watched' and k ~= 'pins' and k ~= 'nmlist' and k ~= 'news' then data[k] = v end end end      -- (what you put on the hotbar stays, and your outfits, gear sets, keys, pins and timers)
end
function Y.box(data, id, sw, sh)              -- left, top, width, height, pixels per unit
    local p, o, u = Y.pieces[id], data[id], sh / 1080
    local k = u * data.scale * o.scale
    if p.size then local a, b = p.size(o); p = { w = a, h = b } end
    local w, h = (o.width or p.w) * k, (o.height or (id == 'cooldowns' and o.rows * 36) or (id == 'chain' and 86 + o.rows * 29) or ((id == 'meter' or id == 'hate') and 44 + o.rows * 34) or p.h) * k
    local x, y = (sw - w) * o.ax + o.x * u, (sh - h) * o.ay + o.y * u
    if id == 'gil' and o.follow then                      -- with the portrait, wherever that is (a painted plate moves over to keep its horns on the screen)
        local v = data.vitals
        local vx, vy, vw, vh, vk = Y.box(data, 'vitals', sw, sh)
        if v.face then
            local q = L.shaped('glass/vitals')
            if q then vx, vy = math.max(vx, (q.over[1] * 600 + 2) * vk), math.max(vy, (q.over[2] * 600 / 2.4521 + 2) * vk) end
            x, y = vx + (600 * 0.965 - 14) * vk + 8 * k - w, vy + (600 / 2.4521 * 0.835 + 1) * vk - 4 * k
        else x, y = vx + vw - w, vy + vh / 2 > sh / 2 and vy - h or vy + vh end
    end
    return math.max(0, math.min(math.max(0, sw - w), x)), math.max(0, math.min(math.max(0, sh - h), y)), w, h, k
end
function Y.place(data, id, x, y, sw, sh)      -- put its corner at x, y; the anchor becomes the nearest part of the screen
    local o, u = data[id], sh / 1080
    local _, _, w, h = Y.box(data, id, sw, sh)
    x, y = math.max(0, math.min(sw - w, x)), math.max(0, math.min(sh - h, y))
    local function side(mid, full) return mid < full / 3 and 0 or mid > full * 2 / 3 and 1 or 0.5 end
    if id == 'gil' then o.follow = false end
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
local drag, grab
-- where on a piece the mouse has hold of it: a corner (its size), a side of a chat window (its width or height), else all of it (its place)
function Y.grip(o, x, y, w, h, mx, my, u)
    if mx < x or my < y or mx > x + w or my > y + h then return 'move', 0, 0 end
    local gx, gy = math.min(26 * u, w / 4), math.min(26 * u, h / 3)
    local sx = mx < x + gx and -1 or mx > x + w - gx and 1 or 0
    local sy = my < y + gy and -1 or my > y + h - gy and 1 or 0
    if sx ~= 0 and sy ~= 0 then return 'corner', sx, sy end
    if o.width and o.height then
        if sx ~= 0 then return 'side', sx, 0 elseif sy ~= 0 then return 'side', 0, sy end
    end
    return 'move', 0, 0
end
-- a new size from how far the mouse went; the corner or side across from it stays where it is
function Y.stretch(data, id, d, dx, dy, sw, sh)
    local o = data[id]
    if d.how == 'corner' then
        local f = 1 + (d.sx * dx * d.w + d.sy * dy * d.h) / (d.w * d.w + d.h * d.h)
        local step = data.snap and 20 or 100
        o.scale = math.max(0.4, math.min(2.5, math.floor(d.scale * f * step + 0.5) / step))
    else
        local k, step = d.k, data.snap and 10 or 1
        local low = id == 'chat2' and 100 or 140
        if d.sx ~= 0 then o.width = math.max(320, math.min(1200, math.floor((d.w + d.sx * dx) / k / step + 0.5) * step)) end
        if d.sy ~= 0 then o.height = math.max(low, math.min(800, math.floor((d.h + d.sy * dy) / k / step + 0.5) * step)) end
    end
    if id == 'gil' and o.follow then return end            -- (it stays under the portrait)
    local _, _, w, h = Y.box(data, id, sw, sh)
    Y.place(data, id, d.sx < 0 and d.x + d.w - w or d.x, d.sy < 0 and d.y + d.h - h or d.y, sw, sh)
end
function Y.edit_mode(data, sw, sh, save)
    local dl, u = imgui.GetForegroundDrawList(), sh / 1080
    dl:AddRectFilled({ sw / 2 - 1, 0 }, { sw / 2 + 1, sh }, L.rgba(0.5, 0.9, 1, 0.25), 0)
    for _, id in ipairs(Y.order) do
        local x, y, w, h, k = Y.box(data, id, sw, sh)
        local mx, my = imgui.GetMousePos()
        imgui.SetNextWindowPos({ x, y }, 1); imgui.SetNextWindowSize({ w, h }, 1)
        imgui.PushStyleVar(ImGuiStyleVar_WindowPadding, { 0, 0 })
        if imgui.Begin('Mistglass move ' .. id, { true }, FLAGS) then
            imgui.InvisibleButton('grab', { w, h })
            local item, active = imgui.IsItemHovered(), imgui.IsItemActive()
            local hover = L.hovers(item, x, y, w, h, mx or -1, my or -1)
            if grab == id and not imgui.IsMouseDown(0) then grab = nil end
            if hover and not grab and not drag and imgui.IsMouseClicked(0) then grab = id end        -- (its window can be somewhere else: see L.hovers)
            local held = grab == id
            if active and not grab then                       -- (pressed on this picture, not only on its window)
                local dx, dy = imgui.GetMouseDragDelta(0, 0)
                local fx, fy = (mx or -1) - dx, (my or -1) - dy
                held = drag and drag.id == id or fx >= x and fx < x + w and fy >= y and fy < y + h
            end
            local how, sx, sy = Y.grip(data[id], x, y, w, h, mx or 0, my or 0, u)
            if held then
                local dx, dy = imgui.GetMouseDragDelta(0, 0)
                if not drag or drag.id ~= id then
                    how, sx, sy = Y.grip(data[id], x, y, w, h, (mx or 0) - dx, (my or 0) - dy, u)
                    drag = { id = id, x = x, y = y, w = w, h = h, k = k, scale = data[id].scale, how = how, sx = sx, sy = sy }
                end
                how, sx, sy = drag.how, drag.sx, drag.sy
                if dx ~= 0 or dy ~= 0 then
                    if how ~= 'move' then Y.stretch(data, id, drag, dx, dy, sw, sh)
                    else
                        local nx, ny = drag.x + dx, drag.y + dy
                        if data.snap then nx, ny = snap(nx, w, sw, u), snap(ny, h, sh, u) end
                        Y.place(data, id, nx, ny, sw, sh)
                    end
                end
                x, y, w, h = Y.box(data, id, sw, sh)
            elseif drag and drag.id == id then drag = nil; save() end
            local wheel = hover and imgui.GetIO().MouseWheel or 0
            if wheel ~= 0 then
                data[id].scale = math.max(0.4, math.min(2.5, math.floor((data[id].scale + (wheel > 0 and 0.05 or -0.05)) * 20 + 0.5) / 20))
                save()
            end
            local c = (hover or held) and { 1, 0.86, 0.45 } or { 0.5, 0.9, 1 }
            dl:AddRectFilled({ x, y }, { x + w, y + h }, L.rgba(c[1], c[2], c[3], data[id].on and 0.14 or 0.05), 6)
            dl:AddRect({ x, y }, { x + w, y + h }, L.rgba(c[1], c[2], c[3], 0.95), 6)
            -- its handles: a corner for the size, the sides of a chat window for its width and height
            local z = math.min(9 * u, w / 8, h / 6)
            local function knob(px, py, hx, hy)
                local on = (hover or held) and how ~= 'move' and hx == sx and hy == sy
                local g = on and z * 1.45 or z
                dl:AddRectFilled({ px - g - 2 * u, py - g - 2 * u }, { px + g + 2 * u, py + g + 2 * u }, L.rgba(0.02, 0.06, 0.13, 0.9), 3 * u)
                dl:AddRectFilled({ px - g, py - g }, { px + g, py + g }, on and L.rgba(1, 0.86, 0.45, 1) or L.rgba(0.80, 0.95, 1, 0.95), 2 * u)
            end
            for _, hx in ipairs({ -1, 1 }) do for _, hy in ipairs({ -1, 1 }) do knob(hx < 0 and x + z or x + w - z, hy < 0 and y + z or y + h - z, hx, hy) end end
            if data[id].width and data[id].height then knob(x + z, y + h / 2, -1, 0); knob(x + w - z, y + h / 2, 1, 0); knob(x + w / 2, y + z, 0, -1); knob(x + w / 2, y + h - z, 0, 1) end
            local size = how == 'side' and held and ('%d x %d'):format(data[id].width, data[id].height) or ('%d%%'):format(data[id].scale * 100 + 0.5)
            L.text(dl, ('%s  %s%s'):format(Y.pieces[id].name, size, data[id].on and '' or '  (off)'), x + w / 2, y + h / 2 - 13 * u, 26 * u, L.WHITE, 0.5, true)
        end
        imgui.End()
        imgui.PopStyleVar(1)
    end
end
return Y
