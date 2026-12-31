-- Voices for quests and missions, and going on by itself. The voices are a separate, optional download (Mistglass Voices): a small program
-- with a voice model that makes the sound on this PC. Mistglass hands it each line and plays what comes back. Without it nothing here is needed.
local RD, T = require('mist.radio'), require('mist.talk')
local bit = require('bit')
-- (n goes on from the clock, so a line never gets the number, and the answer, of one from an earlier time; a real Enter is what the game takes)
local S = { scene = nil, line = nil, n = os.time() - 1700000000, how = 'a real Enter', state = 'off', quests = require('mist.speakscenes') }
S.PAGE = 'https://github.com/redhairss/mistglass-voices/releases/latest'
local SPOKEN = { [142] = true, [144] = true, [150] = true }
local BY_RACE = { 'hume_m', 'hume_f', 'elvaan_m', 'elvaan_f', 'taru_m', 'taru_f', 'mithra', 'galka', [29] = 'girl', [30] = 'girl', [31] = 'boy' }
local ANY = { 'hume_m', 'hume_f', 'elvaan_m', 'elvaan_f' }
-- story people whose look doesn't tell the game's race
local CAST = { ['Shantotto'] = 'taru_f', ['Ajido-Marujido'] = 'taru_m', ['Apururu'] = 'taru_f', ['Prishe'] = 'elvaan_f', ['Ulmia'] = 'elvaan_f', ['Tenzen'] = 'hume_m', ['Cid'] = 'hume_m',
    ['Cornelia'] = 'hume_f', ['Lion'] = 'hume_f', ['Zeid'] = 'galka', ['Aldo'] = 'hume_m', ['Gilgamesh'] = 'hume_m', ['Nanaa Mihgo'] = 'mithra', ['Semih Lafihna'] = 'mithra', ['Trion'] = 'elvaan_m',
    ['Pieuje'] = 'elvaan_m', ['Halver'] = 'elvaan_m', ['Curilla'] = 'elvaan_f', ['Kupipi'] = 'taru_f', ['Aphmau'] = 'girl', ['Volker'] = 'hume_m', ['Naji'] = 'hume_m', ['Ayame'] = 'hume_f', ['Iron Eater'] = 'galka' }
local HOLD, SLOW, READ = 0.12, 12, 14              -- seconds a press lasts; the longest wait for a voice; letters a second to read without one

function S.dir() return vana.paths.install .. '\\settings\\addons\\mistglass\\voices\\' end
function S.folder() vana.fs.create_dir(S.dir()); vana.system.open_folder(S.dir()) end
local function there(p) local f = io.open(p, 'rb'); if f then f:close(); return true end return false end
function S.installed() return there(S.dir() .. 'helper.py') and there(S.dir() .. 'pythonw.exe') end
local function write(name, s)                      -- (written aside and then renamed: never read half done)
    local p = S.dir() .. 'work\\' .. name
    local f = io.open(p .. '.new', 'wb')
    if not f then return false end
    f:write(s); f:close(); os.remove(p)
    return os.rename(p .. '.new', p) and true or false
end
local function read(name) local f = io.open(S.dir() .. 'work\\' .. name, 'rb'); if not f then return nil end local s = f:read('*a'); f:close(); return (s:gsub('\r', '')) end

-- the scene the server starts: is it a quest's or a mission's?
local function u16(d, at) return (d:byte(at + 1) or 0) + (d:byte(at + 2) or 0) * 256 end
function S.packet(e)
    local d, zone, id = e.data, nil, nil
    if e.id == 0x00B then S.over(); return end
    if type(d) ~= 'string' or e.injected then return end
    if e.id == 0x032 or e.id == 0x033 then zone, id = u16(d, 0x0A), u16(d, 0x0C)
    elseif e.id == 0x034 then zone, id = u16(d, 0x2A), u16(d, 0x2C)
    elseif e.id == 0x00A and d:byte(0x20) == 4 then zone, id = u16(d, 0x62), u16(d, 0x64) end
    if not zone then return end
    S.over()
    S.scene = { zone = zone, id = id, quest = S.quests[zone] and S.quests[zone][id] ~= nil or false, at = os.clock() }
    if S.watch then vana.log(('mistglass voices: scene %d in area %d, %s'):format(id, zone, S.scene.quest and 'a quest or mission' or 'not a quest')) end
