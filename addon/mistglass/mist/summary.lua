-- The run's summary: after a Boss Rush or a dungeon, one window with how long it took, who fell, who did how much of the damage
-- and what it paid. rush.lua hands over the mods' own chat lines, meter.lua every blow, loot.lua what you got.
local L, M, O = require('mist.lib'), require('mist.meter'), require('mist.loot')
local S = { run = nil, last = nil, open = nil, said = nil }
S.WAIT = 3                                         -- seconds after the end: the last coins and items still come in
S.PEOPLE, S.ITEMS = 6, 6
local function commas(n) return (tostring(math.floor(n or 0)):reverse():gsub('(%d%d%d)', '%1,'):reverse():gsub('^,', '')) end
local function begin(mod, place, tier)
    S.run = { mod = mod, place = place, tier = tier, at = os.clock(), by = {}, total = 0, falls = {}, fell = 0, wipes = 0, items = {}, gil = 0, bosses = 0, up = {} }
    S.open = nil
    return S.run
end
local function finish(how, good, time)
    local r = S.run
    if not r or r.ended then return end
    r.ended, r.how, r.good, r.time = os.clock(), how, good, time or r.time
    if not r.time then local t = r.ended - (r.first or r.at); r.time = ('%d:%02d'):format(math.floor(t / 60), math.floor(t % 60)) end
end
-- one line of a mod's, cleaned
function S.line(mod, s)
    local r = S.run
    if r and (r.ended or r.mod ~= mod) then r = nil end
    if mod == 'Dungeon' then
        local place, tier = s:match('^Welcome to (.-) %((%a+)%)')
        if place then begin(mod, place, tier); return end
        local n, of = s:match('^%((%d+) of (%d+)%)')
        if n then
            if not r then if S.run and S.run.ended and os.clock() - S.run.ended < 5 then return end r = begin(mod, 'Dungeon') end
            r.first = r.first or os.clock(); r.step, r.of, r.here = tonumber(n), tonumber(of), S.zone; return
        end
        if not r then return end
        local paid = s:match('^You get (%d+) dungeon coins?%.')
        if paid then r.coins = (r.coins or 0) + tonumber(paid); return end
        if s:find('^Boss ahead: ') then r.bosses = r.bosses + 1; return end
        if s:find('^Your squad has fallen') then r.wipes = r.wipes + 1; return end
        if s:find('^A RARE FIND!') then r.rare = true; return end
        local where, took = s:match('^(.+) is cleared in (%d+:%d+)!')
        if where then r.place = where; return finish('Cleared', true, took) end
        if s:find('^Time is up') then finish('Time ran out') end
        return
    end
    if s:find('^Off to the island') then begin(mod, 'Boss Rush', s:match(' on (%a+)%.')).drill = s:find('to practice', 1, true) and true or nil; return end
    local n, of = s:match('^Boss (%d+) of (%d+): ')
    if n then
        if not r then r = begin(mod, 'Boss Rush') end
        r.first = r.first or os.clock(); r.step, r.of, r.here = tonumber(n), tonumber(of), S.zone; return
    end
    if not r then return end
    local kind, paid = O.mark('[Boss Rush] ' .. s)
    if kind == 'relic' then r.marks = (r.marks or 0) + paid end
    local grade, took = s:match('^Grade (%u%+?)! All fights in (%d+:%d+)')
    if grade then r.grade, r.time = grade, took end
    if s:find(' falls! ', 1, true) and not s:find('fights on alone', 1, true) then r.bosses = r.bosses + 1 end
    if s:find('^All five are down') then finish('All five are down', true)
    elseif s:find(' falls! That was practice', 1, true) then finish('Practice won', true)
    elseif s:find('^Your squad has fallen') then r.wipes = r.wipes + 1; finish('Your squad has fallen')
    elseif s:find('^Time is up') then finish('Time ran out')
    elseif s:find(' won this time%.') then finish('Lost')
    elseif s:find('The run is over; your marks', 1, true) then finish('Stopped') end
end
function S.hurt(who, n)                            -- the meter's own counting, over the whole run
    local r = S.run
    if not r or r.ended and os.clock() - r.ended > 0.5 then return end
    r.by[who.id] = r.by[who.id] or { id = who.id, dmg = 0 }
    local p = r.by[who.id]
    p.name, p.dmg, r.total = who.name or p.name or '?', p.dmg + n, r.total + n
end
M.on_hurt = S.hurt
function S.got(g)
    local r = S.run
    if not r or g.who or g.key or r.ended and os.clock() - r.ended > S.WAIT then return end
    if g.gil then r.gil = r.gil + g.n else O.tally(r.items, g) end
