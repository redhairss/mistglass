-- Prestige: a page of where every job stands, and stars by your name. Only on a server with the Prestige add-on: it
-- answers "!prestige mg" with "[MG:P]" lines, read here and kept out of the chat log. Mistglass only asks once it has
-- seen such a line (after /mist prestige, or the server's own), so a server without it never hears from us.
local L, K = require('mist.lib'), require('mist.keys')
local P = { data = nil, jobs = {}, groups = {}, open = nil, asked_zone = nil, asked_at = -99, flash = nil }
P.JOBS = { 'WAR', 'MNK', 'WHM', 'BLM', 'RDM', 'THF', 'PLD', 'DRK', 'BST', 'BRD', 'RNG', 'SAM', 'NIN', 'DRG', 'SMN', 'BLU', 'COR', 'PUP', 'DNC', 'SCH', 'GEO', 'RUN' }
P.NAMES = { 'Warrior', 'Monk', 'White Mage', 'Black Mage', 'Red Mage', 'Thief', 'Paladin', 'Dark Knight', 'Beastmaster', 'Bard',
    'Ranger', 'Samurai', 'Ninja', 'Dragoon', 'Summoner', 'Blue Mage', 'Corsair', 'Puppetmaster', 'Dancer', 'Scholar', 'Geomancer', 'Rune Fencer' }
-- the Altonis mod's own job (23 is empty: the server sends -1 for it)
P.JOBS[24], P.NAMES[24] = 'TIM', 'Time Mage'
local LAST = 24
local INDEX = {}
for i = 1, LAST do if P.JOBS[i] then INDEX[P.JOBS[i]] = i end end
-- the jobs this server has: the 18, and those after them it sends a level for (-1: switched off; Prestige before 0.5.0 sends 18)
function P.shown(d)
    d = d or P.data
    local t = {}
    for i = 1, LAST do if P.JOBS[i] and (i <= 18 or d and d.levels[i] and d.levels[i] >= 0) then t[#t + 1] = i end end
    return t
end
local function half(list) return math.ceil(#list / 2) end

local function nums(s) local t = {}; for v in (s or ''):gmatch('[^,]+') do t[#t + 1] = tonumber(v) or 0 end return t end
local function job(name) local j = P.jobs[name]; if not j then j = { bonuses = {} }; P.jobs[name] = j end return j end

-- the counts the page and the stars are made of
function P.summary(d)
    d = d or P.data
    if not d then return nil end
    local jobs, ranks, ready = 0, 0, 0
    for i = 1, LAST do
        local r, lv = d.ranks[i] or 0, d.levels[i] or 0
        if r > 0 then jobs = jobs + 1 end
        if r > 0 or lv >= d.at then ready = ready + 1 end
        ranks = ranks + r
    end
    local stars, next_star = 0, nil
    for i, need in ipairs(d.stars) do if jobs >= need then stars = i elseif not next_star then next_star = need end end
    return { jobs = jobs, ranks = ranks, ready = ready, stars = stars, next_star = next_star, max_stars = #d.stars }
end

-- one line from the server; true: it was ours (and is kept from the log)
function P.read(line)
    local body = line:match('%[MG:P%](.*)$')
    if not body then return false end
    P.seen = true
    if P.on_seen then P.on_seen() end
    local f = {}
    for part in (body .. '|'):gmatch('(.-)|') do f[#f + 1] = part end
    if f[1] == 'R' then
        P.data = { ranks = nums(f[3]), levels = nums(f[4]), need = nums(f[5]), at = tonumber(f[6]) or 75, stars = nums(f[7]),
            main = tonumber(f[8]) or 0, marks = tonumber(f[9]) or 0, rates = nums(f[10]), server = tonumber(f[11]), when = os.clock() }
    elseif f[1] == 'J' and INDEX[f[2]] then
        if P.fresh then P.jobs, P.fresh = {}, nil end
        local values = nums(f[4])
        table.insert(job(f[2]).bonuses, { fmt = f[3] or '', values = values })
    elseif f[1] == 'C' and INDEX[f[2]] then
        if P.fresh then P.jobs, P.fresh = {}, nil end
        job(f[2]).cap = f[3]
    elseif f[1] == 'G' and tonumber(f[2]) and tonumber(f[3]) then
        -- a job group (Prestige 0.9.0): its step, what it has, what the next step needs (0: all done), and what both give
        local at, of, names = tonumber(f[2]), tonumber(f[3]), {}
        for name in (f[13] or ''):gmatch('[^,]+') do names[name] = true end
        P.groups[at] = { name = f[4], step = tonumber(f[5]) or 0, steps = tonumber(f[6]) or 0, ranks = tonumber(f[7]) or 0, jobs = tonumber(f[8]) or 0,
            need = tonumber(f[9]) or 0, need_jobs = tonumber(f[10]) or 0, now = f[11] or '', next = f[12] or '', has = names }
        for i = #P.groups, of + 1, -1 do P.groups[i] = nil end
    elseif f[1] == 'GROUP' and f[2] then
        P.waiting = P.waiting or {}
        P.waiting[#P.waiting + 1] = { group = f[2], step = tonumber(f[3]) or 0, steps = tonumber(f[4]) or 0 }
    elseif f[1] == 'OPEN' then P.show()
    elseif f[1] == 'NEW' and INDEX[f[2]] then
        P.flash = { job = f[2], rank = tonumber(f[3]) or 0, stars = tonumber(f[4]) or 0, at = os.clock() }
    elseif f[1] == 'H' and INDEX[f[2]] then
        -- a prestiged job's record (Prestige 0.3.0): when each rank came, each run's time, the best, this run so far
        local run = tonumber(f[6]) or -1
        job(f[2]).hist = { on = nums(f[3]), took = nums(f[4]), best = tonumber(f[5]) or 0, run = run >= 0 and run or nil, when = os.clock() }
    elseif f[1] == 'DONE' and INDEX[f[2]] then
        local took = tonumber(f[4]) or -1
        P.flash = { job = f[2], rank = tonumber(f[3]) or 0, done = true, took = took >= 0 and took or nil,
            best = took >= 0 and took == tonumber(f[5]), at = os.clock() }
    end
    return true
end
function P.text_in(e)
    if e.blocked or not e.message or not e.message:find('[MG:P]', 1, true) then return false end
    local ours = false
    for line in (e.message .. '\n'):gmatch('(.-)[\r\n\7]') do ours = P.read(line) or ours end
    if ours then e.blocked = true end
    return ours
end

-- asking the server: at most once a second, the bonus list only when it isn't known yet
function P.ask(full)
    if os.clock() - P.asked_at < 1 then return end
    P.asked_at = os.clock()
    if full or not next(P.jobs) then P.fresh = true; full = true end
    pcall(vana.chat.run, '/say !prestige ' .. (full and 'mgfull' or 'mg'), nil, true)
end
-- each area you come into (a level or a rank may have changed meanwhile), once the server is known to answer
function P.tick(st, known)
    if not known or not st.on then return end
    if P.asked_zone ~= st.zone and os.clock() - (P.zoned or 0) > 4 then P.asked_zone = st.zone; P.ask(false) end
    if st.zone ~= P.last_zone then P.last_zone, P.zoned = st.zone, os.clock() end
end

-- a five-pointed star
function P.star(dl, cx, cy, r, fill, edge)
    local pts = {}
    for i = 0, 9 do
        local a = -math.pi / 2 + i * math.pi / 5
        local rr = i % 2 == 0 and r or r * 0.45
        pts[i] = { cx + math.cos(a) * rr, cy + math.sin(a) * rr }
    end
    if edge then
        local o = math.max(1, r * 0.16)
        for i = 0, 4 do
            local a, b, c = pts[(2 * i + 9) % 10], pts[2 * i], pts[2 * i + 1]
            dl:AddTriangleFilled({ cx, cy }, { a[1] + (a[1] - cx) / r * o, a[2] + (a[2] - cy) / r * o }, { b[1] + (b[1] - cx) / r * o, b[2] + (b[2] - cy) / r * o }, edge)
            dl:AddTriangleFilled({ cx, cy }, { b[1] + (b[1] - cx) / r * o, b[2] + (b[2] - cy) / r * o }, { c[1] + (c[1] - cx) / r * o, c[2] + (c[2] - cy) / r * o }, edge)
        end
    end
    for i = 0, 4 do
        local a, b, c = pts[(2 * i + 9) % 10], pts[2 * i], pts[2 * i + 1]
        dl:AddTriangleFilled({ cx, cy }, a, b, fill)
        dl:AddTriangleFilled({ cx, cy }, b, c, fill)
    end
end
local function gold(a) return L.rgba(1.0, 0.82, 0.34, a or 1) end
local function dim(a) return L.rgba(0.36, 0.42, 0.52, a or 0.7) end
local function navy(a) return L.rgba(0.03, 0.08, 0.20, a or 0.9) end

-- the stars by your own name, where the game draws it
function P.draw_name(dl, st, o)
    local s = P.summary()
    if not s or s.stars == 0 or not o.stars then return end
    local first = st.party and st.party.members[1]
    local e = first and first.target_index and first.target_index ~= 0 and vana.game.entity(first.target_index)
    if not e or not e.name_x or not e.name_top or not e.name_bottom then return end
    local h = e.name_bottom - e.name_top
    if h < 4 then return end
    -- a centred row under the name (nudge moves it down or up, in sixteenths of the name's height)
    local r, gap = h * 0.38, h * 0.38 * 2.05
    local x = e.name_x - (s.stars - 1) * gap / 2
    local y = e.name_bottom + r * 1.15 + (o.nudge or 0) * h / 16
    for i = 1, s.stars do P.star(dl, x + (i - 1) * gap, y, r, gold(), navy()) end
end

-- the page
local keys
function P.show()
    if not P.data then P.ask(true); P.want_open = true; return end
    if not P.open then
        P.open = { row = 1, made = os.clock() }
        for n, i in ipairs(P.shown()) do if i == P.data.main then P.open.row = n end end
    end
    if not next(P.jobs) then P.ask(true) end
    if keys then keys.clear() end
end
function P.close() P.open = nil end
local function act(what)
    local q = P.open
    if not q then return end
    local all = P.shown()
    if what == 'up' then q.row = (q.row - 2) % #all + 1
    elseif what == 'down' then q.row = q.row % #all + 1
    elseif what == 'left' or what == 'right' then q.row = q.row <= half(all) and math.min(#all, q.row + half(all)) or q.row - half(all)
    else P.close() end
end
function P.events() keys = K.new(function () return P.open ~= nil end, act, { up = true, down = true, left = true, right = true, select = true }) end

local function bonus_text(j, rank)
    local out = {}
    for _, b in ipairs(j and j.bonuses or {}) do
        local v = b.values[math.max(1, rank)] or 0
        if v ~= 0 then out[#out + 1] = (b.fmt:gsub('%%d', tostring(v)):gsub('%%%%', '%%')) end
    end
    return table.concat(out, ', ')
end
local function ladder(j)
    local out = {}
    for _, b in ipairs(j and j.bonuses or {}) do
        local t = {}; for i, v in ipairs(b.values) do t[i] = tostring(v) end
        out[#out + 1] = (b.fmt:gsub('%%d', table.concat(t, '/')):gsub('%%%%', '%%'))
    end
    return table.concat(out, ', ')
end
-- how fast a job levels back up: now, during its run, or in the next one
local function rate(d, rank)
    local r = d.rates and d.rates[math.max(1, math.min(#d.rates, rank))]
    if not r or r <= 0 then return d.server end
    return d.server and math.min(r, d.server) or r
end
function P.speed(d, i)
    local r, lv = d.ranks[i] or 0, d.levels[i] or 0
    if not d.rates or #d.rates == 0 then return nil end
    if r > 0 and lv < d.at then return ('Leveling back up at %sx experience'):format(rate(d, r)) end
    if r < 5 then return ('Prestige %d run: %sx experience'):format(r + 1, rate(d, r + 1)) end
    return nil
end
function P.duration(sec)
    sec = math.max(0, math.floor(sec or 0))
    local h, m = math.floor(sec / 3600), math.floor(sec % 3600 / 60)
    if h > 0 then return ('%dh %02dm'):format(h, m) end
    return m > 0 and ('%dm'):format(m) or 'under a minute'
end
-- a job's record in one line: when it reached its rank, its best run, the run so far; nil without one
function P.record(i, d)
    local name = P.JOBS[i]
    local j, r = P.jobs[name], d and d.ranks[i] or 0
    local h = j and j.hist
    if not h or r == 0 then return nil end
    local parts = {}
    local on = h.on[r] or 0
    if on > 0 then parts[#parts + 1] = ('Prestige %d on %s'):format(r, os.date('%d %b %Y', on)) end
    if h.best > 0 then parts[#parts + 1] = 'best run ' .. P.duration(h.best) end
    -- (the run so far, counted on from when the server said it)
    if h.run then parts[#parts + 1] = 'this run ' .. P.duration(h.run + (os.clock() - (h.when or os.clock()))) end
    return #parts > 0 and table.concat(parts, '  ·  ') or nil
end
-- what the next rank of a job still needs; nil when it can be done now
function P.missing(d, i)
    local r, lv = d.ranks[i] or 0, d.levels[i] or 0
    if r >= 5 then return 'All five ranks done' end
    local s = P.summary(d)
    local need = d.need[r + 1] or 18
    local parts = {}
    if lv < d.at then parts[#parts + 1] = ('level %d (now %d)'):format(d.at, lv) end
    if s.ready < need then parts[#parts + 1] = ('%d jobs at %d (you have %d)'):format(need, d.at, s.ready) end
    if #parts == 0 then return nil end
    return ('Prestige %d needs %s'):format(r + 1, table.concat(parts, ' and '))
end

-- what a group's next step still needs, nil when it has every step
function P.group_missing(g)
    if g.need <= 0 then return nil end
    local parts, r, j = {}, g.need - g.ranks, g.need_jobs - g.jobs
    if r > 0 then parts[1] = ('%d rank%s'):format(r, r == 1 and '' or 's') end
    if j > 0 then parts[#parts + 1] = ('%d new job%s'):format(j, j == 1 and '' or 's') end
    return table.concat(parts, ' and ')
end
local GROUPS_H = 138                 -- how much higher the page is with the groups on it
-- the groups as cards in a row; the one the chosen job belongs to is lit
local function draw_groups(dl, x, y, w, k, chosen)
    local n = #P.groups
    local gap = 12 * k
    local cw, ch = (w - (n - 1) * gap) / n, 120 * k
    local function fit(text, cx, cy, size, color, room)
        L.text(dl, text, cx, cy, math.min(size, size * room / math.max(1, L.width(text, size))), color)
    end
    for i, g in ipairs(P.groups) do
        local cx, room = x + (i - 1) * (cw + gap), cw - 28 * k
        local mine, done = g.has[chosen], g.need <= 0
        L.image(dl, mine and 'glass/row_pick' or 'glass/row_dark', cx, y, cw, ch, mine and 0.8 or 0.6)
        local pips = g.steps * 17 * k
        fit(g.name, cx + 14 * k, y + 8 * k, 23 * k, done and L.GOLD or L.WHITE, room - pips - 8 * k)
        for s = 1, g.steps do
            local px, py, r, c = cx + cw - 14 * k - (g.steps - s + 0.5) * 17 * k, y + 21 * k, 6.5 * k, s <= g.step and gold() or dim(0.55)
            dl:AddTriangleFilled({ px - r, py }, { px, py - r }, { px + r, py }, c); dl:AddTriangleFilled({ px - r, py }, { px + r, py }, { px, py + r }, c)
        end
        -- what it gives: one line, or two when all is done and there is no next step to show
        local first, second = g.step > 0 and g.now or 'No bonus yet', nil
        if done and L.width(first, 20 * k) > room then
            local cut
            for at in first:gmatch('(), ') do if L.width(first:sub(1, at), 20 * k) <= room then cut = at end end
            if cut then first, second = first:sub(1, cut), first:sub(cut + 2) end
        end
        fit(first, cx + 14 * k, y + 37 * k, 20 * k, g.step > 0 and L.WHITE or L.GREY, room)
        if second then fit(second, cx + 14 * k, y + 62 * k, 20 * k, L.WHITE, room) end
        if done then fit('Every step done', cx + 14 * k, y + (second and 88 or 62) * k, 20 * k, L.GOLD, room)
        else
            fit('Next: ' .. g.next, cx + 14 * k, y + 62 * k, 20 * k, L.SOFT, room)
            fit('Needs ' .. P.group_missing(g), cx + 14 * k, y + 88 * k, 20 * k, L.SOFT, room)
        end
    end
end

function P.draw(dl, st, sw, sh, scale)
    if P.want_open and P.data then P.want_open = nil; P.show() end
    if keys then keys.tick() end
    local q, d = P.open, P.data
    local now = os.clock()
    local all = P.shown(d)
    local rows = math.max(9, half(all))
    local extra = #P.groups > 0 and GROUPS_H or 0
    -- (with the groups the page is higher: a little smaller, so it still fits with the line under it)
    local k = sh / 1080 * math.max(0.72, math.min(extra > 0 and 1080 / (262 + extra + (rows > 9 and 594 or 558) + 108) or rows > 9 and 1.1 or 1.15, (scale or 1) * 1.2))
    if not P.flash and P.waiting and P.waiting[1] then P.flash = table.remove(P.waiting, 1); P.flash.at = now end
    -- a new rank: a banner for a few seconds, page or no page
    if P.flash and now - P.flash.at < 7 then
        local f = P.flash
        L.a = math.min(1, (now - f.at) / 0.3, (7 - (now - f.at)) / 0.6)
        local t = f.group and ('%s group  ·  step %d of %d!'):format(f.group, f.step, f.steps)
            or f.done and ('%s back to %d%s'):format(P.NAMES[INDEX[f.job]] or f.job, P.data and P.data.at or 75, f.took and ('  ·  run %s%s'):format(P.duration(f.took), f.best and ', a best!' or '') or '!')
            or ('%s  Prestige %d!'):format(P.NAMES[INDEX[f.job]] or f.job, f.rank)
        local tw = math.max(520 * k, L.width(t, 34 * k) + 160 * k)
        L.three(dl, 'glass/plaque', (sw - tw) / 2, sh * 0.26, tw, 72 * k, 0.23, 0.85)
        L.text(dl, t, sw / 2, sh * 0.26 + 18 * k, 34 * k, L.GOLD, 0.5, true)
        for i = 1, f.stars or 0 do P.star(dl, sw / 2 + (i - (f.stars + 1) / 2) * 34 * k, sh * 0.26 + 92 * k, 13 * k, gold(L.a), navy(L.a)) end
        L.a = 1
    elseif P.flash then P.flash = nil end
    if not q then return end
    if not d then L.text(dl, 'Asking the server...', sw / 2, sh / 2, 30 * k, L.SOFT, 0.5); return end
    local s = P.summary(d)
    L.a = math.min(1, (now - q.made) / 0.2)
    dl:AddRectFilled({ 0, 0 }, { sw, sh }, L.rgba(0.01, 0.04, 0.10, 0.55), 0)
    local rh = (rows > 9 and 594 / rows or 62) * k
    local w, h = 1240 * k, (262 + extra) * k + rows * rh
    local x, y = (sw - w) / 2, (sh - h) / 2 + (extra > 0 and -4 or 20) * k
    L.shadow(dl, x, y, w, h, k); L.frame(dl, 'glass/frame', x, y, w, h, 0.155, 0.16, 46 * k, 0.078, 0.96)
    local tw = math.max(300 * k, L.width('Prestige', 30 * k) + 130 * k)
    L.three(dl, 'glass/plaque', x + (w - tw) / 2, y - 46 * k, tw, 62 * k, 0.23, 0.85); L.text(dl, 'Prestige', x + w / 2, y - 31 * k, 30 * k, L.WHITE, 0.5)
    -- the stars and the totals
    local hx, hy = x + 44 * k, y + 34 * k
    for i = 1, s.max_stars do P.star(dl, hx + (i - 1) * 46 * k + 18 * k, hy + 20 * k, 18 * k, i <= s.stars and gold() or dim(0.55), navy()) end
    local sx = hx + s.max_stars * 46 * k + 20 * k
    L.text(dl, ('%d of %d stars'):format(s.stars, s.max_stars), sx, hy, 28 * k, L.GOLD, 0, true)
    L.text(dl, s.next_star and ('next star at %d jobs prestiged (%d now)'):format(s.next_star, s.jobs) or 'every star earned', sx, hy + 32 * k, 22 * k, L.SOFT)
    L.text(dl, ('Jobs prestiged  %d / %d'):format(s.jobs, #all), x + w - 44 * k, hy, 24 * k, L.WHITE, 1)
    L.text(dl, ('Ranks  %d / %d'):format(s.ranks, #all * 5) .. (d.marks >= 0 and ('     Battle Marks  %d'):format(d.marks) or ''), x + w - 44 * k, hy + 32 * k, 22 * k, L.SOFT, 1)
    L.image(dl, 'glass/divider', x + 30 * k, y + 104 * k, w - 60 * k, 10 * k, 0.8)
    -- the jobs in two columns (more than 18: a little closer together)
    local top, cw, tight = y + 124 * k, (w - 88 * k) / 2, rows > 9 and 3 * k or 0
    q.row = math.min(q.row, #all)
    for n, i in ipairs(all) do
        local col, row = n <= rows and 0 or 1, (n - 1) % rows
        local rx, ry = x + 32 * k + col * (cw + 24 * k), top + row * rh
        local name, r, lv = P.JOBS[i], d.ranks[i] or 0, d.levels[i] or 0
        local j = P.jobs[name]
        if n == q.row then L.image(dl, 'glass/row_pick', rx, ry, cw, rh - 4 * k, 0.75 + 0.15 * math.sin(now * 4))
        elseif i == d.main then L.image(dl, 'glass/row_me', rx, ry, cw, rh - 4 * k, 0.55) end
        L.text(dl, name, rx + 14 * k, ry + 8 * k - tight, 26 * k, r >= 5 and L.GOLD or i == d.main and L.WHITE or L.SOFT, 0, true)
        -- level, and a thin bar of it
        L.text(dl, ('Lv %d'):format(lv), rx + 86 * k, ry + 10 * k - tight, 20 * k, lv >= d.at and L.GOLD or L.SOFT)
        local bx, by, bw = rx + 86 * k, ry + 40 * k - 2 * tight, 92 * k
        dl:AddRectFilled({ bx, by }, { bx + bw, by + 5 * k }, L.rgba(0.08, 0.14, 0.26, 0.8), 2 * k)
        dl:AddRectFilled({ bx, by }, { bx + bw * math.min(1, lv / math.max(1, d.at)), by + 5 * k }, lv >= d.at and gold(0.95) or L.rgba(0.45, 0.72, 1.0, 0.9), 2 * k)
        -- the rank as five small stars
        for n = 1, 5 do P.star(dl, rx + 204 * k + (n - 1) * 23 * k, ry + 22 * k - tight, 9.5 * k, n <= r and gold() or dim(0.45), n <= r and navy(0.8) or nil) end
        -- what it gives now (or would at Prestige 1), and its capstone
        local bt = j and bonus_text(j, r) or ''
        local tx, tmax = rx + 330 * k, cw - 340 * k
        if bt ~= '' then
            local size = math.min(21 * k, 21 * k * tmax / math.max(1, L.width(bt, 21 * k)))
            L.text(dl, bt, tx, ry + 6 * k - tight, size, r > 0 and L.WHITE or L.GREY)
        end
        if j and j.cap then
            local ct = (r >= 5 and 'Capstone: ' or 'At 5: ') .. j.cap
            local size = math.min(18 * k, 18 * k * tmax / math.max(1, L.width(ct, 18 * k)))
            L.text(dl, ct, tx, ry + 32 * k - 2 * tight, size, r >= 5 and L.GOLD or L.GREY)
        end
    end
    -- the chosen job in full, and what its next rank needs
    local fy = top + rows * rh + 14 * k
    L.image(dl, 'glass/divider', x + 30 * k, fy - 8 * k, w - 60 * k, 10 * k, 0.8)
    local i = all[q.row]
    local j = P.jobs[P.JOBS[i]]
    if extra > 0 then
        draw_groups(dl, x + 32 * k, fy + 8 * k, w - 64 * k, k, P.JOBS[i])
        fy = fy + extra * k
        L.image(dl, 'glass/divider', x + 30 * k, fy - 6 * k, w - 60 * k, 10 * k, 0.8)
    end
    local head = ('%s   Prestige %d of 5'):format(P.NAMES[i], d.ranks[i] or 0)
    L.text(dl, head, x + 44 * k, fy + 6 * k, 26 * k, L.WHITE, 0, true)
    local speed = P.speed(d, i)
    if speed then L.text(dl, speed, x + w - 44 * k, fy + 8 * k, 22 * k, L.SOFT, 1) end
    local lad = j and ladder(j) or 'Getting the job bonuses from the server...'
    if j and j.cap then lad = lad .. ';  at 5: ' .. j.cap end
    local size = math.min(22 * k, 22 * k * (w - 100 * k) / math.max(1, L.width(lad, 22 * k)))
    L.text(dl, lad, x + 44 * k, fy + 40 * k, size, L.SOFT)
    local rec = P.record(i, d)
    if rec then L.text(dl, rec, x + w - 44 * k, fy + 70 * k, 20 * k, L.GOLD, 1) end
    local miss = P.missing(d, i)
    L.text(dl, miss or ('Ready! Talk to Emeritus in Jeuno on %s.'):format(P.NAMES[i]), x + 44 * k, fy + 70 * k, 22 * k, miss and L.GREY or L.GOLD)
    -- how to leave it
    L.image(dl, 'glass/row_dark', sw * 0.22, y + h + 18 * k, sw * 0.56, 40 * k, 0.85)
    L.text(dl, 'Directions: look through the jobs.   Confirm or /mist prestige: close.', sw / 2, y + h + 24 * k, 24 * k, L.WHITE, 0.5)
    local _, click, _, mx, my = L.mouse('prestige page', 0, 0, sw, sh)
    if click and (mx < x or mx > x + w or my < y or my > y + h) then P.close() end
    L.a = 1
end
vana.on('unload', function () P.close() end)
return P
