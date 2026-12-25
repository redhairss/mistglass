-- The squad page's other views of one mate: stats, gear (with a list to choose from for each slot) and what it can cast and use.
-- They read the server's "squadsheet:" lines and its gear lists ("squadpanel:gl|"), asked for only while one of them is up.
local L, R = require('mist.lib'), require('mist.squadrules')
local V = { sheets = {}, lists = {}, pend = {}, freed = {} }
V.NAMES = { 'Merits', 'Stats', 'Gear', 'Spells', 'Gambits' }
-- the equipment slots as the page has them, two columns: the server's number, its word, ours
V.SLOTS = { { 0, 'main', 'Main' }, { 1, 'sub', 'Sub' }, { 2, 'range', 'Range' }, { 3, 'ammo', 'Ammo' }, { 4, 'head', 'Head' }, { 5, 'body', 'Body' }, { 6, 'hands', 'Hands' }, { 7, 'legs', 'Legs' },
    { 8, 'feet', 'Feet' }, { 9, 'neck', 'Neck' }, { 10, 'waist', 'Waist' }, { 15, 'back', 'Back' }, { 11, 'ear1', 'Left ear' }, { 12, 'ear2', 'Right ear' }, { 13, 'ring1', 'Left ring' }, { 14, 'ring2', 'Right ring' } }
V.PICKS, V.LONGEST = 10, 150                     -- rows of the list; the most pieces the server names for one slot
local JOBS = { 'WAR', 'MNK', 'WHM', 'BLM', 'RDM', 'THF', 'PLD', 'DRK', 'BST', 'BRD', 'RNG', 'SAM', 'NIN', 'DRG', 'SMN', 'BLU', 'COR', 'PUP', 'DNC', 'SCH', 'GEO', 'RUN' }
local JOB = {}; for i, j in ipairs(JOBS) do JOB[j] = i end
local RACES = { ['Hume M'] = 1, ['Hume F'] = 2, ['Elvaan M'] = 3, ['Elvaan F'] = 4, ['Tarutaru M'] = 5, ['Tarutaru F'] = 6, Mithra = 7, Galka = 8 }
local GREY = { 0.66, 0.73, 0.80 }
local S                                          -- the page itself (squad.lua)
function V.join(page) S = page; R.join(page, V) end
function V.forget() V.sheets, V.lists, V.pend, V.freed, V.coming, V.listing, V.trying, V.last = {}, {}, {}, {}, nil, nil, nil, nil; R.forget() end