end
function S.tick(st, o)
    S.zone = st.zone
    local r, now = S.run, os.clock()
    if not r then return end
    if not r.ended then
        for _, m in pairs(st.party and st.party.members or {}) do      -- (up, then not: a fall. Somebody in another area has no HP to see)
            if type(m) == 'table' and m.active and m.id and m.zone == st.party.members[1].zone then
                if (m.hp or 0) > 0 then r.up[m.id] = true
                elseif r.up[m.id] and (m.hpp or 0) == 0 then r.up[m.id] = nil; r.fell = r.fell + 1; r.falls[m.name] = (r.falls[m.name] or 0) + 1 end
            end
        end
        if r.here and st.zone and st.zone ~= 0 and st.zone ~= r.here then r.away = r.away or now; if now - r.away > 4 then finish('Left early') end else r.away = nil end
        return
    end
    if not r.told and now - r.ended >= S.WAIT then
        r.told = true
        if r.total > 0 or r.good then S.last = r; if o.on then S.show() end end
    end
    if S.open and o.stay > 0 and now - S.open > o.stay then S.close() end
end
function S.show() if not S.last then return false end S.open, S.said = os.clock(), nil; return true end
function S.close() S.open = nil end
function S.people(r)
    local t = {}
    for _, p in pairs(r.by) do t[#t + 1] = p end
    table.sort(t, function (a, b) if a.dmg ~= b.dmg then return a.dmg > b.dmg end return a.id < b.id end)
    return t
end
local function fallen(r)
    local t = {}
    for n, c in pairs(r.falls) do t[#t + 1] = { n, c } end
    table.sort(t, function (a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
    for i, e in ipairs(t) do t[i] = e[2] > 1 and ('%s x%d'):format(e[1], e[2]) or e[1] end
    return t
end
local function title(r) return r.tier and ('%s (%s)'):format(r.place, r.tier) or r.place end
local function pays(r)                             -- what it paid, besides items
    local t = {}
    if r.coins then t[#t + 1] = { ('%d dungeon coin%s'):format(r.coins, r.coins == 1 and '' or 's'), 1453 } end
    if r.marks then t[#t + 1] = { ('%d Relic Mark%s'):format(r.marks, r.marks == 1 and '' or 's'), 1453 } end
    if r.gil > 0 then t[#t + 1] = { commas(r.gil) .. ' gil', 'gil' } end
    return t
end
local function progress(r) return r.mod == 'Dungeon' and r.step and ('%d of %d'):format(r.good and r.of or r.step - 1, r.of) or r.of and ('%d of %d'):format(math.min(r.bosses, r.of), r.of) or tostring(r.bosses) end
function S.text(r)                                 -- the same as words, for Discord
    O.settle(r.items)
    local t = { ('**%s**: %s'):format(title(r), r.good and r.mod == 'Dungeon' and 'cleared in ' .. r.time or r.how .. ', ' .. r.time) .. (r.grade and ', grade ' .. r.grade or '') }
    local d, list = {}, S.people(r)
    for i, p in ipairs(list) do if i <= 12 then d[i] = ('%s %d%%'):format(p.name, p.dmg / r.total * 100 + 0.5) end end
    if #d > 0 then t[#t + 1] = 'Damage: ' .. table.concat(d, ', ') .. ' (' .. commas(r.total) .. ' in all)' end
    local f = fallen(r)
    t[#t + 1] = 'Fell: ' .. (#f > 0 and table.concat(f, ', ') or 'nobody')
    local g = {}
    for _, p in ipairs(pays(r)) do g[#g + 1] = p[1] end
    for i, e in ipairs(r.items) do if i <= 15 then g[#g + 1] = e.name .. (e.n > 1 and ' x' .. e.n or '') end end
    if #g > 0 then t[#t + 1] = 'Got: ' .. table.concat(g, ', ') end
    return table.concat(t, '\n')
end
function S.copy()
    local r = S.last
    if not r then return false end
    local ok, done = pcall(vana.system.set_clipboard, S.text(r))
    S.said = ok and done and 'Copied. Paste it in Discord.' or 'The clipboard couldn\'t be used.'
    return ok and done
end

-- the window ------------------------------------------------------------------------------------------------------------------
function S.draw(dl, sw, sh, scale)
    local r = S.open and S.last
    if not r then return end
    O.settle(r.items)
    local k = sh / 1080 * math.max(0.8, math.min(1.3, scale or 1))
    local people, falls, paid = S.people(r), fallen(r), pays(r)
    local n = math.min(#people, S.PEOPLE)
    local things = {}
    for _, p in ipairs(paid) do things[#things + 1] = { p[1], p[2], gold = true } end
    for i = 1, math.min(#r.items, S.ITEMS) do local e = r.items[i]; things[#things + 1] = { e.name .. (e.n > 1 and '  x' .. e.n or ''), e.id or false } end
    if #r.items > S.ITEMS then things[#things + 1] = { ('and %d more'):format(#r.items - S.ITEMS), false, soft = true } end
    if r.rare then table.insert(things, 1, { 'A rare find!', false, gold = true }) end
    local lines = math.max(1, math.ceil(#things / 2))
    local w = 820 * k
    local h = (196 + math.max(1, n) * 40 + 44 + lines * 38 + 92) * k
    local x, y = (sw - w) / 2, math.max(60 * k, (sh - h) / 2 - 40 * k)
    L.shadow(dl, x, y, w, h, k); L.frame(dl, 'glass/frame', x, y, w, h, 0.155, 0.16, 46 * k, 0.078, 0.97)
    local head = title(r)
    local pw = math.max(420 * k, L.width(head, 30 * k) + 150 * k)
    L.three(dl, 'glass/plaque', x + (w - pw) / 2, y - 40 * k, pw, 64 * k, 0.23, 0.85)
    L.text(dl, head, x + w / 2, y - 25 * k, 30 * k, L.WHITE, 0.5, true)
    L.text(dl, r.how .. (r.good and '!' or ''), x + w / 2, y + 34 * k, 30 * k, r.good and L.GOLD or L.SOFT, 0.5, true)
    -- three numbers (four with a grade)
    local big = { { 'Time', r.time }, { r.mod == 'Dungeon' and 'Fights won' or 'Bosses down', progress(r) }, { 'Falls', tostring(r.fell), r.fell == 0 and { 0.55, 1, 0.62 } or nil } }
    if r.grade then table.insert(big, 1, { 'Grade', r.grade, L.GOLD }) end
    local cw = (w - 80 * k) / #big
    for i, b in ipairs(big) do
        local cx = x + 40 * k + (i - 0.5) * cw
        L.text(dl, b[1], cx, y + 76 * k, 20 * k, L.SOFT, 0.5)
        L.text(dl, b[2], cx, y + 96 * k, 36 * k, b[3] or L.WHITE, 0.5, true)
    end
    local ly = y + 152 * k
    local fw = w - 100 * k
    if #falls > 0 then L.text(dl, L.cut('Fell: ' .. table.concat(falls, ', '), 20 * k, fw), x + w / 2, y + 138 * k, 20 * k, L.SOFT, 0.5) end
    L.text(dl, 'Damage', x + 50 * k, ly + 12 * k, 24 * k, L.GOLD, 0, true)
    L.text(dl, commas(r.total), x + w - 50 * k, ly + 13 * k, 22 * k, L.SOFT, 1)
    ly = ly + 44 * k
    if n == 0 then L.text(dl, 'No damage was seen.', x + 50 * k, ly + 6 * k, 22 * k, L.SOFT) end
    for i = 1, n do
        local p, ry, share = people[i], ly + (i - 1) * 40 * k, people[i].dmg / math.max(1, r.total)
        dl:AddRectFilled({ x + 50 * k, ry }, { x + w - 50 * k, ry + 35 * k }, L.rgba(0.01, 0.05, 0.12, 0.72), 0)
        local mine = S.me and p.id == S.me
        local c = mine and { 1, 0.80, 0.38 } or { 0.36, 0.74, 0.92 }
        L.part(dl, 'glass/gauge_fill', x + 50 * k, ry, fw, 35 * k, p.dmg / math.max(1, people[1].dmg), 0.62, c[1], c[2], c[3])
        L.text(dl, L.cut(p.name, 25 * k, fw - 260 * k), x + 62 * k, ry + 4 * k, 25 * k, L.WHITE)
        L.text(dl, ('%d%%'):format(share * 100 + 0.5), x + w - 62 * k, ry + 4 * k, 25 * k, L.WHITE, 1, true)
        L.text(dl, commas(p.dmg), x + w - 140 * k, ry + 6 * k, 22 * k, L.SOFT, 1)
    end
    ly = ly + math.max(1, n) * 40 * k
    L.text(dl, 'What you got', x + 50 * k, ly + 8 * k, 24 * k, L.GOLD, 0, true)
    ly = ly + 44 * k
    if #things == 0 then L.text(dl, 'Nothing this time.', x + 50 * k, ly + 4 * k, 22 * k, L.SOFT) end
    for i, t in ipairs(things) do
        local cx, ry, tw = x + 50 * k + (i - 1) % 2 * (fw / 2), ly + math.floor((i - 1) / 2) * 38 * k, fw / 2 - 50 * k
        if t[2] == 'gil' then L.image(dl, 'ui/gil', cx + 3 * k, ry + 4 * k, 27 * k, 27 * k)
        elseif not (t[2] and L.item(dl, t[2], cx, ry + 1 * k, 32 * k)) and not t.soft then L.image(dl, t.gold and 'menu/quests' or 'menu/items', cx, ry + 1 * k, 32 * k, 32 * k, 0.8) end
        L.text(dl, L.cut(t[1], 23 * k, tw), cx + 42 * k, ry + 4 * k, 23 * k, t.gold and L.GOLD or t.soft and L.SOFT or L.WHITE)
    end
    local by, bh = y + h - 70 * k, 42 * k
    local hover, click, _, mx, my = L.mouse('summary', x + 40 * k, by, w - 80 * k, bh)
    local bw = 270 * k
    for i, b in ipairs({ { S.said and L.cut(S.said, 24 * k, bw - 20 * k) or 'Copy for Discord', S.copy }, { 'Close', S.close } }) do
        local bx = x + w / 2 + (i == 1 and -bw - 10 * k or 10 * k)
        local on = hover and mx >= bx and mx < bx + bw
        if on or i == 1 and not hover then L.three(dl, 'glass/select', bx, by, bw, bh, 0.11, 1.38) end
        L.text(dl, b[1], bx + bw / 2, by + 8 * k, 24 * k, on and L.GOLD or L.WHITE, 0.5)
        if on and click then b[2]() end
    end
end
return S
