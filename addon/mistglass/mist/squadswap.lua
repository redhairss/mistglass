-- Everyone's gambits at once: the saved sets grouped by what their names say they're for ("PLD Tank - Leveling": Leveling).
local L, G = require('mist.lib'), require('mist.squadrules')
local W = { SHOWN = 6 }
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
function W.go(p)
    if not p or not W.ready() then return end
    local n = 0
    for _, m in ipairs(out()) do
        local s, g = p.sets[m.slot], G.mates[m.slot]
        if s and (g.chosen ~= s.num or g.state == 'pending') then
            n = n + 1
            if g.chosen ~= s.num then S.act(('!squad ruleset %d %d'):format(m.slot, s.num)) end
            if S.caps.reapply1 then S.act('!squad reapply ' .. m.slot); G.applied(m) end
            g.chosen = s.num
        end
    end
    S.note = { text = n == 0 and 'Everyone who can has that already.' or ('%s: changing %d of your squad. They leave and come back one by one.'):format(p.name, n), at = os.clock() }
    if n > 0 and not S.caps.reapply1 then S.note.text = p.name .. ': chosen. Dismiss them and call them again to use it.' end
end
function W.press(q, what)
    local n = #W.list()
    if what == 'back' or what == 'left' then q.pane = false
    elseif n == 0 then return
    elseif what == 'up' then q.item = (q.item - 2) % n + 1 elseif what == 'down' then q.item = q.item % n + 1
    elseif what == 'select' then W.go(W.list()[q.item]) end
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
    L.text(dl, 'Switch everybody who is with you, in one go.', x, y + 42 * k, 22 * k, L.SOFT)
    L.image(dl, 'glass/divider', x - 6 * k, y + 78 * k, w + 12 * k, 10 * k, 0.8)
    local mates, list = out(), W.list()
    local wait = #mates == 0 and 'Nobody is with you. Call your squad first.' or G.tries >= 3 and 'This server has no gambits to show.' or not W.ready() and 'Asking the server...'
        or #list == 0 and 'No saved sets for these jobs yet.'
    if wait then L.text(dl, wait, x + w / 2, y + 190 * k, 25 * k, L.SOFT, 0.5); return end
    q.item = math.max(1, math.min(q.item, #list))
    local top, rh = y + 102 * k, 44 * k
    local first = math.max(1, q.item - W.SHOWN + 1)
    for i = first, math.min(#list, first + W.SHOWN - 1) do
        local p, ry = list[i], top + (i - first) * rh
        L.image(dl, 'glass/row_dark', x, ry, w, rh - 4 * k, 0.55)
        if i == q.item then L.image(dl, 'glass/row_pick', x, ry, w, rh - 4 * k, q.pane and g.pulse or 0.4) end
        g.fit(dl, p.name, x + 14 * k, ry + 7 * k, 24 * k, w - 200 * k, L.WHITE)
        L.text(dl, ('%d of %d have one'):format(p.count, #mates), x + w - 14 * k, ry + 10 * k, 19 * k, p.count == #mates and L.GOLD or GREY, 1)
        g.hit(x, ry, w, rh - 4 * k, function () if q.pane and q.item == i then W.go(p) else q.pane, q.item = true, i end end)
    end
    if first > 1 then L.image(dl, 'glass/scroll_up', x + w / 2 - 12 * k, top - 14 * k, 24 * k, 14 * k) end
    if first + W.SHOWN - 1 < #list then L.image(dl, 'glass/scroll_down', x + w / 2 - 12 * k, top + W.SHOWN * rh - 4 * k, 24 * k, 14 * k) end
    -- who gets what
    local p = list[q.item]
    local by = top + math.min(#list, W.SHOWN) * rh + 20 * k
    L.text(dl, p.name, x, by, 22 * k, L.GOLD, 0, true)
    for i, m in ipairs(mates) do
        local ly, s, c = by + (4 + i * 27) * k, p.sets[m.slot], G.mates[m.slot]
        if ly > g.bottom - 20 * k then break end
        g.fit(dl, m.name, x + 6 * k, ly, 20 * k, 150 * k, s and L.WHITE or GREY)
        g.fit(dl, s and s.name or 'stays as it is', x + 170 * k, ly, 20 * k, w - 300 * k, s and L.SOFT or GREY)
        if s and c.chosen == s.num then L.text(dl, c.state == 'applying' and 'going on...' or c.state == 'pending' and 'not on yet' or 'has it', x + w - 10 * k, ly, 18 * k, GREY, 1) end
    end
end
return W
