-- What you get, shown for a moment near the middle of the screen: items, gil and key items, with their pictures.
-- The game says each in a chat line; the same thing again while it's still up adds to its number.
local L = require('mist.lib')
local P = require('mist.panes')
local O = { rows = {}, ears = {} }
O.ROW = 46
local SAMPLE = { { id = 4099, name = 'Earth Crystal', n = 3 }, { gil = true, n = 1250 }, { id = 13566, name = 'Defending Ring', n = 1 } }
local function clean(s)
    s = s:gsub('\239[\31-\40]', ''):gsub('[\30\31].', ''):gsub('\127.', ''):gsub('[%c]', '')
    local ok, u = pcall(vana.encoding.from_shift_jis, s)
    return ((ok and type(u) == 'string') and u or s):gsub('^%s*%[%d+:%d+:?%d*%]', ''):gsub('^%s+', ''):gsub('%s+$', '')
end
local function plain(s) return (s:gsub('(%W)', '%%%1')) end
local function title(s) return (s:gsub('^%l', string.upper):gsub(' (%l)', function (c) return ' ' .. c:upper() end):gsub(' Of ', ' of '):gsub(' The ', ' the ')) end
-- what a line says you got: { gil = true, n = }, { key = true, name = } or { name =, n = }; who = whose it is, when not yours
function O.read(s, me)
    s = clean(s)
    local who, what = s:match('^Obtained:? (.+)$'), nil
    if who then what, who = who, nil
    else
        who, what = s:match('^(%S+) obtains? (.+)$')
        if not who then return nil end
        if who == 'You' or who == me then who = nil end
    end
    what = what:gsub('[%.!]+$', '')
    local key = what:match('^the key item:? (.+)$') or what:match('^key item:? (.+)$')
    if key then return { key = true, name = title(key), n = 1, who = who } end
    local sum = what:match('^([%d,]+) gil$')
    if sum then return { gil = true, n = tonumber((sum:gsub(',', ''))), who = who } end
    what = what:gsub(' from .+$', '')
    local n, rest = what:match('^(%d+) (.+)$')
    if not n then rest = what:gsub('^[Aa]n? ', ''):gsub('^[Tt]he ', '') end
    if not rest or rest == '' then return nil end
    return { name = rest, n = tonumber(n) or 1, who = who }
end
-- marks a server's own rewards pay (Boss Rush: Relic Marks; Battle Marks): kind, how many, how many you have now
local MARKS = {
    { 'relic', '^%[Boss Rush%] .- falls! %+(%d+) Relic Marks? %(you have (%d+)%)' }, { 'relic', '^%[Boss Rush%] Grade .- pays (%d+) more: you have (%d+)' },
    { 'relic', '^%[Boss Rush%] .-: (%d+) more marks, you have (%d+)' },
    { 'battle', '^You earned (%d+) Battle Marks %(total: (%d+)%)' }, { 'battle', '^First win of the day! You earned (%d+) Battle Marks %(total: (%d+)%)' },
    { 'battle', '^(%d+) Battle Marks from your last %d+ kills %(total: (%d+)%)' }, { 'battle', '^[^:]*[^:%s]: (%d+) Battle Marks %(total: (%d+)%)' },      -- (somebody talking has a space before the colon)
    { 'battle', '^%[Prestige%] You earned (%d+) Battle Marks %((%d+) now%)' },
}
local MARK = { relic = { 'Relic Mark', 1453 }, battle = { 'Battle Mark', 1127 } }          -- (their pictures: a Dynamis coin, a seal)
function O.mark(s)
    if type(s) ~= 'string' or #s > 512 or not s:find('[Mm]ark') and not s:find(' pays ', 1, true) then return end
    s = clean(s)
    for _, m in ipairs(MARKS) do
        local n, all = s:match(m[2])
        if n then return m[1], tonumber(n), tonumber(all), s end
    end
