-- Keys for the menus and the Tab order, with a pretend game. usage: luajit tests/mock.lua addon/mistglass keys [draw: the settings page for render.py]
local G = KEYS
local store, D = G.store, G.store.data
local SH, C, Q, A = require('mist.shortcuts'), require('mist.config'), require('mist.equip'), require('mist.atlas')
local function spec(s) return (s:gsub('%%', '')) end
local mine, CAP = { ['m'] = '/map', ['f9'] = '/heal' }, nil
vana.binds = { add = function (s, c) assert(s:sub(1, 1) == '%', 'also while typing'); assert(not mine[spec(s)], 'over another bind: ' .. s); mine[spec(s)] = c; return true end,
    remove = function (s) if type(s) == 'table' then s = s.spec end local was = mine[spec(s)]; mine[spec(s)] = nil; return was ~= nil end,
    list = function () local t = {}; for k, c in pairs(mine) do t[#t + 1] = { key = k:gsub('[%^!%+]', ''):upper(), spec = k, command = c, when = 'closed', ctrl = k:find('^', 1, true) ~= nil, alt = k:find('!', 1, true) ~= nil, shift = k:find('+', 1, true) ~= nil } end return t end,
    capture_begin = function () CAP = {} end, capture = function () return CAP or {} end, capture_end = function () CAP = nil end }
local wait = function (n) for _ = 1, math.ceil((n or 0.3) / 0.05) do G.wait(0.05) end end
local function key(k) local c = mine[k]; if c then G.cmd({ command = c }) end return c end
-- who is near
local ENT, AIMED, SUB, GAMEMENU = {}, nil, nil, false
local ME = 0x401
local base = vana.game.entity
vana.game.entity_count = function () return 2304 end
vana.game.entity = function (i) if ENT[i] then return ENT[i] end local e = i >= 0x400 and base(i) or nil; if e then e.z, e.name, e.distance, e.is_pc, e.valid_target, e.hpp, e.spawn_flags = 0, 'P' .. i, ((i - 0x400) * 3) ^ 2, true, i ~= 0x405, 100, 1 end return e end
vana.game.target = function () return { active = AIMED ~= nil, index = AIMED or 0, sub_cursor = SUB, menu_open = next(WIN) ~= nil } end
vana.game.set_target = function (i) if ENT[i] and ENT[i].gone then return false end AIMED = i; return true end
local OFF = {}
vana.world = { to_screen = function (x) if x == -999 then return nil end return 500, 500, 5 end, visible = function () return true end }
local function put(i, name, yalms, t) local e = { index = i, name = name, distance = yalms ^ 2, x = 0, y = 0, z = 0, hpp = 100, valid_target = true, spawn_flags = 2, is_npc = true, type = 1, claim_id = 0 }; for k, v in pairs(t or {}) do e[k] = v end ENT[i] = e end
local mob = { is_monster = true, is_npc = false, spawn_flags = 16 }
local function m(t) local r = {}; for k, v in pairs(mob) do r[k] = v end for k, v in pairs(t or {}) do r[k] = v end return r end
put(10, 'Far Bat', 20, m()); put(11, 'Near Bat', 5, m()); put(12, 'Dead Bat', 2, m({ hpp = 0 })); put(13, 'Taken Bat', 3, m({ claim_id = 7777 })); put(14, 'Our Bat', 12, m({ claim_id = 102 }))
put(15, 'Bat behind', 4, m({ x = -999 })); put(16, 'Bat too far', 45, m()); put(20, 'Treasure Chest', 6); put(21, 'Treasure Casket', 25); put(22, 'Mule', 1, { spawn_flags = 0x102 }); put(23, 'Shopkeeper', 7); put(24, '???', 8, { type = 2 }); put(25, 'Hidden', 1, { valid_target = false })
JOB = 1

if arg[3] == 'draw' then
    G.place_small(); D.scale = 1; D.hotbar.on = false; D.keys.equipment, D.keys.items, D.keys.map, D.keys.quests, D.aim.on = 'c', 'i', 'm', '^q', true
    OPENPAGE('keys'); require('mist.panel').scroll = 0; G.wait(1); if arg[4] then G.frame(); require('mist.panel').scroll = tonumber(arg[4]) end; G.frame(); G.out('CUT'); G.frame(); return
end

D.hotbar.on = false; wait(1)
-- nothing is taken until it's asked for
for k, c in pairs(mine) do assert(not c:find('onkey'), 'a key taken by itself: ' .. k) end
assert(D.aim.on == false and D.keys.next == 'tab')
-- the settings page: suggestions, a press, one key for one thing, keys the game needs
OPENPAGE('keys'); PRESS('key.suggest', G.frame); assert(D.keys.equipment == 'c' and D.keys.items == 'i' and D.keys.map == 'm')
PRESS('key.quests', G.frame); assert(SH.asking == 'quests' and CAP); CAP = { done = true, key = 'C' }; G.frame(); assert(D.keys.quests == 'c' and D.keys.equipment == '' and not SH.asking and not CAP, 'one key, one thing')
PRESS('key.equipment', G.frame); CAP = { done = true, key = 'ESCAPE' }; G.frame(); assert(D.keys.equipment == '' and SH.said); PRESS('key.equipment', G.frame); CAP = { cancelled = true }; G.frame(); assert(D.keys.equipment == '')
PRESS('key.equipment', G.frame); CAP = { done = true, key = 'E', ctrl = true }; G.frame(); assert(D.keys.equipment == '^e'); PRESS('key.quests.none', G.frame); assert(D.keys.quests == ''); SH.set('equipment', 'c'); SH.set('quests', 'q'); SH.set('outfits', 'o')
PRESS('key.items', G.frame); C.open[1] = false; G.frame(); assert(not SH.asking and not CAP, 'the window closed: the key is not waited for')
wait(); assert(mine.c == '/mist onkey equipment' and mine.i and mine.q and mine.m == '/map' and SH.taken.map, 'the player\'s own bind stays'); assert(not mine.tab, 'Tab is the game\'s')
mine.m = nil; C.open[1] = true; G.frame(); assert(not mine.c, 'ours rest while the settings are up'); C.open[1] = false; wait(); assert(mine.m == '/mist onkey map' and not SH.taken.map)

-- a pretend main menu: the game's key opens it, rows open windows, cancel goes back
local TAPS, PAGE_, ONE, DEAF = {}, 'menuwind', false, false
local N1 = { 'Status', 'Equipment', 'Magic', 'Items', 'Abilities', 'Party', 'Trade', 'Search', 'Linkshell', 'Synthesis', 'RegionInfo', 'Map' }
local N2 = { 'Missions', 'Quests', 'Key Items', 'ViewHouse', 'Bazaar', 'Macros', 'Config', 'Help Desk', 'Communication', 'CurrentTime', 'Shut Down', 'Log Out' }
local function show(name, list, off) local r = {}; for i, t in ipairs(list) do r[i] = { id = i, text = t, x = 10, y = i * 16, w = 88, h = 16, drawn = true, disabled = off == i } end WIN[name] = { name = name, x = 0, y = 0, w = 112, h = 200, rows = r, lines = {}, pictures = {}, cursor = 1, focused = true, drawn = true } end
local function menu(off) WIN = {}; if ONE then local all = {}; for i, t in ipairs(N1) do all[i] = t end all[13], all[14], all[15] = '', '', ''; for i, t in ipairs(N2) do all[15 + i] = t end show('menuwind', all, off) else show(PAGE_, PAGE_ == 'menuwind' and N1 or N2, off) end end
SH.tap = function (vk) TAPS[#TAPS + 1] = vk; if not DEAF then menu(G.off) end return true end
local HELD = false; SH.held = function () return HELD end
local OPENED = {}
vana.gameui.press = function (w, row, ev)
    if not WIN[w] then return false end
    if ev == 'cancel' then if w == 'menuwind' or w == 'socialme' then WIN = {} else WIN[w] = nil; for _, o in pairs(WIN) do o.focused = true end end return true end
    if ev == 'left' or ev == 'right' then PAGE_ = PAGE_ == 'menuwind' and 'socialme' or 'menuwind'; menu(); return true end
    local name = w == 'socialme' and N2[row] or row > 15 and N2[row - 15] or N1[row]
    OPENED[#OPENED + 1] = name
    for i = 1, #CATCH do local c = CATCH[i]; if c and (c.w == w or c.w == 'main_menu') and c.e == 'select' and c.i == row then c.f({ menu = w, event = 'select', item = row }); return true end end
    for _, o in pairs(WIN) do o.focused = false end
    show('sub' .. row, { 'a', 'b' }); return true
end
D.menu.equip, D.menu.atlas = false, false
AIMED = nil; WIN = {}; wait(1)
key('c'); wait(); wait(); assert(TAPS[1] == 0x6D and OPENED[1] == 'Equipment' and WIN.sub2, 'C opens Equipment'); wait(0.5)
key('c'); wait(1); assert(not next(WIN) and #OPENED == 1 and #TAPS == 1, 'C again closes it')
key('c'); wait(1); WIN.sub2 = nil; WIN.menuwind.focused = true; wait(); key('c'); wait(1); assert(#OPENED == 3 and WIN.sub2, 'backed out to the main menu: C opens it again')
key('i'); wait(2); assert(OPENED[4] == 'Items' and WIN.sub4 and not WIN.sub2, 'from one to the other')
key('q'); wait(2); assert(OPENED[5] == 'Quests' and WIN.sub2 and WIN.socialme, 'page two'); key('i'); wait(2); assert(OPENED[6] == 'Items', 'and back to page one'); key('i'); wait(1); assert(not next(WIN))
ONE, PAGE_ = true, 'menuwind'; key('q'); wait(1); assert(OPENED[7] == 'Quests' and WIN.sub17, 'both pages in one list'); key('q'); wait(1); ONE = false
show('shop', { 'x' }); wait(); local n = #OPENED; key('c'); wait(1); assert(WIN.shop and #OPENED == n and not SH.job, 'a window you opened yourself is left alone'); WIN = {}; wait(1)
HELD = true; local taps = #TAPS; key('c'); wait(0.5); assert(#TAPS == taps, 'waits until Ctrl is let go'); HELD = false; wait(1); assert(#TAPS == taps + 1 and WIN.sub2); key('c'); wait(1)
D.keys.menukey = 'minus'; key('c'); wait(1); assert(TAPS[#TAPS] == 0xBD); key('c'); wait(1); D.keys.menukey = 'num'
DEAF = true; key('c'); wait(2.5); assert(not SH.job, 'gives up'); DEAF = false
G.off = 2; n = #OPENED; key('c'); wait(1); assert(#OPENED == n and not SH.job, 'a grey row stays shut'); G.off = nil; WIN = {}; wait(1)
SUB = 5; key('c'); wait(0.5); assert(not next(WIN)); SUB = nil; wait()
key('o'); assert(RAN[#RAN] == '/mist outfits'); G.cmd({ command = '/mist open config' }); wait(2); assert(OPENED[#OPENED] == 'Config'); WIN = {}; PAGE_ = 'menuwind'; wait(1)
-- ours on those rows: the big map
D.menu.atlas = true; wait(1); key('m'); wait(1); assert(A.open and OPENED[#OPENED] == 'Map', 'our own map'); key('m'); wait(1.5); assert(not A.open and not next(WIN), 'and M closes it')
key('m'); wait(1); assert(A.open); key('c'); wait(2); assert(not A.open and WIN.sub2, 'from our map to the equipment'); WIN = {}; wait(1)

-- Tab: the nearest enemy, then the chests, then the rest
D.aim.on = true; wait(); assert(mine.tab == '/mist onkey next' and mine['+tab'] == '/mist onkey back')
show('menuwind', N1); wait(); assert(not mine.tab and mine.c, 'a menu is up: Tab is the game\'s'); WIN = {}; wait(); assert(mine.tab); SUB = 4; wait(); assert(not mine.tab, 'a target is being chosen'); SUB = nil; wait()
local function go(n, k) local t = {}; for i = 1, n do key(k or 'tab'); t[i] = AIMED or 0; wait(0.05) end return table.concat(t, ' ') end
AIMED = nil; local s = go(7); assert(s == '11 14 10 20 21 23 24', s); s = go(1); assert(s == '11', 'round again: ' .. s)
s = go(2, '+tab'); assert(s == '24 23', 'one back: ' .. s)
wait(5); AIMED = 11; assert(go(1) == '14', 'on the nearest one already: the next'); wait(5); AIMED = 10; assert(go(1) == '11', 'after a while from the nearest again')
wait(5); AIMED = nil; ENT[11].gone = true; assert(go(1) == '14', 'the game says no: the one after it'); ENT[11].gone = nil
wait(5); AIMED = nil; D.aim.mine = true; assert(go(3) == '14 11 10', 'ours first'); D.aim.mine = false
wait(5); AIMED = nil; D.aim.others = true; assert(go(2) == '13 11', 'other people\'s too'); D.aim.others = false; wait(5); AIMED = nil; D.aim.seen = false; assert(go(2) == '15 11', 'behind the camera too'); D.aim.seen = true
wait(5); AIMED = nil; D.aim.range = 10; assert(go(3) == '11 20 23'); D.aim.range = 50; wait(5); AIMED = nil; assert(go(4) == '11 14 10 16'); D.aim.range = 30
D.aim.n_chest = 1; wait(5); AIMED = nil; assert(go(3) == '11 20 14', 'chests among the enemies'); D.aim.n_chest = 2; D.aim.n_foe = 0; wait(5); AIMED = nil; assert(go(2) == '20 21', 'never an enemy'); D.aim.n_foe = 1
-- a healer: the party, who needs it most first
JOB = 3; wait(); assert(SH.healing()); wait(5); AIMED = nil; s = go(5); assert(s == ('%d %d %d 11 14'):format(0x404, 0x403, 0x402), s)
D.aim.hurt = false; wait(5); AIMED = nil; s = go(3); assert(s == ('%d %d %d'):format(0x402, 0x403, 0x404), s); D.aim.job3 = false; wait(5); AIMED = nil; assert(go(1) == '11', 'not a healer after all'); D.aim.job3, D.aim.hurt = true, true
ENT = {}; at_none = true; wait(5); JOB = 1; wait(); AIMED = nil; assert(go(2) == '0 0', 'nobody there'); wait()
G.cmd({ command = '/mist tab' }); G.cmd({ command = '/mist tab back' }); G.cmd({ command = '/mist keys' }); assert(C.open[1] and C.page == 'keys'); C.open[1] = false
-- somebody types: nothing of ours is on; a reset keeps the keys; unloading lets go of everything
D.keys.party = 'p'; require('mist.layout').reset(D); assert(D.keys.party == 'p' and D.aim.on == false); wait(); SH.unload(); for k, c in pairs(mine) do assert(not c:find('onkey'), 'left behind: ' .. k) end
local old = { version = 6, keys = { equipment = 'c' } }; require('mist.layout').fill(old); assert(old.keys.equipment == 'c' and old.keys.items == '' and old.aim.range == 30, 'older settings get the new ones')
io.stderr:write('KEYS PASSED\n')
