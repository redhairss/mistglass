-- Missing buffs, item watch, this session, the run's summary, share codes and what's new.
-- usage: luajit tests/mock.lua addon/mistglass extras [hud | summary | page]: with a name it draws that for render.py
local G = EXTRAS
local h, D, UI, party, hear = G.h, G.store.data, G.UI, G.party, G.hear
local GD = os.getenv('XIFOREVER') .. '/VanaCore/addons/vanacore/libs/gamedata/'
local BF, W, S, SU, X = require('mist.buffs'), require('mist.watch'), require('mist.session'), require('mist.summary'), require('mist.share')
local Y, C, L, P, HB, T, O = require('mist.layout'), require('mist.config'), require('mist.lib'), require('mist.panes'), require('mist.hotbar'), require('mist.gearsets'), require('mist.loot')
vana.gamedata.status_effects = dofile(GD .. 'status_effects.lua')
vana.gamedata.zones = { [107] = { name = 'South Gustaberg', type_names = { 'outdoors' } }, [230] = { name = 'Southern San d\'Oria', type_names = { 'city' } } }
local I = {}
for id, i in pairs(vana.gamedata.items) do I[id] = i end
I[912] = { name = 'Beehive Chip', log_name = 'beehive chip', log_plural = 'beehive chips', stack = 12, category = 'general' }
I[1179] = { name = 'Shihei', log_name = 'shihei', log_plural = 'shihei', stack = 99, category = 'general', ah_name = 'ninja_tools' }
I[17320] = { name = 'Iron Arrow', log_name = 'iron arrow', log_plural = 'iron arrows', stack = 99, category = 'weapon' }
I[4096] = { name = 'Fire Crystal', log_name = 'fire crystal', log_plural = 'fire crystals', stack = 12, category = 'general' }
vana.gamedata.items = I
local bags = { [0] = { capacity = 81, [0] = { id = 65535, count = 5000 }, [1] = { id = 912, count = 5 }, [2] = { id = 912, count = 2 }, [3] = { id = 17320, count = 15 }, [4] = { id = 1179, count = 40 } }, [6] = { capacity = 31, [1] = { id = 912, count = 1 } }, [1] = { capacity = 81, [1] = { id = 912, count = 50 } } }
vana.game.container = function (b) return bags[b] end
local worn = {}
vana.game.equipment = function () return worn end
local clip
vana.system = vana.system or {}
vana.system.set_clipboard = function (t) clip = t; return true end
vana.system.clipboard = function () return clip end
local said, seen = {}, {}
local function look()
    seen = {}
    G.out(function (k, _, _, _, _, _, t) if k == 'TXT' then seen[tostring(t)] = true end end)
    G.frame(); G.out(function () end)
    return seen
