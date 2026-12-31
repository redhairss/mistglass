-- NPC speech: what someone says to you, in a window of its own in the middle of the screen. The idea, which of the game's lines
-- count and what its prompt codes mean are from the Balloon add-on (Hando, Yuki, Ghosty, onimitch); the code here is its own.
-- The game still runs the talk: this only shows it. So the next line comes with your own Confirm, as always.
local L, C, F = require('mist.lib'), require('mist.chat'), require('mist.portrait')
local bit = require('bit')
local T = { line = nil, off = nil }
local SPOKEN, SYSTEM = { [142] = true, [144] = true, [150] = true }, 151
local ELEMENTS = { [0x1F] = 'Fire', [0x20] = 'Ice', [0x21] = 'Wind', [0x22] = 'Earth', [0x23] = 'Lightning', [0x24] = 'Water', [0x25] = 'Light', [0x26] = 'Dark' }
-- the game's own colours inside a line: items, key items, gear and so on
local TONES = { [2] = { 0.60, 1, 0.62 }, [3] = { 0.62, 0.80, 1 }, [4] = { 0.62, 0.80, 1 }, [5] = { 1, 0.66, 0.96 }, [6] = { 0.50, 0.94, 1 }, [7] = { 1, 0.92, 0.50 }, [8] = { 1, 0.74, 0.44 } }
local FADE, AWAY = 0.18, 4                         -- (seconds; yalms you can walk before it closes)

-- how a line ends: 'wait' (the game waits for your Confirm), 'auto' (it goes on by itself, after so many seconds), or nil
function T.ending(raw)
    raw = raw:gsub('[%z\7\10\13]+$', '')
    if raw:find('\127[\49-\55]$') then return 'wait' end
    local s = raw:match('\127[\49-\55]([\1-\6])$')
    if s then return 'auto', s:byte() end
