-- Ex gear in a trade with your own squad mate. usage: luajit tests/mock.lua addon/mistglass give [picture [row]]
local G = QOL
local h, D, party = G.h, G.store.data, G.party
local GD = os.getenv('XIFOREVER') .. '/VanaCore/addons/vanacore/libs/gamedata/'
local GV, Z, SQ, L, MK = require('mist.give'), require('mist.slots'), require('mist.squad'), require('mist.lib'), require('mist.chat')
local seen = {}
local function look() seen = {}; G.out(function (k, _, _, _, _, _, t) if k == 'TXT' then seen[tostring(t)] = true end end); G.frame(); G.out(function () end); return seen end
local function has(part) for t in pairs(seen) do if t:find(part, 1, true) then return t end end end
local function go(n, sec) for _ = 1, n or 2 do G.wait(sec or 0.06) end end
local function fire(name, e) local r; for _, f in ipairs(h[name] or {}) do r = f(e) or r end return r end
local function le(n, size) local t = {}; for i = 1, size do t[i] = string.char(n % 256); n = math.floor(n / 256) end return table.concat(t) end
local items = {}; for n = 0, 15 do local ok, t = pcall(dofile, GD .. 'items_' .. n .. '.lua'); if ok then for i, v in pairs(t) do items[i] = v end end end
-- (real entries: Ex gear, Ciphers, an Ex item to use, an Ex thing)
vana.gamedata.items = items; for id in pairs({ [10256] = 1, [10112] = 1, [10126] = 1, [4202] = 1, [1572] = 1 }) do Z.know(id) end
local wing = 4202
local ROWS = { { 17043, 'Bronze Hammer' }, { 10112, 'Cipher: Zeid' }, { 10256, 'Marine Gilet' }, { wing, 'Daedalus Wing' }, { 1572, 'Ornate Fragment' }, { 10126, 'Cipher: Aldo' } }
for i, v in pairs(items) do if v.name == ROWS[1][2] then ROWS[1][1] = i; Z.know(i) end end
local bag, worn = { [0] = { id = 65535, count = 5 }, capacity = 81 }, {}
for n, r in ipairs(ROWS) do bag[n + 20] = { id = r[1], count = 1, index = n + 20, flags = 0, price = 0 } end
vana.game.container = function (b) if b == 0 then return bag end end
vana.game.equipment = function () return worn end
local sent, pressed = {}, {}
vana.packets.inject = function (incoming, id, data) assert(not incoming); sent[#sent + 1] = { id, data }; fire('packet_out', { id = id, data = data, injected = true }) end
vana.gameui.press = function (w, row, event) pressed[#pressed + 1] = { w, row, event }; return true end
local function trade(at, focused) return setmetatable({ cursor = at or 1, focused = focused }, { __index = G.GAME.trade }) end
local function list(at, focused)
    local w = setmetatable({ cursor = at, focused = focused ~= false, lines = {}, pictures = {} }, { __index = G.GAME.inventor })
    for n, r in ipairs(G.GAME.inventor.rows) do if ROWS[n] then w.lines[n] = { text = ROWS[n][2], x = 37, y = r.y, w = #ROWS[n][2] * 6.5, h = 14 }; w.pictures[n] = { name = 'menu    itemslot', x = 19, y = r.y - 1, w = 16, h = 16 } end end
    return w
end
local MATE, OTHER = 0x00F425C2, 0x00000777
local function result(kind, who) fire('packet_in', { id = 0x022, data = '\34\8\0\0' .. le(who or MATE, 4) .. le(kind, 4) .. le(0x404, 2) .. '\0\0' }) end
local function mine(slot, id, n, index) fire('packet_in', { id = 0x025, data = '\37\6\0\0' .. le(n, 4) .. le(id, 2) .. string.char(slot, index or 0) }) end
local function confirm() local r = fire('dinput_button', { button = 49, state = 128 }); fire('dinput_button', { button = 49, state = 0 }); return r end
D.menu.npc = true; go(3); SQ.answered, SQ.recs, SQ.mates = true, { [MATE] = { id = MATE, name = 'Aldric' } }, {}
local function open(at, slot) WIN = { trade = trade(slot or 1, false), gift = G.GAME.gift, inventor = list(at) }; go(4) end
if arg[3] == 'picture' then result(0); open(tonumber(arg[4]) or 3); go(30); G.out(G.out0); G.out0('CUT'); G.frame(); return end

-- with a squad mate -------------------------------------------------------------------------------------------------------------
result(0); open(3); look(); assert(GV.on and has('your own squad mate can take it'), 'Ex gear')
assert(confirm() and #sent == 1 and sent[1][1] == 0x034 and sent[1][2] == '\0\0\0\0' .. le(1, 4) .. le(10256, 2) .. string.char(23, 1), 'offered: one, from bag place 23, to place 1')
confirm(); go(3, 0.2); assert(#sent == 1, 'not twice while the server thinks'); mine(1, 10256, 1, 23); go(2)
assert(pressed[1] and pressed[1][1] == 'inventor' and pressed[1][3] ~= nil and #pressed == 1, 'back to the slots'); assert(Z.mine[1].id == 10256 and Z.ids.trade[1] == 10256)
WIN = { trade = trade(1, true), gift = G.GAME.gift, inventor = list(3, false) }; go(3); look(); assert(has('Marine Gilet')); assert(not confirm(), 'the slots are the game\'s')
-- the same one again, and the next place
open(3, 2); confirm(); go(2); assert(#sent == 1); look(); assert(has('wearing it, or it is in use'))
open(4, 2); look(); assert(has('the server decides')); confirm(); assert(#sent == 2 and sent[2][2]:byte(11) == 24 and sent[2][2]:byte(12) == 2)
mine(2, 0, 0); go(2); look(); assert(has('Not taken') and #pressed == 1, 'refused: said, and the list stays'); go(3, 3); look(); assert(has('the server decides'), 'it may be tried again')
confirm(); go(1, 3); go(2); look(); assert(has('did not answer') and #sent == 3)
-- what can't go
go(3, 3); local n = #sent
open(2, 2); look(); assert(has('can\'t use a Cipher')); assert(confirm(), 'kept from the game'); go(3, 0.3); assert(#sent == n, 'a Cipher is never offered')
open(5, 2); look(); assert(has('this can\'t be traded')); confirm(); assert(#sent == n)
open(1, 2); look(); assert(GV.on and not has('Ex') and not has('squad mate can')); assert(not confirm() and #sent == n, 'an ordinary item is the game\'s business')
-- held over from the slots: not a choice
WIN = { trade = trade(3, true), gift = G.GAME.gift }; go(3); WIN = { trade = trade(3, false), gift = G.GAME.gift, inventor = list(3) }; G.wait(0.01); G.wait(0.01); confirm(); assert(#sent == n)
-- worn, locked or for sale
Z.mine = {}; open(3, 3); worn = { [5] = { container = 0, index = 23 } }; go(2); confirm(); assert(#sent == n); worn = {}; bag[23].flags = 5; go(1, 7); confirm(); assert(#sent == n); bag[23].flags, bag[23].price = 0, 100; go(1, 7); confirm(); assert(#sent == n); bag[23].price = 0
-- chosen in a way we don't hear: after a moment, unless the game sent it itself
go(1, 7); local function native() for _, t in ipairs(TRIGGERS or {}) do t() end end
GV.chosen = os.clock(); go(3, 0.1); assert(#sent == n); go(2, 0.3); assert(#sent == n + 1, 'picked up'); mine(3, 0, 0); go(1, 7)
GV.chosen = os.clock(); fire('packet_out', { id = 0x034, data = ('\0'):rep(12) }); go(3, 0.4); assert(#sent == n + 1, 'the game sent it')
-- an OK keeps it, taking it out or the end forgets it
confirm(); mine(3, 10256, 1, 23); assert(Z.mine[3]); result(2); assert(Z.mine[3] and GV.with, 'an OK'); mine(3, 0, 0); assert(not Z.mine[3] and not Z.ids.trade[3], 'taken out')
result(9); assert(not GV.with and next(Z.mine) == nil, 'done'); go(2); assert(not GV.on)
-- with a real player, and with the switch off: nothing of ours -------------------------------------------------------------------
n = #sent; result(0, OTHER); open(3); look(); assert(not GV.on and not has('squad mate')); assert(not confirm()); go(3, 0.4); assert(#sent == n, 'a real player: nothing'); open(2); look(); assert(not has('Cipher can') and not has('can\'t use'))
result(1, OTHER); result(0); D.menu.give = false; open(3); look(); assert(not GV.on and not confirm() and #sent == n, 'switched off'); D.menu.give = true
-- who your squad mates are isn't known yet: asked once, only where squads were seen
result(1); WIN = {}; go(3); SQ.answered, SQ.recs = false, {}; local asked = 0; local was = SQ.ask_panel; SQ.ask_panel = function () asked = asked + 1 end
D.squad.seen = false; result(0); open(3); assert(asked == 0 and not GV.on, 'never on another server'); D.squad.seen = true; go(5); assert(asked == 1, 'once'); SQ.ask_panel = was
SQ.answered, SQ.recs = true, { [MATE] = { id = MATE, name = 'Aldric' } }; go(2); assert(GV.on)
fire('packet_in', { id = 0x022, data = '\34' }); fire('packet_in', { id = 0x025, data = '' }); mine(0, 65535, 5); mine(9, 1, 1)
for _, l in ipairs(MK.lines) do assert(not l.text:find(' stopped: '), l.text) end
do      -- every line fits in two rows of the list, as it's drawn
    local f = io.open(arg[1] .. '/mist/give.lua'):read('*a'); local n = 0
    for t in (f:gsub("\\'", '\1')):gmatch("'([^'\n]+)'") do t = t:gsub('\1', "'"); if t:find('%a %a') and t:find('[%.%?]$') then n = n + 1; assert(#L.wrap(t, 21, 440 - 72) <= 2, t) end end
    assert(n >= 9, n)
end
print('GIVE PASSED')
