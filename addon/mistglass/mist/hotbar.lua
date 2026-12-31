-- A hotbar for keyboard and mouse: boxes with spells, abilities, items, macros and commands on them. Click one or press its
-- key; right click to choose what it does; drag one onto another to swap them. Each job has its own.
-- What's on it is kept in the settings under hotbars: sets[job][box] = { cmd, name, on, ... } or { lines = {}, name }, and keys[box].
-- saved = whole bars under a name.
-- A box is 'b1', 'b2', ...: VanaCore reads a key that is only a number ("1") back as a number, and the box would be lost.
local imgui, bit, ffi = require('imgui'), require('bit'), require('ffi')
local L, S, K, D, X = require('mist.lib'), require('mist.list'), require('mist.keys'), require('mist.cooldowns'), require('mist.macros')
local B = { bound = {}, full = {}, taken = {} }
B.EACH, B.BOX = 12, 62
local RUN = '/mist press '
local ROW = { '1', '2', '3', '4', '5', '6', '7', '8', '9', '0', 'minus', 'equals' }
local TARGETS = { { 'Whoever fits', 'auto' }, { 'Your target', '<t>' }, { 'Yourself', '<me>' }, { 'Pick someone', '<stpc>' }, { 'Pick an enemy', '<stnpc>' }, { 'Pick a party member', '<stpt>' }, { "The battle's enemy", '<bt>' }, { 'Last picked', '<lastst>' } }
local ELEMENT = { fire = { 1, 0.45, 0.30 }, ice = { 0.55, 0.88, 1 }, wind = { 0.45, 1, 0.55 }, earth = { 0.95, 0.76, 0.36 }, lightning = { 0.80, 0.55, 1 }, water = { 0.35, 0.58, 1 }, light = { 1, 1, 0.86 }, dark = { 0.62, 0.42, 0.86 } }

function B.size(o) return o.per_row * B.BOX, math.ceil(B.EACH / o.per_row) * o.bars * B.BOX end
-- what is on it ----------------------------------------------------------------------------------------------------------------
local function job(st) local p = st and st.player; return p and tonumber(p.main_job) or 0 end
local function slots(make)
    local d = B.data
    if not d then return {} end
    local all = d.hotbars.sets
    local id = d.hotbar.per_job and 'job' .. job(B.st) or 'all'
    if not all[id] and make then all[id] = {} end
    return all[id] or {}