end
local function utf8(s) local ok, u = pcall(vana.encoding.from_shift_jis, s); return ok and type(u) == 'string' and u or s end
-- a line taken apart: who says it (nil: nobody), and its words in pieces { text, tone }
function T.read(raw)
    local ok, s = pcall(vana.ashita.parse_auto_translate, raw, true)
    s = ok and type(s) == 'string' and s or raw
    s = s:gsub('\239([\31-\38])', function (c) return ELEMENTS[c:byte()] .. ' ' end)
    s = s:gsub('\127[\49-\55][\1-\6]?', ''):gsub('\127.', ''):gsub('\31.', ''):gsub('[\7\13]', '\n')
    local out, who, tone, at = {}, nil, nil, 1
    local function add(part)
        part = utf8((part:gsub('[%z\1-\9\11-\29\31]', '')))
        if part ~= '' then out[#out + 1] = { part, tone } end
    end
    while true do
        local i = s:find('\30', at, true)
        add(s:sub(at, (i or #s + 1) - 1))
        if not i then break end
        tone = TONES[s:byte(i + 1) or 1]; at = i + 2
    end
    -- "Name : words", the name in the first piece (or, in a colour, all of it)
    local all = ''
    for _, p in ipairs(out) do all = all .. p[1] end
    local a, b = all:find(' : ', 1, true)
    if a and a > 1 and b < 40 and not all:sub(1, a):find('\n', 1, true) then
        who = all:sub(1, a - 1):gsub('^%s+', '')
        local cut = b
        while cut > 0 and out[1] do
            local n = #out[1][1]
            if n <= cut then table.remove(out, 1); cut = cut - n else out[1][1] = out[1][1]:sub(cut + 1); cut = 0 end
        end
    end
    while out[1] and out[1][1]:find('^%s') do out[1][1] = out[1][1]:gsub('^%s+', ''); if out[1][1] == '' then table.remove(out, 1) else break end end
    while out[#out] and out[#out][1]:find('%s$') do out[#out][1] = out[#out][1]:gsub('%s+$', ''); if out[#out][1] == '' then out[#out] = nil else break end end
    if who == '' then who = nil end
    return who, out
end
local function chars(s) local _, n = s:gsub('[^\128-\191]', ''); return n end
local function first(s, n)                         -- its first n letters (a letter can be more than one byte)
    local i = 1
    while n > 0 and i <= #s do i = i + 1; while (s:byte(i) or 0) >= 128 and (s:byte(i) or 0) < 192 do i = i + 1 end n = n - 1 end
    return s:sub(1, i - 1)
end
-- the pieces over as many rows as they need: each row a list of { text, tone, x }
function T.rows(parts, size, width)
    local rows, row, used, word, wide, gap = {}, {}, 0, {}, 0, 0
    local space = L.width(' ', size)
    local function put()                           -- the word so far goes on this row, or on the next
        if #word == 0 then return end
        if used > 0 and used + gap + wide > width then rows[#rows + 1] = row; row, used, gap = {}, 0, 0 end
        local x = used + gap
        for _, p in ipairs(word) do row[#row + 1] = { p[1], p[2], x }; x = x + p[3] end
        used, word, wide, gap = x, {}, 0, 0
    end
    for _, p in ipairs(parts) do
        for blank, text in p[1]:gmatch('(%s*)(%S*)') do
            if blank ~= '' then
                put()
                local _, n = blank:gsub('\n', '')
                if n > 0 then if #row > 0 then rows[#rows + 1] = row end row, used, gap = {}, 0, 0 else gap = used > 0 and space * #blank or 0 end
            end
            while text ~= '' do
                local w = L.width(text, size)
                if wide + w <= width then word[#word + 1] = { text, p[2], w }; wide = wide + w; break end
                put()                              -- (a word wider than the window, or words without spaces: cut where it's full)
                if used > 0 then rows[#rows + 1] = row; row, used, gap = {}, 0, 0 end
                local n = chars(text)
                local fit = math.max(1, math.min(n - 1, math.floor(n * width / w)))
                while fit > 1 and L.width(first(text, fit), size) > width do fit = fit - 1 end
                if n <= 1 then word[#word + 1] = { text, p[2], w }; wide = w; break end
                local part = first(text, fit)
                rows[#rows + 1] = { { part, p[2], 0 } }; text = text:sub(#part + 1)
            end
        end
    end
    put()
    if #row > 0 then rows[#rows + 1] = row end
    return rows
end

local function self()                              -- you, as the game has you now
    local ok, e = pcall(function () local m = vana.game.party().members[1]; return m.active and m.target_index ~= 0 and vana.game.entity(m.target_index) or nil end)
    return ok and e or nil
end
local function event(e) return e and (e.status == 4 or e.status_server == 4) or false end
function T.close() if T.line and not T.line.gone then T.line.gone = os.clock() end end
-- true: it's shown here, so the chat can leave it out
function T.text_in(e, o)
    if not o.on or e.blocked or e.injected or type(e.message) ~= 'string' or #e.message > 2048 then return end
    local mode = bit.band(e.mode or 0, 0xFF)
    if not SPOKEN[mode] and mode ~= SYSTEM then return end
    local me = self()
    local talk = event(me)
    if not talk and (mode == SYSTEM and not o.system or not o.fights and me and me.status == 1) then return end
    local ends, secs = T.ending(e.message)
    local who, parts = T.read(e.message)
    if #parts == 0 then if ends then T.close() end return end      -- (an empty line: the scene changes)
    local n = 0
    for _, p in ipairs(parts) do n = n + chars(p[1]) end
    local now, old = os.clock(), T.line
    T.line = { who = who, parts = parts, n = n, at = now, born = old and (not old.gone or now - old.gone < FADE) and old.born or now, wait = ends == 'wait', auto = secs, talk = talk,
        x = me and me.x, y = me and me.y, system = mode == SYSTEM }
    return true
end
function T.packet(e) if e.id == 0x00B then T.line = nil end end
local function answer()                            -- the game's window with the choices is up
    local ok, w = pcall(vana.gameui.window, 'query')
    return ok and w and not w.closing
end
function T.talking() return event(self()) end
function T.asking() return answer() and true or false end
function T.tick(st, o)
    local l, now = T.line, os.clock()
    if not l then return end
    if not o.on or not st.on or l.gone and now - l.gone > FADE then T.line = nil; return end
    if l.gone then return end
    local me = self()
    if event(me) then l.talk, l.free = true, nil end
    if l.talk and not event(me) then
        l.free = l.free or now
        if l.wait and now - l.free > 0.2 then T.close(); return end      -- (the talk is over)
    end
    local busy = l.talk and not l.free
    if not busy and me and l.x and me.x and (me.x - l.x) ^ 2 + (me.y - l.y) ^ 2 > AWAY * AWAY then T.close(); return end
    if busy and answer() then l.asked, l.since = now, now; return end
    if l.asked and now - l.asked > 0.3 then T.close(); return end      -- (you've picked an answer)
    if busy and l.wait then l.since = now; return end
    local read = o.speed > 0 and l.n / o.speed or 0
    if now - math.max(l.at + read, l.since or 0) > math.max(o.stay, l.auto or 0) then T.close() end
end
-- your Confirm or Cancel: the game goes to the next line. If there is none, this one goes away
local function pressed()
    local l = T.line
    if l and l.wait and l.talk and not l.free and os.clock() - l.at > 0.05 and not require('mist.keys').chatting() then T.close() end
end
function T.events()
    local K = require('mist.keys')
    local held = {}                                -- (a key held down counts once)
    vana.on('key_data', function (e)
        if e.key ~= 0x1C and e.key ~= 0x9C and e.key ~= 0x01 then return end
        if e.down and not held[e.key] then pressed() end
        held[e.key] = e.down and true or nil
    end)
    vana.on('dinput_button', function (e) if e.button ~= 32 and (e.state or 0) >= 128 and (e.button == K.bound('confirm') or e.button == K.bound('cancel')) then pressed() end end)
    vana.on('xinput_button', function (e) if (e.state or 0) ~= 0 and (e.button == K.bound('confirm', true) or e.button == K.bound('cancel', true)) then pressed() end end)
end

-- Faces: none come with Mistglass (they'd be the game's own art). Pictures named after an NPC are used from the player's own
-- folder, and from the Balloon add-on's if that is there too.
function T.dirs()
    local up = L.root:gsub('[^\\/]+[\\/]$', '')
    return { (F.dir():gsub('portraits$', 'npcs')) .. '\\', up .. 'balloon\\portraits\\' }
end
local faces, order, missed = {}, {}, {}
function T.face(who, past)
    if not who or who:find('[%c\\/:*?"<>|]') or who:find('%.%.') then return nil end
    local key = who .. (past and '/S' or '')
    if faces[key] == false and os.clock() - missed[key] > 20 then      -- (a picture put there since)
        faces[key] = nil; for i, was in ipairs(order) do if was == key then table.remove(order, i) break end end
    end
    if faces[key] == nil then
        faces[key], missed[key] = false, os.clock(); order[#order + 1] = key
        if #order > 12 then local old = table.remove(order, 1); faces[old], missed[old] = nil, nil end
        for _, name in ipairs(past and { who .. ' (S)', who } or { who }) do for _, dir in ipairs(T.dirs()) do
            local f = not faces[key] and io.open(dir .. name .. '.png', 'rb')
            if f then
                local d = f:seek('end') < 4 * 1024 * 1024 and f:seek('set') and f:read('*a'); f:close()
                local ok, w, h = pcall(F.size, d or '')
                if ok and w and h and w > 0 and h > 0 and w <= 2048 and h <= 2048 then local good, t = pcall(F.decode, d, 256, 256); if good and t then t.w, t.h = w, h; faces[key] = t end end
            end
        end end
    end
    return faces[key] or nil
end

local SAMPLE = { who = 'Moogle', parts = { { 'This is where the people you talk to have their say, kupo! Things they ask for, like an ' }, { 'Orange Juice', TONES[2] }, { ', keep their colour.' } }, n = 999, at = -99, born = -99, wait = true, talk = true }
-- the window's own styles, for who doesn't want it in their skin. ink: the words' colour; edge: how strong the dark edge round them is
T.STYLES = { { 'skin', 'Match my skin' }, { 'bubble', 'Speech bubble' }, { 'cinema', 'Cinematic' }, { 'retro', 'Retro blue' } }
local STYLE = {
    bubble = { ink = { 0.20, 0.13, 0.07 }, name = { 1, 0.93, 0.78 }, edge = 0, left = 74, right = 74, top = 34, low = 30,
        tones = { [2] = { 0.13, 0.42, 0.08 }, [3] = { 0.10, 0.27, 0.66 }, [4] = { 0.10, 0.27, 0.66 }, [5] = { 0.58, 0.10, 0.52 }, [6] = { 0.02, 0.40, 0.48 }, [7] = { 0.52, 0.36, 0.02 }, [8] = { 0.66, 0.26, 0.02 } } },
    cinema = { ink = { 1, 1, 1 }, name = { 1, 0.93, 0.78 }, edge = 1, left = 74, right = 120, top = 58, low = 10, high = true },
    retro = { ink = { 1, 1, 1 }, name = { 1, 1, 1 }, edge = 0.8, left = 36, right = 44, top = 34, low = 20, high = true },
}
local function window(dl, l, s, id, x, y, w, h, k, glass)          -- its window and its name
    if id == 'bubble' then L.image(dl, 'talk/bubble', x - 30 * k, y - 30 * k, w + 60 * k, h + 60 * k, glass)
    elseif id == 'cinema' then L.image(dl, 'talk/cinema', x - 30 * k, y - 30 * k, w + 60 * k, h + 60 * k, glass); if l.who then L.image(dl, 'talk/cinema_line', x + 40 * k, y + 42 * k, 700 * k, 12 * k) end
    elseif id == 'retro' then L.image(dl, 'talk/retro', x, y, w, h, glass)
    elseif L.xiv then for i = 0, 3 do local g = (3 - i) * 3 * k; dl:AddRectFilled({ x - g, y - g }, { x + w + g, y + h + g }, L.rgba(0.07, 0.07, 0.07, (i == 3 and 0.62 or 0.10) * glass), 6 * k + g) end
    else L.shadow(dl, x, y, w, h, k); L.frame(dl, 'glass/frame', x, y, w, h, 0.155, 0.16, 46 * k, 0.078, glass) end
end
local function nameplate(dl, l, s, id, x, y, w, k)
    local z = 27 * k
    if id == 'cinema' then L.text(dl, L.cut(l.who, 30 * k, w - 200 * k, true), x + 74 * k, y + 9 * k, 30 * k, s.name, 0, true); return end
    local tw = math.min(w - 40 * k, math.max(200 * k, L.width(l.who, z, true) + 92 * k))
    local nx = x + (id == 'bubble' and 58 or 20) * k
    if id == 'bubble' then L.three(dl, 'talk/bubble_name', nx, y - 24 * k, tw, 48 * k, 0.2, 0.75)
    elseif id == 'retro' then L.panel(dl, 'talk/retro_name', nx, y - 33 * k, tw, 51 * k, 0.075, 0.353, 18 * k)
    else L.three(dl, 'glass/plaque', nx, y - 26 * k, tw, 50 * k, 0.23, 0.92) end
    L.text(dl, L.cut(l.who, z, tw - 60 * k, true), nx + tw / 2, y - (id == 'retro' and 8 or id == 'bubble' and -4 or 1) * k - z * 0.58, z, s and s.name or L.GOLD, 0.5, true)
end
local function draw(dl, x, y, k, st, o, w, h, editing, l, now)
    local base, id = L.a, STYLE[o.style] and o.style or 'skin'
    local s = STYLE[id]
    if s then L.paper, L.laid, L.outline = nil, nil, L.outline * s.edge end
    L.a = base * math.min(1, (now - l.born) / FADE, l.gone and 1 - (now - l.gone) / FADE or 1)
    if L.a <= 0 then return end
    window(dl, l, s, id, x, y, w, h, k, o.glass)
    local left, right, top, low = x + (s and s.left or 40) * k, x + w - (s and s.right or 48) * k, y + (s and s.top or 32) * k, y + h - (s and s.low or 26) * k
    if id == 'cinema' and not l.who then top = y + 34 * k end
    local face = o.faces and T.face(l.who, (st.zone_name or ''):find('%[S%]') ~= nil)
    if face then
        local z, fx, fy = h - 44 * k, x + 26 * k, y + 22 * k
        if id == 'bubble' then z, fx, fy = h - 52 * k, x + 58 * k, y + 28 * k elseif id == 'cinema' then z, fx, fy = low - top + 6 * k, left, top elseif id == 'retro' then z, fx, fy = h - 56 * k, x + 24 * k, y + 28 * k end
        local u0, v0, u1, v1 = F.crop(face, 1, 0.5, 0.5)
        dl:AddImage(face.ptr, { fx, fy }, { fx + z, fy + z }, { u0, v0 }, { u1, v1 }, L.rgba(1, 1, 1, 1))
        left = fx + z + 20 * k
    end
    local size, rows = o.size * k, nil
    for _ = 1, 12 do                               -- (a long one gets smaller letters, so all of it is there)
        local key = ('%d:%.1f:%s:%s'):format(right - left, size, L.font, L.words)
        if l.key ~= key then l.key, l.set = key, T.rows(l.parts, size, right - left) end
        rows = l.set
        if #rows * size * 1.2 * L.words <= low + 4 * k - top or size < 13 * k then break end
        size = size * 0.93
    end
    local lh = size * 1.2 * L.words
    local shown = (l == SAMPLE or o.speed <= 0) and math.huge or (now - l.at) * o.speed
    local ty = top + (s and s.high and 0 or math.max(0, (low - top - #rows * lh) / 2))
    for _, row in ipairs(rows) do
        for _, p in ipairs(row) do
            if shown <= 0 then break end
            local n, col = chars(p[1]), p[2] or s and s.ink or L.WHITE
            if p[2] and s and s.tones then for i, tone in pairs(TONES) do if tone == p[2] then col = s.tones[i] end end end
            L.text(dl, shown >= n and p[1] or first(p[1], math.ceil(shown)), left + p[3], ty + size * (L.words - 1) / 2, size, col, 0, false, 1, true)
            shown = shown - n
        end
        ty = ty + lh
    end
    if l.who then nameplate(dl, l, s, id, x, y, w, k) end
    if l.wait and l.talk and not l.free and shown > 0 then       -- it waits for you
        local bob = math.sin(now * 5) * 3 * k
        if id == 'bubble' then L.image(dl, 'talk/bubble_next', x + w - 92 * k, y + h - 44 * k + bob, 28 * k, 21 * k)
        elseif id == 'cinema' then L.image(dl, 'talk/cinema_next', x + w - 108 * k, y + h - 34 * k + bob, 24 * k, 18 * k)
        elseif id == 'retro' then L.image(dl, 'talk/retro_next', x + w - 52 * k, y + h - 36 * k + (bob > 0 and 3 * k or 0), 27 * k, 21 * k)
        else L.image(dl, 'glass/scroll_down', x + w - 50 * k, y + h - 34 * k + bob, 22 * k, 14 * k) end
    end
end
function T.draw(dl, x, y, k, st, o, w, h, editing)
    local l = T.line
    if not l then if not editing then return end l = SAMPLE end
    local a, paper, laid, outline = L.a, L.paper, L.laid, L.outline      -- (put back whatever happens: the rest of the screen uses them)
    local ok, why = pcall(draw, dl, x, y, k, st, o, w, h, editing, l, os.clock())
    L.a, L.paper, L.laid, L.outline = a, paper, laid, outline
    if not ok then error(why, 0) end
end
return T
