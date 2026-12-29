-- Gear sets, against a pretend server that puts gear on the way the real one does (LandSandBoat's 0x050/0x051 and
-- charutils::EquipItem). usage: luajit tests/mock.lua addon/mistglass gearsets [page | pieces | equip: draws it for render.py]
local G = GEARSETS
local h, D, I = G.h, G.store.data, vana.gamedata.items
local T, GP, E, C, A, HB = require('mist.gearsets'), require('mist.gearpage'), require('mist.equip'), require('mist.config'), require('mist.locks'), require('mist.hotbar')
G.kit(); JOB = 8
for id, n in pairs({ [7] = 'PLD', [2] = 'MNK' }) do vana.gamedata.jobs[id] = { name = n, short = n } end
-- 7 scythe (two hands), 3 sword, 0 grip; the rest is armor
I[100].skill, I[101].skill, I[102].skill, I[108].skill = 7, 7, 7, 26
G.gear(200, 'Pole Grip', 2, 1); I[200].skill = 0; G.gear(201, 'Bee Spatha', 3, 10); I[201].skill = 3; G.gear(202, 'Lantern Shield', 2, 10); I[202].shield_size = 3
G.gear(203, 'Ember Cloak', 32, 20); I[203].takes = 16; G.gear(204, 'Sniper\'s Ring', 24576, 20, { ACC = 5 }); G.gear(205, 'Paladin\'s Cap', 16, 1, {}, nil, nil, 128); G.gear(206, 'Beetle Earring', 6144, 1)
G.gear(207, 'Valor Shield', 2, 1, {}, nil, nil, 128); I[207].shield_size = 3; G.gear(208, 'Ward Mantle', 32768, 5)
local inv, wardrobe = vana.game.container(0), { capacity = 81 }
local AUG = 'AB' .. ('\0'):rep(26)
inv[20], inv[21], inv[22], inv[23] = { id = 200, extra = ('\0'):rep(28) }, { id = 201 }, { id = 202 }, { id = 203 }
wardrobe[1], wardrobe[2], wardrobe[3], wardrobe[4], wardrobe[5], wardrobe[6], wardrobe[7] = { id = 204, extra = ('\0'):rep(28) }, { id = 204, extra = AUG }, { id = 205 }, { id = 206 }, { id = 206 }, { id = 207 }, { id = 208 }
local bags = { [0] = inv, [8] = wardrobe }
vana.game.container = function (b) return bags[b] end
-- the server's own state, and what the game shows of it a moment later
local ON, SHOWS, S = {}, {}, { sent = {}, tp = 1000 }
for s, n in pairs(WORN) do ON[s] = n end
local function copy() for s = 0, 15 do SHOWS[s] = ON[s] end end; copy()
local function item(at) return at and I[bags[math.floor(at / 1000)][at % 1000].id] end
local LV = { [8] = 34, [7] = 75, [2] = 20 }
local function equip(index, slot, bag)
    if S.deaf or S.blocked == slot then return end
    if index == 0 then local sub = ON[1]; ON[slot] = nil; if slot == 0 and sub and not item(sub).shield_size then ON[1] = nil end return end
    local at = bag * 1000 + index
    if ON[slot] == at then return end
    for _, p in ipairs({ { 0, 1 }, { 11, 12 }, { 13, 14 } }) do if slot == p[1] and ON[p[2]] == at or slot == p[2] and ON[p[1]] == at then return end end
    local i = item(at)
    if bit.band(i.slots, bit.lshift(1, slot)) == 0 or bit.band(i.jobs, bit.lshift(1, JOB)) == 0 or i.level > LV[JOB] then return end
    local main = item(ON[0])
    if slot == 1 and not i.shield_size then if i.skill == 0 then if not main or main.skill ~= 7 then return end else return end end
    for s = 0, 15 do local o = item(ON[s]); if o and (o.takes and bit.band(o.takes, bit.lshift(1, slot)) ~= 0 or i.takes and bit.band(i.takes, bit.lshift(1, s)) ~= 0) then ON[s] = nil end end
    if slot == 0 and ON[1] then local g = item(ON[1]); if i.skill == 7 and g.shield_size or i.skill ~= 7 and not g.shield_size then ON[1] = nil end end
    if slot == 1 and i.shield_size and main and main.skill == 7 then ON[0] = nil end
    ON[slot] = at
    if slot <= 2 then S.tp = 0 end
