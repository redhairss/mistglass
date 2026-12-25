-- Everyone's gambits at once: the saved sets grouped by what their names say they're for ("PLD Tank - Leveling": Leveling).
-- A purpose fills in a set for everybody it can; below, each one's can be changed to any other set of their job.
local L, G = require('mist.lib'), require('mist.squadrules')
local W = { SHOWN = 6, MATES = 6 }
local GREY = { 0.66, 0.73, 0.80 }
local S
function W.join(page) S = page end
local function out() local t = {}; for _, m in ipairs(S.mates) do if m.out then t[#t + 1] = m end end return t end
function W.purpose(name) local p = name:match('^.+ %- (.+)$'); return p and (p:gsub(' %d+$', '')) end
-- what each purpose means for those with you: { name, count, sets = { [slot] = set } }, the ones that fit most of them first
function W.list()
    local by, list = {}, {}
    for _, m in ipairs(out()) do
        local g = G.mates[m.slot]
        for _, s in ipairs(G.sets[m.job] or {}) do
            local p = W.purpose(s.name)
            if p then
                local e = by[p:lower()]
                if not e then e = { name = p, count = 0, sets = {} }; by[p:lower()] = e; list[#list + 1] = e end
                local had = e.sets[m.slot]
                if not had then e.count = e.count + 1 end
                -- (two for one job: the one it has now, or else the lowest number)
                local now = g and g.chosen
                if not had or s.num == now or had.num ~= now and s.num < had.num then e.sets[m.slot] = s end
            end
        end
    end
    table.sort(list, function (a, b) if a.count ~= b.count then return a.count > b.count end return a.name < b.name end)
    return list
end
function W.ready()                               -- everything needed is here
    for _, m in ipairs(out()) do if not G.sets[m.job] or not G.mates[m.slot] then return false end end
    return true
end
-- what one of them can be given, in the order you go through them: this purpose's sets, the other saved ones, then "stays as it is"
function W.choices(p, m)
    local list, rest = {}, {}
    for _, s in ipairs(G.sets[m.job] or {}) do
        local mine = (W.purpose(s.name) or ''):lower() == p.name:lower()
        local to = mine and list or rest
        to[#to + 1] = s
    end
    for _, s in ipairs(rest) do list[#list + 1] = s end
    list[#list + 1] = false
    return list
end
-- the set one of them gets: your own pick, or the purpose's. false or nil: it stays as it is
function W.gets(q, p, m)
    local own = q.own and q.own.key == p.name and q.own[m.slot .. m.job] or nil
    if own == nil then return p.sets[m.slot] end
    if own == 0 then return nil end
    for _, s in ipairs(G.sets[m.job] or {}) do if s.num == own then return s end end
    return p.sets[m.slot]
end
function W.change(q, p, m, step)
    local list, now, at = W.choices(p, m), W.gets(q, p, m) or false, 1
    for i, s in ipairs(list) do if s == now or s and now and s.num == now.num then at = i end end
    local s = list[(at - 1 + step) % #list + 1]
    if not (q.own and q.own.key == p.name) then q.own = { key = p.name } end
    q.own[m.slot .. m.job] = s and s.num or 0
end
function W.go(p, q)
    if not p or not W.ready() then return end
    local n, some = 0, false
    for _, m in ipairs(out()) do
        local s, g = W.gets(q or {}, p, m), G.mates[m.slot]
        some = some or q and q.own and q.own.key == p.name
        if s and (g.chosen ~= s.num or g.state == 'pending') then
            n = n + 1
            if g.chosen ~= s.num then S.act(('!squad ruleset %d %d'):format(m.slot, s.num)) end
            if S.caps.reapply1 then S.act('!squad reapply ' .. m.slot); G.applied(m) end
            g.chosen = s.num
        end
    end
    local name = some and 'Your picks' or p.name
    S.note = { text = n == 0 and 'Everyone who can has that already.' or ('%s: changing %d of your squad. They leave and come back one by one.'):format(name, n), at = os.clock() }
    if n > 0 and not S.caps.reapply1 then S.note.text = name .. ': chosen. Dismiss them and call them again to use it.' end
end
local function pick(q, i) q.item, q.who, q.wtop = i, nil, 1 end
function W.press(q, what)
    local list, mates = W.list(), out()
    local n = #list
    if q.who then                                 -- on the people below
        if what == 'back' then q.who = nil
        elseif #mates == 0 or n == 0 then q.who = nil
        elseif what == 'up' then q.who = q.who > 1 and q.who - 1 or nil
        elseif what == 'down' then q.who = math.min(#mates, q.who + 1)
        elseif what == 'left' or what == 'right' then local m = mates[q.who]; if m then W.change(q, list[math.min(n, q.item)], m, what == 'right' and 1 or -1) end
        elseif what == 'select' then W.go(list[math.min(n, q.item)], q) end
        return
    end
    if what == 'back' or what == 'left' then q.pane = false
    elseif n == 0 then return
    elseif what == 'up' then pick(q, (q.item - 2) % n + 1) elseif what == 'down' then pick(q, q.item % n + 1)
    elseif what == 'right' then q.who = 1
    elseif what == 'select' then W.go(list[q.item], q) end
end
function W.wheel(q, step, low)
    local n, m = #W.list(), #out()
    if n == 0 then return end
    q.pane = true
    if low then q.wtop = math.max(1, math.min(math.max(1, m - W.MATES + 1), (q.wtop or 1) + step)); if q.who then q.who = math.max(q.wtop, math.min(q.wtop + W.MATES - 1, q.who)) end
    else pick(q, math.max(1, math.min(n, q.item + step))) end
end
function W.tick(now)
    for id, w in pairs(G.wait) do if now - w.at > 9 then G.wait[id] = nil; if not G.known then G.tries = G.tries + 1 end end end
    if G.tries >= 3 then return end
    if now - (G.mates_at or -99) > 15 then G.ask('mates', nil, 'all') end
    for _, m in ipairs(out()) do if now - (G.sets[m.job] and G.sets[m.job].at or -99) > 60 then G.ask('list', m.job, m.job) end end
end
function W.draw(g, q)
    local dl, k, x, w, y = g.dl, g.k, g.x, g.w, g.y
    L.text(dl, 'Everyone\'s gambits', x, y, 34 * k, L.WHITE, 0, true)
    L.text(dl, 'Pick what they\'re for. Below, change anyone\'s set.', x, y + 42 * k, 22 * k, L.SOFT)
    L.image(dl, 'glass/divider', x - 6 * k, y + 78 * k, w + 12 * k, 10 * k, 0.8)
    local mates, list = out(), W.list()
    local wait = #mates == 0 and 'Nobody is with you. Call your squad first.' or G.tries >= 3 and 'This server has no gambits to show.' or not W.ready() and 'Asking the server...'
        or #list == 0 and 'No saved sets for these jobs yet.'
    if wait then L.text(dl, wait, x + w / 2, y + 190 * k, 25 * k, L.SOFT, 0.5); return end
    -- the list can change its order as answers come in: the one you're on stays the one you're on
    if q.on and list[q.item] and list[q.item].name ~= q.on and q.at == q.item then for i, p in ipairs(list) do if p.name == q.on then q.item = i end end end
    q.item = math.max(1, math.min(q.item, #list))
    q.on, q.at = list[q.item].name, q.item
    if q.who then q.who = math.min(q.who, #mates) end
    local p = list[q.item]
    local lit = q.pane and not q.who
    L.image(dl, 'glass/tab_on', x + w - 170 * k, y - 2 * k, 170 * k, 40 * k); L.image(dl, 'glass/row_pick', x + w - 170 * k, y - 2 * k, 170 * k, 40 * k, g.pulse * 0.55)
    L.text(dl, 'Use these', x + w - 85 * k, y + 6 * k, 23 * k, L.WHITE, 0.5, true)
    g.hit(x + w - 170 * k, y - 2 * k, 170 * k, 40 * k, function () q.pane = true; W.go(p, q) end)
    local top, rh = y + 102 * k, 44 * k
    local first = math.max(1, q.item - W.SHOWN + 1)
    for i = first, math.min(#list, first + W.SHOWN - 1) do
        local r, ry = list[i], top + (i - first) * rh
        L.image(dl, 'glass/row_dark', x, ry, w, rh - 4 * k, 0.55)
        if i == q.item then L.image(dl, 'glass/row_pick', x, ry, w, rh - 4 * k, lit and g.pulse or 0.4) end
        g.fit(dl, r.name, x + 14 * k, ry + 7 * k, 24 * k, w - 200 * k, L.WHITE)
        L.text(dl, ('%d of %d have one'):format(r.count, #mates), x + w - 14 * k, ry + 10 * k, 19 * k, r.count == #mates and L.GOLD or GREY, 1)
        g.hit(x, ry, w, rh - 4 * k, function () q.pane = true; pick(q, i) end)
    end
    if first > 1 then L.image(dl, 'glass/scroll_up', x + w / 2 - 12 * k, top - 14 * k, 24 * k, 14 * k) end
    if first + W.SHOWN - 1 < #list then L.image(dl, 'glass/scroll_down', x + w / 2 - 12 * k, top + W.SHOWN * rh - 4 * k, 24 * k, 14 * k) end
    -- who gets what: each with arrows to go through their sets
    local by, mh = top + math.min(#list, W.SHOWN) * rh + 16 * k, 38 * k
    L.text(dl, 'Who gets what', x, by, 22 * k, L.GOLD, 0, true)
    W.low = by
    local wtop = q.wtop or 1
    if q.who then wtop = math.max(q.who - W.MATES + 1, math.min(wtop, q.who)) end
    wtop = math.max(1, math.min(wtop, math.max(1, #mates - W.MATES + 1))); q.wtop = wtop
    for i = wtop, math.min(#mates, wtop + W.MATES - 1) do
        local m, ly = mates[i], by + 32 * k + (i - wtop) * mh
        local s, c = W.gets(q, p, m), G.mates[m.slot]
        local own = s and p.sets[m.slot] and s.num ~= p.sets[m.slot].num or not s and p.sets[m.slot] ~= nil or s and not p.sets[m.slot]
        L.image(dl, 'glass/row_dark', x, ly, w, mh - 4 * k, 0.45)
        if q.pane and q.who == i then L.image(dl, 'glass/row_pick', x, ly, w, mh - 4 * k, g.pulse) end
        g.fit(dl, m.name, x + 10 * k, ly + 6 * k, 20 * k, 140 * k, s and L.WHITE or GREY)
        local ax, bx = x + 158 * k, x + w - 104 * k
        L.text(dl, '<', ax, ly + 3 * k, 25 * k, L.SOFT, 0.5, true); L.text(dl, '>', bx, ly + 3 * k, 25 * k, L.SOFT, 0.5, true)
        g.fit(dl, s and s.name or 'stays as it is', (ax + bx) / 2, ly + 6 * k, 20 * k, bx - ax - 36 * k, own and L.YELLOW or s and L.SOFT or GREY, 0.5)
        if s and c.chosen == s.num then L.text(dl, c.state == 'applying' and 'going on' or c.state == 'pending' and 'not on yet' or 'has it', x + w - 8 * k, ly + 8 * k, 17 * k, GREY, 1) end
        g.hit(ax - 16 * k, ly, 32 * k, mh - 4 * k, function () q.pane, q.who = true, i; W.change(q, p, m, -1) end)
        g.hit(ax + 16 * k, ly, bx + 16 * k - ax - 16 * k, mh - 4 * k, function () q.pane, q.who = true, i; W.change(q, p, m, 1) end)
        g.hit(x, ly, w, mh - 4 * k, function () q.pane, q.who = true, i end)
    end
    if wtop > 1 then L.image(dl, 'glass/scroll_up', x + w - 30 * k, by + 8 * k, 24 * k, 14 * k) end
    if wtop + W.MATES - 1 < #mates then L.image(dl, 'glass/scroll_down', x + w / 2 - 12 * k, by + 32 * k + W.MATES * mh - 4 * k, 24 * k, 14 * k) end
end
return W
