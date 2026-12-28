-- The cross hotbar, with a pretend PlayStation pad (DirectInput) and an Xbox one (XInput).
-- usage: luajit tests/mock.lua addon/mistglass crossbar [idle | left | both | pick | xbox | settings: draws it for render.py]
local G = CROSS
local h, store = G.h, G.store
local XB, HB, K, Y, S = require('mist.crossbar'), require('mist.hotbar'), require('mist.keys'), require('mist.layout'), require('mist.list')
JOB = 8; vana.gamedata.jobs[8].short = 'DRK'
local STATUS = 0
vana.game.self = function () return 1, 100, 8, 34, 1, 17, STATUS end
vana.game.spells = function () return G.bits(128, { 1, 4, 24, 144, 159 }) end; vana.game.abilities = function () return G.bits(224, { 32, 512 + 31, 512 + 35 }) end
local L2, R2, L1, R1, SHARE, SQ, X, O, T = 54, 55, 52, 53, 56, 48, 49, 50, 51
local function each(ev, e) local took = false; for _, f in ipairs(h[ev]) do e.blocked = took; if f(e) then took = true end end return took end
local function d(b, on) return each('dinput_button', { button = b, state = on and 128 or 0 }) end
local function pov(s) return each('dinput_button', { button = 32, state = s or 0xFFFFFFFF }) end
local function x(b, s) return each('xinput_button', { button = b, state = s }) end
local wait = function (n) for _ = 1, math.ceil((n or 0.25) / 0.2) do G.wait(0.2) end end
local function tap(b) local a = d(b, true); local c = d(b, false); wait(); return a, c end
local function ma(n, enemy) return { cmd = '/ma', name = n, on = 'auto', who = { enemy = enemy, self = not enemy, ally = not enemy } } end
local function ja(n, enemy) return { cmd = '/ja', name = n, on = enemy and '<t>' or '<me>', who = { enemy = enemy, self = not enemy } } end
local D = store.data; local o = D.crossbar

if arg[3] then
    G.place_small(); D.scale = 1; L_ITEM = require('mist.lib').item; require('mist.lib').item = function (dl, id, a, b, z, al) require('mist.lib').image(dl, 'menu/items', a, b, z, z, al); return true end
    D.hotbar.on = false; o.on = true; if arg[3] == 'own' then for id, q in pairs({ chat = { 0, 1, 30, -11 }, chat2 = { 1, 1, -115, -10 }, xp = { 0.5, 1, -24, -11 }, cast = { 0.5, 1, -53, -193 }, party = { 1, 1, -32, -182 } }) do local t = D[id]; t.ax, t.ay, t.x, t.y, t.on = q[1], q[2], q[3], q[4], true end; D.chat2.placed, D.chat2.width, D.scale, D.skin = true, 640, 0.68, 'wyrm' end; if arg[4] then D.skin = arg[4]; if arg[4] == 'xiv' then G.cmd({ command = '/mist layout ffxiv' }) end end
    wait(1); for i, v in pairs({ ma('Cure'), ma('Cure IV'), ma('Stone', true), ma('Fire', true), ja('Provoke', true), ja('Berserk'), { cmd = '/ws', name = 'Fast Blade', on = '<t>' }, { cmd = '/item', name = 'Potion', id = 4112, on = '<me>' }, { name = 'Nuke', lines = { '/ma "Stone" <t>' } }, ma('Dia II', true), nil, { name = 'Rest', lines = { '/heal' } }, { name = 'Attack', lines = { '/attack <t>' } }, [17] = ma('Cure'), [18] = { name = 'Follow', lines = { '/follow' } }, [22] = ja('Berserk') }) do HB.put(100 + i, v) end
    RECAST = { abilities = { [5] = 60 * 12 }, spells = {} }; wait(0.6)
    if arg[3] == 'xbox' then o.look = 'xbox' end
    if arg[3] == 'left' or arg[3] == 'pick' then d(L2, true) elseif arg[3] == 'both' then d(L2, true); d(R2, true) elseif arg[3] == 'xbox' then x(17, 255) end
    if arg[3] == 'pick' then d(R1, true); d(R1, false); wait(); d(T, true); d(T, false); d(L2, false) end
    if arg[3] == 'settings' then OPENPAGE('hotbar', 'crossbar') end
    wait(1); G.out('CUT'); G.frame(); return
