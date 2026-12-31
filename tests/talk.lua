-- the NPC speech window. usage: luajit tests/mock.lua addon/mistglass talk   (or: talk picture [skin] [face])
local X = TALK; local D, T = X.store.data, require('mist.talk'); local o = D.talk
local C, L = require('mist.chat'), require('mist.lib')
local status, me, sent = 0, { x = 60, y = -190 }, nil
local ent = vana.game.entity
vana.game.entity = function (i) local e = ent(i); if e and i == 0x401 then e.status, e.x, e.y = status, me.x, me.y end return e end
local function hear(mode, s, more) local e = { mode = mode, message = s }; for k, v in pairs(more or {}) do e[k] = v end; for _, f in ipairs(X.h.text_in) do f(e) end; return e end
local function key(k, down) for _, f in ipairs(X.h.key_data) do assert(not f({ key = k, down = down }), 'the key stays the game\'s') end end
local function press(k) key(k or 0x1C, true); key(k or 0x1C, false) end
local function wait(s) for _ = 1, math.ceil(s / 0.1 - 0.001) do X.wait(0.1) end end
local function texts()                             -- (only the window's own words)
    local t, on, draw = {}, false, T.draw
    T.draw = function (...) on = true; local ok, why = pcall(draw, ...); on = false; if not ok then error(why, 0) end end
    X.capture(function (k, a, b, c, d, e, s) if on and k == 'TXT' then t[#t + 1] = tostring(s) end end); T.draw = draw; return table.concat(t, '|')
end
local function up() return T.line ~= nil and not T.line.gone end
local W = '\127\49'
X.wait(1); X.place_small()

if arg[3] == 'picture' then
    if arg[4] then D.skin = arg[4] end
    if arg[4] == 'xiv' then require('mist.layout').xiv(D) end
    o.on, status = true, 4; o.style = arg[7] or 'skin'; wait(12)
    if arg[5] then T.dirs = function () return { arg[5] .. '/' } end end
    local s = arg[6] == 'long' and "Selh'teus : " .. ('Selh\'teus proved that to us ten thousand years ago. Destruction is your destiny. You cannot escape what has already been decided. '):rep(4) .. W
        or arg[6] == 'system' and "A home point can be set as a spot for you to return to Vana'diel when you have been knocked out."
        or "Kupipi : Please get me an \30\2Orange Juice\30\1 and some \30\2Apple Pie\30\1. And don't you dare lose the \30\3Airship pass\30\1, or you'll be sorry-worry!" .. W
    hear(arg[6] == 'system' and 151 or 150, s); wait(arg[6] == 'system' and 3 or 12); X.out('CUT'); X.frame(); return
end

-- how a line ends
assert(T.ending('Hi' .. W) == 'wait' and T.ending('Hi\127\55\7') == 'wait' and T.ending('Hi') == nil and T.ending('') == nil)
local a, n = T.ending('Hi\127\52\1'); assert(a == 'auto' and n == 1)
-- who says it, and the colours
local who, p = T.read('Moogle : Please get me an \30\2Orange Juice\30\1, kupo!' .. W)
assert(who == 'Moogle' and #p == 3 and p[1][1] == 'Please get me an ' and p[2][1] == 'Orange Juice' and p[2][2] and p[3][1] == ', kupo!' and not p[3][2])
who, p = T.read('\30\1\30\3Cid\30\1 : Hm.'); assert(who == 'Cid' and #p == 1 and p[1][1] == 'Hm.' and not p[1][2], 'a name in a colour')
who, p = T.read('You have: 3 left.'); assert(not who and p[1][1] == 'You have: 3 left.')
who, p = T.read('A very long sentence that only then has the sign : and goes on'); assert(not who, 'too long for a name')
who, p = T.read('First line\7Name : x'); assert(not who, 'not at the start')
who, p = T.read('??? : ...'); assert(who == '???' and p[1][1] == '...')
who, p = T.read('Star : \239\31crystal'); assert(p[1][1] == 'Fire crystal')
who, p = T.read(' : '); T.read(''); T.read('\30'); T.read('\127'); T.read('\239'); T.read('X : '); T.read('\30\2')
for i = 0, 255 do T.read(string.char(i)); T.read('A : ' .. string.char(i) .. 'b' .. string.char(i)) end
-- rows: nothing lost, nothing too wide
local function flat(rows) local t = {}; for _, r in ipairs(rows) do for _, q in ipairs(r) do t[#t + 1] = q[1] end end return table.concat(t) end
for _, s in ipairs({ 'one two three', ('word '):rep(80), ('x'):rep(500), ('\227\129\130'):rep(200), 'a\n\nb', ('--testing...foo'):rep(30), 'I', ' ' }) do for _, w in ipairs({ 1, 40, 200, 800 }) do
    local rows = T.rows({ { s }, { 'END', { 1, 1, 1 } } }, 28, w); assert(flat(rows) == (s .. 'END'):gsub('%s', ''), 'nothing lost: ' .. s:sub(1, 20) .. ' ' .. w)
    if w >= 40 then for _, r in ipairs(rows) do local q = r[#r]; assert(q[3] + L.width(q[1], 28) <= w + 0.01, 'too wide: ' .. s:sub(1, 20)) end end
end end
local r = T.rows({ { 'an ' }, { 'Orange Juice', { 1, 1, 1 } }, { ',' } }, 28, 800); assert(#r == 1 and #r[1] == 4 and math.abs(r[1][4][3] - r[1][3][3] - L.width('Juice', 28)) < 0.01, 'the comma stands against the word')
assert(#T.rows({ { 'a\nb' } }, 28, 800) == 2, 'its own line breaks')

-- off to begin with: nothing changes
assert(not o.on); hear(150, 'Kupipi : Hello.' .. W); assert(not T.line)
X.cmd({ command = '/mist balloon' }); assert(o.on, 'the command'); X.cmd({ command = '/mist speech' }); assert(not o.on); X.cmd({ command = '/mist dialogue' }); assert(o.on)
-- a talk: it stays until you confirm, and the next line takes its place
status = 4; local seen = C.seen; hear(150, 'Kupipi : Hello there.' .. W); assert(up() and C.seen == seen + 1, 'in the chat too'); wait(1.5); local t = texts(); assert(t:find('Hello') and t:find('there%.') and t:find('Kupipi'), t)
wait(60); assert(up(), 'it waits as long as the game does'); press(); assert(not up()); wait(0.5); assert(not T.line)
hear(150, 'Kupipi : One.' .. W); wait(1); press(); hear(150, 'Kupipi : Two.' .. W); wait(1); assert(up() and texts():find('Two'), 'the next one')
key(0x1C, true); assert(not up()); hear(150, 'Kupipi : Three.' .. W); wait(0.3); key(0x1C, true); assert(up(), 'a key held down counts once'); key(0x1C, false)
TYPED = 'x'; press(); assert(up(), 'typing in the chat'); TYPED = nil
for _, f in ipairs(X.h.dinput_button) do f({ button = 49, state = 128 }) end; assert(not up(), 'a pad')
hear(150, 'Kupipi : Four.' .. W); wait(0.3); for _, f in ipairs(X.h.dinput_button) do f({ button = 32, state = 9000 }) end; assert(up(), 'its directions do nothing')
for _, f in ipairs(X.h.xinput_button) do f({ button = 12, state = 1 }) end; assert(not up(), 'an XInput pad')
hear(150, 'Kupipi : Bye.' .. W); wait(1); status = 0; wait(0.6); assert(not T.line, 'the talk is over')
-- the letters come one by one
status = 4; o.speed = 10; hear(150, 'Kupipi : abcdefghijklmnopqrst' .. W); wait(0.5); t = texts(); assert(t:find('abc') and not t:find('abcdefghijkl'), t); wait(3); assert(texts():find('abcdefghijklmnopqrst')); o.speed = 0; hear(150, 'Kupipi : zyxwvu' .. W); X.wait(0.1); assert(texts():find('zyxwvu')); o.speed = 60; status = 0; wait(0.6)
-- said in passing: it goes by itself, or when you walk off
hear(150, 'Guard : Move along.'); wait(5); assert(up()); wait(5); assert(not T.line, 'after a while'); hear(150, 'Guard : Move along.' .. W); wait(10); assert(not T.line, 'and with a prompt nobody waits for')
hear(150, 'Guard : Move along.'); wait(0.5); me.x = me.x + 2; wait(0.5); assert(up(), 'a step'); me.x = me.x + 4; wait(0.5); assert(not T.line, 'walked off')
-- a question: it stays while the answers are up
status = 4; hear(150, 'Guard : Well?'); WIN = { query = { name = 'query', rows = {}, lines = {} } }; wait(30); assert(up(), 'you\'re still thinking'); WIN = {}; wait(1); assert(not T.line, 'answered')
-- empty lines clear it; a line that goes on by itself
hear(150, 'Guard : A.' .. W); hear(150, '\127\52\1'); wait(0.4); assert(not T.line, 'the scene changes'); hear(150, 'Guard : B.\127\52\3'); wait(1); assert(up()); status = 0; wait(12); assert(not T.line)
-- what doesn't belong: fights, people, other add-ons, blocked lines
status = 1; hear(150, 'Orc : Raargh!'); assert(not T.line); o.fights = true; hear(150, 'Orc : Raargh!'); assert(up()); o.fights = false; T.line = nil; status = 0
for m = 0, 255 do if m ~= 142 and m ~= 144 and m ~= 150 and m ~= 151 then hear(m, 'Wren : Hello.'); assert(not T.line, 'mode ' .. m) end end
hear(150, 'X : y', { injected = true }); hear(150, 'X : y', { blocked = true }); assert(not T.line)
o.system = false; hear(151, 'A home point.'); assert(not T.line); status = 4; hear(151, 'A home point.'); assert(up() and not T.line.who, 'in a talk always'); o.system = true; T.line = nil; status = 0
-- not in the chat too, nor the game's own copy of it
o.chat = false; seen = C.seen; hear(150, 'Kupipi : Only here.'); hear(190, 'Kupipi : Only here.'); assert(C.seen == seen, 'only here'); hear(9, 'Wren : Hi'); assert(C.seen == seen + 1); status = 1; hear(150, 'Orc : In a fight.'); assert(C.seen == seen + 2, 'not shown here: it is in the chat'); status = 0; o.chat = true; T.line = nil
-- another area
hear(150, 'Guard : Wait!'); for _, f in ipairs(X.h.packet_in) do f({ id = 0x00B, data = ('\0'):rep(32) }) end; assert(not T.line)
-- a face, from a folder; names that aren't file names
local dir = os.tmpname(); os.remove(dir); os.execute('mkdir -p "' .. dir .. '"'); local art = X.dir .. '/art/portraits/mage.png'; os.execute(('cp "%s" "%s/Kupipi.png"; cp "%s" "%s/Rahal (S).png"'):format(art, dir, art, dir))
local dirs = T.dirs(); assert(dirs[1]:find('mistglass[\\/]npcs\\$') and dirs[2]:find('balloon\\portraits\\$') and not dirs[2]:find('mistglass'), dirs[2])
T.dirs = function () return { dir .. '/' } end
assert(not T.face('Later')); os.execute(('cp "%s" "%s/Later.png"'):format(art, dir)); X.wait(5); assert(not T.face('Later'), 'not looked for every frame'); X.wait(25); assert(T.face('Later'), 'a picture added while you play')
assert(T.face('Kupipi') and not T.face('Nobody') and not T.face('Rahal') and T.face('Rahal', true) and T.face('Kupipi', true) and not T.face('../Kupipi') and not T.face('???') and not T.face(nil))
for i = 1, 40 do T.face('N' .. i) end; assert(T.face('Kupipi'), 'read again')
-- every skin, every size, long and short; in Edit Mode with nothing said
for _, skin in ipairs(require('mist.skins').order) do D.skin = skin; for _, s in ipairs({ 'Kupipi : Hi.' .. W, 'Nobody : ' .. ('A long one. '):rep(60) .. W, 'No name.' }) do status = 4; hear(150, s); wait(0.4) end end; D.skin = 'glass'
hear(150, 'Kupipi : ' .. ('A long one. '):rep(40) .. 'THEEND' .. W); wait(12); assert(texts():find('THEEND'), 'all of it fits'); T.line = nil; status = 0
X.cmd({ command = '/mist edit' }); assert(texts():find('Moogle'), 'a sample to move'); X.cmd({ command = '/mist edit' }); wait(0.3)
-- its settings page
OPENPAGE('chat', 'talk'); X.frame(); for _, id in ipairs({ 'talk.system', 'talk.faces', 'talk.chat', 'talk.alone' }) do local k = id:match('%.(.+)'); local was = o[k]; PRESS(id, X.frame); assert(o[k] == not was, id); PRESS(id, X.frame); assert(o[k] == was) end; require('mist.config').open[1] = false
-- the window's own styles: the buttons, every skin, and the rest of the screen keeps its own look
for _, q in ipairs(T.STYLES) do D.skin = 'glass'; OPENPAGE('chat', 'talk'); PRESS('talk.style.' .. q[1], X.frame); assert(o.style == q[1], 'style ' .. q[1])
    for _, skin in ipairs(require('mist.skins').order) do D.skin = skin; X.wait(0.1); for _, s in ipairs({ 'Kupipi : Hi.' .. W, 'Nobody : ' .. ('A long one. '):rep(40) .. 'THEEND' .. W, 'No name.' }) do
        status = 4; hear(150, s); wait(0.3); local a, p, l, u = L.a, L.paper, L.laid, L.outline; X.frame(); assert(L.a == a and L.paper == p and L.laid == l and L.outline == u, 'put back')
        T.line.at = -999; assert(texts():find(s:find('THEEND') and 'THEEND' or s:find('Hi') and 'Hi' or 'name'), q[1] .. ' ' .. skin) end end end
o.style = 'gone'; X.frame(); assert(texts() ~= '', 'a style we no longer have'); PRESS('talk.style.skin', X.frame); assert(o.style == 'skin'); require('mist.config').open[1] = false; D.skin = 'glass'; T.line = nil; status = 0; X.wait(0.2)
-- a cutscene: it stays, and the chat goes if you like
local SC, playing = require('mist.scene'), nil; playing = SC.playing; SC.playing = function () return true end; D.scenes = true; status = 4; hear(150, 'Kupipi : In a scene.' .. W); wait(1)
local drew, cd = 0, C.draw; C.draw = function (...) drew = drew + 1; return cd(...) end
X.frame(); assert(drew == 1 and texts():find('scene')); o.alone = true; drew = 0; X.frame(); assert(drew == 0 and texts():find('scene'), 'only the words'); o.alone = false; C.draw = cd; SC.playing = playing; status = 0; wait(1)
-- older settings get it, turned off
local Y = require('mist.layout'); local old = { version = 6 }; Y.fill(old); assert(old.talk.on == false and old.talk.stay == 8)
io.stderr:write('TALK TESTS PASSED\n')