end
local LAG, queue, clock = 0.3, {}, 0
vana.game.equipment = function () local e = {}; for s = 0, 15 do local at = SHOWS[s]; e[s] = { container = at and math.floor(at / 1000) or 0, index = at and at % 1000 or 0 } end return e end
vana.packets.inject = function (incoming, id, d)
    assert(not incoming); S.sent[#S.sent + 1] = id
    if id == 0x050 then assert(#d == 8); equip(d:byte(5), d:byte(6), d:byte(7))
    elseif id == 0x051 then
        assert(#d == 72, 'size ' .. #d); local n = d:byte(5); assert(n >= 1 and n <= 16)
        if not S.old then for i = 0, n - 1 do local at = 9 + i * 4; assert(d:byte(at + 1) <= 15 and bags[d:byte(at + 2)] and d:byte(at + 3) == 0); equip(d:byte(at), d:byte(at + 1), d:byte(at + 2)) end end
    elseif id ~= 0x053 then error('packet ' .. id) end
    local now = {}; for s = 0, 15 do now[s] = ON[s] end; queue[#queue + 1] = { at = clock + LAG, on = now }
end
local function wait(s) for _ = 1, math.ceil(s / 0.1 - 0.001) do clock = clock + 0.1; if queue.say then local m = queue.say; queue.say = nil; for _, f in ipairs(h.text_in) do f({ message = m, mode = 121 }) end end; while queue[1] and queue[1].at <= clock do local q = table.remove(queue, 1); for n = 0, 15 do SHOWS[n] = q.on[n] end end G.wait(0.1) end end
local function key(c) wait(0.2); local took; for _, f in ipairs(h.key_data) do took = f({ key = c, down = true }) or took end; for _, f in ipairs(h.key_data) do f({ key = c, down = false }) end; wait(0.1); return took end
local UP, DOWN, LEFT, RIGHT, OK, ESC = 0xC8, 0xD0, 0xCB, 0xCD, 0x1C, 0x01
local function cmd(c) return G.cmd({ command = c }) end
local function id(slot) local at = ON[slot]; return at and bags[math.floor(at / 1000)][at % 1000].id or 0 end
local function sends() local n = #S.sent; S.sent = {}; return n end
wait(3); assert(sends() == 0, 'nothing is sent by itself')
local TD = D.gearsets

if arg[3] then
    D.scale = 0.72
    cmd('/mist set save Damage'); equip(20, 1, 0); equip(1, 13, 8); equip(2, 14, 8); equip(4, 11, 8); equip(7, 15, 8); queue = {}; copy(); cmd('/mist set save Accuracy'); cmd('/mist set save Resting'); T.find('Resting').pieces.back = nil; T.for_job(T.find('Damage'), true)
    if arg[4] == 'auto' then A.known, A.mask = true, 1 end
    if arg[3] == 'equip' then G.win('menuwind', { 'Status', 'Equipment', 'Magic' }, 2); wait(1); FIRE('menuwind', 'select', 2); wait(0.3); FIRE('menuwind', 'up', 2); wait(1); assert(E.open.row == 9)
    else cmd('/mist sets'); wait(1); key(DOWN); key(UP); key(RIGHT); if arg[3] == 'pieces' then GP.open.item = 11; key(OK); key(DOWN) end; wait(1) end
    G.out('CUT'); G.frame(); return
end

-- save, change, and back in one go
cmd('/mist set save TP'); local tp = TD.jobs.DRK.list[1]; assert(tp.name == 'TP' and tp.pieces.main.id == 100 and tp.pieces.sub.id == 0 and tp.pieces.legs.id == 0 and tp.pieces.ring1.id == 109, 'all sixteen'); assert(T.is_on(tp) and sends() == 0)
equip(20, 1, 0); equip(23, 5, 0); equip(1, 13, 8); equip(2, 14, 8); equip(4, 11, 8); equip(5, 12, 8); equip(7, 15, 8); equip(0, 8, 0); copy()
assert(id(4) == 0 and id(5) == 203, 'the cloak takes the hat off'); cmd('/mist set save Cloak'); local cloak = T.find('cloak'); assert(cloak.pieces.head.id == 0 and cloak.pieces.ring2.extra == '4142' and cloak.pieces.ring1.extra == nil, 'the augment is kept')
S.tp = 1000; cmd('/mist set TP'); assert(#S.sent == 2 and S.sent[1] == 0x051, 'off, then on'); wait(4); assert(T.is_on(tp) and id(4) == 106 and id(5) == 103 and id(13) == 109 and id(14) == 0 and id(11) == 0 and id(1) == 0 and id(8) == 107); assert(sends() == 2, 'nothing twice'); assert(S.tp == 1000, 'the same weapon keeps its TP')
cmd('/mist set cloak'); wait(4); assert(T.is_on(cloak) and id(4) == 0 and id(1) == 200 and ON[13] == 8001 and ON[14] == 8002 and ON[11] ~= ON[12] and id(12) == 206, 'two earrings of a kind, each its own'); sends()
cmd('/mist set cloak'); wait(3); assert(sends() == 0, 'on already: nothing sent')
-- rings that change places, the plain and the augmented one told apart
local swap = T.copy(cloak); T.rename(swap, 'Swap'); swap.pieces.ring1, swap.pieces.ring2 = swap.pieces.ring2, swap.pieces.ring1
cmd('/mist set swap'); wait(4); assert(ON[13] == 8002 and ON[14] == 8001, 'changed places')
-- fast macros: the last one counts, though the game doesn't show the first yet
LAG = 0.8; for _ = 1, 4 do cmd('/mist set tp'); wait(0.2); cmd('/mist set cloak'); wait(0.2) end; wait(5); assert(T.is_on(cloak) and id(5) == 203 and ON[13] == 8001, 'the last one'); cmd('/mist set cloak'); wait(0.1); cmd('/mist set tp'); wait(5); assert(T.is_on(tp)); LAG = 0.3
-- another weapon: a scythe with its grip, a sword with its shield, both ways
equip(21, 0, 0); equip(22, 1, 0); copy(); assert(id(0) == 201 and id(1) == 202); cmd('/mist set save Sword'); local sword = T.find('sword')
cmd('/mist set cloak'); wait(4); assert(T.is_on(cloak) and id(0) == 100 and id(1) == 200, 'two hands'); cmd('/mist set sword'); wait(4); assert(T.is_on(sword) and id(1) == 202, 'and back'); cmd('/mist set tp'); wait(4); assert(id(1) == 0 and T.is_on(tp))
local grip = T.copy(tp); T.rename(grip, 'Grip'); grip.pieces.main, grip.pieces.sub = { id = 101 }, { id = 200 }; cmd('/mist set cloak'); wait(4); cmd('/mist set grip'); wait(4); assert(id(0) == 101 and id(1) == 200, 'the grip stays with another scythe')
-- a server that doesn't know the packet for all at once: piece by piece
S.old = true; cmd('/mist set tp'); wait(1); assert(not T.is_on(tp)); wait(4); assert(T.is_on(tp), 'one by one'); S.old = nil
-- pieces that are gone, too high, or refused: named, and the rest goes on
local held = wardrobe[1]; wardrobe[1] = nil; S.said = nil; local why = T.wear(cloak); assert(why and why:find('Not with you: Sniper', 1, true), why); wait(4); assert(id(5) == 203 and ON[14] == 8002 and id(13) == 109, 'the rest goes on, that slot stays'); wardrobe[1] = held
cmd('/mist set tp'); wait(4); wardrobe[2] = { id = 204, extra = 'CD' }; assert(not T.wear(cloak)); wait(4); assert(ON[13] == 8001 and ON[14] == 8002, 'its data changed: still the one'); wardrobe[2] = { id = 204, extra = AUG }
tp.pieces.main = { id = 102 }; why = T.wear(tp); assert(why:find('You can\'t wear this now: Death Scythe', 1, true)); wait(4); assert(id(0) == 100 and id(5) == 103); tp.pieces.main = { id = 100 }
S.blocked = 5; T.wear(cloak); wait(5); assert(T.note and T.note.text:find('would not change: Ember Cloak', 1, true), T.note and T.note.text); S.blocked = nil; sends(); wait(10); assert(sends() == 0, 'and it stops trying')
-- as it is
cloak.pieces.back = nil; T.wear(tp); wait(4); equip(7, 15, 8); copy(); T.wear(cloak); wait(4); assert(id(15) == 208); equip(0, 15, 0); copy(); T.wear(cloak); wait(4); assert(id(15) == 0 and T.is_on(cloak), 'left alone either way')
-- jobs: each its own, one goes on by itself
T.for_job(tp, true); JOB = 7; wait(5); assert(T.mine().list[1] == nil and not T.find('tp')); why = T.command('tp'); assert(why:find('no gear set called') and why:find('PLD')); cmd('/mist set save TP'); assert(#TD.jobs.PLD.list == 1 and #TD.jobs.DRK.list == 5)
sends(); wait(5); assert(sends() == 0); JOB = 8; wait(2); assert(sends() == 0, 'not at once'); wait(5); assert(T.is_on(tp), 'by itself'); JOB = 7; wait(5); JOB = 8; wait(1); cmd('/mist set sword'); wait(6); assert(T.is_on(sword), 'your own pick wins')
-- auto-gear: the set's slots are locked one at a time, and its own choice unlocks them
local run, said = vana.chat.run, {}; vana.chat.run = function (c, ...) if c:find('autogear') then said[#said + 1] = c; local w, s = c:match('mg(u?n?lock) (%w+)'); if w then for n = 0, 15 do if ({ [0] = 'main', 'sub', 'range', 'ammo', 'head', 'body', 'hands', 'legs', 'feet', 'neck', 'waist', 'ear1', 'ear2', 'ring1', 'ring2', 'back' })[n] == s then SRV = w == 'lock' and bit.bor(SRV, bit.lshift(1, n)) or bit.band(SRV, bit.bnot(bit.lshift(1, n))) end end end; if c:find(' mg') then queue.say = '[MG:A]0|' .. SRV end return true end return run(c, ...) end
A.known, A.mask, SRV = true, 1, 1; cmd('/mist set cloak'); wait(1); assert(#said == 0, 'not while it goes on'); wait(12); assert(SRV == 0xFFFF - 0x8000 and T.is_on(cloak), 'every slot of the set but the back: ' .. SRV); assert(said[#said] == '/say !autogear mg'); local n = #said; assert(n == 15, 'one line each: ' .. n)
cmd('/mist set sword'); wait(6); assert(SRV == 0xFFFF and #said == n + 2, 'only what is new'); cmd('/mist sets'); wait(1); assert(GP.open); GP.open.row = 1; key(OK); assert(SRV == 0xFFFF, 'asks first'); key(OK); wait(8); assert(SRV == 0 and said[#said] == '/say !autogear now'); key(ESC)
TD.lock = false; n = #said; cmd('/mist set tp'); wait(6); assert(#said == n, 'the switch'); TD.lock = true; A.known, A.mask = nil, nil; vana.chat.run = run
-- the page, with the keys
assert(cmd('/mist sets') and GP.open and CAM.on); wait(0.5); assert(GP.chosen() == tp, 'on the one you wear'); key(DOWN); assert(GP.chosen() == cloak); key(OK); wait(4); assert(T.is_on(cloak) and GP.open)
key(RIGHT); assert(GP.open.side); GP.open.item = 9; key(OK); local list = GP.open.list; local at = {}; for i, e in ipairs(list) do at[e.name] = i end; assert(at['Leave it as it is'] == 1 and at.Nothing == 2 and at['Magna Jerkin'] and not at['White Robe'] and list[GP.open.at].id == 203, 'what fits')
GP.open.at = at['Magna Jerkin']; wait(0.2); key(OK); wait(4); assert(cloak.pieces.body.id == 103 and id(5) == 103 and not GP.open.list, 'you wear it, so it changes on you too')
GP.open.item = 12; key(OK); local rings = 0; for _, e in ipairs(GP.open.list) do if e.id == 204 then rings = rings + 1 end end; assert(rings == 2, 'worn elsewhere or not, plain and augmented'); key(ESC); key(ESC); assert(not GP.open.side)
T.wear(tp); wait(4); GP.open.row = 2; key(RIGHT); GP.open.item = 9; key(OK); GP.open.at = 2; key(OK); wait(3); assert(cloak.pieces.body.id == 0 and T.is_on(tp), 'not worn: only the set changes')
GP.open.item = 17; key(OK); assert(not T.is_on(cloak)); key(OK); assert(T.is_on(cloak), 'saved over'); GP.open.item = 18; key(OK); assert(T.mine().auto == 'Cloak')
GP.open.item = 19; key(OK); assert(GP.open.type and key(0x10)); UI.typed = 'Night "cloak"'; wait(0.3); assert(cloak.name == 'Night cloak' and T.mine().auto == 'Night cloak', cloak.name); assert(not T.rename(cloak, 'tp') and not T.rename(cloak, 'list') and not T.rename(cloak, 'save me') and not T.rename(cloak, ' '))
n = #T.mine().list; GP.open.item = 20; key(OK); assert(#T.mine().list == n + 1 and GP.chosen().name == 'Night cloak 1'); GP.open.item = 21; key(OK); assert(#T.mine().list == n + 1); key(OK); assert(#T.mine().list == n, 'deleted')
JOB = 7; wait(1); assert(GP.open and not GP.open.list and #T.mine().list == 1, 'a job change with it open'); JOB = 8; wait(6); key(ESC); key(ESC); if GP.open then key(ESC) end; assert(not GP.open and not CAM.on)
-- the mouse: the first click on a piece shows it, the second takes it
cmd('/mist sets'); wait(1); local kk = math.max(0.72, math.min(1, D.scale * 1.2)); local top = math.max(112 * kk, (1080 - (21 * 38 + 58) * kk) / 2)
local function click(x, y) UI.over, UI.button, UI.click = 'Mistglass gear sets', 0, { x, y }; G.frame(); UI.click = nil; G.frame(); UI.over = nil; wait(0.5) end
click(1920 * 0.045 + 100, top + (22 + 48 * 0.5) * kk); wait(4); assert(T.is_on(tp), 'worn with a click'); click(1920 * 0.955 - 100, top + (22 + 38 * 8.5) * kk); assert(GP.open.list and GP.open.item == 9); click(1920 * 0.045 + 100, top + (22 + 48 * 1.5) * kk); assert(tp.pieces.body.id == 103 and GP.open.at == 2); click(1920 * 0.045 + 100, top + (22 + 48 * 1.5) * kk); assert(tp.pieces.body.id == 0); wait(3); assert(id(5) == 0)
for _ = 1, 30 do T.new() end; assert(#T.mine().list == T.MOST); while #T.mine().list > 3 do T.drop(T.mine().list[4]) end; cmd('/mist squad'); assert(not GP.open); require('mist.squad').close()
-- the ways in: the equipment screen's buttons, the hotbar, the settings
G.win('menuwind', { 'Status', 'Equipment', 'Magic' }, 2); wait(1); FIRE('menuwind', 'select', 2); wait(0.3); FIRE('menuwind', 'up', 2); wait(0.2); assert(E.open.row == 9 and E.open.side == 1); wait(0.5); FIRE('menuwind', 'select', 2); assert(GP.open and not E.open and CAM.on, 'the button'); wait(0.5); WIN = {}; key(ESC); assert(not GP.open)
HB.edit(1); local t = HB.pick.pages[1]; for i, r in ipairs(t.rows) do if r[2] == 'gearsets' then t.at = i end end; wait(0.3); HB.act('select'); assert(#HB.pick.pages == 2 and HB.pick.pages[2].rows[1][2] == '/mist set TP'); HB.act('select'); assert(not HB.pick); wait(0.5)
OPENPAGE('gearsets'); wait(0.3); C.sets(); assert(GP.open and not C.open[1]); cmd('/mist sets'); assert(not GP.open)
require('mist.layout').reset(D); assert(#D.gearsets.jobs.DRK.list == 3, 'a reset keeps them'); for _, c in ipairs({ 'list', 'nobody', 'save list', 'save' }) do assert(cmd('/mist set ' .. c)) end
local a = REAL(); for _ = 1, 200 do T.tick(T.st) end; local ms = (REAL() - a) / 200 * 1000; io.stderr:write(('gear sets: %.4f ms a frame\n'):format(ms)); assert(ms < 0.5); io.stderr:write('GEAR SETS PASSED\n')
