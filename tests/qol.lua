-- Own map pins, NM timers, the automaton and the marks while selling.
-- usage: luajit tests/mock.lua addon/mistglass qol [nms | puppet | over | sell | map | page]: with a name it draws that for render.py
local G = QOL
local h, D, UI, party = G.h, G.store.data, G.UI, G.party
local GD = os.getenv('XIFOREVER') .. '/VanaCore/addons/vanacore/libs/gamedata/'
local PN, N, A, S = require('mist.pins'), require('mist.nmtimes'), require('mist.puppet'), require('mist.sell')
local L, Y, C, AT, K, W, MK, P = require('mist.lib'), require('mist.layout'), require('mist.config'), require('mist.atlas'), require('mist.marks'), require('mist.way'), require('mist.chat'), require('mist.panes')
vana.gamedata.zones = dofile(GD .. 'zones.lua'); vana.gamedata.status_effects = dofile(GD .. 'status_effects.lua')
local now = 1900000000; os.time = function () return now end
local seen = {}
local function look() seen = {}; G.out(function (k, _, _, _, _, _, t) if k == 'TXT' then seen[tostring(t)] = true end end); G.frame(); G.out(function () end); return seen end
local function has(part) for t in pairs(seen) do if t:find(part, 1, true) then return t end end end
local function go(n, sec) for _ = 1, n or 2 do G.wait(sec or 0.2) end end
local function last(n) return MK.lines[#MK.lines - (n or 0)].text end
local function fire(name, e) for _, f in ipairs(h[name] or {}) do f(e) end end
local function le(n, size) local t = {}; for i = 1, size do t[i] = string.char(n % 256); n = math.floor(n / 256) end return table.concat(t) end
local function fell(id, msg) fire('packet_in', { id = 0x029, data = ('\0'):rep(4) .. le(1, 4) .. le(id, 4) .. ('\0'):rep(8) .. le(0, 2) .. le(id % 4096, 2) .. le(msg or 6, 2) .. ('\0'):rep(2) }) end
local sent, loaded = {}, true
vana.addons = vana.addons or {}; vana.addons.send = function (to, topic, data) if to ~= 'wayfarer' then return false end sent[#sent + 1] = { topic, data }; return loaded end
local function topic(t) for i = #sent, 1, -1 do if sent[i][1] == t then return sent[i][2] end end end
-- a pet, maneuvers and what the server says about them
local pet; vana.game.pet = function () return pet end
local player = vana.game.player
local job, extra = {}, {}
vana.game.player = function () local p = player(); for k, v in pairs(job) do p[k] = v end
    for i, id in ipairs(extra) do p.status_icons[i], p.status_timers[i] = id[1], ((os.epoch or 0) + id[2]) * 60 % 4294967296 end return p end
local function maneuver(id, n, msg)                 -- the action packet: one target, one result (action.lua's own layout)
    local act = { actor = party.members[1].id, kind = 6, id = id, targets = { { id = party.members[1].id, { n = n, msg = msg or 798 } } } }
    for _, f in ipairs(require('mist.action').ears) do f(act) end
end
-- a bag with real items, and the shop's windows
local items = {}; for n = 0, 15 do local ok, t = pcall(dofile, GD .. 'items_' .. n .. '.lua'); if ok then for i, v in pairs(t) do items[i] = v end end end; vana.gamedata.items = items
local byname = {}; for id, i in pairs(items) do if i.name and not byname[i.name] then byname[i.name] = id end end
local function id(n) return assert(byname[n], n) end
local NAMES = { 'Bat Wing', 'Beehive Chip', 'Bronze Sword', 'Ram Horn', 'Yagudo Necklace', 'Leaping Boots', 'Antidote', 'Fire Crystal', 'Bone Chip', 'Hare Meat' }
local bag, worn = { [0] = { id = 65535, count = 51000 }, capacity = 81 }, {}
for n, name in ipairs(NAMES) do bag[n] = { id = id(name), count = 1, index = n, flags = 0, price = 0 } end
local container = vana.game.container
vana.game.container = function (b) if b == 0 then return bag end return nil end
vana.game.equipment = function () return worn end
-- as recorded in the game: Sell in the shop's menu opens the window 'shop', names only, with that menu left on its second row
local function menu(row, focused) return setmetatable({ cursor = row, focused = focused ~= false }, { __index = G.GAME.shopmain }) end
local function inventor(at, kind)
    kind = kind or 'shop'
    local w = setmetatable({}, { __index = G.GAME[kind] }); w.cursor, w.lines, w.pictures = at or 1, {}, {}
    for n, r in ipairs(G.GAME[kind].rows) do w.lines[n] = { text = NAMES[n], x = 37, y = r.y, w = #NAMES[n] * 6.5, h = 14 }; w.pictures[n] = { name = 'menu    itemslot', x = 19, y = r.y - 1, w = 16, h = 16 } end
    return w
end
local KEEP = { items = { { id('Yagudo Necklace'), 'Yagudo Necklace', 'Heart of the Woods', 0 }, { id('Ram Horn'), 'Ram Horn', 'The Crimson Trial', 2 } } }
local function wayfarer(topic2, data) fire('addon_message', { from = 'wayfarer', topic = topic2, data = data }) end

-- pictures -------------------------------------------------------------------------------------------------------------------
if arg[3] then
    G.place_small()
    if arg[4] and arg[4] ~= '-' then G.cmd({ command = '/mist skin ' .. arg[4] }) end
    L.item = function (d2, _, x, y, z) L.image(d2, 'menu/items', x, y, z, z, 1); return true end
    G.frame()
    if arg[3] == 'nms' then D.nms.x, D.nms.y, D.nms.rows, D.nms.scale = 620, 330, 4, 1.5
        local function put(n, zone, kind, at, lo, hi, note, up) table.insert(D.nmlist.list, { id = zone * 4096 + 1, name = n, zone = zone, kind = kind, at = now - at, lo = lo, hi = hi, note = note, up = up, told = true }) end
        put('Leaping Lizzy', 107, 'l', 4000, 3600, 3600, ''); put('Morbolger', 193, 't', 20000, 75600, 86400, ''); put('Dosetsu Tree', 126, 't', 79000, 75600, 86400, 'in thunder weather'); put('Valkurm Emperor', 103, 'l', 3200, 3600, 3600, ''); put('Xolotl', 7, 't', 500, 75600, 86400, 'at night')
        D.nmlist.beat = now
    elseif arg[3] == 'puppet' or arg[3] == 'over' then D.puppet.x, D.puppet.y, D.puppet.scale = 800, 420, 1.7; job = { main_job = 18, main_job_level = 75, sub_job = 1 }; pet = { name = 'Clockwork', hpp = 64, mpp = 31, tp = 1240 }; os.epoch = 0
        local ST = require('mist.main'); G.frame(); A.tick({ party = party })
        local was = A.maneuvers; A.maneuvers = function () if arg[3] == 'over' then return {}, 17 end return { { 1, 51 }, { 5, 24 }, { 7, 8 } } end
        maneuver(141, 0); G.wait(3); maneuver(145, 12)
    elseif arg[3] == 'sell' then
        D.gearsets.jobs.RDM = { list = { { name = 'Leveling', pieces = { main = { id = id('Bronze Sword') } } } }, auto = '' }
        WIN = { shopmain = menu(2) }; go(3); wayfarer('keep', KEEP); WIN = { shopmain = menu(2, false), shop = inventor(tonumber(arg[5]) or 4) }; go(40, 0.05)
    elseif arg[3] == 'map' then
        D.menu.atlas = true; PN.data = D; WIN = {}; go(8); G.win('menuwind', G.MAIN, 12); go(2); FIRE('menuwind', 'select', 12); go(2)
        local q = AT.open; PN.add(107, q.me.x, q.me.y, 0, 'Good camp'); PN.paint(PN.add(107, q.me.x + 130, q.me.y + 60, nil, 'Coffer spawns here'), 'blue'); PN.paint(PN.add(107, q.me.x - 150, q.me.y - 70, nil, 'Leaping Lizzy'), 'red'); PN.add(103, 0, 0, nil, 'Beach')
        q.row = 9; AT.act('select'); if arg[5] == 'pin' then AT.act('down'); AT.act('down'); AT.act('down'); AT.act('select') elseif arg[5] == 'new' then AT.act('down'); AT.act('select') end
        go(40, 0.05)
    elseif arg[3] == 'page' then
        PN.data = D; PN.add(107, 1, 2, 0, 'Good camp'); PN.paint(PN.add(103, 1, 2, 0, 'Coffer'), 'blue'); N.data = D; N.fell(17215868); N.fell(17391802)
        OPENPAGE(arg[5], arg[6] ~= '-' and arg[6] or nil); go(4); require('mist.panel').scroll = tonumber(arg[7] or 0)
    end
    go(6, 0.05); G.out0('CUT'); G.frame(); return
end

G.out(function () end); G.frame(); D = G.store.data; D.squad.seen = true; D.chat.on = false
-- NM timers: the data --------------------------------------------------------------------------------------------------------
local names, rows, LONGEST = {}, dofile(arg[1] .. '/maps/nm_times.lua'), 5 * 86400
assert(#rows > 400)
local ids = {}
for _, r in ipairs(rows) do
    assert((r[1] == 't' or r[1] == 'l') and r[2] >= 300 and r[3] >= r[2] and r[3] <= LONGEST and #r[5] > 2 and not r[5]:find('_'), r[5])
    for _, i in ipairs(r[6]) do assert(not ids[i], 'twice'); ids[i] = true; names[r[5] .. math.floor(i / 4096) % 4096] = r
        local z = vana.gamedata.zones[math.floor(i / 4096) % 4096]; assert(z and not z.name:find('^Dynamis') and not z.name:find('^Abyssea'), r[5]) end
end
local function is(n, zone, kind, lo, hi) local r = assert(names[n .. zone], n); assert(r[1] == kind and r[2] == lo and r[3] == hi, n .. ' ' .. r[2] .. ' ' .. r[3]) end
is('Leaping Lizzy', 107, 'l', 3600, 3600); is('Morbolger', 193, 't', 75600, 86400); is('Argus', 198, 't', 64800, 108000); is('King Arthro', 104, 't', 75900, 86700)
is('Yagudo Avatar', 151, 't', 77400, 86400); is('Steelfleece Baldarich', 108, 'l', 75600, 75600); is('Tiamat', 7, 't', 259200, 432000); is('Bloodsucker', 167, 't', 259200, 259200); is('Dosetsu Tree', 126, 't', 75600, 86400)
for _, n in ipairs({ 'Fafnir', 'Nidhogg', 'Behemoth', 'King Behemoth', 'Adamantoise', 'Aspidochelone', 'Kirin', 'Genbu', 'Absolute Virtue', 'Taisaijin', 'Voluptuous Vilma', 'Skuld' }) do for k in pairs(names) do assert(not k:find('^' .. n .. '%d'), n .. ' is called, or grows') end end

-- a kill, seen in the game's own message
local LIZZY, MORB, ARGUS, LEECH = 17215868, nil, nil, nil
for _, r in ipairs(rows) do if r[5] == 'Morbolger' then MORB = r[6][1] elseif r[5] == 'Argus' then ARGUS = r[6][1] elseif r[5] == 'Leech King' then LEECH = r[6][1] end end
go(12, 2); fell(LIZZY, 5); fell(107 * 4096 + 0x1000000 + 9); assert(#N.list() == 0, 'another message, and no notorious monster')
look(); assert(not has('NM timers'), 'nothing to show')
fell(LIZZY); fell(LIZZY); assert(#N.list() == 1 and N.list()[1].name == 'Leaping Lizzy' and N.list()[1].at == now)
look(); assert(has('NM timers') and has('Leaping Lizzy') and has('1 h 00 m') and has('then by chance') and has('South Gustaberg'))
now = now + 3000; go(1, 2); look(); assert(has('10 m')); now = now + 60; go(1, 2); look(); assert(has('9:00'), 'the last minutes to the second')
now = now + 541; go(1, 2); look(); assert(has('can be back') and has('when a stand-in falls') and last():find('Leaping Lizzy can be back in South Gustaberg', 1, true), last()); local was = #MK.lines; now = now + 5; go(2, 2); assert(#MK.lines == was, last())
-- seen alive, then down again
local ge = vana.game.entity; local alive = { id = LIZZY, name = 'Leaping Lizzy', hpp = 100, render_flags = 0 }
vana.game.entity = function (i) if i == LIZZY % 4096 then return alive end return ge(i) end
go(1, 2); look(); assert(not has('It is up'), 'not to be targeted: not there'); alive.render_flags = 0x200; go(1, 2); look(); assert(has('It is up') and last():find('Leaping Lizzy is up', 1, true)); alive.hpp = 0; go(1, 6); fell(LIZZY, 20); assert(#N.list() == 1 and not N.list()[1].up, '"falls to the ground" counts too'); go(1, 2); look(); assert(has('1 h 00 m')); vana.game.entity = ge
-- a timed one: soonest and latest, and two that take turns
go(1, 6); fell(MORB); look(); assert(has('Morbolger') and has('21 h 00 m') and has('at most 24 h 00 m'))
go(1, 6); fell(ARGUS); go(1, 6); fell(LEECH); local n = 0; for _, t in ipairs(N.list()) do n = n + ((t.name == 'Argus' or t.name == 'Leech King') and 1 or 0) end; assert(n == 1, 'one wait for the two of them')
assert(N.sorted()[1].name == 'Leaping Lizzy'); D.nms.here = true; assert(#N.sorted() == 1); D.nms.here = false
-- out of the game for ten hours: the timed ones stop, the lottery goes on
local function find(name) for _, t in ipairs(N.list()) do if t.name == name then return t end end end
N.read_rules = { timed = 1, lottery = 1 }; now = now + 70; go(1, 2); local at, lz = find('Morbolger').at, find('Leaping Lizzy').at; now = now + 7200; go(1, 2); assert(find('Morbolger').at == at + 7200 and find('Leaping Lizzy').at == lz, 'they stop')
D.nms.pause = false; at = find('Morbolger').at; now = now + 3600; go(1, 2); assert(find('Morbolger').at == at, 'they run'); D.nms.pause = true
N.read_rules = { timed = 1, lottery = 1, mode = 2, here = true }; now = now + 600; go(1, 2); assert(find('Morbolger').at == at, "the server's own rule"); N.read_rules.mode = 0; now = now + 600; go(1, 2); assert(not find('Morbolger'), 'all start anew')
-- the server's rules, read from its own file; a shorter wait
N.read_rules = nil; local op, root = io.open, L.root; L.root = 'X\\addons\\mistglass\\'
io.open = function (f, m) if f:find('settings\\main.lua', 1, true) then return { read = function () return 'a = {\n    NM_LOTTERY_COOLDOWN = 0.5, -- x\n    NM_TIMED_RESPAWN = 0.1, -- y\n    NM_TIMER_MODE                = 2,     -- z\n}' end, close = function () end } end return op(f, m) end
local r = N.rules(); io.open, L.root = op, root; assert(r.here and r.mode == 2 and r.timed == 0.1 and r.lottery == 0.5)
go(1, 6); fell(MORB); assert(find('Morbolger').lo == 7560 and find('Morbolger').hi == 8640); go(1, 6); fell(LIZZY); assert(find('Leaping Lizzy').lo == 1800); N.read_rules = { timed = 1, lottery = 1 }
now = now + 8700; go(1, 2); D.nmlist.beat = now; N.command('list', function (t) last_said = t end)
G.cmd({ command = '/mist nms clear' }); assert(#N.list() == 0); go(1, 6); D.nms.on = false; fell(LIZZY); assert(#N.list() == 0, 'off: nothing is noted'); D.nms.on = true
for i = 1, 25 do N.fell(rows[i * 9][6][1]) end; assert(#N.list() <= N.MOST); look(); assert(has('more: /mist nms list')); G.cmd({ command = '/mist nms list' })
OPENPAGE('map', 'nms'); PRESS('nms.drop.' .. N.sorted()[1].id, G.frame); PRESS('nms.clear', G.frame); assert(#N.list() == 0); C.open[1] = false
G.cmd({ command = '/mist reset' }); D = G.store.data; D.chat.on, D.squad.seen = false, true
G.cmd({ command = '/mist nm' }); assert(D.nms.on == false); G.cmd({ command = '/mist nms' }); assert(D.nms.on)
N.fell(LIZZY); fire('packet_in', { id = 0x029, data = 'x' }); Y.edit = true; look(); Y.edit = false; N.clear(); Y.edit = true; look(); assert(has('Morbolger'), 'an example while you move things'); Y.edit = false

-- pins -----------------------------------------------------------------------------------------------------------------------
go(2); G.cmd({ command = '/mist pin' }); assert(#PN.list() == 1 and PN.list()[1].name == 'Pin 1' and PN.list()[1].zone == 107 and last():find('pin "Pin 1" put down', 1, true), last())
G.cmd({ command = '/mist pin Good "camp"   here' }); assert(PN.list()[2].name == 'Good camp here', PN.list()[2].name)
G.cmd({ command = '/mist pin name Better camp' }); G.cmd({ command = '/mist pins' }); assert(last():find('South Gustaberg: '), last()); G.cmd({ command = '/mist pin off' }); assert(#PN.list() == 1)
for k, v in pairs(PN.list()[1]) do assert(type(k) == 'string', 'named keys only') end
PN.list()[1].name = 'Home'; D.menu.atlas = true; WIN = {}; go(8); G.win('menuwind', G.MAIN, 12); go(2); FIRE('menuwind', 'select', 12); go(2); local q = assert(AT.open)
local function press(...) for _, e in ipairs({ ... }) do FIRE('menuwind', e, 12) end go(1) end
look(); assert(has('My pins') and has('Home'), 'its note is on the map')
q.row = 9; press('select'); assert(q.title == 'My pins' and q.areas[1].name == 'New pin where I stand' and q.areas[3].name == 'Home'); look()
press('select'); assert(#PN.list() == 2 and q.title == 'Pin 1' and q.areas[1].name == 'Lead me there', q.title)
local me = q.me; assert(math.abs(PN.list()[2].x - me.x) < 0.1 and math.abs(PN.list()[2].y - me.y) < 0.1)
press('select'); local g = topic('go'); assert(g.name == 'Pin 1' and #g.places == 1 and g.places[1][1] == 107 and g.places[1][5] == 'Pin 1' and #g.places[1] == 5, 'handed to Wayfarer'); 
wayfarer('way', { on = true, name = 'Pin 1', zone = 107, here = 107, x = PN.list()[2].x, y = PN.list()[2].y, steps = {}, points = {} }); go(1); assert(q.areas[1].name == 'Stop leading me'); press('select'); assert(topic('stop')); go(1)
-- a ready name, a colour, all with the D-pad
press('down', 'down', 'select'); assert(q.title == 'Name'); press('select'); assert(PN.list()[2].name == 'Camp' and q.title == 'Camp')
press('down', 'down', 'down', 'select'); assert(q.title == 'Colour'); press('down', 'select'); assert(PN.list()[2].color == 'red' and q.title == 'Camp'); look()
press('down', 'down', 'down', 'down', 'select'); assert(#PN.list() == 1 and q.title == 'My pins' and q.areas[3].name == 'Put "Camp" back'); press('down', 'down', 'select'); assert(#PN.list() == 2 and q.title == 'Camp')
AT.back(); assert(q.title == 'My pins'); AT.back(); assert(not q.areas and AT.open)
-- a spot picked with the D-pad or the stick: confirm puts it there, cancel doesn't
press('select', 'down', 'select'); assert(q.pan == 'pin' and not q.areas); look(); local u = q.u; for _ = 1, 6 do press('right') end; assert(q.u > u); go(1); local x = q.u / q.info[3] + q.info[1]
press('select'); assert(#PN.list() == 3 and math.abs(PN.list()[3].x - x) < 0.1 and PN.list()[3].z == nil and q.title == 'Pin 1', q.title); press('select'); assert(topic('go').places[1][4] == false, 'its height is not known'); W.stop()
AT.back(); AT.back(); press('select', 'down', 'select'); AT.back(); assert(not q.pan and #PN.list() == 3)
-- the mouse: a right click puts one down there, a click on one opens it
local LM = L.mouse; local hit; L.mouse = function (name, a, b, c, d) if name == 'map' and hit then return true, hit[3] == 1, 0, hit[1], hit[2], hit[3] == 2 end return LM(name, a, b, c, d) end
q.zoom, q.shown = 1, 1; go(1); hit = { 1200, 520, 2 }; G.frame(); hit = nil; assert(#PN.list() == 4, 'where the mouse was'); local new = PN.list()[4]
go(60, 0.05); local cut = {}; G.out(function (k, a, b, c, d, e) if k == 'IMG' and tostring(a):find('pin_gold') then cut[#cut + 1] = { b, c, d, e } end end); G.frame(); G.out(function () end); assert(#cut >= 1)
AT.back(); AT.back(); local i = cut[#cut]; hit = { (i[1] + i[3]) / 2, (i[2] + i[4]) / 2, 1 }; G.frame(); hit = nil; G.frame(); assert(q.areas and #PN.list() == 4 and q.title ~= 'My pins', 'a click opens it'); L.mouse = LM
AT.back(); AT.back(); D.marks.pins = false; go(1, 1.1); look(); assert(not has('Home'), 'switched off'); D.marks.pins = true; AT.close(); WIN = {}; go(3)
local pics = {}; G.out(function (k, a) if k == 'IMG' then pics[tostring(a)] = true end end); go(1, 1.1); G.out(function () end); local found; for k in pairs(pics) do found = found or k:find('pin_') end; assert(found, 'on the minimap too')
D.map.pins = false; pics = {}; go(1, 1.1); G.out(function (k, a) if k == 'IMG' then pics[tostring(a)] = true end end); G.frame(); G.out(function () end); for k in pairs(pics) do assert(not k:find('pin_')) end; D.map.pins = true
OPENPAGE('map', 'map'); C.name[1] = 'From the page'; PRESS('pin.add', G.frame); assert(#PN.list() == 5 and PN.list()[5].name == 'From the page', PN.list()[5] and PN.list()[5].name)
PRESS('pin.1.color', G.frame); PRESS('pin.1.name', G.frame); C.name[1] = 'Renamed'; C.typing = nil; PRESS('pin.add', G.frame); local yes; for _, p in ipairs(PN.list()) do yes = yes or p.name == 'Renamed' end; assert(yes); PRESS('pin.1.drop', G.frame); assert(#PN.list() == 4); C.open[1] = false
for _ = 1, PN.MOST do PN.add(107, 1, 1, 1, 'x') end; local p2, why = PN.add(107, 1, 1, 1); assert(not p2 and why:find('200 pins')); local kept = D.pins.list; G.cmd({ command = '/mist reset' }); D = G.store.data; assert(D.pins.list == kept, 'a reset leaves them'); D.pins.list = {}; D.chat.on, D.squad.seen = false, true

-- the automaton ----------------------------------------------------------------------------------------------------------------
go(2); look(); assert(not has('TP 1240')); pet = { name = 'Clockwork', hpp = 64, mpp = 31, tp = 1240 }; go(2); look(); assert(not has('TP 1240'), 'another job'); job = { main_job = 18, sub_job = 1 }; go(3); look(); assert(has('Clockwork') and has('TP 1240') and has('64%') and has('31%'))
pet.name = 'Carbuncle'; look(); assert(not has('TP 1240'), 'an avatar'); pet.name = 'LightSpirit'; look(); assert(not has('TP 1240')); pet.name = 'Clockwork'; job = { main_job = 1, sub_job = 18 }; go(3); look(); assert(has('Clockwork'), 'as a second job')
fire('packet_in', { id = 0x044, data = ('\0'):rep(4) .. '\18' .. ('\0'):rep(0x53) .. 'Clockwork' .. ('\0'):rep(7) .. ('\0'):rep(32) }); assert(A.name == 'Clockwork'); job = { main_job = 18, sub_job = 9 }; pet.name = 'Wild Rabbit'; go(3); look(); assert(not has('Wild Rabbit'), 'a charmed beast'); pet.name = 'Clockwork'; go(2)
maneuver(141, 0); look(); assert(has('Overload chance, last use') and has('0%')); maneuver(145, 12); look(); assert(has('12%')); local act = A.risks(); assert(#act == 2)
for _, f in ipairs(require('mist.action').ears) do f({ actor = 77, kind = 6, id = 142, targets = { { id = 77, { n = 50, msg = 798 } } } }) end; assert(#A.risks() == 2, "somebody else's")
go(1, 91); assert(#A.risks() == 0, 'old news goes'); maneuver(148, 30); D.puppet.risk = false; look(); assert(not has('30%')); D.puppet.risk = true; pet = nil; go(3, 2); assert(#A.risks() == 0 and not next(A.risk), 'put away: forgotten')
local t, over = A.maneuvers({ mine = { 40, 300, 300, 306, 299 }, left = { 5, 40, 20, 9, 17 } }); assert(#t == 3 and t[1][1] == 1 and t[1][2] == 40 and t[3][1] == 7 and over == 17)
for i = 0, 7 do assert(vana.gamedata.status_effects[300 + i].name == A.ELEMENTS[i + 1][1] .. ' Maneuver', 'the same order as the game') end; assert(vana.gamedata.status_effects[299].name == 'Overload')
local ab = dofile(GD .. 'abilities.lua'); for i = 1, 8 do assert(ab[140 + i].name == A.ELEMENTS[i][1] .. ' Maneuver') end
Y.edit = true; look(); assert(has('Automaton')); Y.edit = false; job = {}; G.cmd({ command = '/mist automaton' }); assert(D.puppet.on == false); D.puppet.on = true

-- selling ----------------------------------------------------------------------------------------------------------------------
go(2); WIN = { inventor = inventor(1, 'inventor') }; go(3); look(); assert(not S.on and not has('No quest'), 'your bag from the menu has no marks')
WIN = {}; go(5); sent = {}; WIN = { shopmain = menu(1) }; go(2); assert(topic('keep?') == true and #sent == 1, 'asked once')
WIN = { shop = inventor(1) }; go(2); look(); assert(not S.on and not has('not known'), 'buying: no marks'); WIN = { shopmain = menu(1) }; go(2); WIN = { shopmain = menu(2) }; go(2); WIN = { shop = inventor(1) }; go(2); look(); assert(S.on and has('not known'), 'no answer yet: nothing is called free'); assert(S.says(id('Bat Wing')) == nil)
go(3, 1); assert(last():find('Wayfarer add%-on, 1%.16%.0'), last()); was = #MK.lines; go(3, 1); assert(#MK.lines == was, 'said once')
wayfarer('keep', KEEP); go(2); look(); assert(has('No quest, set or outfit of yours needs it.')); assert(S.says(id('Bat Wing')) == 'safe')
local w, y = S.says(id('Ram Horn')); assert(w == 'keep' and y == 'Keep it: The Crimson Trial still needs it, and 2 more quests.', y); w, y = S.says(id('Yagudo Necklace')); assert(w == 'keep' and y == 'Keep it: Heart of the Woods still needs it.', y)
assert(S.says(id('Leaping Boots')) == 'keep', 'Rare'); assert(S.says(id('Bronze Sword')) == nil and S.says(id('Fire Crystal')) == nil, 'gear and crystals: not for us to say'); assert(S.says(64999) == nil)
worn = { [0] = { container = 0, index = 3 } }; go(1, 1.1); w, y = S.says(id('Bronze Sword')); assert(w == 'keep' and y == 'You are wearing one.'); worn = {}
D.gearsets.jobs.RDM = { list = { { name = 'Raid', pieces = { main = { id = id('Bronze Sword') }, sub = { id = 0 } } } }, auto = '' }; go(1, 1.1); w, y = S.says(id('Bronze Sword')); assert(y == 'In your gear set Raid (RDM).', y); D.gearsets.jobs = {}
D.outfits.list = { { name = 'Town', pieces = { body = id('Bronze Sword') } } }; go(1, 1.1); w, y = S.says(id('Bronze Sword')); assert(y == 'In your outfit Town.', y); D.outfits.list = {}
D.watched.list = { { id = id('Bat Wing'), name = 'Bat Wing', n = 12 } }; bag[9].flags = 5; bag[10].price = 100; go(1, 1.1); assert(S.says(id('Bat Wing')) == 'keep' and S.says(id('Bone Chip')) == 'keep' and S.says(id('Hare Meat')) == 'keep'); D.watched.list = {}; bag[9].flags, bag[10].price = 0, 0
wayfarer('keep', { items = {} }); go(1, 1.1); assert(S.says(id('Ram Horn')) == 'safe', 'it changed, and was told'); fire('addon_message', { from = 'other', topic = 'keep', data = KEEP }); assert(S.says(id('Ram Horn')) == 'safe'); wayfarer('keep', 'x'); wayfarer('keep', { items = { 5, {} } })
WIN = { shop = inventor(4), shopsell = G.GAME.shopbuy }; go(2); look(); assert(S.on and has('No quest'))
D.menu.sell = false; go(2); look(); assert(not S.on and not has('No quest')); D.menu.sell = true; WIN = {}; go(6); WIN = { shop = inventor() }; go(3); assert(not S.on, 'out of the shop'); WIN = {}
loaded = false; WIN = { shopmain = G.GAME.shopmain }; go(2); assert(S.keep == nil, 'Wayfarer is gone: what it said is dropped'); WIN = {}; go(6)
for _, call in ipairs({ 'sell', 'buy' }) do assert(not PRESSED or not tostring(PRESSED):find('shop'), 'it never presses anything in a shop') end
for _, l in ipairs(MK.lines) do assert(not l.text:find(' stopped: '), l.text) end
print('QOL PASSED')
