-- The macro editor: books, pages, the twenty macros of a page and what each one says, with a picker that writes the line for
-- you. Macros are read and set by the game's own functions; every page is copied away before the first change, and read back after it.
local L, S, K = require('mist.lib'), require('mist.list'), require('mist.keys')
local imgui, bit, ffi = require('imgui'), require('bit'), require('ffi')
local X = { open = nil, wrote = {} }
local KEYS = { '1', '2', '3', '4', '5', '6', '7', '8', '9', '0' }
local lib
local function game()
    if lib == nil then
        lib = false
        for _, n in ipairs({ 'ffxi.macros', 'libs.ffxi.macros' }) do local ok, m = pcall(require, n); if ok and type(m) == 'table' then lib = m; break end end
        if not lib then vana.log('mistglass macros: the macro library is missing') end
    end
    return lib or nil
end
X.game = game
local function utf8(s) local ok, u = pcall(vana.encoding.from_shift_jis, s); return ok and type(u) == 'string' and u or s end
local function show(s)                                          -- (the game's own auto-translate words, as words)
    if s:find('\253') then local ok, t = pcall(vana.ashita.parse_auto_translate, s); if ok and type(t) == 'string' then s = t end end
    return utf8(s)
end
-- which book and page the game is on: its own number is a half page's (two to a page), after the twenty macros
local function place()
    local g = game()
    local obj = g and g.get_fsmacro() or 0
    if obj == 0 then return nil end
    local ok, half, book = pcall(function () return ashita.memory.read_uint32(obj + 0x1DBC), ashita.memory.read_uint32(obj + 0x1DC0) end)
    if not ok or half > 19 or book > 39 then return nil end
    return book, math.floor(half / 2)
end
X.place = place

-- the files --------------------------------------------------------------------------------------------------------------
-- MD5, for the check the game keeps at the head of its files
local function md5(s)
    local K, R = {}, { 7, 12, 17, 22, 5, 9, 14, 20, 4, 11, 16, 23, 6, 10, 15, 21 }
    for i = 0, 63 do K[i] = bit.tobit(math.floor(math.abs(math.sin(i + 1)) * 4294967296)) end
    local n = #s
    s = s .. '\128' .. ('\0'):rep((55 - n) % 64) .. string.char(bit.band(n * 8, 255), bit.band(bit.rshift(n, 5), 255), bit.band(bit.rshift(n, 13), 255), bit.band(bit.rshift(n, 21), 255)) .. '\0\0\0\0'
    local a0, b0, c0, d0 = 0x67452301, bit.tobit(0xefcdab89), bit.tobit(0x98badcfe), 0x10325476
    for p = 1, #s, 64 do
        local M = {}
        for i = 0, 15 do local a, b, c, d = s:byte(p + i * 4, p + i * 4 + 3); M[i] = bit.bor(a, bit.lshift(b, 8), bit.lshift(c, 16), bit.lshift(d, 24)) end
        local A, B, C, D = a0, b0, c0, d0
        for i = 0, 63 do
            local F, g
            if i < 16 then F, g = bit.bor(bit.band(B, C), bit.band(bit.bnot(B), D)), i
            elseif i < 32 then F, g = bit.bor(bit.band(D, B), bit.band(bit.bnot(D), C)), (5 * i + 1) % 16
            elseif i < 48 then F, g = bit.bxor(B, C, D), (3 * i + 5) % 16
            else F, g = bit.bxor(C, bit.bor(B, bit.bnot(D))), (7 * i) % 16 end
            F = bit.tobit(F + A + K[i] + M[g])
            A, D, C, B = D, C, B, bit.tobit(B + bit.rol(F, R[math.floor(i / 16) * 4 + i % 4 + 1]))
        end
        a0, b0, c0, d0 = bit.tobit(a0 + A), bit.tobit(b0 + B), bit.tobit(c0 + C), bit.tobit(d0 + D)
    end
    local out = {}
    for _, v in ipairs({ a0, b0, c0, d0 }) do for i = 0, 3 do out[#out + 1] = string.char(bit.band(bit.rshift(v, i * 8), 255)) end end
    return table.concat(out)
end
X.md5 = md5
local function folder()
    local id = (X.st and X.st.party and X.st.party.members[1].id) or 0
    if id == 0 or (vana.paths.game or '') == '' then return nil end
    return ('%s\\USER\\%x\\'):format(vana.paths.game, id)
end
local function slurp(p) local f = io.open(p, 'rb'); if not f then return nil end local d = f:read('*a'); f:close(); return d end
local function file(book, page) local n = book * 10 + page; return 'mcr' .. (n > 0 and n or '') .. '.dat' end
-- a page's file as { [0..19] = { name, lines } }, or nil when it isn't one
local function parse(d)
    if not d or #d ~= 7624 or md5(d:sub(25)) ~= d:sub(9, 24) then return nil end
    local out = {}
    for i = 0, 19 do
        local r = d:sub(25 + i * 380, 24 + (i + 1) * 380)
        local m = { name = r:sub(371, 379):match('^[^%z]*'), lines = {} }
        for j = 1, 6 do m.lines[j] = r:sub(5 + (j - 1) * 61, 4 + j * 61):match('^[^%z]*') end
        out[i] = m
    end
    return out
end
X.parse = parse
local function pack(head, macros)
    local t = {}
    for i = 0, 19 do
        local m = macros[i]
        local s = '\0\0\0\0'
        for j = 1, 6 do local l = (m.lines[j] or ''):sub(1, 60); s = s .. l .. ('\0'):rep(61 - #l) end
        local n = m.name:sub(1, 8)
        t[#t + 1] = s .. n .. ('\0'):rep(10 - #n)
    end
    local body = table.concat(t)
    return head .. md5(body) .. body
end
X.pack = pack
-- the player's macro files as they are, copied once a day before anything is changed
local function backup()
    local from = folder()
    if not from or X.backed then return X.backed end
    local to = ('%s\\settings\\addons\\mistglass\\macro-backup\\%s-%s\\'):format(vana.paths.install, os.date('%Y-%m-%d'), from:match('([^\\]+)\\$'))
    if vana.fs.exists(to .. 'done') then X.backed = true; return true end
    vana.fs.create_dir(to:sub(1, -2))
    local n = 0
    for _, name in ipairs(vana.fs.list(from:sub(1, -2), 'mcr.*') or {}) do
        local d = slurp(from .. name)
        if d and vana.fs.write(to .. name, d) then n = n + 1 end
    end
    if n > 0 then vana.fs.write(to .. 'done', tostring(n)); X.backed = true; vana.log('mistglass macros: ' .. n .. ' files copied to ' .. to:match('macro%-backup.*')) end
    return X.backed
end
local function same(a, b)
    if a.name ~= b.name then return false end
    for j = 1, 6 do if (a.lines[j] or '') ~= (b.lines[j] or '') then return false end end
    return true
end
-- The game writes a page's file as it leaves the page. A page changed here and left is looked at a moment later: were a
-- change missing from its file, it's put there.
function X.check()
    for key, e in pairs(X.wrote) do
        if e.left and os.clock() - e.left > 1.5 then
            local book, page = place()
            local dir = folder()
            if book ~= e.book or page ~= e.page then
                X.wrote[key] = nil
                local path = dir and dir .. file(e.book, e.page)
                local d = path and slurp(path)
                local now, missing = parse(d), 0
                if now then
                    for i, m in pairs(e.macros) do if not same(now[i], m) then now[i] = m; missing = missing + 1 end end
                    if missing > 0 then local ok = vana.fs.write(path, pack(d:sub(1, 8), now)); vana.log(('mistglass macros: %d put into %s: %s'):format(missing, file(e.book, e.page), tostring(ok))) end
                else vana.log('mistglass macros: ' .. file(e.book, e.page) .. ' can\'t be checked') end
            else e.left = nil end
        end
    end
end

-- a page -----------------------------------------------------------------------------------------------------------------
local function load(q)
    local g = game()
    q.book, q.page = place()
    q.macros = {}
    for i = 0, 19 do
        local m = { name = g.get_name(i), lines = {} }
        for j = 1, 6 do m.lines[j] = g.get_line(i, j - 1) end
        q.macros[i] = m
    end
end
local function books(q)
    q.titles = {}
    local dir = folder()
    for part, name in ipairs({ 'mcr.ttl', 'mcr_2.ttl' }) do
        local d = dir and slurp(dir .. name)
        for i = 0, d and 19 or -1 do local t = d:sub(25 + i * 16, 40 + i * 16):match('^[^%z]*'); if t ~= '' then q.titles[(part - 1) * 20 + i] = utf8(t) end end
    end
end
local function clone(m) local t = { name = m.name, lines = {} }; for j = 1, 6 do t.lines[j] = m.lines[j] or '' end; return t end
local function empty(m) if m.name ~= '' then return false end for j = 1, 6 do if (m.lines[j] or '') ~= '' then return false end end return true end
local function say(q, t, bad) q.said, q.said_at, q.said_bad = t, os.clock(), bad end
-- set in the game, and read back
local function store(q, i, m)
    local g = game()
    backup()
    local before = clone(q.macros[i])
    if empty(m) then g.clear(i)
    else
        local lines = T{}
        for j = 1, 6 do lines[j] = (m.lines[j] or ''):sub(1, 60) end
        g.set(i, m.name:sub(1, 8), lines)
    end
    load(q)
    if not same(q.macros[i], m) then say(q, 'The game didn\'t take it. It\'s still here: go back again to retry.', true); vana.log('mistglass macros: ' .. i .. ' not taken'); return false end
    q.undo = { i = i, m = before, book = q.book, page = q.page }
    if q.book then
        local key = q.book * 10 + q.page
        X.wrote[key] = X.wrote[key] or { book = q.book, page = q.page, macros = {} }
        X.wrote[key].macros[i], X.wrote[key].left = clone(m), nil
    end
    return true
end
local function dirty(q) return q.draft and not same(q.draft, q.macros[q.at]) end
local function keep(q)                                          -- a change is saved as you move on; Undo takes it back
    if dirty(q) then if store(q, q.at, q.draft) then say(q, 'Saved.') else return false end end
    q.draft = nil
    return true
end
local function turn(q, book, page)
    local g = game()
    if not keep(q) then return end
    if q.book then local e = X.wrote[q.book * 10 + q.page]; if e then e.left = os.clock() end end
    if book ~= q.book then g.set_book(book) end
    if page ~= q.page or book ~= q.book then g.set_page(page) end
    load(q)
    if not q.book then q.book, q.page = book, page end
end

-- the picker ---------------------------------------------------------------------------------------------------------------
local COMMANDS = { { 'Wait a second', '/wait 1' }, { 'Attack', '/attack <t>' }, { 'Assist', '/assist <stpc>' }, { 'Target nearest enemy', '/targetnpc' }, { 'Target the battle\'s enemy', '/target <bt>' }, { 'Lock on', '/lockon' }, { 'Follow', '/follow <stpc>' },
    { 'Rest', '/heal' }, { 'Ranged attack', '/ra <t>' }, { 'Check', '/check <t>' }, { 'Party chat', '/party ' }, { 'Say', '/say ' }, { 'Echo to yourself', '/echo ' }, { 'Macro book', '/macro book 1' }, { 'Macro page', '/macro set 1' } }
local TARGETS = { { 'Your target', '<t>' }, { 'Yourself', '<me>' }, { 'Pick someone', '<stpc>' }, { 'Pick an enemy', '<stnpc>' }, { 'Pick a party member', '<stpt>' }, { 'The battle\'s enemy', '<bt>' }, { 'Last picked', '<lastst>' } }
local function top(q) return q.pick[#q.pick] end
local function push(q, title, rows) q.pick[#q.pick + 1] = { title = title, rows = rows, at = 1, first = 1 } end
local function picker(q)
    q.pick = {}
    push(q, 'What should it do?', { { 'Type it yourself', 'type', 'menu/macros' }, { 'Magic', 'magic', 'menu/magic' }, { 'Abilities', 'abilities', 'menu/abilities' }, { 'Items', 'items', 'menu/items' }, { 'Other commands', 'more', 'menu/status' }, { 'Empty this line', 'clear', 'menu/exit' } })
end
local function put(q, line)
    local d, j = q.draft, q.row - 1
    d.lines[j] = line:sub(1, 60)
    if d.name == '' and q.word then d.name = q.word:gsub('[^%w %+%-]', ''):sub(1, 8) end
    q.pick, q.word, q.cmd = nil, nil, nil
end
local function typing(q) q.pick = nil; q.type = { text = show(q.row == 1 and q.draft.name or q.draft.lines[q.row - 1]), was = nil, focus = true }; q.type.was = q.type.text; q.type.box = { q.type.text } end
local function typed(q, good)
    local t = q.type
    q.type = nil
    if not good or not t or t.box[1] == t.was then return end
    local ok, s = pcall(vana.encoding.to_shift_jis, t.box[1])
    s = (ok and type(s) == 'string' and s or t.box[1]):gsub('[%z\1-\31]', '')
    if q.row == 1 then q.draft.name = s:sub(1, 8) else q.draft.lines[q.row - 1] = s:sub(1, 60) end
end
local function choose(q)
    local p = top(q)
    local r = p.rows[p.at]
    if not r then return end
    if p.final then return put(q, q.cmd .. ' ' .. r[2]) end
    if r.lines then return put(q, r.lines[1]) end                 -- (a mount: nobody to pick)
    if r.cmd then
        q.word, q.cmd = r.name, ('%s "%s"'):format(r.cmd, r.name)
        push(q, 'On whom?', TARGETS); top(q).final = true
        local t = r.targets or {}                               -- (the likeliest one first under the cursor)
        if t.self and not (t.player_party or t.player or t.enemy) then top(q).at = 2 elseif not t.enemy and (t.player_party or t.player) then top(q).at = 3 end
    elseif r.rows then push(q, r.name, r.rows)
    elseif r[2] == 'type' then typing(q)
    elseif r[2] == 'clear' then put(q, '')
    elseif r[2] == 'more' then push(q, 'Other commands', COMMANDS)
    elseif r[2] == 'magic' or r[2] == 'abilities' or r[2] == 'items' then
        local ok, cats = pcall(S.build, r[2], X.st)
        local list = {}
        for _, c in ipairs(ok and cats or {}) do if c.key ~= 'traits' then list[#list + 1] = c end end
        if #list == 0 then say(q, 'You have nothing there right now.', true) elseif #list == 1 then push(q, r[1], list[1].rows) else push(q, r[1], list) end
    else put(q, r[2]) end
end

-- While the editor is up the keyboard and the pad's buttons are its own: the game gets none of them, so nobody walks off
-- while a macro is typed and no menu moves behind it. (Escape and the pad's Cancel are mist/list.lua's.)
local keys
local function ours() return X.open ~= nil and not K.chatting() end
function X.events()
    keys = K.new(function () return X.open ~= nil end, function (what)
        local q, now = X.open, os.clock()
        if not q then return end
        X.keyed = now
        if what == 'select' and (now - q.made < 0.15 or now - (q.typed_at or -9) < 0.2) then return end      -- (the press that opened it, or ended the typing)
        X.act(what)
    end, { up = true, down = true, left = true, right = true, select = true })
    vana.on('key_data', function (e) if e.down and e.key ~= 0x01 and ours() then return true end end)
    vana.on('key_state', function (e)
        if ours() then pcall(function () local all = ffi.cast('uint8_t*', e.data_raw); for i = 0, 255 do if i ~= 1 then all[i] = 0 end end end) end
    end)
    vana.on('dinput_button', function (e) if X.open and (e.button or 0) >= 48 and (e.state or 0) >= 128 and e.button ~= K.bound('cancel') then return true end end)
    vana.on('xinput_button', function (e) if X.open and (e.button or 99) <= 15 and (e.state or 0) ~= 0 and e.button ~= K.bound('cancel', true) then return true end end)
end

-- opening, keys --------------------------------------------------------------------------------------------------------------
function X.close(why)
    local q = X.open
    if not q then return end
    if q.type then typed(q, true) end
    if why ~= 'error' then pcall(keep, q) end
    X.open, S.modal = nil, nil
    if keys then keys.clear() end
    for _, id in ipairs(q.ids) do pcall(vana.gameui.off, id) end
    vana.log('mistglass macros: closed, ' .. (why or 'cancel'))
end
function X.back()
    local q = X.open
    if not q then return end
    if q.type then q.type = nil
    elseif q.pick then q.pick[#q.pick] = nil; if #q.pick == 0 then q.pick = nil end
    elseif q.zone == 'edit' then if keep(q) then q.zone = 'grid' end
    else X.close(); S.acted = os.clock() end
end
local BUTTONS = { 'Copy', 'Paste', 'Clear', 'Undo' }
local function press(q, n)
    if n == 1 then X.clip = clone(q.draft or q.macros[q.at]); say(q, 'Copied.')
    elseif n == 2 then if not X.clip then say(q, 'Copy a macro first.', true) else q.draft = clone(X.clip); keep(q) end
    elseif n == 3 then q.draft = { name = '', lines = { '', '', '', '', '', '' } }; if keep(q) then say(q, 'Cleared. Undo brings it back.') end
    elseif n == 4 then
        local u = q.undo
        if not u then say(q, 'Nothing to undo.', true)
        elseif u.book ~= q.book or u.page ~= q.page then say(q, 'That was on another page.', true)
        else q.draft = nil; q.at = u.i; if store(q, u.i, u.m) then say(q, 'Put back.') end end
    end
    if q.zone == 'edit' then q.draft = clone(q.macros[q.at]) end
end
local function edit(q) q.zone, q.row, q.draft = 'edit', 1, clone(q.macros[q.at]) end
function X.act(what)
    local q = X.open
    if not q or q.type then return end
    if q.pick then
        local p = top(q)
        if what == 'up' then p.at = (p.at - 2) % #p.rows + 1 elseif what == 'down' then p.at = p.at % #p.rows + 1
        elseif what == 'left' then p.at = math.max(1, p.at - 8) elseif what == 'right' then p.at = math.min(#p.rows, p.at + 8)
        elseif what == 'select' then choose(q) end
    elseif q.zone == 'edit' then
        if what == 'up' then q.row = (q.row - 2) % 8 + 1 elseif what == 'down' then q.row = q.row % 8 + 1
        elseif q.row == 8 and (what == 'left' or what == 'right') then q.button = (q.button - 1 + (what == 'left' and -1 or 1)) % #BUTTONS + 1
        elseif what == 'select' then if q.row == 8 then press(q, q.button) elseif q.row == 1 then typing(q) else picker(q) end end
    else
        local side = what == 'left' and -1 or what == 'right' and 1 or 0
        if q.zone == 'book' then
            if side ~= 0 and q.book then turn(q, (q.book + side) % 40, q.page) elseif what == 'down' or what == 'select' then q.zone = 'page' elseif what == 'up' then q.zone, q.at = 'grid', 10 + q.at % 10 end
        elseif q.zone == 'page' then
            if side ~= 0 and q.book then turn(q, q.book, (q.page + side) % 10) elseif what == 'down' or what == 'select' then q.zone, q.at = 'grid', q.at % 10 elseif what == 'up' then q.zone = 'book' end
        elseif side ~= 0 then q.at = math.floor(q.at / 10) * 10 + (q.at % 10 + side) % 10
        elseif what == 'up' then if q.at >= 10 then q.at = q.at - 10 else q.zone = 'page' end
        elseif what == 'down' then if q.at < 10 then q.at = q.at + 10 else q.zone = 'book' end
        elseif what == 'select' then edit(q) end
    end
end
function X.show()
    local g = game()
    if X.open or not g or g.get_fsmacro() == 0 then return false end
    local q = { zone = 'grid', at = 0, row = 1, button = 1, ids = {}, made = os.clock(), seen = os.clock(), back = X.back }
    load(q); books(q)
    X.open, S.modal = q, q
    for _, what in ipairs({ 'up', 'down', 'left', 'right', 'select' }) do
        local ok, id = pcall(vana.gameui.catch, 'mcrmenu', L.side(what), function () if X.open == q and os.clock() - q.made > 0.05 and os.clock() - (X.keyed or -9) > 0.15 then X.act(what) end end)
        if ok and id then q.ids[#q.ids + 1] = id end
    end
    vana.log(('mistglass macros: open, book %s page %s'):format(tostring(q.book), tostring(q.page)))
    return true
end
-- "Edit Macro" in the Macros menu opens this one; with the editor turned off, or the library missing, the game's
function X.listen(on)
    if on and not X.ear and game() then
        local ok, id = pcall(vana.gameui.catch, 'mcrmenu', 'select', 1, function ()
            if not X.open and not (S.acted and os.clock() - S.acted < 0.15) then X.show() end
        end)
        X.ear = ok and id or nil
    elseif not on and X.ear then pcall(vana.gameui.off, X.ear); X.ear = nil; X.close('turned off') end
end

-- drawing ---------------------------------------------------------------------------------------------------------------------
local function fit(s, size, w) if L.width(s, size) <= w then return s end while #s > 1 and L.width(s .. '..', size) > w do s = s:sub(1, -2); while #s > 1 and s:byte(-1) >= 128 and s:byte(-1) < 192 do s = s:sub(1, -2) end end return s .. '..' end
local function cell(dl, x, y, w, h, on, lit, k)
    L.well(dl, x, y, w, h, on, on and 0.85 or lit and 0.40 or 0.62, 6 * k)
    dl:AddRect({ x, y }, { x + w, y + h }, on and L.rgba(1, 0.86, 0.45, 0.95) or L.rgba(0.45, 0.78, 0.92, lit and 0.7 or 0.28), 6 * k)
end
local INPUT = 1 + 2 + 4 + 8 + 16 + 32 + 128 + 256
local function input(q, x, y, w, h, k)                          -- the text box over the line being typed
    local t = q.type
    imgui.SetNextWindowPos({ x, y }, 1); imgui.SetNextWindowSize({ w, h }, 1)
    imgui.PushStyleVar(ImGuiStyleVar_WindowPadding, { 0, 0 })
    imgui.PushStyleColor(7, { 0.02, 0.12, 0.22, 0.98 }); imgui.PushStyleColor(0, { 0.95, 0.98, 1, 1 })
    local done
    if imgui.Begin('Mistglass macro line', { true }, INPUT) then
        if t.focus then t.focus = nil; imgui.SetKeyboardFocusHere() end
        imgui.PushItemWidth(w)
        done = L.typed('##mistmacro', t.box, q.row == 1 and 9 or 61)
        imgui.PopItemWidth()
        if t.live and not imgui.IsItemActive() and not done then done = true end        -- (a click elsewhere keeps what was typed)
        if imgui.IsItemActive() then t.live = true end
    end
    imgui.End(); imgui.PopStyleColor(2); imgui.PopStyleVar(1)
    if done then local row = q.row; typed(q, true); q.typed_at = os.clock(); if row < 7 then q.row = row + 1 end end
end
function X.help()
    local q = X.open
    if not q then return nil end
    if q.said and os.clock() - q.said_at < 2.5 then return q.said end
    if q.type then return 'Enter keeps it, Escape leaves it as it was.' end
    if q.pick then return top(q).final and (q.cmd or '') or 'Choose what this line does.' end
    if q.zone == 'edit' then return q.row == 1 and 'Its name: up to 8 letters.' or q.row == 8 and 'Changes are saved when you go back.' or 'Pick a spell, ability or command, or type it.' end
    if q.zone == 'grid' then return 'Choose a macro to change it.' end
    return 'Left and right turn the ' .. q.zone .. '.'
end
function X.draw(dl, x, bottom, k, st, o)
    X.st = st
    X.check()
    if keys then keys.tick() end
    local q = X.open
    if not q then return end
    local now = os.clock()
    local ok, w = pcall(vana.gameui.window, 'mcrmenu')
    if ok and w and not w.closing then q.seen = now elseif now - q.seen > 0.4 then X.close('the menu closed'); return end
    local sw, sh = vana.ui.screen()
    local pw, ph = 1130 * k, 640 * k
    if x + pw > sw - 10 then x = math.max(8, sw - pw - 10) end
    local y = math.max(70 * k, math.min(bottom - ph, sh - ph - 20 * k))
    local base = L.a
    L.a = base * math.min(1, (now - q.made) / 0.14)
    L.shadow(dl, x, y, pw, ph, k); L.frame(dl, 'glass/frame', x, y, pw, ph, 0.155, 0.16, 46 * k, 0.078, o.glass)
    L.three(dl, 'glass/plaque', x + pw / 2 - 190 * k, y - 44 * k, 380 * k, 60 * k, 0.23, 0.85); L.text(dl, 'Macros', x + pw / 2, y - 30 * k, 28 * k, L.WHITE, 0.5)
    local hover, click, wheel, mx, my = L.mouse('macros', x, y, pw, ph)
    if q.type then click = false end
    local function over(ax, ay, aw, ah) return hover and mx >= ax and mx < ax + aw and my >= ay and my < ay + ah end
    local todo
    -- book and page
    for i, z in ipairs({ 'book', 'page' }) do
        local bx, by, bw, bh = x + (i == 1 and 40 or 590) * k, y + 26 * k, 500 * k, 46 * k
        local on = q.zone == z and not q.pick
        cell(dl, bx, by, bw, bh, on, over(bx, by, bw, bh), k)
        local t = q.book and (z == 'book' and ('Book %d%s'):format(q.book + 1, q.titles[q.book] and q.titles[q.book] ~= ('Book%02d'):format(q.book + 1) and '  ' .. q.titles[q.book] or '') or ('Page %d of 10'):format(q.page + 1)) or 'The one in use'
        L.text(dl, t, bx + bw / 2, by + 8 * k, 29 * k, on and L.WHITE or L.GOLD, 0.5)
        for s = -1, 1, 2 do
            local ax = s < 0 and bx + 8 * k or bx + bw - 38 * k
            L.image(dl, s < 0 and 'ui/arrow_left' or 'ui/arrow_right', ax, by + 6 * k, 29 * k, 34 * k, over(ax - 8 * k, by, 46 * k, bh) and 1 or 0.75)
            if click and q.book and over(ax - 8 * k, by, 46 * k, bh) then todo = function () q.zone, q.pick = z, nil; if z == 'book' then turn(q, (q.book + s) % 40, q.page) else turn(q, q.book, (q.page + s) % 10) end end end
        end
        if wheel ~= 0 and q.book and over(bx, by, bw, bh) then local s = wheel > 0 and -1 or 1; todo = function () if z == 'book' then turn(q, (q.book + s) % 40, q.page) else turn(q, q.book, (q.page + s) % 10) end end end
    end
    -- the twenty: Ctrl over Alt
    local cw, ch = 97 * k, 58 * k
    for i = 0, 19 do
        local r, c = math.floor(i / 10), i % 10
        local cx, cy = x + 100 * k + c * (cw + 2 * k), y + 90 * k + r * (ch + 8 * k)
        if c == 0 then L.text(dl, r == 0 and 'Ctrl' or 'Alt', x + 40 * k, cy + 14 * k, 27 * k, L.GOLD) end
        local m = (i == q.at and q.draft) or q.macros[i]
        local on, lit = q.at == i and (q.zone == 'grid' or q.zone == 'edit'), over(cx, cy, cw, ch)
        cell(dl, cx, cy, cw, ch, on, lit, k)
        L.text(dl, KEYS[c + 1], cx + 7 * k, cy + 2 * k, 20 * k, L.GOLD)
        local n = show(m.name)
        local none = empty(m)
        L.text(dl, none and '-' or n == '' and '(no name)' or fit(n, 25 * k, cw - 8 * k), cx + cw / 2, cy + 24 * k, 25 * k, none and L.GREY or on and L.WHITE or L.SOFT, 0.5)
        if lit and click then todo = function () if q.at ~= i or q.zone ~= 'edit' then if keep(q) then q.at, q.pick = i, nil; edit(q) end end end end
    end
    -- what the chosen one says
    local m, ey = q.draft or q.macros[q.at], y + 236 * k
    L.three(dl, 'glass/line_gold', x + 40 * k, ey - 8 * k, pw - 80 * k, 4 * k, 0.1, 6)
    local lw = q.pick and 610 * k or pw - 80 * k
    local box
    for row = 1, 7 do
        local ry = ey + (row - 1) * 47 * k + 4 * k
        local on, lit = q.zone == 'edit' and q.row == row, over(x + 40 * k, ry, lw, 42 * k)
        local s = row == 1 and m.name or m.lines[row - 1] or ''
        cell(dl, x + 130 * k, ry, row == 1 and 260 * k or lw - 90 * k, 41 * k, on, lit, k)
        L.text(dl, row == 1 and 'Name' or 'Line ' .. row - 1, x + 40 * k, ry + 7 * k, 25 * k, L.GOLD)
        L.text(dl, s ~= '' and fit(show(s), 27 * k, lw - 120 * k) or (row == 1 and 'No name' or q.zone == 'edit' and on and 'Choose or type a command' or ''), x + 144 * k, ry + 6 * k, 27 * k, s ~= '' and (on and L.WHITE or L.SOFT) or L.GREY)
        if on and q.type then box = { x + 132 * k, ry + 3 * k, row == 1 and 256 * k or lw - 94 * k, 36 * k } end
        if lit and click then todo = function () if q.zone ~= 'edit' then edit(q) end; q.row = row; if row == 1 then typing(q) else picker(q) end end end
    end
    for n, t in ipairs(BUTTONS) do
        local bx, by = x + 40 * k + (n - 1) * 150 * k, ey + 338 * k
        local on, lit = q.zone == 'edit' and q.row == 8 and q.button == n, over(bx, by, 140 * k, 42 * k)
        cell(dl, bx, by, 140 * k, 42 * k, on, lit, k)
        L.text(dl, t, bx + 70 * k, by + 6 * k, 27 * k, on and L.WHITE or L.SOFT, 0.5)
        if lit and click then todo = function () q.pick = nil; press(q, n) end end
    end
    if q.said and now - q.said_at < 2.5 then L.text(dl, q.said, x + 660 * k, ey + 344 * k, 26 * k, q.said_bad and L.RED or { 0.5, 1, 0.62 }) end
    -- the picker, at the right
    if q.pick then
        local p = top(q)
        local px, py, w2, rh = x + 670 * k, ey + 4 * k, 420 * k, 36 * k
        local n = math.min(8, #p.rows)
        p.first = math.max(1, math.min(#p.rows - n + 1, math.max(p.at - n + 1, math.min(p.first, p.at))))
        L.well(dl, px, py, w2, 40 * k + n * rh, false, 0.82, 8 * k)
        dl:AddRect({ px, py }, { px + w2, py + 40 * k + n * rh }, L.rgba(1, 0.86, 0.45, 0.8), 8 * k)
        L.text(dl, p.title, px + w2 / 2, py + 5 * k, 26 * k, L.GOLD, 0.5)
        for i = p.first, p.first + n - 1 do
            local r, ry = p.rows[i], py + 36 * k + (i - p.first) * rh
            local on = i == p.at
            if on then L.three(dl, 'glass/select', px - 4 * k, ry - 2 * k, w2 + 8 * k, rh + 4 * k, 0.11, 1.38) end
            local pic = r[3] or (r.cmd == '/ma' and 'menu/magic') or (r.cmd == '/item' and 'menu/items') or (r.cmd and 'menu/abilities')
            if pic then L.image(dl, pic, px + 30 * k, ry + 4 * k, 28 * k, 28 * k) end
            L.text(dl, fit(r.name or r[1], 26 * k, 240 * k), px + 66 * k, ry + 4 * k, 26 * k, on and L.WHITE or L.SOFT)
            local v = r.rows and tostring(#r.rows) or not r.cmd and not r[3] and r[2] or (r.mp or 0) > 0 and r.mp .. ' MP' or nil
            if v then L.text(dl, v, px + w2 - 30 * k, ry + 6 * k, 23 * k, L.GOLD, 1) end
            if over(px, ry, w2, rh) then if click then todo = function () p.at = i; choose(q) end elseif not on then L.image(dl, 'glass/row_pick', px + 6 * k, ry, w2 - 12 * k, rh, 0.5) end end
        end
        if wheel ~= 0 and over(px, py, w2, 40 * k + n * rh) then p.at = math.max(1, math.min(#p.rows, p.at + (wheel > 0 and -1 or 1))) end
        if p.first > 1 then L.image(dl, 'glass/scroll_up', px + w2 - 26 * k, py + 12 * k, 18 * k, 11 * k) end
        if p.first + n - 1 < #p.rows then L.image(dl, 'glass/scroll_down', px + w2 - 26 * k, py + 26 * k, 18 * k, 11 * k) end
    end
    if box then input(q, box[1], box[2], box[3], box[4], k) end
    L.a = base
    if todo then todo() end
end

-- the bar the game shows while Ctrl or Alt is held -------------------------------------------------------------------------------
local BAR = { { 'mcr1pall', 'mcr1long' }, { 'mcr2pall', 'mcr2long' } }
function X.draw_bar(dl, x, y, k, st, o, w, h, editing)
    local g = game()
    if not g then return end
    local rows = {}
    for r = 1, 2 do for _, n in ipairs(BAR[r]) do local ok, win = pcall(vana.gameui.window, n); if ok and win and not win.closing then rows[#rows + 1] = r; rows['w' .. r] = win; break end end end
    if #rows == 0 then if editing then rows = { 1 } else return end end
    local cw, now = (w - 100 * k) / 10, os.clock()
    X.bar_up = now
    if not X.bar or now - X.bar.at > 0.25 or X.open then             -- (read again a few times a second)
        X.bar = { at = now }
        if g.get_fsmacro() ~= 0 then for i = 0, 19 do X.bar[i] = show(g.get_name(i)); if X.bar[i] == '' then X.bar[i] = show(g.get_line(i, 0)):gsub('^/%a+%s*', ''):gsub('"', '') end end end
    end
    for n, r in ipairs(rows) do
        local ry = y + h - (#rows - n + 1) * h
        L.shadow(dl, x, ry, w, h, k); L.frame(dl, 'glass/frame', x, ry, w, h, 0.155, 0.16, 30 * k, nil, o.glass)
        L.text(dl, r == 1 and 'Ctrl' or 'Alt', x + 50 * k, ry + h / 2 - 15 * k, 28 * k, L.GOLD, 0.5)
        -- the one the game's cursor is on: its slots are 1 to 10, left to right
        local win = rows['w' .. r]
        local at = win and (#rows == 1 or win.focused) and tonumber(win.cursor) or 0
        for c = 0, 9 do
            local t, cx = X.bar[(r - 1) * 10 + c] or '', x + 84 * k + c * cw
            local on = at == c + 1
            cell(dl, cx, ry + 10 * k, cw - 4 * k, h - 20 * k, on, t ~= '', k)
            L.text(dl, KEYS[c + 1], cx + 7 * k, ry + 12 * k, 20 * k, L.GOLD)
            if t ~= '' then L.text(dl, fit(t, 25 * k, cw - 12 * k), cx + cw / 2 - 2 * k, ry + 32 * k, 25 * k, L.WHITE, 0.5) end
            if on then
                local g = L.rgba(1, 0.86, 0.45, 0.85 + 0.15 * math.sin(now * 5))
                for i = 0, 2 do dl:AddRect({ cx - i * k, ry + (10 - i) * k }, { cx + cw - (4 - i) * k, ry + h - (10 - i) * k }, g, 6 * k) end
            end
        end
    end
end
return X
