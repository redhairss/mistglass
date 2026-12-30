-- The chatbox: tabs, a colour for each kind of line, scrollback and the line you type in.
local L = require('mist.lib')
local bit = require('bit')
local C = { lines = {}, tab = 1, scroll = 0, new = {}, seen = 0, wake = 0 }
C.TABS = { { 'all', 'All' }, { 'party', 'Party' }, { 'ls', 'Linkshell' }, { 'tell', 'Tells' }, { 'battle', 'Battle' } }
C.KINDS = { { 'say', 'Say, shout, yell, emotes' }, { 'party', 'Party' }, { 'ls', 'Linkshells' }, { 'tell', 'Tells' }, { 'npc', 'NPCs' },
    { 'system', 'System and loot' }, { 'exp', 'Experience and gil' }, { 'battle', 'Battle' }, { 'other', 'Everything else' } }
local FIRST = { all = 'say party ls tell npc system exp battle other', party = 'party tell', ls = 'ls', tell = 'tell', battle = 'battle exp' }
function C.defaults(d)
    for _, t in ipairs(C.TABS) do for _, k in ipairs(C.KINDS) do d[t[1] .. '_' .. k[1]] = (' ' .. FIRST[t[1]] .. ' '):find(' ' .. k[1] .. ' ', 1, true) ~= nil end end
    return d
end
local function kind_of(m)            -- the line's kind and colour, from the game's chat mode
    if m == 1 or m == 9 then return 'say', { 0.96, 0.97, 1 } elseif m == 2 or m == 10 then return 'say', { 1, 0.62, 0.52 }
    elseif m == 3 or m == 11 then return 'say', { 1, 0.74, 0.52 } elseif m == 4 or m == 12 then return 'tell', { 0.93, 0.66, 1 }
    elseif m == 5 or m == 13 then return 'party', { 0.56, 0.90, 1 } elseif m == 6 or m == 14 then return 'ls', { 0.66, 1, 0.70 }
    elseif m == 213 or m == 214 then return 'ls', { 0.86, 1, 0.56 } elseif m == 7 or m == 15 then return 'say', { 0.84, 0.78, 1 }
    elseif m == 211 or m == 212 then return 'say', { 1, 0.92, 0.62 } elseif m == 150 or m == 151 or m == 142 or m == 144 then return 'npc', { 0.80, 0.98, 0.90 }
    elseif m == 123 or m == 157 then return 'system', { 1, 0.52, 0.56 } elseif m == 131 then return 'exp', { 1, 0.86, 0.45 }
    elseif (m >= 20 and m <= 120) or m == 122 or m == 129 then return 'battle', { 0.80, 0.87, 0.95 }
    elseif m == 121 or (m >= 127 and m <= 148) then return 'system', { 1, 0.95, 0.80 } end
    return 'other', { 0.86, 0.91, 0.96 }