end
local function spoken(o) return S.scene.quest or o.where == 'scenes' end
local function wanted(o) return o.on and spoken(o) or o.auto and (S.scene.quest or S.cutscene) end     -- (talk in a shop goes at your own pace)

local function stop() if S.playing then RD.mci('close mistsay') end S.playing = nil end
local function moved(how)                          -- after our own press: did the game go on?
    if not S.sent then return end
    if os.clock() - (S.sent_at or 0) > 1 then S.sent = nil; return end   -- (too late to be ours: you pressed it)
    if S.how ~= S.sent then vana.log('mistglass auto-advance: ' .. how .. ' after ' .. S.sent) end
    S.how, S.sent = S.sent, nil
end
function S.hush()                                  -- no more of what was being said
    stop()
    if S.n > 0 and S.state == 'ready' and S.line then write('skip.txt', tostring(S.n)) end
    S.line, S.press = nil, nil
end
function S.over() moved('the talk went on or ended'); S.hush(); S.scene, S.after = nil, nil end

function S.voice(who)
    if not who then return 'hume_f' end
    if who:find('Moogle', 1, true) then return 'moogle' end
    if CAST[who] then return CAST[who] end
    for i = 0, vana.game.entity_count() - 1 do
        local e = vana.game.entity(i)
        if e and e.name == who then if BY_RACE[e.race] then return BY_RACE[e.race] end break end
    end
    local h = 0                                    -- (nobody knows: always the same voice for the same name)
    for i = 1, #who do h = (h * 31 + who:byte(i)) % 100003 end
    return ANY[h % #ANY + 1]
end

function S.text_in(e, o)
    if not (o.on or o.auto) or e.blocked or e.injected or type(e.message) ~= 'string' or #e.message > 2048 then return end
    local mode = bit.band(e.mode or 0, 0xFF)
    if not SPOKEN[mode] and mode ~= 151 or not S.scene or not T.talking() then return end
    local ends = T.ending(e.message)
    local who, parts = T.read(e.message)
    local t = {}
    for i, p in ipairs(parts) do t[i] = p[1] end
    local text = table.concat(t):gsub('%s+', ' ')
    local old = S.line
    moved('the next line came')
    if text == '' then if ends ~= 'auto' then S.hush() end return end
    if not wanted(o) then S.hush(); return end
    local l = { text = text, wait = ends == 'wait', at = os.clock(), files = {}, next = 1 }
    if o.on and spoken(o) and S.state == 'ready' and SPOKEN[mode] and text:find('%w') then
        l.n = S.n + 1; l.ask = S.voice(who) .. '\n' .. text
        if old and not old.wait and not old.done then l.before = old else S.hush() end   -- (it went on by itself: let that one finish)
        S.n = l.n; os.remove(S.dir() .. 'work\\' .. l.n .. '.txt')
        if not write('ask-' .. l.n .. '.txt', l.ask) then l.n = nil end
    else S.hush() end
    l.done = not l.n; S.line = l
end

local function pump(l, o, now)                     -- plays what has come back, one sentence after the other
    if l.done then return end
    if S.playing then if now < S.playing then return end stop() end
    if l.before then pump(l.before, o, now); if not l.before.done then return end l.before = nil end
    if not l.all and now >= (l.look or 0) then
        l.look = now + 0.04
        local s = read(l.n .. '.txt')
        if s then
            l.files = {}
            for f, ms in s:gmatch('(%w+%.wav) (%d+)\n') do l.files[#l.files + 1] = { f, tonumber(ms) / 1000 } end
            if s:find('END\n', 1, true) or s:find('CUT\n', 1, true) then l.all = true; os.remove(S.dir() .. 'work\\' .. l.n .. '.txt') end
        end
    end
    local f = l.files[l.next]
    if f then
        l.next = l.next + 1
        if RD.mci('open "' .. S.dir() .. 'saved\\' .. f[1] .. '" type mpegvideo alias mistsay') then
            RD.mci('setaudio mistsay volume to ' .. math.floor(o.volume * 1000 + 0.5))
            if RD.mci('play mistsay') then S.playing, l.heard = now + f[2] + 0.12, true else RD.mci('close mistsay') end
        end
    elseif l.all or now - l.at > SLOW and not l.heard then l.done = true end
    if l.done then l.finished = now end
end

local function program(o, now)                     -- starts it when voices are wanted, and tells it we're still here
    if not o.on then if S.state == 'ready' or S.state == 'starting' then S.hush(); os.remove(S.dir() .. 'work\\ready.txt') end S.state = 'off'; return end
    if S.state == 'off' then
        if not S.installed() then S.state = 'missing'; S.look = now + 10; return end
        vana.fs.create_dir(S.dir() .. 'work')
        for _, f in ipairs({ 'ready.txt', 'failed.txt', 'skip.txt' }) do os.remove(S.dir() .. 'work\\' .. f) end
        write('alive.txt', '1'); S.beat = now + 5
        S.state, S.since = 'starting', now
        if not vana.ashita.execute(S.dir() .. 'pythonw.exe', '"' .. S.dir() .. 'helper.py"') then S.state = 'failed' end
    elseif S.state == 'missing' then if now > S.look then S.state = 'off' end
    elseif S.state == 'starting' then
        if there(S.dir() .. 'work\\ready.txt') then S.state = 'ready'; vana.log('mistglass voices: ready after ' .. ('%.1f'):format(now - S.since) .. ' s')
        elseif there(S.dir() .. 'work\\failed.txt') or now - S.since > 60 then S.state = 'failed'; vana.log('mistglass voices: did not start, see log.txt in ' .. S.dir()) end
    end
    if (S.state == 'ready' or S.state == 'starting') and now > S.beat then
        S.beat = now + 5; write('alive.txt', '1')
        if S.state == 'ready' and not there(S.dir() .. 'work\\ready.txt') then S.hush(); S.state = 'off'; vana.log('mistglass voices: the program closed, starting it again') end
    end
end

function S.tick(st, o)
    S.watch = o.on or o.auto
    if S.let_go and os.clock() >= S.let_go then S.let_go = nil; S.user.keybd_event(0x0D, 0x1C, 2, 0) end
    local now = os.clock()
    if now >= (S.next_look or 0) then S.next_look = now + 0.25; program(o, now) end
    local l = S.line
    if S.scene and now - S.scene.at > 2 and not T.talking() then
        S.after = S.after or now
        if now - S.after > 0.5 and (not l or l.wait or l.done) then S.over(); return end
    else S.after = nil end
    if not l then return end
    pump(l, o, now)
    -- go on by itself: never while it's still talking, never at a question, never while you type
    if not o.auto or not S.scene or not (S.scene.quest or S.cutscene) or not l.wait or (l.pressed or 0) >= 3 or not l.done or not T.talking() or T.asking() or require('mist.keys').chatting() then return end
    local ready = l.heard and l.finished + o.gap or l.at + math.max(2, #l.text / READ) + o.gap
    if now < ready or l.again and now < l.again or not vana.system.focused() then return end
    -- the game's own keyboard first; if the line stays, a real Enter, as if you pressed it
    l.pressed = (l.pressed or 0) + 1; l.again = now + 1.2
    if S.how == 'a real Enter' or l.pressed > 1 and S.how ~= 'a held key' then S.sent = 'a real Enter'; S.enter() else S.sent = 'a held key'; S.press = now + HOLD end
    S.sent_at = now
    if l.pressed == 3 then S.how = nil; vana.log('mistglass auto-advance: the line stayed after three presses') end
end
local ffi = require('ffi')
pcall(ffi.cdef, 'void __stdcall keybd_event(unsigned char, unsigned char, unsigned long, uintptr_t);')
function S.enter()
    local ok, user = pcall(ffi.load, 'user32')
    if not ok then return end
    user.keybd_event(0x0D, 0x1C, 0, 0); S.let_go = os.clock() + HOLD; S.user = user
end
function S.events()
    vana.on('key_state', function (e)
        if not S.press then return end
        if os.clock() > S.press then S.press = nil; return end
        ffi.cast('uint8_t*', e.data_raw)[0x1C] = 0x80
    end)
end
function S.release() S.hush(); if S.state == 'ready' then os.remove(S.dir() .. 'work\\ready.txt') end S.state = 'off' end
return S