end

do local q = Y.defaults(); q.crossbar.on = true; Y.settle(q, 1920, 1080); local l, t, w, b = Y.box(q, 'crossbar', 1920, 1080)
    for _, id in ipairs({ 'chat', 'party', 'xp', 'cast' }) do local l2, t2, w2, h2 = Y.box(q, id, 1920, 1080); assert(l >= l2 + w2 or l2 >= l + w or t >= t2 + h2 or t2 >= t + b, 'over ' .. id) end
    assert(q.party.y == -230 and q.crossbar.placed); q.crossbar.x = 5; Y.settle(q, 1920, 1080); assert(q.crossbar.x == 5) end
wait(1); assert(not o.on and not d(L2, true) and not d(L2, false) and not d(SQ, true) and not d(SQ, false) and not pov(0) and not pov(), 'off: the game has its buttons')
D.hotbar.on = false; G.cmd({ command = '/mist crossbar' }); assert(o.on); wait()
assert(not d(SQ, true) and not d(SQ, false) and not d(L1, true) and not d(L1, false) and not pov(9000) and not pov(), 'nothing held: the game\'s'); assert(d(L2, true) and d(L2, false), 'L2 no longer opens the macros')
HB.put(101, { name = 'left', lines = { '/left' } }); HB.put(102, { name = 'up', lines = { '/up' } }); HB.put(105, { name = 'sq', lines = { '/square' } }); HB.put(106, { name = 'tri', lines = { '/triangle' } }); HB.put(107, { name = 'ci', lines = { '/circle' } }); HB.put(108, { name = 'cr', lines = { '/cross' } })
HB.put(116, { name = 'r cross', lines = { '/rcross' } }); HB.put(117, { name = 'both left', lines = { '/bothleft' } }); HB.put(125, { name = 'set 2', lines = { '/settwo' } })
local function ran(...) local w = { ... }; assert(#RAN == #w, 'ran ' .. table.concat(RAN, ' ')); for i, l in ipairs(w) do assert(RAN[i] == l, RAN[i]) end; RAN = {} end
RAN = {}; d(L2, true); wait()
for b, l in pairs({ [SQ] = '/square', [T] = '/triangle', [O] = '/circle', [X] = '/cross' }) do local a, c = tap(b); assert(a and c, 'the press and its end are ours'); ran(l) end
assert(pov(27000)); wait(); ran('/left'); assert(pov(31500)); wait(); ran(); assert(pov(0)); wait(); ran('/up'); assert(pov()); d(L2, false)
d(R2, true); tap(X); ran('/rcross'); d(R2, false)
d(L2, true); d(R2, true); pov(27000); pov(); wait(); ran('/bothleft'); d(R2, false); tap(SQ); ran('/square'); o.both = false; d(R2, true); wait(); tap(X); ran('/rcross'); o.both = true; d(R2, false); d(L2, false)
-- let go in the wrong order, held before: whoever saw it go down sees it come up
d(L2, true); assert(d(SQ, true)); d(L2, false); wait(); assert(d(SQ, false)); ran('/square'); assert(not d(SQ, true)); d(L2, true); wait(); assert(not d(SQ, false)); ran(); assert(not pov() or true)
d(L2, false); assert(not pov(0)); d(L2, true); assert(not pov(27000)); assert(not pov(), 'the game hears its own direction let go'); wait(); ran(); assert(pov(27000)); d(L2, false); assert(pov()); wait(); ran('/left')
-- a pad that comes both ways counts once
d(L2, true); x(16, 255); d(SQ, true); x(14, 1); d(SQ, false); x(14, 0); wait(); ran('/square'); d(L2, false); assert(XB.group() == 1); x(16, 0); assert(XB.group() == nil)
-- Xbox: triggers say how far, and a little is not the game's either
XB.seen_ps = nil; assert(x(16, 10) and XB.group() == nil and x(16, 200) and XB.group() == 1 and XB.pad == 'xbox'); assert(x(12, 1) and x(12, 0)); wait(); ran('/cross'); assert(x(2, 1) and x(2, 0)); wait(); ran('/left'); assert(x(16, 40) and XB.group() == 1); x(16, 0); assert(XB.group() == nil and not x(12, 1) and not x(12, 0)); wait()
assert(XB.label(106) == 'LT + Y' and XB.label(117) == 'LT + RT + Left'); d(L2, true); assert(XB.label(106) == 'L2 + Triangle')
-- the sets
assert(tap(R1) and o.set == 2); pov(27000); pov(); wait(); ran('/settwo'); tap(R1); assert(o.set == 1); tap(L1); assert(o.set == 2); tap(L1); o.sets = 1; tap(R1); assert(o.set == 1); o.sets = 2; d(L2, false)
o.open = 'one'; XB.let_go(); assert(not d(L2, true) and not d(L2, false)); assert(d(L1, true)); tap(SQ); ran('/square'); tap(R2); assert(o.set == 2); tap(L2); assert(o.set == 1); assert(d(L1, false)); assert(XB.label(106) == 'L1 + Triangle'); o.open = 'two'; XB.let_go()
-- an empty box asks, with the pad alone; not while you fight, not when it's locked
STATUS = 1; d(R2, true); tap(SQ); assert(not HB.pick); STATUS = 0; o.lock = true; tap(SQ); assert(not HB.pick); tap(SHARE); assert(not XB.change and XB.said); o.lock = false
assert(d(SQ, true)); assert(HB.pick and HB.pick.i == 113, 'opens'); x(14, 1); assert(d(R2, false)); wait(); d(SQ, false); x(14, 0)
local function row(name) for i, r in ipairs(HB.pick.pages[#HB.pick.pages].rows) do if (r.name or r[1]) == name then return i end end end
assert(not row('Its key') and not row('Empty this box')); local t = HB.pick.pages[1]; assert(pov(18000) and t.at == 2); pov(); wait(); assert(d(R2, true) and d(R2, false), 'the macro bar stays away meanwhile'); t.at = row('Other commands'); assert(d(X, true) == false or HB.pick.pages[2]); d(X, false); wait()
if #HB.pick.pages == 1 then d(49, true); d(49, false); wait() end; assert(#HB.pick.pages == 2, 'confirm goes in'); HB.pick.pages[2].at = 1; tap(X); assert(not HB.pick and HB.get(113).name == 'Attack'); ran()
d(R2, true); tap(SQ); ran('/attack <t>'); d(R2, false)
-- changing one, swapping two
d(R2, true); assert(tap(SHARE) and XB.change); d(R2, false); wait(); d(R2, true); tap(SQ); ran(); assert(HB.pick and HB.pick.i == 113 and not XB.change); d(R2, false); HB.pick.pages[1].at = row('Swap with another box'); tap(X); assert(not HB.pick and XB.swap == 113)
d(L2, true); tap(SQ); ran(); assert(HB.get(113).name == 'sq' and HB.get(105).name == 'Attack' and not XB.swap); tap(SHARE); tap(SHARE); assert(not XB.change); d(L2, false)
d(R2, true); tap(SHARE); tap(SQ); d(R2, false); tap(O); assert(not HB.pick, 'Cancel closes it')
-- a menu of ours that closes with Cancel stays while it's a box
S.open = S.open; -- (its own tests open it)
-- pages of ours: the buttons are theirs; the triggers still don't open macros
OPENPAGE('hotbar', 'crossbar'); wait(); assert(d(L2, true)); tap(SQ); ran(); d(L2, false); for _, id in ipairs({ 'crossbar.both', 'crossbar.ask', 'crossbar.lock', 'crossbar.keys', 'crossbar.names', 'crossbar.frame', 'crossbar.hide', 'crossbar.per_job' }) do PRESS(id, G.frame); PRESS(id, G.frame) end; require('mist.config').open[1] = false; wait()
assert(o.both and o.ask and not o.lock and not o.hide and D.hotbar.per_job)
-- typing, a cutscene, between areas
UI.want = true; vana.ui.interface_hidden = function () return true end; wait(); d(L2, true); tap(SQ); ran(); d(L2, false); vana.ui.interface_hidden = nil; wait()
-- its own job's, a reset, a setup, the keyboard's hotbar beside it
JOB = 5; wait(); assert(not HB.get(101)); JOB = 8; wait(); assert(HB.get(101)); D.hotbar.on = true; HB.put(1, ma('Cure')); wait(); assert(HB.store('Both')); HB.put(101, nil); HB.wear('Both'); assert(HB.get(101) and HB.get(1)); Y.reset(D); D = store.data; o = D.crossbar; assert(not o.on and HB.get(101)); o.on = true; D.hotbar.on = false; wait()
RAN = {}; G.cmd({ command = '/mist crossbar save Nuker' }); assert(o.on and HB.setups()[#HB.setups()].name == 'Nuker'); HB.put(101, nil); G.cmd({ command = '/mist crossbar load nuker' }); assert(o.on and HB.get(101)); G.cmd({ command = '/mist crossbar undo' }); assert(not HB.get(101)); G.cmd({ command = '/mist crossbar undo' }); G.cmd({ command = '/mist crossbar list' }); G.cmd({ command = '/mist crossbar what' }); G.cmd({ command = '/mist crossbar delete Nuker' }); assert(o.on and HB.get(101))
OPENPAGE('hotbar', 'crossbar'); wait(); require('mist.config').name[1] = 'From here'; PRESS('setup.save', G.frame); assert(HB.setups()[#HB.setups()].name == 'From here'); require('mist.config').open[1] = false; wait()
do local q = Y.defaults(); q.version = 6; q.crossbar.tray, q.crossbar.x, q.crossbar.y, q.crossbar.scale, q.crossbar.placed, q.crossbar.frame, q.crossbar.on = false, -43, -56, 1.17, true, nil, true; Y.fill(q); assert(q.crossbar.tray == nil and q.crossbar.frame and not q.crossbar.placed and q.crossbar.y == -76); q.crossbar.y = -90; Y.fill(q); assert(q.crossbar.y == -90) end
for _, s in ipairs(require('mist.skins').order) do D.skin = s; for _, f in ipairs({ true, false }) do o.frame = f; wait(); d(L2, true); wait(); d(R2, true); wait(); d(L2, false); d(R2, false) end end; D.skin, o.frame = 'glass', true; wait(); RAN = {}
-- the mouse, hidden until held, every look
o.hide = true; wait(); d(R2, true); wait(); tap(X); ran('/rcross'); d(R2, false); o.hide = false
for _, l in ipairs({ 'ps', 'xbox', 'switch', 'auto' }) do for _, s in ipairs({ 1, 4 }) do for _, tr in ipairs({ true, false }) do o.look, o.sets, o.frame = l, s, tr; wait(); d(L2, true); d(R2, true); wait(); d(L2, false); d(R2, false) end end end
wait(); local a = XB.at; UI.over, UI.button, UI.click = 'Mistglass crossbar', 0, { a.x + 20 * a.k, a.y + (26 + 31 + 20) * a.k }; RAN = {}; G.frame(); UI.click, UI.over = nil, nil; wait(); ran('/left')
-- macros copied over: L2 has Ctrl's
D.hotbars.sets.job8 = nil; wait(); HB.edit(101); assert(row('Fill the bar from my macros')); HB.shut()
local spent, n = REAL(), 0; for _ = 1, 200 do G.wait(0.02); n = n + 1 end
XB.let_go(); G.cmd({ command = '/mist crossbar' }); assert(not o.on); wait(); assert(not d(L2, true) and not d(L2, false))
io.stderr:write('CROSSBAR PASSED\n')