end
local HEAD = { '^%S+ : ', '^%(%S+%) ', '^%[?%d?%]?<%S+> ', '^%S+ ?>> ?' }     -- who's talking
function C.add(mode, text)           -- text: UTF-8, no codes
    text = text:gsub('%s+$', '')
    if text == '' then return end
    local kind, color = kind_of(mode)
    local head
    if kind == 'say' or kind == 'party' or kind == 'ls' or kind == 'tell' then
        for _, p in ipairs(HEAD) do head = head or text:match(p) end
    end
    C.seen = C.seen + 1
    local line = { kind = kind, color = color, text = text, head = head and #head or 0, time = os.date('%H:%M'), at = os.clock(), id = C.seen }
    table.insert(C.lines, line)
    if #C.lines > 1000 then table.remove(C.lines, 1) end
    C.last = line
    return line
end
function C.clean(raw)                -- the game's codes taken out, line breaks kept
    local ok, s = pcall(vana.ashita.parse_auto_translate, raw, true)
    s = (ok and type(s) == 'string') and s or raw
    s = s:gsub('\239[\31-\40]', ''):gsub('[\30\31].', ''):gsub('\127.', ''):gsub('[\7\13]', '\n'):gsub('[%z\1-\9\11-\31]', '')
    local good, u = pcall(vana.encoding.from_shift_jis, s)
    return (good and type(u) == 'string') and u or s
end
local heard = {}                     -- what NPCs said last: the game sends it again for its log, in a mode of its own
local function plain(s)                -- without another add-on's time in front, however it writes it: [17:51:51], [3:14:21am], (03:14 PM), 28.12. 03:14 -
    s = s:gsub('%s+', ' '):gsub('^ ', ''):gsub(' $', '')
    for _, p in ipairs({ '^%[[^%[%]]*%d:%d%d[^%[%]]*%] ?', '^%([^%(%)]*%d:%d%d[^%(%)]*%) ?', '^<[^<>]*%d:%d%d[^<>]*> ?', '^[%d%./-]* ?%d%d?:%d%d[:%d%.]* ?[AaPp]?%.?[Mm]?%.? ?[|>:-]* ' }) do
        local r, n = s:gsub(p, '', 1)
        if n > 0 and #s - #r <= 32 then return r end
    end
    return s
end
local function again(mode, text)
    local kind = kind_of(mode)
    if kind ~= 'npc' and kind ~= 'other' then return false end
    local s = plain(text)
    if s == '' then return false end
    if kind == 'npc' then
        heard[#heard + 1] = { s, os.clock() }
        if #heard > 40 then table.remove(heard, 1) end
        return false
    end
    for i = #heard, 1, -1 do if heard[i][1] == s then return os.clock() - heard[i][2] < 300 end end
    return false
end
function C.text_in(e, elsewhere)      -- elsewhere: it's in the speech window, so it's left out here (and so is the game's copy of it)
    if e.blocked or not e.message or #e.message > 2048 then return end
    local mode = bit.band(e.mode or 0, 0xFF)
    if mode == 152 then return end
    for part in (C.clean(e.message_modified or e.message) .. '\n'):gmatch('(.-)\n') do if not again(mode, part) and not elsewhere then C.add(mode, part) end end
end

-- a line cut to the box's width; kept until the width or the size changes
local function wrap(line, width, size, stamp, two)                  -- (each window keeps its own)
    local key = width .. ':' .. size .. L.font .. L.words .. (stamp and 't' or '')
    if two then line.two = line.two or {}; if line.two.key == key then return line.two.rows end
    elseif line.key == key then return line.rows end
    local rows, now, used = {}, '', 0
    local full = (stamp and (line.time .. '  ') or '') .. line.text
    local gap = L.width(' ', size)
    for word, sp in full:gmatch('(%S+)(%s*)') do
        local w = L.width(word, size)
        if used > 0 and used + w > width then rows[#rows + 1] = now; now, used = '', 0 end
        while w > width and #word > 8 do                       -- one very long word (or a line without spaces)
            local n = math.max(4, math.floor(#word * width / w) - 1)
            while n > 4 and (word:byte(n + 1) or 0) >= 0x80 and (word:byte(n + 1) or 0) < 0xC0 do n = n - 1 end
            rows[#rows + 1] = word:sub(1, n); word = word:sub(n + 1); w = L.width(word, size)
        end
        now, used = now .. word .. sp, used + w + gap * #sp
    end
    if now ~= '' then rows[#rows + 1] = now end
    if two then line.two.key, line.two.rows = key, rows else line.key, line.rows = key, rows end
    return rows
end

-- the game's chat key: once, the log is picked (its window has the keys); confirm opens it in full; again, your status icons
local function focused(name) local ok, w = pcall(vana.gameui.window, name); return ok and w and w.focused and not w.closing and w or nil end
function C.look(on)
    local was = C.mode
    C.looked = os.clock()
    C.mode = on and (focused('fulllog') and 'full' or focused('logwindo') and 'picked') or nil
    if C.mode ~= was then C.since = os.clock(); if not C.mode then C.scroll = 0 end end
    if C.keys then C.keys.tick() end
end
function C.act(what)
    local page = math.max(1, (C.fits or 8) - 1)
    local step = ({ up = 1, down = -1, pageup = page, pagedown = -page })[what]
    if step then
        if C.mode == 'full' and math.abs(step) == 1 then step = step * 2 end
        if step < 0 or C.more then C.scroll = math.max(0, C.scroll + step) end
    elseif what == 'left' or what == 'right' then C.tab, C.scroll = (C.tab - 1 + (what == 'left' and -1 or 1)) % #C.TABS + 1, 0 end
end
function C.events()
    C.keys = require('mist.keys').new(function () return C.mode ~= nil and os.clock() - (C.looked or -9) < 0.3 end, C.act, { up = true, down = true, left = true, right = true, pageup = true, pagedown = true })
end
function C.draw_full(dl, st, o, sw, sh, scale)
    local k = sh / 1080 * math.max(0.9, math.min(1.2, scale * 1.15))
    local w, h = math.min(sw * 0.86, 1320 * k), sh * 0.78
    local x, y, t = (sw - w) / 2, sh * 0.115, math.min(1, (os.clock() - (C.since or 0)) / 0.15)
    L.a = t
    dl:AddRectFilled({ 0, 0 }, { sw, sh }, L.rgba(0.01, 0.04, 0.10, 0.60), 0)
    C.draw(dl, x, y, k, st, setmetatable({ tabs = true, mouse = true, trim = true, fade = 0, glass = 0.97, stamps = true }, { __index = o }), w, h, false, true)
    local tw = 300 * k
    L.three(dl, 'glass/plaque', (sw - tw) / 2, y - 62 * k, tw, 60 * k, 0.23, 0.85); L.text(dl, 'Chat Log', sw / 2, y - 48 * k, 28 * k, L.WHITE, 0.5)
    L.text(dl, 'Up / Down: scroll     Left / Right: change tab     Cancel: back', sw / 2, y + h + 14 * k, 25 * k, L.WHITE, 0.5)
    L.a = 1
end

-- the second window: its own lines and place, no tabs; what it shows can be left out of the first one's All tab
C.two = { scroll = 0, wake = 0, new = {} }
local SHORT = { say = 'Say', party = 'Party', ls = 'Linkshell', tell = 'Tells', npc = 'NPCs', system = 'System', exp = 'EXP', battle = 'Battle', other = 'Other' }
C.SPLITS = { battle = { 'battle', 'exp' }, linkshell = { 'ls' }, party = { 'party', 'tell' }, tells = { 'tell' } }
function C.name2(o)
    local t = {}
    for _, k in ipairs(C.KINDS) do if o['show_' .. k[1]] then t[#t + 1] = SHORT[k[1]] end end
    if #t == 2 and o.show_battle and o.show_exp then return 'Battle' end
    return #t == 0 and 'Nothing picked' or #t <= 2 and table.concat(t, ' + ') or 'Chat 2'
end
function C.split(o, what)                                          -- only these in the second window
    local set = C.SPLITS[what]
    if not set then return false end
    for _, k in ipairs(C.KINDS) do o['show_' .. k[1]] = false end
    for _, k in ipairs(set) do o['show_' .. k] = true end
    o.on, C.two.scroll = true, 0
    return true
end
function C.defaults2(d) for _, k in ipairs(C.KINDS) do d['show_' .. k[1]] = k[1] == 'battle' or k[1] == 'exp' end return d end
function C.draw2(dl, x, y, k, st, o, w, h, editing) return C.draw(dl, x, y, k, st, o, w, h, editing, false, C.two) end

function C.draw(dl, x, y, k, st, o, w, h, editing, full, v)
    v = v or C
    local two = v ~= C
    if C.mode == 'full' and not full then return end                 -- (drawn over everything instead)
    local picked = C.mode == 'picked' and not editing and not two
    local now = os.clock()
    local typed, typing = vana.chat.input()
    if two then typing = false end
    local tab = two and '' or C.TABS[v.tab][1]
    local out = not two and not full and tab == 'all' and C.other      -- (what the second window has)
    local function shows(kind)
        if two then return o['show_' .. kind] end
        return o[tab .. '_' .. kind] and not (out and out['show_' .. kind])
    end
    local th, pad = o.tabs and 34 * k or 0, 24 * k
    local hover, click, wheel, mx, my = false, false, 0, 0, 0
    if o.mouse and not editing then hover, click, wheel, mx, my = L.mouse(two and 'chat2' or 'chat', x, y, w, h) end
    -- fading out when nobody talks
    if hover or typing or editing or picked or v.scroll > 0 then v.wake = now end
    for i = #C.lines, math.max(1, #C.lines - 20), -1 do
        if shows(C.lines[i].kind) then v.wake = math.max(v.wake, C.lines[i].at); break end
    end
    local want = (o.fade == 0 or now - v.wake < o.fade) and 1 or o.idle
    v.shown = L.ease(two and 'chat2' or 'chat', want, want == 1 and 10 or 1.6)
    local a, base = v.shown, L.a
    -- glass
    local py = y + th * 0.86
    local ph = y + h - py
    local ty, foot = y, y + h                                        -- where the tabs are, and where the window ends
    if L.xiv then py, ph, ty, foot = y, h - th - (o.tabs and 4 * k or 0), y + h - th, y + h - th - (o.tabs and 4 * k or 0) end      -- (that style has them under it)
    if a > 0.5 then L.a = base * a * o.glass; if not L.xiv then L.shadow(dl, x, py, w, ph, k) end end
    L.a = base * a
    if L.xiv then for i = 0, 3 do local g = (3 - i) * 3 * k; dl:AddRectFilled({ x - g, py - g }, { x + w + g, py + ph + g }, L.rgba(0.07, 0.07, 0.07, (i == 3 and 0.52 or 0.10) * o.glass), 6 * k + g) end
    elseif o.trim then L.frame(dl, 'glass/frame', x - 4 * k, py - 4 * k, w + 8 * k, ph + 8 * k, 0.155, 0.16, 46 * k, 0.078, o.glass)
    else L.panel(dl, 'glass/panel', x, py, w, ph, 0.032, 0.08, 20 * k, o.glass) end
    if picked then                                                   -- it has the keys: a gold edge that breathes
        local g = 0.78 + 0.22 * math.sin(now * 5)
        for i = 0, 3 do dl:AddRect({ x - (5 + i) * k, py - (5 + i) * k }, { x + w + (5 + i) * k, foot + (5 + i) * k }, L.rgba(1, 0.86, 0.45, g * (i == 0 and 1 or 0.55 - i * 0.13)), 8 * k) end
    end
    -- tabs
    if o.tabs and two then
        local name = C.name2(o)
        local tw = math.min(w - 88 * k, math.max(112 * k, L.width(name, 21 * k) + 40 * k))
        L.image(dl, 'glass/tab_on', x + 44 * k, ty, tw, th)
        L.text(dl, name, x + 44 * k + tw / 2, ty + 4 * k, 21 * k, L.WHITE, 0.5)
    elseif o.tabs then
        local tw = math.min(112 * k, (w - 88 * k) / #C.TABS)
        for i, t in ipairs(C.TABS) do
            local tx = x + 44 * k + (i - 1) * tw
            if click and my >= ty and my < ty + th * 0.86 and mx >= tx and mx < tx + tw then v.tab, v.scroll = i, 0; tab = C.TABS[i][1] end
            local on = v.tab == i
            L.image(dl, on and 'glass/tab_on' or 'glass/tab_off', tx, ty + (on and 0 or (L.xiv and 0 or 3) * k), tw - (L.xiv and 0 or 4) * k, th)
            local fresh = false
            if on then v.new[i] = C.seen else
                for j = #C.lines, 1, -1 do
                    if C.lines[j].id <= (v.new[i] or 0) then break end
                    if i > 1 and C.lines[j].kind ~= 'battle' and C.lines[j].kind ~= 'exp' and o[t[1] .. '_' .. C.lines[j].kind] then fresh = true; break end
                end
            end
            L.text(dl, t[2], tx + (tw - 4 * k) / 2, ty + ((on or L.xiv) and 4 or 7) * k, 21 * k, fresh and L.GOLD or on and L.WHITE or L.SOFT, 0.5)
        end
    end
    -- lines, newest at the bottom
    local size = o.size * k
    local lh, bottom, top = size * 1.12 * L.words, foot - (L.xiv and 12 or 24) * k, py + (L.xiv and 10 or 22) * k
    if typing or picked then bottom = bottom - 38 * k end
    local fit = math.max(1, math.floor((bottom - top) / lh))
    local width, skip, drawn = w - pad * 2 - 14 * k, v.scroll, 0
    local rows, first = {}, nil
    for i = #C.lines, 1, -1 do
        local line = C.lines[i]
        if shows(line.kind) then
            local r = wrap(line, math.floor(width), math.floor(size * 10) / 10, o.stamps, two)
            for j = #r, 1, -1 do
                if skip > 0 then skip = skip - 1 elseif #rows <= fit then rows[#rows + 1] = { line, j, r[j] } end
            end
            if #rows > fit then break end
        end
    end
    if skip > 0 then v.scroll = math.max(0, v.scroll - skip) end
    local more = #rows > fit
    v.more, v.fits = more, fit
    for n = 1, math.min(fit, #rows) do
        local line, j, s = rows[n][1], rows[n][2], rows[n][3]
        local ly = bottom - n * lh + size * (L.words - 1) / 2
        local born = math.min(1, (now - line.at) / 0.25)         -- a new line slides in
        local lx = x + pad + (1 - born) * 14 * k
        if j == 1 and line.head > 0 then                         -- the speaker in full colour, the words softer
            local cut = line.head + (o.stamps and #line.time + 2 or 0)
            local who = s:sub(1, cut)
            lx = lx + L.text(dl, who, lx, ly, size, line.color, 0, false, born, true)
            s = s:sub(cut + 1)
        end
        local c = line.color
        if line.head > 0 then c = { c[1] * 0.45 + 0.53, c[2] * 0.45 + 0.53, c[3] * 0.45 + 0.54 } end
        L.text(dl, s, lx, ly, size, c, 0, false, born, true)
    end
    if wheel ~= 0 then v.scroll = math.max(0, v.scroll + (wheel > 0 and 3 or -3)); if wheel > 0 and not more then v.scroll = math.max(0, v.scroll - 3) end end
    local ax = x + w - 34 * k
    if more and (hover or v.scroll > 0) then L.image(dl, 'glass/scroll_up', ax, top, 16 * k, 10 * k) end
    if v.scroll > 0 then
        L.image(dl, 'glass/scroll_down', ax, bottom - 12 * k, 16 * k, 10 * k, 0.7 + 0.3 * math.sin(now * 5))
        if click and my > bottom - 34 * k and mx > ax - 14 * k then v.scroll = 0 end
    end
    if picked and not typing then                                    -- what the keys do now
        local iy = foot - (L.xiv and 46 or 58) * k
        L.three(dl, 'glass/select', x + 12 * k, iy - 1 * k, w - 24 * k, 38 * k, 0.11, 1.38, 0.95)
        local says, z = 'Confirm: open in full    Up / Down: scroll    Left / Right: tab', 22 * k
        while z > 12 * k and L.width(says, z) > w - 90 * k do z = z - k end
        L.text(dl, says, x + w / 2, iy + 18 * k - z * 0.58, z, L.WHITE, 0.5)
    end
    -- what you're typing
    if typing then
        local iy = foot - (L.xiv and 46 or 58) * k
        L.panel(dl, 'glass/input', x + 16 * k, iy, w - 32 * k, 36 * k, 0.03, 0.4, 12 * k)
        local ok, s = pcall(vana.encoding.from_shift_jis, typed or '')
        s = (ok and s or typed or ''):gsub('[%z\1-\31]', '')
        local room = w - 62 * k
        while #s > 1 and L.width(s, size) > room do              -- the end of a long line stays in view
            local n = 2
            while (s:byte(n) or 0) >= 0x80 and (s:byte(n) or 0) < 0xC0 do n = n + 1 end
            s = s:sub(n)
        end
        local tw = L.text(dl, s, x + 24 * k, iy + 18 * k - size * 0.58, size, L.WHITE)
        if now % 1 < 0.55 then dl:AddRectFilled({ x + 26 * k + tw, iy + 8 * k }, { x + 28 * k + tw, iy + 28 * k }, L.rgba(1, 0.9, 0.55, 1), 0) end
    end
    L.a = base
end
return C
