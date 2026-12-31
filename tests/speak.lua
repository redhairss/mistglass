-- voices for quests + going on by itself. usage: luajit tests/mock.lua addon/mistglass speak
local X = TALK; local D, T, S, RD = X.store.data, require('mist.talk'), require('mist.speak'), require('mist.radio'); local o = D.speak
local SC = require('mist.scene'); local ffi = require('ffi')
local status, scene = 0, false; SC.playing = function () return scene end
local ent, count = vana.game.entity, vana.game.entity_count; local folk = { [5] = { name = 'Ailbeche', race = 31 }, [6] = { name = 'Exoroche', race = 3 }, [7] = { name = 'Gumbah', race = 8 }, [8] = { name = 'Odd', race = 0 } }
vana.game.entity_count = function () return 9 end
vana.game.entity = function (i) if folk[i] then return folk[i] end local e = ent(i); if e and i == 0x401 then e.status = status end return e end
-- a folder of our own, with the game's kind of paths
local dir = os.tmpname(); os.remove(dir); os.execute('mkdir -p "' .. dir .. '/work" "' .. dir .. '/saved"')
local op, rm, rn = io.open, os.remove, os.rename; local function fix(p) return (p:gsub('\\', '/')) end
io.open = function (p, m) return op(fix(p), m) end; os.remove = function (p) return rm(fix(p)) end; os.rename = function (a, b) return rn(fix(a), fix(b)) end
S.dir = function () return dir .. '\\' end
local function put(n, s) local f = assert(io.open(dir .. '/' .. n, 'wb')); f:write(s or ''); f:close() end
local function get(n) local f = io.open(dir .. '/' .. n, 'rb'); if not f then return nil end local s = f:read('*a'); f:close(); return s end
local ran, opened = {}, {}; RD.mci = function (c) if c:find('mistsay') then ran[#ran + 1] = c end return '' end
vana.ashita.execute = function (f, a) opened[#opened + 1] = { f, a }; return true end
local keys = ffi.new('uint8_t[256]')
local presses, was = 0, false
local enters, focus = 0, true; vana.system = vana.system or {}; vana.system.focused = function () return focus end; S.enter = function () enters = enters + 1 end
local function step() X.wait(0.05); ffi.fill(keys, 256); for _, f in ipairs(X.h.key_state) do f({ data_raw = keys, size = 256 }) end local on = keys[0x1C] ~= 0; if on and not was then presses = presses + 1 end was = on end
local function wait(s) local till = os.clock() + s; repeat step() until os.clock() >= till end   -- (drawing takes time too)
local function hear(s, mode) for _, f in ipairs(X.h.text_in) do f({ mode = mode or 150, message = s }) end end
local function pack(id, d) for _, f in ipairs(X.h.packet_in) do f({ id = id, data = d }) end end
local function w16(n) return string.char(n % 256, math.floor(n / 256)) end
local function begin(zone, id) status = 4; pack(0x032, ('\0'):rep(10) .. w16(zone) .. w16(id) .. ('\0'):rep(6)); wait(0.1) end
local function done() status = 0; wait(3) end
local function played() local n = 0; for _, c in ipairs(ran) do if c == 'play mistsay' then n = n + 1 end end return n end
local W = '\127\49'
wait(1)
-- off to begin with: no program, no files, no presses
assert(o.on == false and o.auto == false and o.where == 'quests'); begin(231, 508); hear('Ailbeche : Hello.' .. W); wait(20); assert(#opened == 0 and presses == 0 and #ran == 0 and not get('work/ask-1.txt')); done()
-- turned on without the download: said once, nothing else changes
X.cmd({ command = '/mist speak on' }); wait(1); assert(o.on and S.state == 'missing' and #opened == 0, S.state); begin(231, 508); hear('Ailbeche : Hello.' .. W); wait(1); assert(#ran == 0); done()
-- with it: found by itself, started once
put('helper.py'); put('pythonw.exe'); wait(12); assert(S.state == 'starting' and #opened == 1 and opened[1][1] == dir .. '\\pythonw.exe' and opened[1][2] == '"' .. dir .. '\\helper.py"', S.state); assert(get('work/alive.txt'))
put('work/ready.txt', '1'); wait(0.5); assert(S.state == 'ready' and #opened == 1)
-- the settings page says how it is, as it changes; quest givers with an older script count too
do
    local CF = require('mist.config'); CF.open[1] = true; CF.go('chat', 'talk'); wait(0.3)
    local function shows(s) local all = {}; X.capture(function (k, a, b, c, d, e, s2) if k == 'TXT' then all[#all + 1] = tostring(s2) end end); all = table.concat(all, ' '); return all:find(s, 1, true) ~= nil, all end
    local ok, all = shows('The voices are ready'); if os.getenv('SHOW') then io.stderr:write(all .. '\n') end assert(ok, 'ready is shown')
    S.state = 'starting'; assert(shows('The voices are starting')); S.state = 'ready'; assert(shows('The voices are ready')); CF.open[1] = false; wait(0.2)
end
assert(S.quests[241][333] and S.quests[241][335], 'Illu Bohjaa')
-- an answer left from an earlier time is never played
assert(S.n > 1000000, 'numbers go on from the clock'); assert(S.how == 'a real Enter'); S.how = nil
put('work/' .. (S.n + 1) .. '.txt', 'old.wav 2000\nEND\n'); put('work/1.txt', 'old.wav 2000\nEND\n'); begin(231, 508); hear('Exoroche : New words.' .. W); wait(2); assert(played() == 0, 'an old answer'); done()
-- a quest line goes to it with the right voice; its sentences are played in turn
begin(231, 508); assert(S.scene.quest); hear('Ailbeche : My father is a knight! \30\2Orange Juice\30\1, please.' .. W); local n = S.n
assert(get('work/ask-' .. n .. '.txt') == 'boy\nMy father is a knight! Orange Juice, please.', get('work/ask-' .. n .. '.txt'))
wait(1); assert(played() == 0); put('work/' .. n .. '.txt', 'aa.wav 2000\r\n'); wait(0.2); assert(played() == 1 and ran[#ran - 2]:find('saved\\aa.wav', 1, true), 'the first sentence at once')
wait(1); put('work/' .. n .. '.txt', 'aa.wav 2000\r\nbb.wav 1000\r\nEND\r\n'); wait(0.6); assert(played() == 1, 'not over each other'); wait(0.7); assert(played() == 2); wait(20); assert(presses == 0, 'auto-advance is off')
-- you go on yourself: it stops talking
hear('Exoroche : Enough!' .. W); assert(get('work/ask-' .. S.n .. '.txt'):find('^elvaan_m\n') and get('work/skip.txt') == tostring(S.n - 1)); put('work/' .. S.n .. '.txt', 'cc.wav 9000\nEND\n'); wait(0.5); local p = played(); hear('Gumbah : Hm.' .. W); assert(ran[#ran] == 'close mistsay' and get('work/ask-' .. S.n .. '.txt'):find('^galka\n')); done(); assert(not S.scene and not S.line)
-- auto-advance: not before the voice is done
X.cmd({ command = '/mist auto on' }); assert(o.auto); begin(231, 508); hear('Exoroche : A long story.' .. W); wait(3); assert(presses == 0, 'waits for the voice to be made'); put('work/' .. S.n .. '.txt', 'dd.wav 6000\n'); wait(5.5); assert(presses == 0, 'still talking'); wait(3); assert(presses == 0, 'more may come')
put('work/' .. S.n .. '.txt', 'dd.wav 6000\nee.wav 2000\nEND\n'); wait(2); assert(presses == 0, 'its last sentence'); wait(1.2); assert(presses == 1, 'then it goes on, ' .. presses); wait(1.3); assert(presses == 1 and enters == 1, 'it stayed: a real Enter, ' .. presses .. ' ' .. enters); wait(10); assert(presses + enters == 3, 'three tries at most ' .. presses .. ' ' .. enters); assert(not S.how); hear('Exoroche : Yes.' .. W); assert(not S.how, 'you pressed it, not us'); focus = false
-- never at a question, never while you type, never into another window
hear('Exoroche : Hm.' .. W); put('work/' .. S.n .. '.txt', 'ff.wav 500\nEND\n'); p, n = presses, enters; wait(4); assert(presses == p and enters == n, 'the game is behind'); focus = true; S.how = 'a held key'; presses = 1
hear('Exoroche : Well?' .. W); put('work/' .. S.n .. '.txt', 'ff.wav 500\nEND\n'); WIN = { query = { name = 'query', rows = {}, lines = {} } }; wait(20); assert(presses == 1, 'a question'); WIN = {}; TYPED = 'x'; wait(5); assert(presses == 1, 'typing'); TYPED = nil; wait(1); assert(presses > 1); done()
-- a line that goes on by itself isn't cut off by the next
begin(231, 508); hear('Exoroche : First.\127\52\1'); local a = S.n; put('work/' .. a .. '.txt', 'gg.wav 3000\nEND\n'); wait(0.5); p = played(); hear('Exoroche : Second.' .. W); put('work/' .. S.n .. '.txt', 'hh.wav 1000\nEND\n'); wait(1.5); assert(played() == p, 'the first is still talking'); wait(2); assert(played() == p + 1); done()
-- a shop: silent, and at your own pace
p = presses; n = S.n; begin(231, 9999); assert(not S.scene.quest); hear('Shopkeeper : Welcome!' .. W); wait(20); assert(S.n == n and presses == p); done()
o.where = 'scenes'; begin(231, 9999); hear('Shopkeeper : Welcome!' .. W); assert(S.n == n + 1); wait(20); assert(presses == p, 'voices for all, but no going on'); o.where = 'quests'; done()
-- a cutscene that is no quest we know goes on too, at reading speed
scene = true; begin(231, 9999); hear('Lion : Look!' .. W); wait(2); assert(presses == p); wait(1.5); assert(presses > p); scene = false; done()
-- the voice never comes: it goes on all the same
begin(231, 508); p = presses; hear('Exoroche : Hm, well.' .. W); wait(11); assert(presses == p); wait(4); assert(presses > p); done()
-- auto-advance without any voices: a long line gets longer
X.cmd({ command = '/mist speak off' }); wait(0.5); assert(S.state == 'off' and not get('work/ready.txt'), 'the program is told to close'); begin(231, 508); p = presses; hear('Exoroche : ' .. ('word '):rep(40) .. W); wait(13); assert(presses == p); wait(3); assert(presses > p); done()
-- scenes when you enter an area, and the other kinds of packet
S.packet({ id = 0x00A, data = ('\0'):rep(0x1F) .. '\4' .. ('\0'):rep(0x42) .. w16(231) .. w16(508) .. ('\0'):rep(20) }); assert(S.scene and S.scene.quest and S.scene.id == 508); S.over()
S.packet({ id = 0x00A, data = ('\0'):rep(0x62) .. w16(231) .. w16(508) .. ('\0'):rep(20) }); assert(not S.scene, 'no scene')
S.packet({ id = 0x034, data = ('\0'):rep(0x2A) .. w16(231) .. w16(508) .. ('\0'):rep(8) }); assert(S.scene.quest); S.packet({ id = 0x00B, data = '' }); assert(not S.scene)
-- the same name, the same voice; moogles; story people
assert(S.voice('Odd') == S.voice('Odd') and S.voice('Moogle') == 'moogle' and S.voice('Prishe') == 'elvaan_f' and S.voice(nil))
-- it closed on its own: started again
X.cmd({ command = '/mist speak on' }); wait(0.5); put('work/ready.txt', '1'); wait(0.5); assert(S.state == 'ready'); local n2 = #opened; os.remove(dir .. '/work/ready.txt'); wait(6); assert(#opened == n2 + 1 and S.state == 'starting', S.state); X.cmd({ command = '/mist speak off' }); wait(0.5)
-- the program can't start
X.cmd({ command = '/mist speak on' }); wait(0.5); put('work/failed.txt'); wait(0.5); assert(S.state == 'failed'); begin(231, 508); hear('Exoroche : Hm.' .. W); wait(1); done(); assert(not X.store.failed)
os.execute('rm -r "' .. dir .. '"'); print('speak OK')
