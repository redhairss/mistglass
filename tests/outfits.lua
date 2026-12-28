-- Outfits, against a pretend server that keeps a look the way the real one does (LandSandBoat's 0x053_lockstyle.cpp and
-- charutils.cpp). usage: luajit tests/mock.lua addon/mistglass outfits [page | pieces | equip: draws it for render.py]
local G = OUTFITS
local h, D, I = G.h, G.store.data, vana.gamedata.items
local O, OP, E, C = require('mist.outfits'), require('mist.outfitpage'), require('mist.equip'), require('mist.config')
G.kit(); JOB = 8
for id, n in pairs({ [7] = 'PLD', [2] = 'MNK', [9] = 'BST' }) do vana.gamedata.jobs[id] = { name = n, short = n } end
local LEVEL = { [8] = 34, [1] = 17, [7] = 75, [2] = 20 }
vana.game.jobs = function () local t = {}; for j = 0, 22 do t[j] = { level = LEVEL[j] or 0, master_level = 0 } end return t end
-- skills: 7 scythe, 26 crossbow; more in the safe: relic for PLD, a scythe too good for you, a cloak, a mithra-only piece
I[100].skill, I[101].skill, I[102].skill, I[108].skill = 7, 7, 7, 26
G.gear(200, 'Valor Coronet', 16, 75, {}, nil, nil, 128); G.gear(201, 'Valor Surcoat', 32, 75, {}, nil, nil, 128); G.gear(202, 'Valor Gauntlets', 64, 75, {}, nil, nil, 128); G.gear(203, 'Valor Breeches', 128, 75, {}, nil, nil, 128)
G.gear(204, 'Valor Leggings', 256, 75, {}, nil, nil, 128); G.gear(205, 'Beast Jackcoat', 32, 1, {}, nil, nil, 512); G.gear(206, 'Mithran Vest', 32, 1); I[206].races = 128; G.gear(207, 'Great Axe', 1, 10, {}, 40, 500); I[207].skill = 6; G.gear(208, 'Bin Hat', 16, 1)
for id = 200, 208 do I[id].description = I[id].name .. '. DEF:40 HP+30' end
local inv, safe, bin = vana.game.container(0), { capacity = 81 }, { capacity = 11, [1] = { id = 208 } }
for n, id in ipairs({ 200, 201, 202, 203, 204, 205, 206, 207 }) do safe[n] = { id = id, count = 1 } end
vana.game.container = function (b) if NOBAGS and b ~= 0 then return nil end return b == 0 and inv or b == 1 and safe or b == 17 and bin or nil end
local S = { locked = false, style = {}, look = {}, told = 0 }
local function mine(slot) local n = WORN[slot]; return n and inv[n] and inv[n].id or 0 end
local function has(id) for _, b in ipairs({ inv, safe }) do for n = 1, 80 do if b[n] and b[n].id == id then return true end end end end
local function any(i) for j, l in pairs(LEVEL) do if l > 0 and bit.band(i.jobs, bit.lshift(1, j)) ~= 0 and i.level <= l then return true end end end
local function same(a, b) return a and b and I[a] and I[b] and I[a].skill and I[a].skill == I[b].skill end
local function see(slot) if not S.locked then return mine(slot) end return S.look[slot] end
function S.take(d)
    assert(#d == 136, 'size ' .. #d); S.told = S.told + 1
    local count, mode = d:byte(5), d:byte(6)
    if mode == 0 then S.locked = false; return end
    assert(mode == 3 and count <= 16)
    S.locked = true
    for s = 0, 8 do S.style[s] = mine(s); S.look[s] = mine(s) end
    local bad = {}
    for n = 0, count - 1 do
        local at = 9 + n * 8
        local slot, id = d:byte(at + 1), d:byte(at + 4) + d:byte(at + 5) * 256
        assert(slot <= 8 and slot ~= 3)
        local i = I[id]
        if not i or bit.band(i.slots, bit.lshift(1, slot)) == 0 then id = 0
        elseif not has(id) or not any(i) or REFUSE == id or slot <= 2 and not same(id, mine(slot)) then bad[#bad + 1] = id; id = 0 end
        S.style[slot] = id
    end
    for s = 0, 8 do if s >= 4 then S.look[s] = S.style[s] elseif same(S.style[s], mine(s)) then S.look[s] = S.style[s] else S.look[s] = mine(s) end end
    if #bad > 0 then
        local t = { '\0\0\0\0', string.char(#bad), '\0\0\0' }; for n = 1, 16 do local id = bad[n] or 0; t[#t + 1] = string.char(id % 256, math.floor(id / 256)) end
        S.reply = table.concat(t)
    end
end
local gear_in = vana.packets.inject
vana.packets.inject = function (incoming, id, d) if id == 0x053 then assert(not incoming); S.take(d); for _, f in ipairs(h.packet_out) do f({ id = id, data = d, injected = true }) end else gear_in(incoming, id, d) end end
local function wait(s) local step = s > 2 and 0.3 or 0.1; for _ = 1, math.ceil(s / step - 0.001) do G.wait(step); if S.reply then local r = S.reply; S.reply = nil; for _, f in ipairs(h.packet_in) do f({ id = 0x11C, data = r }) end end end end
local function job(j) JOB = j; S.locked = false end                      -- (as the server does)
local function key(c) wait(0.2); local took; for _, f in ipairs(h.key_data) do took = f({ key = c, down = true }) or took end; for _, f in ipairs(h.key_data) do f({ key = c, down = false }) end; wait(0.1); return took end
local UP, DOWN, LEFT, RIGHT, OK, ESC = 0xC8, 0xD0, 0xCB, 0xCD, 0x1C, 0x01
local function cmd(c) return G.cmd({ command = c }) end
local T = D.outfits
local tick, spent, ticks = O.tick, 0, 0; O.tick = function (st) local a = REAL(); tick(st); spent, ticks = spent + REAL() - a, ticks + 1 end
wait(30); assert(S.told == 0 and not S.locked, 'nothing is told without an outfit'); assert(not key(ESC), 'Escape is the game\'s')

if arg[3] then
    D.scale = 0.72
    cmd('/mist outfit save Casual'); local o = O.new('Full Relic'); o.pieces = { head = 200, body = 201, hands = 202, legs = 203, feet = 204, main = 101 }; O.new('Bare head').pieces.head = 0; T.jobs = { DRK = 'Full Relic', PLD = 'Full Relic', MNK = 'Casual' }; O.wear(o)
    if arg[3] == 'equip' then G.win('menuwind', { 'Status', 'Equipment', 'Magic' }, 2); wait(1); FIRE('menuwind', 'select', 2); wait(0.3); FIRE('menuwind', 'up', 2); wait(1); assert(E.open.row == 9)
    else cmd('/mist outfits'); wait(1); key(RIGHT); key(DOWN); if arg[3] == 'pieces' then key(OK) end; wait(1) end
    G.out('CUT'); G.frame(); return
end

-- a new one from what you wear, with the keys
assert(cmd('/mist outfits') and OP.open and CAM.on, 'opens, the camera comes round'); wait(0.5)
assert(key(DOWN) and OP.open.row == 2, 'our key'); key(OK); assert(#T.list == 1 and T.on == 'Outfit 1' and OP.open.side, 'made'); wait(1)
local o = T.list[1]; assert(o.pieces.head == 106 and o.pieces.body == 103 + 0 or o.pieces.body == 103, 'body ' .. tostring(o.pieces.body)); assert(o.pieces.legs == 0 and o.pieces.main == nil, 'no legs shown, your own weapon')
assert(S.locked and see(4) == 106 and see(7) == 0 and see(0) == 100 and S.told == 1, 'told once: ' .. S.told)
-- a relic body from the safe; the list says what can be shown
key(DOWN); key(OK); local list = OP.open.list; local names = {}; for n, e in ipairs(list) do names[e.name] = n end
assert(names['My own gear'] == 1 and names.Nothing == 2 and names['Valor Surcoat'] and names['Magna Jerkin'] and not names['Beast Jackcoat'] and not names['Mithran Vest'], 'any job of yours, your race')
OP.open.at = names['Valor Surcoat']; key(OK); wait(0.6); assert(see(5) == 201 and mine(5) ~= 201 and OP.open.list, 'seen at once, the list stays'); assert(o.pieces.body == 201)
OP.open.at = 1; key(OK); wait(0.6); assert(o.pieces.body == nil and see(5) == mine(5), 'your own again'); OP.open.at = names['Valor Surcoat']; key(OK); key(ESC); assert(not OP.open.list and OP.open.side, 'back')
key(UP); key(OK); for n, e in ipairs(OP.open.list) do assert(e.name ~= 'Bin Hat', 'not from the Recycle Bin'); if e.name == 'Nothing' then OP.open.at = n end end; key(OK); wait(0.6); assert(see(4) == 0 and mine(4) == 106, 'no hat'); key(ESC)
-- weapons: only of the kind you hold
OP.open.item = 6; key(OK); names = {}; for n, e in ipairs(OP.open.list) do names[e.name] = n end; assert(names['Brass Zaghnal'] and not names['Great Axe'] and not names['Death Scythe'] and not names.Nothing); OP.open.at = names['Brass Zaghnal']; key(OK); key(ESC); wait(0.6); assert(see(0) == 101, 'another scythe')
key(ESC); assert(not OP.open.side); key(ESC); assert(not OP.open and not CAM.on, 'closed, the camera goes back'); assert(not key(ESC))
-- gear changes: what is locked stays, your own pieces follow, quick swaps are not told
o.pieces.feet = nil; O.now(); wait(1); local n = S.told; assert(see(8) == 107)
WORN[5] = nil; wait(4); assert(S.told == n and see(5) == 201, 'under the look'); WORN[5] = 4
WORN[8] = nil; wait(1); WORN[8] = 8; wait(4); assert(S.told == n, 'a quick swap'); WORN[8] = nil; wait(4); assert(S.told == n + 1 and see(8) == 0, 'your own feet follow'); WORN[8] = 8; wait(4)
inv[20] = { id = 207 }; n = S.told; WORN[0] = 20; wait(4); assert(see(0) == 207 and S.told == n + 1, 'another kind of weapon shows itself'); WORN[0] = 1; wait(4); assert(see(0) == 101, 'and the scythe looks like the other one again')
wait(60); n = S.told; wait(60); assert(S.told == n, 'nothing told while nothing changes')
-- jobs
cmd('/mist outfit save Relic'); wait(1); assert(T.on == 'Relic' and #T.list == 2); O.for_job(O.find('Outfit 1'), true); assert(T.jobs.DRK == 'Outfit 1')
job(7); wait(1); assert(not S.locked); wait(4); assert(S.locked and T.on == 'Relic', 'kept on'); job(8); wait(5); assert(T.on == 'Outfit 1' and S.locked and see(5) == 201, 'the job\'s own')
T.keep = false; job(7); wait(6); assert(T.on == '' and not S.locked, 'not kept'); job(8); wait(5); assert(T.on == 'Outfit 1', 'its own either way'); T.keep = true
local function game(mode) for _, f in ipairs(h.packet_out) do f({ id = 0x053, data = '\0\0\0\0\0' .. string.char(mode) .. ('\0'):rep(130), injected = false }) end end
game(0); JOB = 7; S.locked = false; wait(6); assert(T.on == 'Outfit 1' and S.locked, 'a job change the game reports first'); JOB = 8; S.locked = false; wait(1); game(0); wait(6); assert(T.on == 'Outfit 1' and S.locked, 'or after')
game(1); wait(1); assert(T.on == 'Outfit 1', 'the game asking to go on changes nothing'); game(0); S.locked = false; wait(10); assert(T.on == '' and not S.locked, '/lockstyle off is yours'); cmd('/mist outfit outfit 1'); wait(1); assert(S.locked); n = S.told; game(3); wait(10); assert(T.on == '' and S.told == n, '/lockstyleset too')
-- a new area: told again once its bags are there; a piece you no longer have shows your own
cmd('/mist outfit Outfit 1'); wait(30); n = S.told; NOBAGS = true; for i = 1, 6 do G.party.members[i].zone = 108 end; wait(8); assert(S.told == n, 'the safe is still on its way'); NOBAGS = nil; wait(3); assert(S.told == n + 1 and see(5) == 201, 'told again')
wait(20); safe[2] = nil; wait(4); assert(see(5) == mine(5) and o.pieces.body == 201, 'sold: your own shows, the outfit keeps it'); safe[2] = { id = 201 }; wait(4); assert(see(5) == 201, 'and back')
REFUSE = 201; O.now(); wait(3); assert(see(5) == mine(5) and O.note.text:find('Valor Surcoat', 1, true), 'refused: your own gear, not bare'); n = S.told; wait(10); assert(S.told == n); REFUSE = nil; cmd('/mist outfit Outfit 1'); wait(1); assert(see(5) == 201)
-- names
local a, why = O.rename(o, 'relic'); assert(not a and why:find('already')); assert(not O.rename(o, '  ') and not O.rename(o, 'off')); assert(O.rename(o, ' Full   Relic ') == 'Full Relic' and T.on == 'Full Relic' and T.jobs.DRK == 'Full Relic')
cmd('/mist outfits'); wait(0.5); assert(OP.open.row == 2, 'on the one you have on'); key(RIGHT); OP.open.item = 10; key(OK); assert(OP.open.type and key(0x10), 'typing stays here'); UI.typed = 'Knight'; wait(0.3); assert(o.name == 'Knight' and T.on == 'Knight' and not OP.open.type and OP.open, 'renamed')
OP.open.item = 10; key(OK); UI.letter = 'x'; wait(0.1); key(ESC); assert(OP.open and not OP.open.type and o.name == 'Knight', 'Escape leaves the name')
OP.open.item = 11; key(OK); assert(#T.list == 3 and T.on == 'Knight 1' and T.list[3].pieces.body == 201 and T.list[3].pieces ~= o.pieces, 'a copy'); OP.open.item = 9; key(OK); assert(T.jobs.DRK == 'Knight 1'); key(OK); assert(T.jobs.DRK == nil)
OP.open.item = 12; key(OK); assert(#T.list == 3, 'asks first'); key(OK); assert(#T.list == 2 and T.on == '' and not S.locked, 'deleted, your gear shows')
-- the mouse
local function click(x, y) UI.over, UI.button, UI.click = 'Mistglass outfits', 0, { x, y }; G.frame(); UI.click = nil; G.frame(); UI.over = nil; wait(0.5) end
local kk = 1080 / 1080 * math.max(0.72, math.min(1.15, D.scale * 1.2)); local top = math.max(80 * kk, (1080 - (8 * 58 + 4 * 42 + 60) * kk) / 2)
OP.open.row = 1; click(1920 * 0.045 + 100, top + (22 + 48 * 1.5) * kk); assert(T.on == 'Knight', 'worn with a click'); click(1920 * 0.955 - 100, top + (22 + 58 * 1.5) * kk); assert(OP.open.list and OP.open.item == 2, 'a slot'); click(1920 * 0.045 + 100, top + (22 + 48 * 1.5) * kk); assert(o.pieces.body == 0 and see(5) == 0, 'a piece'); cmd('/mist outfits'); assert(not OP.open)
for _ = 1, 40 do O.new() end; assert(#T.list == O.MOST); cmd('/mist outfits'); wait(1); for _ = 1, 33 do key(DOWN) end; OP.open.row = #T.list + 2; key(OK); assert(#T.list == O.MOST and O.note.text:find('room')); key(ESC); while #T.list > 2 do O.drop(T.list[3]) end
-- the way in from the equipment screen, and the settings
G.win('menuwind', { 'Status', 'Equipment', 'Magic' }, 2); wait(1); FIRE('menuwind', 'select', 2); wait(0.3); assert(E.open); FIRE('menuwind', 'up', 2); assert(E.open.row == 9); wait(0.2); FIRE('menuwind', 'left', 2); FIRE('menuwind', 'select', 2); assert(OP.open and not E.open and CAM.on, 'the button'); wait(0.5); key(ESC); assert(not OP.open); WIN = {}
OPENPAGE('outfits'); wait(0.2); PRESS('outfits.keep', G.frame); assert(T.keep == false); PRESS('outfits.keep', G.frame); C.outfits(); assert(OP.open and not C.open[1]); cmd('/mist squad'); assert(not OP.open); require('mist.squad').close()
require('mist.layout').reset(D); assert(#D.outfits.list == 2, 'a reset keeps them'); for _, c in ipairs({ 'off', 'list', 'nobody', 'save list' }) do assert(cmd('/mist outfit ' .. c)) end
io.stderr:write(('outfits: %.4f ms a frame\n'):format(spent / ticks * 1000)); assert(spent / ticks < 0.0005, 'too slow'); io.stderr:write('OUTFITS PASSED\n')
