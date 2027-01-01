-- Radio: a shuffle of the VanaSync albums on this computer (and your own MP3s), played inside the game: no browser.
-- Windows' own player (MCI, winmm.dll) does the playing. While it plays, the game's music is turned down to nothing the
-- way VanaSync's add-on does it (packet 0x060, the client's music volume); sounds and voices stay.
-- No music comes with Mistglass: the songs are VanaSync's, where the launcher put them.
local L, ffi = require('mist.lib'), require('ffi')
local R = { albums = {}, songs = {}, round = {}, at = 0, state = 'stopped', pos = 0, len = 0 }
R.FULL = 127
pcall(ffi.cdef, 'unsigned long __stdcall mciSendStringA(const char*, char*, unsigned int, void*);')
local winmm, answer
-- one order to Windows' player: its answer, or nil when it refuses
function R.mci(order)
    if not winmm then winmm, answer = ffi.load('winmm'), ffi.new('char[256]') end
    if winmm.mciSendStringA(order, answer, 256, nil) ~= 0 then return nil end
    return ffi.string(answer)
end

---------------------------------------------------------------- the songs
local function read(path)
    local f = io.open(path, 'rb')
    if not f then return nil end
    local d = f:read('*a'); f:close()
    local ok, t = pcall(vana.json.decode, d)
    return ok and type(t) == 'table' and t or nil
end
local PLAIN = { ['\226\128\153'] = "'", ['\226\128\152'] = "'", ['\226\128\147'] = '-', ['\226\128\148'] = '-', ['\226\128\156'] = '"', ['\226\128\157'] = '"' }
local function words(s, other)                     -- only letters our font has
    s = type(s) == 'string' and s or ''
    s = s:gsub('^.*\239\189\156', ''):gsub('\226\128[\147-\157]', PLAIN):gsub('[\224-\244][\128-\191]+', ''):gsub('^%s+', ''):gsub('%s+$', ''):gsub('^%(([^()]*)%)$', '%1')
    return s ~= '' and s or other or ''
end
local function folder(p) return vana.fs.is_dir(p) and (vana.fs.list(p, '', 'files') or {}) or {} end
local function mp3(p)
    for _, n in ipairs(folder(p)) do if n:lower():match('%.mp3$') then return p .. '\\' .. n, n end end