end
B.slots = slots
-- (the cross hotbar's boxes, mist/crossbar.lua, are 101 and up)
local PAD = 100
local function bare(pad) for k in pairs(slots()) do local n = tonumber(k:match('%d+')) or 0; if (n > PAD) == pad then return false end end return true end
local function put(i, s) slots(true)['b' .. i] = s; if B.save then B.save() end end
local function get(i) return slots()['b' .. i] end
B.get, B.put = get, put
-- saved setups: a whole bar under a name, to put on any job. hotbars.saved = { { name, job, boxes }, ... }
local function copy(t) local o = {}; for k, v in pairs(t) do o[k] = type(v) == 'table' and copy(v) or v end return o end
local function count(t) local n = 0; for _ in pairs(t) do n = n + 1 end return n end
local function short(j) local r = vana.gamedata.jobs and vana.gamedata.jobs[j]; return r and r.short or nil end
local function whose() return B.data.hotbar.per_job and 'job' .. job(B.st) or 'all' end
function B.whose() return B.data and B.data.hotbar.per_job and short(job(B.st)) or nil end      -- (nil: one bar for every job)
local function find(name)
    name = name:lower()
    for i, s in ipairs(B.data.hotbars.saved) do if s.name:lower() == name then return s, i end end
end
function B.setups() local t = {}; for i, s in ipairs(B.data and B.data.hotbars.saved or {}) do t[i] = { name = s.name, job = s.job, n = count(s.boxes or {}) } end return t end
function B.store(name)                                             -- this bar, under a name (none: the job's, with a number); the same name again replaces it
    if not B.data or not next(slots()) then return nil, 'there is nothing on the hotbar to save.' end
    name = (name or ''):gsub('[^\32-\126]', ''):gsub('%s+', ' '):gsub('^ ', ''):gsub(' $', ''):sub(1, 24):gsub(' $', '')
    if name == '' then
        local base, n = B.whose() or 'Setup', 1
        while find(base .. ' ' .. n) do n = n + 1 end
        name = base .. ' ' .. n
    end
    local s = find(name)
    if not s then
        if #B.data.hotbars.saved >= 40 then return nil, 'there are 40 setups already. Delete one first.' end
        s = { name = name }; table.insert(B.data.hotbars.saved, s)
    end
    s.job, s.boxes = B.whose(), copy(slots())
    if B.save then B.save() end
    return s.name
end
function B.adopt(s)                                                -- somebody else's, from a share code (share.lua has cleaned it)
    if not B.data then return nil, 'the hotbar needs you in the world.' end
    if #B.data.hotbars.saved >= 40 then return nil, 'there are 40 setups already. Delete one first.' end
    local name, n = s.name, 2
    while find(name) do name = s.name:sub(1, 21):gsub(' $', '') .. ' ' .. n; n = n + 1 end
    table.insert(B.data.hotbars.saved, { name = name, job = s.job, boxes = copy(s.boxes) })
    if B.save then B.save() end
    return name
end
function B.current() return B.data and next(slots()) and { name = B.whose() or 'Hotbar', job = B.whose(), boxes = slots() } or nil end
function B.saved(name) return B.data and find(name) or nil end
local function swap(boxes)
    if B.data.hotbar.lock then return nil, 'the hotbar is locked. Turn that off in /mist first.' end
    local id = whose()
    B.pick, B.was = nil, { id = id, boxes = B.data.hotbars.sets[id] or {} }
    B.data.hotbars.sets[id] = copy(boxes)
    if B.save then B.save() end
    return true
end
function B.wear(name)
    local s = B.data and find(name)
    if not s then return nil, "there's no setup called " .. name .. '.' end
    local ok, why = swap(s.boxes or {})
    return ok and s.name or nil, why
end
function B.from(id) local t = B.data and B.data.hotbars.sets[id]; if not t then return nil, 'that job has no hotbar yet.' end return swap(t) end
function B.others()                                                -- the other jobs with something on their bar
    local t = {}
    if B.data and B.data.hotbar.per_job then for j = 1, 22 do local id = 'job' .. j; local s = B.data.hotbars.sets[id]; if id ~= whose() and s and next(s) then t[#t + 1] = { id = id, name = short(j) or 'Job ' .. j } end end end
    return t
end
function B.can_undo() return B.data ~= nil and B.was ~= nil and B.was.id == whose() end
function B.undo() if B.can_undo() then return swap(B.was.boxes) end end      -- (again: forward)
function B.rename(name, new)
    local s = B.data and find(name)
    new = (new or ''):gsub('[^\32-\126]', ''):gsub('%s+', ' '):gsub('^ ', ''):gsub(' $', ''):sub(1, 24):gsub(' $', '')
    if not s then return nil, "there's no setup called " .. name .. '.' end
    if new == '' then return nil, 'type the new name first.' end
    local other = find(new)
    if other and other ~= s then return nil, 'there is already a setup called ' .. other.name .. '.' end
    s.name = new
    if B.save then B.save() end
    return new
end
function B.drop(name)
    local s, i = nil, nil
    if B.data then s, i = find(name) end
    if not s then return nil, "there's no setup called " .. name .. '.' end
    table.remove(B.data.hotbars.saved, i)
    if B.save then B.save() end
    return s.name
end
local names                                                        -- name -> the spell, ability or weapon skill
local function known(cmd, name)
    if not names then
        names = { ['/ma'] = {}, ['/ja'] = {}, ['/pet'] = {}, ['/ws'] = {} }
        for id, s in pairs(vana.gamedata.spells or {}) do if s.name and not names['/ma'][s.name] then names['/ma'][s.name] = { id = id, d = s } end end
        for id, a in pairs(vana.gamedata.abilities or {}) do if a.name then local t = names[id >= 512 and '/pet' or '/ja']; if not t[a.name] then t[a.name] = { id = id, d = a } end end end
        for id, w in pairs(vana.gamedata.weapon_skills or {}) do if w.name and not names['/ws'][w.name] then names['/ws'][w.name] = { id = id, d = w } end end
    end
    return names[cmd] and names[cmd][name]
end
function B.fresh() names = nil end
-- can it be used: seconds left, or 'mp', 'tp', 'none' (out of them, or not one of yours now)
local function has(bits, n) local b = bits and bits:byte(math.floor(n / 8) + 1); return b ~= nil and bit.band(b, bit.lshift(1, n % 8)) ~= 0 end
local function look(st, now)            -- (B.look below)
    if B.looked and now - B.looked < 0.1 and now >= B.looked then return end
    B.looked = now
    local function ask(what, ...) local ok, v = pcall(vana.game[what], ...); return ok and v or nil end      -- (between zones the game can't always say)
    local r, me = ask('recasts') or {}, st.party and st.party.members[1] or {}
    B.r = { spells = r.spells or {}, abilities = r.abilities or {}, mp = me.mp or 0, tp = me.tp or 0, sp = ask('spells'), ab = ask('abilities'), bag = B.r and B.r.bag }
    if not B.bagged or now - B.bagged > 0.5 or now < B.bagged then
        B.bagged = now
        local n, any = {}, false
        for _, c in ipairs({ 0, 3 }) do
            local t = ask('container', c)
            if type(t) == 'table' then any = any or c == 0; for i = 1, (t.capacity or 1) - 1 do local e = t[i]; if type(e) == 'table' and (e.id or 0) > 0 then n[e.id] = (n[e.id] or 0) + (e.count or 1) end end end
        end
        B.r.bag = any and n or nil
    end
end
B.look = look
local function castable(d)                                          -- by your job or support job, at its level
    local p = B.st and B.st.player
    if d.type == 'trust' or not p or not d.jobs then return true end
    for _, j in ipairs({ { p.main_job, p.main_job_level }, { p.sub_job, p.sub_job_level } }) do local n = j[1] and d.jobs[j[1]]; if n and ((j[2] or 0) >= n or n > 99 and (j[2] or 0) >= 99) then return true end end
    return false
end
local function state(s)
    local r = B.r
    if not r or not s.cmd then return nil end
    if s.cmd == '/item' then return r.bag and s.id and not s.worn and not r.bag[s.id] and 'none' or nil, nil, r.bag and s.id and r.bag[s.id] end
    local q = known(s.cmd, s.name)
    if not q then return nil end
    local left = s.cmd == '/ma' and r.spells[q.id] or q.d.recast_id and r.abilities[q.d.recast_id]
    if left and left > 0 then return 'wait', left / 60 end
    if s.cmd == '/ma' then if r.sp and not has(r.sp, q.id) or not castable(q.d) then return 'none' end if (q.d.mp or 0) > r.mp then return 'mp' end
    elseif s.cmd == '/ws' then if r.ab and not has(r.ab, q.id) then return 'none' end if r.tp < 1000 then return 'tp' end
    else if r.ab and not has(r.ab, q.id + 512) then return 'none' end local tp = q.d.tp or 0; if tp > 0 and tp < 5000 and r.tp < tp then return 'tp' end end
end
B.state = state
-- using it ----------------------------------------------------------------------------------------------------------------------
local function aim(s, st)
    if s.on and s.on ~= 'auto' then return s.on end
    local e, w = st.entity, s.who or {}
    if w.enemy and not (w.self or w.ally) then return e and e.is_monster and '<t>' or '<stnpc>' end
    if w.self and not w.ally then return '<me>' end
    return e and e.is_pc and '<t>' or '<stpc>'
end
function B.line(s, st) return ('%s "%s" %s'):format(s.cmd, s.name, aim(s, st)) end
local going                                                         -- a macro's lines on their way: one at a time, with its waits
local function step()
    local g = going
    if not g or os.clock() < g.at then return end
    local line = g.lines[g.n]
    if not line then going = nil; return end
    g.n = g.n + 1
    local wait = tonumber(line:match('^/wait%s+([%d%.]+)')) or line:match('^/wait%s*$') and 1 or nil
    if not wait then
        local rest, n = line:match('^(.-)%s*<wait%s*([%d%.]*)>%s*$')
        if rest then line, wait = rest, tonumber(n) or 1 end
        if line ~= '' then vana.chat.run(line) end
    end
    g.at = os.clock() + math.min(60, wait or 0.05)
end
B.step = step
function B.press(i)
    local s, now = get(i), os.clock()
    if not s or not B.st or B.last == i and now - (B.last_at or -9) < 0.12 then return false end
    B.last, B.last_at = i, now
    if s.lines then going = { lines = s.lines, n = 1, at = now }; step(); return true end
    vana.chat.run(B.line(s, B.st))
    return true
end
-- its keys ------------------------------------------------------------------------------------------------------------------------
-- VanaCore's own key binds, only for boxes with something on them, only while the chat is closed and nothing of ours is typed in
function B.key(i)
    local own = B.data and B.data.hotbars.keys['b' .. i]
    if own ~= nil then return own end
    local bar, n = math.floor((i - 1) / B.EACH), (i - 1) % B.EACH + 1
    return bar == 0 and ROW[n] or bar == 1 and '+' .. ROW[n] or ''
end
local SHORT = { minus = '-', equals = '=', grave = '`', comma = ',', period = '.', slash = '/', semicolon = ';', quote = "'", backslash = '\\', lbracket = '[', rbracket = ']', xbutton1 = 'M4', xbutton2 = 'M5', mbutton = 'M3', wheelup = 'WU', wheeldown = 'WD' }
local LONG = { ['^'] = 'Ctrl', ['!'] = 'Alt', ['+'] = 'Shift', ['@'] = 'Win', ['#'] = 'Menu' }
function B.label(spec, long)
    if spec == '' then return long and 'No key' or '' end
    local mods, key = spec:match('^([%^!%+@#]*)(.+)$')
    if not key then return spec end
    key = SHORT[key] or (key:gsub('^numpad', 'N'):upper())
    local out = ''
    for m in mods:gmatch('.') do out = out .. (long and LONG[m] .. ' + ' or LONG[m]:sub(1, 1)) end
    return out .. key
end
local function clear() for spec in pairs(B.bound) do pcall(vana.binds.remove, spec) end B.bound = {} end
function B.keys(on)
    if not vana.binds then return end
    local want, sig = {}, on and 'on' or ''
    if on and B.data then
        for i = 1, B.data.hotbar.bars * B.EACH do
            local k = get(i) and B.key(i) or ''
            if k ~= '' and not want['%' .. k] then want['%' .. k] = i; sig = sig .. ' ' .. k .. '=' .. i end
        end
    end
    if sig == B.sig then return end
    B.sig = sig
    clear()
    if not next(want) then return end
    B.taken = {}
    local theirs, ok, list = {}, pcall(vana.binds.list)
    for _, b in ipairs(ok and type(list) == 'table' and list or {}) do
        if type(b.command) == 'string' and b.command:sub(1, #RUN) == RUN then pcall(vana.binds.remove, b)       -- (left from before)
        elseif b.when ~= 'open' then theirs[(b.ctrl and '^' or '') .. (b.alt and '!' or '') .. (b.shift and '+' or '') .. (b.win and '@' or '') .. (b.apps and '#' or '') .. tostring(b.key):lower()] = true end
    end
    for spec, i in pairs(want) do
        local bare = spec:sub(2)
        if theirs[bare] or theirs[B.label(bare):lower()] then B.taken[i] = true                     -- (the player's own bind stays theirs)
        else
            local good, done, why = pcall(vana.binds.add, spec, RUN .. i)
            if good and done then B.bound[spec] = i else B.taken[i] = true; pcall(vana.log, ('mistglass hotbar: key %s: %s'):format(spec, tostring(good and why or done))) end
        end
    end
end
function B.unload() going = nil; B.shut(); clear() end

-- the picker ------------------------------------------------------------------------------------------------------------------------
local function top() return B.pick.pages[#B.pick.pages] end
local function push(title, rows) local p = B.pick; p.pages[#p.pages + 1] = { title = title, rows = rows, at = 1, first = 1 } end
local function shut() if B.pick and B.pick.capture then pcall(vana.binds.capture_end) end B.pick = nil end
B.shut = shut
local COMMANDS = { { 'Attack', '/attack <t>' }, { 'Assist', '/assist <stpc>' }, { 'Target nearest enemy', '/targetnpc' }, { "Target the battle's enemy", '/target <bt>' }, { 'Lock on', '/lockon' }, { 'Follow', '/follow <stpc>' }, { 'Rest', '/heal' }, { 'Ranged attack', '/ra <t>' }, { 'Check', '/check <t>' } }
local function utf8(s) local ok, u = pcall(vana.encoding.from_shift_jis, s); return ok and type(u) == 'string' and u or s end
local function plain(s) if s:find('\253') then local ok, t = pcall(vana.ashita.parse_auto_translate, s); if ok and type(t) == 'string' then s = t end end return utf8(s) end
local function macros()                                             -- the page of macros in use, as boxes
    local g, out = X.game(), {}
    if not g or g.get_fsmacro() == 0 then return out end
    for i = 0, 19 do
        local lines = {}
        for j = 0, 5 do local s = plain(g.get_line(i, j) or ''); if s ~= '' then lines[#lines + 1] = s end end
        if #lines > 0 then
            local n = plain(g.get_name(i) or '')
            out[#out + 1] = { i = i, name = n ~= '' and n or (lines[1]:gsub('^/%a+%s*', ''):gsub('"', '')), key = (i < 10 and 'Ctrl ' or 'Alt ') .. (i + 1) % 10, lines = lines }
        end
    end
    return out
end
function B.edit(i)
    shut()
    local s = get(i)
    B.pick = { i = i, pages = {}, at = os.clock() }
    local rows = { { 'Magic', 'magic', 'menu/magic' }, { 'Abilities', 'abilities', 'menu/abilities' }, { 'Items', 'items', 'menu/items' }, { 'A macro of this page', 'macro', 'menu/macros' }, { 'Gear sets', 'gearsets', 'menu/equipment' }, { 'Other commands', 'more', 'menu/status' }, { 'Type it yourself', 'type', 'menu/linkshell' } }
    if i <= PAD then rows[#rows + 1] = { 'Its key', 'key', 'menu/config', B.label(B.key(i), true) .. (B.taken[i] and ' (in use)' or '') } elseif s then rows[#rows + 1] = { 'Swap with another box', 'swap', 'menu/config' } end
    if s then rows[#rows + 1] = { 'Empty this box', 'clear', 'menu/exit' } end
    if bare(i > PAD) then rows[#rows + 1] = { 'Fill the bar from my macros', 'fill', 'menu/macros' } end
    push(s and s.name or 'What should it do?', rows)
end
local function tell(t) B.pick.said, B.pick.said_at = t, os.clock() end
local function choose()
    local p = B.pick
    local t = top()
    local r = t.rows[t.at]
    if not r then return end
    if t.final then p.slot.on = r[2]; put(p.i, p.slot); shut()
    elseif r.lines then put(p.i, { name = r.name, lines = r.lines }); shut()
    elseif r.cmd then
        local g = r.targets or {}
        p.slot = { cmd = r.cmd, name = r.name, id = r.cmd == '/item' and r.id or nil, worn = r.cmd == '/item' and (L.itemdata(r.id) or {}).category ~= 'usable' or nil,
            who = { enemy = g.enemy or false, self = g.self or false, ally = (g.player_party or g.player or g.player_alliance or g.npc) and true or false } }
        push('On whom?', TARGETS); top().final = true
    elseif r.rows then push(r.name, r.rows)
    elseif r[2] == 'clear' then put(p.i, nil); shut()
    elseif r[2] == 'swap' then local i = p.i; shut(); B.swap_from(i)
    elseif r[2] == 'gearsets' then
        local list = {}
        for _, o in ipairs(require('mist.gearsets').mine().list) do list[#list + 1] = { o.name, '/mist set ' .. o.name } end
        if #list == 0 then tell('No gear sets for this job yet: /mist sets') else push('Gear sets', list) end
    elseif r[2] == 'more' then push('Other commands', COMMANDS)
    elseif r[2] == 'type' then local s = get(p.i); p.type = { box = { s and s.lines and #s.lines == 1 and s.lines[1] or '' }, focus = true }
    elseif r[2] == 'key' then
        if not vana.binds or not vana.binds.capture_begin then tell('This VanaCore has no key binds.') else pcall(vana.binds.capture_begin); p.capture = true end
    elseif r[2] == 'macro' then local m = macros(); if #m == 0 then tell('This macro page is empty.') else push('Copy a macro', m) end
    elseif r[2] == 'fill' then
        local m, n = macros(), 0
        for _, e in ipairs(m) do local i = e.i < 10 and e.i + 1 or B.EACH + e.i - 9
            if p.i > PAD then local m10 = e.i % 10 + 1; i = PAD + (m10 <= 8 and (e.i < 10 and 0 or 8) + m10 or 16 + (e.i < 10 and 0 or 2) + m10 - 8) end      -- (Ctrl's are L2's, Alt's are R2's, each one's 9 and 0 are on both)
            if p.i > PAD or i <= B.data.hotbar.bars * B.EACH then slots(true)['b' .. i] = { name = e.name, lines = e.lines }; n = n + 1 end end
        if n == 0 then tell('This macro page is empty.') else B.save(); shut() end
    elseif r[2] == 'magic' or r[2] == 'abilities' or r[2] == 'items' then
        local ok, cats = pcall(S.build, r[2], B.st)
        local list = {}
        for _, c in ipairs(ok and cats or {}) do if c.key ~= 'traits' then list[#list + 1] = c end end
        if #list == 0 then tell('You have nothing there right now.') elseif #list == 1 then push(r[1], list[1].rows) else push(r[1], list) end
    else put(p.i, { name = r[1], lines = { r[2] } }); shut() end
end
local function back()
    local p = B.pick
    if not p then return end
    if p.type then p.type = nil else p.pages[#p.pages] = nil; if #p.pages == 0 then shut() end end
end
local keys
function B.act(what)
    local p = B.pick
    if not p or p.capture then return end
    if what == 'back' then return back() end
    if p.type or os.clock() - (p.typed_at or -9) < 0.2 or p.i > PAD and os.clock() - p.at < 0.2 then return end      -- (a pad's press can come twice: the one that opened this isn't for it)
    local t = top()
    if what == 'up' then t.at = (t.at - 2) % #t.rows + 1 elseif what == 'down' then t.at = t.at % #t.rows + 1 elseif what == 'left' then t.at = math.max(1, t.at - 9) elseif what == 'right' then t.at = math.min(#t.rows, t.at + 9) elseif what == 'select' then choose() end
end
local function typing() return B.pick and B.pick.type and not K.chatting() end
function B.events()
    keys = K.new(function () return B.pick ~= nil and not B.pick.capture end, function (w) B.act(w) end, { up = true, down = true, left = true, right = true, select = true, back = true })
    vana.on('key_data', function (e) if e.down and typing() then return true end end)
    vana.on('key_state', function (e) if typing() then pcall(function () local all = ffi.cast('uint8_t*', e.data_raw); for i = 0, 255 do all[i] = 0 end end) end end)
end
local function captured()                                           -- "press a key"
    local p = B.pick
    local ok, c = pcall(vana.binds.capture)
    if not ok or type(c) ~= 'table' or not (c.done or c.cancelled) then return end
    pcall(vana.binds.capture_end); p.capture = nil
    if c.done and c.key then
        local spec = (c.ctrl and '^' or '') .. (c.alt and '!' or '') .. (c.shift and '+' or '') .. (c.win and '@' or '') .. tostring(c.key):lower()
        local all = B.data.hotbars.keys
        for i = 1, 3 * B.EACH do if i ~= p.i and B.key(i) == spec then all['b' .. i] = '' end end        -- (one key, one box)
        all['b' .. p.i] = spec
        B.sig = nil; B.save()
    end
    p.pages = {}; B.edit(p.i)
end

-- drawing ------------------------------------------------------------------------------------------------------------------------------
local function picture(dl, s, x, y, z, a)
    if s.cmd == '/item' then if s.id and L.item(dl, s.id, x, y, z, a) then return end return L.image(dl, 'menu/items', x, y, z, z, a) end
    if s.lines and #s.lines == 1 and s.lines[1]:find('^/mist set ') then return L.image(dl, 'menu/equipment', x, y, z, z, a) end
    if not s.cmd then return L.image(dl, 'menu/macros', x, y, z, z, a) end
    if s.cmd == '/ws' then return L.image(dl, 'menu/attack', x, y, z, z, a) end
    local q = known(s.cmd, s.name)
    local c = s.cmd == '/ma' and q and ELEMENT[q.d.element]
    local pic = D.icon(s.name, s.cmd == '/ma')
    if c and pic == 'menu/magic' then L.image(dl, pic, x, y, z, z, a, c[1], c[2], c[3]) else L.image(dl, pic, x, y, z, z, a) end
end
local function brief(s, size, room)                                 -- a name in the room of a box: "Provoke", "Cure IV", "Rag. Fists"
    if L.width(s, size) <= room then return s end
    local a, b = s:match('^(%S+) (.+)$')
    if a and #a > 4 then local t = a:sub(1, 3) .. '. ' .. b; if L.width(t, size) <= room then return t end end
    while #s > 2 and L.width(s, size) > room do s = s:sub(1, -2); while #s > 1 and s:byte(-1) >= 192 do s = s:sub(1, -2) end end
    return s
end
local function box(dl, i, x, y, z, k, o, now, lit, ghost)
    local s = get(i)
    L.slot(dl, x, y, z, s ~= nil, k)
    local pressed = B.last == i and now - (B.last_at or -9) < 0.22
    if s and not ghost then
        local why, left, many = state(s)
        local pz = (o.names and 36 or 46) * k
        picture(dl, s, x + (z - pz) / 2, y + (o.names and 5 or 6) * k, pz, (why == nil or why == 'wait') and 1 or 0.35)
        if o.names then L.text(dl, brief(s.name, 16 * k, z - 4 * k), x + z / 2, y + z - 19 * k, 16 * k, why == nil and L.WHITE or L.SOFT, 0.5, false, 1, true) end
        if why == 'wait' then
            local f = B.full[i]
            if not f or f.name ~= s.name or left > f.left + 1 then f = { name = s.name, full = left }; B.full[i] = f end
            f.left = left
            local part = math.max(0, math.min(1, left / math.max(0.1, f.full)))
            dl:AddRectFilled({ x + 1, y + 1 + (z - 2) * (1 - part) }, { x + z - 1, y + z - 1 }, L.rgba(0, 0.02, 0.06, 0.72), 4 * k)
            L.text(dl, D.time(left), x + z / 2, y + z / 2 - 17 * k, (left >= 60 and 24 or 30) * k, L.WHITE, 0.5, true)
        else B.full[i] = nil end
        if why == 'mp' or why == 'tp' then L.text(dl, why:upper(), x + z - 4 * k, y + 1 * k, 16 * k, L.RED, 1, true) end
        if many then L.text(dl, many, x + z - 4 * k, y + 22 * k, 19 * k, L.GOLD, 1, true) end
    end
    local keyed
    if o.keys and (s or lit or L.xiv) then local t = B.label(B.key(i)); if t ~= '' then keyed = t end end
    if pressed then dl:AddRectFilled({ x, y }, { x + z, y + z }, L.rgba(1, 0.9, 0.6, 0.35 * (1 - (now - B.last_at) / 0.22)), 6 * k) end
    local on = lit or pressed or B.pick and B.pick.i == i
    L.image(dl, 'glass/slot', x - 1 * k, y - 1 * k, z + 2 * k, z + 2 * k, s and 1 or 0.7)
    if keyed then L.text(dl, keyed, x + 6 * k, y + 3 * k, 17 * k, B.taken[i] and L.GREY or L.xiv and L.WHITE or L.GOLD, 0, true, s and 1 or 0.6) end
    if on then for g = 0, 1 do dl:AddRect({ x + g, y + g }, { x + z - g, y + z - g }, L.rgba(1, 0.86, 0.45, 0.95), 6 * k) end end
end
B.box = box
local function inside(x, y, k, o, w, h)              -- (the tray's rim stays on the screen)
    local q = o.tray and L.tray_of()
    if q then
        local s, sw, sh = 62 * k / q.each, vana.ui.screen()
        x = math.max(q.edge[1] * s, math.min(sw - w - q.edge[1] * s, x)); y = math.max(q.edge[2] * s, math.min(sh - h - q.edge[3] * s, y))
    end
    return x, y, q
end
-- the tray alone, before every other piece: its rim is wider than the boxes, and must not lie over what is beside them
function B.draw_tray(dl, x, y, k, st, o, w, h, editing)
    local q
    x, y, q = inside(x, y, k, o, w, h)
    if q and (editing or os.clock() - (X.bar_up or -9) >= 0.1) then L.tray(dl, x, y, w, h, k) end
end
function B.draw(dl, x, y, k, st, o, w, h, editing)
    B.st = st
    local now = os.clock()
    look(st, now)
    x, y = inside(x, y, k, o, w, h)
    B.at, B.hot = { x = x, y = y, w = w, h = h, k = k }, nil
    if now - (X.bar_up or -9) < 0.1 and not editing then shut(); return end           -- (the game's macro bar comes up in this place)
    local z, gap = B.BOX * k, 4 * k
    local hover, click, _, mx, my, right = false, false, 0, 0, 0, false
    if not editing then hover, click, _, mx, my, right = L.mouse('hotbar', x, y, w, h) end
    local lines = math.ceil(B.EACH / o.per_row)
    local function where(i) local bar, n = math.floor((i - 1) / B.EACH), (i - 1) % B.EACH; return x + n % o.per_row * z, y + (bar * lines + math.floor(n / o.per_row)) * z end
    local g = B.grab
    if g then mx, my = imgui.GetMousePos() end
    local over
    for i = 1, o.bars * B.EACH do
        local bx, by = where(i)
        if (hover or g) and mx >= bx and mx < bx + z and my >= by and my < by + z then over = i end
        box(dl, i, bx + gap / 2, by + gap / 2, z - gap, k, o, now, over == i, g and g.far and g.i == i)
    end
    if editing then return end
    if bare(false) then L.text(dl, 'Right click a box to choose what it does', x + w / 2, y + h / 2 - 12 * k, 21 * k, L.WHITE, 0.5) end
    if g then
        g.far = g.far or not o.lock and math.abs(mx - g.x) + math.abs(my - g.y) > 12 * k
        if g.far and get(g.i) then picture(dl, get(g.i), mx - 20 * k, my - 20 * k, 40 * k, 0.9) end
        if not imgui.IsMouseDown(0) then                            -- let go: used, or swapped with the one it's on
            B.grab = nil
            if not g.far then if over == g.i then B.press(g.i) end
            elseif over and over ~= g.i then local a, b = get(g.i), get(over); put(over, a); put(g.i, b) end
        end
    elseif over and click then
        if get(over) then B.grab = { i = over, x = mx, y = my } elseif not o.lock then B.edit(over) end
    elseif over and right and not o.lock then if B.pick and B.pick.i == over then shut() else B.edit(over) end end
    if over and not B.grab and not B.pick and get(over) then B.hot = over end
end
-- the same bar, only to look at: for the settings
function B.preview(dl, x, y, w, h, k, o)
    local bw, bh = B.size(o)
    local q = o.tray and L.tray_of()
    local s = q and 62 / q.each or 0
    local ex, et, eb = q and q.edge[1] * s or 0, q and q.edge[2] * s or 0, q and q.edge[3] * s or 0
    k = math.min(k, w / (bw + ex * 2), h / (bh + et + eb))
    local x0, y0 = x + (w - bw * k) / 2, y + et * k + (h - (bh + et + eb) * k) / 2
    if q then L.tray(dl, x0, y0, bw * k, bh * k, k) end
    local lines = math.ceil(B.EACH / o.per_row)
    for i = 1, o.bars * B.EACH do
        local bar, n = math.floor((i - 1) / B.EACH), (i - 1) % B.EACH
        box(dl, i, x0 + (n % o.per_row * B.BOX + 2) * k, y0 + ((bar * lines + math.floor(n / o.per_row)) * B.BOX + 2) * k, (B.BOX - 4) * k, k, o, os.clock())
    end
end
local INPUT = 1 + 2 + 4 + 8 + 16 + 32 + 128 + 256
-- over everything else: the picker, or what the box under the mouse is
function B.draw_over(dl, sw, sh, scale, o)
    if keys then keys.tick() end
    step()
    local p = B.pick
    local pad = (p and p.i or B.hot or 0) > PAD
    local a = pad and require('mist.crossbar').at or not pad and B.at
    if not a or not B.st then return end
    local k = sh / 1080 * scale
    if not p then
        local s = B.hot and o.tips and get(B.hot)
        if not s then return end
        local q = s.cmd and known(s.cmd, s.name)
        local more = {}
        if q and (q.d.mp or 0) > 0 then more[#more + 1] = q.d.mp .. ' MP' end
        if s.cmd == '/ws' then more[#more + 1] = '1000 TP' end
        if s.lines then more[#more + 1] = #s.lines == 1 and s.lines[1] or #s.lines .. ' lines' end
        local key = B.label(B.key(B.hot), true)
        more[#more + 1] = B.hot > PAD and B.pad_label(B.hot) or B.taken[B.hot] and key .. ' is used by another bind' or key == 'No key' and key or 'Key: ' .. key
        local t = table.concat(more, '    ')
        local w = math.max(L.width(s.name, 28 * k), L.width(t, 22 * k)) + 60 * k
        local x, y = math.max(4, math.min(sw - w - 4, a.x + a.w / 2 - w / 2)), a.y > 96 * k and a.y - 90 * k or a.y + a.h + 8 * k
        L.frame(dl, 'glass/frame_dark', x, y, w, 82 * k, 0.155, 0.16, 24 * k)
        L.text(dl, s.name, x + w / 2, y + 10 * k, 28 * k, L.WHITE, 0.5); L.text(dl, t, x + w / 2, y + 44 * k, 22 * k, L.SOFT, 0.5)
        return
    end
    if p.capture then captured(); p = B.pick; if not p then return end end
    local t, now = top(), os.clock()
    local rh, n = 38 * k, math.min(10, #t.rows)
    local w, h = 460 * k, 74 * k + n * rh + 40 * k
    local x = math.max(4, math.min(sw - w - 4, a.x + a.w / 2 - w / 2))
    local y = a.y - h - 10 * k
    if y < 4 then y = math.min(sh - h - 4, a.y + a.h + 10 * k) end
    L.shadow(dl, x, y, w, h, k); L.frame(dl, 'glass/frame', x, y, w, h, 0.155, 0.16, 40 * k)
    L.text(dl, L.cut(t.title, 28 * k, w - 60 * k), x + w / 2, y + 22 * k, 28 * k, L.GOLD, 0.5)
    local hover, click, wheel, mx, my, right = L.mouse('hotbar picker', x, y, w, h)
    if p.type then click, wheel = false, 0 end
    if wheel ~= 0 then t.first = t.first + (wheel > 0 and -3 or 3) elseif t.at ~= t.shown then t.first = math.max(t.at - n + 1, math.min(t.first, t.at)) end
    t.first, t.shown = math.max(1, math.min(#t.rows - n + 1, t.first)), t.at
    local chosen
    for i = t.first, t.first + n - 1 do
        local r, ry = t.rows[i], y + 62 * k + (i - t.first) * rh
        if hover and not p.capture and my >= ry and my < ry + rh then t.at, t.shown = i, i; chosen = click end
        if i == t.at then L.three(dl, 'glass/select', x + 16 * k, ry - 1 * k, w - 32 * k, rh + 2 * k, 0.11, 1.38) end
        local pic = r.cmd or r.lines or r.rows
        if r.cmd then picture(dl, r, x + 38 * k, ry + 4 * k, 30 * k, 1) elseif pic then L.image(dl, r.lines and 'menu/macros' or 'menu/abilities', x + 38 * k, ry + 4 * k, 30 * k, 30 * k) elseif r[3] then L.image(dl, r[3], x + 38 * k, ry + 4 * k, 30 * k, 30 * k) end
        local v = r[4] or r.key or r.rows and tostring(#r.rows) or (r.mp or 0) > 0 and r.mp .. ' MP' or r.count and 'x' .. r.count
        L.text(dl, L.cut(r.name or r[1], 26 * k, w - 116 * k - (v and L.width(v, 22 * k) + 8 * k or 0)), x + 78 * k, ry + 5 * k, 26 * k, i == t.at and L.WHITE or L.SOFT)
        if v then L.text(dl, v, x + w - 38 * k, ry + 7 * k, 22 * k, L.GOLD, 1) end
    end
    if t.first > 1 then L.image(dl, 'glass/scroll_up', x + w - 46 * k, y + 44 * k, 18 * k, 11 * k) end
    if t.first + n - 1 < #t.rows then L.image(dl, 'glass/scroll_down', x + w - 46 * k, y + h - 48 * k, 18 * k, 11 * k) end
    local foot = p.capture and 'Press the key you want. Escape: no change.' or p.said and now - p.said_at < 3 and p.said or p.type and 'Enter keeps it, Escape goes back.' or p.i > PAD and '' or #p.pages > 1 and 'Right click: back' or 'Right click: close'
    if foot == '' then foot = 'Confirm: choose.  Cancel: ' .. (#p.pages > 1 and 'back.' or 'close.') .. '  Left, right: faster.' end
    L.text(dl, foot, x + w / 2, y + h - 37 * k, 21 * k, p.capture and L.GOLD or L.SOFT, 0.5)
    if p.type then
        local iy = y + 62 * k + (t.at - t.first) * rh
        imgui.SetNextWindowPos({ x + 30 * k, iy }, 1); imgui.SetNextWindowSize({ w - 60 * k, 36 * k }, 1)
        imgui.PushStyleVar(ImGuiStyleVar_WindowPadding, { 0, 0 }); imgui.PushStyleColor(7, { 0.02, 0.12, 0.22, 0.98 }); imgui.PushStyleColor(0, { 0.95, 0.98, 1, 1 })
        local done
        if imgui.Begin('Mistglass hotbar line', { true }, INPUT) then
            if p.type.focus then p.type.focus = nil; imgui.SetKeyboardFocusHere() end
            imgui.PushItemWidth(w - 60 * k); done = L.typed('##misthotbar', p.type.box, 100); imgui.PopItemWidth()
        end
        imgui.End(); imgui.PopStyleColor(2); imgui.PopStyleVar(1)
        if done then
            local s = p.type.box[1]:gsub('[%c]', ''):gsub('^%s+', ''):gsub('%s+$', '')
            p.type, p.typed_at = nil, now
            if s ~= '' then
                if s:sub(1, 1) ~= '/' then s = '/' .. s end
                put(p.i, { name = s:match('"(.-)"') or s:gsub('^/', ''), lines = { s } }); shut()
            end
        end
        return
    end
    if chosen then choose() elseif hover and right then back()
    elseif not hover and now - p.at > 0.2 and not p.capture and imgui.IsMouseClicked(0) and not (a and select(1, imgui.GetMousePos()) >= a.x and select(1, imgui.GetMousePos()) < a.x + a.w and select(2, imgui.GetMousePos()) >= a.y and select(2, imgui.GetMousePos()) < a.y + a.h) then shut() end
end
return B