end
local function marked(kind, n, all, s)
    local now = os.clock()
    if O.told == s and now - (O.told_at or 0) < 1 then return end              -- (the same line twice)
    O.told, O.told_at = s, now
    for _, r in ipairs(O.rows) do
        if r.mark == kind and not r.leaving then r.n, r.total, r.at, r.hit = r.n + n, all, now, now; return end
    end
    O.rows[#O.rows + 1] = { mark = kind, n = n, total = all, at = now, born = now, hit = now }
    while #O.rows > 20 do table.remove(O.rows, 1) end
end
function O.text_in(e, me, o)
    if e.blocked then return end
    local kind, n, all, line = O.mark(e.message)
    if kind then if o.on and o.marks and n > 0 then marked(kind, n, all, line) end return end
    if e.blocked or type(e.message) ~= 'string' or #e.message > 512 or not e.message:find('btain') then return end
    local mode = (e.mode or 0) % 256
    if mode >= 1 and mode <= 15 then return end                     -- (somebody talking)
    local g = O.read(e.message, me)
    if not g then return end
    local now = os.clock()
    if O.heard and O.heard.s == clean(e.message) and O.heard.mode ~= mode and now - O.heard.at < 1 then return end      -- (the game's own copy for its log)
    O.heard = { s = clean(e.message), mode = mode, at = now }
    for _, fn in ipairs(O.ears) do pcall(fn, g) end
    if not o.on then return end
    if g.who and not o.others or g.gil and not o.gil or not g.gil and not o.items then return end
    if not g.gil and not g.key then O.want = true end
    for _, r in ipairs(O.rows) do
        if not r.leaving and r.gil == g.gil and r.key == g.key and r.name == g.name and r.who == g.who then r.n = r.n + g.n; r.at, r.hit = now, now; return end
    end
    g.at, g.born, g.hit = now, now, now
    O.rows[#O.rows + 1] = g
    while #O.rows > 20 do table.remove(O.rows, 1) end
end
local function find(r)                                             -- its number, once its name is known
    if r.id or r.gil or r.key or r.mark then return end
    if r.tried and os.clock() - r.tried < 0.25 then return end
    r.tried = os.clock()
    r.id = P.number(r.name)
    local i = r.id and L.itemdata(r.id)
    if i then
        r.shown = i.name
        for _, f in ipairs(i.flag_names or {}) do if f == 'rare' then r.rare = true end end
    end
end
-- things you got, added up: { name, n, id }. Its number comes once its name is known, and with it "beehive chips" is the same as "beehive chip"
function O.tally(list, g)
    for i, e in ipairs(list) do if e.key == g.name:lower() then e.n = e.n + g.n; table.insert(list, 1, table.remove(list, i)); return end end
    table.insert(list, 1, { name = title(g.name), key = g.name:lower(), n = g.n })
end
function O.settle(list)
    local now = os.clock()
    for i = #list, 1, -1 do
        local e = list[i]
        if not e.id and (not e.tried or now - e.tried > 1) and (e.tries or 0) < 60 then
            e.tried, e.tries = now, (e.tries or 0) + 1
            local id = P.number(e.key)
            if id then
                local data = L.itemdata(id)
                e.id, e.name = id, data and data.name or e.name
                for j, other in ipairs(list) do if j ~= i and other.id == id then other.n = other.n + e.n; table.remove(list, i); break end end
            end
        end
    end
end
local function commas(n) return (tostring(math.floor(n)):reverse():gsub('(%d%d%d)', '%1,'):reverse():gsub('^,', '')) end
function O.draw(dl, x, y, k, st, o, w, h, editing)
    local now, stay = os.clock(), o.stay
    for i = #O.rows, 1, -1 do if now - O.rows[i].at > stay + 0.5 then table.remove(O.rows, i) end end
    local list = O.rows
    if #list == 0 then
        if not editing then P.names_wanted = false; return end
        list = SAMPLE
    end
    local rh, base = O.ROW * k, L.a
    local most = math.max(1, math.min(#list, o.rows))
    local waiting = false
    for n = 0, most - 1 do                                         -- the newest at the bottom (or the top)
        local r = list[#list - n]
        find(r)
        waiting = waiting or not (r.id or r.gil or r.key or r.mark) and (r.who ~= nil or now - (r.born or now) > 2)      -- (yours is in your bag in a moment: no need to go through every item there is)
        local age, left = now - (r.born or 0), r.at and stay + 0.5 - (now - r.at) or 9
        local a = math.min(1, age / 0.15, math.max(0, left / 0.5))
        r.leaving = left < 0.5
        local ry = o.grow_up and y + h - (n + 1) * rh or y + n * rh
        local text = r.gil and commas(r.n) .. ' gil' or r.mark and ('+%s %s%s'):format(commas(r.n), MARK[r.mark][1], r.n == 1 and '' or 's') or r.shown or title(r.name)
        if r.who then text = r.who .. ': ' .. text end
        local many = r.mark and 'you have ' .. commas(r.total) or not r.gil and r.n > 1 and 'x' .. r.n or nil
        local size, inner = 27 * k, w - 74 * k - (many and L.width(many, 25 * k, true) + 14 * k or 0)
        size = L.fit(text, size, inner, true)
        local wide = L.width(text, size, true)
        local bw = wide + (many and L.width(many, 25 * k, true) + 14 * k or 0) + 74 * k
        local bx = x + (w - bw) / 2 + (1 - math.min(1, age / 0.15)) * 20 * k
        L.a = base * a
        L.image(dl, 'glass/row_dark', bx - 26 * k, ry + 1 * k, bw + 52 * k, rh - 3 * k, 0.95)
        local fresh = r.hit and math.max(0, 1 - (now - r.hit) / 0.5) or 0
        if fresh > 0 then L.image(dl, 'glass/row_pick', bx - 26 * k, ry + 1 * k, bw + 52 * k, rh - 3 * k, 0.7 * fresh) end
        local z = 36 * k
        if r.gil then L.image(dl, 'ui/gil', bx + 14 * k, ry + (rh - 28 * k) / 2, 28 * k, 28 * k)
        elseif r.mark then if not L.item(dl, MARK[r.mark][2], bx + 10 * k, ry + (rh - z) / 2, z) then L.image(dl, 'menu/quests', bx + 10 * k, ry + (rh - z) / 2, z, z) end
        elseif r.key then L.image(dl, 'menu/keyitems', bx + 10 * k, ry + (rh - z) / 2, z, z)
        elseif not (r.id and L.item(dl, r.id, bx + 10 * k, ry + (rh - z) / 2, z)) then L.image(dl, 'menu/items', bx + 10 * k, ry + (rh - z) / 2, z, z, 0.7) end
        L.text(dl, text, bx + 56 * k, ry + rh / 2 - size * 0.6, size, (r.key or r.rare) and L.GOLD or L.WHITE, 0, true)
        if many then L.text(dl, many, bx + 56 * k + wide + 12 * k, ry + rh / 2 - 15 * k, 25 * k, L.GOLD, 0, true) end
        L.a = base
    end
    P.names_wanted = waiting
end
return O