local function split(l) local f = {}; for p in (l .. '|'):gmatch('(.-)|') do f[#f + 1] = p end return f end
local ROMAN = { Ii = 'II', Iii = 'III', Iv = 'IV', Vi = 'VI', Vii = 'VII', Viii = 'VIII', Ix = 'IX', Tp = 'TP', Hp = 'HP', Mp = 'MP' }
function V.pretty(n)
    n = tostring(n or ''):gsub('_', ' ')
    return (n:gsub("(%a)([%a']*)", function (a, b) local w = a:upper() .. b; return ROMAN[w] or w end))
end
function V.item_name(id, name) local d = L.itemdata(id); return d and d.name or V.pretty(name) end

-- ------------------------------------------------------------------ the server's lines
function V.sheet_line(l)
    local f = split(l)
    if f[1] == 'slot' then V.coming = { slot = tonumber(f[2]), jobs = {}, vital = {}, stat = {}, combat = {}, haste = {}, eq = {}, spells = {}, abilities = {}, locked = {}, notes = {} }; return end
    local c = V.coming
    if not c then return end
    if f[1] == 'hdr' then c.job, c.race = f[3], f[9]
    elseif f[1] == 'job' then c.jobs[#c.jobs + 1] = { f[2], tonumber(f[3]) or 0 }
    elseif f[1] == 'vital' then c.vital[f[2]] = { tonumber(f[3]) or 0, tonumber(f[4]) or 0 }; c.live = true
    elseif f[1] == 'stat' or f[1] == 'combat' or f[1] == 'haste' then local t = c[f[1]]; t[#t + 1] = { f[2], tonumber(f[3]) or 0 }
    elseif f[1] == 'eq' then c.eq[tonumber(f[2]) or -1] = { id = tonumber(f[5]) or 0, name = f[4] }
    elseif f[1] == 'lock' then c.lock = tonumber(f[2]) or 0
    elseif f[1] == 'spell' then c.spells[#c.spells + 1] = { V.pretty(f[2]), tonumber(f[3]) or 0 }
    elseif f[1] == 'ability' then c.abilities[#c.abilities + 1] = { V.pretty(f[2]), tonumber(f[3]) or 0 }
    elseif f[1] == 'lockedspell' then c.locked[#c.locked + 1] = { V.pretty(f[2]), tonumber(f[3]) or 0 }
    elseif f[1] == 'note' and not f[2]:find('^Not called') then c.notes[#c.notes + 1] = f[2]
    elseif f[1] == 'end' then c.at = os.clock(); V.sheets[c.slot or 0] = c; V.coming = nil end
end
-- gl|<mate>|<slot>|<item>|<level>|<name> ..., gle|<mate>|<slot>|<how many>; true: it was one of these
function V.list_line(l)
    if not l:find('^gle?|') then return false end
    local f = split(l)
    local key = f[2] .. ' ' .. f[3]
    if f[1] == 'gl' then
        if not V.listing or V.listing.key ~= key then V.listing = { key = key } end
        table.insert(V.listing, { id = tonumber(f[4]) or 0, level = tonumber(f[5]) or 0, name = f[6] })
    else
        local got, n = V.listing and V.listing.key == key and V.listing or { key = key }, tonumber(f[4]) or 0
        V.listing = nil
        if #got == math.min(n, V.LONGEST) then got.at = os.clock(); V.lists[key] = got end          -- (one with lines missing is asked for again)
    end
    return true
end
local function bit_on(mask, n) return math.floor((tonumber(mask) or 0) / 2 ^ n) % 2 == 1 end
-- a locked slot is one auto-equip leaves alone; the server locks what is changed by hand while auto-equip is on
function V.locked(m, eq) local s = V.sheets[m.slot]; return s ~= nil and bit_on(s.lock, eq) end
local function set_lock(slot, word, on)
    local s = V.sheets[slot]
    for _, x in ipairs(V.SLOTS) do if s and x[2] == word and bit_on(s.lock, x[1]) ~= on then s.lock = (s.lock or 0) + (on and 1 or -1) * 2 ^ x[1] end end
    V.freed[slot] = not on or nil                -- (a freed slot is filled at the next call)
end
function V.lock(m, i)
    local s, on = V.SLOTS[i], not V.locked(m, V.SLOTS[i][1])
    V.last = { slot = m.slot, name = m.name, at = os.clock() }
    S.act(('!squad gearlock %d %s %s'):format(m.slot, s[2], on and 'on' or 'off'), (on and 'Locking %s...' or 'Unlocking %s...'):format(s[3]:lower()))
end
-- what came of a change of gear, in the server's words
function V.heard(t)
    local z = V.last
    if z and os.clock() - z.at < 8 then
        local word, how = t:match('^' .. z.name:gsub('%p', '%%%0') .. ' %(%u+%): (%w+) (%w+)%.')
        if how == 'locked' or how == 'unlocked' then set_lock(z.slot, word, how == 'locked') end
        word = t:match('^Auto%-equip stays on; (%w+) is now locked'); if word then local was = V.freed[z.slot]; set_lock(z.slot, word, true); V.freed[z.slot] = was end
    end
    local w = V.trying
    if not w or os.clock() - w.at > 8 then return end
    if t:find('^' .. w.name:gsub('%p', '%%%0') .. ' now wears ') or t:find('^' .. w.name:gsub('%p', '%%%0') .. ' took off the ' .. w.word .. ' item') then
        V.pend[w.slot] = V.pend[w.slot] or {}
        V.pend[w.slot][w.eq] = { id = w.id, name = w.item }
        V.trying = nil
        local s = V.sheets[w.slot]; if s then s.at = -99 end
    end
end
function V.pending(m) local p = V.pend[m.slot]; return m.out and (p ~= nil and next(p) ~= nil or V.freed[m.slot] == true) and S.caps.reapply1 == true end
-- the new pieces are on from here (called again, or away: the next call puts them on); the server is asked again in a while
function V.applied(m)
    local s, now = V.sheets[m.slot], os.clock()
    if s then for eq, p in pairs(V.pend[m.slot] or {}) do s.eq[eq] = p.id > 0 and p or nil end; s.at = now - 52 end
    V.pend[m.slot], V.freed[m.slot], m.sheet_asked = nil, nil, now
end
function V.worn(m, eq)                           -- the piece in a slot, and whether it waits for the next call
    local p = V.pend[m.slot] and V.pend[m.slot][eq]
    if p then return p.id > 0 and p or nil, true end
    local s = V.sheets[m.slot]
    return s and s.eq[eq], false
end

-- ------------------------------------------------------------------ choosing a piece
-- pieces in your inventory this mate could wear there but the squad hasn't been given (only there: the server takes them from it)
function V.from_bags(m, eq, list)
    local s = V.sheets[m.slot]
    local out, seen, job, race = {}, {}, JOB[m.job], s and RACES[s.race]
    if not list or #list >= V.LONGEST or S.caps.bags3 or not job or not race then return out end                  -- (a cut list doesn't say what they lack)
    for _, x in ipairs(list) do seen[x.id] = true end
    do
        local ok, bag = pcall(vana.game.container, 0)
        for i = 1, ok and type(bag) == 'table' and (bag.capacity or 1) - 1 or 0 do
            local e = bag[i]
            if e and (e.id or 0) > 0 and (e.flags or 0) == 0 and not seen[e.id] then
                seen[e.id] = true
                local d = L.itemdata(e.id)
                -- (item data counts the jobs from bit 1, WAR)
                if d and bit_on(d.slots, eq) and bit_on(d.jobs, job) and bit_on(d.races or 0, race) and (d.level or 0) <= m.level then out[#out + 1] = { id = e.id, level = d.level or 0, name = d.name, give = true } end
            end
        end
    end
    table.sort(out, function (a, b) return a.level > b.level or a.level == b.level and a.name < b.name end)
    return out
end
function V.rows(m, eq)
    local list = V.lists[m.slot .. ' ' .. eq]
    if not list then return nil end
    if not list.rows then
        list.rows = {}
        for _, x in ipairs(list) do list.rows[#list.rows + 1] = x end
        for _, x in ipairs(V.from_bags(m, eq, list)) do list.rows[#list.rows + 1] = x end
        table.insert(list.rows, 1, { id = 0, name = 'Nothing (take it off)' })
        table.insert(list.rows, 1, { id = -1 })
    end
    return list.rows
end
function V.open_slot(m, i)
    local s = V.SLOTS[i]
    V.lists[m.slot .. ' ' .. s[1]] = nil
    S.open.pick = { i = i, eq = s[1], row = 1, top = 1, asked = os.clock() }
    S.ask(('!squad gearlist %d %d'):format(m.slot, s[1]), true)
end
function V.choose(m)
    local p = S.open.pick
    local rows = p and V.rows(m, p.eq)
    local x = rows and rows[p.row]
    if not x then return end
    if x.id < 0 then V.lock(m, p.i); S.open.pick = nil; return end
    local s, worn = V.SLOTS[p.i], V.worn(m, p.eq)
    if (worn and worn.id or 0) == x.id then S.note = { text = x.id == 0 and 'There is nothing there now.' or m.name .. ' has that on already.', at = os.clock() }; return end
    local name = x.id > 0 and V.item_name(x.id, x.name) or ''
    if x.give and not S.sure('give ' .. x.id) then S.note = { text = ('Give your %s to the squad for good? Confirm again.'):format(name), at = os.clock() }; return end
    V.trying = { slot = m.slot, name = m.name, eq = p.eq, word = s[2], id = x.id, item = name, at = os.clock() }
    V.last = { slot = m.slot, name = m.name, at = os.clock() }
    if x.give then S.act('!squad give ' .. x.id, 'Giving ' .. name .. '...') end
    if x.id == 0 then S.act(('!squad unequip %d %s'):format(m.slot, s[2]), 'Taking it off...')
    else S.act(('!squad equip %d %d %s'):format(m.slot, x.id, s[2]), ('%s: %s'):format(s[3], name)) end
    S.open.pick = nil
end

-- ------------------------------------------------------------------ keys: what the view does with a press; true when it was its own
function V.count(m, q)                           -- how many places the cursor has under the tabs
    if q.view == 5 then return R.count(m) end
    if q.view == 3 and V.sheets[m.slot] then return #V.SLOTS end
    return q.view == 4 and V.sheets[m.slot] and 1 or 0
end
function V.press(m, q, what)
    if q.view == 5 then return R.press(m, q, what) end
    local p = q.pick
    if p then
        local n = #(V.rows(m, p.eq) or {})
        if what == 'back' or what == 'left' then q.pick = nil
        elseif n == 0 then return true
        elseif what == 'up' then p.row = (p.row - 2) % n + 1 elseif what == 'down' then p.row = p.row % n + 1
        elseif what == 'select' then V.choose(m) end
        return true
    end
    if q.item < 3 then return false end
    if q.view == 3 then
        local i, half = q.item - 2, #V.SLOTS / 2
        if what == 'up' then q.item = (i == 1 or i == half + 1) and 2 or q.item - 1
        elseif what == 'down' then if i ~= half and i ~= #V.SLOTS then q.item = q.item + 1 end
        elseif what == 'right' then if i <= half then q.item = q.item + half end
        elseif what == 'left' then if i > half then q.item = q.item - half else return false end
        elseif what == 'select' then V.open_slot(m, i) else return false end
        return true
    elseif q.view == 4 then
        if what == 'down' then q.scroll = (q.scroll or 0) + 1 elseif what == 'up' and (q.scroll or 0) > 0 then q.scroll = q.scroll - 1
        elseif what == 'up' then q.item = 2 else return false end
        return true
    end
    return false
end
function V.tick(m, q, now)
    if not m.out and (V.pend[m.slot] or V.freed[m.slot]) then V.applied(m) end
    if q.view == 1 or now - q.moved < 0.6 then return end
    if q.view == 5 then return R.tick(m, q, now) end
    local s = V.sheets[m.slot]
    local every = m.out and q.view == 2 and 12 or 60
    if now - (s and s.at or -99) > every and now - (m.sheet_asked or -99) > 6 then m.sheet_asked = now; S.ask('!squad sheet ' .. m.slot) end
    local p = q.pick
    if p and not V.lists[m.slot .. ' ' .. p.eq] and now - p.asked > 6 then p.asked = now; S.ask(('!squad gearlist %d %d'):format(m.slot, p.eq)) end
end

-- ------------------------------------------------------------------ drawing: g = { dl, k, x, y, w, bottom, now, hit, fit, pulse }
local function lines_of(text, width, size)        -- a text broken into lines that fit
    local out = {}
    for part in (tostring(text):gsub('\r', '') .. '\n'):gmatch('(.-)\n') do
        local line = ''
        for word in part:gmatch('%S+') do
            local try = line == '' and word or line .. ' ' .. word
            if line ~= '' and L.width(try, size) > width then out[#out + 1] = line; line = word else line = try end
        end
        if line ~= '' then out[#out + 1] = line end
    end
    return out
end
local BARS = { { 'HP', 0.40, 0.90, 0.55 }, { 'MP', 0.55, 0.75, 1.0 }, { 'TP', 1.0, 0.82, 0.34 } }
local function stats(g, m, s)
    local dl, k, x, w = g.dl, g.k, g.x, g.w
    local y = g.y + 6 * k
    if not s.live then
        L.text(dl, m.name .. ' is away.', x + w / 2, y + 90 * k, 26 * k, L.SOFT, 0.5); L.text(dl, 'Call them to see their stats.', x + w / 2, y + 124 * k, 22 * k, GREY, 0.5)
    else
        for i, b in ipairs(BARS) do
            local v, bx, bw = s.vital[b[1]] or { 0, 0 }, x + (i - 1) * w / 3, w / 3 - 18 * k
            L.text(dl, b[1], bx, y, 22 * k, L.SOFT, 0, true)
            L.text(dl, i == 3 and tostring(v[1]) or v[1] .. ' / ' .. v[2], bx + bw, y, 22 * k, L.WHITE, 1)
            L.image(dl, 'glass/line_empty', bx, y + 28 * k, bw, 13 * k, 0.85); L.part(dl, 'glass/line_fill', bx, y + 28 * k, bw, 13 * k, v[2] > 0 and v[1] / v[2] or 0, 1, b[2], b[3], b[4])
        end
        local rows = {}
        for _, c in ipairs(s.combat) do rows[#rows + 1] = { c[1], tostring(c[2]) } end
        for _, c in ipairs(s.haste) do if c[2] ~= 0 then rows[#rows + 1] = { 'Haste (' .. c[1] .. ')', ('%.1f%%'):format(c[2] / 100) } end end
        for i, c in ipairs(s.stat) do
            local ry = y + (62 + (i - 1) * 38) * k
            L.text(dl, c[1], x + 6 * k, ry, 24 * k, GREY); L.text(dl, c[2], x + 190 * k, ry, 24 * k, L.WHITE, 1, true)
        end
        for i = 1, math.min(#rows, 8) do
            local ry = y + (62 + (i - 1) * 38) * k
            L.text(dl, rows[i][1], x + 270 * k, ry, 24 * k, GREY); L.text(dl, rows[i][2], x + w - 8 * k, ry, 24 * k, L.WHITE, 1, true)
        end
    end
    local t = {}
    for i = 1, #s.jobs do t[i] = s.jobs[i][1] .. ' ' .. s.jobs[i][2] end
    L.image(dl, 'glass/divider', x - 6 * k, y + 376 * k, w + 12 * k, 10 * k, 0.6)
    L.text(dl, 'Jobs' .. (s.race and s.race ~= '?' and '   (' .. V.pretty(s.race) .. ')' or ''), x, y + 392 * k, 22 * k, L.GOLD, 0, true)
    for i, l in ipairs(lines_of(table.concat(t, ',  '), w, 21 * k)) do if i <= 5 then L.text(dl, l, x, y + (394 + i * 28) * k, 21 * k, L.SOFT) end end
end
local function gear(g, m, s, q)
    local dl, k, x, w = g.dl, g.k, g.x, g.w
    local half, cw, rh = #V.SLOTS / 2, (w - 12 * k) / 2, 58 * k
    for i, slot in ipairs(V.SLOTS) do
        local cx, cy = x + (i > half and cw + 12 * k or 0), g.y + ((i - 1) % half) * rh
        local it, waits = V.worn(m, slot[1])
        L.image(dl, 'glass/row_dark', cx, cy, cw, rh - 5 * k, 0.55)
        if q.pane and q.item == i + 2 then L.image(dl, 'glass/row_pick', cx, cy, cw, rh - 5 * k, g.pulse) end
        if it then L.item(dl, it.id, cx + 8 * k, cy + 8 * k, 38 * k) end
        L.text(dl, slot[3], cx + 56 * k, cy + 5 * k, 18 * k, GREY)
        local lock = V.locked(m, slot[1])
        L.image(dl, 'markers/lock', cx + cw - 36 * k, cy + 13 * k, 28 * k, 28 * k, lock and 1 or 0.22)
        g.hit(cx + cw - 44 * k, cy, 44 * k, rh - 5 * k, function () q.pane, q.item = true, i + 2; V.lock(m, i) end)
        if waits then L.text(dl, 'not on yet', cx + cw - 46 * k, cy + 5 * k, 17 * k, L.YELLOW, 1) end
        g.fit(dl, it and V.item_name(it.id, it.name) or 'Empty', cx + 56 * k, cy + 25 * k, 22 * k, cw - 104 * k, waits and L.YELLOW or it and L.WHITE or GREY)
        g.hit(cx, cy, cw, rh - 5 * k, function () q.pane, q.item = true, i + 2; V.open_slot(m, i) end)
    end
    local y = g.y + half * rh + 8 * k
    if V.pending(m) then L.text(dl, 'Press Apply changes to put it on: ' .. m.name .. ' is called again.', x, y, 20 * k, L.YELLOW); y = y + 28 * k end
    L.text(dl, 'A bright padlock: auto-equip leaves that slot alone.', x, y, 19 * k, GREY); y = y + 25 * k
    for i = 1, math.min(#s.notes, 2) do for _, l in ipairs(lines_of(s.notes[i], w, 19 * k)) do if y + 24 * k < g.bottom then L.text(dl, l, x, y, 19 * k, GREY); y = y + 24 * k end end end
end
local function picker(g, m, q)
    local dl, k, x, w, p = g.dl, g.k, g.x, g.w, q.pick
    local slot, rows = V.SLOTS[p.i], V.rows(m, p.eq)
    L.text(dl, slot[3], x, g.y, 26 * k, L.GOLD, 0, true)
    if not rows then L.text(dl, 'Asking the server...', x + w / 2, g.y + 120 * k, 26 * k, L.SOFT, 0.5); return end
    p.row = math.max(1, math.min(p.row, #rows))
    p.top = math.max(p.row - V.PICKS + 1, math.min(p.top, p.row)); p.top = math.max(1, math.min(p.top, math.max(1, #rows - V.PICKS + 1)))
    L.text(dl, #rows == 2 and 'Nothing fits here yet' or ('%d of %d'):format(p.row, #rows), x + w, g.y + 4 * k, 20 * k, GREY, 1)
    local now_on = V.worn(m, p.eq)
    local top, rh = g.y + 40 * k, 41 * k
    for i = p.top, math.min(#rows, p.top + V.PICKS - 1) do
        local r, ry = rows[i], top + (i - p.top) * rh
        if i == p.row then L.image(dl, 'glass/row_pick', x, ry, w, rh - 3 * k, g.pulse) end
        if r.id > 0 then L.item(dl, r.id, x + 8 * k, ry + 3 * k, 32 * k) end
        local on = (now_on and now_on.id or 0) == r.id
        if r.id < 0 then local lock = V.locked(m, p.eq); r.name = lock and 'Unlock: let auto-equip choose' or 'Lock: auto-equip leaves it alone'; L.image(dl, 'markers/lock', x + 11 * k, ry + 6 * k, 26 * k, 26 * k, lock and 1 or 0.4) end
        g.fit(dl, r.id > 0 and V.item_name(r.id, r.name) or r.name, x + 52 * k, ry + 8 * k, 23 * k, w - 300 * k, on and L.GOLD or r.id > 0 and L.WHITE or L.SOFT)
        local sure = r.give and S.is_sure('give ' .. r.id)
        L.text(dl, sure and 'Give it for good?' or r.give and 'in your inventory' or on and r.id > 0 and 'wearing' or '', x + w - 82 * k, ry + 10 * k, 19 * k, sure and L.YELLOW or r.give and L.SOFT or L.GOLD, 1)
        if r.level then L.text(dl, 'Lv ' .. r.level, x + w - 10 * k, ry + 10 * k, 19 * k, GREY, 1) end
        g.hit(x, ry, w, rh - 3 * k, function () if p.row == i then V.choose(m) else p.row = i end end)
    end
    if p.top > 1 then L.image(dl, 'glass/scroll_up', x + w / 2 - 12 * k, top - 15 * k, 24 * k, 14 * k) end
    if p.top + V.PICKS - 1 < #rows then L.image(dl, 'glass/scroll_down', x + w / 2 - 12 * k, top + V.PICKS * rh, 24 * k, 14 * k) end
    -- what the chosen piece does
    local d = rows[p.row].id > 0 and L.itemdata(rows[p.row].id)
    local y = top + V.PICKS * rh + 18 * k
    if d and d.description then for _, l in ipairs(lines_of(d.description, w, 20 * k)) do if y + 24 * k < g.bottom then L.text(dl, l, x, y, 20 * k, L.SOFT); y = y + 25 * k end end end
end
local function spells(g, m, s, q)
    local dl, k, x, w = g.dl, g.k, g.x, g.w
    if not s.live then
        L.text(dl, m.name .. ' is away.', x + w / 2, g.y + 96 * k, 26 * k, L.SOFT, 0.5); L.text(dl, 'Call them to see what they can cast and use.', x + w / 2, g.y + 130 * k, 22 * k, GREY, 0.5)
        return
    end
    local out = {}                               -- rows of two: a heading has its row to itself
    local function part(title, t, tail)
        if #t == 0 then return end
        out[#out + 1] = { title = ('%s  (%d)'):format(title, #t) }
        for i = 1, #t, 2 do out[#out + 1] = { { t[i][1], tail(t[i][2]) }, t[i + 1] and { t[i + 1][1], tail(t[i + 1][2]) } } end
    end
    part('Spells', s.spells, function (v) return v > 0 and v .. ' MP' or '' end)
    part('Abilities', s.abilities, function (v) return v > 0 and 'Lv ' .. v or '' end)
    part('Still needs the scroll', s.locked, function (v) return 'Lv ' .. v end)
    if #out == 0 then L.text(dl, 'Nothing to show for this job yet.', x + w / 2, g.y + 110 * k, 24 * k, GREY, 0.5); return end
    local rh = 34 * k
    local fits = math.floor((g.bottom - g.y - 10 * k) / rh)
    q.scroll = math.max(0, math.min(q.scroll or 0, #out - fits))
    for i = q.scroll + 1, math.min(#out, q.scroll + fits) do
        local r, ry = out[i], g.y + (i - q.scroll - 1) * rh
        if r.title then L.text(dl, r.title, x, ry + 4 * k, 23 * k, L.GOLD, 0, true)
        else for c = 1, 2 do if r[c] then
            local cx, cw = x + (c - 1) * (w / 2 + 8 * k), w / 2 - 8 * k
            g.fit(dl, r[c][1], cx + 8 * k, ry + 5 * k, 21 * k, cw - 90 * k, L.WHITE); L.text(dl, r[c][2], cx + cw - 6 * k, ry + 6 * k, 19 * k, GREY, 1)
        end end end
    end
    if q.scroll > 0 then L.image(dl, 'glass/scroll_up', x + w - 26 * k, g.y - 14 * k, 24 * k, 14 * k) end
    if q.scroll + fits < #out then L.image(dl, 'glass/scroll_down', x + w - 26 * k, g.bottom - 8 * k, 24 * k, 14 * k) end
end
function V.draw(g, m, q)
    if q.view == 5 then return R.draw(g, m, q) end
    if q.pick then return picker(g, m, q) end
    local s = V.sheets[m.slot]
    if not s then L.text(g.dl, 'Asking the server...', g.x + g.w / 2, g.y + 110 * g.k, 26 * g.k, L.SOFT, 0.5); return end
    if q.view == 2 then stats(g, m, s) elseif q.view == 3 then gear(g, m, s, q) else spells(g, m, s, q) end
end
function V.wheel(m, q, step)
    if q.view == 5 then return R.wheel(m, q, step) end
    if q.pick then local n = #(V.rows(m, q.pick.eq) or {}); q.pick.row = math.max(1, math.min(math.max(1, n), q.pick.row + step))
    elseif q.view == 4 then q.scroll = math.max(0, (q.scroll or 0) + step * 2) end
end
return V