end
local function has(part) for t in pairs(seen) do if t:find(part, 1, true) then return t end end end
local function go(n, sec) for _ = 1, n or 2 do G.wait(sec or 0.2) end end
local MK = require('mist.chat')
local function last() return MK.lines[#MK.lines].text end
if arg[3] then G.place_small() end

-- pictures --------------------------------------------------------------------------------------------------------------------
if arg[3] then
    if arg[4] and arg[4] ~= '-' and arg[4] ~= 'glass' then G.cmd({ command = '/mist skin ' .. arg[4] }) end
    L.item = function (d2, id, x, y, z) L.image(d2, 'menu/items', x, y, z, z, 1); return true end
    D.wanted.RDM = { food = true, reraise = true, phalanx = true, haste = true, blink = true, protect = true }
    D.buffs.warn = 200; D.session.on = true; go(1, 8)
    W.put(912, 12, false); W.put(4096, 0, false); W.put(1179, 50, true); worn[3] = { container = 0, index = 3 }
    go(2, 2); S.gain(12400, 'EXP', 2); bags[0][0].count = 17250; for _, l in ipairs({ 'Adventurer obtains 2 beehive chips.', 'Adventurer obtains a fire crystal.' }) do hear(121, l); G.wait(2) end
    require('mist.bars').gains = { { t = os.clock() - 600, n = 1200 }, { t = os.clock(), n = 1500 } }
    if arg[3] == 'summary' then
        local function DG(l) hear(1, '[Dungeon] ' .. l) end
        if arg[5] == 'rush' then hear(1, '[Boss Rush] Off to the island on Heroic. The first boss waits for your squad.'); hear(1, '[Boss Rush] Boss 1 of 5: Old One-Eye! It waits for your first hit.') else
        DG('Welcome to The Rimehollow (Heroic). Cold.'); DG('(1 of 7) Go on.') end
        for i, n in ipairs({ 184220, 121740, 96015, 61002, 40780, 22510 }) do SU.hurt({ id = 100 + i, name = ({ 'Adventurer', 'Aldric', 'Mirelle', 'Tovan', 'Sable', 'Wren' })[i] }, n) end
        go(2); party.members[4].hp, party.members[4].hpp = 0, 0; go(2)
        hear(121, 'Adventurer obtains 3 fire crystals.')
        if arg[5] == 'rush' then for _ = 1, 5 do hear(1, '[Boss Rush] Old One-Eye falls! +3 Relic Marks (you have 41).') end; hear(1, '[Boss Rush] Grade A! All fights in 9:41, 1 fall.'); hear(1, '[Boss Rush] All five are down! That is clear number 3. You go back in 20 seconds.') else
        DG('You get 14 dungeon coins. You have 220 now.'); DG('A RARE FIND!'); DG('The Rimehollow is cleared in 14:32! You go home in 30 seconds.') end
        go(20, 0.2)
    elseif arg[3] == 'page' then
        D.hotbars.sets.job5 = { b1 = { cmd = '/ma', name = 'Cure IV', on = 'auto', who = {} }, b2 = { name = 'Buffs', lines = { '/ma "Haste" <me>', '/wait 4', '/ma "Refresh" <me>' } } }; HB.store('Raid')
        T.adopt({ job = 'RDM', name = 'Enfeebling', pieces = { main = { id = 500 } } })
        OPENPAGE(arg[5], arg[6] ~= '-' and arg[6] or nil); go(2)
        if arg[5] == 'share' then clip = X.hotbar(HB.saved('Raid')); PRESS('share.paste', G.frame) end
        require('mist.panel').scroll = tonumber(arg[7] or 0)
    end
    go(6, 0.05); G.out0('CUT'); G.frame(); return
end

G.out(function () end); G.frame(); D = G.store.data; D.squad.seen = true
D.chat.on = false                                  -- (its lines aren't what is looked for)
-- missing buffs ---------------------------------------------------------------------------------------------------------------
assert(BF.job() == 'RDM' and next(BF.mine()) == nil); go(1, 8); look(); assert(not has('Reraise'), 'nothing is asked for, nothing is said')
BF.set('reraise', true); BF.set('food', true); BF.set('phalanx', true); look()
assert(has('Reraise') and has('Phalanx') and not has('Food'), 'what is missing, and only that')
D.buffs.warn = 120; BF.set('s80', true); look(); local short = BF.check(BF.st, 120)
assert(#short == 3 and short[3][1] == 's80' and short[3][4] > 0 and short[3][4] < 70, 'one that runs out soon, picked by its number')
D.buffs.warn = 0; assert(#BF.check(BF.st, 0) == 2); BF.set('s80', false); D.buffs.warn = 30
party.members[1].hp = 0; look(); assert(not has('Reraise'), 'not while you are down'); party.members[1].hp = 1263
D.buffs.fight = true; look(); assert(not has('Reraise'), 'only in a fight'); D.buffs.fight = false; look(); assert(has('Reraise'))
for _, m in ipairs(party.members) do m.zone = 230 end; go(1, 1); go(1, 8); look(); assert(not has('Reraise'), 'not in town'); D.buffs.town = false; look(); assert(has('Reraise'))
for _, m in ipairs(party.members) do m.zone = 107 end; go(1, 1); look(); assert(not has('Reraise'), 'a moment after a new area'); go(1, 8); look(); assert(has('Reraise')); D.buffs.town = true
JOB = 8; go(1, 1); look(); assert(BF.job() == 'DRK' and not has('Reraise'), 'each job has its own'); JOB = nil; go(1, 1)
local known = {}; for _, q in ipairs(BF.KINDS) do assert(not known[q[1]]); known[q[1]] = true; for _, id in ipairs(q[3]) do assert(vana.gamedata.status_effects[id], q[1]) end end
BF.clear(); BF.suggest(); assert(BF.mine().food and BF.mine().refresh); BF.clear(); assert(next(BF.mine()) == nil)
OPENPAGE('you', 'buffs'); PRESS('want.reraise', G.frame); assert(D.wanted.RDM.reraise == true); PRESS('want.reraise', G.frame); assert(D.wanted.RDM.reraise == nil)
PRESS('want.add.s80', G.frame); assert(D.wanted.RDM.s80, 'one that is on me now, added'); PRESS('want.s80', G.frame); assert(not D.wanted.RDM.s80); for _, q in ipairs(BF.on_now()) do assert(q[1] ~= 's3' and q[1] ~= 's149' and q[1] ~= 's999', 'poison is no buff') end; C.open[1] = false

-- item watch -------------------------------------------------------------------------------------------------------------------
G.cmd({ command = '/mist watch beehive chips 12' }); go(3); assert(D.watched.list[1].id == 912 and D.watched.list[1].n == 12 and last():find('watching Beehive Chip: until you have 12', 1, true), last())
look(); assert(has('Beehive Chip') and has('8 / 12'), 'inventory and sack count, the storage at home doesn\'t')
bags[0][1].count = 9; go(3); look(); assert(has('12 / 12'))
G.cmd({ command = '/mist watch low shihei 50' }); go(3); local e = D.watched.list[2]; assert(e.id == 1179 and e.low and e.n == 50); look(); assert(has('low') and has('Shihei'))
G.cmd({ command = '/mist watch Nothing Like This' }); for _ = 1, 400 do G.wait(0.05) end; assert(last():find("there's no item called Nothing Like This", 1, true), last()); assert(#D.watched.list == 2)
G.cmd({ command = '/mist watch fire crystal' }); for _ = 1, 200 do G.wait(0.05) end; assert(D.watched.list[3] and D.watched.list[3].id == 4096, 'one that is not in any bag'); look(); assert(has('Fire Crystal'))
G.cmd({ command = '/mist watch list' }); assert(last():find('Shihei (a warning at 50 or fewer)', 1, true), last())
G.cmd({ command = '/mist watch off fire crystal' }); assert(#D.watched.list == 2 and last():find('Fire Crystal isn\'t', 1, true), last())
worn[3] = { container = 0, index = 3 }; look(); assert(has('Iron Arrow'), 'ammo runs low'); bags[0][3].count = 60; go(2, 0.6); look(); assert(not has('Iron Arrow')); bags[0][3].count = 15; D.watch.ammo = false; go(2, 0.6); look(); assert(not has('Iron Arrow')); D.watch.ammo = true
W.drop(1179); go(2, 0.6); look(); assert(not has('Shihei')); JOB = 13; go(2, 0.6); look(); assert(not has('Shihei'), 'forty are enough'); bags[0][4].count = 9; go(2, 0.6); look(); assert(has('Shihei'), 'a ninja\'s tools, by themselves'); bags[0][4] = nil; go(2, 0.6); look(); assert(has('Shihei'), 'none left'); JOB = nil; go(2, 0.6); look(); assert(not has('Shihei'))
for id = 1, 20 do I[id + 100] = { name = 'Thing ' .. id, stack = 12 }; W.put(id + 100, 1) end; assert(#D.watched.list == W.MOST and select(2, W.put(120, 1)):find('most it can watch', 1, true)); W.clear(); assert(#D.watched.list == 0)
OPENPAGE('bag', 'watch'); C.name[1] = 'Beehive Chip 3'; PRESS('watch.count', G.frame); go(3); assert(D.watched.list[1].id == 912 and D.watched.list[1].n == 3, 'typed on its page'); PRESS('watch.912.low', G.frame); assert(D.watched.list[1].low); PRESS('watch.912.drop', G.frame); assert(#D.watched.list == 0); PRESS('watch.bag.912', G.frame); assert(D.watched.list[1].id == 912 and D.watched.list[1].n == 0); C.open[1] = false; W.clear()

-- this session -----------------------------------------------------------------------------------------------------------------
G.cmd({ command = '/mist session' }); assert(D.session.on); G.cmd({ command = '/mist session reset' }); bags[0][0].count = 5000; go(3, 2); look(); assert(has('This session') and has('Gil'))
S.gain(300, 'EXP', 0); S.gain(200, 'EXP', 1); bags[0][0].count = 6500; go(2, 1); look(); assert(has('+500') and has('+1,500'), 'EXP and gil'); assert(S.now.levels == 1)
bags[0][0].count = 4000; go(2, 1); look(); assert(has('-1,000'), 'gil spent')
D.loot.on = false; hear(121, 'Adventurer obtains 2 beehive chips.'); G.wait(2); hear(121, 'Adventurer obtains a beehive chip.'); G.wait(2); hear(121, 'Aldric obtains a rock.'); G.wait(1)
look(); assert(S.now.items == 3 and has('x3') and has('Beehive Chip') and #S.now.got == 1, 'mine only, one and many are the same thing'); assert(#O.rows == 0, 'the loot list is off'); D.loot.on = true
local B2 = require('mist.bars'); B2.gains = { { t = os.clock() - 600, n = 1500 }, { t = os.clock(), n = 1500 } }; look(); assert(has('Next level') and has('An hour'), 'how long'); assert(has('12 min'), 'at this pace')
for _, f in ipairs(h.packet_in) do f({ id = 0x00B, data = '\11\0\0\0\1' .. ('\0'):rep(30) }) end; assert(not S.now, 'logged out'); for _, f in ipairs(h.packet_in) do f({ id = 0x00A, data = ('\0'):rep(300) }) end; go(2); assert(S.now.exp == 0); D.session.on = false

-- a run's summary --------------------------------------------------------------------------------------------------------------
local function DG(l) hear(1, '[Dungeon] ' .. l) end
local function BR(l) hear(1, '[Boss Rush] ' .. l) end
local me, al = { id = 101, name = 'Adventurer' }, { id = 102, name = 'Aldric' }
G.cmd({ command = '/mist summary' }); assert(last():find('no Boss Rush or dungeon run yet', 1, true))
DG('Welcome to Bramblewarren (Heroic). Thorns.'); DG('(1 of 3) Kill them.'); go(2)
require('mist.meter').on_hurt(me, 3000); require('mist.meter').on_hurt(al, 1000); DG('You get 2 dungeon coins. You have 12 now.')
party.members[3].hp, party.members[3].hpp = 0, 0; go(3); party.members[3].hp, party.members[3].hpp = 500, 40; go(3); party.members[3].hp, party.members[3].hpp = 0, 0; go(3)
DG('(2 of 3) On.'); DG('(3 of 3) The last.'); DG('Boss ahead: Thornmother! It bites.'); DG('Your squad has fallen! Accept.'); hear(121, 'Adventurer obtains 2 beehive chips.')
assert(not SU.open and not SU.last, 'a lost fight starts over: the run goes on')
DG('You get 5 dungeon coins. You have 17 now.'); DG('Bramblewarren is cleared in 12:05! You go home in 30 seconds.'); go(2); assert(not SU.open); go(4, 1); assert(SU.open)
look(); local r = SU.last; assert(has('Bramblewarren (Heroic)') and has('Cleared!') and has('12:05') and has('3 of 3') and has('75%') and has('25%') and has('7 dungeon coins') and has('Beehive Chip  x2'), 'all of it')
assert(r.fell == 2 and r.falls.Mirelle == 2 and has('Fell: Mirelle x2'), 'who fell: ' .. r.fell); assert(r.total == 4000)
SU.copy(); assert(clip == '**Bramblewarren (Heroic)**: cleared in 12:05\nDamage: Adventurer 75%, Aldric 25% (4,000 in all)\nFell: Mirelle x2\nGot: 7 dungeon coins, Beehive Chip x2', clip)
require('mist.meter').on_hurt(me, 999); assert(SU.last.total == 4000, 'what comes after isn\'t the run\'s')
D.summary.stay = 10; go(6, 2); assert(not SU.open, 'it closes by itself'); G.cmd({ command = '/mist summary' }); assert(SU.open); G.cmd({ command = '/mist summary' }); assert(not SU.open); D.summary.stay = 60
party.members[3].hp, party.members[3].hpp = 517, 46; go(2)
-- its buttons
SU.show(); look(); local spot; for n, s in pairs(SPOT) do if n:find('summary') then spot = { n, s } end end; assert(spot, 'it takes the mouse'); clip = nil
UI.over, UI.click = spot[1], { 960 - 100, spot[2][2] + 10 }; UI.mouse = UI.click; G.frame(); assert(clip and SU.said, 'copied'); UI.click = { 960 + 100, spot[2][2] + 10 }; UI.mouse = UI.click; G.frame(); assert(not SU.open, 'closed'); UI.over, UI.click, UI.mouse = nil, nil, nil
-- Boss Rush
BR('Off to the island on Heroic. The first boss waits for your squad.'); BR('Boss 1 of 5: Old One-Eye! It waits for your first hit.'); go(2); SU.hurt(me, 500)
for i = 1, 5 do BR('Old One-Eye falls! +3 Relic Marks (you have ' .. 10 + i * 3 .. ').') end; BR('Grade A! All fights in 9:41, 1 fall.'); BR('Grade A pays 4 more: you have 29.'); BR('All five are down! That is clear number 3. You go back in 20 seconds.'); BR('See this run again with !bossrush report.'); go(5, 1)
r = SU.last; assert(r.marks == 19 and r.grade == 'A' and r.time == '9:41' and r.bosses == 5 and r.tier == 'Heroic' and r.good and SU.open, 'marks ' .. tostring(r.marks)); look(); assert(not has('earned this run'), 'no banner over it'); assert(has('Boss Rush (Heroic)') and has('19 Relic Marks') and has('5 of 5')); SU.close()
BR('Off to the island. The first boss waits for your squad.'); assert(not SU.open); BR('Boss 1 of 5: Old One-Eye! It waits for your first hit.'); go(2); SU.hurt(me, 500); go(10, 1); BR('Your squad has fallen. You keep every mark you earned, and the next run is a little easier.'); go(5, 1); r = SU.last
assert(not r.good and r.how == 'Your squad has fallen' and not r.tier and r.time:match('^0:%d%d$') and SU.open); SU.close()
-- going home in the middle; switched off; somebody quoting a line
D.summary.on = false; DG('Welcome to Bramblewarren (Normal). Thorns.'); DG('(1 of 3) Kill them.'); go(2); SU.hurt(me, 5); for _, m in ipairs(party.members) do m.zone = 230 end; go(10, 1); assert(SU.last.how == 'Left early' and not SU.open); for _, m in ipairs(party.members) do m.zone = 107 end; D.summary.on = true
hear(4, 'Tovan : [Dungeon] Welcome to Bramblewarren (Normal). Thorns.'); assert(SU.run.ended, 'only the mod\'s own lines')

-- share codes ------------------------------------------------------------------------------------------------------------------
local function flat(t, at, o) o = o or {}; for k, v in pairs(t) do if type(v) == 'table' then flat(v, at .. k .. '.', o) else o[at .. k] = v end end return o end
local function same(a, b) for k, v in pairs(a) do if type(v) == 'number' and type(b[k]) == 'number' then if math.abs(v - b[k]) > 0.001 then return false, k end elseif b[k] ~= v then return false, k end end return true end
G.cmd({ command = '/mist reset' }); D = G.store.data; local fresh = X.layout(D); assert(#fresh < 200, 'nothing changed, a short code: ' .. #fresh)
D.scale, D.skin, D.font, D.words = 0.8, 'xiv', D.font, 1.1; Y.place(D, 'party', 300, 200, 1920, 1080); D.party.icons, D.party.tp, D.map.on, D.chat.width, D.talk.style, D.vitals.picture, D.radio.volume = 9, false, false, 800, 'retro', 'mine/me.png', 0.9; D.vitals.zoom = 2.5
local mine, code = flat(D, ''), X.layout(D); assert(#code < 1500 and not code:find('me.png'), #code)
G.cmd({ command = '/mist reset' }); D = G.store.data; D.vitals.picture = 'mine/other.png'; local before = flat(D, '')
local kind, v = X.read('```\n' .. code:sub(1, 40) .. '\n ' .. code:sub(41) .. '\n```'); assert(kind == 'L', v); X.use_layout(D, v)
local now = flat(D, ''); assert(now['vitals.picture'] == 'mine/other.png' and now['radio.volume'] == before['radio.volume'], 'what is mine stays'); now['vitals.picture'], mine['vitals.picture'], mine['radio.volume'] = nil, nil, nil
local ok, k = same(mine, now); assert(ok, 'not the same: ' .. tostring(k) .. ' ' .. tostring(mine[k]) .. ' ' .. tostring(now[k])); G.frame()
assert(X.undo(D)); ok, k = same(before, flat(D, '')); assert(ok, k); assert(not X.undo(D))
-- made by hand to do harm: nothing outside of what a slider can do, no wrong types, no unknown names
X.use_layout(D, select(2, X.read(X.write('L', { all = { scale = 900, skin = '../../x', font = 5, words = -3 }, party = { icons = 9999, tp = 'yes', x = 1e30, scale = -4, evil = 1 }, chat = { width = 1e9, size = 1000 }, talk = { style = 'no such' }, hotbars = { x = 1 }, version = 99 }))))
assert(D.scale == 2 and D.words == 0.8 and D.skin == 'glass' and D.party.icons == 12 and D.party.tp == true and D.party.x == 4000 and D.party.scale == 0.4 and D.party.evil == nil and D.chat.width <= 1900 and D.chat.size == 40 and D.talk.style == 'skin' and D.hotbars.x == nil and D.version ~= 99); go(2); X.undo(D)
for _, bad in ipairs({ '', 'hello', 'MIST1', code:sub(1, -12), code:sub(1, 60) .. 'A' .. code:sub(62), 'MIST2.L.AAAA.00000000', 'MIST1.Z.AAAA.00000000', ('A'):rep(70000), 'MIST1.L.' .. ('A'):rep(400) .. '.12345678' }) do local a, why = X.read(bad); assert(a == nil and type(why) == 'string', bad:sub(1, 30)) end
math.randomseed(7); for _ = 1, 3000 do local t = {}; for i = 1, #code do t[i] = code:sub(i, i) end; for _ = 1, 3 do local i = math.random(9, #code - 9); t[i] = string.char(math.random(33, 126)) end; local s = table.concat(t); if s ~= code then local good, a = pcall(X.read, s); assert(good) end end
-- a hotbar
D.hotbars.saved = {}; D.hotbars.sets.job5 = { b1 = { cmd = '/ma', name = 'Cure IV', id = 4, on = '<stpc>', who = { ally = true, self = true, enemy = false } }, b14 = { name = 'Buffs', lines = { '/ma "Haste" <me>', '/wait 4' } }, b101 = { cmd = '/ws', name = 'Savage Blade', on = 'auto', who = { enemy = true } } }
go(1); HB.store('Raid'); code = X.hotbar(HB.saved('Raid')); kind, v = X.read(code); assert(kind == 'H'); local s, lines = X.read_hotbar(v); assert(s.n == 3 and s.job == 'RDM' and #lines == 1 and lines[1][3][1] == '/ma "Haste" <me>')
assert(HB.adopt(s) == 'Raid 2'); assert(same(flat(HB.saved('Raid').boxes, ''), flat(HB.saved('Raid 2').boxes, '')))
s, lines = X.read_hotbar({ name = 'x\0"<b>\n' .. ('y'):rep(99), job = 'rm -rf', boxes = { b1 = { cmd = '/quit', name = 'Cure' }, b2 = { lines = { '/echo hi\n/quit', 5, {} } }, b9999 = { cmd = '/ma', name = 'Cure' }, zzz = { cmd = '/ma', name = 'Cure' }, b3 = { cmd = '/ma', name = 'Cure" <t>\n/quit', on = '<me> /quit' }, b4 = 7 } })
assert(#s.name <= 24 and not s.job and s.n == 2 and not s.boxes.b1 and s.boxes.b2.lines[1] == '/echo hi/quit' and not s.boxes.b3.name:find('["\n]') and s.boxes.b3.on == 'auto', 'cleaned')
-- a gear set
D.gearsets.jobs = {}; T.data = D.gearsets; code = X.gear('DRK', { name = 'Tank', pieces = { main = { id = 500, extra = 'ab12' }, sub = { id = 0 } } }); kind, v = X.read(code); assert(kind == 'G'); s = X.read_gear(v); assert(s.job == 'DRK' and s.pieces.main.id == 500 and not s.pieces.main.extra and s.pieces.sub.id == 0 and not s.pieces.head)
assert(T.adopt(s) == 'Tank' and T.adopt(X.read_gear(v)) == 'Tank 2' and #D.gearsets.jobs.DRK.list == 2); assert(not X.read_gear({ job = 'DRK', pieces = {} }) and not X.read_gear({ pieces = { main = 5 } })); for _ = 1, 30 do T.adopt(X.read_gear(v)) end; assert(#D.gearsets.jobs.DRK.list == T.MOST)
-- the page: give, get, what is inside is shown first
go(1); OPENPAGE('share'); clip = nil; PRESS('share.bar.Raid', G.frame); assert(clip and clip:find('^MIST1%.H')); PRESS('share.paste', G.frame); look(); assert(has('These boxes type commands') and has('/ma "Haste" <me>') and has('/wait 4'), 'what it types is shown'); local n = #D.hotbars.saved; PRESS('share.no', G.frame); assert(#D.hotbars.saved == n); PRESS('share.paste', G.frame); PRESS('share.use', G.frame); assert(#D.hotbars.saved == n + 1)
PRESS('share.layout', G.frame); D.party.icons = 2; PRESS('share.paste', G.frame); PRESS('share.use', G.frame); assert(D.party.icons == 6); PRESS('share.undo', G.frame); assert(D.party.icons == 2)
clip = 'my shopping list'; PRESS('share.paste', G.frame); look(); assert(has('There is no share code')); C.open[1] = false
-- a reset keeps what is yours
D.wanted.RDM = { food = true }; W.put(912, 5); G.cmd({ command = '/mist reset' }); D = G.store.data; assert(D.wanted.RDM.food and #D.watched.list == 1); W.clear()

-- what's new -------------------------------------------------------------------------------------------------------------------
local N = require('mist.whatsnew'); local real; for l in io.lines('addon/mistglass/mistglass.lua') do real = real or l:match("^addon%.version = '(.-)'") end; assert(N[1][1] == real, 'whatsnew.lua has nothing about ' .. tostring(real))
G.cmd({ command = '/mist new' }); assert(C.open[1] and C.page == 'news'); look(); assert(has('Mistglass ' .. real))
for a, ver in ipairs(N) do for i = 2, #ver do OPENPAGE('news'); G.frame(); PRESS(('news.%d.%d'):format(a, i), G.frame); assert(C.page == ver[i][4] and (not ver[i][5] or C.sub[C.page] == ver[i][5]), ver[i][1] .. ' goes to ' .. C.page) end end; C.open[1] = false
local U = require('mist.update'); local function told() local c = 0; for _, l in ipairs(MK.lines) do if l.text:find('/mist new shows what changed', 1, true) then c = c + 1 end end return c end
assert(D.news == addon.version); local c = told(); D.news = '0.39.0'; U.looked, U.since = nil, nil; go(3, 5); assert(told() == c + 1 and D.news == addon.version, 'said once'); U.looked, U.since = nil, nil; go(3, 5); assert(told() == c + 1)
io.stderr:write('EXTRAS PASSED\n')
