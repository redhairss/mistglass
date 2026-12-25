WIDTHS = { [32]=0.16, [33]=0.26, [34]=0.31, [35]=0.53, [36]=0.44, [37]=0.84, [38]=0.70, [39]=0.18, [40]=0.29, [41]=0.30, [42]=0.38, [43]=0.48, [44]=0.23, [45]=0.31, [46]=0.23, [47]=0.29, [48]=0.47, [49]=0.47, [50]=0.47, [51]=0.47, [52]=0.47, [53]=0.47, [54]=0.47, [55]=0.47, [56]=0.47, [57]=0.47, [58]=0.23, [59]=0.23, [60]=0.48, [61]=0.48, [62]=0.48, [63]=0.34, [64]=0.83, [65]=0.59, [66]=0.55, [67]=0.52, [68]=0.65, [69]=0.49, [70]=0.44, [71]=0.60, [72]=0.69, [73]=0.28, [74]=0.32, [75]=0.56, [76]=0.42, [77]=0.79, [78]=0.69, [79]=0.64, [80]=0.53, [81]=0.64, [82]=0.57, [83]=0.48, [84]=0.49, [85]=0.63, [86]=0.57, [87]=0.90, [88]=0.61, [89]=0.54, [90]=0.54, [91]=0.29, [92]=0.29, [93]=0.29, [94]=0.43, [95]=0.45, [96]=0.39, [97]=0.47, [98]=0.52, [99]=0.39, [100]=0.52, [101]=0.47, [102]=0.31, [103]=0.49, [104]=0.53, [105]=0.25, [106]=0.28, [107]=0.47, [108]=0.25, [109]=0.80, [110]=0.52, [111]=0.49, [112]=0.51, [113]=0.51, [114]=0.33, [115]=0.38, [116]=0.33, [117]=0.52, [118]=0.43, [119]=0.69, [120]=0.45, [121]=0.43, [122]=0.42, [123]=0.29, [124]=0.31, [125]=0.29, [126]=0.48 }
-- Runs the real add-on against a pretend game and prints every draw call. usage: luajit tests/mock.lua addon/mistglass
local dir = arg[1]
local raw_open, raw_dofile = io.open, dofile
local function fix(p) return (p:gsub('\\', '/')) end
io.open = function(p, m) return raw_open(fix(p), m) end
dofile = function(p) return raw_dofile(fix(p)) end
package.path = dir .. '/?.lua;' .. package.path
addon = { path = dir .. '\\', version = '0.8.0' }
bit = require('bit')
local h, size = {}, 20
local function out(...) local t = { ... }; for i = 1, #t do t[i] = tostring(t[i]) end; io.stdout:write(table.concat(t, '\t'), '\n') end
print = function(...) io.stderr:write(table.concat({ ... }, ' '), '\n') end
local dl = {}
function dl:AddImage(t, a, b, u, v, c) out('IMG', t, a[1], a[2], b[1], b[2], u[1], u[2], v[1], v[2], c) end
function dl:AddText(p, c, s) out('TXT', FONT or 'none', size, p[1], p[2], c, s) end
function dl:AddRectFilled(a, b, c, r) out('RECT', a[1], a[2], b[1], b[2], c, r or 0) end
function dl:AddRectFilledMultiColor(a, b, c, _, d) out('GRAD', a[1], a[2], b[1], b[2], c, d) end
function dl:AddRect(a, b, c) for _, l in ipairs({ { a[1], a[2], b[1], a[2] + 2 }, { a[1], b[2] - 2, b[1], b[2] }, { a[1], a[2], a[1] + 2, b[2] }, { b[1] - 2, a[2], b[1], b[2] } }) do out('RECT', l[1], l[2], l[3], l[4], c, 0) end end
function dl:AddCircleFilled(c, r, col) out('RECT', c[1] - r, c[2] - r, c[1] + r, c[2] + r, col, r) end
function dl:AddTriangleFilled(a, b, c, col) out('TRI', a[1], a[2], b[1], b[2], c[1], c[2], col) end
UI = { press = {}, set = {}, drag = nil, wheel = 0, depth = 0, colors = 0, vars = 0 }
local now_win
local imgui = { GetForegroundDrawList = function() return dl end,
    Begin = function(n) UI.depth = UI.depth + 1; now_win = n; return true end, End = function() UI.depth = UI.depth - 1 end,
    BeginTabBar = function() return true end, EndTabBar = function() end, BeginTabItem = function() return true end, EndTabItem = function() end,
    InvisibleButton = function() return UI.click ~= nil and now_win == UI.over end, GetMousePos = function() local c = UI.click or UI.mouse or { 0, 0 }; return c[1], c[2] end,
    CollapsingHeader = function() return true end, IsItemActive = function() return now_win == 'Mistglass macro line' or UI.drag ~= nil and now_win == 'Mistglass move ' .. UI.drag[1] end,
    IsItemHovered = function() return now_win == UI.over end, IsMouseClicked = function() return UI.click ~= nil end, GetMouseDragDelta = function() if UI.drag then return UI.drag[2], UI.drag[3] end return 0, 0 end,
    GetIO = function() return { MouseWheel = UI.wheel } end, Button = function(l) return UI.press[l] end, BeginPopup = function() return UI.popup end,
    PushStyleColor = function() UI.colors = UI.colors + 1 end, PopStyleColor = function(n) UI.colors = UI.colors - n end,
    PushStyleVar = function(i) assert(i, 'unknown style name'); UI.vars = UI.vars + 1 end, PopStyleVar = function(n) UI.vars = UI.vars - n end,
    Checkbox = function(l, t) if UI.set[l] ~= nil then t[1] = UI.set[l]; return true end return false end,
    SliderInt = function(l, t) if UI.set[l] ~= nil then t[1] = UI.set[l]; return true end return false end, SetTooltip = function() end,
    GetBackgroundDrawList = function() return dl end, AddFontFromFileTTF = function(f) return fix(f) end,
    PushFont = function(f, s) FONT, size = f, s end, PopFont = function() end, CalcTextSize = function(s) local w = 0; for i = 1, #s do w = w + (WIDTHS[s:byte(i)] or 0.47) end return w * size * 0.84, size end }
for _, n in ipairs({ 'SetKeyboardFocusHere', 'PushItemWidth', 'PopItemWidth' }) do imgui[n] = function() end end
imgui.InputText = function(_, b) if UI.typed then b[1] = UI.typed; UI.typed = nil; return true end return false end
package.loaded.imgui, package.loaded.d3d8, package.loaded.common = imgui, {}, true
for _, n in ipairs({ 'SetNextWindowPos', 'SetNextWindowSize', 'SameLine', 'TextUnformatted', 'Separator', 'PushID', 'PopID', 'OpenPopup', 'EndPopup', 'CloseCurrentPopup' }) do imgui[n] = function() end end
ImGuiStyleVar_WindowPadding, ImGuiStyleVar_WindowRounding, ImGuiStyleVar_FrameRounding = 2, 3, 12
local V, store, saves = {}, nil, 0
TYPED, WATCH, PCT, WIN = nil, {}, 0, {}
local XP = 2140
vana = { chat = { input = function() return TYPED or '', TYPED ~= nil end }, encoding = { from_shift_jis = function(s) return (s:gsub('\129\105', '\239\188\136'):gsub('\129\106', '\239\188\137')) end },
    ashita = { parse_auto_translate = function(s) return s end }, on = function(n, f) h[n] = h[n] or {}; table.insert(h[n], f) end, log = print, packets = { last = function() end },
    settings = { register = function(o) store = { data = o.defaults, save = function() saves = saves + 1 end }; return store end },
    gameui = { window = function(n) return WIN[n] end, add = function() end, press = function(w, r) PRESSED = w .. r; return true end, watch = function(w, f) for _, n in ipairs(type(w) == 'table' and w or { w }) do WATCH[n] = f end return 1 end, hide = function(w) V[w] = true end, show = function(w) V[w] = nil end },
    ui = { screen = function() return 1920, 1080 end, interface_hidden = function() return false end },
    gamedata = { jobs = { [8] = { name = 'Dark Knight', short = 'DRK' }, [5] = { name = 'Red Mage', short = 'RDM' } }, zones = { [107] = { name = 'South Gustaberg' } }, status_effects = { [40] = { name = 'Protect' }, [41] = { name = 'Shell' }, [80] = { name = 'STR Boost' } } } }
-- a level 34 Dark Knight / Warrior and the real tables, where the game is installed
local GD = (os.getenv('XIFOREVER') or '.') .. '/VanaCore/addons/vanacore/libs/gamedata/'      -- (the game's tables, from an XI: Forever Offline folder)
for _, n in ipairs({ 'spells', 'abilities', 'weapon_skills', 'traits' }) do local ok, t = pcall(raw_dofile, GD .. n .. '.lua'); vana.gamedata[n] = ok and t or {} end
vana.gamedata.items = { [4112] = { name = 'Potion', category = 'usable', use_targets = 1, description = 'Restores 50 HP.' }, [500] = { name = 'Rock', category = 'general' }, [14672] = { name = 'Warp Ring', category = 'armor', max_charges = 1, use_targets = 1 } }
local function bits(n, on) local t = {}; for _, i in ipairs(on) do local b = math.floor(i / 8) + 1; t[b] = bit.bor(t[b] or 0, bit.lshift(1, i % 8)) end; local o = {}; for i = 1, n do o[i] = string.char(t[i] or 0) end; return table.concat(o) end
CATCH, RAN, RECAST = {}, {}, { abilities = { [87] = 60 * 95 }, spells = {} }
vana.gameui.catch = function(w, e, i, f) if not f then f, i = i, nil end; CATCH[#CATCH + 1] = { w = w, e = e, i = i, f = f }; return #CATCH end
vana.gameui.on = function(...) local id = vana.gameui.catch(...); CATCH[id].hears = true; return id end; vana.gameui.off = function(id) CATCH[id] = false end; vana.gameui.windows = function() local t = {}; for n in pairs(WIN) do t[#t + 1] = n end; return t end
function FIRE(w, e, i) e = ({ left = 'right', right = 'left' })[e] or e  -- (e is the key pressed: the game names these two the other way round)
    for n = 1, #CATCH do local c = CATCH[n]; if c and (c.w == w or (c.w == 'main_menu' and w == 'menuwind')) and c.e == e and (c.i == nil or c.i == i) then c.f({ menu = w, event = e, item = i }) end end end
vana.chat.run = function(l) RAN[#RAN + 1] = l end; vana.gamepad = { bindings = function() return { xinput = false, confirm = 1, cancel = 2 } end }
local now, E0 = 1797828000, 0x3C307D70
local function member(i, name, hp, max, mp, tp, extra)
    local m = { active = true, name = name, id = 100 + i, target_index = 0x400 + i, hp = hp, hp_max = max, hpp = math.floor(hp / max * 100), mp = mp, mpp = 80, tp = tp, zone = 107 }
    for k, v in pairs(extra or {}) do m[k] = v end; return m
end
local none = { active = false, target_index = 0 }
local party = { leader = 101, members = { member(1, 'Adventurer', 1263, 1290, 688, 1740), member(2, 'Aldric', 1842, 1842, 60, 3000),
    member(3, 'Mirelle', 517, 1117, 659, 420), member(4, 'Tovan', 210, 1190, 74, 1000), member(5, 'Sable', 978, 978, 493, 0), member(6, 'Wren', 1, 1, 0, 0, { zone = 230 }) } }
local at = { [0x401] = { 60, -190 }, [0x402] = { 72, -180 }, [0x403] = { 40, -200 }, [0x404] = { 66, -214 }, [0x405] = { 400, -190 } }
local foe = { [20] = { 95, -160 }, [21] = { 20, -140 }, [22] = { 110, -230 } }
vana.game = { recasts = function() return RECAST end, spells = function() return bits(128, { 1, 4, 144, 145, 220, 230, 245, 247, 252, 260, 275 }) end, abilities = function() return bits(224, { 96, 97, 98, 512 + 49, 512 + 51, 512 + 77, 512 + 35, 512 + 97, 1536 + 3 }) end,
    container = function(b) return b == 0 and { capacity = 81, [0] = { id = 65535, count = 9 }, [1] = { id = 4112, count = 3 }, [2] = { id = 500, count = 1 }, [3] = { id = 4112, count = 2 }, [4] = { id = 14672, count = 1 } } or {} end, equipment = function() return { [13] = { container = 0, index = 4 } } end,
    party = function() return party end, zoning = function() return false end, player_zone = function(z) return z end,
    target = function() return { active = true, index = 20, locked = true } end, world = function() return { server_time = now, weather = WX or 0 } end,
    player = function()
        local ids, ends = { 40, 41, 33, 43, 80, 94, 251, 3, 149, 253, 999 }, { 1520, 1490, 176, 142, 65, 170, 1700, 8, 54, 9000, 30 }
        local a, b = {}, {}
        for i = 1, 32 do a[i] = ids[i] or 255; b[i] = ids[i] and (now - E0 + ends[i]) * 60 % 4294967296 or 0 end
        return { main_job = JOB or 5, main_job_level = JOB and 34 or 42, sub_job = JOB and 1 or 3, sub_job_level = JOB and 17 or 21, exp = XP, exp_needed = 5600, limit_points = 0, merit_points = 0, hp_max = 1290, mp_max = 160, attack = 142, defense = 118, stats = { str = 39, dex = 29, vit = 34, agi = 24, int = 27, mnd = 26, chr = 22 }, stat_modifiers = { str = 3, dex = 16, vit = 1, agi = -2, int = 7, mnd = 0, chr = 5 }, status_icons = a, status_timers = b }
    end,
    entity = function(i)
        if i == 20 then return { name = 'Goblin Smithy', is_monster = true, claimed = true, hpp = 62, distance_yalms = 4.8 } end
        local p = at[i]; return p and { x = p[1], y = p[2], heading = -0.9, is_pc = i == 0x401 } end }
local ent = { GetSpawnFlags = function(_, i) return foe[i] and 0x10 or 0 end, GetHPPercent = function() return 100 end, GetRenderFlags0 = function() return 1 end,
    GetDistance = function() return 900 end, GetLocalPositionX = function(_, i) return foe[i][1] end, GetLocalPositionY = function(_, i) return foe[i][2] end }
AshitaCore = { GetMemoryManager = function() return { GetEntity = function() return ent end, GetCastBar = function() return { GetPercent = function() return PCT end } end } end }
local L = require('mist.lib')
L.load = function(f) local x = raw_open(dir .. '/' .. fix(f)); if not x then return nil end; x:close(); return { ptr = fix(f) } end
-- portraits: real files, in a pretend VanaCore folder (PORTRAITS), decoded by the renderer
local PF = require('mist.portrait'); PORTRAITS = os.getenv('PORTRAITS') or '/nonexistent'; DECODED = 0
vana.paths = vana.paths or {}; vana.paths.install = vana.paths.install or PORTRAITS
PF.dir = function() return PORTRAITS .. '/settings/addons/mistglass/portraits' end
PF.decode = function(d, w, h) DECODED = DECODED + 1; local n = os.tmpname(); local f = raw_open(n, 'wb'); f:write(d); f:close(); return { ptr = n, tw = w, th = h } end
function REALFS() vana.fs = {}
vana.fs.list = function(d, filter) assert(filter == '', 'the filter is a regular expression'); local t, p = {}, io.popen('ls "' .. d .. '" 2>/dev/null'); for l in p:lines() do t[#t + 1] = l end p:close(); return t end
vana.fs.exists = function(f) local x = raw_open(fix(f)); if x then x:close() end return x ~= nil end
vana.fs.create_dir = function(d) return os.execute('mkdir -p "' .. fix(d) .. '"') and true end; vana.fs.is_dir = function() return true end
vana.fs.write = function(f, b) local x = raw_open(fix(f), 'wb'); if not x then return nil, 'no' end x:write(b); x:close(); return true end
end
imgui.GetCursorScreenPos = function() return 700, 300 end; imgui.GetWindowDrawList = function() return dl end
require('mist.main'); require('mist.radio').found = true        -- (its songs are looked for in its own test)
for _, f in ipairs(h.load) do f() end
-- a party effects packet, as the server lays it out
local pk = { string.rep('\0', 4) }
for i = 2, 6 do
    local ids = ({ [2] = { 40, 41, 58 }, [3] = { 43, 42, 257 }, [4] = { 3, 13 } })[i] or {}
    local mask, low = 0, ''
    for j = 0, 31 do local v = ids[j + 1] or 255; if v > 255 then mask = mask + math.floor(v / 256) * 4 ^ j end; low = low .. string.char(v % 256) end
    pk[#pk + 1] = string.char(100 + i, 0, 0, 0) .. '\0\0\0\0' .. string.char(mask % 256) .. string.rep('\0', 7) .. low
end
for _, f in ipairs(h.packet_in) do f({ id = 0x076, data = table.concat(pk) }) end
assert(require('mist.hud').buffs[103][3] == 257, 'party effects over 255 are read wrong')
local function frame() for _, f in ipairs(h.present) do f() end; assert(UI.depth == 0 and UI.colors == 0 and UI.vars == 0, 'a window or style left open') end
local function hear(mode, s) for _, f in ipairs(h.text_in) do f({ mode = mode, message = s }) end end
hear(9, 'Wren : Anyone up for the Gusgen Mines run tonight?'); hear(14, '<Halden> Selling two stacks of fire crystals in Bastok, cheap.')
hear(121, 'Obtained: \30\2Mythril Ore\30\1.'); hear(13, '(Mirelle) Refresh is up. Pulling the next one when Tovan is healed.')
hear(28, 'Adventurer hits the Goblin Smithy for 238 points of damage.'); hear(29, 'The Goblin Smithy readies Bomb Toss.')
hear(28, 'Aldric uses Provoke. The Goblin Smithy is provoked.'); hear(12, 'Sable>> I can bring my white mage if you still need one, just give me a few minutes to get to the zone line.')
hear(131, 'Adventurer gains 212 experience points.'); hear(13, '(Aldric) nice, chain 4!'); hear(152, 'never shown')
local T = require('mist.chat')
local real, skipped = os.clock, 0
os.clock = function() return real() + skipped end
local function win(name, texts, cur, over)
    local rows, lines = {}, {}
    for i, t in ipairs(texts) do rows[i] = { id = i, text = over and '' or t, x = 10, y = i * 20, w = 100, h = 18, drawn = true, disabled = i == 5 }; lines[i] = { text = t, x = 14, y = i * 20 + 2, w = 50, h = 14 } end
    WIN[name] = { name = name, rows = rows, lines = lines, cursor = cur, focused = true, drawn = true }
end
local W, B = require('mist.menu'), require('mist.bars')
-- gear, and a camera
local I = vana.gamedata.items
local function gear(id, name, slots, level, mods, dmg, delay, jobs) I[id] = { name = name, category = 'armor', slots = slots, level = level, jobs = jobs or 256, races = 510, mods = mods, damage = dmg, delay = delay, description = name .. ', for the test.' } end
gear(100, 'Federation Scythe', 1, 34, { MP = 12 }, 53, 498); gear(101, 'Brass Zaghnal', 1, 25, { STR = 1 }, 40, 480); gear(102, 'Death Scythe', 1, 50, {}, 70, 500); gear(103, 'Magna Jerkin', 32, 30, { DEF = 28, VIT = 2 }); gear(104, 'Eisenplatte', 32, 29, { DEF = 34, STR = 2, VIT = 4, AGI = -3, HP = 10 })
gear(105, 'White Robe', 32, 10, {}, nil, nil, 8); gear(106, 'Empress Hairpin', 16, 24, { DEX = 3, AGI = 3 }); gear(107, 'Winged Boots +1', 256, 30, { DEF = 8, AGI = 3 }); gear(108, 'Zamburak +1', 4, 34, {}, 30, 280); gear(109, 'Courage Ring', 24576, 14, { STR = 2 }); gear(110, 'Magna Gauntlets', 64, 30, { DEF = 9 })
local function kit()
    local t = { capacity = 81 }; for i, id in ipairs({ 100, 101, 102, 103, 104, 105, 106, 107, 108, 109, 110 }) do t[i] = { id = id, count = 1 } end
    vana.game.container = function(b) return b == 0 and t or nil end
    WORN = { [0] = 1, [2] = 9, [4] = 7, [5] = 4, [6] = 11, [8] = 8, [13] = 10 }
    vana.game.equipment = function() local e = {}; for s2 = 0, 15 do e[s2] = { container = 0, index = WORN[s2] or 0 } end; return e end
    vana.packets.inject = function(incoming, id, d) assert(not incoming and id == 0x050 and #d == 8); WORN[d:byte(6)] = d:byte(5) ~= 0 and d:byte(5) or nil; SENT = (SENT or 0) + 1 end
    CAM = { on = false, have = false, hold = false }
    vana.camera = { state = function() return CAM end, free = function(on) CAM = { on = on, have = on, hold = false }; return on end, hold = function(on) CAM.hold = on end, set_pose = function(x, y, z, yaw, tilt) CAM.pose = { x, y, z, yaw, tilt }; return true end }
    vana.world = { to_screen = function(x, y, z) local p = CAM.pose; local d = math.sqrt((x - p[1]) ^ 2 + (y - p[3]) ^ 2); return 960, 540 + (z - p[2]) / d * 900, d end, visible = function() return true end }
    local ent = vana.game.entity; vana.game.entity = function(i) local e = ent(i); if e and i == 0x401 then e.z, e.race = -20, 3 end; return e end
end
local cmd, Y = h.command[1], require('mist.layout')
-- the game's macros, as its library gives them
FILES, PAGE = {}, { book = 0, page = 9 }
local MACROS = { [0] = { 'Souleat', { '/ja "Souleater" <me>', '/wait 1', '/ws "Spinning Scythe" <t>' } }, [1] = { 'Drain', { '/ma "Drain" <t>' } }, [2] = { 'Stun', { '/ma "Stun" <t>', '/p Stunning <t>!' } }, [10] = { 'Lastres', { '/ja "Last Resort" <me>' } }, [11] = { 'Potion', { '/item "Potion" <me>' } } }
PAGES = {}
local function pg() local n = PAGE.book * 10 + PAGE.page; PAGES[n] = PAGES[n] or {}; return PAGES[n] end
for i, m in pairs(MACROS) do pg()[i] = { name = m[1], lines = { m[2][1] or '', m[2][2] or '', m[2][3] or '', '', '', '' } } end
_G.T = function(t) return t end
package.loaded['ffxi.macros'] = { get_fsmacro = function() return 0x1000 end, get_name = function(i) return pg()[i] and pg()[i].name or '' end, get_line = function(i, j) return pg()[i] and pg()[i].lines[j + 1] or '' end,
    clear = function(i) pg()[i] = nil end, set = function(i, n, l) assert(#n <= 8 and #l == 6); for j = 1, 6 do assert(#l[j] <= 60) end; if NOTAKE then return end; pg()[i] = { name = n, lines = { unpack(l) } } end,
    set_book = function(b) PAGE.book = b end, set_page = function(p) PAGE.page = p end }
ashita = { memory = { read_uint32 = function(a) return a == 0x1000 + 0x1DBC and PAGE.page * 2 or a == 0x1000 + 0x1DC0 and PAGE.book or 0 end } }
vana.paths = { game = 'GAME', install = 'INST' }
vana.fs = { exists = function(p) return FILES[p] ~= nil end, create_dir = function() return true end, write = function(p, d) FILES[p] = d; return true end,
    list = function(d) local t = {}; for p in pairs(FILES) do local n = p:match('^GAME\\USER\\65\\([^\\]+)$'); if n and d == 'GAME\\USER\\65' then t[#t + 1] = n end end; return t end }
do local was = io.open; io.open = function(p, m) if FILES[p] then return { read = function() return FILES[p] end, close = function() end } end return was(p, m) end end
local GAME = raw_dofile('tests/windows.lua')
local function place_small() local d = store.data; d.scale = 0.72; d.map.x, d.map.y = -124, 50; d.party.x, d.party.y = -20, -186; d.status.x, d.status.y = 20, 110; d.target.y = 160; d.chat.y = -30; d.menu.ax, d.menu.ay, d.menu.x, d.menu.y = 0, 0.5, 20, 63 end
local MAIN = { 'Status', 'Equipment', 'Magic', 'Items', 'Synthesis', 'Abilities', 'Party', 'Trade', 'Search', 'Linkshell', 'RegionInfo', 'Map' }
if arg[2] == 'pane' then             -- pane <main row> <window> [window...]: those windows of the game, up together
    JOB = 8; place_small(); local bag = {}
    for i, n in ipairs({ 'Shall Shell', 'Blind', 'Harvester', 'Rikonodo', 'Holy Bolt', 'Brass Grip +1', 'Empress Hairpin', "Deimos's Cuirass", 'Magna Gauntlets', 'Magna M Chausses' }) do vana.gamedata.items[900 + i] = { name = n }; bag[i] = { id = 900 + i, count = 1 } end
    vana.game.container = function(b) return b == 0 and bag or nil end; L.item = function(d2, id, x, y, z) L.image(d2, 'menu/equipment', x, y, z, z, 1); return true end
    win('menuwind', MAIN, tonumber(arg[3])); skipped = 1; frame(); WIN = {}; for i = 4, #arg do WIN[arg[i]] = assert(GAME[arg[i]], arg[i]) end
    for i = 1, 40 do skipped = skipped + 0.05; frame() end; out('CUT'); frame(); return
end
if arg[2] == 'macros' then
    JOB = 8; place_small(); win('menuwind', MAIN, 6); skipped = 1; frame(); WIN = { mcrmenu = GAME.mcrmenu }; frame(); skipped = 1.5; frame(); FIRE('mcrmenu', 'select', 1); skipped = 1.8; frame()
    if arg[3] then for _, e in ipairs({ 'select', 'down', 'down', 'select', 'down', 'select', 'down', 'select' }) do FIRE('mcrmenu', e, 1); skipped = skipped + 0.1; frame() end end
    skipped = skipped + 1; frame(); out('CUT'); frame(); return
end
-- the game's map table as it lies in memory: zone, floor, scale, picture, corner
local function map_table(rows)
    local mem = {}
    local function put(at, v, n) for i = 0, n - 1 do mem[at + i] = math.floor(v / 256 ^ i) % 256 end end
    for i, r in ipairs(rows) do local b = 0x5000 + (i - 1) * 14; put(b, r[1], 2); put(b + 2, r[2], 1); put(b + 5, r[3] % 256, 1); put(b + 8, r[4], 2); put(b + 10, r[5] % 65536, 2); put(b + 12, r[6] % 65536, 2) end
    local was = ashita.memory
    local function get(at, n) local v = 0; for i = n - 1, 0, -1 do v = v * 256 + (mem[at + i] or 0) end return v end
    ashita.memory = { find = function(_, _, pat, off) return pat:sub(1, 6) == '8A0D??' and 0x4000 or 0 end, read_uint32 = function(a) return a == 0x401C and 0x5000 or was.read_uint32(a) end,
        read_uint8 = function(a) return get(a, 1) end, read_uint16 = function(a) return get(a, 2) end, read_int16 = function(a) local v = get(a, 2); return v >= 32768 and v - 65536 or v end }
end
WX = tonumber(os.getenv('WX') or 0); now = now + tonumber(os.getenv('LATER') or 0)
if arg[2] == 'minimap' then          -- minimap <zone> <x> <y> [game]: from the real files, a map pack's first
    local G, K = require('mist.gamemap'), os.getenv('XIFOREVER')
    G.list = arg[6] and {} or { K .. '/Ashita/polplugins/DATs/Remapster/' }; vana.paths.game = K .. '/Game/SquareEnix/FINAL FANTASY XI'
    local zone = tonumber(arg[3]); local id = G.files.zones[zone][0][1]
    map_table({ { zone, 0, 2, id - 5312, -256, -256 } }); for _, m in ipairs(party.members) do m.zone = zone end
    local dx, dy = tonumber(arg[4]) - 60, tonumber(arg[5]) + 190; for _, t in ipairs({ at, foe }) do for i, p in pairs(t) do t[i] = { p[1] + dx, p[2] + dy } end end
    L.texture = function(d) local n = os.tmpname(); local f = raw_open(n, 'wb'); f:write(d); f:close(); return { ptr = n } end
    place_small(); skipped = 1; frame(); out('CUT'); frame(); return
end
if arg[2] == 'bar' then place_small(); WIN = { mcr1long = { name = 'mcr1long', drawn = true, focused = true, cursor = 4 } }; skipped = 1; frame(); out('CUT'); frame(); return end
if arg[2] == 'log' then              -- log [picked|full|buff]
    place_small(); skipped = 1; frame(); for i = 1, 60 do T.add(({ 5, 6, 1, 20, 121, 4 })[i % 6 + 1], ({ '(Mirelle) ready when you are ', '<Tovan> anyone up for a run later? ', 'Sable : selling Fire Crystals ', 'Aldric hits the Goblin Smithy for 91 points of damage. ', 'You find a Beehive Chip on the Goblin Smithy. ', 'Wren>> on my way, two minutes ' })[i % 6 + 1] .. i) end
    local n = ({ picked = 'logwindo', full = 'fulllog', buff = 'buff' })[arg[3]]; WIN = { [n] = { name = n, focused = true, cursor = 5 } }
    for _ = 1, 8 do skipped = skipped + 0.1; frame() end; out('CUT'); frame(); return
end
if arg[2] == 'child' then
    JOB = 8; local d = store.data
    d.scale = 0.72; d.map.x, d.map.y = -124, 50; d.party.x, d.party.y = -20, -186; d.status.x, d.status.y = 20, 110; d.target.y = 160; d.chat.y = -30; d.menu.ax, d.menu.ay, d.menu.x, d.menu.y = 0, 0.5, 20, 63
    win('menuwind', { 'Status', 'Equipment', 'Magic', 'Items', 'Synthesis', 'Abilities', 'Party', 'Trade', 'Search', 'Linkshell', 'RegionInfo', 'Map' }, 1); skipped = 1; frame(); WIN = {}
    win('statcom2', { 'Profile', 'JobLevels', 'MasterLevels', 'CombatSkl.', 'MagicSkl.', 'CraftSkl.', 'Currencies', 'Currencies2', 'Unity', 'Play Time' }, 2); frame(); skipped = 2; frame(); out('CUT'); frame(); return
end
if arg[2] == 'equip' then
    kit(); JOB = 8; store.data.scale = 0.72; win('menuwind', { 'Status', 'Equipment', 'Magic' }, 2); skipped = 1; frame(); FIRE('menuwind', 'select', 2); skipped = 1.2; frame(); if arg[3] == 'pick' then FIRE('menuwind', 'right', 2); FIRE('menuwind', 'down', 2); FIRE('menuwind', 'down', 2); FIRE('menuwind', 'select', 2); FIRE('menuwind', 'down', 2) end
    do local G = require('mist.locks'); G.known, G.mask = true, 1 + 32 + 2 ^ 13 end   -- (as with auto-gear: three slots locked)
    if arg[3] == 'pick' then FIRE('menuwind', 'cancel', 2); local Q2 = require('mist.equip'); Q2.open.list = nil; FIRE('menuwind', 'select', 2) end
    for i = 1, 80 do skipped = skipped + 0.02; frame() end; out('CUT'); frame(); return
end
if arg[2] == 'lists' then
    JOB = 8; local d = store.data
    d.scale = 0.72; d.map.x, d.map.y = -124, 50; d.party.x, d.party.y = -20, -186; d.status.x, d.status.y = 20, 110; d.target.y = 160; d.chat.y = -30; d.menu.ax, d.menu.ay, d.menu.x, d.menu.y = 0, 0.5, 20, 63
    win('playermo', { 'Attack', 'Magic', 'Abilities', 'Items', 'Trade', 'Check' }, arg[3] == 'magic' and 2 or 3); skipped = 1; frame()
    local id = arg[3] == 'magic' and 2 or 3; FIRE('playermo', 'select', id); frame()
    if arg[3] ~= 'magic' then FIRE('playermo', 'select', id); FIRE('playermo', 'down', id) end
    frame(); skipped = 2; frame(); out('CUT'); frame(); return
end
if arg[2] == 'small' then
    local d = store.data
    d.scale = 0.72; d.map.x, d.map.y = -124, 50; d.party.x, d.party.y = -20, -186; d.status.x, d.status.y = 20, 110; d.target.y = 160; d.chat.y = -30
    win('playermo', { 'Attack', 'Magic', 'Abilities', 'Items', 'Trade', 'Check' }, 2); WIN.helpwind = { lines = { { text = 'Cast magic spells.', x = 1, y = 1 } } }
    skipped = 1; frame(); hear(50, 'Adventurer starts casting Cure IV on Tovan.'); frame(); PCT = 0.3; frame(); PCT = 0.62; for i = 1, 20 do skipped = skipped + 0.05; frame() end; out('CUT'); frame(); return
end
if arg[2] == 'atlas' then            -- atlas [areas|near]
    vana.gamedata.zones = setmetatable({}, { __index = function(_, z) return { name = z == 107 and 'South Gustaberg' or 'Area number ' .. z } end })
    place_small(); store.data.menu.atlas = true; win('menuwind', MAIN, 12); skipped = 1; frame(); FIRE('menuwind', 'select', 12); skipped = 1.2; frame()
    if arg[3] == 'areas' then for _ = 1, 4 do FIRE('menuwind', 'down', 12) end; FIRE('menuwind', 'select', 12) elseif arg[3] == 'near' then for _ = 1, 4 do FIRE('menuwind', 'right', 12) end end
    for i = 1, 60 do skipped = skipped + 0.02; frame() end; out('CUT'); frame(); return
end
-- what the slot windows need to know: the bag's names, and the packets of a trade and the delivery box
local function goods()
    local bag = {}
    for i, n in ipairs({ 'Meat Mithkabob', 'Shall Shell', 'Harvester', 'Sole Sushi', 'Squid Sushi', 'Tuna Sushi', 'Pea Soup' }) do vana.gamedata.items[900 + i] = { name = n }; bag[i] = { id = 900 + i, count = 1 } end
    vana.game.container = function(b) return b == 0 and bag or nil end
end
local function sent(id, d) for _, f in ipairs(h.packet_out or {}) do f({ id = id, data = d }) end end
local function came(id, d) for _, f in ipairs(h.packet_in) do f({ id = id, data = d }) end end
local function parcel(box, slot, id) return '\75\44\0\0\6' .. string.char(box, slot) .. ('\0'):rep(13) .. 'Mirelle' .. ('\0'):rep(21) .. string.char(id % 256, math.floor(id / 256)) .. ('\0'):rep(38) end
-- an auction house to talk to: the real item list, made-up stock, and the server's side of the packets
local function market()
    local N, H = require('mist.ahnet'), require('mist.auction')
    vana.gamedata.items = {}
    for n = 0, 7 do local ok, t = pcall(raw_dofile, GD .. 'items_' .. n .. '.lua'); if ok then for id, i in pairs(t) do vana.gamedata.items[id] = i end end end
    local lists, asks = {}, {}
    N.list = function(cat, tell) asks[#asks + 1] = cat; local t = {}; for id, i in pairs(vana.gamedata.items) do if i.ah == cat then t[#t + 1] = { id = id, one = id % 4, many = (i.stack or 1) > 1 and id % 3 or 0 } end end; lists[#lists + 1] = function() tell(t) end end
    N.sales = function(id, stack, tell) local t = {}; for i = 1, 10 do t[i] = { price = (stack and 9000 or 800) + (i * 37) % 11 * 20, date = now - i * 9000, seller = 'Aldric', buyer = i % 2 == 0 and 'Mirelle' or 'Tovan' } end; lists[#lists + 1] = function() tell(t) end end
    N.tick = function() local f = table.remove(lists, 1); if f then f() end end
    local sent = {}
    vana.packets.inject = function(incoming, id, d) assert(not incoming and id == 0x04E and #d == 60); sent[#sent + 1] = d end
    vana.game.container = function(b) return b == 0 and { capacity = 81, [0] = { id = 65535, count = 184250 }, [1] = { id = 4112, count = 12, index = 1 }, [2] = { id = 16385, count = 1, index = 2, flags = 5 }, [3] = { id = 17440, count = 1, index = 3 }, [4] = { id = 4096, count = 7, index = 4 } } or {} end
    return H, N, sent, asks
end
local function reply(t) local b = {}; for i = 0, 59 do b[i] = 0 end; b[0] = 0x4C; for at, v in pairs(t) do local n = type(v) == 'table' and v[2] or 1; v = type(v) == 'table' and v[1] or v; for i = 0, n - 1 do b[at + i] = math.floor(v / 256 ^ i) % 256 end end; local s = {}; for i = 0, 59 do s[i + 1] = string.char(b[i]) end; local d, kept = table.concat(s), nil; for _, f in ipairs(h.packet_in) do if f({ id = 0x04C, data = d }) then kept = true end end; return kept end
if arg[2] == 'auction' then          -- auction [search|sell|sure]
    JOB = 8; place_small(); local H = market(); L.item = function(d2, id, x, y, z) L.image(d2, 'menu/equipment', x, y, z, z, 1); return true end
    skipped = 1; frame(); reply({ [4] = 2 }); for i = 1, 45 do skipped = skipped + 0.05; frame() end
    local q = H.open; if arg[3] == 'sell' then H.act('down'); H.act('select') elseif arg[3] == 'search' then q.find[1] = 'potion'; q.stale = true else q.group, q.cat, q.stale = 1, 3, true end
    for i = 1, 20 do skipped = skipped + 0.05; frame() end; q.side, q.at = 'list', arg[3] == 'sell' and 1 or 4; H.act('select'); for i = 1, 20 do skipped = skipped + 0.05; frame() end
    if arg[3] == 'sure' then q.line = 3; H.act('select'); frame() end
    out('CUT'); frame(); return
end
if arg[2] == 'win' then              -- win <window> [window...]: recorded windows, nothing else open
    JOB = 8; place_small(); goods(); L.item = function(d2, id, x, y, z) L.image(d2, 'menu/equipment', x, y, z, z, 1); return true end
    skipped = 1; frame(); for i = 3, #arg do WIN[arg[i]] = assert(GAME[arg[i]], arg[i]) end; frame()
    sent(0x034, '\52\6\0\0\1\0\0\0' .. string.char(902 % 256, 3, 24, 1)); for i = 0, 5 do came(0x04B, parcel(1, i, 901 + i)) end
    require('mist.slots').ids.handover[1] = 903
    for i = 1, 40 do skipped = skipped + 0.05; frame() end; out('CUT'); frame(); return
end
if arg[2] == 'update' then           -- update [working|failed]: the new version window
    local U = require('mist.update'); place_small(); skipped = 1; frame()
    U.found = { version = '0.9.0', notes = { 'A message in the game when a new version is out, with a button that installs it.', 'Updates fetch only the files that changed and keep your settings.', 'Shops in glass.' }, files = {} }
    U.state, U.shown, U.note, U.part = arg[3] or 'found', true, arg[3] == 'failed' and 'a file could not be fetched' or 'Fetching 3 of 7', 0.45
    for i = 1, 20 do skipped = skipped + 0.05; frame() end; out('CUT'); frame(); return
end
if arg[2] == 'prestige' then         -- prestige [page|name|new]: the Prestige server add-on's lines, from its real settings
    place_small(); skipped = 1; frame()
    local S2 = raw_dofile(os.getenv('PRESTIGE_SETTINGS') or '../xi-prestige/mod/files/prestige/lua/prestige_settings.lua')
    local PR = require('mist.prestige')
    for _, name in ipairs(PR.JOBS) do
        for _, b in ipairs(S2.BONUSES[name]) do hear(1, ('[MG:P]J|%s|%s|%s'):format(name, b[2], table.concat(b[3], ','))) end
        hear(1, ('[MG:P]C|%s|%s'):format(name, S2.CAPSTONES[name][3]))
    end
    hear(1, '[MG:P]R|1|0,0,0,0,0,2,0,5,0,0,0,0,0,1,0,0,0,0|1,7,1,1,1,75,1,12,1,1,1,1,1,75,1,1,1,1|1,3,5,8,12|75|1,3,6,10,18|8|2840|8,6,5,4,3|20')
    local ent2 = vana.game.entity; vana.game.entity = function(i) local e = ent2(i); if e and i == 0x401 then e.name, e.name_x, e.name_top, e.name_bottom = 'Adventurer', 960, 470, 488 end; return e end
    hear(1, ('[MG:P]H|DRK|%d,%d,%d,%d,%d|11520,9000,8100,7700,0|7700|3125'):format(os.time() - 86400 * 9, os.time() - 86400 * 6, os.time() - 86400 * 4, os.time() - 86400 * 2, os.time() - 3600))
    if arg[3] == 'page' then PR.show(); PR.open.row = 8 end
    if arg[3] == 'new' then hear(1, '[MG:P]NEW|DRK|5|3') end
    if arg[3] == 'done' then hear(1, '[MG:P]DONE|DRK|5|7700|7700') end
    for i = 1, 12 do skipped = skipped + 0.05; frame() end; out('CUT'); frame(); return
end
if arg[2] == 'edit' then TYPED = '/p Careful, there are two more around the corner'; store.data.map.round = true; assert(cmd({ command = '/mist edit' })); skipped = 1; frame(); skipped = 1.7; frame(); return end
skipped = 1; frame()
assert(V.party_list and V.target_window and V.status_icons, 'the game windows are not hidden')
if arg[2] == 'radio' then        -- radio [own]: a song playing
    local RD = require('mist.radio'); RD.mci = function(c) return c:match('length$') and '231000' or c:match('position$') and '83000' or c:match('mode$') and 'playing' or '' end
    RD.found, RD.albums = true, { { id = 'A', name = "Straight Outta Vana'diel", n = 1 } }; RD.songs = { a = { id = 'a', path = 'x', title = 'Moogle Frequency', artist = 'J-NULL × NOX', album = "Straight Outta Vana'diel", of = 'A' } }
    vana.packets.inject = function() end
    if arg[3] then store.data.scale = 0.68 end
    RD.play(store.data.radio); skipped = 2; frame(); out('CUT'); frame(); return
end
if arg[2] == 'cooldowns' then        -- cooldowns [own]: used skills, at the default places or at 72% with moved pieces
    package.loaded['mist.cooldowns'].fresh()
    vana.gamedata.status_effects = raw_dofile(GD .. 'status_effects.lua'); JOB = 8
    if arg[3] then local d = store.data; d.scale = 0.72; d.map.x, d.map.y, d.map.scale = -124, 50, 1.05; d.party.x, d.party.y = -20, -186; d.target.y = 180; d.chat.x, d.chat.y = 30, -11 end
    vana.game.abilities = function() return bits(224, { 512 + 35, 512 + 31, 512 + 49, 512 + 51, 512 + 23 }) end
    RECAST = { abilities = { [5] = 60 * 30, [1] = 60 * 300, [0] = 60 * 7200, [87] = 60 * 25 }, spells = { [252] = 60 * 45 } }; skipped = 1; frame(); skipped = 24; RECAST = { abilities = { [5] = 60 * 7, [1] = 60 * 277, [0] = 60 * 7177, [87] = 60 }, spells = { [252] = 60 * 22 } }; frame()
    skipped = 25.2; RECAST = { abilities = { [5] = 60 * 5.8, [1] = 60 * 275.8, [0] = 60 * 7175 }, spells = { [252] = 60 * 21 } }; frame(); out('CUT'); frame(); return
end
-- a landed move, as the server packs it (0x028)
function ACTION(kind, id, target, msg, chain)
    local b = {}
    local function put(v, n) for i = 0, n - 1 do b[#b + 1] = math.floor(v / 2 ^ i) % 2 end end
    put(0, 40); put(103, 32); put(1, 6); put(0, 4); put(kind, 4); put(id, 32); put(0, 32); put(target, 32); put(2, 4)
    for i = 1, 2 do
        put(0, 27); put(321, 17); put(i == 1 and msg or 0, 10); put(0, 31); put(i == 1 and chain and 1 or 0, 1)
        if i == 1 and chain then put(5, 6); put(1, 4); put(99, 17); put(chain, 10) end
        put(i == 1 and 1 or 0, 1); if i == 1 then put(3, 34) end
    end
    put(0, 64); local s = {}
    for i = 1, #b - 7, 8 do local v = 0; for j = 0, 7 do v = v + b[i + j] * 2 ^ j end s[#s + 1] = string.char(v) end
    for _, f in ipairs(h.packet_in) do f({ id = 0x028, data = table.concat(s) }) end
end
MOB = 0x1000000 + 77
local target0 = vana.game.target; vana.game.target = function() local t = target0(); t.id = MOB; return t end
if arg[2] == 'chain' then            -- chain [own|open|last]: a skillchain on the target
    local d = store.data
    vana.game.abilities = function() return bits(224, { 32, 34, 35, 37, 38, 40, 41, 42 }) end
    if arg[3] == 'own' then d.scale = 0.68; d.target.y = 190; d.chain = nil; package.loaded['mist.layout'].fill(d); d.status.ax, d.status.x, d.status.y = 0.5, 28, 70; d.help.x, d.help.y = 0, 190 end
    ACTION(3, 42, MOB, 185); skipped = 2.4
    if arg[3] ~= 'open' then skipped = 5; ACTION(3, arg[3] == 'last' and 168 or 40, MOB, 185, arg[3] == 'last' and 288 or 293); skipped = 9.2 end
    frame(); out('CUT'); frame(); return
end
if arg[2] == 'portrait' then         -- portrait [own|low]: the corner, at the default places or at 72% with moved pieces
    local d = store.data; JOB = 8; REALFS(); PF.refresh(); vana.gamedata.jobs[1] = { short = 'WAR' }
    if arg[3] then d.scale = 0.72; d.map.x, d.map.y, d.map.scale = -124, 50, 1.05; d.party.x, d.party.y = -20, -186; d.target.y = 180; d.chat.x, d.chat.y = 30, -11; d.status.ax, d.status.x, d.status.y = 0.5, -102, 70; d.help.x, d.help.y = 0, 100 end
    local c0 = vana.game.container; vana.game.container = function(b) local r = c0(b); if b == 0 then r[0] = { id = 65535, count = 1284630 } end return r end
    if arg[3] == 'low' then party.members[1].hp, party.members[1].hpp, party.members[1].tp = 212, 16, 2350 end
    if arg[4] == 'menu' then WIN = {}; place_small(); win('menuwind', MAIN, 6) end
    skipped = 1; for i = 1, 40 do skipped = skipped + 0.1; frame() end out('CUT'); frame(); return
end
if arg[2] ~= 'test' then return end
out = function() end
assert(cmd({ command = '/mist' }) and not cmd({ command = '/mistake' }) and not cmd({ command = '/echo /mist' }), 'commands')
frame()
cmd({ command = '/mist target' }); assert(not store.data.target.on and not V.target_window, 'turning a piece off gives the game its own back')
cmd({ command = '/mist target' }); assert(V.target_window)
-- moving: from bottom right to near the top left, then a bigger screen keeps the corner
local D = store.data
cmd({ command = '/mist edit' }); frame()
local x, y = Y.box(D, 'party', 1920, 1080)
UI.drag = { 'party', -x + 43, -y + 57 }; frame(); frame(); UI.drag = nil; frame()
local x2, y2 = Y.box(D, 'party', 1920, 1080)
assert(math.abs(x2 - 40) < 1 and math.abs(y2 - 60) < 1 and D.party.ax == 0 and D.party.ay == 0 and saves > 0, 'dragging: ' .. x2 .. ',' .. y2)
local x3, y3 = Y.box(D, 'party', 3840, 2160); assert(math.abs(x3 - 80) < 2 and math.abs(y3 - 120) < 2, 'another resolution')
UI.drag = { 'map', 5000, 5000 }; frame(); UI.drag = nil; frame()
local mx, my, mw, mh = Y.box(D, 'map', 1920, 1080); assert(mx + mw <= 1920.5 and my + mh <= 1080.5, 'kept on the screen')
assert(T.lines[3].text == 'Obtained: Mythril Ore.' and T.lines[4].kind == 'party' and #T.lines == 11 - 1, 'chat lines ' .. #T.lines)
assert(V.chat_log and V.chat_input); cmd({ command = '/mist chat' }); assert(not V.chat_log); cmd({ command = '/mist chat' })
cmd({ command = '/mist edit' }); for i = 1, 60 do hear(28, 'Battle line ' .. i .. ' ' .. ('word '):rep(i % 30)) end
hear(9, ('x'):rep(700)); hear(9, ('\227\129\130'):rep(300)); frame()
UI.over, UI.wheel = 'Mistglass chat', 1; for i = 1, 200 do frame() end; assert(T.scroll > 20 and T.scroll < 400, 'scrolling stops at the oldest line: ' .. T.scroll)
UI.wheel = -1; for i = 1, 200 do frame() end; assert(T.scroll == 0); UI.wheel = 0
local cx, cy = Y.box(D, 'chat', 1920, 1080); UI.click = { cx + 44 + 110 * 4 + 20, cy + 10 }; frame(); assert(T.tab == 5, 'clicking a tab'); UI.click, UI.over = nil, nil
T.tab = 1; TYPED = ('long '):rep(60); frame(); TYPED = nil; cmd({ command = '/mist edit' }); frame()
D.version, D.outline, D.party.icons = nil, 0.62, 9; frame(); assert(D.outline == 1 and D.party.icons == 6, 'old settings moved to the new look')
UI.over, UI.wheel = 'Mistglass move map', 1; frame(); UI.over, UI.wheel = nil, 0; assert(math.abs(D.map.scale - 1.05) < 0.001, 'wheel')
UI.set = { ['Opacity##alpha'] = 50 }; frame(); UI.set = {}; assert(D.party.alpha == 0.5 and D.map.alpha == 0.5, 'sliders')
UI.popup, UI.press = true, { ['Yes, reset'] = true }; frame(); UI.popup, UI.press = false, {}
assert(D.party.alpha == 1 and D.party.ax == 1 and D.map.scale == 1, 'reset')
D.party.icons, D.map.zone = nil, nil; frame(); assert(D.party.icons == 6 and D.map.zone == true, 'old settings filled in')
for _, n in ipairs({ 'tp', 'grow_up' }) do D.party[n] = false end; D.party.icons = 0; D.status.right = true; D.map.cone = false; D.target.percent = false; frame()
-- menus: words from the buttons or from what was written; the mouse; a window that can't be read goes back to the game
win('playermo', { 'Attack', 'Magic' }, 2, true); assert(not V.playermo); frame(); assert(V.playermo, 'hidden once it can be read'); assert(W.up.playermo.rows[2].text == 'Magic' and W.up.playermo.rows[2].cursor); frame()
Y.edit = false; Y.reset(D); local mx, my, mw, mh, mk = Y.box(D, 'menu', 1920, 1080); UI.over, UI.click = 'Mistglass menu', { mx + 50, my + mh - 22 - 60 }; frame(); assert(PRESSED == 'playermo1', tostring(PRESSED)); UI.over, UI.click = nil, nil
local many = {}; for i = 1, 30 do many[i] = 'Row ' .. i end; win('menuwind', many, 29); WIN.playermo = nil; frame()
assert(W.up.menuwind.rows[29].cursor)
-- buttons in another order than their numbers: ours stand as the game's do
WIN.menuwind = { name = 'menuwind', cursor = 3, focused = true, drawn = true, rows = { { id = 1, text = 'C', x = 10, y = 60, w = 90, h = 18, drawn = true }, { id = 2, text = 'A', x = 10, y = 20, w = 90, h = 18, drawn = true }, { id = 3, text = 'B', x = 10, y = 40, w = 90, h = 18, drawn = true }, { id = 4, text = 'Hidden', x = 10, y = 80, w = 90, h = 18 } } }
frame(); local r = W.up.menuwind.rows; assert(#r == 3 and r[1].text == 'A' and r[2].cursor and r[3].text == 'C', 'screen order')
-- words only; then nothing at all: the game's own window comes back, and ours returns when it can be read again
WIN.playermo = { name = 'playermo', cursor = 2, drawn = true, focused = true, rows = {}, lines = { { text = 'Magic', x = 5, y = 40, h = 14 }, { text = 'Attack', x = 5, y = 20, h = 14 } } }
frame(); assert(W.up.playermo.rows[1].text == 'Attack' and W.up.playermo.rows[2].cursor)
WIN.playermo.lines = {}; frame(); skipped = skipped + 0.6; frame(); assert(not V.playermo and not W.up.playermo, 'given back')
win('playermo', { 'Attack' }, 1); frame(); assert(V.playermo and W.up.playermo); WIN.playermo.closing = true; frame(); assert(not W.up.playermo); WIN = {}; frame(); assert(not W.up.menuwind)
-- the Action Menu's buttons keep fixed names: what's written on them counts
Y.reset(D); JOB = 8
WIN = { playermo = { name = 'playermo', cursor = 3, count = 3, focused = true, drawn = true, rows = { { id = 1, text = 'Chat', x = 37, y = 949, w = 88, h = 16 }, { id = 2, text = 'Abilities', x = 37, y = 965, w = 88, h = 16 }, { id = 3, text = 'Magic', x = 37, y = 981, w = 88, h = 16 }, { id = 4, text = 'Items', x = 37, y = 997, w = 88, h = 16 } },
    lines = { { text = 'Attack', x = 41, y = 949, h = 14 }, { text = 'Magic', x = 42, y = 966, h = 14 }, { text = 'Abilities', x = 42, y = 982, h = 14 } } } }
frame(); r = W.up.playermo.rows; assert(#r == 3 and r[1].text == 'Attack' and r[2].text == 'Magic' and r[3].text == 'Abilities' and r[3].cursor, 'written words win')
-- its lists: abilities (three kinds), one on its timer, back, and out
local S = require('mist.list')
local function names() local t = {}; for _, x in ipairs(S.open.cat and S.open.cats[S.open.cat].rows or S.open.cats) do t[#t + 1] = x.name end; return table.concat(t, ',') end
FIRE('playermo', 'select', 1); assert(not S.open); FIRE('playermo', 'select', 3); assert(S.open and names() == 'Job Abilities,Weapon Skills,Job Traits', names()); frame()
FIRE('playermo', 'select', 3); assert(names() == 'Berserk,Last Resort,Weapon Bash,Souleater' or names():find('Last Resort'), names()); assert(not names():find('Phantom')); frame()
local function to(n) for i = 1, 40 do local l = S.open.cat and S.open.cats[S.open.cat].rows or S.open.cats; if l[S.open.at].name == n then return end; FIRE('playermo', 'down', 3) end; error('no ' .. n .. ' in ' .. names()) end
to('Last Resort'); FIRE('playermo', 'select', 3); assert(S.open and not S.pending, 'on its timer: not used')
local function key(down) local took; for _, f in ipairs(h.key) do took = f(0x1B, down and 1 or 0x80000001 - 4294967296) or took end return took end
skipped = skipped + 0.3; frame(); assert(key(true) and S.open and not S.open.cat, 'cancel steps back'); assert(key(true), 'held: still ours'); key(false); skipped = skipped + 0.2
to('Weapon Skills'); FIRE('playermo', 'select', 3); to('Slice'); party.members[1].tp = 1740; FIRE('playermo', 'select', 3); assert(not S.open and PRESSED == 'playermonil' or S.pending, 'used'); 
WIN.playermo.closing = true; skipped = skipped + 0.2; frame(); assert(RAN[1] == '/ws "Slice" <t>', tostring(RAN[1])); frame(); assert(#RAN == 1)
assert(not key(true), 'nothing open: the game has its cancel key'); key(false)
-- magic: only what this job can cast at this level, straight to the list when there's one kind
WIN.playermo.closing = nil; skipped = skipped + 0.3; frame(); FIRE('playermo', 'select', 2); assert(S.open and S.open.cat == 1, 'one kind'); assert(not names():find('Cure') and names():find('Drain') and not names():find('Fire II'), names()); print('DRK 34 magic: ' .. names())
skipped = skipped + 0.3; frame(); do local took; for _, f in ipairs(h.dinput_button) do took = f({ button = 50, state = 128 }) or took; f({ button = 50, state = 0 }) end; assert(took) end; skipped = skipped + 0.2; assert(not S.open, 'pad cancel closes')
FIRE('playermo', 'select', 2); to('Drain')
-- the press reaches the list and the row under it: used once, not opened again; the menu refuses to close twice, and nothing is cast until it has
local refuse, real_press = 2, vana.gameui.press
vana.gameui.press = function(w, r, e) if e == 'cancel' then if refuse > 0 then refuse = refuse - 1; return false, "isn't taking keys now" end; WIN[w].closing = true end; return real_press(w, r, e) end
do local hit = {}; for n = #CATCH, 1, -1 do local c = CATCH[n]; if c and c.w == 'playermo' and c.e == 'select' and (c.i == nil or c.i == 2) then hit[#hit + 1] = c.f end end; assert(#hit >= 2); for _, f in ipairs(hit) do f({ item = 2 }) end end
assert(not S.open and S.pending, 'used, and stays closed'); for i = 1, 2 do skipped = skipped + 0.02; frame(); assert(S.pending and not WIN.playermo.closing and #RAN == 1, 'refused: asked again') end
skipped = skipped + 0.02; frame(); assert(WIN.playermo.closing, 'told to close'); frame(); vana.gameui.press = real_press; assert(not S.pending); WIN.playermo.closing = nil; skipped = skipped + 0.3; frame(); assert(RAN[2] == '/ma "Drain" <t>', tostring(RAN[2]))
-- items; the menu moved to any corner keeps its list on the screen; the menu gone takes the list with it
WIN.playermo.lines[1].text = 'Items'; frame(); FIRE('playermo', 'select', 1); assert(names() == 'Potion,Warp Ring' and S.open.cats[1].rows[1].count == 5, names())
for _, c in ipairs({ { 0, 0 }, { 1, 0 }, { 1, 1 }, { 0, 1 } }) do D.menu.ax, D.menu.ay, D.menu.x, D.menu.y = c[1], c[2], 0, 0; local seen; out = function(k, t, a, b, e, f) if k == 'IMG' and tostring(t):find('glass/frame') then seen = { a, b, e, f } end end; skipped = skipped + 1; frame(); assert(S.open and seen, 'drawn'); assert(seen[1] >= -45 and seen[2] >= 0 and seen[3] <= 1965 and seen[4] <= 1081, table.concat(seen, ' ')) end
out = function() end; WIN = {}; for i = 1, 6 do skipped = skipped + 0.2; frame() end; assert(not S.open, 'closed with the menu'); local live = 0; for i = 1, #CATCH do if CATCH[i] and CATCH[i].w ~= 'mcrmenu' and not CATCH[i].hears then live = live + 1 end end; assert(live == 0, 'no key kept from the game: ' .. live)
-- as the real game does it: the lit row's letters come back wrong, a press arrives a frame late, and the words go for a moment
local function press_late(w, id, meanwhile)
    local hit = {}; for n = 1, #CATCH do local c = CATCH[n]; if c and c.w == w and c.e == 'select' and (c.i == nil or c.i == id) then hit[#hit + 1] = n end end
    assert(#hit > 0, 'the press is ours'); meanwhile(); frame(); for _, n in ipairs(hit) do if CATCH[n] then CATCH[n].f({ item = id }) end end
end
local function act(a, b, c) WIN.playermo = { name = 'playermo', cursor = 2, count = 3, focused = true, drawn = true, rows = { { id = 1, text = 'Chat', x = 37, y = 965, w = 88, h = 16 }, { id = 2, text = 'Abilities', x = 37, y = 981, w = 88, h = 16 }, { id = 3, text = 'Magic', x = 37, y = 997, w = 88, h = 16 } },
    lines = { { text = a, x = 41, y = 965, h = 14 }, { text = b, x = 42, y = 982, h = 14 }, { text = c, x = 42, y = 998, h = 14 } } } end
act('Attack', 'Magc', 'Abilities'); skipped = skipped + 1; frame(); assert(W.up.playermo.rows[2].text == 'Magic', W.up.playermo.rows[2].text)
press_late('playermo', 2, function () act('Attack', 'Maglc', 'Abilities') end); assert(S.open and S.open.kind == 'magic', 'garbled letters'); for i = 1, 5 do skipped = skipped + 0.1; frame() end; assert(S.open, 'stays open')
WIN.playermo.lines = {}; frame(); assert(S.open, 'words gone for a frame'); act('Attack', 'Magic', 'Abilities'); frame(); S.close(); skipped = skipped + 1; frame()
press_late('playermo', 3, function () WIN.playermo.lines = {} end); assert(S.open and S.open.kind == 'abilities', 'words gone as it is pressed'); S.close(); WIN = {}; for i = 1, 4 do skipped = skipped + 0.3; frame() end
-- the main menu: its own names, and what it opens stands against its right side while it waits on the left
local function main_menu(garble) local n = { 'Status', 'Equipment', 'Magic', 'Items', 'Abilities', 'RegionInfo' }; local t = { name = 'menuwind', cursor = 5, count = 6, focused = true, drawn = true, rows = {}, lines = {} }
    for i, x in ipairs(n) do t.rows[i] = { id = i, text = x, x = 1808, y = 38 + i * 16, w = 88, h = 16, drawn = true }; t.lines[i] = { text = garble and 'M?gicc' or x, x = 1812, y = 39 + i * 16, h = 14 } end; WIN.menuwind = t end
main_menu(true); frame(); assert(W.up.menuwind.rows[3].text == 'Magic' and W.up.menuwind.rows[6].text == 'Region Info', 'its own names')
press_late('menuwind', 5, function () main_menu(false) end); assert(S.open and S.open.kind == 'abilities', 'from the main menu'); S.close(); frame()
local function sub(name, texts) WIN = { [name] = { name = name, cursor = 1, count = #texts, focused = true, drawn = true, rows = {}, lines = {} } }; for i, x in ipairs(texts) do WIN[name].rows[i] = { id = i, text = x, x = 1808, y = 38 + i * 16, w = 88, h = 16, drawn = true }; WIN[name].lines[i] = { text = x, x = 1812, y = 39 + i * 16, h = 14 } end end
local function frames() local t = {}; out = function(k, p, a, b, c) if k == 'IMG' and tostring(p):find('glass/plaque') then t[#t + 1] = { a, c } end end; frame(); out = function() end; return t end
sub('statcom2', { 'Profile', 'JobLevels', 'CombatSkl.', 'Mouse?Cam.' }); frame(); assert(V.statcom2 and W.up.statcom2.rows[3].text == 'Combat Skills' and W.up.statcom2.rows[4].text == 'Mouse / Camera'); assert(#frames() == 6, 'both drawn: ' .. #frames())
sub('prty1', { 'Seek Party', 'Find Member', 'Request' }); for i = 1, 4 do skipped = skipped + 0.25; frame() end; assert(W.CHILDREN.prty1 and V.prty1 and W.up.prty1, 'a new plain list is taken in')
do assert(D.learned and D.learned.prty1, 'remembered'); assert(V.searchma and V.region and V.menuwind and V.playermo, 'hidden before they open')
    local n0 = W.root and W.root.name; assert(n0 == 'menuwind'); WIN = {}; frame(); assert(W.root, 'it waits between two menus'); main_menu(); frame(); assert(W.up.menuwind.born == 0, 'back without sliding in'); sub('prty1', { 'Seek Party', 'Find Member', 'Request' }); frame() end
D.menu.npc = false; main_menu(); frame(); sub('query', { 'Yes', 'No' }); WIN.query.lines[3] = { text = 'Sell it all?', x = 1, y = 1, h = 14 }; for i = 1, 4 do skipped = skipped + 0.25; frame() end; assert(not W.CHILDREN.query and not V.query, 'a question stays the game\'s'); WIN = {}; for i = 1, 4 do skipped = skipped + 0.3; frame() end
assert(W.command('Trust') == 'Trust' and W.command('Trade') == 'Trade' and W.command('Attcak') == 'Attack' and W.command('Items') == 'Items' and W.command('CheckK') == 'Check')
WIN.inventor = { name = 'inventor', drawn = true, rows = {}, lines = { { text = 'Potion', x = 1, y = 2 } } }; for i = 1, 4 do skipped = skipped + 0.3; frame() end; assert(W.told['inventorlayout'], 'studied'); WIN = {}; JOB = nil
-- the equipment screen
do
    kit(); JOB = 8; local E = require('mist.equip'); skipped = skipped + 1; WIN = {}; win('menuwind', { 'Status', 'Equipment', 'Magic', 'Items', 'Trade' }, 2); frame(); FIRE('menuwind', 'select', 2); assert(E.open and not S.open and CAM.on, 'opens, the camera comes round')
    skipped = skipped + 0.3; for i = 1, 60 do skipped = skipped + 0.02; frame() end
    local p, e = CAM.pose, vana.game.entity(0x401); assert(CAM.hold and p[2] < e.z, 'held, above the ground')
    do local m = { x = 0, y = 0, heading = 0 }; local list = { { 1.5, 0 } }; assert(E.blocked(list, m, 0, 4) > 0 and E.blocked(list, m, 1.8, 4) == 0 and E.blocked({ { -1.5, 0 } }, m, 0, 4) == 0, 'who stands in the way') end
    local fx, fy = math.cos(p[4]), math.sin(p[4]); local dx, dy = e.x - p[1], e.y - p[3]; local d = math.sqrt(dx * dx + dy * dy); assert(math.abs(fx - dx / d) < 0.01 and math.abs(fy - dy / d) < 0.01, 'looks at the character')
    local hx, hy = math.cos(e.heading), -math.sin(e.heading); assert(-(hx * dx + hy * dy) / d > 0.9, 'from the front')
    assert(math.abs(2.1 / d * 900 - 1080 * 0.62) < 60, 'fills the middle: ' .. 2.1 / d * 900)
    FIRE('menuwind', 'select', 2); local function has(n) for i, x in ipairs(E.open.list or {}) do if x.name == n then return i end end end
    assert(has('Brass Zaghnal') and has('Take off') and not has('Death Scythe') and E.open.list[E.open.at].name == 'Federation Scythe', 'only what fits: job, level')
    local c = {}; for _, v in ipairs(E.compare({ id = 103 }, { id = 104 })) do c[v.name] = v end; assert(c.Defense.by == 6 and c.Defense.good and c.AGI.by == -3 and not c.AGI.good and c.VIT.by == 2)
    c = E.compare({ id = 100 }, { id = 101 }); assert(c[1].name == 'Damage' and c[1].by == -13 and c[2].name == 'Delay' and c[2].good, 'a shorter delay is good')
    FIRE('menuwind', 'down', 2); assert(E.open.list[E.open.at].name == 'Brass Zaghnal'); frame(); FIRE('menuwind', 'select', 2); assert(WORN[0] == 2 and SENT == 1 and not E.open.list, 'worn'); frame()
    FIRE('menuwind', 'right', 2); FIRE('menuwind', 'down', 2); FIRE('menuwind', 'down', 2); FIRE('menuwind', 'select', 2); assert(has('Eisenplatte') and not has('White Robe'), 'another job\'s robe stays out'); E.open.at = has('Take off'); FIRE('menuwind', 'select', 2); assert(WORN[5] == nil, 'taken off')
    -- a key the menu never got is still taken, one it got counts once
    skipped = skipped + 0.3; frame(); E.open.row = 1; for _, f in ipairs(h.key) do f(0x28, 1) end; for i = 1, 3 do skipped = skipped + 0.1; frame() end; assert(E.open.row == 2, 'the key itself: ' .. E.open.row); skipped = skipped + 0.3; frame()
    for _, f in ipairs(h.key) do f(0x28, 1) end; FIRE('menuwind', 'down', 2); for i = 1, 3 do skipped = skipped + 0.1; frame() end; assert(E.open.row == 3, 'counted once: ' .. E.open.row)
    FIRE('menuwind', 'select', 2); skipped = skipped + 0.2; if E.open.list then assert(key(true) and E.open and not E.open.list); key(false) end; skipped = skipped + 0.3; assert(key(true) and not E.open and not CAM.on, 'cancel: the camera goes back'); key(false)
    skipped = skipped + 0.5; frame(); FIRE('menuwind', 'select', 2); assert(E.open); WIN = {}; for i = 1, 4 do skipped = skipped + 0.2; frame() end; assert(not E.open and not CAM.on, 'the menu gone: closed')
    win('menuwind', { 'Status', 'Equipment' }, 2); skipped = skipped + 0.5; frame(); FIRE('menuwind', 'select', 2); vana.world.to_screen = function() error('no camera yet') end; vana.camera.set_pose = function() error('lost') end; frame(); frame(); assert(E.open and not CAM.on, 'no camera: the screen still works'); D.menu.equip = false; frame(); assert(not E.open); D.menu.equip = true
    WIN = {}; for i = 1, 6 do skipped = skipped + 0.2; frame() end; for i = 1, #CATCH do assert(not CATCH[i] or CATCH[i].hears or CATCH[i].w == 'mcrmenu', 'nothing left caught') end; JOB = nil
end
-- auto-gear's locks in the equipment screen
do
    local before = {}; for s2, n in pairs(WORN or {}) do before[s2] = n end
    kit(); JOB = 8; local E, G = require('mist.equip'), require('mist.locks'); local run, sent = vana.chat.run, {}
    vana.chat.run = function(c) sent[#sent + 1] = c end
    local function hear2(t) local e = { mode = 1, message = t }; for _, f in ipairs(h.text_in) do f(e) end return e.blocked end
    local function asked(what) for _, c in ipairs(sent) do if c == '/say !autogear ' .. what then return true end end return false end
    local function menu() WIN = {}; win('menuwind', { 'Status', 'Equipment', 'Magic' }, 2); skipped = skipped + 1; frame(); FIRE('menuwind', 'select', 2); skipped = skipped + 0.3; frame(); assert(E.open) end
    menu(); assert(not asked('mg') and not G.shown(), 'never asks a server it has not heard auto-gear from'); E.close()
    assert(not hear2('Bob : [Auto-gear] hi') and not G.known, 'someone else saying it does not count')
    assert(not hear2('[Auto-gear] Lv75 DRK: 2 slot(s) changed.') and G.known and store.data.autogear.seen, 'auto-gear\'s own line stays in the log')
    skipped = skipped + 2; menu(); assert(asked('mg'), 'asks as the screen opens')
    assert(hear2('[MG:A]0|32') and G.shown() and G.locked(5) and not G.locked(0), 'the answer is hidden from the log'); frame()
    E.open.side, E.open.row = 1, 1; FIRE('menuwind', 'select', 2); local list = E.open.list
    assert(list[1].lock and list[1].name == 'Lock this slot' and E.open.at > 1, 'the lock is on top, not picked'); frame()
    E.open.at = 1; frame(); FIRE('menuwind', 'select', 2); assert(asked('mglock main') and G.locked(0) and not E.open.list, 'locked'); frame()
    skipped = skipped + 5; frame(); assert(not G.locked(0) and G.locked(5), 'no answer: as the server last said')
    G.toggle(5); assert(asked('mgunlock body')); hear2('[MG:A]0|0'); skipped = skipped + 5; frame(); assert(not G.locked(5), 'the answer stands')
    -- the mouse: on the padlock it locks, beside it the list opens
    local mouse, hit = L.mouse, nil; L.mouse = function(id, x, y, w, hh) if id == 'slots1' and hit then local c = hit; return true, true, 0, x + w * c, y + 5 end return mouse(id, x, y, w, hh) end
    hit = 0.82; frame(); hit = nil; assert(G.locked(0) and not E.open.list, 'a click on the padlock'); hit = 0.4; frame(); hit = nil; assert(E.open.list, 'a click on the name'); L.mouse = mouse
    hear2('[MG:A]1|1'); E.open.list = nil; FIRE('menuwind', 'select', 2); assert(not G.shown() and not E.open.list[1].lock, 'auto-gear off: no locks'); frame()
    E.close(); vana.chat.run = run; G.known, G.mask, store.data.autogear.seen = nil, nil, false; for s2 = 0, 15 do WORN[s2] = before[s2] end; WIN = {}; for i = 1, 6 do skipped = skipped + 0.2; frame() end; JOB = nil
end
-- the macro editor
do
    local X = require('mist.macros'); local hex = function(t) return (t:gsub('.', function(c) return ('%02x'):format(c:byte()) end)) end
    assert(hex(X.md5('')) == 'd41d8cd98f00b204e9800998ecf8427e' and hex(X.md5(('a'):rep(130))) ~= '' and hex(X.md5('abc')) == '900150983cd24fb0d6963f7d28e17f72', 'md5')
    local blank = {}; for i = 0, 19 do blank[i] = { name = '', lines = { '', '', '', '', '', '' } } end
    local head = '\1\0\0\0abcd'; local page9 = {}; for i = 0, 19 do page9[i] = blank[i] end
    FILES['GAME\\USER\\65\\mcr9.dat'] = X.pack(head, page9); FILES['GAME\\USER\\65\\mcr.dat'] = X.pack(head, blank)
    assert(#FILES['GAME\\USER\\65\\mcr9.dat'] == 7624 and X.parse(FILES['GAME\\USER\\65\\mcr9.dat']) and not X.parse(('x'):rep(7624)))
    JOB = 8; WIN = {}; skipped = skipped + 1; frame(); WIN = { mcrmenu = GAME.mcrmenu }; local function go(...) for _, e in ipairs({ ... }) do FIRE('mcrmenu', e, 1); skipped = skipped + 0.2; frame() end end
    frame(); go('select'); local q = X.open; assert(q and q.book == 0 and q.page == 9 and q.macros[0].name == 'Souleat', 'opens on the page in use')
    go('right', 'right', 'right', 'select'); assert(q.zone == 'edit' and q.at == 3); go('down', 'select'); assert(q.pick); go('down', 'select'); local top = q.pick[#q.pick]; if not top.rows[1].cmd then for i, c in ipairs(top.rows) do if c.key == 'black' then top.at = i end end; go('select') end
    top = q.pick[#q.pick]; for i, c in ipairs(top.rows) do if c.name == 'Drain' then top.at = i end end; go('select'); assert(q.pick[#q.pick].final); go('select')
    assert(q.draft.lines[1] == '/ma "Drain" <t>' and q.draft.name == 'Drain' and not PAGES[9][3], 'the line is written, not saved yet')
    q.row = 3; go('select', 'select'); assert(q.type, 'typing'); go('down'); assert(q.row == 3, 'the keys are the text box\'s'); UI.typed = '/p Draining <t>, ' .. ('long '):rep(20); frame(); assert(not q.type and #q.draft.lines[2] == 60 and q.row == 4)
    assert(key(true)); key(false); assert(q.zone == 'grid' and PAGES[9][3].name == 'Drain' and PAGES[9][3].lines[1] == '/ma "Drain" <t>', 'saved on the way back')
    local kept = 0; for p in pairs(FILES) do if p:find('macro%-backup') then kept = kept + 1 end end; assert(kept == 3, 'copied away first: ' .. kept)
    -- clear, undo; a macro the game won't take
    q.at = 0; go('select'); q.row, q.button = 8, 3; go('select'); assert(PAGES[9][0] == nil); q.button = 4; go('select'); assert(PAGES[9][0].name == 'Souleat' and PAGES[9][0].lines[3]:find('Spinning'), 'undo')
    skipped = skipped + 0.3; assert(key(true)); key(false); q.at = 5; go('select'); q.draft.name = 'Nope'; NOTAKE = true; skipped = skipped + 0.3; assert(key(true)); key(false); assert(X.open and q.zone == 'edit' and q.said_bad, 'not taken: said so, still open'); NOTAKE = nil; q.draft = nil; q.zone = 'grid'
    -- another page: what was changed is in the file of the one left, put there if the game didn't
    q.zone = 'page'; go('right'); assert(PAGE.page == 0 and q.page == 0 and q.macros[0].name == ''); skipped = skipped + 2; frame(); local f = X.parse(FILES['GAME\\USER\\65\\mcr9.dat']); assert(f[3].name == 'Drain' and f[0].name == 'Souleat' and f[7].name == '', 'in its file')
    assert(FILES['GAME\\USER\\65\\mcr9.dat']:sub(1, 8) == head)
    q.zone = 'book'; go('left'); assert(PAGE.book == 39); go('right'); assert(PAGE.book == 0)
    for z = 1, 3 do for _, e in ipairs({ 'up', 'down', 'left', 'right', 'up', 'up' }) do go(e) end end
    skipped = skipped + 0.3; q.zone = 'grid'; q.pick = nil; assert(key(true) and not X.open); key(false)
    skipped = skipped + 0.5; go('select'); assert(X.open); D.menu.editor = false; frame(); assert(not X.open); D.menu.editor = true; WIN = {}; for i = 1, 4 do skipped = skipped + 0.2; frame() end; JOB = nil
    WIN = { mcr1long = { name = 'mcr1long', drawn = true }, mcr2pall = { name = 'mcr2pall', drawn = true } }; frame(); assert(V.macro_bar); WIN = {}
end
-- the game's other windows, as they were recorded, all of them and in every company
do
    local P = require('mist.panes'); frame(); assert(P.on and V.inventor and V.persona and V.comyn, 'hidden before they open')
    main_menu(); frame(); WIN = {}; for n, w2 in pairs(GAME) do WIN[n] = w2 end; WIN.menuwind = nil; for i = 1, 3 do skipped = skipped + 0.1; frame() end; assert(next(P.off) == nil, next(P.off)); assert(P.up.quest00 and P.up.bank)
    local words = {}; for _, t in ipairs(P.words(GAME.money)) do words[t.t] = true end; assert(words['Current Gil'], 'gil')
    local seen; for _, t in ipairs(P.words(GAME.inventor)) do if t.t:match('^%d+/%d+$') then seen = t.t end end; assert(seen, 'how full the bag is')
    UI.over = 'Mistglass pane inventor'; WIN = { inventor = GAME.inventor }; for x9 = 100, 1000, 150 do for y9 = 100, 1000, 25 do UI.click = { x9, y9 }; frame() end end; UI.over, UI.click = nil, nil; assert(PRESSED:find('^inventor'), tostring(PRESSED))
    -- one that can't be drawn goes back to the game alone; a new one is taken in, the map isn't
    WIN = { bank = { name = 'bank', x = 1, y = 1, w = 100, h = 100, drawn = true, focused = true, rows = { { id = 1 } }, lines = {}, cursor = 1 }, money = GAME.money }; frame(); assert(not P.off.bank, 'it gets a moment'); for _ = 1, 12 do skipped = skipped + 0.1; frame() end; assert(P.off.bank and not V.bank and V.money, 'handed back'); P.off = {}
    WIN = {}; main_menu(); frame(); WIN = { magskill = { name = 'magskill', x = 130, y = 48, w = 252, h = 92, scale = 1, drawn = true, focused = false, rows = {}, pictures = {}, cursor = -1, lines = { { text = 'Magic Skills', x = 138, y = 51, w = 80, h = 14 } } }, statcom2 = GAME.statcom2, mapframe = { name = 'mapframe', x = 0, y = 0, w = 400, h = 300, drawn = true, rows = {}, lines = { { text = 'x', x = 1, y = 1 } } } }
    for i = 1, 8 do skipped = skipped + 0.1; frame() end; assert(P.extra.magskill and D.panes.magskill and V.magskill and not V.mapframe, 'taken in')
    -- a trade: its items have no names, so it's never ours; the same for any other window like it
    assert(not V.auction); D.menu.npc = true; frame(); assert(V.query and V.shop and V.trade)
    local slots = {}; for i = 1, 8 do slots[i] = { name = 'menu    itemslot', x = 23 + i * 34, y = 70, w = 32, h = 32 } end
    WIN = { shop = { name = 'shop', x = 16, y = 48, w = 300, h = 94, drawn = true, focused = true, cursor = 1, rows = {}, lines = { { text = 'G', x = 177, y = 56 } }, pictures = slots } }; frame(); assert(P.off.shop and not V.shop and D.kept.shop, 'items it cannot name: handed back for good')
    WIN = { query = { name = 'query', x = 16, y = 800, w = 366, h = 80, drawn = true, focused = true, cursor = 2, count = 2, rows = { { id = 1, text = '', x = 20, y = 820, w = 340, h = 16, drawn = true }, { id = 2, text = '', x = 20, y = 836, w = 340, h = 16, drawn = true } }, lines = { { text = 'Where to?', x = 20, y = 803, w = 60 }, { text = 'The Mog House.', x = 30, y = 820, w = 90 }, { text = 'Nowhere.', x = 30, y = 836, w = 60 } }, pictures = {} } }
    frame(); assert(P.up.query and not P.off.query); D.menu.npc = false; frame(); assert(not V.query and not P.up.query); WIN = {}
    D.menu.panes = false; frame(); assert(not V.inventor and not V.persona); D.menu.panes = true; frame(); assert(V.inventor); WIN = {}; for i = 1, 5 do skipped = skipped + 0.2; frame() end
end
-- casting: done, then broken off
hear(50, 'Adventurer starts casting Cure IV on Tovan.'); PCT = 0.5; frame(); assert(B.cast.active and B.cast.name == 'Cure IV'); PCT = 1; frame(); assert(not B.cast.active and not B.cast.broke)
PCT = 0; frame(); PCT = 0.4; frame(); PCT = 0; frame(); assert(B.cast.broke)
-- experience: gains, the hourly rate, a level
skipped = skipped + 10; B.gains = {}; frame(); XP = 2352; skipped = skipped + 1; frame(); assert(B.pop.n == 212); XP = 2600; skipped = skipped + 60; frame(); assert(B.rate() > 5000 and B.rate() < 30000, B.rate())
assert(B.commas(1234567) == '1,234,567')
-- slots, amounts, shops: which item is where, and presses going to the right row
do
    local Z, P2 = require('mist.slots'), require('mist.panes')
    local box, cam = vana.game.container, D.menu.npc; D.menu.npc = true; goods(); WIN, P2.off, D.kept = {}, {}, {}
    local function go(n) for _ = 1, n or 1 do skipped = skipped + 0.1; frame() end end
    local function show(...) WIN = {}; go(5); for _, n in ipairs({ ... }) do WIN[n] = GAME[n] end; go(3); for _, n in ipairs({ ... }) do assert(not P2.off[n], n .. ' was given back to the game') end end
    for n in pairs(GAME) do if P2.NPC[n] then show(n); assert(V[n] and P2.up[n], n) end end
    local said = {}; local function hear_text() said = {}; out = function(k, a, b, c, d, e, t) if k == 'TXT' then said[tostring(t)] = true end end; go(); out = function() end end
    show('handover'); hear_text(); assert(said['4 G'] and said.OK and said.Cancel)
    show('moneyctr'); hear_text(); assert(said['4'] and said['of 1,020,536 gil'] and said['Changing the ones'], 'gil')
    show('itemctrl'); hear_text(); assert(said['2'] and said['of 12'], 'how many')
    -- the game opens it before its number is there
    local blank = setmetatable({ lines = {} }, { __index = GAME.itemctrl }); WIN = {}; go(5); for _, w in ipairs({ 'trade', 'shop' }) do WIN = { [w] = GAME[w], itemctrl = blank }; go(3); assert(V.itemctrl and not P2.off.itemctrl, 'not given up'); WIN.itemctrl = GAME.itemctrl; hear_text(); assert(said['2'] and said['of 12'], 'how many, a moment later'); WIN = {}; go(5) end
    show('auclist'); hear_text(); assert(said['Koenigs Knuckles'] or said['Cesti'] or said['Poison Cesti'], 'auction'); local n = 0; for t in pairs(said) do if t:find('^%[%d+%]$') then n = n + 1 end; assert(t ~= '[' and t ~= ']', 'brackets') end; assert(n > 0, 'how many there are')
    show('query'); hear_text(); assert(said['Teleport where? (Windurst Woods)'], 'brackets')
    show('conquer1'); hear_text(); if not (said['Regional Control'] and said['149'] and said.days) then for t in pairs(said) do io.stderr:write('[' .. t .. '] ') end end; assert(said['Regional Control'] and said['149'] and said.days, 'letters put together')
    show('post2'); hear_text(); assert(said.Take and said.Drop and said.Return and said['Forever Offline'])
    came(0x04B, parcel(1, 4, 904)); show('post1'); hear_text(); assert(Z.ids.post1[5] == 904 and said['Sole Sushi']); came(0x04B, parcel(1, 4, 0)); hear_text(); assert(not Z.ids.post1[5] and said.Empty)
    came(0x04B, 'short'); came(0x023, 'x'); came(0x03C, 'xxxxx')
    -- a trade with someone: the server's word for each slot
    show('trade', 'gift'); sent(0x034, '\52\6\0\0\1\0\0\0' .. string.char(902 % 256, 3, 24, 1)); assert(Z.ids.trade[1] == 902); hear_text(); assert(said['Shall Shell'])
    came(0x023, '\35\20\0\0\2\0\0\0\1\0' .. string.char(905 % 256, 3, 5, 3) .. ('\0'):rep(26)); assert(Z.ids.gift[3] == 905)
    came(0x023, '\35\20\0\0\0\0\0\0\1\0' .. string.char(905 % 256, 3, 5, 3) .. ('\0'):rep(26)); assert(not Z.ids.gift[3], 'taken back')
    came(0x022, ('\0'):rep(16)); assert(not Z.ids.trade[1], 'a new trade starts empty')
    -- an NPC: what was picked from the bag, then what the game says stands there
    show('handover'); FIRE('handover', 'select', 1); local bag = {}; for a, b in pairs(GAME.inventor) do bag[a] = b end; bag.cursor = 1; bag.rows = { { id = 1, text = '', x = 203, y = 54, w = 132, h = 16, drawn = true } }; bag.x, bag.w = 200, 182; bag.lines = { { text = 'Harvester', x = 221, y = 54, w = 73, h = 16 } }; WIN.inventor = bag; FIRE('inventor', 'select', 1); assert(Z.ids.handover[1] == 903)
    local hand = {}; for a, b in pairs(GAME.handover) do hand[a] = b end; hand.cursor = 1; WIN = { handover = hand, iteminfo = { name = 'iteminfo', x = 130, y = 240, w = 366, h = 72, drawn = true, rows = {}, lines = { { text = 'Tuna Sushi', x = 181, y = 244, w = 80, h = 16 } } } }; go(4); assert(Z.ids.handover[1] == 906, 'the game knows best')
    WIN = {}; go(6); assert(not Z.ids.handover[1])
    -- what doesn't stack has no number on it in the game's window: it still shows, once the bag has closed on it
    do
        local function sack(i, name) local b = {}; for a, c in pairs(GAME.inventor) do b[a] = c end; b.cursor = i; b.rows, b.lines = {}, {}
            for q, m in ipairs({ 'Sole Sushi', name }) do b.rows[q] = { id = q, text = '', x = 203, y = 36 + 18 * q, w = 132, h = 16, drawn = true }; b.lines[q] = { text = m, x = 221, y = 36 + 18 * q, w = 73, h = 16 } end; b.x, b.w = 200, 182; return b end
        local hand = {}; for a, b in pairs(GAME.handover) do hand[a] = b end; hand.cursor, hand.focused, hand.lines = 1, true, {}; for _, l in ipairs(GAME.handover.lines) do if l.text:find('%a') or l.y < 68 then hand.lines[#hand.lines + 1] = l end end
        WIN = {}; go(6); WIN = { handover = hand }; go(3); hear_text(); assert(said.Empty, 'nothing in it yet')
        -- as recorded: the bag's list is up beside the slots the whole time, only the keys go from one to the other
        local function both(in_bag, i) local h2, b2 = setmetatable({ focused = not in_bag }, { __index = hand }), sack(i or 1, 'Harvester'); b2.focused = in_bag; WIN = { handover = h2, inventor = b2 } end
        local slot; local real_item = L.item
        L.item = function (d2, id, x, y, z) if z > 40 then slot = id end return real_item(d2, id, x, y, z) end
        local function see() slot = nil; go(); return slot end
        both(false); go(3); assert(not see(), 'empty, with the bag beside it')
        FIRE('handover', 'select', 1); both(true); go(3); FIRE('inventor', 'select', 2); go(2); assert(not see(), 'not before it is taken'); both(false); go(2); assert(see() == 903, 'an item without a number is there')
        FIRE('handover', 'select', 1); both(true); go(3); FIRE('inventor', 'cancel', 1); both(false); go(2); assert(see() == 903, 'only looked')
        FIRE('handover', 'select', 1); both(true); go(3); FIRE('inventor', 'select', 1); go(2); FIRE('inventor', 'cancel', 1); both(false); go(2); assert(see() == 903, 'refused, backed out: the one before stays')
        FIRE('handover', 'select', 2); both(true); go(3); both(false); FIRE('inventor', 'select', 2); go(2); assert(Z.put[2] and Z.ids.handover[2] == 903, 'heard once the keys are back already')
        L.item = real_item
        WIN = {}; go(6); WIN = { handover = hand }; go(3); hear_text(); assert(said.Empty and not said.Harvester, 'the next trade starts empty')
        WIN = {}; go(6)
    end
    -- OK stands over Cancel beside the slots, where the game's arrow keys look for it
    for _, w in ipairs({ 'trade', 'handover', 'delivery' }) do
        local at = {}; show(w); out = function(k, a, b, c, d, e, t) if k == 'TXT' and (t == 'OK' or t == 'Cancel') then at[t] = { tonumber(c), tonumber(d) } end end; go(); out = function() end
        assert(at.OK and at.Cancel and at.OK[2] < at.Cancel[2] - 40, w .. ': OK above Cancel')
    end
    -- the mouse
    show('handover'); UI.over = 'Mistglass pane handover'; PRESSED = nil; local hit = {}
    for my = 0, 1080, 12 do for mx = 0, 700, 12 do UI.click = { mx, my }; PRESSED = nil; frame(); if PRESSED then hit[PRESSED] = true end; skipped = skipped + 0.01 end end; UI.click, UI.over = nil, nil
    local n = 0; for a in pairs(hit) do n = n + 1 end; assert(n == 11, 'every slot, the gil and both buttons can be clicked: ' .. n)
    -- the game's own big map: framed, our pieces out of its way
    WIN = { mapframe = GAME.mapframe }; go(3); hear_text(); assert(said.Map, 'maybe another zone'); WIN = { mapframe = { name = 'mapframe', x = 0, y = 0, w = 106, h = 14, drawn = true, rows = {}, pictures = {}, cursor = -1, lines = { { text = '(G-8)', x = 16, y = 49, w = 30, h = 11 } } } }; hear_text(); assert(said['South Gustaberg  (G-8)'], 'where you are'); WIN = { cnqframe = GAME.cnqframe }; hear_text(); assert(said.Conquest)
    WIN = {}; go(3); vana.game.container = box; D.menu.npc = cam; assert(D.menu.map)
end
-- the auction house
do
    local items, box, tick = vana.gamedata.items, vana.game.container, nil
    WIN = {}; frame(); local H, N, sent, asks = market()
    local function go(n) for _ = 1, n or 1 do skipped = skipped + 0.1; frame() end end
    local function last(at, n) local v = 0; for i = n - 1, 0, -1 do v = v * 256 + sent[#sent]:byte(at + 1 + i) end return v end
    assert(H.on and not H.open); D.menu.auction = false; go(); assert(not reply({ [4] = 2 }), 'turned off: the game\'s own'); go(); assert(not H.open)
    D.menu.auction = true; go(); assert(reply({ [4] = 2 }) == true, 'the game\'s own menu stays away'); go(45); local q = H.open; assert(q and #H.cats[3] > 50, 'items learned')
    q.find[1] = 'hi-pot'; q.stale = true; go(5); assert(#q.rows >= 2 and q.rows[1].name:find('^Hi%-Pot'), 'search'); for _, r in ipairs(q.rows) do assert(vana.gamedata.items[r.id].ah > 0) end
    q.instock = true; q.stale = true; go(3); for _, r in ipairs(q.rows) do assert(r.up > 0) end; q.instock = nil; q.stale = true; go()
    q.side, q.at = 'list', 1; H.act('select'); go(3); assert(q.side == 'card' and tonumber(q.price[1]) > 0, 'last price filled in')
    q.stack = false; q.price[1] = '5000'; q.line = 3; local n = #sent; H.act('select'); assert(q.sure and #sent == n, 'asks first'); H.act('select'); assert(not q.sure and #sent == n, 'No is where it starts')
    H.act('select'); H.act('left'); H.act('select'); assert(#sent == n + 1 and last(4, 1) == 0x0E and last(8, 4) == 5000 and last(0x0C, 2) == q.id and last(0x10, 4) == 1, 'a bid')
    H.act('select'); assert(not q.sure and #sent == n + 1, 'one at a time'); local up = H.stock[q.id].one; reply({ [4] = 0x0E, [6] = 1 }); assert(not q.wait and H.stock[q.id].one == math.max(0, up - 1)); go()
    q.price[1] = '999999'; H.act('select'); assert(not q.sure and q.note_bad, 'more than you have')
    q.price[1] = '50'; H.act('select'); H.act('left'); H.act('select'); reply({ [4] = 0x0E, [6] = 0xC5 }); assert(q.note_bad and not q.wait)
    H.back(); assert(q.side == 'list'); H.back(); assert(q.side == 'left'); q.row = 2; H.act('select'); go(3); assert(q.tab == 'sell' and #q.rows == 4 and not q.rows[1].why and q.rows[4].why)
    -- selling: the fee is asked for, then a yes
    for i, r in ipairs(q.rows) do if r.id == 4112 then q.at = i end end; q.side = 'list'; H.act('select'); go(2); assert(q.id == 4112 and q.stack == (vana.gamedata.items[4112].stack == 12)); q.price[1] = '700'; q.line = 3; H.act('select')
    assert(last(4, 1) == 4 and last(8, 4) == 700 and last(0x0C, 2) == 1 and last(0x0E, 2) == 4112); reply({ [4] = 4, [6] = 1, [7] = 2, [8] = { 57, 4 } }); assert(q.sure and q.sure.fee == 57); go(); H.act('left'); H.act('select'); assert(last(4, 1) == 0x0B and last(8, 4) == 700 and last(0x0C, 2) == 1); reply({ [4] = 0x0B, [6] = 1 }); assert(not q.id and not q.wait); go()
    for i, r in ipairs(q.rows) do if r.id == 16385 then q.at = i end end; H.act('select'); go(2); q.price[1] = '10'; q.line = 3; n = #sent; H.act('select'); assert(#sent == n and q.note_bad, 'something you wear stays'); H.back(); H.back()
    -- your listings: pages of six, asked in turn
    local up2 = {}; for i = 1, 8 do up2[i] = { id = 4111 + i, price = i * 100, stack = 1 } end; local page = 1
    local function serve() if last(4, 1) ~= 5 then return end
        local function chat(t) local kept; for _, f in ipairs(h.packet_in) do kept = f({ id = 0x017, data = ('\0'):rep(23) .. t }) or kept end; assert(kept, 'kept out of chat') end
        if (page - 1) * 6 >= #up2 then chat('No results for page: ' .. page .. ' of 99.'); page = 1 end
        local rows = {}; for i = 1, 6 do rows[i] = up2[(page - 1) * 6 + i] end; chat(('Current page: %d of 99. Showing %d items.'):format(page, #rows))
        for i, r in ipairs(rows) do reply({ [4] = 0x0C, [5] = i - 1, [0x14] = 3, [0x28] = { r.id, 2 }, [0x2A] = r.stack, [0x2C] = { r.price, 4 } }) end; page = page + 1
    end
    q.row = 3; n = #sent; H.act('select'); for _ = 1, 80 do go(); if #sent > n then n = #sent; serve() end end
    assert(not H.sweep and #H.mine == 8 and #q.rows == 8 and q.rows[8].price == 800, 'all pages'); assert(not q.rows[1].stack)
    q.side, q.at = 'list', 1; H.act('select'); H.act('select'); assert(q.sure and q.sure.kind == 'down'); H.act('left'); H.act('select'); n = #sent - (last(4, 1) == 5 and 0 or 1)
    for _ = 1, 80 do go(); if #sent > n then n = #sent; serve() end; if last(4, 1) == 0x0C then break end end
    assert(last(4, 1) == 0x0C and last(5, 1) == 0, 'the right slot of the right page'); reply({ [4] = 0x0C, [5] = 0, [6] = 0 }); go(); assert(#H.mine == 7 and #q.rows == 7)
    -- no answer
    q.tab = 'buy'; q.id, q.pick, q.side, q.line = 4112, { id = 4112 }, 'card', 3; q.price[1] = '100'; H.act('select'); H.act('left'); H.act('select'); go(90); assert(not q.wait and q.note_bad)
    -- one press that comes several ways counts once: the keyboard twice over, a pad as itself and as an XInput one
    local function hit(kind, e) for _, f in ipairs(h[kind]) do f(e) end end
    local function tap(k) hit('key_data', { key = k, down = true }); hit('key_data', { key = k, down = true }); hit('key_data', { key = k, down = false }); hit('key_data', { key = k, down = true }); hit('key_data', { key = k, down = false }); go(2) end
    q.sure, q.typing, q.wait, q.id, q.side, q.row = nil, nil, nil, nil, 'left', 1; tap(0xD0); assert(q.row == 2, 'one step: ' .. q.row); tap(0xD0); assert(q.row == 3); tap(0xC8); assert(q.row == 2)
    hit('dinput_button', { button = 32, state = 18000 }); hit('xinput_button', { button = 1, state = 1 }); hit('dinput_button', { button = 32, state = 18000 }); hit('dinput_button', { button = 32, state = 0xFFFFFFFF }); hit('xinput_button', { button = 1, state = 0 }); go(3); assert(q.row == 3, 'pad: ' .. q.row); go(10); assert(q.row == 3, 'let go')
    hit('key_data', { key = 0xD0, down = true }); go(8); assert(q.row > 4, 'held down it runs'); hit('key_data', { key = 0xD0, down = false }); local was = q.row; go(8); assert(q.row == was)
    q.id, q.pick, q.side, q.line, q.stack = 4112, { id = 4112 }, 'card', 3, false; q.price[1] = '100'; n = #sent; tap(0x1C); assert(q.sure and not q.sure.yes, 'the question stays up')
    UI.over, UI.mouse = 'Mistglass auction sure', { 1060, 610 }; go(3)
    q.sure = q.sure or { kind = 'buy', id = 4112, price = 100, yes = false }; tap(0xCB); assert(q.sure.yes, 'Yes, with a mouse lying on No'); tap(0xCD); assert(not q.sure.yes); tap(0xCB); tap(0x1C); assert(not q.sure and #sent == n + 1 and last(4, 1) == 0x0E, 'one bid'); q.wait, UI.over, UI.mouse = nil, nil, nil
    -- typing, clicking, odd packets
    q.typing, q.focus = 'find', true; UI.typed = 'ether'; go(3); assert(q.find[1] == 'ether' and not q.typing and q.rows[1].name:lower():find('ether'))
    for _, d in ipairs({ '', 'xx', ('\255'):rep(60), ('\0'):rep(24) }) do for _, f in ipairs(h.packet_in) do f({ id = 0x04C, data = d }) end end
    for _, w in ipairs({ 'left', 'top', 'list', 'card' }) do UI.over = 'Mistglass auction ' .. w; for my = 100, 1000, 45 do for mx = 100, 1850, 90 do UI.click = { mx, my }; frame(); skipped = skipped + 0.01; if q.sure then H.back() end; q.wait = nil end end end; UI.click, UI.over = nil, nil
    assert(H.open == q and D.menu.auction, 'nothing broke it'); for _ = 1, 5 do H.back() end; assert(not H.open and not S.modal); H.close(); go()
    vana.gamedata.items, vana.game.container = items, box
end
-- the game's chat key: the log picked, then in full; and the icon you are on
do
    local seen = {}; local function look() seen = {}; skipped = skipped + 0.1; frame(); out = function(k, a, b, c, d, e, t) if k == 'TXT' then seen[tostring(t)] = tonumber(b) end end; frame(); out = function() end end
    local function hit(kind, e) local ours; for _, f in ipairs(h[kind]) do if f(e) then ours = true end end return ours end
    local function tap(k) skipped = skipped + 0.2; frame(); local a = hit('key_data', { key = k, down = true }); hit('key_data', { key = k, down = true }); local b = hit('key_data', { key = k, down = false }); return a, b end
    WIN = {}; T.tab, T.scroll = 1, 0; for i = 1, 80 do T.add(1, 'Sable : line ' .. i) end; look()
    local hint = 'Confirm: open in full    Up / Down: scroll    Left / Right: tab'
    assert(not T.mode and not seen[hint] and not tap(0xC8) and T.scroll == 0, 'closed: the keys are the game\'s')
    WIN = { logwindo = { name = 'logwindo', focused = false } }; look(); assert(not T.mode)
    WIN.logwindo.focused = true; look(); assert(T.mode == 'picked' and seen[hint], 'picked, and it says what confirm does')
    local a, b = tap(0xC8); assert(a and b and T.scroll == 1, 'one line a press: ' .. T.scroll); tap(0xC8); tap(0xD0); assert(T.scroll == 1); tap(0xD0); tap(0xD0); assert(T.scroll == 0)
    tap(0xCD); assert(T.tab == 2); tap(0xCB); tap(0xCB); assert(T.tab == 5); tap(0xCD); assert(T.tab == 1)
    assert(not tap(0x1C) and not hit('dinput_button', { button = 49, state = 128 }) and not hit('dinput_button', { button = 49, state = 0 }), 'confirm goes to the game')
    assert(hit('dinput_button', { button = 32, state = 0 }) and T.scroll == 1); look(); assert(hit('dinput_button', { button = 32, state = 0xFFFFFFFF })); skipped = skipped + 1; look(); assert(T.scroll == 1, 'let go')
    assert(not hit('dinput_button', { button = 32, state = 0xFFFFFFFF }), 'a direction the game saw pressed is let go for it too')
    WIN = { fulllog = { name = 'fulllog', focused = true } }; look(); assert(T.mode == 'full' and seen['Chat Log'] and not seen[hint]); tap(0xC9); assert(T.scroll > 20, 'a page')
    for _ = 1, 40 do tap(0xC9); look() end; local top = T.scroll; look(); assert(T.scroll == top and top < #T.lines * 3, 'the oldest line is the end')
    skipped = skipped + 1; assert(not hit('key_data', { key = 0xC8, down = true }), 'zoning: the keys go back'); hit('key_data', { key = 0xC8, down = false })
    WIN = {}; look(); assert(not T.mode and T.scroll == 0); D.chat.on = false; WIN = { logwindo = { name = 'logwindo', focused = true } }; look(); assert(not T.mode, 'chat turned off: the game\'s own'); D.chat.on = true
    WIN = { buff = { name = 'buff', focused = true, cursor = 2 } }; look(); assert(seen.Shell and not seen.Protect, 'the second icon'); WIN.buff.cursor = 1; look(); assert(seen.Protect); WIN.buff.cursor = 32; look(); assert(not seen.Protect); WIN.buff.focused = false; WIN.buff.cursor = 1; look(); assert(not seen.Protect); WIN = {}; look()
end
-- under the minimap: Vana'diel's time, the weather, the square
do
    local K, G = require('mist.sky'), require('mist.gamemap')
    local d, h, m = K.time(1009810800); assert(d[1] == 'Firesday' and h == 0 and m == 0)
    d, h, m = K.time(1009810800 + 3456 * 9 + 144 * 13 + 2.4 * 7 + 0.1); assert(d[1] == 'Earthsday' and h == 13 and m == 7, 'a day is 57:36, an hour 2:24')
    for i = 0, 19 do assert(K.weather(i)) end; assert(K.weather(5)[1] == 'Heat wave' and K.weather(18)[2] == 'dark' and not K.weather(20))
    local z, e = G.zone, G.entry
    G.zone, G.entry = 107, { scale = 2, x = -256, y = -256 }                       -- 0,0 is the middle of the picture
    assert(G.square(107, 0, 0) == '(H-8)' and G.square(107, -600, 600) == '(A-1)' and G.square(107, 599, -599) == '(O-15)' and not G.square(107, 601, 0) and not G.square(108, 0, 0))
    G.zone, G.entry = z, e
    local seen = {}; local function look() seen = {}; skipped = skipped + 1; frame(); out = function(k, a, b, c, d2, f, t) if k == 'TXT' then seen[#seen + 1] = tostring(t) end end; frame(); out = function() end; return table.concat(seen, '|') end
    WX = 15; assert(look():find('Thunderstorm', 1, true) and look():find('day  %d+:%d%d')); WX = 99; assert(look():find('day  %d+:%d%d') and not look():find('Thunderstorm', 1, true), 'a weather we don\'t know: no line')
    WX = 0; D.map.clock, D.map.weather = false, false; assert(not look():find('day  %d+:%d%d') and not look():find('Clear', 1, true)); D.map.clock, D.map.weather = true, true
end
-- the minimap on the game's own maps, and which macro the bar is on
do
    local G, tex, mem, game, list = require('mist.gamemap'), L.texture, ashita.memory, vana.paths.game, nil
    local function le(v) return string.char(v % 256, math.floor(v / 256) % 256, math.floor(v / 65536) % 256, 0) end
    local head = ('\0'):rep(48) .. '\177menumap m_100_00' .. le(40) .. le(64) .. le(64) .. '\1\0\8\0' .. ('\0'):rep(24)
    local flat, packed = head .. le(10) .. ('\1\2\3\128'):rep(256) .. ('\7'):rep(64 * 64), head .. '3TXD' .. le(4096) .. le(256) .. ('\119'):rep(4096)
    assert(#head == 105); local bmp, dds = G.picture(flat), G.picture(packed)
    assert(bmp:sub(1, 2) == 'BM' and #bmp == 54 + 1024 + 4096 and bmp:sub(-1) == '\7' and dds:sub(1, 4) == 'DDS ' and #dds == 128 + 4096 and dds:byte(129) == 255 and dds:byte(137) == 119, 'both kinds of picture')
    for _, bad in ipairs({ '', 'x', flat:sub(1, 900), packed:sub(1, 200), ('\255'):rep(5000) }) do assert(not G.picture(bad)) end
    map_table({ { 107, 0, 2, 7, -256, -128 }, { 107, 3, -4, 8, 10, 20 }, { 100, 0, 2, 1, 0, 0 } })
    L.texture = function(d) return { ptr = 'markers/enemy.png', data = d } end
    vana.paths.game = 'GAME'; G.list = { 'PACK\\' }; G.table, G.zone, G.broken, G.at = nil, nil, nil, -9
    local e = G.entries(107); assert(#e == 2 and e[2].scale == 4 and e[1].x == -256 and e[2].floor == 3)
    local file = G.files.files[G.number(107, e[1])]:gsub('/', '\\') .. '.DAT'
    FILES['GAME\\' .. file] = flat; local got = G.get(107, 0, 0, 0); assert(got and got.tex.data:sub(1, 2) == 'BM' and got.info[1] == -640 and got.info[2] == 320 and math.abs(got.info[3] - 0.4) < 1e-9, 'where it lies')
    FILES['PACK\\' .. file] = packed; G.zone, G.at = nil, -9; assert(G.get(107, 0, 0, 0).tex.data:sub(1, 3) == 'DDS', 'a map pack first')
    FILES['PACK\\' .. file] = 'broken'; G.zone, G.at = nil, -9; assert(G.get(107, 0, 0, 0).tex.data:sub(1, 2) == 'BM', 'a broken one: the game\'s')
    G.zone, G.at = nil, -9; assert(not G.get(999, 0, 0, 0), 'no map: ours stays'); assert(G.number(231, { floor = 0, pic = 191 }) == 5503 and G.number(100, { floor = 0, pic = 1 }) == 5313)
    ashita.memory = { find = function() error('no') end }; G.table, G.check, G.zone, G.at = nil, nil, nil, -9; frame(); assert(V.map ~= false)
    FILES['GAME\\' .. file], FILES['PACK\\' .. file] = nil, nil; ashita.memory, L.texture, vana.paths.game, G.broken, G.zone, G.table = mem, tex, game, nil, nil, nil
    -- the macro bar: a gold frame round the slot the game's cursor is on, and only there
    local function lit(n) WIN = { mcr1long = { name = 'mcr1long', drawn = true, focused = true, cursor = n } }; skipped = skipped + 0.5; frame(); local x = {}; local was = L.rgba; L.rgba = function(r, g, b, a) return ('%.2f %.2f %.2f'):format(r, g, b) end
        out = function(k, a, b, c, d, e2) x[#x + 1] = table.concat({ k, tostring(a), tostring(e2) }, '|') end; frame(); out = function() end; L.rgba = was; return table.concat(x, '\n') end
    local a, b, c = lit(1), lit(4), lit(-1); assert(a ~= b and #c < #a, 'the macro you are on shows'); WIN = {}; frame()
end
-- the big map: opened from the menu, moved, another area, the way through to the game's own; then the recorder
do
    D.menu.atlas = true
    local A, S, R = require('mist.atlas'), require('mist.list'), require('mist.record')
    local function go() skipped = skipped + 0.1; frame() end
    WIN = {}; for _ = 1, 8 do go() end; win('menuwind', MAIN, 12); go(); go()
    PRESSED = nil; FIRE('menuwind', 'select', 12); go(); assert(A.open and S.modal == A.open and A.open.zone == 107 and A.open.tex, 'open')
    FIRE('menuwind', 'right', 12); assert(A.open.zoom == 1.5); go(); for _ = 1, 20 do FIRE('menuwind', 'right', 12) end; assert(A.open.zoom == 14); for _ = 1, 40 do go() end
    for _ = 1, 3 do FIRE('menuwind', 'down', 12) end; FIRE('menuwind', 'select', 12); assert(A.open.pan); local u = A.open.u; FIRE('menuwind', 'right', 12); assert(A.open.u > u); for _ = 1, 400 do FIRE('menuwind', 'right', 12) end; go(); assert(A.open.u <= A.open.info[4], 'stays on the map')
    A.back(); assert(A.open and not A.open.pan)
    local was = vana.gamedata.zones; vana.gamedata.zones = setmetatable({}, { __index = function(_, z) return { name = 'Area ' .. z } end })
    FIRE('menuwind', 'down', 12); FIRE('menuwind', 'select', 12); assert(#A.open.areas > 200); go(); FIRE('menuwind', 'down', 12); FIRE('menuwind', 'select', 12); assert(A.open.zone ~= 107 and not A.open.areas); go()
    A.act('up'); A.act('up'); A.act('select'); assert(A.open.zone == 107 and A.open.zoom >= 4); go()
    A.open.row = 6; FIRE('menuwind', 'select', 12); assert(not A.open and not S.modal and PRESSED == 'menuwind12', 'the game\'s own map'); PRESSED = nil
    FIRE('menuwind', 'select', 12); go(); assert(not A.open, 'not caught on its way'); for _ = 1, 12 do go() end; FIRE('menuwind', 'select', 12); go(); assert(A.open, 'ours again')
    WIN = {}; for _ = 1, 6 do go() end; assert(not A.open, 'goes with the menu'); vana.gamedata.zones = was
    D.menu.atlas = false; win('menuwind', MAIN, 12); for _ = 1, 6 do go() end; FIRE('menuwind', 'select', 12); go(); assert(not A.open); WIN = {}; for _ = 1, 6 do go() end
    local text, fopen = {}, io.open
    io.open = function(p2, m) if m == 'ab' then return { write = function(_, t) text[#text + 1] = t end, flush = function() end, close = function() end } end return fopen(p2, m) end
    cmd({ command = '/mist record' }); assert(R.on); WIN = { inventor = GAME.inventor, chatlog = GAME.inventor }; go(); go(); go(); WIN = {}; go()
    for _, f in ipairs(h.packet_in) do f({ id = 0x03C, data = 'ab', size = 2 }); f({ id = 0x017, data = 'secret', size = 6 }) end
    FIRE('shop', 'select', 1); cmd({ command = '/mist record' }); io.open = fopen; local all = table.concat(text); assert(not R.on)
    local _, n = all:gsub('window "inventor"', ''); assert(n == 1 and all:find('gone "inventor"', 1, true) and all:find('packet in 03C 2 6162', 1, true) and not all:find('packet in 017') and not all:find('chatlog'), all:sub(1, 300))
end
-- updates: found, fetched, checked, put in place; and every way that can go wrong
do
    local U = require('mist.update')
    assert(U.sha256('') == 'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855')
    assert(U.sha256('abc') == 'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad')
    for _, n in ipairs({ 'mistglass.lua', 'art/glass/frame.png' }) do   -- against sha256sum, on real files
        local f = raw_open(dir .. '/' .. n, 'rb'); local s = f:read('*a'); f:close()
        local p = io.popen('sha256sum "' .. dir .. '/' .. n .. '"'); assert(p:read('*l'):sub(1, 64) == U.sha256(s), n); p:close()
    end
    for i = 50, 130 do assert(#U.sha256(('a'):rep(i)) == 64) end
    assert(U.newer('0.10.0', '0.9.9') and U.newer('1.0.0', '0.9.9') and not U.newer('0.8.0', '0.8.0') and not U.newer('0.7.9', '0.8.0'))
    local root, st = L.root, 'INST\\settings\\addons\\mistglass\\update'
    local NET, LOCKED, asked, RUNS = {}, nil, {}, {}
    local LISTED
    vana.json = { decode = function(s) if s == 'LIST' then return LISTED elseif s == 'OLD' then return OLDLIST end error('not json') end, encode = function(t) return 'WRITTEN' .. t.version end }
    vana.http = { get = function(url, o) asked[#asked + 1] = url; assert(o.strict); return { await = function() coroutine.yield(); local b = NET[url]; if not b then error({ code = 'http', message = '404' }) end return { body = b } end } end }
    vana.async = function(f) RUNS[#RUNS + 1] = coroutine.create(f) end
    coroutine.sleep = function() coroutine.yield() end; coroutine.sleepf = coroutine.sleep
    local function run() for _ = 1, 200 do for i = #RUNS, 1, -1 do local ok, e = coroutine.resume(RUNS[i]); assert(ok, e); if coroutine.status(RUNS[i]) == 'dead' then table.remove(RUNS, i) end end; skipped = skipped + 0.02; frame() end; assert(#RUNS == 0) end
    vana.fs.write = function(p, d) if p == LOCKED then return nil, 'in use' end FILES[p] = d; return true end
    vana.fs.remove = function(p) local had = FILES[p] ~= nil; FILES[p] = nil; return had end
    local site = 'https://raw.githubusercontent.com/redhairss/mistglass/v9.0.0/addon/mistglass/'
    local list_at = 'https://github.com/redhairss/mistglass/releases/latest/download/files.json'
    local function f(s) return { #s, U.sha256(s) } end
    local function fresh()
        for p in pairs(FILES) do if p:sub(1, #root) == root or p:sub(1, 4) == 'INST' then FILES[p] = nil end end
        FILES[root .. 'mistglass.lua'], FILES[root .. 'a.lua'], FILES[root .. 'same.lua'], FILES[root .. 'gone.lua'], FILES[root .. 'files.json'] = 'old main', 'old a', 'same', 'gone', 'OLD'
        OLDLIST = { version = addon.version, files = { ['mistglass.lua'] = f('old main'), ['a.lua'] = f('old a'), ['same.lua'] = f('same'), ['gone.lua'] = f('gone') } }
        LISTED = { version = '9.0.0', notes = { 'New things' }, files = { ['mistglass.lua'] = f('new main'), ['a.lua'] = f('new a'), ['same.lua'] = f('same'), ['b/new.lua'] = f('new b') } }
        NET = { [list_at] = 'LIST', [site .. 'mistglass.lua'] = 'new main', [site .. 'a.lua'] = 'new a', [site .. 'b/new.lua'] = 'new b' }
        U.state, U.found, U.shown, LOCKED, asked, RAN = 'idle', nil, false, nil, {}, {}
        D.update.skip, D.update.done = '', ''
    end
    local function untouched(what) assert(FILES[root .. 'mistglass.lua'] == 'old main' and FILES[root .. 'a.lua'] == 'old a' and not FILES[root .. 'b\\new.lua'] and FILES[root .. 'gone.lua'] and FILES[root .. 'files.json'] == 'OLD' and #RAN == 0, what) end
    fresh(); U.looked, U.since = nil, nil; frame(); assert(#asked == 0); skipped = skipped + 9; frame(); run(); assert(#asked == 1 and U.shown and U.state == 'found', 'it looks by itself once'); untouched('nothing before you say so')
    cmd({ command = '/mist update' }); run()
    assert(FILES[root .. 'mistglass.lua'] == 'new main' and FILES[root .. 'a.lua'] == 'new a' and FILES[root .. 'b\\new.lua'] == 'new b' and FILES[root .. 'same.lua'] == 'same', 'new files in')
    assert(not FILES[root .. 'gone.lua'] and FILES[root .. 'files.json'] == 'WRITTEN9.0.0' and #asked == 4 and RAN[1] == '/addon reload mistglass' and #RAN == 1 and D.update.done == '9.0.0', 'only what changed, then a reload')
    for p in pairs(FILES) do assert(p:sub(1, #st) ~= st, 'left over: ' .. p) end
    fresh(); NET[site .. 'a.lua'] = 'nEw a'; U.check(D, print); run(); cmd({ command = '/mist update' }); run(); assert(U.state == 'failed'); untouched('a wrong file')
    NET[site .. 'a.lua'] = 'new a'; cmd({ command = '/mist update' }); run(); assert(FILES[root .. 'a.lua'] == 'new a' and U.state == 'done', 'trying again')
    fresh(); LOCKED = root .. 'mistglass.lua'; U.check(D, print); run(); cmd({ command = '/mist update' }); run(); assert(U.state == 'failed'); untouched('the last file is locked: all back')
    fresh(); FILES[root .. 'files.json'] = nil; U.check(D, print); run(); cmd({ command = '/mist update' }); run(); assert(#asked == 4 and U.state == 'done', 'no list here: files are compared')
    for _, bad in ipairs({ '../x.lua', 'a/../../x', '/x', 'C:/x', 'a\\x', 'files.json', 'a//b' }) do fresh(); LISTED.files[bad] = f('x'); U.check(D, print); run(); assert(not U.shown and U.state == 'idle', bad) end
    fresh(); LISTED.version = addon.version; U.check(D, print, true); run(); assert(not U.shown)
    fresh(); NET = {}; U.check(D, print, true); run(); assert(not U.shown and U.state == 'idle', 'offline')
    fresh(); U.check(D, print); run(); U.skip(D, function() end); assert(not U.shown and D.update.skip == '9.0.0'); U.state = 'idle'; U.check(D, print); run(); assert(not U.shown, 'skipped'); U.check(D, print, true); run(); assert(U.shown, 'asked for after all')
    local kk = D.scale; local w, h = 700 * kk, (164 + 32) * kk      -- the buttons
    UI.over, UI.click = 'Mistglass update', { 960, 1080 * 0.27 + h - 50 * kk }; frame(); assert(not U.shown, 'Later'); U.shown = true
    UI.click = { 960 - w / 2 + 60 * kk, UI.click[2] }; frame(); assert(U.state == 'working', 'Update now'); UI.over, UI.click = nil, nil; run(); assert(U.state == 'done')
end
do -- prestige: the server's lines kept out of the chat, asked only once it answers, the page and its keys
    local PR, D = require('mist.prestige'), store.data
    local function press(k) skipped = skipped + 0.2; frame(); for _, f in ipairs(h.key_data) do f({ key = k, down = true }) end; for _, f in ipairs(h.key_data) do f({ key = k, down = false }) end; frame() end
    D.prestige.seen, RAN = false, {}
    local got, add = {}, T.add; T.add = function(m, s) got[#got + 1] = s; return add(m, s) end
    for _ = 1, 3 do skipped = skipped + 5; frame() end
    for _, l in ipairs(RAN) do assert(not l:find('prestige', 1, true), 'never asks a server that never answered') end
    local e = { mode = 1, message = '[MG:P]R|1|0,0,0,0,0,0,0,1,0,0,0,0,0,0,0,0,0,0|1,1,1,1,1,70,1,1,1,1,1,1,1,49,1,1,1,1|1,3,5,8,12|75|1,3,6,10,18|8|300' }
    for _, f in ipairs(h.text_in) do f(e) end
    assert(e.blocked and #got == 0, 'kept out of the chat'); assert(D.prestige.seen, 'remembered')
    local s = PR.summary(); assert(s.stars == 1 and s.jobs == 1 and s.ready == 1 and s.next_star == 3, 'stars and counts')
    assert(PR.speed(PR.data, 6) == nil, 'an old server sends no rates'); PR.data.rates, PR.data.server = { 8, 6, 5, 4, 3 }, 20
    assert(PR.speed(PR.data, 6) == 'Prestige 1 run: 8x experience' and PR.speed(PR.data, 8) == 'Leveling back up at 8x experience', 'rates'); PR.data.server = 4; assert(PR.speed(PR.data, 6):find('4x'), 'never above the server')
    assert(PR.missing(PR.data, 6) == 'Prestige 1 needs level 75 (now 70)', PR.missing(PR.data, 6)); assert(PR.missing(PR.data, 8):find('3 jobs at 75 %(you have 1%)'), 'rank 2 needs')
    hear(1, '[MG:P]J|DRK|Attack +%d|5,10,15,20,25'); hear(1, '[MG:P]C|DRK|Weapon skill damage +5%'); hear(1, 'Tovan : just chat')
    assert(PR.jobs.DRK and PR.jobs.DRK.cap == 'Weapon skill damage +5%' and #got == 1, 'bonus lines read, the rest left alone')
    RAN, PR.asked_zone, PR.asked_at, PR.zoned = {}, nil, -99, -99; skipped = skipped + 1; frame(); frame()
    assert(RAN[1] == '/say !prestige mg' and #RAN == 1, 'asks once in a new area: ' .. tostring(RAN[1]))
    assert(cmd({ command = '/mist prestige' }) and PR.open, 'the page'); local r = PR.open.row; assert(r == 8, 'on the main job')
    press(0xD0); assert(PR.open.row == 9); press(0xCD); assert(PR.open.row == 18, 'across'); press(0xD0); assert(PR.open.row == 1, 'round')
    press(0x1C); assert(not PR.open, 'confirm closes'); assert(cmd({ command = '/mist prestige' }) and PR.open); assert(cmd({ command = '/mist prestige' }) and not PR.open, 'the command closes it too')
    hear(1, '[MG:P]R|1|0,0,0,0,0,0,0,1,0,0,0,0,0,0,0,0,0,0|1,1,1,1,1,70,1,1,1,1,1,1,1,49,1,1,1,1|1,3,5,8,12|75|1,3,6,10,18|8|-1|0.4,0.3,0.25,0.2,0.15|1')
    assert(PR.data.marks == -1 and PR.speed(PR.data, 8) == 'Leveling back up at 0.4x experience', 'a 1x server without marks'); cmd({ command = '/mist prestige' }); frame(); PR.close()
    hear(1, '[MG:P]NEW|DRK|2|1'); assert(PR.flash and PR.flash.rank == 2); frame()
    hear(1, '[MG:P]OPEN'); assert(PR.open, 'the server opens it'); PR.close()
    -- run records (Prestige 0.3.0): a job's record line, and the run-finished banner
    hear(1, '[MG:P]H|DRK|1766400000,0,0,0,0|11520,0,0,0,0|11520|600')
    local rec = PR.record(8, PR.data); assert(rec and rec:find('Prestige 1 on ', 1, true) and rec:find('best run 3h 12m', 1, true) and rec:find('this run 10m', 1, true), tostring(rec))
    assert(PR.record(6, PR.data) == nil, 'no record for a job never prestiged')
    hear(1, '[MG:P]H|DRK|0,0,0,0,0|0,0,0,0,0|0|-1'); assert(PR.record(8, PR.data) == nil, 'a run from before records shows nothing')
    hear(1, '[MG:P]DONE|DRK|1|11520|11520'); assert(PR.flash and PR.flash.done and PR.flash.took == 11520 and PR.flash.best, 'run done'); frame()
    hear(1, '[MG:P]DONE|DRK|1|-1|0'); assert(PR.flash.done and not PR.flash.took, 'an untimed run'); frame()
    assert(PR.duration(59) == 'under a minute' and PR.duration(3 * 3600 + 12 * 60) == '3h 12m')
    cmd({ command = '/mist prestige' }); frame(); PR.close()
    T.add = add
end
do -- our own items (in the game's files, not VanaCore's tables), like the Bulwark of Forever (a made-up id: the real
   -- item list above has already been asked about every real one)
    local L, E = require('mist.lib'), require('mist.equip')
    local logged, oldlog, oldgame = {}, vana.log, vana.game.item
    vana.log = function (t) logged[#logged + 1] = t end
    vana.game.item = function (id) if id == 64997 then return { id = 64997, name = 'Bulwark of Forever', slots = 2, level = 1, jobs = 8388606, races = 510, shield_size = 3, description = 'DEF:10 HP+20 MP+20' } end end
    local i = L.itemdata(64997)
    assert(i and i.name == 'Bulwark of Forever' and i.own and i.category == 'armor', 'an own item read from the game')
    assert(L.itemdata(64997) == i and #logged == 1 and logged[1]:find('64997'), 'read once, said once: ' .. tostring(logged[1]))
    assert(L.itemdata(4112).name == 'Potion' and not L.itemdata(4112).own, 'VanaCore\'s tables first')
    assert(L.itemdata(64998) == nil and #logged == 2, 'an id nobody has: nil, said once')
    assert(L.itemdata(0) == nil and L.itemdata(65535) == nil, 'no item')
    -- the equip list offers it for the off hand
    local bag = { capacity = 81, [1] = { id = 64997, count = 1 } }
    local oldc = vana.game.container; vana.game.container = function (b) return b == 0 and bag or nil end
    local ok, list = pcall(E.fits, 1, { player = { main_job = 8, main_job_level = 1, sub_job = 0, sub_job_level = 0 } })
    vana.game.container = oldc
    assert(ok, tostring(list))
    local found = false; for _, r in ipairs(list) do if r.id == 64997 then found = true end end
    assert(found, 'the Bulwark is offered for the off hand')
    vana.log, vana.game.item = oldlog, oldgame
end
do  -- skillchains
    local N, d = require('mist.chain'), store.data
    local Y = require('mist.layout')
    local ability = vana.game.abilities
    vana.game.abilities = function() return bits(224, { 32, 40, 41, 42 }) end          -- Fast, Vorpal, Swift and Savage Blade
    WIN, TYPED = {}, nil; N.forget(); d.chain.on = true
    local function after(s) skipped = skipped + s; frame() end
    local function names() local l = {}; for _, r in ipairs(N.rows) do l[#l + 1] = r.name .. '>' .. N.PROPS[r.made] end return table.concat(l, ',') end
    after(1); assert(not N.shown, 'nothing open')
    ACTION(3, 40, MOB, 188); after(0.1); assert(not N.shown, 'a miss opens nothing')
    ACTION(3, 40, 105, 185); after(0.1); assert(not N.on[105], 'a player is not a monster')
    ACTION(1, 40, MOB, 185); after(0.1); assert(not N.shown, 'a plain hit is not a move')
    ACTION(3, 168, MOB, 185); after(0.1); assert(N.shown and N.shown.name == 'Hexa Strike' and N.shown.links == 0)      -- Fusion
    assert(names() == 'Savage Blade>Light,Swift Blade>Gravitation', names())
    after(9.7); assert(N.shown, 'open for ten seconds'); after(0.3); assert(not N.shown, 'and closed')
    ACTION(3, 168, MOB, 185); after(4); ACTION(3, 42, MOB, 185, 288); after(0.1)        -- Savage Blade on it: Light
    assert(N.shown.made == 13 and N.shown.open == 9 and N.shown.links == 1 and names() == '', 'Light, for nine seconds')
    after(4); ACTION(3, 10, MOB, 185, 288); after(0.1); assert(N.shown.made == 15 and N.shown.open == 8 and N.shown.links == 2, 'Light on Light')
    after(8); assert(not N.shown)
    ACTION(11, 1030, MOB, 110); after(0.1); assert(N.shown.props[1] == 6, "a Trust's move opens too"); N.forget()
    ACTION(13, 598, MOB, 317); after(0.1); assert(N.shown.name == 'Predator Claws' and N.shown.props[1] == 12, "an avatar's move, by its name")
    ACTION(4, 540, MOB, 2, 386); after(0.1); assert(N.shown.made == 14, 'one that heals, made with a spell'); ACTION(4, 144, MOB, 2); after(0.1); assert(N.shown.made == 14, 'a plain spell changes nothing')
    ACTION(3, 40, MOB + 1, 185); after(0.1); assert(N.shown.made == 14 and N.on[MOB + 1], "another monster's is its own")
    for _, f in ipairs(h.packet_in) do f({ id = 0x028, data = 'short' }) end
    assert(cmd({ command = '/mist skillchains' }) and not d.chain.on); assert(cmd({ command = '/mist chain' }) and d.chain.on)
    d.chain.rows = 1; ACTION(3, 168, MOB, 185); after(0.1); Y.edit = true; after(0.1); N.forget(); after(0.1); assert(#N.rows == 2, 'an example while moving things'); Y.edit = false; d.chain.rows = 4
    -- it starts under the target, wherever that was put; a place of its own is kept
    local s = Y.defaults(); s.version, s.scale, s.target.y, s.chain = 5, 0.68, 190, nil; Y.fill(s); assert(s.chain.y == 265 and s.chain.ax == 0.5 and s.chain.rows == 4 and s.chain.on, s.chain.y)
    s.chain.y = 500; Y.fill(s); assert(s.chain.y == 500)
    -- every weapon skill the game names has the server's properties
    local V = require('mist.moves')
    if next(vana.gamedata.weapon_skills) then for id, w in pairs(vana.gamedata.weapon_skills) do assert(#(w.skillchains or {}) == 0 or V.WS[id], w.name) end end
    vana.game.abilities = ability; N.forget()
end
do  -- the radio: a pretend player, the kit's real album list
    local RD, d, u8 = require('mist.radio'), store.data, require('mist.lib')
    local o, ofs, opaths, inj, ld, js, env = d.radio, vana.fs, vana.paths, vana.packets.inject, nil, vana.json, os.getenv
    local K, V2, orders, mode, bad = os.getenv('XIFOREVER'), {}, {}, 'stopped', {}
    REALFS(); vana.paths = { game = 'GAME', install = K .. '/VanaCore' }; vana.json = { decode = JSON or function() end }
    vana.packets.inject = function(incoming, id, b) assert(incoming and id == 0x060 and #b == 8); V2[#V2 + 1] = b:byte(7) end
    RD.mci = function(c)
        orders[#orders + 1] = c
        if c:match('^open') then if bad[c:match('"(.-)"')] then return nil end mode = 'opened'; return '1' end
        if c:match('^play') or c:match('^resume') then mode = 'playing' elseif c:match('^pause') then mode = 'paused' end
        return c:match('length$') and '200000' or c:match('position$') and '5000' or c:match('mode$') and mode or ''
    end
    RD.found = true; RD.albums = { { id = 'A', name = 'First', n = 3 }, { id = 'B', name = 'Second', n = 2 } }
    RD.songs = {}; for i = 1, 5 do RD.songs['s' .. i] = { id = 's' .. i, path = 'p' .. i, title = 'Song ' .. i, artist = 'Band', album = i < 4 and 'First' or 'Second', of = i < 4 and 'A' or 'B' } end
    local function run(sec) for _ = 1, math.ceil(sec / 0.3) do skipped = skipped + 0.3; frame() end end
    WIN, TYPED = {}, nil; run(1); assert(RD.state == 'stopped' and #V2 == 0, 'silent until asked, and the game keeps its music')
    cmd({ command = '/mist radio play' }); run(0.3); assert(RD.state == 'playing' and V2[1] == 0, 'the game goes quiet')
    local n = #V2; run(3); assert(#V2 >= n + 2 and V2[#V2] == 0, 'and is kept quiet')
    n = #V2; for _, f in ipairs(h.packet_in) do f({ id = 0x05F, data = string.rep('\0', 8) }) end; run(0.3); assert(#V2 > n and V2[#V2] == 0, 'at once when a fight changes the track')
    cmd({ command = '/mist radio pause' }); run(0.3); assert(RD.state == 'paused' and V2[#V2] == 127, 'paused: the game has its music back'); run(6); n = #V2; run(3); assert(#V2 == n, 'and is left alone after that')
    cmd({ command = '/mist radio play' }); run(0.3); assert(orders[#orders]:match('mode') and RD.state == 'playing' and V2[#V2] == 0)
    local heard = { [RD.song().id] = 1 }
    for _ = 1, 4 do mode = 'stopped'; run(0.6); heard[RD.song().id] = (heard[RD.song().id] or 0) + 1 end
    for i = 1, 5 do assert(heard['s' .. i] == 1, 'every song once before any comes again') end
    local last = RD.song().id; mode = 'stopped'; run(0.6); assert(RD.song().id ~= last, 'never the same twice running')
    local a1 = RD.song().id; cmd({ command = '/mist radio next' }); cmd({ command = '/mist radio back' }); assert(RD.song().id == a1, 'back')
    o.album_A = false; for _ = 1, 8 do cmd({ command = '/mist radio next' }); assert(RD.song().of == 'B', 'only ticked albums') end
    bad.p4 = true; for _ = 1, 4 do cmd({ command = '/mist radio next' }); assert(RD.song().id == 's5' and RD.state == 'playing', 'a broken file is passed over') end
    bad.p5 = true; cmd({ command = '/mist radio next' }); run(0.3); assert(RD.state == 'stopped' and RD.note and V2[#V2] == 127, 'none can play: it stops and says so')
    o.album_B = false; cmd({ command = '/mist radio play' }); assert(RD.note:find('ticked')); o.album_A, o.album_B, bad = nil, nil, {}
    cmd({ command = '/mist radio play' }); run(1); local pt = vana.game.party; vana.game.party = function() return nil end
    run(10); assert(RD.state == 'playing', 'a zone does not stop it'); run(20); assert(RD.state == 'paused', 'logging out does'); vana.game.party = pt; run(1); assert(RD.state == 'playing', 'and it goes on when you are back')
    cmd({ command = '/mist radio' }); run(0.3); assert(not o.on and RD.state == 'stopped' and V2[#V2] == 127, 'turned off'); cmd({ command = '/mist radio' }); assert(o.on)
    cmd({ command = '/mist radio play' }); run(0.3); RD.unload(); assert(V2[#V2] == 127, 'unloaded: music back')
    RD.found = false; vana.packets.inject, vana.fs, vana.paths, vana.json = inj, ofs, opaths, js; RD.songs, RD.albums, RD.round, RD.at, RD.found = {}, {}, {}, 0, true
end
do  -- cooldowns
    local CD, d = require('mist.cooldowns'), store.data
    local o = d.cooldowns; WIN, TYPED = {}, nil; CD.forget(); CD.used = {}
    vana.game.abilities = function() return bits(224, { 512 + 35, 512 + 31, 512 + 184, 512 + 189 }) end
    local function at_(sec, ab, sp) skipped = skipped + sec; RECAST = { abilities = ab or {}, spells = sp or {} }; frame() end
    local function names() local l = {}; for _, r in ipairs(CD.rows) do l[#l + 1] = r.name .. (r.ready and '!' or '') end return table.concat(l, ',') end
    at_(1, {}); assert(names() == '', 'nothing used: ' .. names())
    at_(1, { [5] = 60 * 30, [1] = 60 * 300, [87] = 60 * 60 }, { [1] = 60 * 5 }); assert(names() == 'Cure,Provoke,Berserk', 'soonest first, and only what you have: ' .. names())
    assert(math.abs(CD.rows[2].now - 30) < 0.2 and CD.time(171) == '2:51' and CD.time(9.2) == '10' and CD.time(7200) == '2:00:00')
    at_(4, { [5] = 60 * 26, [1] = 60 * 296 }, { [1] = 60 }); at_(1, { [5] = 60 * 25, [1] = 60 * 295 }); assert(names() == 'Cure!,Provoke,Berserk', 'ready for a moment: ' .. names())
    at_(4, { [5] = 60 * 21, [1] = 60 * 291 }); assert(names() == 'Provoke,Berserk', 'and then gone: ' .. names()); assert(CD.rows[1].full == 30, 'the bar knows the whole wait')
    at_(1, { [1] = 60 * 290 }); assert(names() == 'Berserk', 'gone early (another job): no Ready')
    at_(1, { [216] = 60 * 60 }); assert(names() == 'Sambas', 'a shared timer: ' .. names())
    for _, f in ipairs(h.text_in) do f({ mode = 28, message = 'Adventurer uses Haste Samba.' }) end
    at_(1, { [216] = 60 * 59 }); assert(names() == 'Haste Samba', 'the one you used: ' .. names())
    at_(1, {}, { [1010] = 60 * 200 }); assert(names() == '', 'trusts are off'); o.trusts = true; at_(1, {}, { [1010] = 60 * 199 }); assert(names() == 'Zeid II'); o.trusts = false
    o.least = 40; CD.forget(); at_(1, { [5] = 60 * 30, [1] = 60 * 300 }); assert(names() == 'Berserk', 'short ones left out'); o.least = 0
    o.rows = 1; at_(1, { [5] = 60 * 29, [1] = 60 * 299 }); o.rows = 6; o.grow_up = true; at_(1, { [5] = 60 * 28 }); o.grow_up = false
    assert(cmd({ command = '/mist cooldowns' }) and not o.on); CD.rows = {}; at_(1, { [5] = 60 * 27 }); assert(#CD.rows == 0, 'turned off'); cmd({ command = '/mist cooldowns' }); assert(o.on)
    require('mist.layout').edit = true; CD.forget(); at_(1, {}); assert(#CD.rows == 3, 'an example while moving'); require('mist.layout').edit = false
    RECAST = nil; frame(); RECAST = { abilities = {}, spells = {} }
end
do  -- the portrait, its bars and gil
    local VT, d, o = require('mist.vitals'), store.data, store.data.vitals
    local tmp, ofs = os.tmpname(), vana.fs; os.remove(tmp); PORTRAITS = tmp; REALFS(); PF.refresh(); WIN, TYPED = {}, nil
    local dir, old = PF.dir(), out
    local art = raw_open(arg[1] .. '/art/portraits/mage.png', 'rb'):read('*a')
    local function put(n, b) vana.fs.create_dir(dir); assert(vana.fs.write(dir .. '/' .. n, b)); PF.refresh() end
    local function shot(sec) local t, p = {}, {}; skipped = skipped + (sec or 1); out = function(kind, a, ...) if kind == 'TXT' then t[select(5, ...)] = true elseif kind == 'IMG' then p[#p + 1] = { a, ... } end end; frame(); out = old; return t, p end
    assert(o.on and V.gaugewin, "the game's own HP window is hidden")
    vana.game.container = function(b) return b == 0 and { capacity = 81, [0] = { id = 65535, count = 1284630 } } or {} end
    VT.reset(); shot(); local t = shot(); assert(t['1,284,630'] and t.HP and t.MP and t.TP and t.Adventurer, 'name, bars and gil')
    o.gil = false; assert(not shot()['1,284,630']); o.gil = true
    -- which picture
    assert(PF.which('', 'Nobody', 8) == 'giant' and PF.which('', nil, nil) == 'swordsman' and PF.which('mage', 'x', 8) == 'mage' and PF.which('mine/gone.png', 'x', 3) == 'knight')
    put('ADVENTURER.png', art); assert(PF.which('', 'Adventurer', 3) == 'mine/ADVENTURER.png', 'named after the character')
    put('notes.txt', 'hello'); assert(#PF.mine() == 1, 'only pictures')
    -- your own picture: copied, never over another one, and the wrong files are refused with a reason
    local src = tmp .. '-src'; vana.fs.create_dir(src); vana.fs.write(src .. '/my face (1).png', art)
    local pick = assert(PF.add(src .. '/my face (1).png')); assert(pick == 'mine/my face _1_.png', pick)
    assert(PF.add(src .. '/my face (1).png') == pick, 'the same picture is not copied twice')
    vana.fs.write(src .. '/my face (1).png', art .. ' '); assert(PF.add(src .. '/my face (1).png') == 'mine/my face _1_-2.png', 'another of that name keeps both')
    vana.fs.write(src .. '/bad.png', 'not a picture'); local n, why = PF.add(src .. '/bad.png'); assert(not n and why:find('PNG, JPG or BMP'))
    n, why = PF.add(src .. '/x.gif'); assert(not n and why:find('only PNG')); n, why = PF.add(src .. '/none.png'); assert(not n and why:find('opened'))
    local sz = PF.size; PF.size = function() return 9000, 9000 end; n, why = PF.add(src .. '/my face (1).png'); assert(not n and why:find('too big')); PF.size = sz
    local dec = PF.decode; PF.decode = function() return nil end; n, why = PF.add(src .. '/my face (1).png'); assert(not n and why:find('cannot open')); PF.decode = dec
    -- the button: the file window opens after the settings are drawn; cancelling changes nothing
    local CF, asked = require('mist.config'), 0
    vana.ui.open_file = function() asked = asked + 1; return nil end; CF.open[1] = true; UI.press['Use my own picture...'] = true; frame(); UI.press = {}
    assert(asked == 1 and o.picture == '', 'cancelled'); vana.ui.open_file = function() return src .. '/my face (1).png' end
    UI.press['Use my own picture...'] = true; local s0 = saves; frame(); UI.press = {}; assert(o.picture == 'mine/my face _1_-2.png' and saves > s0, 'picked and kept')
    vana.ui.open_file = function() error('no window') end; UI.press['Use my own picture...'] = true; frame(); UI.press = {}; assert(PF.note:find('folder instead')); CF.open[1] = false; frame()
    -- read once, not every frame; again at another size
    shot(); local n0 = DECODED; for i = 1, 20 do shot(0.1) end; assert(DECODED == n0, 'decoded once'); d.scale = 0.5; shot(1); assert(DECODED == n0 + 1, 'and again at a new size'); d.scale = 1; shot(1)
    -- a deleted or broken pick falls back; the crop stays inside the picture
    put('my face _1_-2.png', 'broken'); PF.drop(true); local _, p = shot(); assert(o.on and #p > 0); o.picture = ''
    for _, wh in ipairs({ { 100, 100 }, { 1600, 900 }, { 300, 1200 } }) do for _, z in ipairs({ 1, 2.5, 4 }) do for _, at in ipairs({ 0, 0.5, 1 }) do
        local u0, v0, u1, v1 = PF.crop({ w = wh[1], h = wh[2] }, z, at, 1 - at); assert(u0 >= -1e-9 and v0 >= -1e-9 and u1 <= 1 + 1e-9 and v1 <= 1 + 1e-9 and math.abs((u1 - u0) * wh[1] - (v1 - v0) * wh[2]) < 0.01, 'a true square') end end end
    -- knocked out, no MP, full TP, no player yet
    local m = party.members[1]; local k = { m.hp, m.hpp, m.mp, m.mpp, m.tp }; m.hp, m.hpp, m.mp, m.mpp, m.tp = 0, 0, 0, 0, 3000; shot(); m.hp, m.hpp, m.mp, m.mpp, m.tp = unpack(k)
    local pl = vana.game.player; vana.game.player = function() return nil end; shot(); vana.game.player = pl; vana.game.container = function() error('no') end; shot(); shot()
    assert(cmd({ command = '/mist portrait' }) and not o.on and not V.gaugewin, "off: the game's own is back"); cmd({ command = '/mist portrait' }); assert(o.on and V.gaugewin)
    -- icons nobody moved make room once; moved ones stay
    local LY = require('mist.layout'); local a = { version = 4, status = { ax = 0, ay = 0, x = 34, y = 70 } }; LY.fill(a); assert(a.status.y == 284); a = { version = 4, status = { ax = 0.5, ay = 0, x = -102, y = 70 } }; LY.fill(a); assert(a.status.y == 70 and a.vitals.on)
    os.execute('rm -r "' .. tmp .. '" "' .. src .. '"'); vana.fs = ofs
end
io.stderr:write('ALL TESTS PASSED\n')
