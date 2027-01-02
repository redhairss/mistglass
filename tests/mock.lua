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
GLYPHS = raw_dofile('tests/widths.lua')
local dl = {}
function dl:AddImage(t, a, b, u, v, c) out('IMG', t, a[1], a[2], b[1], b[2], u[1], u[2], v[1], v[2], c) end
function dl:PushClipRect(a, b, c) assert(c == true); CLIPS = (CLIPS or 0) + 1; out('CLIP', a[1], a[2], b[1], b[2]) end
function dl:PopClipRect() CLIPS = CLIPS - 1; assert(CLIPS >= 0); out('CLIP') end
function dl:AddText(p, c, s) out('TXT', FONT or 'none', size, p[1], p[2], c, s) end
function dl:AddRectFilled(a, b, c, r) out('RECT', a[1], a[2], b[1], b[2], c, r or 0) end
function dl:AddRectFilledMultiColor(a, b, c, _, d) out('GRAD', a[1], a[2], b[1], b[2], c, d) end
function dl:AddRect(a, b, c) for _, l in ipairs({ { a[1], a[2], b[1], a[2] + 2 }, { a[1], b[2] - 2, b[1], b[2] }, { a[1], a[2], a[1] + 2, b[2] }, { b[1] - 2, a[2], b[1], b[2] } }) do out('RECT', l[1], l[2], l[3], l[4], c, 0) end end
function dl:AddCircleFilled(c, r, col) out('RECT', c[1] - r, c[2] - r, c[1] + r, c[2] + r, col, r) end
function dl:AddTriangleFilled(a, b, c, col) out('TRI', a[1], a[2], b[1], b[2], c[1], c[2], col) end
function dl:AddLine(a, b, c, w) local dx, dy = b[1] - a[1], b[2] - a[2]; local n = math.max(0.01, math.sqrt(dx * dx + dy * dy)); local ox, oy = -dy / n * (w or 1) / 2, dx / n * (w or 1) / 2; out('TRI', a[1] + ox, a[2] + oy, a[1] - ox, a[2] - oy, b[1] + ox, b[2] + oy, c); out('TRI', b[1] + ox, b[2] + oy, b[1] - ox, b[2] - oy, a[1] - ox, a[2] - oy, c) end
UI = { press = {}, set = {}, drag = nil, wheel = 0, depth = 0, colors = 0, vars = 0 }
local now_win
SPOT, NEXT = {}, { 0, 0, 0, 0 }
local imgui = { GetForegroundDrawList = function() return dl end,
    Begin = function(n) UI.depth = UI.depth + 1; now_win = n; SPOT[n] = { NEXT[1], NEXT[2], NEXT[3], NEXT[4] }; return true end, End = function() UI.depth = UI.depth - 1 end,
    BeginTabBar = function() return true end, EndTabBar = function() end, BeginTabItem = function() return true end, EndTabItem = function() end,
    InvisibleButton = function() return UI.click ~= nil and now_win == UI.over end, GetMousePos = function() if UI.drag and not UI.mouse then local g = UI.drag; local r = SPOT['Mistglass move ' .. g[1]]; g.at = g.at or r and { r[1] + r[3] / 2, r[2] + r[4] / 2 } or { -1, -1 }; return g.at[1] + g[2], g.at[2] + g[3] end local r = UI.over and SPOT[UI.over]; local c = UI.click or UI.mouse or r and { r[1] + r[3] / 2, r[2] + r[4] / 2 } or { -1, -1 }; return c[1], c[2] end, IsWindowHovered = function(f) assert(f == 4); return UI.over ~= nil end,
    CollapsingHeader = function() return true end, IsItemActive = function() return now_win == 'Mistglass macro line' or UI.drag ~= nil and now_win == 'Mistglass move ' .. UI.drag[1] end,
    IsItemHovered = function() return now_win == UI.over end, IsMouseClicked = function(b) return UI.click ~= nil and (UI.button or 0) == (b or 0) end, IsMouseDown = function() return UI.down == true end, GetMouseDragDelta = function() if UI.drag then return UI.drag[2], UI.drag[3] end return 0, 0 end,
    GetIO = function() return { MouseWheel = UI.wheel } end, Button = function(l) return UI.press[l] end, BeginPopup = function() return UI.popup end,
    PushStyleColor = function() UI.colors = UI.colors + 1 end, PopStyleColor = function(n) UI.colors = UI.colors - n end,
    PushStyleVar = function(i) assert(i, 'unknown style name'); UI.vars = UI.vars + 1 end, PopStyleVar = function(n) UI.vars = UI.vars - n end,
    Checkbox = function(l, t) if UI.set[l] ~= nil then t[1] = UI.set[l]; return true end return false end,
    SliderInt = function(l, t) if UI.set[l] ~= nil then t[1] = UI.set[l]; return true end return false end, SetTooltip = function() end,
    GetBackgroundDrawList = function() return dl end, AddFontFromFileTTF = function(f) return fix(f) end,
    PushFont = function(f, s) FONT, size = f, s end, PopFont = function() end, CalcTextSize = function(s) local w = 0; local real = FONT and GLYPHS[FONT:match('[^/]+$')]; if real then for i = 1, #s do w = w + (real[s:byte(i)] or 0.5) end return w * size, size end for i = 1, #s do w = w + (WIDTHS[s:byte(i)] or 0.47) * (FONT and FONT:find('Wide') and not s:sub(i, i):find('[%l ]') and 1.24 or 1) end return w * size * 0.84, size end }
for _, n in ipairs({ 'SetCursorScreenPos', 'SetNextWindowFocus', 'SetKeyboardFocusHere', 'PushItemWidth', 'PopItemWidth' }) do imgui[n] = function() end end
imgui.InputText = function(_, b, _, flags) if UI.letter then b[1] = b[1] .. UI.letter; UI.letter = nil; return bit.band(flags, 64) == 0 end if UI.typed then b[1] = UI.typed; UI.typed = nil; return true end return false end
package.loaded.imgui, package.loaded.d3d8, package.loaded.common = imgui, {}, true
imgui.SetNextWindowPos = function(p) NEXT[1], NEXT[2] = p[1], p[2] end; imgui.SetNextWindowSize = function(p) NEXT[3], NEXT[4] = p[1], p[2] end
for _, n in ipairs({ 'SameLine', 'TextUnformatted', 'Separator', 'PushID', 'PopID', 'OpenPopup', 'EndPopup', 'CloseCurrentPopup' }) do imgui[n] = function() end end
ImGuiStyleVar_WindowPadding, ImGuiStyleVar_WindowRounding, ImGuiStyleVar_FrameRounding = 2, 3, 12
local V, store, saves = {}, nil, 0
-- the settings window: open a page, then press something on it by its id (at = how far along a slider)
function OPENPAGE(page, sub) local CF = require('mist.config'); require('mist.layout').edit = false; CF.open[1] = true; CF.go(page, sub); UI.over, UI.click, UI.down = nil, nil, false end
function SEEK(id, frame)                    -- its place, scrolled to where it can be pressed
    local P = require('mist.panel'); P.scroll = 0
    for _ = 1, 60 do
        frame(); local r = P.hits[id]
        if r then local y = r[2] + r[4] / 2; if not r[5] or y > r[5] + 2 and y < r[6] - 2 then return r end end
        local s = P.scroll; P.scroll = s + 90; if s >= (P.most or 0) then break end
    end
end
function PRESS(id, frame, at)
    local r = SEEK(id, frame); if not r then error('nothing called ' .. id .. ' to press', 2) end
    local k = require('mist.panel').g.k; UI.button, UI.down = 0, true
    UI.over, UI.click = require('mist.layout').edit and 'Mistglass moving' or 'Mistglass settings', { at and r[1] + 10 * k + (r[3] - 20 * k) * at or r[1] + r[3] / 2, r[2] + r[4] / 2 }
    frame(); UI.click, UI.down, UI.over = nil, false, nil; frame()
end
TYPED, WATCH, PCT, WIN = nil, {}, 0, {}
local XP = 2140
vana = { chat = { input = function() return TYPED or '', TYPED ~= nil end }, encoding = { from_shift_jis = function(s) return (s:gsub('\129\105', '\239\188\136'):gsub('\129\106', '\239\188\137')) end },
    ashita = { parse_auto_translate = function(s) return s end }, on = function(n, f) h[n] = h[n] or {}; table.insert(h[n], f) end, log = print, packets = { last = function() end },
    settings = { register = function(o) store = { data = o.defaults, save = function() saves = saves + 1 end }; return store end },
    gameui = { window = function(n) return WIN[n] end, add = function() end, press = function(w, r) PRESSED = w .. r; return true end, watch = function(w, f) for _, n in ipairs(type(w) == 'table' and w or { w }) do WATCH[n] = f end return 1 end, hide = function(w) V[w] = true end, show = function(w) V[w] = nil end },
    ui = { screen = function() return 1920, 1080 end, interface_hidden = function() return false end },
    gamedata = { jobs = { [8] = { name = 'Dark Knight', short = 'DRK' }, [5] = { name = 'Red Mage', short = 'RDM' }, [1] = { name = 'Warrior', short = 'WAR' }, [3] = { name = 'White Mage', short = 'WHM' }, [13] = { name = 'Ninja', short = 'NIN' }, [4] = { name = 'Black Mage', short = 'BLM' } }, zones = { [107] = { name = 'South Gustaberg' } }, status_effects = { [40] = { name = 'Protect' }, [41] = { name = 'Shell' }, [80] = { name = 'STR Boost' } } } }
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
    party = function() return party end, zoning = function() return false end, character = function() if not NOBODY then return 'Adventurer', 101 end end, player_zone = function(z) return z end,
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
    GetDistance = function() return 900 end, GetName = function(_, i) return foe[i] and 'Added ' .. i or '' end, GetLocalPositionX = function(_, i) return foe[i][1] end, GetLocalPositionY = function(_, i) return foe[i][2] end }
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
require('mist.main'); FRESH = store.data.welcome; if arg[2] ~= 'welcome' then store.data.welcome = '' end; require('mist.radio').found = true        -- (its songs are looked for in its own test)
if os.getenv('MISTFONT') then store.data.font, store.data.words = os.getenv('MISTFONT'), tonumber(os.getenv('MISTWORDS') or 1); store.data.skin = os.getenv('MISTSKIN') or store.data.skin end      -- (pictures in another lettering)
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
function GEARCARD()                                             -- a piece with a lot to say
    gear(300, 'Wrong Name', 32, 34, { DEF = 46, STR = 5 }); vana.gamedata.jobs[8] = vana.gamedata.jobs[8] or { name = 'Dark Knight', short = 'DRK' }
    vana.game.item = function(id) return id == 300 and { name = 'Dusk Jerkin', level = 72, jobs = 256 + 2 + 4, flags = 0xC000, slots = 32, description = 'DEF:46 HP+20 STR+5 Accuracy+7 Attack+7\nEnhances "Double Attack" effect\nLatent effect: "Refresh"' } or nil end
    vana.gamedata.item_stats = function(e) return { mods = I[e.id] and I[e.id].mods or {}, augments = e.extra == 'AUG' and { STR = 4, HASTE_GEAR = 300 } or {}, stats = { HASTE_GEAR = { label = 'Haste', unit = 100, percent = true }, STR = { label = 'STR', unit = 1 } } } end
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
do -- Errol's list, 2026-12-25: the craft skills as the game sends them, the item box, the equipment sets
    local function rows(n, x, y, texts, off) local t = {}; for i = 1, n do t[i] = { id = i, text = texts and texts[i] or '', x = x, y = y + (i - 1) * 16, w = 88, h = 16, drawn = true, disabled = off == i } end return t end
    local function lines(texts, x, y) local t = {}; for i, s in ipairs(texts) do t[i] = { text = s, x = x, y = y + (i - 1) * 16, w = #s * 6.5, h = 14 } end return t end
    local craft = { { text = 'Craft Skills', x = 138, y = 51, w = 78, h = 14 } }
    for i, s in ipairs({ 'Fishing', 'Woodworking', 'Smithing', 'Goldsmithing', 'Clothcraft', 'Leathercraft', 'Bonecraft', 'Alchemy', 'Cooking' }) do local y = 53 + i * 14; craft[#craft + 1] = { text = s, x = 140, y = y, w = #s * 6.5, h = 14 }; craft[#craft + 1] = { text = 'Amateur', x = 240, y = y + 1, w = 45, h = 14 }; craft[#craft + 1] = { text = '(0)', x = 357, y = y, w = 18, h = 14 } end
    GAME.trdskill = { name = 'trdskill', x = 130, y = 48, w = 252, h = 92, scale = 1, cursor = -1, count = 0, focused = false, drawn = true, rows = {}, pictures = {}, lines = craft }
    GAME.iuse = { name = 'iuse', x = 1792, y = 48, w = 112, h = 42, scale = 1, cursor = 1, count = 3, focused = true, drawn = true, pictures = {}, rows = rows(2, 1808, 54, { 'Use', 'Drop' }, 2), lines = lines({ 'Use', 'Drop' }, 1813, 55) }
    GAME.mcres20 = { name = 'mcres20', x = 1792, y = 48, w = 112, h = 330, scale = 1, cursor = 4, count = 23, focused = true, drawn = true, pictures = {}, lines = {}, rows = rows(23, 1808, 54) }
    local M9 = { 'Edit', 'ChangeName', 'Copy', 'Paste', 'Delete', 'UseCurrent', 'Equip', 'Style Lock' }
    GAME.mcresmn = { name = 'mcresmn', x = 1697, y = 103, w = 112, h = 138, scale = 1, cursor = 1, count = 9, focused = true, drawn = true, pictures = {}, rows = rows(8, 1713, 109, M9, 4), lines = lines(M9, 1718, 110) }
    GAME.mcresed = { name = 'mcresed', x = 16, y = 48, w = 182, h = 190, scale = 1, cursor = 1, count = 16, focused = true, drawn = true, rows = rows(16, 40, 59), lines = {}, pictures = {} }
    local door = lines({ 'Which area do you want to exit to?', 'Stay in your room.', 'Area you entered from.', 'Change floors.', 'Select an area to exit to.' }, 30, 804); door[4].color = '#808080'
    GAME.mogdoor = { name = 'mogdoor', x = 16, y = 800, w = 366, h = 104, scale = 1, cursor = 1, count = 4, focused = true, drawn = true, pictures = {}, rows = rows(4, 20, 820, nil, 3), lines = door }      -- (made from the game's menu file and a player's picture)
    function SETLINE(n, s) WIN.titlewin = { name = 'titlewin', drawn = true, rows = {}, lines = { { text = 'Equipment Set (#' .. n .. ')', x = 20, y = 24 } } }; WIN.helpwind = { name = 'helpwind', drawn = true, rows = {}, lines = { { text = s, x = 136, y = 24 } } } end
end
local function place_small() local d = store.data; d.scale = 0.72; d.map.x, d.map.y = -124, 50; d.party.x, d.party.y = -20, -186; d.status.x, d.status.y = 20, 110; d.target.y = 160; d.chat.y = -30; d.menu.ax, d.menu.ay, d.menu.x, d.menu.y = 0, 0.5, 20, 63 end
local MAIN = { 'Status', 'Equipment', 'Magic', 'Items', 'Synthesis', 'Abilities', 'Party', 'Trade', 'Search', 'Linkshell', 'RegionInfo', 'Map' }
if os.getenv('MIST_SKIN') then store.data.skin = os.getenv('MIST_SKIN'); if store.data.radio then store.data.radio.on = false end end
if os.getenv('MIST_LAYOUT') then for i, j in ipairs({ 5, 1, 3, 13, 4 }) do party.members[i].main_job, party.members[i].main_job_level = j, 42 end; require('mist.layout').xiv(store.data) end
if arg[2] == 'pane' then             -- pane <main row> <window> [window...]: those windows of the game, up together
    JOB = 8; place_small(); local bag = {}
    for i, n in ipairs({ 'Shall Shell', 'Blind', 'Harvester', 'Rikonodo', 'Holy Bolt', 'Brass Grip +1', 'Empress Hairpin', "Deimos's Cuirass", 'Magna Gauntlets', 'Magna M Chausses' }) do vana.gamedata.items[900 + i] = { name = n }; bag[i] = { id = 900 + i, count = 1 } end
    vana.game.container = function(b) return b == 0 and bag or nil end; L.item = function(d2, id, x, y, z) L.image(d2, 'menu/equipment', x, y, z, z, 1); return true end
    win('menuwind', MAIN, tonumber(arg[3])); skipped = 1; frame(); WIN = {}; for i = 4, #arg do WIN[arg[i]] = assert(GAME[arg[i]], arg[i]) end
    for i = 1, 40 do skipped = skipped + 0.05; frame() end; out('CUT'); frame(); return
end
if arg[2] == 'errol' then            -- errol <window> [window...]: the same with the main menu waiting behind
    JOB = 8; place_small(); win('menuwind', MAIN, 4); skipped = 1; frame(); WIN = {}; for i = 3, #arg do WIN[arg[i]] = assert(GAME[arg[i]], arg[i]); if arg[i] == 'mcres20' then SETLINE(4, 'Dynamis') end end
    if WIN.iuse then WIN.inventor.focused = false end; for i = 1, 40 do skipped = skipped + 0.05; frame() end; out('CUT'); frame(); return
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
    kit(); if arg[3] == 'card' then GEARCARD(); local b2 = vana.game.container(0); b2[4] = { id = 300, extra = 'AUG' }; I[300].level = 30 end; JOB = 8; store.data.scale = 0.72; win('menuwind', { 'Status', 'Equipment', 'Magic' }, 2); skipped = 1; frame(); FIRE('menuwind', 'select', 2); skipped = 1.2; frame(); if arg[3] == 'pick' then FIRE('menuwind', 'right', 2); FIRE('menuwind', 'down', 2); FIRE('menuwind', 'down', 2); FIRE('menuwind', 'select', 2); FIRE('menuwind', 'down', 2) end
    do local G = require('mist.locks'); G.known, G.mask = true, 1 + 32 + 2 ^ 13 end   -- (as with auto-gear: three slots locked)
    if arg[3] == 'pick' then FIRE('menuwind', 'cancel', 2); local Q2 = require('mist.equip'); Q2.open.list = nil; FIRE('menuwind', 'select', 2) end
    if arg[3] == 'card' then for _ = 1, 1 do FIRE('menuwind', 'right', 2) end; FIRE('menuwind', 'down', 2); FIRE('menuwind', 'down', 2); if arg[4] then FIRE('menuwind', 'select', 2); local imgui, mv = require('imgui'), 0; UI.over = 'Mistglass gear'; imgui.GetMousePos = function() mv = mv + 0.01; return 300 + mv, 425 end end end
    for i = 1, 80 do skipped = skipped + 0.02; frame() end; out('CUT'); frame(); return
end
if arg[2] == 'talk' or arg[2] == 'speak' then TALK = { h = h, frame = function () frame() end, wait = function (n) skipped = skipped + n; frame() end, store = store, cmd = cmd, out = out, place_small = place_small, dir = dir, capture = function (f) local o = out; out = f; frame(); out = o end }; raw_dofile('tests/' .. arg[2] .. '.lua'); return end
if arg[2] == 'keys' then KEYS = { h = h, frame = function () frame() end, wait = function (n) skipped = skipped + n; frame() end, store = store, cmd = cmd, out = out, place_small = place_small, dir = dir }; raw_dofile('tests/shortcuts.lua'); return end
if arg[2] == 'crossbar' then CROSS = { h = h, frame = function () frame() end, wait = function (n) skipped = skipped + n; frame() end, store = store, cmd = cmd, out = out, place_small = place_small, bits = bits }; REAL = real; raw_dofile('tests/crossbar.lua'); return end
if arg[2] == 'qol' or arg[2] == 'give' then QOL = { h = h, frame = function () frame() end, wait = function (n) skipped = skipped + n; frame() end, store = store, cmd = cmd, out0 = out, out = function (f) out = f end, party = party, hear = hear, place_small = place_small, UI = UI, GAME = GAME, win = win, MAIN = MAIN }; raw_dofile('tests/' .. arg[2] .. '.lua'); return end
if arg[2] == 'extras' then EXTRAS = { h = h, frame = function () frame() end, wait = function (n) skipped = skipped + n; frame() end, store = store, cmd = cmd, out0 = out, out = function (f) out = f end, party = party, hear = hear, place_small = place_small, UI = UI }; raw_dofile('tests/extras.lua'); return end
if arg[2] == 'outfits' then OUTFITS = { h = h, frame = function () frame() end, wait = function (n) skipped = skipped + n; frame() end, kit = kit, gear = gear, store = store, cmd = cmd, win = win, out = out, party = party }; REAL = real; raw_dofile('tests/outfits.lua'); return end
if arg[2] == 'gearsets' then GEARSETS = { h = h, frame = function () frame() end, wait = function (n) skipped = skipped + n; frame() end, kit = kit, gear = gear, store = store, cmd = cmd, win = win, out = out, party = party }; REAL = real; raw_dofile('tests/gearsets.lua'); return end
if arg[2] == 'lists' then
    JOB = 8; local d = store.data
    d.scale = 0.72; d.map.x, d.map.y = -124, 50; d.party.x, d.party.y = -20, -186; d.status.x, d.status.y = 20, 110; d.target.y = 160; d.chat.y = -30; d.menu.ax, d.menu.ay, d.menu.x, d.menu.y = 0, 0.5, 20, 63 if os.getenv('MIST_SKIN') then d.status.ax, d.status.x, d.status.y = 0, 745, 18; if d.help then d.help.on = false end end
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
-- the quest log's packets: what is open, as the server sends it (numbers as in maps/marks.lua)
local function LOG(missions, quests)
    local function w(n) return string.char(n % 256, math.floor(n / 256) % 256, 0, 0) end
    local function send(body, kind) body = ('\0'):rep(4) .. body; for _, f in ipairs(h.packet_in) do f({ id = 0x56, data = body .. ('\0'):rep(36 - #body) .. w(kind) }) end end
    send(w(2) .. w(missions.nation or 65535) .. w(missions.zilart or 65535) .. w(missions.cop or 65535), 0xFFFF)
    for kind, list in pairs(quests or {}) do
        local b = {}; for i = 1, 32 do b[i] = 0 end
        for _, n in ipairs(list) do local i = math.floor(n / 8) + 1; b[i] = b[i] + 2 ^ (n % 8) end
        send(string.char(unpack(b)), kind)
    end
end
if arg[2] == 'minimap' then          -- minimap <zone> <x> <y> [game]: from the real files, a map pack's first
    local G, K = require('mist.gamemap'), os.getenv('XIFOREVER')
    G.list = arg[6] and {} or { K .. '/Ashita/polplugins/DATs/Remapster/' }; vana.paths.game = K .. '/Game/SquareEnix/FINAL FANTASY XI'
    local zone = tonumber(arg[3]); local id = G.files.zones[zone][0][1]
    map_table({ { zone, 0, 2, id - 5312, -256, -256 } }); for _, m in ipairs(party.members) do m.zone = zone end
    local dx, dy = tonumber(arg[4]) - 60, tonumber(arg[5]) + 190; for _, t in ipairs({ at, foe }) do for i, p in pairs(t) do t[i] = { p[1] + dx, p[2] + dy } end end
    L.texture = function(d) local n = os.tmpname(); local f = raw_open(n, 'wb'); f:write(d); f:close(); return { ptr = n } end
    if arg[7] then LOG({ zilart = 10 }); require('mist.layout'); store.data.map.shops = true end      -- (and with the headstones open)
    place_small(); skipped = 1; frame(); out('CUT'); frame(); return
end
if arg[2] == 'marks' then            -- marks <zone> [list|places|show|near]: the big map with a mission's places on it
    local ok, zones = pcall(raw_dofile, GD .. 'zones.lua'); vana.gamedata.zones = zones
    local P = { HasKeyItem = function(_, id) return id == 241 or id == 239 or id == 240 end, GetMountRecast = function() return 0 end }; local AC = AshitaCore; local MM = AC.GetMemoryManager()
    AshitaCore = setmetatable({ GetMemoryManager = function() return setmetatable({ GetPlayer = function() return P end }, { __index = MM }) end }, { __index = AC })
    if arg[5] then                   -- (on the game's own picture)
        local G, K = require('mist.gamemap'), os.getenv('XIFOREVER'); local zone = tonumber(arg[3]); G.list = { K .. '/Ashita/polplugins/DATs/Remapster/' }; vana.paths.game = K .. '/Game/SquareEnix/FINAL FANTASY XI'
        map_table({ { zone, 0, 1, G.files.zones[zone][0][1] - 5312, -272, -272 } }); store.data.marks.real = true
        L.texture = function(d) local n = os.tmpname(); local f = raw_open(n, 'wb'); f:write(d); f:close(); return { ptr = n } end
    end
    LOG({ nation = 65535, zilart = 10 }, { [0x78] = { 3, 7, 20 }, [0x68] = { 15, 2 }, [0xA8] = {}, [0xB8] = {} })
    place_small(); store.data.menu.atlas = true; win('menuwind', MAIN, 12); skipped = 1; frame(); FIRE('menuwind', 'select', 12); skipped = 1.2; frame()
    local A = require('mist.atlas'); local q = A.open
    for i, a in ipairs({ 1 }) do A.open.row = 6; A.act('select'); for n, r in ipairs(q.areas) do if r.id == tonumber(arg[3]) then q.at = n end end; A.act('select') end
    if arg[4] == 'list' or arg[4] == 'places' or arg[4] == 'near' then A.open.row = 5; A.act('select'); if arg[4] ~= 'list' then A.act('select') end if arg[4] == 'near' then A.act('up'); A.act('select') end
    elseif arg[4] == 'show' then A.open.row = 7; A.act('select') end
    if arg[6] then                   -- (a way from Wayfarer, as a file: what core/link.lua sends)
        local WY = require('mist.way'); WY.now = raw_dofile(arg[6]); A.act('up'); A.act('select'); WY.version = WY.version + 1; A.open.want = nil; A.open.zoom = 1
    end
    for i = 1, 60 do skipped = skipped + 0.02; frame() end; out('CUT'); frame(); return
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
if arg[2] == 'moogle' then           -- moogle <moogle|places|receive|send|storage> [own]: what a moogle opens, all together
    JOB = 8; if arg[4] then place_small() end; for n2, w2 in pairs(raw_dofile('tests/moogle.lua')[arg[3]]) do WIN[n2] = w2 end; L.item = function(d2, id, x, y, z) L.image(d2, 'menu/equipment', x, y, z, z, 1); return true end
    require('mist.slots').gil.post1[1] = 217; for i = 1, 40 do skipped = skipped + 0.05; frame() end; out('CUT'); frame(); return
end
if arg[2] == 'marks' then            -- marks [own]: the last boss down, a run's Relic Marks
    if arg[3] then place_small() end; L.item = function() return false end
    for _, s in ipairs({ "Boss 1 of 5: Zu'Vho Ironback! It waits for your first hit.", "Zu'Vho Ironback falls! +1 Relic Mark (you have 41).", 'Skarnwing falls! +5 Relic Marks (you have 46).' }) do hear(1, '[Boss Rush] ' .. s) end
    for i = 1, 200 do skipped = skipped + 0.05; frame() end
    for _, s in ipairs({ 'Duke Malvorath falls! +4 Relic Marks (you have 50).', 'Grade S pays 3 more: you have 53.', 'All five are down! That is clear number 7. You go back in 20 seconds.' }) do hear(1, '[Boss Rush] ' .. s) end
    hear(121, 'Notorious monster defeated: 25 Battle Marks (total: 537).')
    for i = 1, 20 do skipped = skipped + 0.05; frame() end; out('CUT'); frame(); return
end
if arg[2] == 'hotbar' then           -- hotbar [own|pick|tip]: a mage's hotbar and the bag counter
    if arg[3] == 'own' then place_small() end; L.item = function(d2, id, x, y, z, a) L.image(d2, 'menu/items', x, y, z, z, a); return true end
    local HB = require('mist.hotbar'); HB.data, HB.save = store.data, function() end; skipped = 1; frame()
    local function m(n, enemy) return { cmd = '/ma', name = n, on = 'auto', who = { enemy = enemy, self = not enemy, ally = not enemy } } end
    local function j(n, enemy) return { cmd = '/ja', name = n, on = 'auto', who = { enemy = enemy, self = not enemy, ally = false } } end
    for i, v in pairs({ m('Cure'), m('Cure IV'), m('Stone', true), m('Fire', true), m('Dia II', true), j('Provoke', true), j('Berserk'), { cmd = '/ws', name = 'Fast Blade', on = 'auto', who = { enemy = true } }, { cmd = '/item', name = 'Potion', id = 4112, on = 'auto', who = { self = true } }, { name = 'Nuke', lines = { '/ma "Stone" <t>', '/wait 2' } }, { name = 'Rest', lines = { '/heal' } } }) do HB.put(i, v) end
    vana.game.spells = function() return bits(128, { 1, 4, 24, 144, 159 }) end; vana.game.abilities = function() return bits(224, { 32, 512 + 31, 512 + 35 }) end
    local bag = { capacity = 81 }; for i = 1, 63 do bag[i] = { id = i == 1 and 4112 or 500, count = i == 1 and 7 or 1 } end; vana.game.container = function(b) return b == 0 and bag or b == 5 and { capacity = 81, [1] = { id = 5, count = 1 } } or nil end
    RECAST = { abilities = { [5] = 60 * 12 }, spells = { [144] = 60 * 3 } }
    for i = 1, 5 do skipped = skipped + 0.6; frame() end; RECAST.abilities[5], RECAST.spells[144] = 60 * 7, 60
    if arg[3] == 'pick' then HB.edit(12); HB.act('down') elseif arg[3] == 'tip' then UI.over, UI.mouse = 'Mistglass hotbar', { HB.at.x + 70 * HB.at.k, HB.at.y + 20 * HB.at.k } end
    for i = 1, 5 do skipped = skipped + 0.05; frame() end; out('CUT'); frame(); return
end
if arg[2] == 'welcome' then skipped = 1; for i = 1, 20 do skipped = skipped + 0.1; frame() end out('CUT'); frame(); return end
if arg[2] == 'partymenu' then place_small(); skipped = 1; party.members[4].target_index = party.members[4].target_index or 0; for i = 1, 30 do skipped = skipped + 0.1; frame() end      -- partymenu: right clicked someone in the party list
    local q = SPOT['Mistglass party']; UI.over, UI.click, UI.button = 'Mistglass party', { q[1] + q[3] * 0.3, q[2] + q[4] * 0.4 }, 1; frame(); UI.click, UI.button = nil, nil; skipped = skipped + 0.1; frame()
    local o = require('mist.mates').on; UI.over, UI.mouse = 'Mistglass party menu', { o.box[1] + 60, o.box[2] + 100 * 0.72 }; out('CUT'); frame(); return
end
if arg[2] == 'effect' then           -- effect <id> [party]: the mouse on a status icon
    vana.gamedata.status_effects = raw_dofile(GD .. 'status_effects.lua'); skipped = 1; frame(); local at, H = nil, require('mist.hud')
    for _, s in ipairs(H.spots) do if s[4] == tonumber(arg[3]) and (s[5] ~= nil) == (arg[4] == nil) then at = at or s end end
    UI.mouse = { at[1] + 5, at[2] + 5 }; skipped = 2; frame(); out('CUT'); frame(); return
end
if arg[2] == 'page' then             -- page <page> [sub] [scroll]: a page of the settings
    skipped = 1; frame(); OPENPAGE(arg[3], arg[4] ~= '-' and arg[4] or nil); for i = 1, 20 do skipped = skipped + 0.1; frame() end; require('mist.panel').scroll = tonumber(arg[5] or 0); frame(); out('CUT'); frame(); return
end
if arg[2] == 'setups' then           -- the settings' Hotbar page with saved setups
    local HB = require('mist.hotbar'); vana.gamedata.jobs[8].short = 'DRK'; HB.data, HB.save = store.data, function() end; JOB = 8; skipped = 1; frame()
    HB.put(1, { cmd = '/ja', name = 'Souleater' }); HB.put(2, { cmd = '/ja', name = 'Berserk' }); JOB = nil; skipped = 2; frame()
    for i, n in ipairs({ 'Cure', 'Dia', 'Stone', 'Blind', 'Bio' }) do HB.put(i, { cmd = '/ma', name = n, on = 'auto' }) end; HB.store('Solo'); HB.store('Raid night'); HB.wear('Solo'); require('mist.config').sure = 'setup.Solo'
    OPENPAGE('hotbar', 'hotbar'); require('mist.config').sure = 'setup.Solo'; for i = 1, 20 do skipped = skipped + 0.1; frame() end; if arg[3] then require('mist.panel').scroll = tonumber(arg[3]) end; frame(); out('CUT'); frame(); return
end
if arg[2] == 'loot' then             -- loot [own]: what you just got, and the second chat window
    if arg[3] then place_small() end; L.item = function(d2, id, x, y, z) L.image(d2, 'menu/equipment', x, y, z, z, 1); return true end
    hear(9, 'Wren : Anyone up for the Gusgen Mines run tonight?'); hear(14, '<Halden> Selling two stacks of fire crystals in Bastok, cheap.'); hear(28, 'Aldric hits the Goblin Smithy for 91 points of damage.')
    cmd({ command = '/mist split battle' }); skipped = 1; frame()
    for _, s in ipairs({ 'Adventurer obtains an earth crystal.', 'Adventurer obtains an earth crystal.', 'Adventurer obtains 1250 gil.', "Adventurer obtains a slice of cockatrice meat.", 'Obtained key item: Airship pass.' }) do hear(127, s) end
    for i = 1, 20 do skipped = skipped + 0.05; frame() end; out('CUT'); frame(); return
end
if arg[2] == 'update' then           -- update [working|failed]: the new version window
    local U = require('mist.update'); place_small(); skipped = 1; frame()
    U.found = { version = '0.9.0', notes = { 'A message in the game when a new version is out, with a button that installs it.', 'Updates fetch only the files that changed and keep your settings.', 'Shops in glass.' }, files = {} }
    U.state, U.shown, U.note, U.part = arg[3] or 'found', true, arg[3] == 'failed' and 'a file could not be fetched' or 'Fetching 3 of 7', 0.45
    for i = 1, 20 do skipped = skipped + 0.05; frame() end; out('CUT'); frame(); return
end
if arg[2] == 'timers' then           -- timers: the boss timer bars in the middle of a fight
    place_small(); store.data.skin = arg[3] or 'glass'; store.data.timers.scale = 1; store.data.scale = 1; skipped = 1; frame(); store.data.skin = arg[3] or 'glass'
    local function D(l) hear(1, '[Dungeon] ' .. l) end
    local ge = vana.game.entity; vana.game.entity_count = function() return 3 end; vana.game.entity = function(i) if i == 2 then return { name = 'Marquis Velthaur', hpp = 44, index = 2 } end return ge(i) end
    D('Welcome to The Rimehollow (Normal). Cold.'); D('(7 of 7) End this.'); D('Boss ahead: Marquis Velthaur! He turns magic aside.'); skipped = skipped + 7; frame()
    D('Marquis Velthaur is warded! Magic does half damage for 15 seconds. Weapons go through.'); skipped = skipped + 2; D('Marquis Velthaur calls for help! The helpers run off after 45 seconds.'); skipped = skipped + 1
    D('Marquis Velthaur winds up for something big! Stun it or hit it hard within 8 seconds.')
    for i = 1, 40 do skipped = skipped + 0.05; frame() end; out('CUT'); frame(); return
end
if arg[2] == 'rush' then             -- rush [next|blessing|last]: Boss Rush's banners
    place_small(); if arg[4] == 'mine' then local d = store.data; d.scale = 0.68; d.target.y, d.foe.y, d.chain.y = 130, 180, 270; d.status.ax, d.status.x, d.status.y = 0.5, 24, 20 end
    skipped = 1; frame()
    hear(1, '[Boss Rush] Rest: everyone is healed. Duke Malvorath comes in 25 seconds.')
    if arg[3] == 'blessing' then hear(1, '[Boss Rush] Blessing: Tailwind! Until the run is over: Haste +3%, Fast Cast +3%.') end
    if arg[3] == 'stun' or arg[3] == 'magic' then hear(1, '[Boss Rush] Boss 5 of 5: Duke Malvorath! It waits for your first hit.') end
    if arg[3] == 'stun' then hear(1, '[Boss Rush] Duke Malvorath winds up for something big! Stun it or hit it hard within 8 seconds.'); hear(110, 'Duke Malvorath readies Bloodrake.') end
    if arg[3] == 'move' then hear(1, '[Boss Rush] Boss 5 of 5: Duke Malvorath! It waits for your first hit.'); hear(110, 'Duke Malvorath readies Bloodrake.') end
    if arg[3] == 'magic' then hear(1, '[Boss Rush] Duke Malvorath is guarded! Physical damage is halved for 15 seconds. Magic goes through.') end
    if arg[3] == 'last' then hear(1, '[Boss Rush] Only Quillon is left, at 19% HP, and fights harder!') end
    for i = 1, 12 do skipped = skipped + 0.05; frame() end; out('CUT'); frame(); return
end
if arg[2] == 'prestige' then         -- prestige [page|name|new]: the Prestige server add-on's lines, from its real settings
    place_small(); skipped = 1; frame()
    local S2 = raw_dofile(os.getenv('PRESTIGE_SETTINGS') or '../xi-prestige/mod/files/prestige/lua/prestige_settings.lua')
    local PR = require('mist.prestige')
    for i = 1, 24 do local name = PR.JOBS[i] or '-'
        for _, b in ipairs(S2.BONUSES[name] or {}) do hear(1, ('[MG:P]J|%s|%s|%s'):format(name, b[2], table.concat(b[3], ','))) end
        if S2.CAPSTONES[name] then hear(1, ('[MG:P]C|%s|%s'):format(name, S2.CAPSTONES[name][3])) end
    end
    hear(1, '[MG:P]R|1|0,0,0,0,0,2,0,5,0,0,0,0,0,1,0,0,0,0|1,7,1,1,1,75,1,12,1,1,1,1,1,75,1,1,1,1|1,3,5,8,12|75|1,3,6,10,18|8|2840|8,6,5,4,3|20')
    if arg[4] == 'tim' then hear(1, '[MG:P]R|1|' .. ('0,'):rep(23) .. '3|' .. ('75,'):rep(22) .. '-1,75|1,3,5,8,12|75|1,3,6,10,18|24|2840|8,6,5,4,3|20') end
    if arg[4] == 'new4' then hear(1, '[MG:P]R|1|0,0,0,0,0,2,0,5,0,0,0,0,0,1,0,0,0,0,1,0,0,0|1,7,1,1,1,75,1,12,1,1,1,1,1,75,1,1,1,1,34,1,1,75|1,3,5,8,12|75|1,3,6,10,18|8|2840|8,6,5,4,3|20') end
    local ent2 = vana.game.entity; vana.game.entity = function(i) local e = ent2(i); if e and i == 0x401 then e.name, e.name_x, e.name_top, e.name_bottom = 'Adventurer', 960, 470, 488 end; return e end
    hear(1, ('[MG:P]H|DRK|%d,%d,%d,%d,%d|11520,9000,8100,7700,0|7700|3125'):format(os.time() - 86400 * 9, os.time() - 86400 * 6, os.time() - 86400 * 4, os.time() - 86400 * 2, os.time() - 3600))
    if arg[3] == 'page' then PR.show(); PR.open.row = arg[4] == 'tim' and 23 or 8 end
    if arg[5] == 'groups' or arg[4] == 'groups' then
        for _, l in ipairs({ '1|4|Melee|2|4|8|3|10|3|Attack +10|Attack +15|WAR,MNK,THF,PLD,DRK,SAM,NIN,DRG', '2|4|Ranged and Pets|0|4|1|1|3|2||Ranged Attack +5|RNG,COR,BST,PUP',
            '3|4|Support|4|4|15|3|0|0|Max HP +40, Max MP +40, Enhancing magic lasts 10% longer||WHM,RDM,BRD', '4|4|Nuke|1|4|4|2|6|3|Magic Accuracy +2|Magic Accuracy +4|BLM,SMN,BLU' }) do hear(1, '[MG:P]G|' .. l) end
    end
    if arg[3] == 'step' then hear(1, '[MG:P]GROUP|Ranged and Pets|1|4') end
    if arg[3] == 'new' then hear(1, '[MG:P]NEW|DRK|5|3') end
    if arg[3] == 'done' then hear(1, '[MG:P]DONE|DRK|5|7700|7700') end
    for i = 1, 12 do skipped = skipped + 0.05; frame() end; out('CUT'); frame(); return
end
function ffi_keys() return require('ffi').new('uint8_t[256]') end
-- a pretend squad server: answers what Mistglass sends, in the real server's words
function SQUAD_SERVER()
    local F = { made = {}, sent = {}, out = { [1] = true, [2] = true, [4] = true }, points = 12, str = 1, id = 500, last = nil, full = 0, short = 0, perk = true, eq = { [0] = { 16555, 'ridill' }, [4] = { 12400, 'iron_mask' }, [5] = { 12500, 'cuirass' } }, on = {}, set = { [1] = 107 }, runs = { [1] = 107 } }
    local M = { { 'Aldric', 'PLD', 70, 'WAR', 35 }, { 'Mirelle', 'WHM', 70, 'BLM', 35 }, { 'Tovan', 'RDM', 70, 'WHM', 35 }, { 'Sable', 'DRK', 70, 'WAR', 35 }, { 'Wren', 'BRD', 70, 'WHM', 35 },
        { 'Halden', 'BLU', 4, nil, 0 }, { 'Ysolde', 'NIN', 62, 'WAR', 31 }, { 'Corvin', 'RNG', 55, 'NIN', 27 }, { 'Brannoch', 'WAR', 41, 'MNK', 20 }, { 'Ottilie', 'SMN', 33, 'WHM', 16 }, { 'Fenwick', 'THF', 28, 'NIN', 14 } }
    F.mates = M
    local function lines()
        local t = { 'chan|1' }
        for i, m in ipairs(M) do t[#t + 1] = ('%d|%s|%s|%d|%s|%d|auto|balanced|%d|15'):format(i, m[1], m[2], m[3], m[4] or '-', m[5], F.out[i] and 1 or 0); t[#t + 1] = ('jl|%d|%s:%d'):format(i, m[2], m[3]) end
        t[#t + 1] = 'vn|7'; t[#t + 1] = 'camp|0|0|0|0'; t[#t + 1] = 'cd|5|250'; t[#t + 1] = 'cap|reapply1,campmove'; t[#t + 1] = 'cap3|foodforget,recruits,recmerits,recrow,panelpage,paneldiff'
        for i = 1, 5 do t[#t + 1] = ('rec|%d|%s|%s|70|WAR|35|%d'):format(9000 + i, M[i][1], M[i][2], F.out[i] and 1 or 0); t[#t + 1] = ('recslot|%d|%d|r'):format(9000 + i, i) end
        t[#t + 1] = 'recperks|mixed|supplies,spells' .. (F.perk and ',ownerMerits' or ''); t[#t + 1] = 'recend|5|18'; t[#t + 1] = 'body|new|1'
        return t
    end
    local function tell(s) F.told = (F.told or 0) + 1; local e = { mode = 1, message = s .. '\1271' }; for _, f in ipairs(h.text_in) do f(e) end; F.leaked = F.leaked or ((s:find('^squad') or s:find('^GSQ')) and not e.blocked and s) end
    local function merits(i)
        local id, on = 9000 + i, F.out[i]
        if not on then tell(('squadpanel:recm|%d|%s|0|0|-1|-1|-|0|0'):format(id, M[i][1])); tell(('squadpanel:recmend|%d|0'):format(id)); return end
        tell(('squadpanel:recm|%d|%s|%d|30|4210|1|%s|70|1'):format(id, M[i][1], F.points, M[i][2]))
        local n = 0
        local function it(g, name, c, max, cost) n = n + 1; tell(('squadpanel:recmi|%d|%d|%s|%s|%d|%d|%d'):format(id, 100 + n, g, name, c, max, cost)) end
        it('hp', 'MAX_HP', 3, 8, 1); it('hp', 'MAX_MP', 0, 8, 1); it('hp', 'MAX_MERIT', 0, 0, 0)
        it('attributes', 'STR', F.str, 5, 3); for _, a in ipairs({ 'DEX', 'VIT', 'AGI', 'INT', 'MND', 'CHR' }) do it('attributes', a, a == 'VIT' and 5 or 0, 5, a == 'MND' and 15 or 3) end
        for _, a in ipairs({ 'HAND_TO_HAND', 'DAGGER', 'SWORD', 'GREAT_SWORD', 'AXE', 'GREAT_AXE', 'SCYTHE', 'POLEARM', 'KATANA', 'GREAT_KATANA', 'CLUB', 'STAFF' }) do it('combat', a .. '_SKILL', 0, 8, 1) end
        it('others', 'SPELL_INTERRUPTION_RATE', 4, 4, 0); it('job1', 'SHIELD_BASH_RECAST', 2, 5, 1); it('job2', 'IRON_WILL', 0, 3, 3)
        tell(('squadpanel:recmend|%d|%d'):format(id, n))
    end
    function F.run(l)
        F.sent[#F.sent + 1] = l
        local slot = tonumber(l:match('^!squad %a+ (%d+)'))
        if l:find('^!squad panel') then
            local hold, new = tonumber(l:match(' k(%d+)')), lines()
            if not hold then for _, x in ipairs(new) do tell('squadpanel:' .. x) end tell('squadpanel:end'); return end
            F.id = F.id + 1
            if hold == 0 or not F.last or F.last.id ~= hold then
                F.full = F.full + 1; tell(('squadpanel:full|%d|%d'):format(F.id, #new)); for _, x in ipairs(new) do tell('squadpanel:' .. x) end tell('squadpanel:end')
            else
                F.short = F.short + 1; local map, fresh = {}, {}
                for i, x in ipairs(new) do if x == F.last.lines[i] then map[#map + 1] = tostring(i) else map[#map + 1] = '+1'; fresh[#fresh + 1] = x end end
                tell(('squadpanel:dlt|%d|%d|%s'):format(hold, F.id, table.concat(map, ','))); for _, x in ipairs(fresh) do tell('squadpanel:d|' .. x) end; tell(('squadpanel:dend|%d|%d'):format(F.id, #fresh))
            end
            F.last = { id = F.id, lines = new }
        elseif l:match('^!squad sheet %d+$') then
            local function sh(x) tell('squadsheet:' .. x) end
            sh('slot|' .. slot); sh(('hdr|%s|%s|%d|WAR|35|auto|balanced|Elvaan M|15'):format(M[slot][1], M[slot][2], M[slot][3])); sh('job|' .. M[slot][2] .. '|' .. M[slot][3]); for i, j in ipairs({ 'WAR', 'WHM', 'THF', 'NIN' }) do sh(('job|%s|%d'):format(j, 40 - i * 5)) end
            if F.out[slot] then
                sh('vital|HP|1180|1310'); sh('vital|MP|220|402'); sh('vital|TP|1450|3000'); for i, n in ipairs({ 'STR', 'DEX', 'VIT', 'AGI', 'INT', 'MND', 'CHR' }) do sh(('stat|%s|%d'):format(n, 60 + i)) end
                for i, n in ipairs({ 'Attack', 'Accuracy', 'Defense', 'Evasion', 'Ranged attack', 'Ranged accuracy' }) do sh(('combat|%s|%d'):format(n, 200 + i * 9)) end; sh('haste|gear|1250'); sh('haste|magic|0')
            else sh('note|Not called right now, so there are no live stats.') end
            for e = 0, 15 do local x = F.eq[e]; if x then sh(('eq|%d|slot|%s|%d'):format(e, x[2], x[1])) end end
            sh('lock|' .. (F.lock or 0)); sh('wtype|0|0'); sh('cipher|0|-|1')
            if F.out[slot] then for i = 1, 27 do sh(('spell|%s|%d'):format(({ 'cure', 'cure_ii', 'cure_iii', 'cure_iv', 'protect_iii', 'shell_ii', 'flash', 'holy' })[i] or 'banish_' .. i, i * 7)) end; for i, a in ipairs({ 'provoke', 'sentinel', 'shield_bash', 'holy_circle', 'rampart' }) do sh(('ability|%s|%d'):format(a, i * 10)) end; sh('lockedspell|reprisal|61|PLD') end
            sh('end')
        elseif l:find('^!squad gearlist') then
            local eq = tonumber(l:match('(%d+)$')); local t = eq == 4 and { { 12401, 60, 'gallant_coronet' }, { 12400, 35, 'iron_mask' }, { 12402, 7, 'bronze_cap' } } or {}
            if F.cut then for i = 1, 150 do t[i] = { 20000 + i, 40, 'piece_' .. i } end end
            for _, x in ipairs(t) do tell(('squadpanel:gl|%d|%d|%d|%d|%s'):format(slot, eq, x[1], x[2], x[3])) end; tell(('squadpanel:gle|%d|%d|%d'):format(slot, eq, F.lost and #t + 1 or #t))
        elseif l:find('^!squad equip') then
            local id, w = l:match('^!squad equip %d+ (%d+) (%a+)'); if F.refuse then tell('Gallant Coronet cannot be worn by WHM.') else F.saved = tonumber(id); tell(('%s now wears gallant_coronet (%s) as PLD. Dismiss and call them again to apply.'):format(M[slot][1], w)) end
        elseif l:find('^!squad gearlock') then
            local w, o = l:match('^!squad gearlock %d+ (%a+) (%a+)$'); assert(w == 'head', w); F.lock = o == 'on' and 16 or 0; tell(('%s (%s): head %s. %s'):format(M[slot][1], M[slot][2], o == 'on' and 'locked' or 'unlocked', o == 'on' and 'Auto-equip leaves it as it is.' or 'Auto-equip chooses it again.'))
        elseif l:find('^!squad ruleset') then
            F.set[slot] = tonumber(l:match('(%d+)$')) or 0; tell(('%s (%s) now follows Rule Set %d, X [rh.x]. Call it again to apply (Apply now).'):format(M[slot][1], M[slot][2], F.set[slot]))
        elseif l:find('^!gsq ') then
            local kind, id, rest = l:match('^!gsq (%a+) (%d+) ?(.*)$')
            if F.nogsq then return end
            local function g(...) tell('GSQ|' .. id .. '|' .. table.concat({ ... }, '|')) end
            if kind == 'mates' then for i, m in ipairs(M) do local c, r = F.set[i] or 0, F.runs[i] or 0
                g('mate', i, 9000 + i, m[1], m[2], m[3], m[4] or '-', c, F.out[i] and 1 or 0, m[5], not F.out[i] and 'off' or c ~= r and 'pending' or c > 0 and 'set' or 'job', c ~= r and 'choice' or '-', F.out[i] and r or 0, 0, i == 1 and 2 or 0) end; g('end', #M)
            elseif kind == 'list' then
                local sets = rest == 'PLD' and { { 107, 'PLD Tank - Leveling', 14 }, { 207, 'PLD Tank - BCNM', 17 }, { 507, 'PLD Library - EXP', 22 }, { 607, 'PLD Tank - Boss Rush', 16 }, { 707, 'PLD Tank - Dynamis', 15 } } or {}
                if rest == 'PLD' then for _, n in ipairs({ 1, 2, 3 }) do local x = F.made[n]; if x then g('set', n, 'PLD', #x.rules, 'o', x.rev, 'user.' .. n, x.name) end end end
                if F.others and rest == 'WHM' then sets = { { 901, 'WHM Healer - Leveling', 9 }, { 902, 'WHM Healer - BCNM', 9 }, { 903, 'WHM Cleave - Leveling', 9 } } end
                if F.sets then sets = F.sets[rest] or {} end
                local made = 0; if rest == 'PLD' then for _ in pairs(F.made) do made = made + 1 end end
                for _, x in ipairs(sets) do g('set', x[1], rest, x[3], x[1] == 107 and '-' or 'o', 'r' .. (F.rev or 1), 'rh.' .. x[1], x[2]) end; g('end', #sets + made)
            elseif kind == 'catm' then
                local items = { { 't', 'SELF PARTY PARTY_LOWEST_HPP TANK MELEE CASTER RANGED HEALER TARGET ENEMY_ADD MASTER' },
                    { 'c', 'ALWAYS:n HPP_LT:r:0:100 HPP_GTE:r:0:100 MPP_LT:r:0:100 MPP_GTE:r:0:100 TP_GTE:r:0:3000 RANDOM:r:1:100 STATUS:e NOT_STATUS:e HAS_TOP_ENMITY:n NOT_HAS_TOP_ENMITY:n SC_AVAILABLE:n MB_AVAILABLE:n JA_READY:j MOD_LT:m ENEMY_FAMILY:y ENEMY_ECOSYSTEM:o PARTY_COUNT:p ENEMY_COUNT:q IMMUNE_TO:i NOT_IMMUNE_TO:i IN_ROLE_TANK:n WEAK_TO:k UNDER_TWO_HOUR:k ENEMY_NAMED:w OUT_OF_COMBAT:n READYING_WS:n HAS_PET:n' },
                    { 'f', 'CURE PROTECT SHELL FLASH HOLY RAISE BANISH' }, { 'j', 'PROVOKE:5 SENTINEL:30 SHIELD_BASH:15 RAMPART:62 HOLY_CIRCLE:5 COVER:35' }, { 's', 'CURE:5 CURE_II:17 CURE_III:30 PROTECT:10 FLASH:37 HOLY:55' }, { 'u', 'RAISE:50' } }
                local h, lines, counts = 7, 0, {}
                for _, k in ipairs(items) do
                    local n, line = 0, {}
                    for x in k[2]:gmatch('%S+') do n = n + 1; for b in (k[1] .. ':' .. x .. '\n'):gmatch('.') do h = (h * 31 + b:byte()) % 1000000007 end; line[#line + 1] = x; if #line == 5 then lines = lines + 1; g('cat', lines, k[1], table.concat(line, ',')); line = {} end end
                    if #line > 0 then lines = lines + 1; g('cat', lines, k[1], table.concat(line, ',')) end; counts[#counts + 1] = n
                end
                g('end', lines, table.concat(counts, '.'), F.badcat and 1 or h)
            elseif kind == 'wsl' then g('wsl', '42:Savage_Blade,40:Vorpal_Blade'); g('end', 1, 2)
            elseif kind == 'itl' or kind == 'aml' then g('end', 0, 0)
            elseif kind == 'chk' then local n = tonumber(rest:match('(%d+)$')); if n == 507 then g('chk', 2, 'Flash is not learned'); g('end', 1, 70, 'WAR', 35) else g('end', 0, 70, 'WAR', 35) end
            elseif kind == 'x' then
                assert(#l <= 120 and not l:find('[^%w_%-%.,; !]'), l)
                local seq, total, part = rest:match('^(%d+) (%d+) (%S+)$'); seq, total = tonumber(seq), tonumber(total)
                if F.lose and F.lose[seq] then F.lose[seq] = nil; return end
                local d = F.draft; if not d or d.id ~= id then d = { id = id }; F.draft = d end
                d[seq] = part; g('ack', seq, total); for i = 1, total do if not d[i] then return end end
                if d.done then g('ok', d.done, F.made[d.done].rev, 'x'); return end
                local text = {}; for p in (table.concat(d) .. ';'):gmatch('(.-);') do text[#text + 1] = p end
                local num, rev, job, count, name = text[1]:match('^(%d+),([%w%-]+),(%u+),(%d+),([%w_%-]+)$'); num = tonumber(num); table.remove(text, 1); assert(#text == tonumber(count), 'all rules arrived')
                if num ~= 0 and F.made[num].rev ~= rev then g('err', 'stale', 'changed'); return end
                if num == 0 then num = 1; while F.made[num] do num = num + 1 end end
                F.saves = (F.saves or 0) + 1; F.made[num] = { name = name:gsub('_', ' '), rules = text, rev = 's' .. F.saves }; d.done = num; if not F.mute then g('ok', num, F.made[num].rev, 'x') end
            elseif kind == 'del' then local n, rev = rest:match('^(%d+) (%w+)$'); n = tonumber(n); assert(F.made[n].rev == rev); F.made[n] = nil; g('ok', n, '-', '-')
            elseif kind == 'get' then
                rest = assert(rest:match('^(%d+) h$'), rest)
                local mine = F.made[tonumber(rest)]
                local t = { '1,TARGET,NOT_HAS_TOP_ENMITY,,,,j,PROVOKE,', '1,TARGET,NOT_HAS_TOP_ENMITY,,MPP_GTE.S,20,s,FLASH,', '1,PARTY_LOWEST_HPP,HPP_LT,50,,,f,CURE,', '1,SELF,NOT_STATUS,PROTECT,OUT_OF_COMBAT,,f,PROTECT,30,,,,,,,o', '0,MELEE-TANK,STATUS,SLEEP_I,,,h,,', '1,PARTY,ALWAYS,,,,a,14,',
                    '1,SELF,HPP_LT,40,ENEMY_COUNT.O,AT_LEAST.3.30,j,SENTINEL,,30', '1,SELF,JA_ON_COOLDOWN,PROVOKE,,,j,RAMPART,', '1,TARGET,TP_GTE.S,1000,SC_AVAILABLE.O,,w,BEST,', '?', '1,TARGET,ENEMY_NAMED,GOBLIN_THUG,,,w,SAVAGE_BLADE,', '1,CASTER,MPP_LT,30,,,f,REFRESH,' }
                if mine then t = mine.rules elseif F.book then t = F.book end
                if F.dull then t = { '1,TARGET,ALWAYS,,,,r,,' } end
                g('hdr', rest, 'PLD', 'o', mine and mine.rev or 'r' .. (F.rev or 1), 'rh', mine and mine.name or 'X'); for i, x in ipairs(t) do if x == 'HELD' then g('held', i, 'ENEMY_ADD -> family SLEEPGA') elseif #x > 40 then g('rule', i, '1/2', x:sub(1, 40)); g('rule', i, '2/2', x:sub(41)) else g('rule', i, '1/1', x) end end; g('end', F.lost and 99 or #t)
            end
        elseif l == '!rebuild page' then
            if F.squads then for _, x in ipairs(F.squads) do tell('squadjobs:line|' .. x) end; tell('squadjobs:end|' .. #F.squads + (F.lostsquad and 1 or 0)) end
        elseif l:find('^!rebuild do_') then
            if F.refuse_jobs then tell('squadjobs:no|Finish your fight first.') else
                for _, x in ipairs(F.squads) do local key, w = x:match('^([^|]+)|.*|([^|]+)$'); if l == '!rebuild do_' .. key then for s, j in w:gmatch('(%d+):(%u+)') do M[tonumber(s)][2] = j; F.set[tonumber(s)], F.runs[tonumber(s)] = 0, 0 end end end; tell('squadjobs:done|' .. l:match('do_(.+)$')) end
        elseif l:find('^!squad unequip') then F.saved = 0; tell(('%s took off the %s item. Dismiss and call them again to apply.'):format(M[slot][1], l:match('(%a+)$')))
        elseif l:find('^!squad reapply') then F.runs[slot] = F.set[slot]; F.eq[4] = F.saved ~= 0 and { F.saved, 'gallant_coronet' } or nil
        elseif l:find('^!squad sheet') then tell(('squadexp:%d|%s|%d|WAR|35|%d|%d|%d'):format(slot, M[slot][2], M[slot][3], M[slot][3], slot == 1 and 0 or 7300 * slot % 40000, slot == 1 and 0 or 41000))
        elseif l == '!squad call all' then for i = 1, 5 do F.out[i] = true end elseif l == '!squad dismiss all' then F.out = {}
        elseif l:find('^!squad call') then F.out[slot] = true elseif l:find('^!squad dismiss') then F.out[slot] = nil; tell(M[slot][1] .. ' has been dismissed.')
        elseif l:find('^!recruit merit') then
            for i, m in ipairs(M) do if l:find(' ' .. m[1] .. ' ', 1, true) then
                if l:find('^!recruit merit ') then if l:find(' down ') then F.str = F.str - 1 else F.str = F.str + 1; F.points = F.points - 3 end; tell(('[Recruit] %s: str is now %d. %d merit points left.'):format(m[1], F.str, F.points)) end
                merits(i)
            end end
        end
    end
    vana.packets.inject = function(incoming, id, p)
        if id ~= 0x1F0 then return end
        assert(incoming == false and #p % 4 == 0 and p:byte(5) == 1 and p:sub(1, 4) == '\0\0\0\0' and p:byte(6) == 0, 'the add-on packet'); F.packets = (F.packets or 0) + 1; F.run(p:sub(9):match('^[^%z]+'))
    end
    vana.chat.run = function(l) RAN[#RAN + 1] = l; local c = l:match('^/say (!.+)'); if c then F.run(c) end end
    return F
end
if arg[2] == 'squad' then            -- squad [list|merits|away|perk|none|small|stats|gear|pick|spells|rules|set|edit|rule|cond|swap]: the squad page, against the pretend server
    place_small(); for id, t in pairs({ [12400] = { 'Iron Mask', 35 }, [12401] = { 'Gallant Coronet', 60, 'DEF:26 HP+12\nEnhances "Shield Bash" effect\nSet: Increases rate of critical hits' }, [12402] = { 'Bronze Cap', 7 }, [12500] = { 'Cuirass', 45 }, [16555] = { 'Ridill', 70 } }) do vana.gamedata.items[id] = { name = t[1], level = t[2], description = t[3], slots = 16, jobs = 128 } end
    store.data.scale = arg[3] == 'small' and 0.68 or store.data.scale
    local F, SQ = SQUAD_SERVER(), require('mist.squad')
    F.perk = arg[3] == 'perk'
    if arg[3] == 'none' then F.run = function() end end
    skipped = 1; frame(); assert(cmd({ command = '/mist squad' }))
    for i = 1, 300 do skipped = skipped + 0.1; frame(); if i == 40 and arg[3] ~= 'none' then
        if arg[3] == 'away' then SQ.press('down'); SQ.press('down') elseif arg[3] == 'long' then for _ = 1, 9 do SQ.press('down') end elseif arg[3] ~= 'list' then SQ.press('right'); SQ.open.group = 2; SQ.open.item = 4; local v = ({ stats = 2, gear = 3, pick = 3, spells = 4, rules = 5, set = 5, edit = 5, rule = 5, cond = 5 })[arg[3]]; if v then SQ.view(v); SQ.open.item = v == 3 and 7 or 2 end end end end
    if arg[3] == 'gear' then F.lock = 16 + 1; require('mist.squadview').sheets[1].at = -99; for _ = 1, 90 do skipped = skipped + 0.1; frame() end end
    if arg[3] == 'set' then SQ.open.item = 4; SQ.press('select'); for _ = 1, 20 do skipped = skipped + 0.1; frame() end end
    if arg[3] == 'edit' or arg[3] == 'rule' or arg[3] == 'cond' then
        F.book = { '1,TARGET,NOT_HAS_TOP_ENMITY,,,,j,PROVOKE,', '1,TARGET,NOT_HAS_TOP_ENMITY,,MPP_GTE.S,20,s,FLASH,', '1,PARTY_LOWEST_HPP,HPP_LT,50,,,f,CURE,', '1,MELEE-TANK,NOT_STATUS,PROTECT,OUT_OF_COMBAT,,f,PROTECT,30,,,,,,,o', '0,PARTY,ALWAYS,,,,a,14,', '1,SELF,HPP_LT,40,ENEMY_COUNT.O,AT_LEAST.3.30,j,SENTINEL,,30', '1,SELF,TP_GTE,1000,,,w,BEST,' }
        F.rev = 9; SQ.open.item = 4; SQ.press('select'); for _ = 1, 90 do skipped = skipped + 0.1; frame() end; SQ.press('right'); SQ.press('select'); for _ = 1, 60 do skipped = skipped + 0.1; frame() end
        local E = require('mist.squadedit'); if arg[3] ~= 'edit' then E.stack[1].row = 6; SQ.press('select'); for _ = 1, 3 do SQ.press('down') end; if arg[3] == 'cond' then SQ.press('select') end end
    end
    if arg[3] == 'swap' or arg[3] == 'swaplist' or arg[3] == 'swapjobs' or arg[3] == 'swapfit' or arg[3] == 'parties' then F.others = true
        if os.getenv('SETS') then F.sets = {}; for _, s in ipairs(raw_dofile(os.getenv('SETS')).sets) do F.sets[s.job] = F.sets[s.job] or {}; table.insert(F.sets[s.job], { s.num, s.name, #s.rules }) end; for i = 1, 5 do F.out[i] = true end; for i, m in ipairs(SQ.mates) do m.out = i < 6 end end
        SQ.open.pane, SQ.open.row = false, 14; SQ.press('select'); for _ = 1, 200 do skipped = skipped + 0.1; frame() end
        local W = require('mist.squadswap'); for i, p in ipairs(W.list()) do if p.name == 'Dynamis' then SQ.open.item = i; SQ.press('select') end end
        if arg[3] == 'parties' then
            F.squads = { 'classic|EXP|Classic EXP party|1:PLD,2:WHM,3:RDM,5:BRD,4:SAM', 'corsair|EXP|EXP-roll party|1:PLD,2:WHM,3:RDM,4:COR,5:SAM', 'zerg|EXP|DPS zerg party|1:NIN,3:SAM,4:DRK,5:BRD,2:WHM', 'cleave|Leveling|BLM cleave party|1:BLM,3:BLM,4:BLM,5:BRD,2:WHM', 'x|BCNM|BCNM melee burn|1:PLD' }
            W.forget(); for _ = 1, 60 do skipped = skipped + 0.1; frame() end; SQ.open.plan, SQ.open.purpose = nil, nil; if arg[4] then SQ.open.jobs = 3 end
        end
        if arg[3] == 'swapjobs' or arg[3] == 'swapfit' then
            for i, j in ipairs({ 'PLD', 'WHM', 'RDM', 'BLM', 'BRD' }) do F.mates[i][1], F.mates[i][2] = ({ 'Brannoc', 'Seraphine', 'Lucien', 'Pipiripi', 'Kasha' })[i], j; F.set[i], F.runs[i] = ({ 707, 703, 705, 704, 710 })[i], ({ 707, 703, 705, 704, 710 })[i] end; SQ.ask_panel()
            F.squads = { 'dynatank|Dynamis I Tank|Dynamis: I tank|2:WHM,3:RDM,5:BRD,4:BLM,1:SAM', 'x|Dynamis|Dynamis safe|1:PLD' }; for _ = 1, 300 do skipped = skipped + 0.1; frame() end
            SQ.open.plan = nil; for i, p in ipairs(W.list()) do if p.name == 'Dynamis I Tank' then SQ.open.item = i; SQ.press('select'); break end end; for _ = 1, 60 do skipped = skipped + 0.1; frame() end
            if arg[3] == 'swapjobs' then SQ.open.jobs = 1 end
        end
        if arg[3] == 'swaplist' then SQ.open.item = #W.list() + 1; SQ.press('select') end; for _ = 1, 20 do skipped = skipped + 0.1; frame() end end
    if arg[3] == 'pick' then SQ.open.item = 7; SQ.press('select'); for _ = 1, 20 do skipped = skipped + 0.1; frame() end; SQ.press('down'); SQ.press('down') end
    if arg[3] == 'merits' then SQ.press('select') end
    skipped = skipped + 0.1; out('CUT'); frame(); return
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
-- one action, as the server packs it: HIT(who, kind, { { target, { damage, message, extra damage, its message, back damage, its message }, ... } })
function HIT(who, kind, targets, id)
    local b = {}
    local function put(v, n) for i = 0, n - 1 do b[#b + 1] = math.floor(v / 2 ^ i) % 2 end end
    put(0, 40); put(who, 32); put(#targets, 6); put(0, 4); put(kind, 4); put(id or 0, 32); put(0, 32)
    for _, t in ipairs(targets) do
        put(t[1], 32); put(#t - 1, 4)
        for i = 2, #t do local r = t[i]
            put(0, 27); put(r[1], 17); put(r[2], 10); put(0, 31)
            put(r[3] and 1 or 0, 1); if r[3] then put(5, 6); put(1, 4); put(r[3], 17); put(r[4], 10) end
            put(r[5] and 1 or 0, 1); if r[5] then put(5, 6); put(1, 4); put(r[5], 14); put(r[6], 10) end
        end
    end
    put(0, 64); local s = {}
    for i = 1, #b - 7, 8 do local v = 0; for j = 0, 7 do v = v + b[i + j] * 2 ^ j end s[#s + 1] = string.char(v) end
    for _, f in ipairs(h.packet_in) do f({ id = 0x028, data = table.concat(s) }) end
end
MOBS = { zone = 107, data = { Indices = { [20] = { Name = 'Goblin Smithy', Aggro = true, Link = true, Sight = true, MinLevel = 34, MaxLevel = 37, Immunities = 0x2004, Modifiers = { Slashing = 1, Piercing = 0.5, H2H = 1.125, Impact = 1.25, Fire = 1, Ice = 1.15, Wind = 1, Earth = 1, Lightning = 1.3, Water = 0.875, Light = 1, Dark = 0.5 } } }, Names = {} } }
if arg[2] == 'fight' then            -- fight [own|new]: monster info, damage and enmity in the middle of one (own: a smaller layout)
    local d, F = store.data, require('mist.foe'); F.zone, F.data, F.ever = MOBS.zone, MOBS.data, true
    if arg[3] == 'own' then d.scale = 0.68; d.target.y = 130; d.foe = nil; d.chain = { on = true, ax = 0.5, ay = 0, x = 0, y = 200 }; package.loaded['mist.layout'].fill(d); d.status.ax, d.status.x, d.status.y = 0.5, 24, 20; d.map.x, d.map.y, d.map.scale = -124, 50, 1.05; d.party.x, d.party.y = -20, -186; d.chat.x, d.chat.y = 30, -11; d.menu.x, d.menu.y, d.menu.ay = 20, 63, 0.5; d.help.x, d.help.y = 0, 200 end
    skipped = 2; frame()
    for i = 1, 24 do skipped = skipped + 1.5; HIT(101, 1, { { MOB, { 90 + i, i % 5 == 0 and 67 or i % 7 == 0 and 15 or 1 } } }); if i % 2 == 0 then HIT(102, 1, { { MOB, { 71, 1 } } }) end; if i % 6 == 0 then HIT(103, 4, { { MOB, { 310, 2 } } }) end; if i == 20 then HIT(104, 3, { { MOB, { 640, 185, 320, 293 } } }, 168) end; frame() end
    hear(1, '[MG:E]' .. MOB .. '|36|102|102:9120,101:8230,103:2900,104:1450'); ACTION(3, 168, MOB, 185)
    skipped = skipped + 0.5; frame(); skipped = skipped + 0.5; frame(); out('CUT'); frame(); return
end
if arg[2] == 'dyna' then             -- dyna [own|low|add]: the Dynamis timer
    local d = store.data
    if arg[3] == 'own' then d.scale = 0.68; d.target.y = 130; d.chat.x, d.chat.y = 30, -11; d.menu.x, d.menu.y, d.menu.ay = 20, 63, 0.5; d.map.x, d.map.y, d.map.scale = -124, 50, 1.05; d.party.x, d.party.y = -20, -186; d.status.ax, d.status.x, d.status.y = 0.5, 24, 20; d.help.x, d.help.y = 0, 200 end
    party.members[1].zone = 187; skipped = 2; frame(); hear(1, '[MG:D]hello'); hear(1, '[MG:D]run|187|' .. (arg[3] == 'low' and 140 or 3134) .. '|8')
    for i, r in ipairs({ { 20, 1, 'Manifest Icon' }, { 20, 0, 'Avatar Icon' }, { 10, 0, 'Avatar Icon' }, { 20, 0, 'Avatar Icon' }, { 10, 0, 'Avatar Icon' }, { 20, 0, 'Manifest Icon' }, { 20, 0, 'Manifest Icon' }, { 30, 0, 'Tzee Xicu Idol' } }) do hear(1, ('[MG:D]ext|187|%d|%d|%d|%d|%d|%s'):format(i, r[1], r[2], i * 30 - 100, i * 20 - 90, r[3])) end
    if arg[3] == 'add' then hear(1, '[MG:D]run|187|4334|8'); hear(1, '[MG:D]ext|187|2|20|1|0|0|Avatar Icon') end
    require('mist.gamemap').square = function(_, x, y) return ('(%s-%d)'):format(string.char(math.floor(72 + x / 40)), 8 - math.floor(y / 40)) end; require('mist.gamemap').zone, require('mist.gamemap').all = 187, { {} }
    skipped = skipped + 0.5; frame(); require('mist.gamemap').zone, require('mist.gamemap').all = 187, { {} }; out('CUT'); frame(); return
end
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
do local n = #T.lines; assert(n >= 2 and T.lines[n - 1].text:find('/mist target brings it back', 1, true) and T.lines[n].text:find(': on.', 1, true), 'a piece switched off says how to get it back'); table.remove(T.lines); table.remove(T.lines) end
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
require('mist.config').open[1] = false; frame(); local cx, cy = Y.box(D, 'chat', 1920, 1080); UI.click = { cx + 44 + 110 * 4 + 20, cy + 10 }; frame(); assert(T.tab == 5, 'clicking a tab'); UI.click, UI.over = nil, nil
T.tab = 1; TYPED = ('long '):rep(60); frame(); TYPED = nil; cmd({ command = '/mist edit' }); frame()
D.version, D.outline, D.party.icons = nil, 0.62, 9; frame(); D.welcome = ''; require('mist.config').hello = nil; assert(D.outline == 1 and D.party.icons == 6, 'old settings moved to the new look')
UI.over, UI.wheel = 'Mistglass move map', 1; frame(); UI.over, UI.wheel = nil, 0; assert(math.abs(D.map.scale - 1.05) < 0.001, 'wheel')
OPENPAGE('party'); PRESS('party.alpha', frame, 0.4445); OPENPAGE('map'); PRESS('map.alpha', frame, 0.4445); assert(D.party.alpha == 0.5 and D.map.alpha == 0.5, 'sliders')
OPENPAGE('layout'); PRESS('Reset everything', frame); assert(D.party.alpha == 0.5, 'asks first'); PRESS('Yes, reset', frame); require('mist.config').open[1] = false; frame()
assert(D.party.alpha == 1 and D.party.ax == 1 and D.map.scale == 1, 'reset')
D.party.icons, D.map.zone = nil, nil; frame(); assert(D.party.icons == 6 and D.map.zone == true, 'old settings filled in')
for _, n in ipairs({ 'tp', 'grow_up' }) do D.party[n] = false end; D.party.icons = 0; D.status.right = true; D.map.cone = false; D.target.percent = false; frame()
-- menus: words from the buttons or from what was written; the mouse; a window that can't be read goes back to the game
win('playermo', { 'Attack', 'Magic' }, 2, true); assert(V.playermo, 'still hidden before it opens, after a reset'); frame(); assert(V.playermo); assert(W.up.playermo.rows[2].text == 'Magic' and W.up.playermo.rows[2].cursor); frame()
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
do  -- mounts: a category of their own, by the key items you have; called without a target
    local ok, known = pcall(raw_dofile, GD .. 'mounts.lua'); local was, AC, left, said = vana.gamedata.mounts, AshitaCore, 0, {}
    vana.gamedata.mounts = ok and known or {}; local MM = AC.GetMemoryManager()
    local P = { HasKeyItem = function(_, id) return id == 3073 or id == 3081 or id == 3110 end, GetMountRecast = function() return left end }
    AshitaCore = { GetMemoryManager = function() return setmetatable({ GetPlayer = function() return P end }, { __index = MM }) end, GetResourceManager = function() return { GetString = function(_, t, id) return said[t .. id] end } end }
    WIN.playermo.closing = nil; skipped = skipped + 0.5; frame(); FIRE('playermo', 'select', 3); assert(S.open); if S.open.cat then S.back() end
    assert(names() == 'Job Abilities,Weapon Skills,Mounts,Job Traits', names()); to('Mounts'); FIRE('playermo', 'select', 3); assert(names() == 'Raptor,Fenrir,Bubble Crab', names()); frame()
    to('Fenrir'); left = 1800; frame(); FIRE('playermo', 'select', 3); assert(S.open and not S.pending and S.open.no:find('0:30'), 'not ready yet'); left = 0
    local n = #RAN; FIRE('playermo', 'select', 3); assert(not S.open and #RAN == n + 1 and RAN[#RAN] == '/mount "Fenrir"', tostring(RAN[#RAN])); RAN[#RAN] = nil
    WIN.playermo.closing = true; skipped = skipped + 0.3; frame(); frame(); WIN.playermo.closing = nil; skipped = skipped + 0.5; frame()
    said['mounts.names1'] = 'Big Raptor\0x'; said['mounts.names9'] = '\131\140'
    local rows; for _, c in ipairs(S.build('abilities', { player = {}, party = party })) do if c.key == 'mounts' then rows = c.rows end end
    assert(rows[1].name == 'Big Raptor' and rows[1].lines[1] == '/mount "Big Raptor"' and rows[2].name == 'Fenrir', "the game's own words first, when our font has them")
    P.HasKeyItem = function() error('not in yet') end; for _, c in ipairs(S.build('abilities', { player = {}, party = party })) do assert(c.key ~= 'mounts', 'none: no category') end
    AshitaCore, vana.gamedata.mounts = AC, was; S.memory.abilities, S.memory.abilitiesmounts = nil, nil
end
-- magic: only what this job can cast at this level, straight to the list when there's one kind
WIN.playermo.closing = nil; skipped = skipped + 0.3; frame(); FIRE('playermo', 'select', 2); assert(S.open and S.open.cat == 1, 'one kind'); assert(not names():find('Cure') and names():find('Drain') and not names():find('Fire II'), names()); print('DRK 34 magic: ' .. names())
skipped = skipped + 0.3; frame(); do local took; for _, f in ipairs(h.dinput_button) do took = f({ button = 50, state = 128 }) or took; f({ button = 50, state = 0 }) end; assert(took) end; skipped = skipped + 0.2; assert(not S.open, 'pad cancel closes')
FIRE('playermo', 'select', 2); to('Drain')
-- the press reaches the list and the row under it: used once, not opened again; the menu refuses to close twice, and nothing is cast until it has
local refuse, real_press = 2, vana.gameui.press
vana.gameui.press = function(w, r, e) if e == 'cancel' then if refuse > 0 then refuse = refuse - 1; return false, "isn't taking keys now" end; WIN[w].closing = true end; return real_press(w, r, e) end
do local hit = {}; for n = #CATCH, 1, -1 do local c = CATCH[n]; if c and c.w == 'playermo' and c.e == 'select' and (c.i == nil or c.i == 2) then hit[#hit + 1] = c.f end end; assert(#hit >= 2); for _, f in ipairs(hit) do f({ item = 2 }) end end
assert(not S.open and S.pending and #RAN == 2, 'on your target: sent at once, and the list stays closed'); for i = 1, 2 do skipped = skipped + 0.02; frame(); assert(S.pending and not WIN.playermo.closing and #RAN == 2, 'refused: asked again, sent once') end
skipped = skipped + 0.02; frame(); assert(WIN.playermo.closing, 'told to close'); frame(); vana.gameui.press = real_press; assert(not S.pending); WIN.playermo.closing = nil; skipped = skipped + 0.3; frame(); assert(RAN[2] == '/ma "Drain" <t>', tostring(RAN[2]))
-- where you pick somebody, nothing is said before the menu is gone; and each pick is timed once, by our own action only
do
    local n, logs, real = #RAN, {}, vana.log; vana.log = function (l) logs[#logs + 1] = tostring(l) end
    local function timed() local c = 0; for _, l in ipairs(logs) do if l:find('mistglass timing: ', 1, true) then c = c + 1 end end return c end
    S.pending = { name = 'Cure', line = '/ma "Cure" <stpc>', host = 'playermo', at = os.clock() }
    for i = 1, 3 do skipped = skipped + 0.02; frame(); assert(#RAN == n and S.pending, 'waits for the menu') end
    WIN.playermo.closing = true; frame(); assert(#RAN == n + 1 and RAN[#RAN] == '/ma "Cure" <stpc>' and not S.pending and S.timing, 'then it goes'); frame(); assert(#RAN == n + 1, 'once')
    WIN.playermo.closing = nil; S.pending = { name = 'Cure', line = '/ma "Cure" <stpc>', host = 'playermo', at = os.clock(), sent = os.clock() }; skipped = skipped + 1.6; frame(); assert(#RAN == n + 1 and not S.pending, 'sent already: only waited out')
    local me = party.members[1].id; assert(me and me ~= 0, 'who we are'); S.timing = { name = 'Cure', at = os.clock(), sent = os.clock() }
    local ears = require('mist.action').ears; for _, f in ipairs(ears) do pcall(f, { actor = me + 1, kind = 8, targets = {} }); pcall(f, { actor = me, kind = 1, targets = {} }) end; assert(timed() == 0 and S.timing, 'not somebody else, not a swing')
    for _, f in ipairs(ears) do pcall(f, { actor = me, kind = 8, targets = {} }) end; assert(timed() == 1 and not S.timing, 'timed once'); vana.log = real; skipped = skipped + 0.3; frame()
end
-- letterings and text size: every font is there, picked in the window or by name, and bigger words measure bigger
do
    local lib = require('mist.lib'); local d, was = store.data, { store.data.font, store.data.words }
    for _, f in ipairs(lib.FONTS) do for _, w in ipairs({ 'Medium', 'Bold' }) do local h2 = io.open(dir .. '/fonts/Mistglass' .. f[1] .. '-' .. w .. '.ttf', 'rb'); assert(h2, f[1] .. w); h2:close() end end
    d.font, d.words = 'Sans', 1; frame(); local one = lib.width('Abilities', 20)
    OPENPAGE('skins'); PRESS('font.Open', frame); assert(d.font == 'Open', 'picked'); frame(); assert(lib.font == 'Open' and lib.width('Abilities', 20) > one, 'wider')
    PRESS('font.SecretCode', frame); frame(); PRESS('font.Sans', frame); frame(); assert(d.font == 'Sans' and lib.width('Abilities', 20) == one, 'and back out of the joke'); require('mist.config').open[1] = false
    cmd({ command = '/mist font inter' }); assert(d.font == 'Screen'); cmd({ command = '/mist font 130%' }); assert(d.words == 1.3 and d.font == 'Screen'); frame(); assert(lib.words == 1.3)
    cmd({ command = '/mist font 900' }); assert(d.words == 1.5); cmd({ command = '/mist font nothing' }); assert(d.font == 'Screen' and d.words == 1.5); cmd({ command = '/mist font mistglass' }); assert(d.font == 'Sans')
    d.font = 'Gone'; frame(); assert(lib.font == 'Sans', 'an unknown one: our own'); d.font, d.words = 'Sans', 1; frame()
    assert(lib.fit(12345, 20, 1000) == 20 and lib.width(12345, lib.fit(12345, 20, 30)) <= 30.01, 'fits, a number too'); d.font, d.words = was[1], was[2]; frame()
    print('letterings: all fine')
end
-- the command menu opens where you were: only after something was used, for a while, on the same target, and it never chooses
do
    local real, was, box, tgt = vana.gameui.press, WIN.playermo, vana.game.container, vana.game.target
    local at, moves, on = nil, {}, 7
    vana.game.target = function () local t = tgt() or {}; local q = {}; for k, v in pairs(t) do q[k] = v end; q.active, q.index = on ~= nil, on; return q end
    vana.gameui.press = function (w, r, e) if w == 'playermo' and e == 'down' then moves[#moves + 1] = r; WIN.playermo.cursor = r + 1; return true end return real(w, r, e) end
    local bag = { { id = 4112, count = 1 }, { id = 4116, count = 5 }, { id = 4128, count = 2 } }
    local I = {}; for _, b in ipairs(bag) do I[b.id] = vana.gamedata.items[b.id]; vana.gamedata.items[b.id] = { name = 'Thing ' .. b.id, category = 'usable', targets = 1 } end
    vana.game.container = function (n) return n == 0 and bag or nil end
    local ROWS = { 'Chat', 'Magic', 'Abilities', 'Items', 'Check' }                 -- (the fifth is greyed out)
    local function shut() WIN.playermo = nil; for _ = 1, 3 do skipped = skipped + 0.1; frame() end end
    local function open(rows) moves = {}; win('playermo', rows or ROWS, 1); for _ = 1, 3 do skipped = skipped + 0.05; frame() end end
    local function use(n) FIRE('playermo', 'select', 4); assert(S.open and S.open.kind == 'items', 'the items'); if n then S.open.at = n end; local id = S.open.cats[1].rows[S.open.at].id; FIRE('playermo', 'select', 4); assert(not S.open); shut(); shut(); return id end
    S.used = nil; shut(); open(); assert(#moves == 0, 'nothing used yet: the first row'); for _ = 1, 4 do skipped = skipped + 0.1; frame() end
    local before = #RAN; assert(use(2) == 4116); assert(#RAN == before + 1)
    open(); assert(#moves == 1 and moves[1] == 3 and WIN.playermo.cursor == 4 and not S.open and #RAN == before + 1, 'back on Items, nothing chosen'); frame(); assert(#moves == 1, 'once')
    assert(use() == 4116, 'and on the same item'); open({ 'Attack', 'Magic', 'Items', 'Trade' }); assert(moves[1] == 2, 'found by its name'); shut()
    open(); shut(); on = 8; open(); assert(#moves == 0, 'another target: the first row'); shut(); on = 7
    open(); assert(#moves == 1); shut(); skipped = skipped + 31; open(); assert(#moves == 0, 'too long ago'); shut()
    open(); use(2); win('playermo', ROWS, 3); moves = {}; for _ = 1, 3 do skipped = skipped + 0.05; frame() end; assert(#moves == 0, 'moved by yourself: left alone'); shut()
    D.menu.again = false; open(); assert(#moves == 0, 'switched off'); D.menu.again = true; shut()
    -- refused at first ("isn't taking keys now"): asked again the next frame
    local no, fine = 2, vana.gameui.press; vana.gameui.press = function (w, r, e) if e == 'down' and no > 0 then no = no - 1; return false, "isn't taking keys now" end return fine(w, r, e) end
    open(); assert(no == 0 and #moves == 1, 'asked again'); vana.gameui.press = fine; shut()
    -- the last one of a stack used up: the list stays where it was
    open(); use(2); table.remove(bag, 2); open(); FIRE('playermo', 'select', 4); assert(S.open.at == 2, 'what stands there now: ' .. S.open.at); S.close(); bag[1], bag[2] = nil, nil; S.places.itemsitems = 9; FIRE('playermo', 'select', 4); S.close(); shut()
    for id in pairs({ [4112] = 1, [4116] = 1, [4128] = 1 }) do vana.gamedata.items[id] = I[id] end
    vana.gameui.press, vana.game.container, vana.game.target = real, box, tgt; S.used, S.memory.itemsitems = nil, nil; WIN.playermo = was; for _ = 1, 4 do skipped = skipped + 0.1; frame() end
    print('remembered place: all fine')
end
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
-- the narrator
do
    local V, BR, RD, AT = require('mist.voice'), require('mist.rush'), require('mist.radio'), require('mist.voicemap'); local mci, ran = RD.mci, {}; RD.mci = function(c) ran[#ran + 1] = c; return '' end
    local function wait(n) skipped = skipped + n; frame() end; local function hear2(t, plain) for _, f in ipairs(h.text_in) do f({ mode = 1, message = (plain and '' or '[Boss Rush] ') .. t, blocked = false }) end end
    local function said(id, who) local a, n = AT[who or 'moogle'][id], 0; for _, c in ipairs(ran) do if c == 'play mistvoice from ' .. a[1] then n = n + 1 end end return n end
    -- every voice has every line, in order, inside its file; every trick has a line
    local ids = {}; for id in pairs(AT.moogle) do ids[#ids + 1] = id end; assert(#ids == 225, #ids)
    for _, w in ipairs(V.WHO) do local f = assert(io.open(arg[1] .. '/voice/' .. w[1] .. '.wav', 'rb'), w[1]); local b = f:read(100); local size = f:seek('end'); f:close(); assert(b:sub(1, 4) == 'RIFF'); local rate = b:byte(29) + b:byte(30) * 256 + b:byte(31) * 65536
        for _, id in ipairs(ids) do local a = assert(AT[w[1]][id], w[1] .. ' ' .. id); assert(a[2] / 1000 * rate + rate * 3 < size, 'quiet at the end'); assert(a[2] - a[1] > 200 and a[2] - a[1] < 3600 and a[2] / 1000 * rate <= size, w[1] .. ' ' .. id .. ' ' .. a[2] - a[1]) end end
    local src = io.open(arg[1] .. '/mist/rush.lua'):read('*a'); local tricks = src:match('local TRICKS = {(.-)\n}'); local n = 0; for head, id in tricks:gmatch("'([^']+)', %d+, %u+, '(%a+)' }") do n = n + 1; assert(AT.moogle[id], head) end; local all = select(2, tricks:gsub(', %d+, %u+', '')); assert(n == all and n >= 40, n .. ' of ' .. all)
    V.close(); ran = {}; assert(D.voice.on == false, 'off until asked for'); wait(1); BR.fight, BR.rivals = 'Duke', nil; hear2('Duke winds up for something big! Stun it or hit it hard within 8 seconds.'); assert(BR.act and #ran == 0, 'off: only the banner')
    cmd({ command = '/mist voice on' }); wait(0.1); assert(D.voice.on and #ran == 2 and ran[1]:find('^open ".+\\voice\\moogle%.wav" type mpegvideo alias mistvoice$'), 'opened once, before it is needed'); wait(4)
    hear2('Duke readies Wings of Gehenna.', true); assert(said('m_wingsofgehenna') == 1 and BR.move, 'a move'); hear2('Duke is guarded! Physical damage is halved for 15 seconds. Magic goes through.'); assert(said('magic') == 1, 'a notice cuts off a move'); hear2('Duke readies Bloodrake.', true); assert(said('m_bloodrake') == 0, 'a move never cuts off a notice')
    hear2('Duke winds up for something big! Stun it or hit it hard within 8 seconds.'); assert(said('stun') == 1, 'a pressing one cuts in'); hear2('Duke calls for help! The helpers run off after 30 seconds.'); assert(said('helpers') == 0); wait(1.9); assert(ran[#ran - 2] == 'stop mistvoice', 'stopped at its end'); assert(said('helpers') == 1, 'it waited for its turn'); wait(4)
    hear2("The Duke readies Nosferatu's Kiss.", true); assert(said('m_nosferatuskiss') == 1); wait(4); hear2('Goblin readies Bomb Toss.', true); assert(said('m_bombtoss') == 0, 'not the boss'); hear2('Duke readies Some New Move.', true); wait(4)
    BR.rivals, BR.move = true, nil; local mate = vana.game.party().members[1].name; hear2(mate .. ' readies Grand Slam.', true); assert(said('m_grandslam') == 0 and not BR.move, 'not our own squad'); hear2('Raven Knight readies Grim Halo.', true); assert(said('m_grimhalo') == 1 and BR.move, 'a rival'); BR.rivals = nil; wait(4)
    cmd({ command = '/mist voice warnings' }); hear2('Duke readies Soul Drain.', true); assert(said('m_souldrain') == 0, 'warnings only'); hear2('Duke lets loose!'); assert(said('hit') == 1); cmd({ command = '/mist voice all' }); wait(4)
    hear2('Rest: everyone is healed. Skarnwing comes in 30 seconds.'); assert(said('next') == 1); wait(4); hear2('Boss 2 of 5: Skarnwing! It waits for your first hit.'); assert(said('boss') == 1); wait(4); hear2('All five are down! That is clear number 3. You go back in 20 seconds.'); assert(said('clear') == 1); wait(4); hear2('Your squad has fallen. It was only practice.'); assert(said('wipe') == 1); wait(4)
    ran = {}; cmd({ command = '/mist voice calm lady' }); wait(0.1); wait(0.1); assert(D.voice.who == 'lady' and ran[1] == 'close mistvoice' and ran[2]:find('lady.wav', 1, true) and said('stun', 'lady') == 1, 'another voice, heard at once'); wait(4); cmd({ command = '/mist voice off' }); cmd({ command = '/mist voice test' }); for i = 1, 40 do wait(0.5) end; for _, id in ipairs(V.SAMPLE) do assert(said(id, 'lady') == (id == 'stun' and 2 or 1), id) end; assert(ran[#ran] == 'close mistvoice', 'closed when off')
    D.voice.who = 'sunny'; D.voice.on = true; wait(0.1); assert(D.voice.who == 'moogle', 'the first test\'s name'); RD.mci = function() return nil end; V.close(); wait(0.1); BR.fight, BR.act = 'Duke', nil; hear2('Duke winds up for something big! Stun it or hit it hard within 8 seconds.'); wait(0.1); assert(BR.act, 'no sound: the banner is still there')
    V.close(); RD.mci = mci; D.voice.on, D.voice.who, BR.fight, BR.act, BR.big, BR.coming, BR.move = false, 'moogle', nil, nil, nil, nil, nil
end
-- the card beside a piece of gear
do
    local TP, T, L = require('mist.tip'), require('mist.gearsets'), require('mist.lib'); local item, stats = vana.game.item, vana.gamedata.item_stats
    GEARCARD(); local i = TP.info({ id = 300, extra = 'AUG' }); assert(i.name == 'Dusk Jerkin' and i.marks == 'Rare Ex' and i.about:find('DEF:46', 1, true) and i.who:find('^Lv 72  ') and i.who:find('DRK'), 'this game\'s own words, not the tables: ' .. tostring(i.about))
    assert(#i.augments == 2 and i.augments[1] == 'Haste +3%' and i.augments[2] == 'STR +4', table.concat(i.augments, ', ')); assert(#TP.info({ id = 300 }).augments == 0 and TP.info({ id = 0 }) == nil and TP.info({ id = 64000 }) == nil and TP.info(nil) == nil)
    assert(T.bytes(T.hex('AB\1' .. ('\0'):rep(25))) == 'AB\1' .. ('\0'):rep(25) and T.bytes(nil) == nil, 'extra data and back')
    local q, a, b = {}, { 'mouse' }, { 'keys' }; local t0 = skipped; local M = { 10, 10 }; local imgui = require('imgui'); local pos, clk = imgui.GetMousePos, imgui.IsMouseClicked; local C2 = false
    imgui.GetMousePos = function() return M[1], M[2] end; imgui.IsMouseClicked = function() return C2 end
    assert(TP.pick(q, '1', nil, b) == nil); skipped = skipped + 0.3; assert(TP.pick(q, '1', nil, b) == b and TP.pick(q, '1', a, b) == b, 'a mouse that lies still does nothing')
    M[1] = 12; assert(TP.pick(q, '1', a, b) == a and TP.pick(q, '1', nil, b) == nil, 'once it moves it leads'); TP.pick(q, '2', a, b); skipped = skipped + 0.3; assert(TP.pick(q, '2', a, b) == b, 'the keys take over'); M[1] = 13; TP.pick(q, '2', a, b); C2 = true; assert(TP.pick(q, '3', a, b) == a, 'a click keeps the mouse')
    imgui.GetMousePos, imgui.IsMouseClicked = pos, clk
    TP.on = false; assert(TP.draw({}, { id = 300 }, 0, 0, 1, 0, 900, 1) == false, 'switched off'); TP.on = true; vana.game.item, vana.gamedata.item_stats = item, stats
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
    do local text, seen = L.text, {}; L.text = function (d2, t, ...) seen[#seen + 1] = t; return text(d2, t, ...) end            -- Rare and Ex beside the names, and on the card
        local T, rare = require('mist.tip'), nil; for id in pairs(H.known) do local i = T.info({ id = id }); if i and i.marks == 'Rare' and not rare then rare = id end end; assert(rare, 'something Rare is sold')
        local function has(t) local n = 0; for _, v in ipairs(seen) do if v == t then n = n + 1 end end return n end
        q.find[1] = vana.gamedata.items[rare].name; q.stale = true; go(3); seen = {}; go(); assert(has('Rare') >= 1, 'Rare in the list'); local one = has('Rare'); q.side = 'list'; for i, r in ipairs(q.rows) do if r.id == rare then q.at = i end end; H.act('select'); go(2); seen = {}; go(); assert(has('Rare') == one + 1, 'and on the card')
        L.text = text; H.back() end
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
-- an NPC's line comes again for the log, in a mode of its own (190; timestamp's list has it): shown once
do local T = require('mist.chat'); local said = "Brutus : How am I supposed to work with you standin' there, huh?"
    local function n(mode, s) local a = T.seen; hear(mode, s); return T.seen - a end
    assert(n(150, '\30\81[17:51:51]\30\01   ' .. said .. '\127\49') == 1); assert(n(190, '[17:51:51]   ' .. said) == 0, 'the copy'); assert(n(190, '[17:51:51]   ' .. said) == 0, 'the second copy')
    assert(n(190, said) == 0, 'without the stamp'); assert(n(190, '[17:52:03] ' .. said) == 0, 'stamped later')
    assert(n(151, '[17:52:10] ' .. said) == 1, 'talked to again'); assert(n(190, '[17:52:10] ' .. said) == 0)
    assert(n(190, 'Brutus : Something else.') == 1, 'a line not heard yet stays'); assert(n(9, said) == 1 and n(9, said) == 1, 'said by people: always')
    assert(n(150, 'One line.\7Another line.') == 2 and n(190, 'One line.\7Another line.') == 0, 'a line of two'); assert(n(190, 'Another line.\7A third.') == 1, 'only the part heard')
    -- any add-on's way to write the time
    for i, t in ipairs({ '[3:14:21am]', '[03:14:21 PM]', '[03:14]', '(3:14 pm)', '<03:14:21>', '03:14:21', '3:14am -', '[2026-12-28 03:14:21]', '\30\81[3:14:21am]\30\01' }) do local w = 'The chest is locked, number ' .. i .. '.'
        assert(n(150, w) == 1 and n(190, t .. ' ' .. w) == 0 and n(121, t .. ' ' .. w) >= 0 and n(190, t .. ' ' .. w) == 0, 'stamped ' .. t); assert(n(190, t .. ' ' .. w .. ' More.') == 1, 'another line ' .. t) end
    assert(n(150, '[3:15:02am] It appears.') == 1 and n(190, '[3:15:02am] It appears.') == 0, 'both stamped')
    for i = 1, 60 do hear(150, 'Guide : Page ' .. i) end; assert(n(190, 'Guide : Page 60') == 0 and n(190, said) == 1, 'only the last ones are kept')
    skipped = skipped + 400; assert(n(190, 'Guide : Page 60') == 1, 'long ago')
end
-- what you get, for a moment in the middle
do local O, P = require('mist.loot'), require('mist.panes'); local o = store.data.loot; local me = 'Adventurer'
    local function r(s) return O.read(s, me) end
    local a = r('\31\127Adventurer obtains an \30\2earth crystal\30\1.\127\49'); assert(a.name == 'earth crystal' and a.n == 1 and not a.who, a.name)
    a = r('Adventurer obtains 12 fire crystals.'); assert(a.n == 12 and a.name == 'fire crystals'); a = r('Obtained: Mythril Ore.'); assert(a.name == 'Mythril Ore' and not a.who)
    a = r('Obtained 1,250 gil.'); assert(a.gil and a.n == 1250); a = r('Adventurer obtains 87 gil.'); assert(a.gil and a.n == 87 and not a.who); a = r('Obtained key item: Airship pass.'); assert(a.key and a.name == 'Airship Pass')
    a = r('Tovan obtains a slice of cockatrice meat.'); assert(a.who == 'Tovan' and a.name == 'slice of cockatrice meat'); assert(not r('You find a fire crystal on the Velociraptor.') and not r('Unable to obtain the item.'))
    a = r('[17:51:51] You obtain a beehive chip from the chest.'); assert(a and a.name == 'beehive chip' and not a.who)
    local function n() return #O.rows end
    O.rows = {}; hear(127, 'Adventurer obtains an earth crystal.'); assert(n() == 1 and P); hear(190, 'Adventurer obtains an earth crystal.'); assert(O.rows[1].n == 1, 'the copy for the log'); hear(127, 'Adventurer obtains an earth crystal.'); assert(n() == 1 and O.rows[1].n == 2, 'twice')
    hear(127, 'Tovan obtains a fire crystal.'); assert(n() == 1, 'not yours'); hear(5, 'Adventurer obtains a joke.'); hear(1, 'Obtained: a joke.'); assert(n() == 1, 'said by people')
    hear(121, 'You find an earth crystal on the Hare.'); assert(n() == 1, 'only found'); o.others = true; hear(127, 'Tovan obtains a fire crystal.'); assert(n() == 2); o.others = false
    o.gil = false; hear(127, 'Adventurer obtains 5 gil.'); assert(n() == 2); o.gil = true; hear(127, 'Adventurer obtains 5 gil.'); assert(n() == 3)
    for i = 1, 30 do hear(127, 'Adventurer obtains a thing' .. i .. '.') end; assert(n() == 20, 'not endless'); frame(); skipped = skipped + 8; frame(); assert(n() == 0, 'gone again')
    o.on = false; hear(127, 'Adventurer obtains an earth crystal.'); assert(n() == 0); o.on = true
end
-- the second chat window
do local T = require('mist.chat'); local D = store.data; assert(not D.chat2.on, 'off until asked for')
    local shown = {}; local L2 = require('mist.lib'); local text = L2.text; local where
    L2.text = function(dl2, s, ...) if where then shown[where .. s:gsub('%s+$', '')] = true end return text(dl2, s, ...) end
    local d1, d2 = T.draw, T.draw2; local function look() shown = {}; skipped = skipped + 0.4; frame() end
    hear(28, 'Hitline!'); hear(14, '<Halden> Linkline!'); hear(9, 'Wren : Sayline!')
    local W = require('mist.main'); local function sees(v, o) where = 'x'; shown = {}; T.other = v == 1 and D.chat2.on and D.chat2.split and D.chat2 or nil; (v == 1 and T.draw or T.draw2)(dl, 0, 0, 1, nil, o, 640, 290); where = nil; local s = ''; for q in pairs(shown) do s = s .. q .. '\n' end return s end
    T.tab = 1; assert(sees(1, D.chat):find('Hitline')); cmd({ command = '/mist split battle' }); assert(D.chat2.on and D.chat2.placed and T.name2(D.chat2) == 'Battle' or true); look()
    assert(D.chat2.placed, 'has its place'); local one, two = sees(1, D.chat), sees(2, D.chat2)
    assert(two:find('Hitline') and not two:find('Sayline') and not two:find('Linkline'), two); assert(not one:find('Hitline') and one:find('Sayline') and one:find('Linkline'), one)
    T.tab = 5; assert(sees(1, D.chat):find('Hitline'), 'its own tab keeps it'); T.tab = 1; D.chat2.split = false; assert(sees(1, D.chat):find('Hitline')); D.chat2.split = true
    cmd({ command = '/mist split ls' }); one, two = sees(1, D.chat), sees(2, D.chat2); assert(two:find('Linkline') and not two:find('Hitline') and one:find('Hitline') and not one:find('Linkline')); assert(T.name2(D.chat2) == 'Linkshell')
    local x1, y1, _, h1 = require('mist.layout').box(D, 'chat2', 1920, 1080); local _, y0 = require('mist.layout').box(D, 'chat', 1920, 1080); assert(y1 + h1 <= y0, 'above the first'); T.two.scroll = 3; assert(T.scroll == 0)
    cmd({ command = '/mist split nonsense' }); assert(D.chat2.on); cmd({ command = '/mist split off' }); assert(not D.chat2.on); look(); L2.text = text; T.two.scroll = 0
end
-- at a moogle: its menus, the delivery box, storage beside your bag, gardening
do local P, M2 = require('mist.panes'), require('mist.menu'); local G2 = raw_dofile('tests/moogle.lua'); local at = {}; local wn = dl
    local function show(t) WIN = {}; for _ = 1, 4 do skipped = skipped + 0.3; frame() end; for n2, w2 in pairs(t) do WIN[n2] = w2 end; for _ = 1, 6 do skipped = skipped + 0.2; frame() end; for n2 in pairs(t) do assert(not P.off[n2], n2 .. ' was given back'); assert(P.hid[n2] or M2.hid[n2], n2 .. ' is hidden, ours is there') end end
    local npc0 = store.data.menu.npc; store.data.menu.npc = true; show(G2.moogle); assert(M2.up.mogext and M2.up.mogext.rows[2].text == 'Delivery Box'); show(G2.places); assert(#M2.up.storage2.rows == 14)
    local hx = '4B2C7601010100FFFFFFFFFF0101FFFF0700000041482D4A65756E6F00000000000000000000000000000000FC010100FFFF000000000000D900000000000000000000000000000000000000000000000000000000000000'
    local pk2 = hx:gsub('..', function (c) return string.char(tonumber(c, 16)) end); local Z2 = require('mist.slots'); for _, f in ipairs(h.packet_in) do f({ id = 0x04B, data = pk2, size = #pk2 }) end
    assert(Z2.gil.post1[1] == 217 and not Z2.ids.post1[1] and Z2.from[1] == 'AH-Jeuno', 'money from the auction house')
    show(G2.receive); assert(P.up.post1 and P.up.post2 and P.up.inventor); show(G2.send); show(G2.storage); assert(P.up.bank and P.up.inventor)
    for i = 1, 6 do local w2 = {}; for a, b in pairs(G2.moogle.mogext) do w2[a] = b end; w2.name = 'plnt' .. i; show({ ['plnt' .. i] = w2 }); assert(M2.up['plnt' .. i].title or true) end
    local f = {}; for a, b in pairs(G2.storage.bank) do f[a] = b end; f.name = 'furnitur'; show({ furnitur = f, iteminfo = G2.storage.iteminfo }); assert(P.up.furnitur); store.data.menu.npc = npc0; WIN = {}; for _ = 1, 4 do skipped = skipped + 0.3; frame() end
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
do -- enemies on the minimap: those a server mod added too, over your own marker, and the target in any case
    local MM, ll, was = require('mist.minimap'), vana.log, {}; local logged = {}; vana.log = function(t) logged[#logged + 1] = tostring(t) end
    local me = vana.game.entity(0x401)
    local function order() local x = {}; out = function(k, a) if k == 'IMG' then x[#x + 1] = tostring(a) end end; skipped = skipped + 0.5; frame(); out = function() end
        local mine, dots, over = nil, 0, 0; for i, n in ipairs(x) do if n:find('map_player') then mine = i elseif n:find('markers/enemy') then dots = dots + 1; if mine then over = over + 1 end end end
        assert(mine, 'you'); return dots, over end
    local n0 = order(); foe[0x800], foe[0x8FF], foe[0x500] = { me.x + 2, me.y }, { me.x, me.y + 20 }, { me.x + 5, me.y }
    local n1, over = order(); assert(n1 == n0 + 2, ('two more, no player: %d %d'):format(n0, n1)); assert(over == n1, 'on top of your own marker')
    local hit = 0; for _, t in ipairs(logged) do if t:find('added Added 2048 index 800') and t:find(': dot') then hit = hit + 1 end end; order(); assert(hit == 1, 'written down once')
    foe[0x800], foe[0x8FF], foe[0x500] = nil, nil, nil; vana.log = ll; skipped = skipped + 0.5; frame()
    -- a target the scan does not see
    local ge, gt = vana.game.entity, vana.game.target
    vana.game.entity = function(i) if i == 0x812 then return { name = 'Foreman', is_monster = true, hpp = 90, distance_yalms = 9, x = me.x + 8, y = me.y } end return ge(i) end
    vana.game.target = function(...) local t = {}; for k, v in pairs(gt(...)) do t[k] = v end; t.active, t.index, t.id = true, 0x812, 99 return t end
    skipped = skipped + 0.5; frame(); local n2 = order(); vana.game.entity, vana.game.target = ge, gt; local n3 = order(); assert(n2 == n3 + 1 or n2 == n0 + 1, ('the target: %d, without %d'):format(n2, n3)); skipped = skipped + 0.5; frame()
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
    do  -- the right stick moves it from any row, and the game sees the stick at rest; the left one, the triggers and a shut map are left alone
        local ffi = require('ffi'); local st = ffi.new('MIST_XSTATE'); local q = A.open
        local function ev(n, e) for _, f in ipairs(h[n] or {}) do f(e) end return e end
        local function mid() q.zoom, q.shown, q.want, q.u, q.v = 8, 8, nil, q.info[4] / 2, q.info[5] / 2; go(); return q.u, q.v end
        local u, v = mid(); st.rx, st.ry, st.lx = 32767, 0, 500; ev('xinput_state', { user = 0, state = st }); go(); assert(q.u > u and q.v == v and st.rx == 0 and st.lx == 500, 'right')
        st.rx, st.ry = 0, 32767; ev('xinput_state', { user = 0, state = st }); u, v = mid(); go(); assert(q.v < v and q.u == u, 'up is up')
        st.rx, st.ry = 3000, -3000; ev('xinput_state', { user = 0, state = st }); u, v = mid(); go(); assert(q.u == u and q.v == v, 'at rest')
        assert(ev('dinput_button', { button = 20, state = 65535 }).state == 32768); u, v = mid(); go(); assert(q.v > v and q.u == u, 'a PlayStation pad, down')
        ev('dinput_button', { button = 20, state = 32768 }); ev('dinput_button', { button = 8, state = 0 }); u, v = mid(); go(); assert(q.u < u and q.v == v, 'and left'); ev('dinput_button', { button = 8, state = 32900 }); u = mid(); go(); assert(q.u == u)
        assert(ev('dinput_button', { button = 12, state = 65535 }).state == 65535 and ev('dinput_button', { button = 0, state = 9 }).state == 9, 'not ours')
        A.open = nil; st.rx = 32767; ev('xinput_state', { user = 0, state = st }); assert(st.rx == 32767 and ev('dinput_button', { button = 8, state = 0 }).state == 0, 'shut: the camera has it'); A.open = q
        local T, cfg = require('mist.stick'), vana.config; vana.config = { get = function() end, game = function() return '8,9,13,12,10,0,1,3,2,15,-1,-1,14,-33,-33,32,32,-36,-36,35,35,6,7' end }; local a, b = T.axes(); assert(a == 12 and b == 16, 'an Xbox pad by the game\'s own map')
        vana.config.game = function() return '4,6,11,7,10,2,0,1,3,-1,-1,-1,9,33,33,32,32,37,37,34,34,41' end; a, b = T.axes(); assert(a == 8 and b == 20)
        vana.config.get = function(s2, k) return s2 == 'ffxi' and k == 'gamepad.guid' and '{ab}' or s2 == 'gamepads' and k == '{AB}.buttons' and '8,9,13,12,10,0,1,3,2,15,-1,-1,14,-33,-33,32,32,-36,-36,35,35' or nil end; a, b = T.axes(); assert(a == 12 and b == 16, 'the pad\'s own map first'); vana.config = cfg; go()
        q.zoom, q.shown = 14, 14
    end
    local was = vana.gamedata.zones; vana.gamedata.zones = setmetatable({}, { __index = function(_, z) return { name = 'Area ' .. z } end })
    for _ = 1, 2 do FIRE('menuwind', 'down', 12) end; FIRE('menuwind', 'select', 12); assert(#A.open.areas > 200); go(); FIRE('menuwind', 'down', 12); FIRE('menuwind', 'select', 12); assert(A.open.zone ~= 107 and not A.open.areas); go()
    for _ = 1, 3 do A.act('up') end; A.act('select'); assert(A.open.zone == 107 and A.open.zoom >= 4); go()
    A.open.row = 10; FIRE('menuwind', 'select', 12); assert(not A.open and not S.modal and PRESSED == 'menuwind12', 'the game\'s own map'); PRESSED = nil
    FIRE('menuwind', 'select', 12); go(); assert(not A.open, 'not caught on its way'); for _ = 1, 12 do go() end; FIRE('menuwind', 'select', 12); go(); assert(A.open, 'ours again')
    do  -- the list itself: every Zilart mission, all seven stones with their key items, nothing off its map, no working names
        local K, idx, zones = require('mist.marks').all(), dofile(arg[1] .. '/maps/index.lua'), {}
        for _, n in ipairs({ 0, 4, 6, 8, 10, 12, 14, 16, 18, 20, 22, 23, 24, 26, 27, 28, 30 }) do assert(K.story['m:zilart:' .. n], 'Zilart ' .. n) end
        local s, ki = K.story['m:zilart:10'], {}; for i = 2, #s do ki[s[i][6]] = true end; assert(#s == 8); for n = 239, 245 do assert(ki[n], 'stone ' .. n) end; assert(#K.story['m:zilart:14'] == 9)
        for z, l in pairs(K.areas) do local m = idx[z]; for _, p in ipairs(l) do assert(require('mist.marks').KIND[p[1]], p[1]); if m then local u, v = (p[3] - m[1]) * m[3], (m[2] - p[4]) * m[3]; assert(u > -20 and v > -20 and u < m[4] + 20 and v < m[5] + 20, 'off the map of ' .. z) end end end
        for k, q in pairs(K.story) do for i = 2, #q do local w = q[i][5]; assert(#w > 0 and not w:find('_') and not w:lower():find('blank') and not w:find('qm%d'), k .. ': ' .. w) end end
    end
    do  -- the marks: what is open by the quest log, its places in any area, done ones ticked, and the switches
        local L0 = require('mist.lib'); local K, G, o = require('mist.marks'), require('mist.gamemap'), D.marks; local AC, have = AshitaCore, { [239] = true }; local MM = AC.GetMemoryManager()
        local P = setmetatable({ HasKeyItem = function(_, id) return have[id] == true end }, { __index = function() return function() return 0 end end })
        AshitaCore = setmetatable({ GetMemoryManager = function() return setmetatable({ GetPlayer = function() return P end }, { __index = MM }) end }, { __index = AC })
        local function kinds(zone) local t = {}; for _, m in ipairs(K.zone(zone, o)) do t[m.kind] = (t[m.kind] or 0) + 1 end return t end
        K.quest, K.mission, K.heard, K.list, K.version = { current = {}, completed = {} }, {}, false, nil, 900
        A.open.row = 5; A.act('select'); assert(#A.open.areas == 1 and A.open.areas[1].name:find('Change areas')); A.act('select'); assert(A.open and not A.open.areas)
        assert(not kinds(123).quest and kinds(123).exit == 7 and kinds(123).book == 1); LOG({ zilart = 10 }, { [0x78] = { 3 }, [0xB8] = { 4 } }); assert(kinds(123).quest == 1 and kinds(250).quest and not kinds(250).start)
        o.starts = true; local before = kinds(250).start or 0; LOG({ zilart = 12 }, { [0x78] = {}, [0xB8] = { 3 } }); assert(before > 0 and not kinds(123).quest and not kinds(250).quest, 'moved on'); o.starts = false
        LOG({ zilart = 10 }, { [0x78] = { 3 } }); A.open.row = 5; A.act('select'); assert(#A.open.areas == 2 and A.open.areas[1].name == 'Headstone Pilgrimage' and A.open.areas[1].value == '1/7'); go()
        A.act('select'); assert(#A.open.areas == 8 and A.open.areas[8].done and not A.open.areas[1].done, 'the seven stones'); go(); A.back(); assert(#A.open.areas == 2 and A.open.title == 'Quest places'); A.act('select'); A.act('up'); A.act('select')
        assert(A.open.zone == 123 and A.open.areas[1].name == 'Lead me there' and A.open.mark); for _ = 1, 40 do go() end; local i = A.open.info; assert(A.open.zoom == 2.5 and math.abs(A.open.shown - 2.5) < 0.05 and true); local seen; local image = L0.image; L0.image = function(d2, n, x, y, w, h3, ...) if n == 'markers/quest' and x > 430 and x + w < 1850 and y > 120 and y + h3 < 985 then seen = true end return image(d2, n, x, y, w, h3, ...) end; go(); L0.image = image; assert(seen, 'the stone is in view')
        do  -- led there by Wayfarer: asked with the place, its answer as the areas on the way and a line; without it, or an old one, it says so
            local WY, was, out = require('mist.way'), vana.addons, {}; vana.addons = { send = function(n, t2, d) if t2 ~= 'quiet' then out[#out + 1] = { n, t2, d } end return true end }
            local function hear(d) for _, f in ipairs(h.addon_message) do f({ from = 'wayfarer', topic = 'way', data = d }) end end
            A.act('select'); go(); assert(out[#out][1] == 'wayfarer' and out[#out][2] == 'go' and #out[#out][3].places == 1 and out[#out][3].places[1][1] == 123 and WY.asked)
            for _ = 1, 30 do go() end; assert(A.open.says:find('1%.14%.0'), A.open.says)
            local p = out[#out][3].places[1]; hear({ on = true, name = p[5], zone = 123, here = 123, x = p[2], y = p[3], steps = { { 124 }, { 205 }, { 123 } }, points = { 400, 300, 0, 450, 300, 0, 493, 303, 0 } }); go()
            assert(A.open.areas[1].name == 'Stop leading me' and #A.open.areas == 5 and A.open.areas[3].name:find('^1%. Area 124'), 'the way in steps')
            local n, real = 0, dl.AddLine; rawset(dl, 'AddLine', function(s, a, b, c, w) if w and w > 3 then n = n + 1 end return real(s, a, b, c, w) end); go(); rawset(dl, 'AddLine', real); assert(n >= 4, 'and a line: ' .. n)
            A.open.at = 1; A.act('select'); go(); assert(out[#out][2] == 'stop' and not WY.now and A.open.areas[1].name == 'Lead me there')
            vana.addons = { send = function() return false end }; A.act('select'); go(); assert(A.open.says:find('needs the Wayfarer'), 'without it'); WY.missing = nil; vana.addons = was
            A.back(); assert(#A.open.areas == 8); A.open.at = 1; vana.addons = { send = function(n, t2, d) if t2 ~= 'quiet' then out[#out + 1] = { n, t2, d } end return true end }; A.act('select'); go(); assert(#out[#out][3].places == 6, 'the nearest of what is left'); hear({ on = false }); go(); vana.addons = was
            while A.open.areas do A.back() end
        end
        A.open.row = 7; A.act('select'); assert(#A.open.areas == #K.LAYERS); A.open.at = 4; A.act('select'); assert(not o.exits and not kinds(123).exit and A.open.areas); A.act('select'); assert(o.exits); A.back(); assert(not A.open.areas)
        -- the squares agree with <pos>, and the game's own pictures with their levels
        local en, sh = G.entries, G.sheet; local lines, real = {}, dl.AddLine; G.entries = function(z) return z == 123 and { { floor = 1, scale = 4, x = -256, y = -256, pic = 1 }, { floor = 0, scale = 4, x = -256, y = -256, pic = 0 } } or { { floor = 0, scale = 2, x = -256, y = -256, pic = 0 } } end
        local asked = {}; G.sheet = function(z, e) asked[#asked + 1] = e.floor; return { tex = { ptr = 1 }, info = { -400, 400, 0.6, 512, 512 } } end
        A.open.zone = nil; A.open.areas = { { id = 102 } }; A.open.at = 1; A.act('select'); assert(A.open.zone == 102 and not A.open.real); rawset(dl, 'AddLine', function(s, ...) lines[#lines + 1] = 1; return real(s, ...) end); go(); rawset(dl, 'AddLine', real); assert(#lines >= 20, 'the squares')
        do  -- a letter stands in the square that <pos> gives for the same spot
            local q, at = { zone = 102, levels = G.entries(102), info = { -640, 640, 1, 1280, 1280 } }, {}; local text = L0.text
            L0.text = function(d2, s, x, y) at[s] = { x, y } end; A.grid(dl, q, 0, 0, 1, { -1, -1, 1281, 1281 }, 1); L0.text = text
            assert(at.H and at['6']); local gz, ge = G.zone, G.entry; G.zone, G.entry = 102, q.levels[1]; local sq = G.square(102, at.H[1] - 640, 640 - at['6'][2] - 10); G.zone, G.entry = gz, ge; sq = type(sq) == 'table' and table.concat(sq, '-') or tostring(sq); assert(sq:find('H') and sq:find('6'), 'H-6 is ' .. sq)
        end
        A.open.areas = { { id = 123 } }; A.open.at = 1; A.act('select'); A.open.row = 8; A.act('select'); assert(A.open.real and o.real and A.open.level == 1 and asked[#asked] == 0); go(); A.act('select'); assert(A.open.level == 2 and asked[#asked] == 1); go(); A.act('select'); assert(not A.open.real and not o.real, 'and back to ours'); go()
        G.entries, G.sheet = en, sh; AshitaCore = AC; K.quest, K.mission, K.heard, K.list = { current = {}, completed = {} }, {}, false, nil; K.version = K.version + 1
        A.open.areas = { { id = 107 } }; A.open.at = 1; A.act('select'); go()
    end
    WIN = {}; for _ = 1, 6 do go() end; assert(not A.open, 'goes with the menu'); vana.gamedata.zones = was
    do
        -- and on the minimap: open ones near and far (at the edge), ways out, not what is done
        local MM, KK, L1 = require('mist.minimap'), require('mist.marks'), require('mist.lib'); local zone, image, n = KK.zone, L1.image, {}
        KK.zone = function() return { { kind = 'quest', what = 'x', name = 'x', quest = 'x', x = 5000, y = 5000, z = 0 }, { kind = 'quest', what = 'x', name = 'x', quest = 'x', x = -5000, y = 5000, z = 0, done = true }, { kind = 'exit', name = 'x', x = 5000, y = 5000, z = 0 } } end
        L1.image = function(d2, name, ...) n[name] = (n[name] or 0) + 1; return image(d2, name, ...) end; local on = D.map.on; D.map.on = true; go(); D.map.on = on; KK.zone, L1.image = zone, image
        assert(n['markers/quest'] == 1 and not n['markers/exit'], 'the edge is for quests only: ' .. tostring(n['markers/quest']) .. ' ' .. tostring(n['markers/exit']))
    end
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
do                                  -- logged out by hand: the game still has the old party list, nothing of ours stays on the title screen
    local n; local function texts() n = 0; out = function(k) if k == 'TXT' or k == 'IMG' or k == 'RECT' then n = n + 1 end end; skipped = skipped + 0.5; frame(); out = function() end; return n end
    local function packet(id, kind) for _, f in ipairs(h.packet_in) do f({ id = id, data = string.char(id, 0, 0, 0, kind) .. ('\0'):rep(300) }) end end
    local full = texts(); assert(full > 50, 'on screen'); packet(0x00B, 2); assert(texts() > 50, 'a zone line is not a logout')
    packet(0x00B, 1); assert(texts() == 0, 'logged out: ' .. n .. ' things left'); assert(texts() == 0, 'and it stays away')
    packet(0x00A, 0); assert(texts() > 50, 'back with the next login'); NOBODY = true; assert(texts() == 0, 'a lost connection'); NOBODY = nil; assert(texts() > 50, 'back again'); skipped = skipped + 9; frame()
end
do -- Boss Rush: banners from its own chat lines, which stay in the log
    local BR, said = require('mist.rush'), {}
    local function seen() said = {}; out = function(k, a, b, c, d, e, t) if k == 'TXT' then said[tostring(t)] = true end end; frame(); out = function() end end
    local function wait(n) skipped = skipped + n end
    local e = { mode = 1, message = '[Boss Rush] Rest: everyone is healed. Duke Malvorath comes in 25 seconds.' }
    for _, f in ipairs(h.text_in) do f(e) end; assert(not e.blocked, 'the line stays in the log')
    wait(1.5); seen(); assert(said['Next: Duke Malvorath'] and said['in 24 seconds'], 'the next boss')
    hear(1, '[Boss Rush] Blessing: Tailwind! Until the run is over: Haste +3%, Fast Cast +3%.'); wait(1); seen(); assert(said['Blessing: Tailwind'] and said['Haste +3%, Fast Cast +3%'], 'the blessing')
    wait(7); seen(); assert(not said['Blessing: Tailwind'] and not said['Next: Duke Malvorath'], 'out of the way')
    wait(12); seen(); assert(said['Next: Duke Malvorath'], 'again for the last seconds')
    hear(1, "[Boss Rush] Boss 5 of 5: Duke Malvorath! It waits for your first hit."); wait(1); seen(); assert(said['Duke Malvorath'] and said['Boss 5 of 5'], 'here it is'); assert(not BR.coming)
    hear(1, '[Boss Rush] Boss 3 of 5: Raven Company, a rival squad! They wait for your first hit.'); wait(1); seen(); assert(said['Raven Company'] and said['Boss 3 of 5'])
    hear(1, '[Boss Rush] Not over yet: Quillon is still standing, at 19% HP.'); wait(1); seen(); assert(said['Quillon is still standing'] and said['19% HP left'], 'the last one')
    -- its tricks: what to do, with the seconds; the moves by the game's own line, of the boss only
    hear(1, '[Boss Rush] Boss 5 of 5: Duke Malvorath! It waits for your first hit.'); hear(110, 'Goblin Smithy readies Bomb Toss.'); assert(not BR.move, 'only the boss')
    hear(1, '[Boss Rush] Duke Malvorath winds up for something big! Stun it or hit it hard within 8 seconds.'); hear(110, 'The Duke Malvorath readies Bloodrake.'); wait(1.5); seen()
    assert(said['Stun it now!  7'] and said['Duke Malvorath:  Bloodrake'], 'what to do')
    hear(1, '[Boss Rush] The wind-up is broken!'); wait(0.5); seen(); assert(said['Wind-up broken!'] and not said['Stun it now!  7'], 'done'); hear(110, 'Duke Malvorath readies Heliovoid.'); wait(3.2); seen(); assert(said['Heliovoid'] and said['Duke Malvorath'], 'a move alone'); wait(5); seen(); assert(not BR.act and not BR.move and not said['Wind-up broken!'], 'gone')
    for _, l in ipairs({ 'X sheds her plates! She is much faster now.|Plates are off!', 'X turns on Kasha for 7 seconds! Heal them.|Protect them!  7', 'X makes a last stand! Finish it!|Finish it!', 'X falls! Y fights on alone, and faster.|One left!', 'X is guarded! Physical damage is halved for 15 seconds. Magic goes through.|Use magic!', 'X begins to pray! Silence it, stun it or hit it hard within 9 seconds.|Stun or silence it!  9', 'X is warded! Magic damage is halved for 20 seconds. Weapons go through.|Use weapons!', 'X attacks in a flurry for 12 seconds!|Heal the tank!', 'Sable slips past your tank and goes for Bob! A stun stops it.|Stun the thief!  8', 'Mirelle casts a cure! Stun or silence stops it.|Stop the cure!', 'X is worn out and slows down. Go!|It is tired: attack!', 'The guard cracks! X takes 25% more physical damage for 12 seconds.|Weapons now!' }) do
        local line, want = l:match('^(.-)|(.+)$'); hear(1, '[Boss Rush] ' .. line); wait(0.2); seen(); assert(said[want], want) end
    BR.act = nil; for _, l in ipairs({ 'Stun it now! (Duke Malvorath)', 'Next: Duke Malvorath, in 25 seconds.', 'Blessing picked, Vigor: Max HP +5%.', 'Quillon is still standing!' }) do local was = BR.big; hear(14, '[Boss Rush] ' .. l); assert(not BR.act and BR.big == was, 'no second banner: ' .. l) end
    hear(1, '[Boss Rush] See this run again with !bossrush report.'); assert(not BR.fight and not BR.act, 'over')
    wait(9); hear(1, 'Bob : [Boss Rush] Boss 1 of 5: Nobody! It waits'); wait(1); seen(); assert(not said['Nobody'] and not BR.big, 'only the server itself')
    -- Relic Marks: a row for each payment, and the run's total at the end
    do local O, o = require('mist.loot'), store.data.loot; wait(9); O.rows = {}
        local function row(kind) for _, r in ipairs(O.rows) do if r.mark == kind then return r end end end
        hear(1, "[Boss Rush] Boss 1 of 5: Zu'Vho Ironback! It waits for your first hit."); hear(1, "[Boss Rush] Zu'Vho Ironback falls! +1 Relic Mark (you have 41)."); wait(0.5); seen()
        assert(row('relic').n == 1 and row('relic').total == 41 and said['+1 Relic Mark'] and said['you have 41'], 'the first boss'); assert(not BR.sum, 'not over yet')
        wait(9); frame(); assert(not row('relic'), 'gone again')
        hear(1, '[Boss Rush] Skarnwing falls! +2 Relic Marks (you have 43).'); hear(1, '[Boss Rush] Duke Malvorath falls! +4 Relic Marks (you have 47).'); hear(1, '[Boss Rush] Grade S! Five fights in 13:22, nobody fell.')
        hear(1, '[Boss Rush] Grade S pays 3 more: you have 50.'); hear(1, '[Boss Rush] No blessings all run: 2 more marks, you have 52.'); hear(1, '[Boss Rush] Your first full clear as PLD: 60 more marks, you have 112.')
        hear(1, '[Boss Rush] All five are down! That is clear number 7. You go back in 20 seconds.'); hear(1, '[Boss Rush] See this run again with !bossrush report.'); wait(0.5); seen()
        assert(row('relic').n == 71 and row('relic').total == 112, 'added up'); assert(said['+72 Relic Marks'] and said['earned this run.  You have 112 now.'], 'the whole run'); wait(13); seen(); assert(not BR.sum and not said['+72 Relic Marks'])
        hear(1, '[Boss Rush] Boss 1 of 5: Old Tidebreaker! It waits for your first hit.'); hear(1, '[Boss Rush] Your squad has fallen. You keep every mark you earned, and the next run is a little easier.'); assert(not BR.sum, 'nothing earned')
        hear(1, '[Boss Rush] Old Tidebreaker falls! +2 Relic Marks (you have 114).'); hear(1, '[Boss Rush] Your squad has fallen. You keep every mark you earned, and the next run is a little easier.'); assert(BR.sum.head == '+2 Relic Marks', 'a lost run'); wait(13); frame()
        hear(1, '[Boss Rush] You have 114 Relic Marks and 7 full clears.'); hear(1, '[Boss Rush] That takes 40 marks. You have 14.'); hear(1, '[Boss Rush] Aegis: now stage 2! You have 74 marks left.'); assert(not row('relic'), 'spending and asking are not earning')
        hear(1, '[Boss Rush] Old Tidebreaker falls! That was practice, so no marks. You go back in 20 seconds.'); assert(not row('relic') and not BR.run)
        O.rows = {}; hear(121, 'You earned 99 Battle Marks (total: 512).'); hear(121, 'Notorious monster defeated: 25 Battle Marks (total: 537).'); hear(121, '10 Battle Marks from your last 100 kills (total: 547).'); hear(121, 'First win of the day! You earned 60 Battle Marks (total: 607).'); hear(121, '[Prestige] You earned 100 Battle Marks (707 now).'); hear(121, 'Dark Knight level 50: 5 Battle Marks (total: 712).')
        assert(row('battle').n == 299 and row('battle').total == 712 and #O.rows == 1, 'battle marks'); hear(121, 'Dark Knight level 50: 5 Battle Marks (total: 712).'); assert(row('battle').n == 299, 'one line twice')
        hear(1, 'Bob : 5 Battle Marks (total: 5).'); hear(1, 'Bob : [Boss Rush] X falls! +9 Relic Marks (you have 9).'); assert(row('battle').n == 299 and not row('relic'), 'only the server itself')
        O.rows = {}; o.marks = false; hear(121, 'You earned 99 Battle Marks (total: 811).'); assert(#O.rows == 0, 'turned off'); o.marks = true; wait(9); frame()
    end
    store.data.rush.on = false; hear(1, '[Boss Rush] Boss 1 of 5: Zu\'Vho Ironback! It waits for your first hit.'); wait(1); seen(); assert(not said["Zu'Vho Ironback"], 'turned off'); store.data.rush.on = true; wait(9); frame()
end
do -- Dungeons: the same banners from that mod's lines
    vana.game.entity_count = vana.game.entity_count or function() return 0 end
    local BR, said = require('mist.rush'), {}
    local function seen() said = {}; out = function(k, a, b, c, d, e, t) if k == 'TXT' then said[tostring(t)] = true end end; frame(); out = function() end end
    local function wait(n) skipped = skipped + n end
    local function D(l) hear(1, '[Dungeon] ' .. l); wait(0.5); seen() end
    wait(20); frame(); BR.fight, BR.big, BR.act, BR.sum = nil, nil, nil, nil
    D('Welcome to The Fangpit. The Mamool Ja train here.'); assert(said['The Fangpit'], 'welcome')
    D('(1 of 7) Recruits are training past the gate.'); assert(said['Recruits are training past the gate.'] and said['Fight 1 of 7'], 'the fight')
    D('Follow the Scout: 34 steps northwest.'); assert(said['Fight 1 of 7'], 'the way waits'); wait(7); D('Follow the Scout: 30 steps northwest.'); assert(said['30 steps northwest'] and said['to the Scout'], 'the way')
    wait(7); D("Pitlord Gnasher: 21 steps east."); assert(said['21 steps east'] and said['to Pitlord Gnasher'], 'the way to the enemy')
    D('X is guarded! Weapons do half damage for 15 seconds. Magic goes through.'); assert(not BR.act, 'no boss yet')
    D('(5 of 7) They keep a beast in the pit.'); D('Boss ahead: Pitlord Gnasher! The beast rears up. Stun it.'); assert(said['Pitlord Gnasher'] and said['Boss.  Fight 5 of 7'], 'the boss')
    D('Pitlord Gnasher winds up for something big! Stun it or hit it hard within 8 seconds.'); assert(said['Stun it now!  8'], 'the wind-up'); hear(110, 'Pitlord Gnasher readies Tusk.'); wait(0.3); seen(); assert(said['Pitlord Gnasher:  Tusk'], 'its move')
    D('The wind-up is broken!'); assert(said['Wind-up broken!'])
    for _, l in ipairs({ 'X is guarded! Weapons do half damage for 15 seconds. Magic goes through.|Use magic!', 'The guard cracks! Weapons do 25% more to X for 12 seconds.|Weapons now!', 'X is warded! Magic does half damage for 15 seconds. Weapons go through.|Use weapons!', 'X attacks in a flurry for 12 seconds!|Heal the tank!', 'X begins to pray! Silence it, stun it or hit it hard within 9 seconds.|Stun or silence it!  9', 'X calls for help! The helpers run off after 45 seconds.|Helpers coming!', 'X goes berserk! It hits harder and faster until it falls.|Berserk!' }) do
        local line, want = l:match('^(.-)|(.+)$'); D(line); assert(said[want], want) end
    -- the timer bars: what runs, what ends early, what comes next
    local TM = require('mist.timers'); local function ids() local t = {}; for _, b in ipairs(TM.bars) do t[#t + 1] = b.id end table.sort(t); return table.concat(t, ' ') end
    D('Welcome to The Fangpit (Heroic). The Mamool Ja train here.'); assert(TM.tier == 2 and not TM.fight); D('Welcome to The Fangpit (Normal). The Mamool Ja train here.'); assert(TM.tier == 1)
    D('(7 of 7) The last one.'); D('Boss ahead: Overseer Gahraal Ja! Watch out.'); assert(TM.fight == 'Overseer Gahraal Ja' and #TM.plan == 5 and TM.plan[1][1] == 'flurry' and TM.plan[1][2] == 85, 'its plan'); wait(1); seen(); assert(said['Next: flurry'], 'what comes next')
    D('Overseer Gahraal Ja attacks in a flurry for 12 seconds!'); assert(ids() == 'flurry' and #TM.plan == 4 and said['Flurry: heal the tank'] and said['12'], 'a bar with its seconds'); assert(TM.plan[1][1] == 'ward')
    D('Overseer Gahraal Ja is warded! Magic does half damage for 15 seconds. Weapons go through.'); assert(ids() == 'flurry ward'); D('Overseer Gahraal Ja is worn out and slows down. Go!'); assert(ids() == 'tired ward'); D('The ward fades.'); assert(ids() == 'tired'); wait(13); seen(); assert(ids() == '', 'over')
    D('Overseer Gahraal Ja calls for help! The helpers run off after 45 seconds.'); D('Overseer Gahraal Ja winds up for something big! Stun it or hit it hard within 6 seconds.'); assert(TM.rows({ next = true })[1].id == 'charge' and TM.rows({ next = true })[1].sec == 6, 'soonest first'); D('The wind-up is broken!'); assert(ids() == 'helpers')
    D('Overseer Gahraal Ja goes berserk! It hits harder and faster until it falls.'); wait(60); seen(); assert(ids() == 'rage' and #TM.plan == 0, 'until it falls ' .. ids())
    D('Your squad has fallen. Accept the Raise: this fight starts over. Do not go to your home point.'); assert(ids() == '' and not TM.plan); D('(7 of 7) The last one.'); D('Boss ahead: Overseer Gahraal Ja! Watch out.'); assert(#TM.plan == 5, 'from the start again')
    store.data.timers.on = false; D('Overseer Gahraal Ja is warded! Magic does half damage for 15 seconds. Weapons go through.'); assert(not said['Ward: use weapons'], 'turned off'); store.data.timers.on = true
    local ge, gc = vana.game.entity, vana.game.entity_count; vana.game.entity_count = function() return 3 end; vana.game.entity = function(i) return i == 2 and { name = 'Overseer Gahraal Ja', hpp = 87, index = 2 } or nil end; wait(2); seen(); assert(said['at 85%  (now 87%)'], 'its health'); vana.game.entity, vana.game.entity_count = ge, gc
    D('(1 of 7) Next.'); assert(not TM.fight and ids() == ''); D('(5 of 7) They keep a beast in the pit.'); D('Boss ahead: Pitlord Gnasher! The beast rears up. Stun it.')
    BR.act = nil; hear(14, '[Dungeon] Stun it now! (Pitlord Gnasher)'); hear(14, '[Dungeon] They keep a beast in the pit.'); assert(not BR.act, 'no second banner')
    D('Your squad has fallen. Accept the Raise: this fight starts over. Do not go to your home point.'); assert(said['Your squad has fallen'])
    D('You get 2 dungeon coins. You have 12 now.'); D('You get 11 dungeon coins. You have 23 now.'); D('The Fangpit is cleared in 9:04! You go home in 60 seconds, or type !dungeon leave.')
    assert(said['The Fangpit cleared in 9:04!'] and said['+13 dungeon coins.  You have 23 now.'], 'the end'); wait(13); seen(); assert(not BR.sum and not BR.fight, 'gone')
    hear(1, 'Bob : [Dungeon] (1 of 7) Nobody'); wait(1); seen(); assert(not said['Nobody'], 'only the server itself')
    store.data.rush.on = false; D('(1 of 7) Quiet.'); assert(not said['Quiet.'], 'turned off'); store.data.rush.on = true; wait(20); frame()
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
    -- the optional jobs (Prestige 0.5.0): 22 values, -1 for one that is switched off
    local z18 = ('0,'):rep(18); local function r22(lv) hear(1, '[MG:P]R|1|' .. z18 .. '0,0,1,0|' .. ('1,'):rep(18) .. lv .. '|1,3,5,8,12|75|1,3,6,10,18|22|0|8,6,5,4,3|20') end
    r22('-1,-1,40,75'); local all = PR.shown(); assert(#all == 20 and all[19] == 21 and all[20] == 22, 'only what is switched on'); assert(PR.summary().jobs == 1 and PR.summary().ready == 2, 'counted')
    cmd({ command = '/mist prestige' }); assert(PR.open.row == 20, 'opens on the Rune Fencer'); frame(); press(0xD0); assert(PR.open.row == 1, 'round'); press(0xCD); assert(PR.open.row == 11, 'across'); press(0xCB); assert(PR.open.row == 1); PR.close()
    r22('1,1,40,75'); assert(#PR.shown() == 22); cmd({ command = '/mist prestige' }); assert(PR.open.row == 22); press(0xCB); assert(PR.open.row == 11); frame()
    hear(1, '[MG:P]J|DNC|AGI +%d|2,4,6,8,10'); assert(PR.jobs.DNC, 'its bonus is read')
    hear(1, '[MG:P]R|1|' .. z18:sub(1, -2) .. '|' .. ('1,'):rep(17) .. '1|1,3,5,8,12|75|1,3,6,10,18|8|0|8,6,5,4,3|20'); PR.open.row = 22; frame(); assert(PR.open.row == 18 and #PR.shown() == 18, 'and 18 again'); PR.close()
    -- a Time Mage (the Altonis mod): number 24, after an empty 23
    hear(1, '[MG:P]R|1|' .. z18 .. '0,0,0,0,0,5|' .. ('75,'):rep(22) .. '-1,75|1,3,5,8,12|75|1,3,6,10,18|24|0|8,6,5,4,3|20'); all = PR.shown()
    assert(#all == 23 and all[22] == 22 and all[23] == 24, 'the gap is skipped'); assert(PR.summary().jobs == 1 and PR.summary().ready == 23 and PR.summary().ranks == 5, 'a Time Mage counts')
    hear(1, '[MG:P]J|TIM|Magic Accuracy +%d|2,4,6,8,10'); hear(1, '[MG:P]C|TIM|Snapshot +5%'); assert(#PR.jobs.TIM.bonuses == 1 and PR.jobs.TIM.cap == 'Snapshot +5%')
    cmd({ command = '/mist prestige' }); assert(PR.open.row == 23, 'opens on it'); frame(); press(0xD0); assert(PR.open.row == 1); press(0xCD); assert(PR.open.row == 13); frame(); hear(1, '[MG:P]NEW|TIM|5|1'); frame(); PR.close()
    hear(1, '[MG:P]R|1|' .. z18:sub(1, -2) .. '|' .. ('1,'):rep(17) .. '1|1,3,5,8,12|75|1,3,6,10,18|8|0|8,6,5,4,3|20'); assert(#PR.shown() == 18)
    -- job groups (Prestige 0.9.0)
    assert(#PR.groups == 0, 'an older server has none'); local before = #got
    local function G(i, n, rest) hear(1, ('[MG:P]G|%d|%d|%s'):format(i, n, rest)) end
    G(1, 2, 'Melee|1|4|3|2|6|3|Attack +5|Attack +10|WAR,MNK,DRK'); G(2, 2, 'Support|4|4|15|3|0|0|Max HP +40||WHM,RDM,BRD')
    assert(#PR.groups == 2 and #got == before and PR.groups[1].step == 1 and PR.groups[1].has.DRK and not PR.groups[1].has.WHM and PR.groups[2].next == '' and PR.groups[2].has.WHM, 'read, and kept out of the chat')
    assert(PR.group_missing(PR.groups[1]) == '3 ranks and 1 new job' and PR.group_missing(PR.groups[2]) == nil, 'what is missing')
    cmd({ command = '/mist prestige' }); frame(); press(0xD0); PR.close()
    G(1, 1, 'Melee|1|4|5|3|6|3|Attack +5|Attack +10|WAR,MNK,DRK'); assert(#PR.groups == 1 and PR.group_missing(PR.groups[1]) == '1 rank', 'fewer groups, and only what is missing')
    PR.flash = nil; hear(1, '[MG:P]NEW|DRK|2|1'); hear(1, '[MG:P]GROUP|Melee|1|4'); frame(); assert(PR.flash.job == 'DRK', 'the rank first'); skipped = skipped + 8; frame(); frame(); assert(PR.flash and PR.flash.group == 'Melee', 'then the group'); skipped = skipped + 8; frame(); frame(); assert(not PR.flash, 'and done')
    hear(1, '[MG:P]G|x|'); hear(1, '[MG:P]G|1|1'); cmd({ command = '/mist prestige' }); frame(); PR.close(); PR.groups = {} -- a broken line breaks nothing
    T.add = add
end
do -- squad: nothing asked until it's opened, the lines kept out of the chat, calls, merits and the keys
    local SQ, D = require('mist.squad'), store.data
    local ran0, inj0, got, add = vana.chat.run, vana.packets.inject, {}, T.add; T.add = function(m, s) got[#got + 1] = s; return add(m, s) end
    local F = SQUAD_SERVER(); RAN = {}
    local function wait(s) for _ = 1, s * 10 do skipped = skipped + 0.1; frame() end end
    local function key(c) skipped = skipped + 0.2; frame(); local took; for _, f in ipairs(h.key_data) do took = f({ key = c, down = true }) or took end; for _, f in ipairs(h.key_data) do f({ key = c, down = false }) end; frame(); return took end
    local function sent(p) local n = 0; for _, l in ipairs(F.sent) do if l:find(p, 1, true) then n = n + 1 end end return n end
    wait(30); assert(#F.sent == 0, 'asks nothing by itself'); assert(not key(0x01), 'Escape is the game\'s while the page is shut')
    local added; local add0 = vana.gameui.add; vana.gameui.add = function(m, l, f) if m == 'main_menu' then added = { l, f } end end
    assert(cmd({ command = '/mist squad' }) and SQ.open); wait(3)
    assert(SQ.answered and #SQ.mates == 11 and D.squad.seen, 'the squad is read'); assert(added and added[1] == 'Squad', 'a button in the main menu')
    assert(F.sent[1] == '!squad panel' and #RAN == 1 and SQ.channel, 'one chat line, then the packet'); wait(30)
    assert(F.packets > 5 and #RAN == 1 and F.full >= 1 and F.short >= 1, 'whole once, then the changes'); assert(not F.leaked, 'kept out of the log: ' .. tostring(F.leaked)); assert(#got == 0, 'and out of our chat')
    local m = SQ.mates; assert(m[1].out and not m[3].out and SQ.status(m[7]) == 'On a venture' and SQ.status(m[5]):find('^Ready in %d:%d%d$') and SQ.status(m[3]) == 'Away', 'who is where')
    assert(SQ.exp[2].cur == 14600 and SQ.exp[1].need == 0 and m[1].rec.id == 9001 and not m[6].rec, 'EXP and recruits'); assert(not SQ.merits_count(), 'the perk is known')
    -- call and dismiss, and the new state seen
    key(0xD0); key(0xD0); assert(SQ.open.row == 3); key(0x1C); assert(SQ.open.pane and SQ.open.item == 1); key(0x1C); wait(4); assert(sent('!squad call 3') == 1 and SQ.mates[3].out, 'called')
    key(0x1C); wait(4); assert(sent('!squad dismiss 3') == 1 and not SQ.mates[3].out, 'dismissed'); assert(SQ.note.text == 'Tovan has been dismissed.', SQ.note.text)
    assert(SQ.is_answer('Your party has room for 1 more, so Wren stays home.') and not SQ.is_answer('Tovan : call me later') and not SQ.is_answer('(Tovan) your party is great') and not SQ.is_answer('Tovan readies Red Lotus Blade.') and not SQ.is_answer('Wren uses Provoke.'))
    assert(key(0x01) and SQ.open and not SQ.open.pane, 'Escape goes back first')
    -- a merit: the first press only asks, the second spends; one at a time
    key(0xC8); key(0xC8); assert(SQ.open.row == 1); wait(2); assert(SQ.sheets[9001].points == 12 and #SQ.sheets[9001].items == 24, 'its merits, without the ones this world has not')
    key(0xCD); key(0xD0); key(0xD0); key(0xCD); assert(SQ.GROUPS[SQ.open.group][1] == 'attributes'); key(0xD0); assert(SQ.open.item == 4)
    key(0x1C); wait(1); assert(sent('!recruit merit Aldric') == 0, 'one press spends nothing'); wait(5); key(0x1C); assert(sent('!recruit merit Aldric') == 0, 'nor a late second one')
    key(0x1C); wait(2); assert(sent('!recruit merit Aldric 104 panel') == 1 and SQ.sheets[9001].points == 9 and SQ.sheets[9001].items[3].count == 2, 'spent'); assert(SQ.note.text:find('str is now 2', 1, true), SQ.note.text)
    for _ = 1, 5 do key(0xD0) end; assert(SQ.open.item == 9); key(0x1C); key(0x1C); wait(1); assert(sent('!recruit merit ') == 1 and SQ.note.text:find('costs 15', 1, true), 'too dear: ' .. SQ.note.text)
    SQ.open.item = 6; key(0x1C); key(0x1C); wait(1); assert(sent('!recruit merit ') == 1 and SQ.note.text == 'At its maximum.', 'full')
    -- the other views: nothing asked before one is up; stats, gear and the list for a slot
    local V = require('mist.squadview')
    assert(not next(V.sheets), 'no long sheet for merits'); SQ.open.item = 2; key(0xCD); assert(SQ.open.view == 2); wait(2)
    local sh = V.sheets[1]; assert(sh and sh.live and sh.vital.HP[2] == 1310 and sh.stat[1][2] == 61 and sh.combat[3][1] == 'Defense' and #sh.jobs == 5 and #sh.spells == 27 and sh.spells[4][1] == 'Cure IV' and #sh.locked == 1, 'the sheet')
    key(0xCD); assert(SQ.open.view == 3); key(0xD0); assert(SQ.open.item == 3); for _ = 1, 4 do key(0xD0) end; assert(V.SLOTS[SQ.open.item - 2][3] == 'Head'); key(0xCD); assert(V.SLOTS[SQ.open.item - 2][3] == 'Left ear'); key(0xCB)
    vana.gamedata.items[31000] = { name = 'Squad Helm', level = 20, slots = 16, jobs = 128, races = 510 }; vana.gamedata.items[31003] = { name = 'Mithran Helm', level = 20, slots = 16, jobs = 128, races = 128 }; vana.gamedata.items[31001] = { name = 'Mage Hat', level = 20, slots = 16, jobs = 8, races = 510 }; vana.gamedata.items[31002] = { name = 'Late Helm', level = 75, slots = 16, jobs = 128, races = 510 }
    local con = vana.game.container; vana.game.container = function(b) if b == 0 then return { capacity = 6, [5] = { id = 31003, flags = 0 }, [1] = { id = 31000, flags = 0 }, [2] = { id = 31001, flags = 0 }, [3] = { id = 31002, flags = 0 }, [4] = { id = 12402, flags = 0 } } end return con(b) end
    F.lost = true; key(0x1C); wait(1); assert(SQ.open.pick and not V.rows(SQ.mates[1], 4), 'a list with a line lost waits'); F.lost = nil; wait(8); local rows = V.rows(SQ.mates[1], 4)
    assert(#rows == 6 and rows[1].id == -1 and rows[2].id == 0 and rows[3].id == 12401 and rows[6].id == 31000 and rows[6].give, 'the list, and only what fits from the bags')
    key(0xD0); key(0xD0); key(0x1C); wait(1); assert(sent('!squad equip 1 12401 head') == 1 and not SQ.open.pick); local it, waits = V.worn(SQ.mates[1], 4); assert(it.id == 12401 and waits and V.pending(SQ.mates[1]), 'waits for the next call')
    SQ.open.item = 1; key(0x1C); wait(3); assert(sent('!squad reapply 1') == 1 and sent('!squad dismiss 1') == 0 and not V.pending(SQ.mates[1])); wait(8); it, waits = V.worn(SQ.mates[1], 4); assert(it.id == 12401 and not waits, 'on')
    -- refused: nothing pretends to be on; giving asks twice; taking off
    F.refuse = true; SQ.open.item = 7; key(0x1C); wait(1); SQ.open.pick.row = 5; key(0x1C); wait(1); assert(V.worn(SQ.mates[1], 4).id == 12401 and SQ.note.text:find('cannot be worn', 1, true), SQ.note.text); F.refuse = nil
    key(0x1C); wait(1); SQ.open.pick.row = 6; key(0x1C); wait(1); assert(sent('!squad give') == 0 and SQ.note.text:find('for good', 1, true)); key(0x1C); wait(2); assert(sent('!squad give 31000') == 1 and sent('!squad equip 1 31000 head') == 1, 'given, then worn')
    key(0x1C); wait(1); key(0xD0); key(0x1C); wait(1); assert(sent('!squad unequip 1 head') == 1 and V.worn(SQ.mates[1], 4) == nil, 'taken off')
    F.cut = true; key(0x1C); wait(1); assert(#V.rows(SQ.mates[1], 4) == 152, 'a cut list offers nothing from the bags'); assert(key(0x01) and not SQ.open.pick and SQ.open.pane, 'back to the gear'); F.cut = nil; vana.game.container = con
    SQ.open.item = 2; key(0xCD); assert(SQ.open.view == 4); key(0xD0); for _ = 1, 40 do key(0xD0) end; assert(SQ.open.scroll > 0 and SQ.open.scroll < 20, 'stops at the end')
    -- the padlocks: shown from the server's mask, locked and freed from here; a freed slot asks for a new call
    SQ.view(3); SQ.open.item = 1; if V.pending(SQ.mates[1]) then key(0x1C); wait(3) end; assert(not V.locked(SQ.mates[1], 4) and not SQ.pending(SQ.mates[1])); SQ.open.item = 7; key(0x1C); wait(1); key(0x1C); wait(1); assert(sent('!squad gearlock 1 head on') == 1 and V.locked(SQ.mates[1], 4) and not V.locked(SQ.mates[1], 5) and not V.pending(SQ.mates[1]), 'locked')
    V.sheets[1].lock = 0; V.sheets[1].at = -99; wait(10); assert(V.locked(SQ.mates[1], 4), 'as the server has it'); V.lock(SQ.mates[1], 5); wait(1); assert(sent('!squad gearlock 1 head off') == 1 and not V.locked(SQ.mates[1], 4) and V.pending(SQ.mates[1]) and SQ.note.text:find('unlocked', 1, true), 'freed')
    SQ.open.item = 1; key(0x1C); wait(2); assert(sent('!squad reapply 1') >= 2 and not V.pending(SQ.mates[1]))
    -- gambits: the sets of its job, a set in words, another one chosen, then put on
    local R = require('mist.squadrules'); assert(sent('!gsq') == 0, 'no gambits asked for before the view'); SQ.view(5); wait(3); assert(R.count(SQ.mates[1]) == 8 and R.mates[1].chosen == 107 and not SQ.pending(SQ.mates[1]), 'the sets')
    F.lost = true; key(0xD0); key(0xD0); key(0xD0); assert(SQ.open.item == 5); key(0x1C); wait(3); assert(SQ.open.pick.set.num == 207 and not R.rules[207], 'a set with a line lost waits'); F.lost = nil; wait(8); local r = R.rules[207]; assert(r and #r == 12)
    assert(r[1].act == 'Provoke' and r[1].who == 'the enemy' and r[1].when == 'Doesn\'t have the enemy\'s attention', r[1].when); assert(r[2].when == 'Doesn\'t have the enemy\'s attention and own MP at least 20%', r[2].when); assert(r[3].act == 'Best Cure' and r[3].when == 'HP below 50%')
    assert(not r[5].on and r[5].who == 'a melee fighter (not tanks)' and r[6].act == 'Cure ailments: Sleep, Silence, Paralysis', r[6].act); assert(r[7].when == 'HP below 40% or at least 3 enemies above 30% HP, from level 30', r[7].when); assert(r[8].when == 'Provoke is on cooldown' and r[9].act == 'Best weapon skill' and r[10].odd and r[11].when == 'The enemy is Goblin Thug', r[11].when)
    for _ = 1, 40 do key(0xD0) end; assert(SQ.open.pick.scroll > 0 and SQ.open.pick.scroll < 12); key(0x1C); wait(4); assert(sent('!squad ruleset 1 207') == 1 and not SQ.open.pick and R.mates[1].state == 'pending' and SQ.pending(SQ.mates[1]), 'chosen, not on yet'); local again = sent('!squad reapply 1')
    SQ.open.item = 1; key(0x1C); wait(1); assert(sent('!squad reapply 1') == again + 1 and not SQ.pending(SQ.mates[1])); wait(9); assert(R.mates[1].state == 'set' and R.mates[1].live == 207, 'running')
    SQ.open.item = 3; key(0x1C); wait(1); key(0x1C); wait(4); assert(sent('!squad ruleset 1 off') == 1 and R.mates[1].chosen == 0); SQ.open.item = 1; key(0x1C); wait(9)
    -- a set changed in the other add-on is read again; what it lacks is said
    F.dull, F.rev = true, 2; wait(62); SQ.open.item = 5; key(0x1C); wait(9); assert(#R.rules[207] == 1 and #R.warnings('PLD', R.rules[207]) == 2 and #R.warnings('WHM', R.rules[207]) == 1 and #R.warnings('BLM', R.rules[207]) == 0, 'warnings'); assert(#R.warnings('PLD', r) == 0, 'none for a set it can\'t fully read')
    key(0x01); F.dull = nil
    do -- making and changing sets
        local E = require('mist.squadedit')
        local function row() local p = E.stack[#E.stack]; return p.rows()[p.row] end
        local function to(t) for _ = 1, 140 do if row().t:find(t, 1, true) then return end key(0xD0) end error('no row ' .. t .. ' in ' .. E.stack[#E.stack].title) end
        local function pick(t) to(t); key(0x1C); wait(0.5) end
        local function kinds(v) local p = E.stack[#E.stack]; for i, r in ipairs(p.rows()) do if r.t == v then p.row = i; return end end error('no ' .. v .. ' in ' .. p.title) end
        F.book = { '1,TARGET,NOT_HAS_TOP_ENMITY,,,,j,PROVOKE,', 'HELD', '1,PARTY_LOWEST_HPP,HPP_LT,50,,,f,CURE,,,r3', '1,MELEE-TANK,NOT_STATUS,PROTECT,OUT_OF_COMBAT,,f,PROTECT,30,,,NOT_STATUS,SHELL,,,wo' }; F.rev = 5; wait(62)
        -- a hand-written set: only a copy, without what the server never uses
        SQ.open.item = 4; key(0x1C); wait(9); assert(SQ.open.pick.set.num == 107 and not SQ.open.pick.set.own and #R.rules[107] == 4 and R.rules[107][2].held and R.rules[107][2].act == 'Sleepga', 'held'); UI.typed = nil
        key(0xCD); key(0x1C); wait(4); assert(SQ.open.pick.edit and E.draft.num == 0 and #E.draft.rules == 3 and E.draft.name == 'PLD Tank - Leveling 2', E.draft and E.draft.name); assert(E.cats[1] and E.dirty())
        -- a value turned, a rule moved, switched, one added and one removed
        E.stack[1].row = 4; key(0x1C); assert(E.stack[2].title == 'Rule' or E.stack[2].title == 'Rule 2 of 3'); frame(); kinds('When'); key(0x1C); kinds('Value'); key(0xCD); key(0xCD); assert(E.draft.rules[2].conds[1].arg == '60'); key(0x01); assert(#E.stack == 2)
        pick('Add a condition'); pick('Buffs and ailments'); pick('Has no ...'); pick('Regen'); assert(#E.stack == 2 and E.write(E.draft.rules[2]) == '1,PARTY_LOWEST_HPP,HPP_LT,60,NOT_STATUS,REGEN,f,CURE,', E.write(E.draft.rules[2]))
        kinds('Place in the list'); key(0xCB); assert(E.draft.rules[1].name == 'CURE'); kinds('Switched'); key(0xCD); assert(not E.draft.rules[1].on); kinds('Out of combat too'); key(0xCD); assert(E.write(E.draft.rules[1]) == '0,PARTY_LOWEST_HPP,HPP_LT,60,NOT_STATUS,REGEN,f,CURE,,,,,,,,o'); key(0x01)
        pick('Add a rule'); pick('Best spell of a kind'); pick('Flash'); assert(#E.draft.rules == 4 and #E.stack == 2 and E.write(E.draft.rules[4]) == '1,TARGET,NOT_HAS_TOP_ENMITY,,,,f,FLASH,', E.write(E.draft.rules[4])); key(0x01)
        pick('Add a rule'); pick('Weapon skill'); pick('Savage Blade'); assert(E.write(E.draft.rules[5]) == '1,SELF,TP_GTE,1000,,,w,SAVAGE_BLADE,'); pick('Remove this rule'); assert(#E.draft.rules == 5); key(0x1C); wait(0.5); assert(#E.draft.rules == 4 and #E.stack == 1)
        -- the name is typed; what it can't hold is left out
        E.stack[1].row = 2; UI.typed = 'My tank; set!'; key(0x1C); frame(); assert(E.draft.name == 'My tank set' and not E.type, E.draft.name); wait(1)
        -- saved in parts, a lost one sent again, the answer read back
        E.stack[1].row = 1; F.lose = { [2] = true }; local n = sent('!gsq x'); key(0x1C); wait(4); assert(E.saving and not F.made[1], 'waits for the lost part'); wait(12); assert(F.made[1] and #F.made[1].rules == 4 and F.made[1].name == 'My tank set' and sent('!gsq x') == n + 4, sent('!gsq x') - n)
        assert(not E.saving and not E.draft and SQ.open.pick.set.num == 1 and SQ.open.pick.set.own); assert(SQ.note.text:find('checked', 1, true), SQ.note.text); assert(not F.made[107], 'the first one is as it was')
        key(0x1C); wait(4); assert(sent('!squad ruleset 1 1') >= 1 and not SQ.open.pick)
        -- the server's own set changed meanwhile: nothing is lost here
        local function open(num) for i, r in ipairs(R.rows(SQ.mates[1])) do if r.num == num then SQ.open.item = 2 + i end end; key(0x1C); wait(9); assert(SQ.open.pick.set.num == num) end
        wait(62); open(1); if #R.rules[1] ~= 4 then error('four') end; key(0x1C); wait(4); assert(SQ.open.pick.edit and E.draft.num == 1 and not E.dirty(), 'your own, in use: straight to the editor'); E.stack[1].row = 3; key(0x1C); frame(); kinds('Wait between uses'); key(0xCD); key(0x01); assert(E.dirty())
        F.made[1].rev = 'zz'; E.stack[1].row = 1; key(0x1C); wait(3); assert(SQ.note.text:find('somewhere else', 1, true) and E.draft and E.dirty() and not E.saving, SQ.note.text); F.made[1].rev = E.draft.rev
        -- left with changes: kept, and picked up again
        key(0x01); assert(not SQ.open.pick and E.draft); local rows = R.rows(SQ.mates[1]); assert(rows[#rows - 2].name == 'Keep editing: My tank set'); SQ.open.item = #rows; key(0x1C); wait(1); assert(SQ.open.pick.edit and E.draft.rules[1].retry == '5')
        -- no answer at all: the changes stay; the same save again isn't a second one
        F.mute = true; E.stack[1].row = 1; key(0x1C); wait(60); assert(not E.saving and E.draft and E.dirty() and SQ.note.text:find('didn\'t answer', 1, true), SQ.note.text); F.mute = nil; E.draft.rev = F.made[1].rev; key(0x1C); wait(4); assert(not E.draft and F.made[1].rules[1]:find(',5,', 1, true) and not F.made[2])
        -- share codes, there and back
        if os.getenv('XIFOREVER') then
            local clip; E.coder_path = os.getenv('XIFOREVER') .. '/Ashita/addons/Gambits/share_code.lua'; vana.system = vana.system or {}; vana.system.set_clipboard = function(t) clip = t; return true end; vana.system.clipboard = function() return clip end
            key(0x1C); wait(4); if not SQ.open.pick.edit then key(0xCD); key(0x1C); wait(3) end; pick('Copy a share code'); assert(clip and clip:find('^GS'), SQ.note.text); key(0x01); wait(1); assert(not E.draft); rows = R.rows(SQ.mates[1]); SQ.open.item = 2 + #rows; key(0x1C); wait(1)
            assert(E.draft and E.draft.num == 0 and #E.draft.rules == 4 and E.draft.name == 'My tank set 2', SQ.note.text); for i, x in ipairs(E.draft.rules) do assert(E.write(x) == F.made[1].rules[i], E.write(x)) end; clip = clip:sub(1, -4) .. 'zzz'
            pick('Close without saving'); assert(E.draft); key(0x1C); wait(1); assert(not E.draft); SQ.open.item = 2 + #rows; key(0x1C); wait(1); assert(not E.draft and SQ.note.text:find('can\'t be used', 1, true), SQ.note.text)
        end
        -- a new one from nothing, never saved empty; deleting asks twice
        rows = R.rows(SQ.mates[1]); SQ.open.item = 1 + #rows; key(0x1C); wait(1); assert(E.draft.num == 0 and #E.draft.rules == 0); pick('Save as a new set'); assert(SQ.note.text:find('at least one', 1, true) and not E.saving); pick('Close without saving'); if E.draft then key(0x1C) end; wait(1); assert(not E.draft)
        open(1); key(0x1C); wait(3); if not SQ.open.pick.edit then key(0xCD); key(0x1C); wait(3) end; pick('Delete this set'); assert(F.made[1]); key(0x1C); wait(4); assert(not F.made[1] and not E.draft and not SQ.open.pick and SQ.note.text:find('deleted', 1, true))
        -- a list that came damaged isn't used
        E.cats = {}; F.badcat = true; open(207); key(0xCD); key(0x1C); wait(6); assert(not E.cats[1] and E.draft); frame(); key(0x01); F.badcat = nil; E.forget(); SQ.open.pick = nil; F.book, F.rev = nil, 2; F.set[1] = 0; F.runs[1] = 0
    end
    R.forget(); F.nogsq = true; wait(60); assert(R.tries >= 3); local asked = sent('!gsq'); wait(30); assert(sent('!gsq') == asked, 'a server without gambits is left alone'); F.nogsq = nil; SQ.view(1); SQ.open.item = 3
    F.leaked = F.leaked; assert(not F.leaked, F.leaked)
    do -- everyone's gambits at once
        local W = require('mist.squadswap'); R.forget(); F.others = true; F.set, F.runs = { [1] = 107, [2] = 903 }, { [1] = 107, [2] = 903 }
        assert(W.purpose('PLD Tank - Leveling') == 'Leveling' and W.purpose('PLD Tank - Leveling 2') == 'Leveling' and W.purpose('BRD Songs and Sleep - Dynamis') == 'Dynamis' and not W.purpose('My tank'))
        key(0x01); if not SQ.open then cmd({ command = '/mist squad' }); wait(2) end; if SQ.open.pane then key(0x01) end
        F.out = { [1] = true, [2] = true, [5] = true }; SQ.ask_panel(); wait(3); SQ.open.row = 14; key(0x1C); assert(SQ.open.pane); wait(9)
        assert(W.ready()); local l = W.list(); local by = {}; for _, p in ipairs(l) do by[p.name] = p end
        assert(l[1].name == 'BCNM' and by.BCNM.count == 2 and by.Leveling.count == 2 and by.Leveling.sets[2].num == 903 and not by.Leveling.sets[5] and by.Dynamis.count == 1, 'grouped')
        assert(by.BCNM.sets[1].num == 207 and by.BCNM.sets[2].num == 902)
        -- choosing what it is for fills it in and sends nothing; the button does
        local q, m1 = SQ.open, SQ.mates[1]; local function acts() return sent('!squad ruleset') + sent('!squad reapply') end; local n, all = #l, acts()
        assert(q.item == 1 and W.changes(q) == 0 and W.fits(q, by.Leveling) and not W.fits(q, by.BCNM)); key(0x1C); wait(0.2); assert(W.changes(q) == 2 and W.fits(q, by.BCNM) and acts() == all, 'only a plan')
        local a, b = sent('!squad ruleset'), sent('!squad reapply'); key(0xC8); assert(q.item == n + 4, 'up from the top: the button'); key(0x1C); wait(8)
        assert(sent('!squad ruleset 1 207') >= 1 and sent('!squad ruleset 2 902') == 1 and sent('!squad ruleset') == a + 2 and sent('!squad reapply') == b + 2 and sent('!squad ruleset 5') == 0, 'both changed, the other left alone')
        local at; for i, x in ipairs(F.sent) do if x == '!squad ruleset 2 902' then at = i elseif x == '!squad reapply 2' then assert(at and at < i, 'chosen before it is called again') end end; assert(F.runs[1] == 207 and F.runs[2] == 902)
        wait(16); assert(R.mates[1].state == 'set' and W.changes(q) == 0); key(0x1C); wait(3); assert(sent('!squad ruleset') == a + 2 and SQ.note.text:find('Nothing to change', 1, true), SQ.note.text)
        -- one of them: a list with every saved set of the job, on the one it has
        q.item = n + 1; key(0x1C); wait(0.2); assert(q.list == 1 and W.inner(q) and R.sets.PLD[q.lrow].num == 207 and #R.sets.PLD >= 5); local row = q.lrow
        key(0x01); wait(0.2); assert(SQ.open and SQ.open.pane and not q.list and W.changes(q) == 0, 'Cancel only closes the list'); key(0x1C); wait(0.2); key(0xD0); wait(0.2); assert(q.lrow == row % #R.sets.PLD + 1); local want = R.sets.PLD[q.lrow].num
        a, all = sent('!squad ruleset'), acts(); key(0x1C); wait(0.2); assert(not q.list and W.changes(q) == 1 and W.gets(q, m1).num == want and acts() == all, 'chosen, not sent')
        q.item = n + 4; key(0x1C); wait(8); assert(sent('!squad ruleset') == a + 1 and F.runs[1] == want and F.runs[2] == 902); wait(16)
        -- a job without sets says so, and the list can't choose anything
        q.item = n + 3; key(0x1C); wait(0.2); assert(q.list == 5); key(0xD0); key(0x1C); wait(0.2); assert(q.list == 5); key(0xCB); wait(0.2); assert(not q.list and q.pane)
        -- left and right through the purposes; down goes on to the mates, round to the top at the end
        q.item = 1; key(0xCD); assert(q.item == 2); key(0xCB); assert(q.item == 1); for _ = 1, 20 do key(0xD0); if q.item == n + 4 then break end end; assert(q.item == n + 4); key(0xD0); assert(q.item == 1)
        -- the mouse: every place that can be pressed. Purposes, a mate, a set in its list, Back, the button
        local function at(px, py) UI.over, UI.click = 'Mistglass squad page', { px, py }; frame(); UI.over, UI.click = nil, nil; wait(0.3) end
        local K0 = math.max(0.72, math.min(1.15, store.data.scale * 1.2)); K0 = math.min(K0, 1920 / 1420, 1080 / 960); local X0, Y0 = (1920 - 1340 * K0) / 2 + 642 * K0, (1080 - 800 * K0) / 2 + 6 * K0 + 34 * K0
        local function pt(dx, dy) at(X0 + dx * K0, Y0 + dy * K0) end
        for i = 1, math.min(#W.list(), W.SHOWN * W.COLS) do q.plan, q.ptop = nil, 0; pt(60 + ((i - 1) % 3) * 222, 98 + 32 + math.floor((i - 1) / 3) * 42 + 15); assert(q.item == i and W.fits(q, W.list()[i]), 'click ' .. i) end
        q.plan = nil; frame(); local low = (W.low - Y0) / K0; pt(60, low + 32 + 20); assert(q.list == 1, 'the row'); pt(600, 15); assert(not q.list, 'Back'); pt(590, low + 32 + 25); assert(q.list == 1, 'Choose set')
        local other = R.sets.PLD[1].num == F.runs[1] and 2 or 1; pt(60, 104 + (other - 1) * 48 + 15); assert(not q.list and W.gets(q, m1).num == R.sets.PLD[other].num and W.changes(q) == 1, 'a set')
        pt(60, low + 32 + 58 + 20); assert(q.list == 2 and W.changes(q) == 1); key(0xCB); a = sent('!squad ruleset'); pt(520, low + 32 + 3 * 58 + 8 + 20); wait(8); assert(sent('!squad ruleset') == a + 1 and F.runs[1] == R.sets.PLD[other].num, 'the button'); wait(16)
        -- more sets than fit: the wheel and the keys both reach the last one
        local keep = R.sets.PLD; local many = { at = os.clock() }; for i = 1, 20 do many[i] = { num = 3000 + i, job = 'PLD', count = 3, name = ('PLD Try %02d - Thing %d'):format(i, i % 11) .. (i % 11 == 0 and '' or 'x') } end; R.sets.PLD = many
        q.item = 1; frame(); W.list(); q.list, q.lrow, q.ltop = 1, 1, 1; for _ = 1, 30 do W.wheel(q, 1, true); frame() end; assert(q.ltop == 9 and q.lrow >= 9); key(0xD0); for _ = 1, 25 do key(0xD0) end; assert(q.lrow >= q.ltop and q.lrow <= q.ltop + W.SETS - 1); q.list = nil
        for _ = 1, 9 do W.wheel(q, 1, false); frame() end; assert(q.ptop == math.ceil(#W.list() / 3) - 3 and q.ptop > 0, 'the purposes scroll'); for i = 1, #W.list() do q.item, q.moved = i, os.clock(); frame(); skipped = skipped + 0.01; assert(math.ceil(i / 3) > q.ptop and math.ceil(i / 3) <= q.ptop + 3, 'in sight') end
        R.sets.PLD = keep; q.item, q.plan = 1, nil; frame()
        -- a job without a set for the purpose: said; offered only by a server that can change jobs, asked once
        assert(sent('!rebuild page') == 1 and not W.squads and #W.misfits(q) == 0 or q.purpose)
        local function pickp(name) for i, p in ipairs(W.list()) do if p.name == name then q.item = i; key(0x1C); wait(3) end end end
        pickp('BCNM'); assert(q.purpose == 'BCNM' and #W.misfits(q) == 1 and W.misfits(q)[1].slot == 5 and not W.can_fit(q) and sent('!rebuild page') == 1, 'no answer: no button')
        F.squads = { 'one|BCNM|BCNM melee|1:PLD,2:WHM,5:SAM', 'two|Leveling|Leveling party|1:PLD', 'three|bcnm|BCNM magic|1:BLM,2:WHM,5:PLD' }
        F.lostsquad = true; W.forget(); pickp('BCNM'); assert(sent('!rebuild page') == 2 and not W.squads, 'an answer with a line lost'); F.lostsquad = nil; W.forget(); pickp('BCNM')
        assert(W.squads and #W.squads == 3 and #W.squads_for(q) == 2 and W.can_fit(q)); pickp('Leveling'); assert(W.can_fit(q) and #W.squads_for(q) == 1); pickp('BCNM')
        local J = #W.list() + 4; q.item = J; key(0x1C); wait(0.2); assert(q.jobs == 1 and W.inner(q)); key(0x01); wait(0.2); assert(not q.jobs and q.pane and SQ.open); key(0x1C); wait(0.2); key(0xD0); assert(q.jobs == 2); key(0xD0); assert(q.jobs == 3); key(0xD0); assert(q.jobs == 1)
        do local o = W.parties(q); assert(o[1].key == 'one' and o[2].key == 'three' and o[3].key == 'two', 'those for the purpose first'); local was = q.purpose; q.purpose = nil; assert(#W.parties(q) == 3 and W.parties(q)[2].key == 'two' and not W.can_fit(q), 'all of them without a purpose'); q.purpose = was end
        local d = sent('!rebuild do_'); key(0x1C); wait(1); assert(sent('!rebuild do_') == d and SQ.is_sure('jobs one'), 'asks twice'); key(0xD0); key(0x1C); wait(1); assert(sent('!rebuild do_') == d, 'another one: asks again'); wait(5)
        F.refuse_jobs = true; q.jobs = 1; key(0x1C); wait(0.3); key(0x1C); wait(2); assert(sent('!rebuild do_one') == 1 and q.jobs == 1 and SQ.note.text:find('Finish your fight', 1, true), SQ.note.text); F.refuse_jobs = nil
        -- the mouse: the button, the card, its own button twice, Back
        q.jobs = nil; frame(); low = (W.low - Y0) / K0; pt(100, low + 32 + 3 * 58 + 8 + 20); assert(q.jobs == 1, 'Change jobs to fit'); pt(600, 15); assert(not q.jobs, 'Back'); pt(100, low + 32 + 3 * 58 + 8 + 20); pt(60, 104 + 146 + 80); assert(q.jobs == 2 and not SQ.is_sure('jobs three')); wait(5)
        local jobs5 = F.mates[5][2]; pt(550, 104 + 25); assert(q.jobs == 1 and SQ.is_sure('jobs one')); pt(550, 104 + 25); wait(2); assert(sent('!rebuild do_one') == 2 and not q.jobs and not q.purpose and SQ.note.text:find('Jobs changed', 1, true), SQ.note.text)
        wait(20); assert(SQ.mates[5].job == 'SAM', 'the page shows the new job'); F.mates[5][2] = jobs5; F.squads = nil; SQ.ask_panel(); wait(20); assert(SQ.mates[5].job == jobs5); q.item, q.pane = 1, true; frame()
        wait(16); key(0xCB); assert(not SQ.open.pane); F.others = nil
    end
    -- everyone home: twice too
    key(0x01); if not SQ.open then cmd({ command = '/mist squad' }); wait(2) end; SQ.open.row, SQ.open.pane = 13, false; key(0x1C); wait(1); assert(sent('dismiss all') == 0); key(0x1C); wait(4); assert(sent('dismiss all') == 1 and not SQ.mates[1].out)
    -- the mouse: outside closes it
    UI.over, UI.click = 'Mistglass squad page', { 5, 5 }; frame(); UI.over, UI.click = nil, nil; assert(not SQ.open, 'a click outside'); local n = #F.sent; wait(20); assert(#F.sent == n, 'quiet once shut')
    -- another add-on's lines are read but left for it; plain chat is untouched
    for _, g in ipairs(got) do assert(not g:find('squad%a+:'), g) end; got = {}; local e = { mode = 1, message = 'squadpanel:camp|0|0|0|0' }; for _, f in ipairs(h.text_in) do f(e) end; assert(not e.blocked and #got == 0); e = { mode = 1, message = 'Tovan : my squad is great' }; for _, f in ipairs(h.text_in) do f(e) end; assert(not e.blocked and #got >= 1)
    -- an answer with a line lost is not believed; a broken map neither
    assert(SQ.rebuild({ 'a', 'b', 'c' }, '1-2,+1', { 'x' })[3] == 'x' and SQ.rebuild({ 'a' }, '1-2', {}) == nil and SQ.rebuild({ 'a' }, '+1', {}) == nil and SQ.rebuild({ 'a' }, '1', { 'x' }) == nil)
    local before = #SQ.mates; hear(1, 'squadpanel:full|9|5'); hear(1, 'squadpanel:1|Aldric|PLD|70|-|0|auto|balanced|1|15'); hear(1, 'squadpanel:end'); assert(#SQ.mates == before, 'half an answer')
    cmd({ command = '/mist squad' }); wait(1); local raw = ffi_keys(); raw[0x01] = 0x80; for _, f in ipairs(h.key_data) do f({ key = 0x01, down = true }) end; assert(not SQ.open)
    for _, f in ipairs(h.key_state) do f({ data_raw = raw }) end; assert(raw[0x01] == 0, 'the Escape that shut it never reaches the game'); for _, f in ipairs(h.key_data) do f({ key = 0x01, down = false }) end
    raw[0x01] = 0x80; for _, f in ipairs(h.key_state) do f({ data_raw = raw }) end; assert(raw[0x01] == 0x80, 'the next one does')
    -- one page at a time; a server that never answers
    cmd({ command = '/mist squad' }); hear(1, '[MG:P]OPEN'); SQ.close(); require('mist.prestige').close()
    SQ.forget(); F.run = function() end; vana.chat.run = function() end; cmd({ command = '/mist squad' }); wait(14); key(0x1C); assert(SQ.open and not SQ.answered); key(0x01); assert(not SQ.open, 'Escape closes it')
    T.add, vana.chat.run, vana.packets.inject, vana.gameui.add = add, ran0, inj0, add0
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
do  -- monster info, damage and enmity
    local F, M, H, A, d = require('mist.foe'), require('mist.meter'), require('mist.hate'), require('mist.action'), store.data
    local Y = require('mist.layout')
    local function after(s) skipped = skipped + s; frame() end
    WIN, TYPED = {}, nil; M.reset(); after(1)
    -- the packet reader: everything in its place, and a cut one is nothing
    local got; A.hear(function (a) got = a end); HIT(101, 1, { { MOB, { 100, 1, 12, 163 }, { 0, 15 } }, { MOB + 1, { 131071, 67, nil, nil, 9, 44 } } }, 7)
    assert(got.actor == 101 and got.kind == 1 and got.id == 7 and #got.targets == 2 and got.targets[1][1].n == 100 and got.targets[1][1].extra.n == 12 and got.targets[1][2].msg == 15 and got.targets[2].id == MOB + 1 and got.targets[2][1].n == 131071 and got.targets[2][1].back.n == 9)
    assert(A.read('short') == nil)
    -- damage: 112 + 131071 from that; the spikes hurt us, not them
    local l, total = M.list(); assert(#l == 1 and total == 131183 and l[1].name == 'Adventurer' and l[1].hits == 2 and l[1].misses == 1 and l[1].crits == 1)
    M.reset(); HIT(101, 1, { { MOB, { 100, 1 } } }); after(10); HIT(102, 3, { { MOB, { 500, 185, 250, 293 } } }, 168); local t2, _; l, total, t2 = M.list()
    assert(#l == 2 and l[1].id == 102 and l[1].dmg == 750 and total == 850 and math.abs(t2 - 10) < 0.2 and math.abs(l[1].dps - 75) < 2, 'the skillchain is whoever closed it')
    HIT(900, 1, { { MOB, { 999, 1 } } }); HIT(101, 4, { { 103, { 400, 7 } } }); HIT(103, 4, { { MOB, { 50, 236 } } }); HIT(MOB, 1, { { 102, { 60, 1 } } }); l, total = M.list(); assert(total == 850, 'strangers, cures, effects and their hits on us do not count')
    HIT(MOB, 1, { { 101, { 0, 1, nil, nil, 40, 33 } } }); l, total = M.list(); assert(total == 890, 'a counter does')
    -- a pet's goes to its owner
    local ge = vana.game.entity; vana.game.entity = function (i) if i == 0x402 then return { x = 1, y = 1, pet_index = 0x710 } elseif i == 0x710 then return { id = 0x1000000 + 0x710, name = 'Carbuncle' } end return ge(i) end; after(1)
    HIT(0x1000000 + 0x710, 13, { { MOB, { 60, 317 } } }, 598); l, total = M.list(); assert(total == 950 and l[1].dmg == 810 and #l == 2); HIT(MOB, 1, { { 0x1000000 + 0x710, { 60, 1 } } }); assert(select(2, M.list()) == 950)
    HIT(101, 4, { { 0x1000000 + 0x710, { 70, 2 } } }); assert(select(2, M.list()) == 950, 'hitting our own pet is not damage'); vana.game.entity = ge; after(1)
    -- the next fight starts over, or not
    after(20); HIT(101, 1, { { MOB, { 30, 1 } } }); assert(select(2, M.list()) == 30); d.meter.each = false; after(20); HIT(101, 1, { { MOB, { 30, 1 } } }); l, total, t2 = M.list(); assert(total == 60 and t2 < 2, 'the walk between is not fighting'); d.meter.each = true
    after(1); assert(#M.rows == 1); after(31); assert(#M.rows == 0, 'hidden a while after'); d.meter.stay = 0; after(1); assert(#M.rows == 1); d.meter.stay = 30
    assert(cmd({ command = '/mist dps reset' }) and #(M.list()) == 0 and d.meter.on); assert(cmd({ command = '/mist dps' }) and not d.meter.on); cmd({ command = '/mist damage' }); assert(d.meter.on)
    assert(M.short(950) == '950' and M.short(12345) == '12,345' and M.short(1234567) == '1.23m')
    -- enmity: nothing is ever said to a server that hasn't spoken
    local n0 = #RAN; H.known, H.on, d.enmity.seen = nil, nil, false; after(10); assert(#RAN == n0, 'silent')
    local e = { mode = 1, message = '[MG:E]hello' }; for _, f in ipairs(h.text_in) do f(e) end; assert(e.blocked and d.enmity.seen); after(0.2); assert(RAN[#RAN] == '/say !mghate on', tostring(RAN[#RAN]))
    hear(1, '[MG:E]ok'); n0 = #RAN; after(20); assert(#RAN == n0, 'asked once')
    after(0.1); hear(1, '[MG:E]' .. MOB .. '|36|102|101:800,102:1000,777:50'); after(0.1)
    assert(#H.rows == 3 and H.rows[1].name == 'Aldric' and H.rows[2].n == 800 and H.rows[3].name == 'Someone else' and H.level(MOB, 20) == 36)
    after(6); assert(#H.rows == 0, 'old numbers go'); HIT(MOB, 1, { { 103, { 60, 1 } } }); after(0.1); assert(#H.rows == 1 and H.rows[1].name == 'Mirelle', 'without numbers: who it went for')
    e = { mode = 1, message = 'Tovan : [MG:E]hello' }; for _, f in ipairs(h.text_in) do f(e) end; assert(not e.blocked, 'said by a person')
    d.hate.on, d.foe.on = false, false; after(0.2); assert(RAN[#RAN] == '/say !mghate off'); hear(1, '[MG:E]off'); d.hate.on, d.foe.on = true, true; after(7); assert(RAN[#RAN] == '/say !mghate on'); H.on, H.known, d.enmity.seen = nil, nil, false
    do  -- the Dynamis timer: silent until the server speaks, then counted down and checked off
        local Y2, me1 = require('mist.dyna'), party.members[1]; local z0 = me1.zone; me1.zone = 187; local function asked() local n = 0; for _, r in ipairs(RAN) do if r:find('mgdyna') then n = n + 1 end end return n end; local n1 = asked(); after(20); assert(asked() == n1, 'silent')
        local v = { mode = 1, message = '[MG:D]hello' }; for _, f in ipairs(h.text_in) do f(v) end; assert(v.blocked and d.dynamis.seen); after(0.2); assert(RAN[#RAN] == '/say !mgdyna on', tostring(RAN[#RAN]))
        hear(1, '[MG:D]run|187|3600|2'); n1 = asked(); hear(1, '[MG:D]ext|187|9|30|0|94.9|-147.8|Tzee Xicu Idol'); hear(1, '[MG:D]ext|187|5|20|1|-3|4|Avatar Icon'); after(10)
        assert(asked() == n1 and #Y2.rows == 2 and Y2.rows[1].id == 5 and Y2.rows[1].done and Y2.more == 30 and not Y2.plus and Y2.rows[2].y == -147.8); assert(math.abs(Y2.ends - os.clock() - 3590) < 2, 'counts down')
        hear(1, '[MG:D]run|187|5390|2'); hear(1, '[MG:D]ext|187|9|30|1|94.9|-147.8|Tzee Xicu Idol'); after(0.1); assert(Y2.plus.min == 30 and Y2.more == 0 and Y2.ends - os.clock() > 5300)
        d.dyna.done = false; after(0.1); assert(#Y2.rows == 0); d.dyna.done = true
        assert(Y2.clock(3725) == '1:02:05' and Y2.clock(-4) == '0:00:00')
        v = { mode = 1, message = 'Tovan : [MG:D]hello' }; for _, f in ipairs(h.text_in) do f(v) end; assert(not v.blocked, 'said by a person')
        cmd({ command = '/mist dynamis' }); assert(not d.dyna.on); after(0.2); assert(RAN[#RAN] == '/say !mgdyna off'); hear(1, '[MG:D]off'); cmd({ command = '/mist dynamis' }); after(0.2); assert(RAN[#RAN] == '/say !mgdyna on')
        n1 = asked(); after(7); after(7); after(7); after(7); assert(asked() == n1 + 2, 'gives up'); hear(1, '[MG:D]run|187|100|0'); after(0.1); assert(Y2.ends)
        me1.zone = 239; after(0.2); assert(not Y2.ends and #Y2.rows == 0, 'gone outside'); n1 = asked(); after(20); assert(asked() == n1); me1.zone = z0; Y2.known, d.dynamis.seen = nil, false; after(0.2)
    end
    -- monster info
    F.zone, F.data = MOBS.zone, MOBS.data; H.levels = {}; after(0.1); local r = F.shown
    assert(r.level == 'Lv 34-37' and r.traits == 'Attacks on sight, links' and #r.weak == 4 and r.weak[1].icon == 'thunder' and r.weak[2].word == 'Blunt' and #r.strong == 3 and r.strong[3].icon == 'water' and r.immune == 'Bind, Petrify', r.traits)
    local function le(v, n) local s = ''; for _ = 1, n do s = s .. string.char(v % 256); v = math.floor(v / 256) end return s end
    for _, f in ipairs(h.packet_in) do f({ id = 0x029, data = '\0\0\0\0' .. le(1, 4) .. le(MOB, 4) .. le(35, 4) .. le(65, 4) .. le(0x401, 2) .. le(20, 2) .. le(174, 2) .. '\0\0' }) end; after(0.1); assert(F.shown.level == 'Lv 35', 'from /check: ' .. F.shown.level)
    for _, f in ipairs(h.packet_in) do f({ id = 0x0F4, data = '\0\0\0\0' .. le(20, 2) .. string.char(37, 0) .. string.rep('\0', 20) }) end; after(0.1); assert(F.shown.level == 'Lv 37', 'from a wide scan')
    F.data = nil; after(0.1); assert(F.shown and not F.shown.traits); H.levels = {}; after(0.1); assert(not F.shown, 'nothing known, nothing shown'); Y.edit = true; after(0.1); assert(F.shown and #M.list() == 0); Y.edit = false
    -- the real data files, where the game is
    local kit = os.getenv('XIFOREVER')
    if kit then F.dirs = { kit .. '/Ashita/addons/mobdb/data/' }; local n = 0
        for z = 1, 298 do F.zone = nil; local m = F.find(z, nil, 'x'); for _, l in pairs({ F.data and F.data.Names, F.data and F.data.Indices }) do for _, m2 in pairs(l) do F.read(m2); n = n + 1 end end end
        assert(n > 10000, n); io.stderr:write('  monsters read: ' .. n .. '\n'); assert(F.find(107, 450).Name == 'Land Crab') end
    F.zone, F.data = MOBS.zone, { Indices = {}, Names = {} }
    -- an older layout: under the target, skillchains make room; one that was moved stays
    local s = Y.defaults(); s.version, s.scale, s.target.y, s.foe, s.chain.y = 5, 0.68, 130, nil, 200; Y.fill(s); assert(s.foe.y == 201 and s.chain.y == 295 and s.foe.on, s.foe.y .. ' ' .. s.chain.y)
    s = Y.defaults(); s.foe, s.chain.y = nil, 600; Y.fill(s); assert(s.chain.y == 600)
    M.reset(); H.after = {}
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
    do  -- a fresh start of the game gives another order each time; every song still comes once
        local time, seen, kinds, firsts = os.time, {}, 0, {}
        for day = 1, 12 do
            math.randomseed(0); os.time = function() return 1798000000 + day * 7 end
            local F = assert(loadfile(arg[1] .. '/mist/radio.lua'))(); F.mci, F.found, F.songs = RD.mci, true, {}
            for i = 1, 30 do F.songs['x' .. i] = { id = 'x' .. i, path = 'x' .. i, title = 'x', artist = '', album = '', of = 'A' } end
            local list, once = {}, {}; for _ = 1, 30 do F.go(o, 1); local id = F.song().id; assert(not once[id], 'every song once'); once[id] = true; list[#list + 1] = id end
            local key = table.concat(list, ' '); if not seen[key] then seen[key] = true; kinds = kinds + 1 end; firsts[list[1]] = true
        end
        os.time = time; local n = 0; for _ in pairs(firsts) do n = n + 1 end
        assert(kinds == 12 and n >= 6, 'the same order again: ' .. kinds .. ' orders, ' .. n .. ' first songs'); orders, mode = {}, 'stopped'
    end
    do  -- your own songs: loose ones, and a folder is an album of its own
        local fs0, own = vana.fs, RD.own()
        local FOLDERS = { [own] = { "Vana'pop", 'Empty' }, }
        local INSIDE = { [own] = { 'Loose one.mp3', 'notes.txt' }, [own .. "\\Vana'pop"] = { 'LINKSHELL - Two Hour.mp3', 'Home Point.MP3', 'cover.png' } }
        vana.fs = { exists = function() return false end, is_dir = function(p) return p == own or INSIDE[p] ~= nil or p == own .. '\\Empty' end, list = function(p, filter, which) assert(filter == ''); return (which == 'folders' and FOLDERS or INSIDE)[p] or {} end }
        RD.find(); vana.fs = fs0
        local by = {}; for _, x in ipairs(RD.albums) do by[x.id] = x end
        assert(by.mine.n == 1 and by["own/Vana'pop"].n == 2 and by["own/Vana'pop"].name == "Vana'pop" and not by['own/Empty'], 'a folder is an album, an empty one is not')
        local s = RD.songs["file/Vana'pop/LINKSHELL - Two Hour.mp3"]
        assert(s.title == 'Two Hour' and s.artist == 'LINKSHELL' and s.album == "Vana'pop" and s.path == own .. "\\Vana'pop\\LINKSHELL - Two Hour.mp3")
        s = RD.songs["file/Vana'pop/Home Point.MP3"]; assert(s.title == 'Home Point' and s.artist == '')
        RD.songs = { [s.id] = s }; RD.round, RD.at = {}, 0; RD.go(o, 1); assert(RD.song() == s and RD.state == 'playing', 'it is in the shuffle'); RD.stop()
        o["album_own/Vana'pop"] = false; RD.go(o, 1); assert(RD.state == 'stopped' and RD.note:find('ticked'), 'unticked: out of it'); o["album_own/Vana'pop"] = nil
        RD.round, RD.at, RD.note, orders, mode, V2 = {}, 0, nil, {}, 'stopped', {}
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
    do  -- a cutscene: it waits, and goes on after
        local SC = require('mist.scene'); local was, on = SC.playing, false; SC.playing = function() return on end
        cmd({ command = '/mist radio play' }); run(0.6); local s = RD.song().id
        on = true; run(0.3); assert(RD.state == 'paused' and V2[#V2] == 127, 'a cutscene: it waits, the game has its music'); run(40); assert(RD.state == 'paused')
        on = false; run(0.6); assert(RD.state == 'paused', 'not at once'); on = true; run(3); assert(RD.state == 'paused', 'the next part')
        local pt2 = vana.game.party; vana.game.party = function() return nil end; on = false; run(5); assert(RD.state == 'paused', 'a zone in between'); vana.game.party = pt2
        run(3); assert(RD.state == 'playing' and RD.song().id == s and V2[#V2] == 0, 'and on with the same song')
        on = true; run(0.3); cmd({ command = '/mist radio play' }); run(3); assert(RD.state == 'playing', 'asked for during one: it plays'); on = false; run(3); assert(RD.state == 'playing')
        on = true; run(0.3); cmd({ command = '/mist radio pause' }); on = false; run(3); assert(RD.state == 'paused', 'paused by hand: it stays so')
        on = true; run(1); on = false; run(3); assert(RD.state == 'paused', 'and a cutscene does not start it')
        cmd({ command = '/mist radio play' }); o.scenes = false; on = true; run(3); assert(RD.state == 'playing', 'turned off'); o.scenes = true; run(0.3); assert(RD.state == 'paused'); o.scenes = false; run(0.3); assert(RD.state == 'playing', 'turned off in one'); o.scenes = true
        on = false; run(3); SC.playing = was; RD.stop()
    end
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
    cmd({ command = '/mist gil' }); assert(not d.gil.on and not shot()['1,284,630'], 'gil off by itself'); cmd({ command = '/mist gil' }); assert(d.gil.on)
    o.on = false; assert(shot()['1,284,630'], 'gil without the portrait'); o.on = true
    -- settings from before 0.21: it starts where it was drawn under the portrait, whatever the place, size, skin and screen
    do local Y3 = require('mist.layout')
        for _, c in ipairs({ { 0, 0, 14, 12, 1, 1, 'glass' }, { 0, 0, 0, 0, 0.68, 1.2, 'wyrm' }, { 0, 0, 300, 200, 0.8, 1, 'sky' }, { 1, 1, -40, -60, 1, 0.75, 'glass' }, { 0.5, 0.5, 20, -100, 1, 0.9, 'startree' } }) do
            local a = { version = 5, scale = c[5], skin = c[7], vitals = { ax = c[1], ay = c[2], x = c[3], y = c[4], scale = c[6], on = true, gil = true } }; Y3.fill(a); assert(a.vitals.gil == nil and a.gil.on and a.gil.follow and a.gil.scale == c[6])
            -- the skin can change afterwards: it stays under the portrait
            for _, skin in ipairs({ c[7], 'wyrm', 'cathedral', 'glass', 'xiv' }) do require('mist.skins').use(skin); for _, scr in ipairs({ { 1920, 1080 }, { 2560, 1440 }, { 3440, 1440 } }) do
                local vx, vy, _, _, k = Y3.box(a, 'vitals', scr[1], scr[2]); local q = require('mist.fancy')[skin]; q = q and q.vitals
                if q then vx, vy = math.max(vx, q.over[1] * 600 * k + 2 * k), math.max(vy, q.over[2] * 600 / 2.4521 * k + 2 * k) end
                local gx, gy, gw, _, gk = Y3.box(a, 'gil', scr[1], scr[2])
                assert(math.abs(k - gk) < 1e-9 and math.abs(gx + gw - 8 * k - (vx + (600 * 0.965 - 14) * k)) < 0.01, 'gil across ' .. skin); assert(math.abs(gy + 4 * k - (vy + 600 / 2.4521 * 0.835 * k + k)) < 0.01, 'gil down ' .. skin)
            end end
            Y3.place(a, 'gil', 700, 500, 1920, 1080); assert(not a.gil.follow); local gx, gy = Y3.box(a, 'gil', 1920, 1080); assert(math.abs(gx - 700) < 1 and math.abs(gy - 500) < 1, 'moved by hand')
        end
        require('mist.skins').use('glass')
        local a = { version = 5, vitals = { gil = false } }; Y3.fill(a); assert(a.gil.on == false, 'off stays off'); a = { version = 5, vitals = { on = false } }; Y3.fill(a); assert(a.gil.on == false, 'no portrait, no gil before'); a.gil.x = 5; Y3.fill(a); assert(a.gil.x == 5 and a.gil.on == false, 'only once')
    end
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
    vana.ui.open_file = function() asked = asked + 1; return nil end; OPENPAGE('you', 'vitals'); PRESS('Use my own picture...', frame)
    assert(asked == 1 and o.picture == '', 'cancelled'); vana.ui.open_file = function() return src .. '/my face (1).png' end
    local s0 = saves; PRESS('Use my own picture...', frame); assert(o.picture == 'mine/my face _1_-2.png' and saves > s0, 'picked and kept')
    vana.ui.open_file = function() error('no window') end; PRESS('Use my own picture...', frame); assert(PF.note:find('folder instead')); CF.open[1] = false; frame()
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
do  -- a VanaCore that can't hide the game's windows: the player is told, and nothing breaks
    local T, real, add, got = require('mist.chat'), vana.gameui, T_add0 or require('mist.chat').add, {}
    T.add = function(m, s) got[#got + 1] = s; return add(m, s) end; vana.version = '0.8.0.1'
    local function try(g) got = {}; vana.gameui = g; local bad; for _, f in ipairs(h.load) do local ok, why = pcall(f); if not ok then bad = why end end for i = 1, 30 do skipped = skipped + 0.05; local ok, why = pcall(frame); if not ok then bad = why end end return bad, table.concat(got, ' / ') end
    local bad, said = try(nil); io.stderr:write('  no window hiding: ', tostring(bad), ' | said: ', said, '\n'); assert(not bad and said:find('0.8.0.1', 1, true) and said:find('Update VanaCore', 1, true))
    local old = setmetatable({ hide = function(w) if not w:find('_') then error('unknown element ' .. w) end return true end }, { __index = real })
    bad, said = try(old); io.stderr:write('  only some windows: ', tostring(bad), ' | said: ', said, '\n'); assert(not bad and said:find('Update VanaCore', 1, true))
    bad, said = try(real); assert(not bad and not said:find('Update VanaCore', 1, true), said); T.add = add; vana.gameui = real
end
do  -- going through your items: the list stays where it is, however long each description is, or with none
    local L, frame0, seen = require('mist.lib'), require('mist.lib').frame, {}
    local function info(h) local t = {}; for a, b in pairs(GAME.iteminfo) do t[a] = b end; t.h = h; return t end
    local function with(windows, small) WIN = windows; local ys; L.frame = function(dl, f, x, y, w, ph, ...) if f == 'glass/frame' then ys[#ys + 1] = { x = x, y = y, w = w, h = ph } end return frame0(dl, f, x, y, w, ph, ...) end
        for i = 1, 6 do ys = {}; skipped = skipped + 0.1; frame() end; L.frame = frame0; return ys end
    local d = store.data; local keep = { d.scale, d.menu.ax, d.menu.ay, d.menu.x, d.menu.y }
    for _, set in ipairs({ { 1, 0, 1, 76, -372 }, { 0.72, 0, 0.5, 20, 63 }, { 0.72, 0, 1, 76, -20 } }) do
        d.scale, d.menu.ax, d.menu.ay, d.menu.x, d.menu.y = unpack(set)
        for _, list in ipairs({ 'inventor', 'bank' }) do
            WIN = {}; for i = 1, 8 do skipped = skipped + 0.1; frame() end
            local first; local lw = GAME[list] or GAME.inventor; if not GAME[list] then local c = {}; for a, b in pairs(lw) do c[a] = b end; c.name = list; lw = c end
            for _, h in ipairs({ 56, 136, 72, 0, 104, 88, 136, 56 }) do
                local ys = with({ [list] = lw, iteminfo = h > 0 and info(h) or nil }); local top
                for _, f in ipairs(ys) do if math.abs(f.w - (182 * 2.3 + 40) * d.scale) < 3 and math.abs(f.h - (190 * 2.3 + 32) * d.scale) < 60 then top = f.y end; assert(f.y >= 0 and f.y + f.h <= 1080, ('off the screen: %s %d'):format(list, h)) end
                if not top then for _, f in ipairs(ys) do io.stderr:write(('   frame %.0f,%.0f %.1fx%.1f\n'):format(f.x, f.y, f.w, f.h)) end end
                assert(top, 'the list is drawn ' .. list .. h .. ' ' .. d.scale); first = first or top; assert(math.abs(first - top) < 0.01, ('%s jumped with a %d high description at %s: %s, %s'):format(list, h, set[1], first, top))
            end
        end
    end
    d.scale, d.menu.ax, d.menu.ay, d.menu.x, d.menu.y = unpack(keep); WIN = {}; for i = 1, 8 do skipped = skipped + 0.1; frame() end
end
do  -- DirectX 8 is told about, the others aren't; a VanaCore without the question is fine too
    local T, got = require('mist.chat'), {}; local add, g0 = T.add, vana.graphics; T.add = function(m, s) got[#got + 1] = s; return add(m, s) end
    for _, c in ipairs({ { { running = 'd3d8', active = false }, true }, { { running = 'd3d12', active = true }, false }, { { running = 'd3d11', active = true }, false }, { { running = 'd3d9', active = false }, false }, { nil, false } }) do
        got = {}; vana.graphics = c[1] and { info = function() return c[1] end } or nil; for _, f in ipairs(h.load) do f() end
        assert((table.concat(got, ' '):find('DirectX 8', 1, true) ~= nil) == c[2], tostring(c[1] and c[1].running)) end
    T.add, vana.graphics = add, g0
end
do  -- both map switches are on the Map page, and turn the right things
    local d = store.data; local r0, a0 = d.map.real, d.menu.atlas; d.map.real, d.menu.atlas = true, false; OPENPAGE('map')
    PRESS('map.ours', frame); assert(d.map.real == false and d.menu.atlas == false); PRESS('map.big', frame); assert(d.map.real == false and d.menu.atlas == true)
    PRESS('map.ours', frame); assert(d.map.real == true and d.menu.atlas == true); d.map.real, d.menu.atlas = r0, a0; require('mist.config').open[1] = false; frame()
end
do  -- skins: every picture there and the size of the glass one, the switch, the command, and words that can be read on paper
    local K, L, d = require('mist.skins'), require('mist.lib'), store.data
    local function size(p) local f = assert(raw_open(dir .. '/art/' .. p .. '.png', 'rb'), p); local s = f:read(24); f:close(); return s:sub(17, 24) end
    local PIECES = { 'cast', 'crest', 'divider', 'frame', 'frame_dark', 'gauge_frame', 'input', 'panel', 'plaque', 'ring', 'row_dark', 'row_me', 'row_pick', 'select', 'tab_off', 'tab_on', 'vitals', 'xp' }
    assert(d.skin == 'glass' and K.id == 'glass' and #K.order == 10)
    for i = 2, 5 do for _, n in ipairs(PIECES) do local a, b = size('skins/' .. K.order[i] .. '/' .. n), size('glass/' .. n)
        if n ~= 'divider' and n ~= 'crest' then assert(a == b, K.order[i] .. ' ' .. n) end end end
    -- the painted ones: every picture there, as big as its line says, its place and bands inside it, and mirrored where the middle can go
    local FANCY = require('mist.fancy')
    local function wh(p) local z = size(p); local function be(i) local a, b, c, e = z:byte(i, i + 3); return ((a * 256 + b) * 256 + c) * 256 + e end return be(1), be(5) end
    for i = 6, 9 do local id = K.order[i]; local set = assert(FANCY[id], id); for _, n in ipairs(PIECES) do size('skins/' .. id .. '/' .. n) end
        for _, n in ipairs({ 'frame', 'frame_dark', 'plaque', 'ring', 'vitals', 'gauge_frame', 'xp', 'cast', 'select' }) do local q = assert(set[n], id .. ' ' .. n)
            local w, h = wh('skins/' .. id .. '/' .. n); assert(w == q.w and h == q.h, id .. ' ' .. n .. ' size'); assert(q.box[3] > q.box[1] and q.box[4] > q.box[2])
            local last = 0; for _, b in ipairs(q.x or {}) do assert(b[1] >= last and b[2] > b[1] and b[2] <= w, id .. ' ' .. n .. ' across'); last = b[2] end
            for _, b in ipairs(q.y or {}) do assert(b[1] > q.box[2] and b[2] > b[1] and b[2] < q.box[4], id .. ' ' .. n .. ' down') end
            if q.mid and q.x and #q.x == 2 then assert(math.abs(q.x[1][1] + q.x[2][2] - w) < 1.5 and math.abs(q.x[1][2] + q.x[2][1] - w) < 1.5, id .. ' ' .. n .. ' mirrored') end end end
    -- filling a place: no gap, no overlap, the window's edge where it was asked for; narrow, wide, low and tall
    do  local ai, got, get = dl.AddImage, {}, L.get; dl.AddImage = function(_, _, p, q, u, v) got[#got + 1] = { p[1], p[2], q[1], q[2], u[1], v[1], u[2], v[2] } end; L.get = function() return { ptr = 1 } end
        for i = 6, 9 do K.use(K.order[i]); for _, n in ipairs({ 'frame', 'frame_dark' }) do for _, d2 in ipairs({ { 900, 700 }, { 250, 300 }, { 330, 90 }, { 1800, 1000 }, { 600, 60 } }) do
            got = {}; L.frame(dl, 'glass/' .. n, 100, 200, d2[1], d2[2], 0.155, 0.16, 46); assert(#got > 0 and #got < 90, #got)
            local q, row, area, X0, Y0, X1, Y1 = L.shaped('glass/' .. n), {}, 0, 1e9, 1e9, -1e9, -1e9
            for _, g in ipairs(got) do assert(g[3] > g[1] and g[4] > g[2]); for j = 5, 8 do assert(g[j] >= -1e-6 and g[j] <= 1 + 1e-6) end
                area = area + (g[3] - g[1]) * (g[4] - g[2]); X0, Y0, X1, Y1 = math.min(X0, g[1]), math.min(Y0, g[2]), math.max(X1, g[3]), math.max(Y1, g[4]) end
            assert(math.abs(area - (X1 - X0) * (Y1 - Y0)) < area * 1e-4, K.id .. ' ' .. n .. ' has a gap')
            local left, right = 100 - X0, X1 - (100 + d2[1]); assert(math.abs(left / q.box[1] - right / (q.w - q.box[3])) < 0.02, K.id .. ' ' .. n .. ' sits even') end end end
        dl.AddImage, L.get = ai, get; K.use('glass') end
    local white = { L.WHITE[1], L.WHITE[2], L.WHITE[3] }
    local function seen() local got, o = {}, out; out = function(k, p) if k == 'IMG' then got[tostring(p)] = true end end; for _ = 1, 3 do skipped = skipped + 0.1; frame() end; out = o; local s, g = false, false
        for p in pairs(got) do if p:find('art/skins/' .. K.id .. '/', 1, true) then s = true elseif p:find('art/skins/', 1, true) then error('another skin: ' .. p) elseif p:find('glass/ring', 1, true) or p:find('glass/vitals', 1, true) or p:find('glass/frame', 1, true) then g = true end end return s, g end
    WIN = {}; for _, w in ipairs({ { 'dynamis', 'dynamis' }, { 'Shadow Lord', 'shadow' }, { 'BASTOK', 'bastok' }, { 'old parchment', 'parchment' }, { 'parch', 'parchment' }, { 'wyrmking', 'wyrm' }, { 'Sky Temple', 'sky' }, { 'cathedral', 'cathedral' }, { 'star tree', 'startree' }, { 'parchment', 'parchment' } }) do
        cmd({ command = '/mist skin ' .. w[1] }); assert(d.skin == w[2], w[1]); local s, g = seen(); assert(K.id == w[2] and s and not g, w[1] .. ' is drawn, and none of the glass') end
    cmd({ command = '/mist skin pink' }); assert(d.skin == 'parchment'); cmd({ command = '/mist skin' }); assert(d.skin == 'parchment', 'only tells')
    -- ink: 3 to 1 at least against the paper, for words of any colour the add-on uses; greys paler than whites
    local function lum(c) local t = {}; for i = 1, 3 do t[i] = c[i] <= 0.03928 and c[i] / 12.92 or ((c[i] + 0.055) / 1.055) ^ 2.4 end return 0.2126 * t[1] + 0.7152 * t[2] + 0.0722 * t[3] end
    local sheet = lum({ 0.80, 0.70, 0.52 })
    for _, c in ipairs({ L.WHITE, L.SOFT, L.GOLD, L.RED, L.YELLOW, { 0.42, 0.93, 0.95 }, { 0.50, 1, 0.62 }, { 0.75, 0.66, 1 }, { 1, 0.6, 1 }, { 0.45, 0.70, 1 }, { 1, 0.78, 0.68 }, { 0.6, 0.95, 0.5 } }) do local r = (sheet + 0.05) / (lum(K.ink(c)) + 0.05); assert(r >= 3, ('%.2f %.2f %.2f: %.1f'):format(c[1], c[2], c[3], r)) end
    assert(lum(K.ink(L.GREY)) > lum(K.ink(L.WHITE)))
    -- on paper ink, on leather and over the world light words
    K.use('parchment'); local col; local ol = L.outline; local T0 = getmetatable(dl) or dl; L.outline = 0
    local at = dl.AddText; dl.AddText = function(_, _, c) col = c end
    local function word(x, y) L.text(dl, 'A', x, y, 20, L.WHITE); return bit.band(col, 255) < 128 end
    assert(not word(500, 500)); L.frame(dl, 'glass/frame', 400, 400, 300, 300, 0.155, 0.16, 46); assert(word(500, 500) and not word(100, 100))
    L.image(dl, 'glass/tab_on', 480, 480, 100, 40); assert(not word(500, 490)); L.image(dl, 'glass/row_pick', 480, 480, 100, 40, 0.5); assert(not word(500, 490) and word(450, 600), 'a lit button is still leather')
    K.use('parchment'); assert(not word(500, 500), 'each frame starts empty'); K.use('shadow'); L.frame(dl, 'glass/frame', 400, 400, 300, 300, 0.155, 0.16, 46); assert(not word(500, 500))
    dl.AddText, L.outline = at, ol
    -- one that isn't there any more is the glass; back to the glass, all as before
    d.skin = 'gone'; frame(); assert(K.id == 'glass'); d.skin = 'bastok'; frame(); d.skin = 'glass'; seen(); assert(K.id == 'glass' and L.WHITE[1] == white[1] and L.WHITE[3] == white[3] and not L.paper and not L.skin)
    local CF = require('mist.config'); OPENPAGE('home'); PRESS('skin.shadow', frame); assert(d.skin == 'shadow', 'the button'); d.skin = 'glass'; frame(); CF.open[1] = false
end
do -- Errol's list: typing, whose keys they are, the item box, words past a window's foot, and the equipment sets
    local X, P, W2, L, ffi = require('mist.macros'), require('mist.panes'), require('mist.menu'), require('mist.lib'), require('ffi')
    local function wait(s) for _ = 1, 4 do skipped = skipped + (s or 0.4) / 4; frame() end end
    local function hit(ev, e) local took; for _, f in ipairs(h[ev]) do took = f(e) or took end return took end
    JOB = 8; TYPED = nil; WIN = {}; wait(1); WIN = { mcrmenu = GAME.mcrmenu }; wait()
    assert(not hit('key_data', { key = 0x11, down = true }), 'W is the game\'s'); hit('key_data', { key = 0x11, down = false })
    FIRE('mcrmenu', 'select', 1); wait(); local q = X.open; assert(q)
    -- a name, letter by letter: the box stays until Enter
    q.at = 5; X.act('select'); assert(q.zone == 'edit'); X.act('select'); assert(q.type); frame()
    for _, c in ipairs({ 'N', 'u', 'k', 'e' }) do UI.letter = c; frame(); assert(q.type, 'still typing after ' .. c) end
    assert(q.type.box[1] == 'Nuke'); UI.typed = 'Nuke'; frame(); assert(not q.type and q.draft.name == 'Nuke' and q.row == 2)
    assert(hit('key_data', { key = 0x1C, down = true }) and not q.pick, 'the Enter that ended it opens nothing'); hit('key_data', { key = 0x1C, down = false })
    -- nothing gets to the game: letters, arrows, space, the pad's cross and buttons
    wait(); for _, k in ipairs({ 0x11, 0x1E, 0x39, 0x35, 0xC8, 0xD0, 0x48, 0x1D }) do assert(hit('key_data', { key = k, down = true }), ('key %X'):format(k)); hit('key_data', { key = k, down = false }) end
    local raw = ffi.new('uint8_t[256]'); raw[0x11], raw[0xC8], raw[0x1D] = 0x80, 0x80, 0x80; hit('key_state', { data_raw = raw }); assert(raw[0x11] == 0 and raw[0xC8] == 0 and raw[0x1D] == 0)
    wait(); q.row = 2; assert(hit('dinput_button', { button = 32, state = 18000 }) and q.row == 3, 'the cross moves ours'); hit('dinput_button', { button = 32, state = -1 }); FIRE('mcrmenu', 'down', 1); assert(q.row == 3, 'one press counts once')
    assert(hit('dinput_button', { button = 48, state = 128 }) and hit('xinput_button', { button = 15, state = 1 })); hit('dinput_button', { button = 48, state = 0 }); hit('xinput_button', { button = 15, state = 0 })
    assert(not hit('dinput_button', { button = 0, state = 900 }), 'the sticks are left alone')
    TYPED = 'x'; assert(not hit('key_data', { key = 0x11, down = true }), 'a chat line that was open keeps its keys'); hit('key_data', { key = 0x11, down = false }); TYPED = nil
    q.draft, q.zone = nil, 'grid'; X.close(); wait(); assert(not hit('key_data', { key = 0x11, down = true }) and not hit('dinput_button', { button = 48, state = 128 }), 'given back'); hit('key_data', { key = 0x11, down = false }); hit('dinput_button', { button = 48, state = 0 })
    -- the other two boxes use the same line
    local box = { 'a' }; UI.letter = 'b'; assert(not L.typed('##t', box, 9) and box[1] == 'ab'); UI.typed = 'abc'; assert(L.typed('##t', box, 9))
    -- where a word or a picture is drawn
    local function drawn() local t, o = {}, out; out = function(k, a1, b1, c1, d1, e1, s) if k == 'TXT' then t[tostring(s)] = { x = tonumber(c1), y = tonumber(d1) } elseif k == 'IMG' and tostring(a1):find('portrait') then t.portrait = true end end; frame(); out = o; return t end
    local function open(...) WIN = {}; wait(1); main_menu(); wait(); WIN = {}; for _, n in ipairs({ ... }) do WIN[n] = GAME[n] end; wait(0.6) end
    -- the item box: right of the bag, and the bag doesn't move
    local bag = GAME.inventor.focused; GAME.inventor.focused = true; open('inventor'); local name; for _, l in ipairs(P.words(GAME.inventor)) do if not l.num and #l.t > 4 then name = l.t end end
    local before = drawn()[name]; assert(before, name); GAME.inventor.focused = false; WIN.iuse = GAME.iuse; wait(0.6); local t = drawn(); assert(t.Use and t.Drop and t[name], 'both there')
    assert(math.abs(t[name].x - before.x) < 1 and math.abs(t[name].y - before.y) < 1, 'the bag stayed'); assert(t.Use.x > before.x + 200 and t.Use.x < 1920, 'the box is right of it'); GAME.inventor.focused = bag
    -- craft skills: the last line stands inside the frame
    open('trdskill'); local u = P.up.trdskill; assert(u and u.w.h >= 145, 'as tall as its words'); t = drawn(); assert(t.Cooking and t.Fishing); local foot = t.Cooking.y - t.Fishing.y; assert(u.ph > foot + 40, u.ph .. ' ' .. foot)
    -- the equipment sets' list, by name; what to do with one
    FILES['GAME\\USER\\65\\es1.dat'] = ('\1'):rep(24) .. (function() local s = ''; for i = 21, 40 do local n = i == 23 and 'Tank' or ('Set%03d'):format(i); s = s .. n .. ('\0'):rep(80 - #n) end return s end)()
    open('mcres20'); SETLINE(4, 'Dynamis'); wait(); t = drawn(); assert(V.mcres20 and t['4  Dynamis'] and t['1  Set001'] and not W2.lost.mcres20, 'the first twenty')
    SETLINE(24, 'Set024'); wait(); t = drawn(); assert(t['23  Tank'] and t['24  Set024'] and not t['4  Dynamis'], 'the next page')
    SETLINE(25, 'Set025'); wait(); assert(drawn()['24  Set024'], 'a title a moment ahead changes nothing')
    open('mcresmn'); t = drawn(); assert(t['Change Name'] and t['Use Current'] and V.mcresmn)
    -- the two windows that stay the game's: seen, and nothing of ours over them
    for _, n in ipairs({ 'mcresed', 'faqsub' }) do WIN = {}; wait(1); local d = store.data.vitals; local ax, ay, vx, vy, on = d.ax, d.ay, d.x, d.y, d.on; d.ax, d.ay, d.x, d.y, d.on = 0, 0, 20, 20, true; assert(drawn().Adventurer, 'the portrait is up')
        local had = drawn()['HP']; WIN = { [n] = GAME[n] }; wait(); t = drawn(); assert(not V[n], n .. ' is not hidden'); assert(had and not (t['HP'] and t['HP'].x < 400 and t['HP'].y < 240), n .. ': the portrait makes room'); WIN = {}; wait(); assert(drawn()['HP'], 'and comes back'); d.ax, d.ay, d.x, d.y, d.on = ax, ay, vx, vy, on end
    WIN = {}; wait(1); JOB = nil
end
do -- the hotbar and the bag counter
    local HB, BG, L, CF, Y2 = require('mist.hotbar'), require('mist.bag'), require('mist.lib'), require('mist.config'), require('mist.layout')
    local function wait(s) for _ = 1, 4 do skipped = skipped + (s or 0.4) / 4; frame() end end
    local function cmd(c) for _, f in ipairs(h.command) do f({ command = c }) end end
    local d = store.data; local o = d.hotbar
    vana.game.container = function(b) return b == 0 and { capacity = 81, [1] = { id = 4112, count = 3 }, [3] = { id = 4112, count = 2 } } or {} end
    WIN, TYPED, JOB = {}, nil, nil; CF.open[1] = false; UI.over, UI.click, UI.mouse, UI.down = nil, nil, nil, nil; require('mist.prestige').close(); require('mist.squad').close(); wait(1)
    assert(o.on and d.bag.on and next(d.hotbars.sets) == nil, 'on and empty to begin with')
    local mine = {}                                              -- a pretend VanaCore's binds: the player has 3 already
    local function spec(s) return (s:gsub('^%%', '')) end
    vana.binds = { add = function(s, c) assert(not mine[spec(s)], 'over somebody else\'s: ' .. s); mine[spec(s)] = c; return true end, remove = function(s) if type(s) == 'table' then s = s.spec end local was = mine[spec(s)]; mine[spec(s)] = nil; return was ~= nil end,
        list = function() local t = {}; for s, c in pairs(mine) do t[#t + 1] = { key = s:gsub('^[%^!%+]*', ''):upper(), shift = s:find('^%+') ~= nil, ctrl = s:find('%^') ~= nil, command = c, spec = s, when = 'closed' } end return t end,
        capture_begin = function() CAP = {} end, capture_end = function() CAP = nil end, capture = function() return CAP end }
    mine['3'] = '/heal'; HB.sig = nil; wait(); local n = 0; for _ in pairs(mine) do n = n + 1 end; assert(n == 1, 'an empty bar takes no key')
    -- by hand: a right click on the first box, Magic, a spell, whoever fits
    local function at(i) local a, c = HB.at, (i - 1) % o.per_row; return { a.x + (c + 0.5) * HB.BOX * a.k, a.y + (math.floor((i - 1) / o.per_row) + 0.5) * HB.BOX * a.k } end
    local function mouse(i, button) UI.over, UI.click, UI.mouse, UI.button = 'Mistglass hotbar', at(i), at(i), button; UI.down = button == 0; frame(); UI.click = nil end
    local function go(word) local p = HB.pick; local t = p.pages[#p.pages]; for i, r in ipairs(t.rows) do if (r.name or r[1]) == word then t.at = i; skipped = skipped + 0.3; HB.act('select'); return end end local all = {}; for _, r in ipairs(t.rows) do all[#all + 1] = r.name or r[1] end; error('not offered: ' .. word .. ' in ' .. t.title .. ': ' .. table.concat(all, ', ') .. ' ' .. tostring(p.said)) end
    mouse(1, 1); assert(HB.pick and HB.pick.i == 1); go('Magic'); go('White Magic'); go('Cure'); go('Whoever fits'); assert(not HB.pick)
    local s = HB.get(1); assert(s.cmd == '/ma' and s.name == 'Cure' and s.on == 'auto' and s.who.ally); wait()
    assert(mine['1'] == '/mist press 1' and mine['3'] == '/heal' and not mine['2'], 'only a filled box has its key')
    -- pressed: the target when it's a person, else you pick one
    RAN = {}; cmd('/mist press 1'); assert(RAN[1] == '/ma "Cure" <stpc>', RAN[1]); cmd('/mist press 1'); assert(#RAN == 1, 'twice in a moment is once'); wait(); cmd('/mist press 2'); assert(#RAN == 1, 'an empty box does nothing')
    HB.put(2, { cmd = '/ma', name = 'Stone', on = 'auto', who = { enemy = true } }); HB.put(3, { cmd = '/ja', name = 'Berserk', on = 'auto', who = { self = true } }); wait()
    RAN = {}; cmd('/mist press 2'); cmd('/mist press 3'); assert(RAN[1] == '/ma "Stone" <t>' and RAN[2] == '/ja "Berserk" <me>', RAN[2])
    assert(mine['3'] == '/heal' and HB.taken[3], 'the player\'s own bind is left alone')
    -- a click uses it as the button comes up; dragged onto another they swap, dragged off nothing happens
    RAN = {}; wait(); mouse(1, 0); assert(#RAN == 0); UI.down = false; frame(); assert(RAN[1] == '/ma "Cure" <stpc>')
    wait(); mouse(1, 0); UI.mouse = at(2); frame(); UI.down = false; frame(); assert(HB.get(1).name == 'Stone' and HB.get(2).name == 'Cure' and #RAN == 1, 'swapped')
    mouse(1, 0); UI.mouse = { 5, 5 }; frame(); UI.down = false; frame(); assert(HB.get(1).name == 'Stone' and #RAN == 1)
    mouse(1, 0); UI.mouse = at(7); frame(); UI.down = false; frame(); assert(not HB.get(1) and HB.get(7).name == 'Stone'); wait(); assert(not mine['1'] and mine['7'], 'the keys go along')
    o.lock = true; mouse(7, 0); UI.mouse = at(8); frame(); UI.down = false; frame(); assert(HB.get(7) and not HB.get(8)); mouse(7, 1); assert(not HB.pick, 'locked'); o.lock = false; UI.over, UI.mouse = nil, nil; wait()
    -- no key while anything is typed, moved or set
    local io = imgui.GetIO; imgui.GetIO = function() return { MouseWheel = 0, WantTextInput = true } end; frame(); assert(not mine['7'] and mine['3'] == '/heal', 'typing'); imgui.GetIO = io; frame(); assert(mine['7'])
    CF.open[1] = true; frame(); frame(); assert(not mine['7']); CF.open[1] = false; frame(); frame(); assert(mine['7'])
    o.press = false; frame(); assert(not mine['7']); o.press = true; frame(); assert(mine['7'])
    -- ready or not
    vana.game.recasts = function() return RECAST end; RECAST = { abilities = {}, spells = {} }; wait(); local why = HB.state(HB.get(2)); assert(why == nil, tostring(why))
    RECAST.spells[1] = 60 * 8; wait(); local w2, left = HB.state(HB.get(2)); assert(w2 == 'wait' and left == 8); RECAST.spells[1] = nil
    local me = party.members[1]; local mp = me.mp; me.mp = 3; wait(); assert(HB.state(HB.get(2)) == 'mp'); me.mp = mp; HB.put(9, { cmd = '/ma', name = 'Cure VI', on = 'auto', who = {} }); wait(); assert(HB.state(HB.get(9)) == 'none', 'not learned'); HB.put(9, { cmd = '/ma', name = 'Cure IV', on = 'auto', who = {} }); assert(HB.state(HB.get(9)) == 'none', 'learned, but not at this level'); HB.put(9, nil)
    HB.put(10, { cmd = '/item', name = 'Potion', id = 4112, on = 'auto', who = { self = true } }); wait(0.8); local _, _, many = HB.state(HB.get(10)); assert(many == 5, tostring(many)); RAN = {}; cmd('/mist press 10'); assert(RAN[1] == '/item "Potion" <me>')
    -- lines of a macro: one after another, with their waits
    HB.put(11, { name = 'Two', lines = { '/ja "Berserk" <me> <wait 2>', '/echo a', '/wait 3', '/echo b' } }); RAN = {}; cmd('/mist press 11'); assert(#RAN == 1 and RAN[1] == '/ja "Berserk" <me>', RAN[1])
    skipped = skipped + 1.5; frame(); assert(#RAN == 1); skipped = skipped + 0.7; frame(); assert(RAN[2] == '/echo a'); wait(0.4); assert(#RAN == 2); wait(2); assert(#RAN == 2, 'still waiting'); wait(2); assert(RAN[3] == '/echo b' and #RAN == 3); wait(3); assert(#RAN == 3)
    -- a line typed; the game hears none of it
    HB.edit(12); go('Type it yourself'); assert(HB.pick.type); local took; for _, f in ipairs(h.key_data) do took = f({ key = 0x11, down = true }) or took end; assert(took, 'W stays here'); UI.typed = 'heal'; frame(); assert(HB.get(12).lines[1] == '/heal' and not HB.pick)
    took = nil; for _, f in ipairs(h.key_data) do took = f({ key = 0x11, down = true }) or took end; assert(not took)
    -- another key: Ctrl + F5; the one that had it loses it
    HB.edit(12); go('Its key'); assert(CAP); frame(); CAP = { done = true, key = 'F5', ctrl = true }; frame(); assert(not CAP and HB.key(12) == '^f5' and HB.label('^f5') == 'CF5' and HB.label('^f5', true) == 'Ctrl + F5'); HB.shut(); wait(); assert(mine['^f5'] == '/mist press 12')
    HB.edit(7); go('Its key'); CAP = { done = true, key = 'F5', ctrl = true }; frame(); HB.shut(); wait(); assert(HB.key(7) == '^f5' and HB.key(12) == '' and mine['^f5'] == '/mist press 7')
    HB.edit(7); go('Its key'); CAP = { cancelled = true }; frame(); assert(HB.key(7) == '^f5' and HB.pick); HB.act('back'); assert(not HB.pick)
    -- each job its own, and back
    JOB = 8; wait(); assert(not HB.get(7)); wait(); assert(not mine['^f5'], 'another job, other keys'); HB.edit(1); go('Fill the bar from my macros'); assert(HB.get(1) and HB.get(1).lines or HB.pick.said, 'from the macros'); HB.shut(); JOB = nil; wait(); assert(HB.get(7).name == 'Stone')
    o.per_job = false; wait(); assert(not HB.get(7)); o.per_job = true
    -- every shape stays on the screen; three bars; a reset keeps what's on it
    for bars = 1, 3 do for per = 1, 12 do o.bars, o.per_row = bars, per; frame(); local _, _, bw, bh = Y2.box(d, 'hotbar', 1920, 1080); assert(math.abs(bw / HB.at.k - per * 62) < 0.01 and math.abs(bh / HB.at.k - math.ceil(12 / per) * bars * 62) < 0.01) end end; o.bars, o.per_row = 1, 6
    Y2.reset(d); o = d.hotbar; assert(HB.get(7), 'a reset leaves the boxes'); frame()
    -- the game's macro bar comes up in its place
    WIN = { mcr1long = { name = 'mcr1long', drawn = true, focused = true, cursor = 1 } }; frame(); frame(); assert(HB.hot == nil); WIN = {}; wait()
    -- the bag
    local con = vana.game.container; local bag = { capacity = 81, [0] = { id = 65535, count = 9 }, [3] = { id = 4112, count = 2 }, [80] = { id = 5, count = 1 }, [4] = { id = 0, count = 0 } }
    vana.game.container = function(b) return b == 0 and bag or b == 5 and { capacity = 31 } or b == 6 and { capacity = 0 } or nil end
    local c = BG.count(0); assert(c.used == 2 and c.room == 80, 'gil and empty places don\'t count'); assert(BG.count(5).room == 30 and BG.count(5).used == 0 and not BG.count(6) and not BG.count(7))
    local function text() local t, w3 = {}, out; out = function(k, _, _, _, _, col, s2) if k == 'TXT' then t[tostring(s2)] = tonumber(col) end end; frame(); out = w3; return t end
    wait(0.8); assert(text()['2/80']); for i = 1, 80 do bag[i] = { id = 500, count = 1 } end; wait(0.8); local t = text(); assert(t['80/80'] and t['80/80'] % 256 == 255 and math.floor(t['80/80'] / 256) % 256 < 130, 'red when full')
    d.bag.satchel, d.bag.sack = true, true; wait(0.8); t = text(); assert(t.Satchel and t['0/30'] and t.Sack and t['-']); d.bag.satchel, d.bag.sack = false, false; vana.game.container = function() error('not yet') end; wait(0.8); vana.game.container = con
    -- off: no keys, nothing drawn, nothing pressed; unloaded: the keys are the player's
    wait(); assert(mine['^f5']); cmd('/mist hotbar'); assert(not d.hotbar.on); wait(); local left2 = 0; for _ in pairs(mine) do left2 = left2 + 1 end; assert(left2 == 1 and mine['3'] == '/heal'); RAN = {}; cmd('/mist press 7'); assert(#RAN == 0)
    cmd('/mist hotbar'); cmd('/mist inventory'); assert(d.hotbar.on and not d.bag.on); d.bag.on = true; wait(); assert(mine['^f5']); HB.unload(); assert(not mine['^f5'] and mine['3'] == '/heal'); vana.binds = nil; HB.sig = nil; wait()
end
do -- the hotbar's trays, the FFXIV-style skin, the portrait's switch, and the FFXIV layout with its way back
    local K, L, Y2, HB, VT = require('mist.skins'), require('mist.lib'), require('mist.layout'), require('mist.hotbar'), require('mist.vitals')
    local d, TR = store.data, require('mist.trays'); WIN, TYPED = {}, nil; RECAST = { abilities = {}, spells = {} }
    local function cmd(c) for _, f in ipairs(h.command) do f({ command = c }) end end
    local function wait(s) for _ = 1, 4 do skipped = skipped + (s or 0.4) / 4; frame() end end
    local function size(p) local f = assert(raw_open(dir .. '/art/' .. p .. '.png', 'rb'), p); local z = f:read(24); f:close(); local function be(i) local a, b, c, e = z:byte(i, i + 3); return ((a * 256 + b) * 256 + c) * 256 + e end return be(17), be(21) end
    local function drawn() local t, o = {}, out; out = function(k, ...) t[#t + 1] = { k, ... } end; frame(); out = o; return t end
    local function has(t, w) for _, r in ipairs(t) do if r[1] == 'IMG' and tostring(r[2]):find(w, 1, true) or r[1] == 'TXT' and r[#r] == w then return true end end end
    cmd('/mist reset'); wait(1); d = store.data; assert(d.hotbar.on and d.hotbar.tray and d.vitals.face and not d.before)
    for _, id in ipairs(K.order) do
        local folder = id == 'glass' and 'glass/' or 'skins/' .. id .. '/'; size(folder .. 'slot')
        local q = TR[id]; assert((q == nil) == (id == 'xiv'), id)
        if q then
            local w, hh = size(folder .. 'tray'); assert(w == q.w and hh == q.h and math.abs(q.x[1][1] + q.x[2][2] - w) < 1.5, id); if q.side then local a, b = size(folder .. 'tray_side'); assert(a == q.side[1] and b == q.side[2]) end
            assert(q.y[1][1] > q.box[2] and q.y[1][2] < q.box[4] and q.y[1][2] > q.y[1][1])
            -- any number of boxes: no gap, no overlap, never turned inside out
            K.use(id); local ai, got, get = dl.AddImage, {}, L.get; dl.AddImage = function(_, _, p, e, u, v) got[#got + 1] = { p[1], p[2], e[1], e[2], u[1], v[1], u[2], v[2] } end; L.get = function(n) return n == 'glass/tray' and { ptr = 1 } or nil end
            for per = 1, 12 do for rows = 1, 12 do got = {}; L.tray(dl, 400, 300, per * 62, rows * 62, 1); local area, X0, Y0, X1, Y1 = 0, 1e9, 1e9, -1e9, -1e9
                for _, g in ipairs(got) do assert(g[3] > g[1] and g[4] > g[2], id .. ' ' .. per .. 'x' .. rows); for j = 5, 8 do assert(g[j] >= -1e-6 and g[j] <= 1 + 1e-6) end
                    area = area + (g[3] - g[1]) * (g[4] - g[2]); X0, Y0, X1, Y1 = math.min(X0, g[1]), math.min(Y0, g[2]), math.max(X1, g[3]), math.max(Y1, g[4]) end
                assert(math.abs(area - (X1 - X0) * (Y1 - Y0)) < area * 1e-3, id .. ' ' .. per .. 'x' .. rows .. ' has a gap') end end
            dl.AddImage, L.get = ai, get; K.use('glass')
        end
        d.skin = id; wait(); local t = drawn(); assert(has(t, folder .. 'slot') and (id == 'xiv') == not has(t, 'tray.png'), id .. ' draws its own')
        -- in a corner the rim stays on the screen
        if q then local o = d.hotbar; local x, y = o.x, o.y; o.ax, o.ay, o.x, o.y = 0, 0, 0, 0; frame(); local z = 62 * HB.at.k / q.each; assert(HB.at.x >= q.edge[1] * z - 0.01 and HB.at.y >= q.edge[2] * z - 0.01); o.ax, o.ay, o.x, o.y = 1, 1, 0, 0; frame(); assert(HB.at.y + HB.at.h + q.edge[3] * z <= 1080.01 and HB.at.x + HB.at.w + q.edge[1] * z <= 1920.01); o.ax, o.ay, o.x, o.y = 0.5, 1, x, y end
    end
    d.skin = 'wyrm'; d.hotbar.tray = false; wait(); assert(not has(drawn(), 'tray.png')); d.hotbar.tray = true
    -- the skin by its names; everything in it draws, whoever is hurt, away, casting or not a monster
    for _, n in ipairs({ 'ffxiv', 'xiv', 'FFXIV style' }) do d.skin = 'glass'; cmd('/mist skin ' .. n); assert(d.skin == 'xiv', n) end
    local told = 0; local vlog = vana.log; vana.log = function(m) if m:find('^mistglass %a+: ') then told = told + 1; vlog(m) end end
    party.members[2].main_job, party.members[2].main_job_level = 1, 60; wait(); local t = drawn(); assert(has(t, 'PARTY') and has(t, 'WAR') and has(t, 'Lv60') and has(t, 'Away') and has(t, 'CASTING') == nil and not has(t, 'glass/vitals') and not has(t, 'gauge_frame'))
    local n1 = 0; for _, r in ipairs(t) do if r[1] == 'TXT' and r[#r] == '1,284,630' then n1 = n1 + 1 end end
    local m = party.members[1]; local k0 = { m.hp, m.hpp, m.mp, m.mpp, m.tp }; for _, v in ipairs({ { 0, 0, 0, 0, 0 }, { 200, 15, 9, 9, 999 }, { 600, 48, 50, 50, 2400 }, { 1290, 100, 160, 100, 3000 } }) do m.hp, m.hpp, m.mp, m.mpp, m.tp = unpack(v); for _, f in ipairs({ true, false }) do d.vitals.face = f; wait() end end; m.hp, m.hpp, m.mp, m.mpp, m.tp = unpack(k0); d.vitals.face = true
    local ent = vana.game.entity; for _, e in ipairs({ { name = 'Moogle', hpp = 100 }, { name = 'Aldric', hpp = 40, is_pc = true, distance_yalms = 3 }, { name = 'A very long name for a very big monster of the old empire', hpp = 1, is_monster = true, claimed = true, distance_yalms = 30 }, { name = 'Rabbit', hpp = 0, is_monster = true } }) do vana.game.entity = function(i) return i == 20 and e or i ~= 20 and ent(i) or nil end; wait() end; vana.game.entity = ent
    local GP = AshitaCore; local pct = 0.4; local B2 = require('mist.bars'); AshitaCore = setmetatable({ GetMemoryManager = function() return { GetCastBar = function() return { GetPercent = function() return pct end } end } end }, { __index = GP }); frame(); pct = 0.5; frame(); assert(has(drawn(), 'CASTING')); pct = 0; frame(); assert(has(drawn(), 'INTERRUPTED')); AshitaCore = GP; wait(1)
    assert(told == 0, 'nothing stopped'); vana.log = vlog
    -- the tabs are under the chat there, and can be clicked there
    local C2 = require('mist.chat'); local cx, cy, cw, ch, ck = Y2.box(d, 'chat', 1920, 1080); C2.tab = 1; UI.button = 0; UI.over, UI.click = 'Mistglass chat', { cx + 200 * ck, cy + ch - 16 * ck }; frame(); assert(C2.tab == 2, 'a tab under it'); UI.click = { cx + 200 * ck, cy + 10 * ck }; C2.tab = 1; frame(); assert(C2.tab == 1); UI.click, UI.over = nil, nil
    -- no portrait, in every skin
    for _, id in ipairs(K.order) do d.skin = id; d.vitals.face = false; wait(); local t2 = drawn(); assert(not has(t2, 'vitals.png') and has(t2, 'HP') and has(t2, 'TP'), id); local _, _, bw = Y2.box(d, 'vitals', 1920, 1080); assert(bw == 640) end; d.vitals.face = true
    -- the FFXIV layout: nothing of its own on anything else, at any size of everything; one press back, however often it was pressed
    d.skin = 'xiv'; d.party.x, d.party.scale, d.hotbar.per_row, d.vitals.x = -77, 0.9, 5, 33; d.radio.x = -351
    local function copy(v) if type(v) ~= 'table' then return v end local c = {}; for a, b in pairs(v) do c[a] = copy(b) end return c end
    local function same(a, b, at) if type(a) ~= 'table' then assert(a == b, at) else for q in pairs(a) do same(a[q], b[q], at .. '.' .. q) end; for q in pairs(b) do assert(a[q] ~= nil, at .. '+' .. q) end end end
    local was = copy(d); cmd('/mist layout ffxiv'); assert(d.before and d.party.ax == 0 and not d.vitals.face and d.hotbar.on == was.hotbar.on); cmd('/mist layout ffxiv')
    for _, sc in ipairs({ 0.72, 1 }) do cmd('/mist layout back'); d.scale = sc; frame(); cmd('/mist layout ffxiv'); for _, scr in ipairs({ { 1920, 1080 }, { 2560, 1440 }, { 3440, 1440 } }) do
        local ids = { 'party', 'target', 'status', 'map', 'foe', 'chain', 'chat', 'vitals', 'hotbar', 'xp', 'bag', 'gil', 'cast' }
        for i, a in ipairs(ids) do local ax, ay, aw, ah = Y2.box(d, a, scr[1], scr[2]); for j = i + 1, #ids do local bx, by, bw, bh = Y2.box(d, ids[j], scr[1], scr[2])
            assert(ax + aw <= bx + 0.5 or bx + bw <= ax + 0.5 or ay + ah <= by + 0.5 or by + bh <= ay + 0.5, a .. ' on ' .. ids[j] .. ' at ' .. sc) end end end end
    wait(); cmd('/mist layout back'); same(was, d, 'back'); cmd('/mist layout back'); same(was, d, 'twice'); cmd('/mist layout')
    local CF = require('mist.config'); OPENPAGE('layout'); PRESS('FFXIV layout', frame); assert(d.before); PRESS('Back to my own layout', frame); CF.open[1] = false; frame(); same(was, d, 'the button')
    -- 0.20's settings: a hotbar nobody moved makes room, a moved one stays
    local function old(x, on) return { version = 5, hotbar = { on = on, ax = 0.5, ay = 1, x = x, y = -64, scale = 1 }, cast = { ax = 0.5, ay = 1, x = 0, y = -190 }, loot = { ax = 0.5, ay = 1, x = 0, y = -315 }, vitals = {} } end
    local a = old(-93, true); Y2.fill(a); assert(a.hotbar.y == -92 and a.hotbar.scale == 0.85 and a.cast.y == -236 and a.loot.y == -345 and a.version == 6); for _, o in ipairs({ old(-90, true), old(-93, false) }) do Y2.fill(o); assert(o.hotbar.y == -64 and o.hotbar.scale == 1 and o.cast.y == -190 and o.loot.y == -315) end
    cmd('/mist reset'); d.skin = 'glass'; wait()
end
do -- moving and resizing with the mouse: corners for the size, a chat window's sides for its width and height
    local Y2, d = require('mist.layout'), store.data; local function cmd(c) for _, f in ipairs(h.command) do f({ command = c }) end end
    cmd('/mist reset'); d = store.data; Y2.edit = true; frame()
    local function pull(id, px, py, dx, dy) local x, y, w, hh = Y2.box(d, id, 1920, 1080); UI.over, UI.mouse, UI.drag = 'Mistglass move ' .. id, { x + w * px, y + hh * py }, { id, 0, 0 }; frame(); for i = 1, 3 do UI.mouse = { x + w * px + dx * i / 3, y + hh * py + dy * i / 3 }; UI.drag = { id, dx * i / 3, dy * i / 3 }; frame() end; local s0 = saves; UI.drag, UI.over, UI.mouse = nil, nil, nil; frame(); assert(saves > s0, 'kept'); return x, y, w, hh, Y2.box(d, id, 1920, 1080) end
    d.snap = false; Y2.place(d, 'target', 700, 400, 1920, 1080)
    for _, c in ipairs({ { 0.99, 0.97, 60, 12 }, { 0.01, 0.03, -60, -12 }, { 0.99, 0.03, 60, -12 }, { 0.01, 0.97, 60, -12 }, { 0.99, 0.97, -90, -10 } }) do
        local x, y, w, hh, x2, y2, w2, h2 = pull('target', c[1], c[2], c[3], c[4]); local out2 = (c[1] > 0.5) == (c[3] > 0)
        assert(out2 == (w2 > w) and w2 ~= w and math.abs(w2 / hh - w / hh * w2 / w) < 0.01 and math.abs(w2 / h2 - w / hh) < 0.01, 'grows outwards, keeps its shape')
        assert(math.abs(c[1] > 0.5 and x2 - x or x2 + w2 - x - w) < 1.6 and math.abs(c[2] > 0.5 and y2 - y or y2 + h2 - y - hh) < 1.6, 'the other corner stays') end
    local x, y, w, hh, x2, y2, w2 = pull('target', 0.5, 0.5, 40, 30); assert(math.abs(x2 - x - 40) < 1.6 and math.abs(y2 - y - 30) < 1.6 and w2 == w, 'the middle moves it')
    pull('target', 0.99, 0.97, 4000, 4000); assert(d.target.scale == 2.5); pull('target', 0.99, 0.97, -4000, -4000); assert(d.target.scale == 0.4)
    -- a side of the chat: only its width or height, the text stays as big
    Y2.place(d, 'chat', 300, 300, 1920, 1080); local sc = d.chat.scale; local cx, cy, cw, ch, cx2, cy2, cw2, ch2 = pull('chat', 0.995, 0.5, 100, 40); assert(cw2 - cw == 100 and ch2 == ch and math.abs(cx2 - cx) < 1.6 and d.chat.scale == sc)
    cx, cy, cw, ch, cx2, cy2, cw2, ch2 = pull('chat', 0.5, 0.01, 0, -50); assert(ch2 - ch == 50 and cw2 == cw and math.abs(cy2 + ch2 - cy - ch) < 1.6); pull('chat', 0.005, 0.5, 5000, 0); assert(d.chat.width == 320); pull('chat', 0.5, 0.99, 0, 5000); assert(d.chat.height == 800); pull('chat', 0.99, 0.99, 50, 20); assert(d.chat.scale > sc)
    -- with the grid, in steps of 5%; gil grows under the portrait without coming loose, and comes loose when it's moved
    d.snap = true; pull('map', 0.02, 0.98, -33, 40); assert(math.abs(d.map.scale * 20 - math.floor(d.map.scale * 20 + 0.5)) < 1e-6 and d.map.scale > 1)
    pull('gil', 0.98, 0.95, 60, 10); assert(d.gil.follow and d.gil.scale > 1); pull('gil', 0.5, 0.5, 90, 90); assert(not d.gil.follow)
    for _, id in ipairs(Y2.order) do local a, b, c, e = Y2.box(d, id, 1920, 1080); assert(Y2.grip(d[id], a, b, c, e, a + c / 2, b + e / 2, 1) == 'move', id .. ' can be moved') end
    Y2.edit = false; cmd('/mist reset'); frame()
end
do -- the settings window
    local CF, P, L, Y2, K, F2 = require('mist.config'), require('mist.panel'), require('mist.lib'), require('mist.layout'), require('mist.skins'), require('mist.portrait'); local function cmd(c) for _, f in ipairs(h.command) do f({ command = c }) end end
    local function copy(v) if type(v) ~= 'table' then return v end local c = {}; for a, b in pairs(v) do c[a] = copy(b) end return c end
    cmd('/mist reset'); local d = store.data; d.squad.seen = true; local told = 0; local vlog, chk, add = vana.log, CF.check, F2.add; vana.log = function(m) if not m:find('item %d') and not m:find('^mistglass voice: .+ is ready$') then told = told + 1; vlog(m) end end; CF.check = function() CHECKED = true end; F2.add = function() return nil end; local RDX = require('mist.radio'); local find0 = RDX.find; RDX.find = function() LOOKED = true end
    vana.fs = vana.fs or {}; vana.fs.create_dir = vana.fs.create_dir or function() end
    local pages = {}; for _, g in ipairs(CF.GROUPS) do for _, e in ipairs(g[2]) do if e[4] then for _, s in ipairs(e[4]) do pages[#pages + 1] = { e[1], s } end else pages[#pages + 1] = { e[1] } end end end
    -- every piece has a page and a switch on Home; every option there is can be changed, and changing one changes only that one
    local on = {}; for _, p in ipairs(pages) do if p[2] then assert(not on[p[2]]); on[p[2]] = true end end; for _, id in ipairs(Y2.order) do assert(on[id], id .. ' has no page') end
    OPENPAGE('home'); for _, id in ipairs(Y2.order) do local v = d[id].on; PRESS('on.' .. id, frame); assert(d[id].on == not v, id); PRESS('on.' .. id, frame); assert(d[id].on == v) end; PRESS('to.gil', frame); assert(CF.page == 'bag' and CF.sub.bag == 'gil')
    local reached, ids = {}, {}
    local function flat(t, at, out) out = out or {}; for k, v in pairs(t) do if type(v) == 'table' then flat(v, at .. k .. '.', out) else out[at .. k] = v end end return out end
    for _, p in ipairs(pages) do for _, tk in ipairs(p[2] == 'chat' and require('mist.chat').TABS or { { 'all' } }) do CF.kinds = tk[1]; CF.go(p[1], p[2]); for _, c in ipairs(CF.cards(d, 1920, 1080)) do for _, i in ipairs(c.items) do
        if i.get and i.kind ~= 'place' then
            local a, v = flat(d, ''), i.get(); local new; if i.kind == 'switch' then new = not v elseif i.kind == 'choice' then new = i.of[1][1] == v and i.of[2][1] or i.of[1][1] else assert(i.lo < i.hi and v >= i.lo - 0.01 and v <= i.hi + 0.01, i.id .. ' ' .. v); new = v > (i.lo + i.hi) / 2 and i.lo or i.hi end
            i.set(new); assert(i.kind == 'switch' and i.get() == new or i.kind ~= 'switch', i.id); local b, n = flat(d, ''), 0; for k2, w in pairs(b) do if a[k2] ~= w then reached[k2] = true; n = n + 1 end end
            assert(n == 1 or i.id:find('%.[xy]$'), i.id .. ' changes ' .. n); i.set(v); if i.id:find('^gil%.[xy]$') then d.gil.follow = true end
        end end end end end; CF.kinds = 'all'
    local missing = {}; for k2 in pairs(flat(Y2.defaults(), '')) do local top, key = k2:match('^([^.]+)%.?(.*)$')
        if not reached[k2] and k2 ~= 'crossbar.set' and k2 ~= 'crossbar.look' and k2 ~= 'talk.style' and not (key == 'on' and Y2.pieces[top]) and (Y2.pieces[top] and not ({ ax = 1, ay = 1, x = 1, y = 1, placed = 1, picture = 1 })[key] or ({ scale = 1, outline = 1, snap = 1, rush = 1 })[top] or ({ ['update.check'] = 1, ['prestige.stars'] = 1, ['squad.button'] = 1 })[k2]) then missing[#missing + 1] = k2 end end
    assert(#missing == 0, 'nothing on any page for ' .. table.concat(missing, ', '))
    -- every page in every skin: its words stay inside the window, and everything on it can be pressed
    cmd('/mist reset'); d = store.data; d.squad.seen = true; frame(); local cap; local add2 = dl.AddText; dl.AddText = function(self, p, c, s) if cap then cap[#cap + 1] = { p[1], p[2], imgui.CalcTextSize(s), s } end return add2(self, p, c, s) end
    local title = L.text; local pressed = 0
    for _, scr in ipairs({ { 1920, 1080 }, { 1280, 720 }, { 1024, 768 } }) do local so = vana.ui.screen; vana.ui.screen = function() return scr[1], scr[2] end
        for _, sk in ipairs(scr[1] == 1920 and K.order or { 'glass' }) do for _, p in ipairs(pages) do d.skin = sk; OPENPAGE(p[1], p[2]); P.scroll = 0
            for _ = 1, 12 do frame(); cap = {}; local bad = nil; local dr = CF.draw; CF.draw = function(...) cap = {}; local ok, e = pcall(dr, ...); bad = not ok and e; end; frame(); CF.draw = dr; assert(not bad, bad)
                local k = CF.unit; local x0, y0 = (scr[1] - CF.W * k) / 2, (scr[2] - CF.H * k) / 2; for _, t in ipairs(cap) do assert(t[1] >= x0 + 10 * k and t[1] + t[3] <= x0 + CF.W * k - 14 * k, sk .. ' ' .. p[1] .. ': "' .. t[4] .. '" sticks out') end; cap = nil
                local s = P.scroll; P.scroll = s + 400 * k; if s >= P.most then break end end end end
        vana.ui.screen = so end
    dl.AddText = add2; d.skin = 'glass'
    for _, p in ipairs(pages) do OPENPAGE(p[1], p[2]); frame(); local all, s = {}, 0; repeat P.scroll = s; frame(); for id in pairs(P.hits) do all[id] = true end; s = s + 200 until s > P.most + 200
        for id in pairs(all) do if not ({ close = 1, move = 1, find = 1, scroll = 1, clear = 1, ['Move everything'] = 1, ['Open my outfits'] = 1, ['Open my gear sets'] = 1, ['Yes, reset'] = 1, ['No'] = 1 })[id] and not id:find('^page%.') and not id:find('^sub%.') and not id:find('^to%.') then
            OPENPAGE(p[1], p[2]); if SEEK(id, frame) then PRESS(id, frame); pressed = pressed + 1; if tostring(CF.sure):find('^setup%.') then CF.sure = nil elseif CF.sure then PRESS('No', frame) end end end end end
    assert(pressed > 230, pressed); assert(CHECKED and LOOKED and told == 0 and CF.open[1], 'all pressed, nothing stopped'); assert(CLIPS == 0)
    -- one press saves once; a pulled slider saves once, when it's let go, and keeps hold outside the window
    cmd('/mist reset'); d = store.data; d.party.picture = nil; OPENPAGE('party'); local s0 = saves; PRESS('party.tp', frame); assert(saves == s0 + 1 and not d.party.tp)
    local r = SEEK('party.scale', frame); s0 = saves; UI.over, UI.down, UI.click = 'Mistglass settings', true, { r[1] + r[3] / 2, r[2] + r[4] / 2 }; frame(); UI.click = nil
    for i = 1, 9 do UI.mouse, UI.over = { r[1] + r[3] / 2 + i * 60, 5 }, nil; frame() end; assert(d.party.scale == 2.5 and saves == s0); UI.down, UI.mouse = false, nil; frame(); assert(saves == s0 + 1); frame(); assert(saves == s0 + 1)
    -- the wheel, the bar on the side, the title pulls the window and it stays on the screen
    OPENPAGE('home'); frame(); UI.over, UI.mouse, UI.wheel = 'Mistglass settings', { 960, 600 }, -1; frame(); UI.wheel = 0; assert(P.scroll > 0, 'wheel ' .. P.most); local at = P.hits.move[1]; UI.click, UI.down = { 800, 150 }, true; frame(); UI.click, UI.mouse = nil, { 700, 180 }; frame(); frame(); assert(math.abs(P.hits.move[1] - at + 100) < 1, 'pulled ' .. P.hits.move[1] - at); UI.mouse = { -9000, -9000 }; frame(); frame(); UI.down, UI.mouse, UI.over = false, nil, nil; frame(); assert(CF.at[1] == 0 and CF.at[2] == 0, CF.at[1] .. ' ' .. CF.at[2]); CF.at = nil
    -- places: nine of them, each where it says
    OPENPAGE('party'); d.party.scale = 1; for i = 1, 9 do PRESS('party.place.' .. i, frame); local x, y, w, hh = Y2.box(d, 'party', 1920, 1080); local a, b = (i - 1) % 3 / 2, math.floor((i - 1) / 3) / 2; assert(math.abs(x - 20 - a * (1920 - w - 40)) < 2 and math.abs(y - 20 - b * (1080 - hh - 40)) < 2, 'place ' .. i) end
    -- search: typed words find options, they work there, and the game doesn't hear the letters
    PRESS('find', frame); assert(CF.typing); local e = { key = 30, down = true }; local ours; for _, f in ipairs(h.key_data) do ours = f(e) or ours end; assert(ours, 'the letters stay here')
    UI.over = 'Mistglass settings'; UI.letter = 'weather'; UI.over = nil; frame(); frame(); assert(CF.find[1] == 'weather' and P.hits['map.weather'] and not P.hits['party.tp'], 'found'); local w = d.map.weather; PRESS('map.weather', frame); assert(d.map.weather == not w)
    CF.typing = nil; ours = nil; for _, f in ipairs(h.key_data) do ours = f(e) or ours end; assert(not ours, 'and then the game hears them again'); CF.find[1] = 'zzz'; frame(); assert(not P.hits['map.weather']); PRESS('clear', frame); assert(CF.find[1] == '')
    for _, q in ipairs({ 'opacity', 'chat width', 'hotbar', 'skin', 'reset', 'portrait', 'grid', 'tells', '%', '(', '[' }) do CF.find[1] = q; frame(); local n = 0; for id in pairs(P.hits) do if id:find('^go%.') then n = n + 1 end end; assert(n > 0 or #q == 1, q) end
    CF.find[1] = 'yalms'; PRESS('go.Minimap: Look', frame); assert(CF.page == 'map' and CF.find[1] == '')
    -- moving: the bar, Undo, Done; closing with the cross and with /mist
    PRESS('move', frame); assert(Y2.edit); local px = d.party.x; local x, y = Y2.box(d, 'party', 1920, 1080); Y2.place(d, 'party', 300, 200, 1920, 1080); d.party.scale = 2; d.gil.follow = false; PRESS('bar.scale', frame, 0.9); assert(d.scale > 1.7); PRESS('bar.undo', frame); assert(d.scale == 1 and d.party.x == px and d.party.scale ~= 2 and d.gil.follow)
    local sn = d.snap; PRESS('bar.snap', frame); assert(d.snap == not sn); PRESS('bar.done', frame); assert(not Y2.edit and CF.open[1]); PRESS('close', frame); assert(not CF.open[1]); cmd('/mist'); frame(); assert(CF.open[1]); cmd('/mist'); frame(); assert(not CF.open[1])
    cmd('/mist edit'); frame(); assert(Y2.edit and not CF.open[1]); PRESS('bar.done', frame); assert(not Y2.edit and not CF.open[1], 'back to the game'); cmd('/mist edit'); cmd('/mist'); frame(); assert(not Y2.edit and CF.open[1]); cmd('/mist')
    assert(UI.depth == 0 and UI.colors == 0 and UI.vars == 0 and told == 0); vana.log, CF.check, F2.add = vlog, chk, add; RDX.find = find0; cmd('/mist reset'); frame()
end
do -- VanaCore's Addon Scale, or our windows moved in its layout: the clicks stay on the picture (as a player had it: the right side, Home and Skins were dead)
    local CF, P, L, Y2 = require('mist.config'), require('mist.panel'), require('mist.lib'), require('mist.layout'); local function cmd(c) for _, f in ipairs(h.command) do f({ command = c }) end end
    local win, set = nil, { over = imgui.IsItemHovered, any = imgui.IsWindowHovered, btn = imgui.InvisibleButton, act = imgui.IsItemActive, beg = imgui.Begin, clk = imgui.IsMouseClicked, pos = imgui.GetMousePos }
    local M, scale, dx, dy, foreign = { -1, -1 }, 1, 0, 0, nil; local order, rects, down, clicked, active = {}, {}, false, false, nil; local start
    local TOP = { ['Mistglass settings'] = 1, ['Mistglass moving'] = 1 }
    local function hot()                                           -- the window ImGui finds under the mouse: ours where the player's layout put them
        if foreign and M[1] >= foreign[1] and M[1] < foreign[1] + foreign[3] and M[2] >= foreign[2] and M[2] < foreign[2] + foreign[4] then return 'foreign' end
        local best; for n, r in pairs(rects) do if M[1] >= r[1] and M[1] < r[1] + r[3] and M[2] >= r[2] and M[2] < r[2] + r[4] and (not best or TOP[n]) then best = n end end return best end
    imgui.Begin = function(n) win = n; order[n] = { NEXT[1] + dx, NEXT[2] + dy, NEXT[3] * scale, NEXT[4] * scale }; return set.beg(n) end
    imgui.IsItemHovered = function() return HOT == win end; imgui.IsWindowHovered = function() return HOT ~= nil end; imgui.IsMouseClicked = function(b) return clicked and (b or 0) == 0 end
    imgui.IsMouseDown = function() return down end; imgui.GetMousePos = function() return M[1], M[2] end; imgui.GetMouseDragDelta = function() if start then return M[1] - start[1], M[2] - start[2] end return 0, 0 end; imgui.IsItemActive = function() return active == win end
    local function go() rects, order = order, {}; HOT = hot(); if clicked then active, start = HOT, { M[1], M[2] } end; if not down then active, start = nil, nil end; frame() end
    local game; local function press(x, y) M = { x, y }; go(); go(); local taken = HOT ~= nil; for _, f in ipairs(h.mouse or {}) do taken = f(1, x, y, 0, HOT ~= nil, 0) or taken end; game = not taken; clicked, down = true, true; go(); clicked = false end
    local function lift() down = false; go() end
    local function at(id) local r = P.hits[id]; return r[1] + r[3] / 2, r[2] + r[4] / 2 end
    cmd('/mist reset'); local d = store.data; d.hotbar.on = false
    for _, id in ipairs(Y2.order) do if id ~= 'map' and id ~= 'chat' and id ~= 'party' then d[id].scale = 0.4; Y2.place(d, id, 0, 0, 1920, 1080) end end; Y2.place(d, 'party', 0, 300, 1920, 1080)
    for _, v in ipairs({ { 1, 0, 0 }, { 0.7, 0, 0 }, { 0.5, 200, 90 }, { 1, -170, 175 }, { 1.4, 60, -200 }, { 1, 3000, 3000 } }) do scale, dx, dy = v[1], v[2], v[3]; local say = table.concat(v, ' ')
        d.skin = 'glass'; CF.open[1], CF.at = true, nil; CF.go('home'); go(); go()
        for _, id in ipairs({ 'parchment', 'xiv', 'wyrm', 'glass' }) do press(at('skin.' .. id)); lift(); assert(d.skin == id, id .. ' with ' .. say); assert(not game, 'the game hears nothing of it') end
        press(at('page.layout')); lift(); assert(CF.page == 'layout'); for _, p in ipairs({ 'skins', 'home', 'updates' }) do press(at('page.' .. p)); lift(); assert(CF.page == p, p .. ' with ' .. say) end
        press(at('page.party')); lift(); local r = P.hits['party.scale']; press(r[1] + r[3] / 2, r[2] + r[4] / 2); M = { 5, 5 }; go(); lift(); assert(d.party.scale == 0.4, 'slider with ' .. say); d.party.scale = 1
        press(at('move')); lift(); assert(Y2.edit, 'move with ' .. say); local x, y, w, hh = Y2.box(d, 'map', 1920, 1080); d.snap = false
        press(x + w / 2, y + 40); M = { x + w / 2 - 300, y + 440 }; go(); go(); lift(); local x2, y2, w2 = Y2.box(d, 'map', 1920, 1080); assert(math.abs(x2 - x + 300) < 2 and math.abs(y2 - y - 400) < 2 and w2 == w, 'moved with ' .. say .. ': ' .. x2 - x .. ' ' .. y2 - y)
        press(x2 + w - 4, y2 + hh - 4); M = { x2 + w + 60, y2 + hh + 80 }; go(); go(); lift(); local _, _, w3 = Y2.box(d, 'map', 1920, 1080); assert(w3 > w + 40, 'resized with ' .. say)
        Y2.reset(d, 'map'); go(); press(at('bar.done')); lift(); assert(not Y2.edit and CF.open[1]); press(at('close')); lift(); assert(not CF.open[1]); go(); go()
        local cx, cy, cw, ch, ck = Y2.box(d, 'chat', 1920, 1080); require('mist.chat').tab = 1; press(cx + (20 + 110 * 4 + 20 + 24) * ck, cy + 10 * ck); lift(); assert(require('mist.chat').tab == 5, 'a chat tab with ' .. say)
        press(960, 500); assert(game or HOT, 'a click beside everything is the game\'s'); lift() end
    -- somebody else's window over ours keeps its clicks; the menu over the chat keeps its own
    scale, dx, dy = 1, 0, 0; CF.open[1] = true; CF.go('home'); d.skin = 'glass'; go(); go(); local x, y = at('skin.xiv'); foreign = { x - 50, y - 50, 100, 100 }; press(x, y); lift(); assert(d.skin == 'glass', 'not through another window'); foreign = nil
    local C2 = require('mist.chat'); C2.tab = 1; CF.at = { 0, 220 }; Y2.place(d, 'chat', 200, 500, 1920, 1080); go(); local cx, cy, cw, ch, ck = Y2.box(d, 'chat', 1920, 1080); press(cx + (20 + 110 * 4 + 20 + 24) * ck, cy + 10 * ck); lift(); assert(C2.tab == 1, 'the chat under the menu hears nothing')
    imgui.IsItemHovered, imgui.IsWindowHovered, imgui.InvisibleButton, imgui.IsItemActive, imgui.Begin, imgui.IsMouseClicked, imgui.GetMousePos = set.over, set.any, set.btn, set.act, set.beg, set.clk, set.pos
    imgui.IsMouseDown = function() return UI.down == true end; imgui.GetMouseDragDelta = function() if UI.drag then return UI.drag[2], UI.drag[3] end return 0, 0 end; CF.at, CF.open[1] = nil, false; frame()
    -- the hotbar's frame lies under every other piece, its boxes where they were; a piece that is hidden behind the macro bar takes its frame along
    cmd('/mist reset'); d = store.data; d.hotbar.on = true; WIN = {}; frame(); require('mist.macros').bar_up = nil
    for _, id in ipairs(require('mist.skins').order) do d.skin = id; frame(); local ai, n, tray, other, slot, seen = dl.AddImage, 0, nil, nil, nil, {}
        dl.AddImage = function(self, t, ...) n = n + 1; local p = tostring(t):gsub('\\', '/'); seen[#seen + 1] = p:match('[^/]+$'); if p:find('tray%.png') then tray = tray or n elseif p:find('slot%.png') then slot = slot or n elseif not p:find('tray_side') then other = other or n end; return ai(self, t, ...) end
        frame(); dl.AddImage = ai
        if id ~= 'xiv' then assert(tray and other and slot and tray < other and tray < slot, id .. ': the frame is drawn first ' .. table.concat(seen, ' ', 1, 6)) else assert(not tray and slot) end end
    cmd('/mist reset'); frame()
end
-- the hotbar after its settings were read again: VanaCore's JSON gives a key that is only a number back as a number
do local HB, d = require('mist.hotbar'), store.data
    local function again(t) local o = {}; for k, v in pairs(t) do o[tonumber(k) or k] = type(v) == 'table' and again(v) or v end return o end
    local function wait() for _ = 1, 4 do skipped = skipped + 0.1; frame() end end
    d.hotbar.on, d.hotbar.per_job, d.hotbars, JOB = true, true, { sets = {}, keys = {} }, nil; wait()
    HB.put(1, { cmd = '/ma', name = 'Cure', on = 'auto' }); HB.put(12, { cmd = '/ma', name = 'Stone', on = 'auto' }); HB.put(13, { name = 'Mine', lines = { '/wave' } }); d.hotbars.keys.b12 = '^g'
    JOB = 8; wait(); assert(not HB.get(1), 'another job, another bar'); HB.put(1, { cmd = '/ja', name = 'Souleater', on = '<me>' })
    d.hotbars = again(d.hotbars); wait(); assert(HB.get(1).name == 'Souleater' and not HB.get(12), 'the Dark Knight\'s, after a restart'); JOB = nil; wait()
    assert(HB.get(1).name == 'Cure' and HB.get(12).name == 'Stone' and HB.get(13).lines[1] == '/wave' and HB.key(12) == '^g', 'the Red Mage\'s, after a restart')
    -- what 0.20 to 0.22 left in the file comes back, a list or not; a box filled later counts more
    d.hotbars = again({ sets = { job5 = { ['1'] = { cmd = '/ma', name = 'Dia' }, ['2'] = { cmd = '/ma', name = 'Bio' } }, all = { ['7'] = { cmd = '/ma', name = 'Aero' } } }, keys = { ['2'] = '+x' } })
    d.hotbars.sets.job5['2'] = { cmd = '/ma', name = 'Water' }; wait(); assert(HB.get(1).name == 'Dia' and HB.get(2).name == 'Water' and HB.key(2) == '+x' and next(d.hotbars.keys) == 'b2', 'the old file')
    d.hotbar.per_job = false; wait(); assert(HB.get(7).name == 'Aero'); d.hotbar.per_job = true; d.hotbars = { sets = {}, keys = {} }; wait()
end
-- saved setups: a bar under a name, on any job
do local HB, CF, d = require('mist.hotbar'), require('mist.config'), store.data
    local function wait() for _ = 1, 4 do skipped = skipped + 0.1; frame() end end
    local function cmd(c) for _, f in ipairs(h.command) do f({ command = c }) end end
    d.hotbar.per_job, d.hotbar.lock, d.hotbars, JOB, HB.was = true, false, { sets = {}, keys = {} }, nil, nil; wait(); assert(type(d.hotbars.saved) == 'table', 'an older file gets the list')
    local on = d.hotbar.on; cmd('/mist hotbar save Raid'); assert(#HB.setups() == 0 and d.hotbar.on == on, 'an empty bar is not saved, and the bar stays on')
    HB.put(1, { cmd = '/ma', name = 'Cure', on = 'auto', who = { ally = true } }); HB.put(14, { name = 'Mine', lines = { '/wave' } }); local n = saves; cmd('/mist hotbar save  Raid night '); assert(saves > n, 'written at once')
    local s = HB.setups(); assert(#s == 1 and s[1].name == 'Raid night' and s[1].job == 'RDM' and s[1].n == 2)
    HB.put(1, { cmd = '/ma', name = 'Dia' }); assert(d.hotbars.saved[1].boxes.b1.name == 'Cure', 'a copy'); assert(HB.store() == 'RDM 1' and HB.store() == 'RDM 2'); cmd('/mist hotbar delete rdm 2'); assert(#HB.setups() == 2)
    JOB = 8; wait(); assert(not HB.get(1)); HB.put(2, { cmd = '/ja', name = 'Souleater' }); cmd('/mist hotbar load raid NIGHT'); assert(HB.get(1).name == 'Cure' and HB.get(14).lines[1] == '/wave' and not HB.get(2), 'on another job')
    HB.put(1, nil); assert(d.hotbars.saved[1].boxes.b1, 'the setup stays as it was'); cmd('/mist hotbar undo'); assert(HB.get(2).name == 'Souleater' and not HB.get(14), 'back'); JOB = nil; wait(); assert(HB.get(1).name == 'Dia' and not HB.can_undo(), 'the first job kept its own'); assert(not HB.undo())
    cmd('/mist hotbar load nothing'); cmd('/mist hotbar load'); cmd('/mist hotbar what'); cmd('/mist hotbar list'); assert(HB.get(1).name == 'Dia' and d.hotbar.on == on)
    d.hotbar.lock = true; cmd('/mist hotbar load Raid night'); assert(HB.get(1).name == 'Dia', 'locked'); d.hotbar.lock = false
    local o = {}; for k, v in pairs(d.hotbars.saved[1].boxes) do o[k] = v end; assert(o.b1 and o.b14 and not o['1'], 'names that survive the file')
    -- the same with the mouse, in the settings
    local function hit(id) PRESS(id, frame) end
    OPENPAGE('hotbar', 'hotbar'); frame(); hit('setup.Raid night.use'); assert(HB.get(1).name == 'Cure'); hit('setup.undo'); assert(HB.get(1).name == 'Dia'); hit('setup.save'); assert(#HB.setups() == 3)
    hit('setup.Raid night.over'); assert(d.hotbars.saved[1].boxes.b1.name == 'Dia' and #HB.setups() == 3); hit('setup.from.job8'); assert(HB.get(2).name == 'Souleater' and not HB.get(1)); hit('setup.undo')
    hit('setup.Raid night.drop'); assert(#HB.setups() == 3, 'asked first'); hit('setup.Raid night.no'); hit('setup.Raid night.drop'); hit('setup.Raid night.yes'); assert(#HB.setups() == 2 and HB.setups()[1].name == 'RDM 1')
    d.hotbar.per_job = false; wait(); assert(HB.whose() == nil and #HB.others() == 0); HB.put(3, { cmd = '/ma', name = 'Blink' }); assert(HB.store() == 'Setup 1'); d.hotbar.per_job = true
    CF.open[1] = false; d.hotbars = { sets = {}, keys = {}, saved = {} }; HB.was = nil; cmd('/mist hotbar'); assert(d.hotbar.on == not on, 'alone it is still the switch'); cmd('/mist hotbar'); wait()
end
-- what a status effect does: under the mouse, in your icons and in the party list
do local H, FX = require('mist.hud'), require('mist.effects'); local d, raw = store.data, vana.gamedata.status_effects
    local ok, real = pcall(raw_dofile, GD .. 'status_effects.lua'); if ok then vana.gamedata.status_effects = real end
    WIN = {}; UI.over, UI.click, UI.mouse = nil, nil, { 1, 1 }
    local function texts() local t, o = {}, out; out = function(k, a, b, c, e, f, s) if k == 'TXT' then t[tostring(s)] = true end end; frame(); out = o; return t end
    for _, skin in ipairs({ 'glass', 'xiv' }) do d.skin = skin; skipped = skipped + 1; UI.mouse = { 1, 1 }; frame(); assert(not texts()['Raises your defense.'])
        assert(#H.spots > 11, 'yours and the party\'s'); local n = 0
        for _, s in ipairs({ unpack(H.spots) }) do if s[4] == 40 then n = n + 1; UI.mouse = { s[1] + s[3] / 2, s[2] + s[3] / 2 }; local t = texts(); assert(t.Protect and t['Raises your defense.'], 'what Protect does, ' .. skin); if s[5] then local left; for w in pairs(t) do left = left or w:match('^%d+ min %d+ s left$') end; assert(left, 'how long it lasts') end end end
        assert(n >= 2, 'in both places: ' .. n); d.status.tips = false; assert(not texts()['Raises your defense.'], 'turned off'); d.status.tips = true
        local over = imgui.IsWindowHovered; imgui.IsWindowHovered = function() return true end; assert(not texts()['Raises your defense.'], 'not through a window'); imgui.IsWindowHovered = over end
    d.skin = 'glass'; UI.mouse = nil
    WIN = { buff = { name = 'buff', focused = true, cursor = 1 } }; assert(texts()['Raises your defense.'], 'with the game\'s cursor'); d.status.tips = false; local t = texts(); assert(t.Protect and not t['Raises your defense.']); d.status.tips = true; WIN = {}; frame()
    if ok then local none = {}; for id, e in pairs(real) do local s = FX.says(id); if s then assert(#s > 5 and #s < 420 and not s:find('nil'), id .. s) elseif id < 512 then none[#none + 1] = id .. ' ' .. e.name end end
        io.stderr:write('effects without a text: ', #none, ': ', table.concat(none, ', '), '\n'); assert(FX.says(80) == 'Your STR is higher.' and FX.says(175) == 'Your magic attack is lower.' and FX.says(293) == 'Protects you from petrification.' and FX.says(56):find('attack')) end
    assert(FX.says(9999) == nil and FX.name(9999) == 'Status 9999'); vana.gamedata.status_effects = raw
end
-- a cutscene with add-ons hidden: the game's own chat and questions are back until it ends
do local ent, cfg, vis = vana.game.entity, {}, true; local st = 0; local d = store.data
    vana.game.entity = function(i) local e = ent(i); if e then e = setmetatable({ status = st }, { __index = e }) end return e end
    vana.config = { get = function(_, k) return cfg[k] end }; vana.ashita.gui_visible = function() return vis end
    local function wait() for _ = 1, 4 do skipped = skipped + 0.6; frame() end end
    local function drew() local n, o = 0, out; out = function() n = n + 1 end; frame(); out = o; return n > 0 end
    local function ours(what) wait(); assert(V.chat_log and V.logwindo and V.query and drew(), what) end
    local function games(what) wait(); assert(not V.chat_log and not V.logwindo and not V.fulllog and not V.query and not drew(), what); assert(V.party_list, 'only what is said') end
    cfg, st, vis = {}, 0, true; d.menu.npc = true; ours('to begin with'); st = 4; ours('a cutscene, nothing hidden: Mistglass stays')
    vis = false; games('hidden by an add-on'); local T = require('mist.chat'); local n = T.seen; hear(150, 'Said in the cutscene.'); assert(T.seen == n + 1, 'kept for later'); vis, st = true, 0; ours('and ours again')
    vis = false; ours('hidden outside a cutscene: nothing changes'); vis = true
    cfg = { ['hide.cutscenes'] = '1' }; ours('the setting alone'); st = 4; games('hidden by VanaCore'); cfg['cutscene.addon.mistglass'] = '1'; ours('kept visible'); cfg['cutscene.addon.mistglass'] = '0'; games('hidden by choice')
    d.chat.on = false; st = 0; wait(); assert(not V.chat_log, 'a chat turned off stays the game\'s'); d.chat.on = true; for _, f in ipairs(h.command) do f({ command = '/mist chat' }); f({ command = '/mist chat' }) end; ours('at the end')
    vana.config = nil; st = 4; ours('an older VanaCore'); st = 0; vana.game.entity = ent; wait()
end
do -- a cutscene that has the camera: only the chat and questions stay; talking to someone hides nothing. And the Mog House door.
    local D, SC, P = store.data, require('mist.scene'), require('mist.panes')
    local mem, ev, cam, texts = ashita.memory, 0, 1, {}
    local M = setmetatable({ find = function(m, s, p, ...) if p:sub(1, 14) == 'A0????????84C0' then return 0x7000 elseif p:sub(1, 14) == 'A0????????33C9' then return 0x7100 end return mem.find and mem.find(m, s, p, ...) or 0 end,
        read_uint32 = function(a) return a == 0x7001 and 0x7200 or a == 0x7101 and 0x7300 or mem.read_uint32(a) end,
        read_uint8 = function(a) if a == 0x7200 then return ev elseif a == 0x7300 then return cam end return mem.read_uint8 and mem.read_uint8(a) or 0 end }, { __index = mem })
    for i = 1, 40 do local n, v = debug.getupvalue(SC.playing, i); if n == 'marks' then debug.setupvalue(SC.playing, i, nil) end end
    ashita.memory = M
    local keep = {}; for _, n in ipairs({ 'party', 'map', 'vitals', 'hotbar', 'chat', 'gil', 'xp' }) do keep[n] = D[n].on; D[n].on = true end
    local drawn, was = {}, {}
    local mods = { party = { require('mist.hud'), 'party' }, map = { require('mist.minimap'), 'draw' }, hotbar = { require('mist.hotbar'), 'draw' }, chat = { require('mist.chat'), 'draw' } }
    for n, m in pairs(mods) do was[n] = m[1][m[2]]; m[1][m[2]] = function(...) drawn[n] = true; return was[n](...) end end
    local function look() skipped = skipped + 0.6; frame(); drawn = {}; frame(); return drawn end
    WIN = {}; D.scenes = true; local d = look(); assert(d.party and d.map and d.hotbar and d.chat, 'to begin with')
    ev = 1; d = look(); assert(d.party and d.map and d.hotbar, 'talking to an NPC: all there')
    cam = 0; d = look(); assert(not d.party and not d.map and not d.hotbar and d.chat, 'a cutscene: only the chat')
    WIN = { query = GAME.query }; look(); assert(P.up.query and V.query, 'its questions are asked'); WIN = {}
    D.scenes = false; d = look(); assert(d.party and d.hotbar, 'turned off'); D.scenes = true
    cam = 1; ev = 0; d = look(); assert(d.party and d.map and d.hotbar, 'and back')
    for n, m in pairs(mods) do m[1][m[2]] = was[n] end; for n, v in pairs(keep) do D[n].on = v end; ashita.memory = mem
    for i = 1, 40 do local n = debug.getupvalue(SC.playing, i); if n == 'marks' then debug.setupvalue(SC.playing, i, {}) end end
    -- the door, as the game puts it: the question, and one answer you can't take
    local npc = D.menu.npc; D.menu.npc = true
    WIN = { mogdoor = GAME.mogdoor }
    for _ = 1, 5 do skipped = skipped + 0.3; frame() end; assert(V.mogdoor and P.up.mogdoor and not P.off.mogdoor, 'the door is ours')
    local o = out; out = function(k, a, b, c, d2, e, t) if k == 'TXT' then texts[tostring(t)] = true end end; frame(); out = o
    assert(texts['Which area do you want to exit to?'], 'its question'); for _, t in ipairs({ 'Stay in your room.', 'Area you entered from.', 'Change floors.', 'Select an area to exit to.' }) do assert(texts[t], t) end
    WIN = {}; D.menu.npc = npc; for _ = 1, 3 do skipped = skipped + 0.3; frame() end
end
do -- the review pass: party clicks, the help list, looking through every item, stopped pieces
    local H, P, LB, ME = require('mist.hud'), require('mist.panes'), require('mist.lib'), require('mist.menu')
    local D, run, sent = store.data, vana.chat.run, {}
    require('mist.config').open[1] = false; WIN = {}; UI.click, UI.over, UI.mouse, UI.down, UI.wheel, UI.button = nil, nil, nil, false, 0, nil
    local function go(n) for _ = 1, n or 2 do skipped = skipped + 0.2; frame() end end
    vana.chat.run = function (c) sent[#sent + 1] = c end
    for _, skin in ipairs({ 'glass', 'xiv' }) do
        cmd({ command = '/mist skin ' .. skin }); D.party.on, D.party.click = true, true; go(3)
        local r = SPOT['Mistglass party']; assert(r, 'the party list takes the mouse: ' .. skin)
        local n = 0; for i = 1, 6 do local m = party.members[i]; if m and m.active then n = n + 1 end end
        local rh = r[4] / n
        for i = 1, n do sent = {}; UI.over, UI.click = 'Mistglass party', { r[1] + 30, r[2] + (i - 0.5) * rh }; frame(); UI.click = nil; frame(); assert(#sent == 1 and sent[1]:match('^/target <p[0-5]>$'), skin .. ' row ' .. i .. ': ' .. tostring(sent[1])); if i == 1 then assert(sent[1] == '/target <p0>') end end
        sent = {}; D.party.click = false; UI.over, UI.click = 'Mistglass party', { r[1] + 30, r[2] + rh / 2 }; SPOT['Mistglass party'] = nil; frame(); assert(#sent == 0 and not SPOT['Mistglass party'], 'switched off: the click is the game\'s')
        D.party.click = true; UI.click = { r[1] + 30, r[2] + rh / 2 }; Y.edit = true; frame(); assert(#sent == 0, 'not while moving pieces'); Y.edit = false; UI.click = nil
        UI.over = 'Mistglass party'; UI.mouse = { r[1] + 30, r[2] + 5 }; frame(); D.party.on = false; frame(); assert(not H.held, 'let go of when the list is off'); D.party.on = true; UI.over, UI.mouse = nil, nil
    end
    -- /mist help lists; it switches nothing
    local on, T2 = D.help.on, require('mist.chat'); local a = #T2.lines
    cmd({ command = '/mist help' }); assert(D.help.on == on, 'help switches nothing'); local all = ''; for i = math.max(1, #T2.lines - 14), #T2.lines do all = all .. T2.lines[i].text .. '\n' end
    assert(all:find('/mist hotbar save', 1, true) and all:find('helpline', 1, true), 'the list'); cmd({ command = '/mist helpline' }); assert(D.help.on ~= on); cmd({ command = '/mist helpline' }); assert(D.help.on == on)
    -- every item looked through: in reach, few slow reads a frame, nothing in the log
    local items, item, log, said, slow = vana.gamedata.items, vana.game.item, vana.log, 0, 0
    local was, lib, bags = package.loaded['mist.panes'], package.loaded['mist.lib'], vana.game.container; package.loaded['mist.panes'], package.loaded['mist.lib'] = nil, nil; P = require('mist.panes'); package.loaded['mist.panes'], package.loaded['mist.lib'] = was, lib      -- (one that has looked at nothing yet)
    vana.game.container = function () return {} end
    vana.gamedata.items = setmetatable({}, { __index = function (_, id) if id == 9000 then return { name = 'Far Off Thing' } end end })
    vana.game.item = function () slow = slow + 1 end; vana.log = function (t) if t:find('mistglass item') then said = said + 1 end end
    P.on = true; local most, found, took = 0, nil, 0
    for _ = 1, 4000 do took = took + 1; skipped = skipped + 0.02; slow = 0; P.names_wanted = true; P.read(); most = math.max(most, slow); found = P.number('Far Off Thing'); if found then break end end
    assert(found == 9000, 'found by its name'); io.stderr:write('review: item 9000 after ', took, ' frames, ', most, ' slow reads at most\n'); assert(took < 60 and most == 0, 'slow reads in one frame: ' .. most); assert(said == 0, 'log lines: ' .. said)
    vana.game.item = function (id) slow = slow + 1; return id == 20000 and { name = 'Server Made Thing' } or nil end; found = nil
    for _ = 1, 4000 do skipped = skipped + 0.02; slow = 0; P.names_wanted = true; P.read(); most = math.max(most, slow); found = P.number('Server Made Thing'); if found then break end end
    assert(found == 20000 and most == 12 and said == 0, 'and what only the game knows, a few at a time: ' .. tostring(found) .. ' ' .. most .. ' ' .. said)
    vana.gamedata.items, vana.game.item, vana.log, vana.game.container = items, item, log, bags; P.names_wanted = false
    -- letting go of the menus and taking them again
    ME.release(); assert(rawget(_G, 'all') == nil and #ME.names() > 3, 'the names come back'); local hid = 0; for _, v in pairs(ME.hid) do if v then hid = hid + 1 end end; assert(hid > 0, 'and are hidden again')
    vana.chat.run = run
end
do -- 0.24: the first time, a name for a setup, right click in the party list
    local C, HB, MT, D = require('mist.config'), require('mist.hotbar'), require('mist.mates'), store.data
    local run, sent, tells = vana.chat.run, {}, {}
    local function go(n) for _ = 1, n or 2 do skipped = skipped + 0.1; frame() end end
    local function cmd(c) for _, f in ipairs(h.command) do f({ command = c }) end end
    local function key(k) local eaten; for _, f in ipairs(h.key_data or {}) do if f({ down = true, key = k }) then eaten = true end end return eaten end
    C.open[1], WIN = false, {}; go(3)
    -- the welcome: only for settings that are brand new
    assert(FRESH == 'new', 'a new install is welcomed'); assert(D.welcome == '' and not C.hello, 'nobody else is')
    local old = { version = 6, party = {}, hotbars = {} }; Y.fill(old); assert(old.welcome == '', 'an update is no new install')
    cmd('/mist welcome'); go(3); assert(C.hello and SPOT['Mistglass welcome'], ('shown: %s %s %s %s'):format(tostring(C.hello), D.welcome, tostring(C.open[1]), tostring(Y.edit)))
    local PN = require('mist.panel')
    local function hit(id) local q = PN.hits[id]; assert(q, 'nothing called ' .. id); UI.over, UI.button, UI.down, UI.click = 'Mistglass welcome', 0, true, { q[1] + q[3] / 2, q[2] + q[4] / 2 }; frame(); UI.click, UI.down, UI.over = nil, false, nil; frame() end
    assert((PN.most or 0) == 0, 'all of it fits: ' .. tostring(PN.most))
    local skin, at, on = D.skin, D.party.x, D.hotbar.on
    for _, id in ipairs(require('mist.skins').order) do hit('skin.' .. id); assert(D.skin == id, 'skin ' .. id) end; hit('skin.glass')
    hit('hello.xiv'); assert(D.before and D.party.ax == 0); hit('hello.xiv'); hit('hello.own'); assert(not D.before and D.party.x == at, 'and back')
    hit('hello.keys'); assert(D.hotbar.on); hit('hello.pad'); assert(not D.hotbar.on); hit('hello.keys'); hit('hello.done'); assert(D.welcome == '' and not C.hello and D.hotbar.on, 'done'); SPOT['Mistglass welcome'] = nil; go(3); assert(not SPOT['Mistglass welcome'], 'and gone')
    cmd('/mist welcome'); go(2); assert(key(0x01)); go(2); assert(not C.hello and D.welcome == '', 'Escape'); assert(not key(0x01), 'Escape is the game\'s again')
    cmd('/mist welcome'); go(2); cmd('/mist'); go(2); assert(C.open[1] and not C.hello and D.welcome == '', '/mist leaves it'); C.open[1] = false; D.skin, D.hotbar.on = skin, on; go(2)
    -- a setup's name, typed in the window
    D.hotbar.per_job, D.hotbar.lock, D.hotbars, HB.was = true, false, { sets = {}, keys = {}, saved = {} }, nil; go(); HB.put(1, { cmd = '/ma', name = 'Cure' })
    OPENPAGE('hotbar', 'hotbar'); go(); PRESS('setup.name', frame); assert(C.typing and C.typed_in == 'name'); assert(key(0x10), 'typing stays out of the game')
    UI.letter = 'R'; frame(); assert(C.name[1] == 'R' and #HB.setups() == 0, 'a letter saves nothing'); UI.typed = 'Raid night'; frame(); go(); assert(#HB.setups() == 1 and HB.setups()[1].name == 'Raid night' and not C.typing and C.name[1] == '', 'Enter saves it'); assert(not key(0x10))
    PRESS('setup.name', frame); UI.letter = 'Solo'; frame(); PRESS('setup.save', frame); assert(#HB.setups() == 2 and HB.setups()[2].name == 'Solo', 'the button too: ' .. tostring(#HB.setups()))
    PRESS('setup.save', frame); assert(HB.setups()[3].name == 'RDM 1', 'no name: numbered')
    PRESS('setup.Solo.name', frame); assert(C.renaming == 'Solo' and C.name[1] == 'Solo'); UI.typed = 'raid NIGHT'; frame(); go(); assert(#HB.setups() == 3 and HB.setups()[2].name == 'Solo' and C.said:find('already'), 'a name in use')
    C.name[1] = 'Healing'; PRESS('setup.save', frame); assert(HB.setups()[2].name == 'Healing' and #HB.setups() == 3 and not C.renaming, 'renamed'); PRESS('setup.Healing.name', frame); PRESS('setup.cancel', frame); assert(not C.renaming and HB.setups()[2].name == 'Healing')
    PRESS('find', frame); assert(C.typing and C.typed_in ~= 'name', 'the search still types'); UI.typed = 'timer'; frame(); go(); assert(C.find[1] == 'timer' and #HB.setups() == 3); C.find[1] = ''; C.open[1] = false; go()
    -- right click in the party list
    vana.chat.run = function (c) sent[#sent + 1] = c end; local si = vana.chat.set_input; vana.chat.set_input = function (t) tells[#tells + 1] = t; return true end
    local ent = vana.game.entity; D.party.on, D.party.click = true, true; go(3)
    local function open(i) local q, n = SPOT['Mistglass party'], 0; for j = 1, 6 do if party.members[j] and party.members[j].active then n = n + 1 end end; UI.over, UI.button, UI.click = 'Mistglass party', 1, { q[1] + 20, q[2] + (i - 0.5) * q[4] / n }; frame(); UI.click, UI.button = nil, nil; go(2) end
    local function pick(n) local b = MT.on.box; local kk = require('mist.panel') and (b[3] / 340); UI.over, UI.button, UI.click = 'Mistglass party menu', 0, { b[1] + 40, b[2] + (56 + (n - 0.5) * 38) * kk }; frame(); UI.click, UI.button = nil, nil; frame() end
    open(2); assert(MT.on and MT.on.place == 1, 'opened'); pick(1); assert(sent[1] == '/target <p1>' and not MT.on, tostring(sent[1]))
    for n, c in ipairs({ '/target <p1>', '/assist <p1>', '/follow <p1>', '/check <p1>' }) do sent = {}; open(2); pick(n); assert(#sent == 1 and sent[1] == c, n .. ' ' .. tostring(sent[1])) end
    -- squad mates get nothing that is only for players; players do, and leaving someone out asks first
    local me, mate = party.members[1], party.members[2]; local lead, auto = party.party_leaders, mate.auto
    vana.game.entity = function (i) local e = ent(i); if i == mate.target_index and i ~= 0 then e = setmetatable({ is_pc = PLAYER }, { __index = e or {} }) end return e end
    local ti = mate.target_index; if ti == 0 then mate.target_index = 77 end; party.party_leaders = { me.id }
    PLAYER = false; go(4); sent = {}; open(2); local short = MT.on.box[4]; MT.close(); PLAYER = true; go(4); open(2); local b = MT.on.box; assert(b[4] > short, 'more for a player')
    pick(5); assert(tells[1] == '/tell ' .. mate.name .. ' ' and #sent == 0 and not MT.on, 'a tell is only begun'); open(2); pick(7); assert(#sent == 0 and MT.on, 'asks first'); pick(7); assert(sent[1] == '/pcmd kick ' .. mate.name, tostring(sent[1]))
    party.party_leaders = { mate.id }; go(4); open(2); assert(MT.on.box[4] < b[4], 'only the leader can'); UI.over, UI.click = 'elsewhere', { 3, 3 }; go(4); UI.over, UI.click = nil, nil; assert(not MT.on, 'a click beside it closes it')
    open(1); sent = {}; pick(2); assert(sent[1] == '/heal'); open(2); cmd('/mist edit'); go(); assert(not MT.on, 'not while moving pieces'); cmd('/mist edit'); open(2); mate.active = false; go(); assert(not MT.on, 'they left'); mate.active = true
    party.party_leaders, mate.target_index, mate.auto, vana.game.entity, vana.chat.run, vana.chat.set_input = lead, ti, auto, ent, run, si; C.open[1] = false; go(3)
end
do -- the switch between EXP and merits: /mist merits, and a server menu's line
    local B, inj, pl, out = require('mist.bars'), vana.packets.inject, vana.game.player, {}
    vana.packets.inject = function(incoming, id, d) assert(not incoming and id == 0x0BE and #d == 12); out[#out + 1] = d end
    local me = { main_job = 7, main_job_level = 75, limit_breaker = true, limit_mode = false }; vana.game.player = function() return me end
    cmd({ command = '/mist merits' }); assert(#out == 1 and out[1]:byte(5) == 2 and out[1]:byte(6) == 1, 'merits on')
    me.limit_mode = true; local e = { message = '[MG:M]switch (no Mistglass?)' }; assert(B.asked(e) and e.blocked, 'the line stays out of the chat'); B.switch(me); assert(out[2]:byte(6) == 0, 'and off')
    me.limit_breaker = false; assert(B.switch(me):find('Limit Breaker')); me.limit_breaker = true; me.main_job_level = 74; assert(B.switch(me):find('75')); assert(#out == 2)
    vana.packets.inject, vana.game.player = inj, pl
end
io.stderr:write('ALL TESTS PASSED\n')