end
function R.own() return vana.paths.install .. '\\settings\\addons\\mistglass\\music' end
function R.find()
    local kit = vana.paths.install:gsub('[\\/]+$', ''):gsub('[\\/][^\\/]+$', '') .. '\\vanasync'
    local data = (os.getenv('LOCALAPPDATA') or '') .. '\\VanaSync'
    local albums, songs, used = {}, {}, {}
    local function album(id, name) local a = { id = id, name = name, n = 0 }; albums[#albums + 1] = a; return a end
    local function add(a, id, path, title, artist)
        if songs[id] then return end
        songs[id] = { id = id, path = path, title = title, artist = artist, album = a.name, of = a.id }; a.n = a.n + 1
    end
    local pack = {}
    local list = read(kit .. '\\battle-pack.json') or {}
    for _, e in pairs(list) do if type(e) == 'table' and e.file then pack[e.sha256:sub(1, 32)] = e.file end end
    for _, e in ipairs(list.extras or {}) do pack[e.sha256:sub(1, 32)] = e.file end
    local cat = read(kit .. '\\catalog.json') or {}
    for _, set in ipairs(cat.sets or {}) do
        for _, t in ipairs(set.tracks or {}) do used[t.id] = true end
        if set.group == 'album' then
            local a = album(set.id, words(set.name, set.id))
            for _, t in ipairs(set.tracks or {}) do
                local path = pack[t.id] and kit .. '\\battle-pack\\' .. pack[t.id]
                if not path or not vana.fs.exists(path) then path = mp3(data .. '\\tracks\\' .. t.id) end
                if path then add(a, t.id, path, words(t.title, 'Untitled'), words(t.artist)) end
            end
        end
    end
    local gone, a = {}, album('L001', 'Launcher songs')
    for _, r in ipairs(cat.replacements or {}) do if r.launcher then gone[r.launcher] = true end end
    local shelf = {}
    for id, e in pairs((read(data .. '\\launcher.json') or {}).entries or {}) do
        used[id] = true
        if not gone[e.source] and e.status == 'available' then shelf[#shelf + 1] = { id, e } end
    end
    table.sort(shelf, function (x, y) return x[1] < y[1] end)
    for _, s in ipairs(shelf) do
        local path = mp3(data .. '\\tracks\\' .. s[1])
        if path then add(a, s[1], path, words(s[2].title, 'Untitled'), words(s[2].artist)) end
    end
    a = album('mine', 'My own songs')
    for _, id in ipairs(vana.fs.is_dir(data .. '\\tracks') and vana.fs.list(data .. '\\tracks', '', 'folders') or {}) do
        local m = not used[id] and read(data .. '\\tracks\\' .. id .. '\\meta.json')      -- (added in VanaSync, and ticked as listening music there)
        if m and m.origin == 'import' and m.listening and not m.removed then
            local path, n = mp3(data .. '\\tracks\\' .. id)
            if path then add(a, id, path, words(m.title, n:sub(1, -5)), words(m.artist)) end
        end
    end
    for _, n in ipairs(folder(R.own())) do
        if n:lower():match('%.mp3$') then add(a, 'file/' .. n, R.own() .. '\\' .. n, words(n:sub(1, -5), 'Untitled'), '') end
    end
    -- a folder in there is an album of its own, by its name; a song is "Title.mp3" or "Artist - Title.mp3"
    local own = vana.fs.is_dir(R.own()) and vana.fs.list(R.own(), '', 'folders') or {}
    table.sort(own)
    for _, f in ipairs(own) do
        a = album('own/' .. f, words(f, 'My album'))
        for _, n in ipairs(folder(R.own() .. '\\' .. f)) do
            if n:lower():match('%.mp3$') then
                local who, title = n:sub(1, -5):match('^(.-) %- (.+)$')
                add(a, 'file/' .. f .. '/' .. n, R.own() .. '\\' .. f .. '\\' .. n, words(title or n:sub(1, -5), 'Untitled'), words(who))
            end
        end
    end
    R.albums = {}
    for _, x in ipairs(albums) do if x.n > 0 then R.albums[#R.albums + 1] = x end end
    R.songs, R.found = songs, true
end

---------------------------------------------------------------- the shuffle: every song once before any comes again
local function pool(o)
    local t = {}
    for id, s in pairs(R.songs) do if o['album_' .. s.of] ~= false then t[#t + 1] = id end end
    table.sort(t)
    return t
end
local seeded
local function shuffle(o, last)
    local t = pool(o)
    -- (Lua's random numbers begin the same way every time the game starts, and so did the songs)
    if not seeded then seeded = true; math.randomseed(os.time() + math.floor(os.clock() * 1000) % 1000 / 1000); for _ = 1, 10 do math.random() end end
    for i = #t, 2, -1 do local j = math.random(i); t[i], t[j] = t[j], t[i] end
    if #t > 1 and t[1] == last then t[1], t[2] = t[2], t[1] end
    return t
end
function R.song() return R.songs[R.round[R.at] or ''] end
local function step(o, by)
    local last = R.round[R.at]
    if by < 0 then R.at = math.max(1, R.at - 1) else R.at = R.at + 1 end
    while R.round[R.at] and (not R.song() or o['album_' .. R.song().of] == false) and R.at > 0 do R.at = R.at + (by < 0 and -1 or 1) end   -- (its album was unticked)
    if not R.round[R.at] then R.round, R.at = shuffle(o, last), 1 end
    return R.song() ~= nil
end

---------------------------------------------------------------- playing
local function volume(o) R.mci('setaudio mistradio volume to ' .. math.floor(o.volume * 1000 + 0.5)) end
local function close() if R.open then R.open = false; R.mci('close mistradio') end R.pos, R.len = 0, 0 end
local function start(o)
    close()
    local s = R.song()
    if not s or s.path:find('"', 1, true) or not R.mci('open "' .. s.path .. '" type mpegvideo alias mistradio') then return false end
    R.open = true
    R.mci('set mistradio time format milliseconds')
    R.len = tonumber(R.mci('status mistradio length') or '') or 0
    volume(o)
    if not R.mci('play mistradio') then close(); return false end
    R.state, R.note, R.next_look = 'playing', nil, 0
    return true
end
function R.go(o, by)                               -- the next song that plays; one that can't is passed over
    R.held = nil
    if not R.found then R.find() end
    local tries = #pool(o)
    if tries == 0 then R.stop(); R.note = next(R.songs) and 'No album is ticked in /mist' or 'No songs found'; return end
    for i = 1, tries do
        if step(o, i == 1 and by or 1) and start(o) then return end
    end
    R.stop(); R.note = 'The songs could not be played'
end
function R.play(o)
    R.held = nil
    if R.state == 'playing' then return end
    if R.state == 'paused' and R.open and R.mci('resume mistradio') then R.state, R.next_look = 'playing', 0; return end
    R.go(o, 1)
end
function R.pause() if R.state == 'playing' then R.mci('pause mistradio'); R.state = 'paused' end R.away, R.held = nil, nil end
function R.stop() close(); R.state, R.away, R.held = 'stopped', nil, nil end

---------------------------------------------------------------- the game's own music
local function u16(n) return string.char(n % 256, math.floor(n / 256)) end
local function game_music(level, fade)
    pcall(vana.packets.inject, true, 0x060, '\0\0\0\0' .. u16(fade or 0) .. string.char(level, 0))
end
-- the game starts a track at its own volume when a fight begins or ends, so it's asked again and again; and a few
-- times more when it gets its music back, so one lost request can't leave the game silent
local quiet, asked, back = false, 0, nil
local function hush(now, on)
    if on then
        if not quiet or now - asked >= (now < (R.burst or 0) and 0.25 or 1) then game_music(0, quiet and 0 or 30); asked = now end
        quiet, back = true, nil
    elseif quiet then quiet, back, asked = false, now, now; game_music(R.FULL, 30)
    elseif back and now - asked >= 1 then
        asked = now; game_music(R.FULL)
        if now - back > 3 then back = nil end
    end
end
function R.packet(e)                              -- a zone-in, or a new track: quiet at once
    if e.id == 0x00A or e.id == 0x05F then asked = 0; R.burst = os.clock() + 2 end
end
function R.unload()
    R.stop()
    if quiet or back then quiet, back = false, nil; game_music(R.FULL) end
end

-- A cutscene has its own music: the radio waits, and goes on a little after (one part often follows another, with a zone in
-- between). Only what was playing when it began is paused: press play during one and it plays.
local function scene_wait(o, now, world, scene)
    if scene and o.scenes ~= false then
        R.scene_at = now
        if not R.scene then
            R.scene = true
            if R.state == 'playing' then R.pause(); R.held = true end
        end
    elseif R.scene and (o.scenes == false or world and now - R.scene_at >= R.AFTER) then
        R.scene = false
        if R.held then R.play(o) end
    elseif R.scene and not world then R.scene_at = now end
end
R.AFTER = 1.5

function R.tick(o, world, scene)
    local now = os.clock()
    if not o.on then if R.open then R.stop() end
    elseif world then
        R.left = nil
        if R.away then R.away = nil; R.play(o) end
        if o.auto and not R.began then R.began = true; R.play(o) end
        R.began = true
    elseif R.state == 'playing' then              -- logged out (a zone is quicker than this): it waits for you
        R.left = R.left or now
        if now - R.left > 25 then R.pause(); R.away = true end
    end
    if o.on then scene_wait(o, now, world, scene) end
    if R.state == 'playing' and now >= (R.next_look or 0) then
        R.next_look = now + 0.25
        if R.set ~= o.volume then R.set = o.volume; volume(o) end
        R.pos = tonumber(R.mci('status mistradio position') or '') or R.pos
        local mode = R.mci('status mistradio mode')
        if mode ~= 'playing' then R.go(o, 1) end           -- (the song ended)
    end
    hush(now, R.state == 'playing')
end

---------------------------------------------------------------- the player
local function clock(ms) local s = math.floor(ms / 1000); return ('%d:%02d'):format(math.floor(s / 60), s % 60) end
local function fit(s, size, room)
    if L.width(s, size) <= room then return s end
    while #s > 3 and L.width(s .. '..', size) > room do s = s:sub(1, -2):gsub('[\194-\244]$', '') end
    return (s:gsub('%s+$', '')) .. '..'
end
local BUTTONS = { { 'back', 34 }, { 'play', 78 }, { 'next', 122 } }      -- (middles, in the piece's own units)
function R.draw(dl, x, y, k, st, o, w, h, editing)
    if not R.found then R.find() end
    local s = R.song()
    L.panel(dl, 'glass/panel', x, y, w, h, 0.2, 0.2, 26 * k, 0.96)
    local hover, click, wheel, mx, my = false, false, 0, 0, 0
    if not editing then hover, click, wheel, mx, my = L.mouse('radio', x, y, w, h) end
    local left, right = x + 20 * k, x + w - 20 * k
    L.text(dl, fit(s and s.title or 'Radio', 25 * k, right - left), left, y + 12 * k, 25 * k, L.WHITE)
    local under = R.note or s and (s.artist ~= '' and s.artist .. '  ' or '') .. s.album or #R.albums == 0 and 'No songs found' or 'Press play'
    L.text(dl, fit(under, 19 * k, right - left), left, y + 40 * k, 19 * k, R.note and L.YELLOW or L.SOFT)
    -- how far the song is
    local gy = y + 68 * k
    dl:AddRectFilled({ left, gy }, { right, gy + 5 * k }, L.rgba(0.01, 0.05, 0.12, 0.85), 0)
    if R.len > 0 then L.part(dl, 'glass/gauge_fill', left, gy, right - left, 5 * k, R.pos / R.len, 1, 0.45, 0.88, 1) end
    -- back, play or pause, next
    local cy, r = y + 98 * k, 9 * k
    for _, b in ipairs(BUTTONS) do
        local cx = x + b[2] * k
        local over = hover and math.abs(mx - cx) < 21 * k and math.abs(my - cy) < 19 * k
        local c = L.rgba(over and 1 or 0.85, over and 0.86 or 0.95, over and 0.45 or 1, 1)
        if over and click then
            if b[1] == 'back' then R.go(o, -1) elseif b[1] == 'next' then R.go(o, 1) elseif R.state == 'playing' then R.pause() else R.play(o) end
        end
        if b[1] == 'play' and R.state == 'playing' then
            dl:AddRectFilled({ cx - r * 0.85, cy - r }, { cx - r * 0.25, cy + r }, c, 0); dl:AddRectFilled({ cx + r * 0.25, cy - r }, { cx + r * 0.85, cy + r }, c, 0)
        elseif b[1] == 'play' then dl:AddTriangleFilled({ cx - r * 0.8, cy - r * 1.1 }, { cx + r * 1.1, cy }, { cx - r * 0.8, cy + r * 1.1 }, c)
        else
            local d = b[1] == 'next' and 1 or -1
            dl:AddTriangleFilled({ cx - d * r * 0.8, cy - r * 0.8 }, { cx + d * r * 0.5, cy }, { cx - d * r * 0.8, cy + r * 0.8 }, c)
            local bx = cx + d * r * 0.7
            dl:AddRectFilled({ bx - 1.5 * k, cy - r * 0.8 }, { bx + 1.5 * k, cy + r * 0.8 }, c, 0)
        end
    end
    -- the time, and the volume: click the line, or the wheel anywhere on the piece
    if R.len > 0 then L.text(dl, clock(R.pos) .. ' / ' .. clock(R.len), x + 150 * k, cy - 11 * k, 19 * k, L.SOFT) end
    local vx, vw = right - 86 * k, 86 * k
    dl:AddRectFilled({ vx, cy - 2.5 * k }, { vx + vw, cy + 2.5 * k }, L.rgba(0.01, 0.05, 0.12, 0.85), 0)
    L.part(dl, 'glass/gauge_fill', vx, cy - 2.5 * k, vw, 5 * k, o.volume, 1, 1, 0.86, 0.45)
    dl:AddCircleFilled({ vx + vw * o.volume, cy }, 5 * k, L.rgba(1, 0.92, 0.7, 1), 16)
    local to = click and my > cy - 12 * k and mx > vx - 6 * k and (mx - vx) / vw or wheel ~= 0 and o.volume + (wheel > 0 and 0.05 or -0.05)
    if to then o.volume = math.max(0, math.min(1, math.floor(to * 20 + 0.5) / 20)); if R.open then R.set = o.volume; volume(o) end if R.changed then R.changed() end end
end
return R
