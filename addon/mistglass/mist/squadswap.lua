-- Everyone's gambits on one page: each squad mate and the saved set they'll get. Choosing one of them opens every set of
-- their job. At the top, the same thing for all at once, grouped by what the names say they're for ("PLD Tank - Leveling": Leveling).
-- Nothing is sent before "Use these". A set only fits its own job: when somebody's job has none for the purpose, the page says
-- so. A server that can change the squad's jobs ("!rebuild page", "squadjobs:" lines) also has ready-made parties to choose from,
-- the ones for the chosen purpose first.
local L, G = require('mist.lib'), require('mist.squadrules')
local W = { COLS = 3, SHOWN = 3, MATES = 6, SETS = 12, SQUADS = 4 }
local GREY = { 0.66, 0.73, 0.80 }
local S
function W.join(page) S = page end
local function out() local t = {}; for _, m in ipairs(S.mates) do if m.out then t[#t + 1] = m end end return t end
local function find(m, num) for _, s in ipairs(G.sets[m.job] or {}) do if s.num == num then return s end end end
local function now_on(m) local g = G.mates[m.slot]; return g and g.chosen or 0 end
local function key(m) return m.slot .. m.job end
local function plan(q) q.plan = q.plan or {}; return q.plan end
function W.purpose(name) local p = name:match('^.+ %- (.+)$'); return p and (p:gsub(' %d+$', '')) end
-- what each purpose means for those with you: { name, count, sets = { [slot] = set } }, the ones that fit most of them first
function W.list()
    local by, list = {}, {}
    for _, m in ipairs(out()) do
        for _, s in ipairs(G.sets[m.job] or {}) do
            local p = W.purpose(s.name)
            if p then
                local e = by[p:lower()]
                if not e then e = { name = p, count = 0, sets = {} }; by[p:lower()] = e; list[#list + 1] = e end
                local had, now = e.sets[m.slot], now_on(m)
                if not had then e.count = e.count + 1 end
                -- (two for one job: the one it has now, or else the lowest number)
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
-- what one of them gets when you use these: the set, and whether that is a change
function W.gets(q, m)
    local s = plan(q)[key(m)] and find(m, plan(q)[key(m)])
    if s and s.num ~= now_on(m) then return s, true end
    return find(m, now_on(m)), false
end
function W.changes(q) local n = 0; for _, m in ipairs(out()) do if select(2, W.gets(q, m)) then n = n + 1 end end return n end
-- ---------------------------------------------------------------- jobs
function W.forget() W.squads, W.coming, W.asked, W.busy, W.told = nil, nil, nil, nil, nil end
function W.line(l)                               -- what follows "squadjobs:"
    local f = {}
    for part in (l .. '|'):gmatch('(.-)|') do f[#f + 1] = part end
    if f[1] == 'line' and #f >= 5 then
        local s = { key = f[2], purpose = f[3], name = f[4], jobs = {} }
        for slot, job in f[5]:gmatch('(%d+):(%u+)') do s.jobs[tonumber(slot)] = job end
        W.coming = W.coming or {}; W.coming[#W.coming + 1] = s
    elseif f[1] == 'end' then
        if #(W.coming or {}) == tonumber(f[2]) then W.squads = W.coming or {} end
        W.coming, W.told = nil, os.clock()
    elseif f[1] == 'no' or f[1] == 'done' then
        W.busy = nil
        S.note = { text = f[1] == 'no' and (f[2] or '') or 'Jobs changed. Your squad leaves and comes back in a few seconds.', at = os.clock() }
        if f[1] == 'done' then G.stale(); W.told = W.told and -99; if S.open then S.open.plan, S.open.purpose, S.open.jobs = nil, nil, nil; S.again = { os.clock() + 7, os.clock() + 14 } end end
    end
end
function W.misfits(q)                            -- those whose job has no set for the purpose you chose
    local t, e = {}, nil
    if not q.purpose then return t end
    for _, p in ipairs(W.list()) do if p.name == q.purpose then e = p end end
    if e then for _, m in ipairs(out()) do if not e.sets[m.slot] then t[#t + 1] = m end end end
    return t
end
function W.squads_for(q)
    local t = {}
    for _, s in ipairs(q.purpose and W.squads or {}) do if s.purpose:lower() == q.purpose:lower() then t[#t + 1] = s end end
    return t
end
function W.parties(q)                            -- every ready-made party, those for the chosen purpose first
    local t, rest = {}, {}
    for _, s in ipairs(W.squads or {}) do local l = q.purpose and s.purpose:lower() == q.purpose:lower() and t or rest; l[#l + 1] = s end
    for _, s in ipairs(rest) do t[#t + 1] = s end
    return t
end
-- asked once, and only over the server's own channel: a server that doesn't know the word never shows it to anyone. One that
-- answered is asked again now and then, since who gets which job depends on the jobs they have
function W.ask_parties()
    if not S.channel or W.asked and not (W.told and os.clock() - W.told > (W.squads and 60 or 10)) then return end
    W.asked, W.told = true, nil
    S.ask('!rebuild page', true)
end
function W.can_fit(q) return #W.misfits(q) > 0 and #W.squads_for(q) > 0 end
function W.take(q, s)                            -- that squad: asked twice, because it changes jobs
    if W.busy and os.clock() < W.busy then return end
    if not S.sure('jobs ' .. s.key) then return end
    W.busy = os.clock() + 8
    S.act('!rebuild do_' .. s.key, 'Changing jobs...')
end
function W.fill(q, p)                            -- this purpose for everybody who has a set for it
    q.plan, q.purpose = {}, p.name
    W.ask_parties()
    for _, m in ipairs(out()) do local s = p.sets[m.slot]; if s then q.plan[key(m)] = s.num end end
end
function W.fits(q, p)                            -- everybody who can has it, now or in the plan
    for _, m in ipairs(out()) do local s, g = p.sets[m.slot], W.gets(q, m); if s and (not g or g.num ~= s.num) then return false end end
    return p.count > 0
end
function W.choose(q, m, s) plan(q)[key(m)] = s.num; q.list = nil end
function W.go(q)
    if not W.ready() then return end
    local n = 0
    for _, m in ipairs(out()) do
        local s, new = W.gets(q, m)
        local g = G.mates[m.slot]
        if s and (new or g.state == 'pending') then
            n = n + 1
            if new then S.act(('!squad ruleset %d %d'):format(m.slot, s.num)) end
            if S.caps.reapply1 then S.act('!squad reapply ' .. m.slot); G.applied(m) end
            g.chosen = s.num
        end
    end
    q.plan, q.purpose = nil, nil
    S.note = { text = n == 0 and 'Nothing to change. Choose a squad mate to pick another set.' or ('Changing %d of your squad. They leave and come back one by one.'):format(n), at = os.clock() }
    if n > 0 and not S.caps.reapply1 then S.note.text = 'Chosen. Dismiss them and call them again to use it.' end
end
-- ---------------------------------------------------------------- one mate's sets
local function opened(q) for _, m in ipairs(out()) do if m.slot == q.list then return m end end q.list = nil end
local function open(q, m)
    q.list, q.lrow, q.ltop = m.slot, 1, 1
    local g = W.gets(q, m)
    for i, s in ipairs(G.sets[m.job] or {}) do if g and s.num == g.num then q.lrow = i end end
end
function W.inner(q) return q.list ~= nil or q.jobs ~= nil end     -- (Cancel closes that list, not the page)
-- ---------------------------------------------------------------- keys. q.item: the purposes, then the mates, then the button
local function set_part(q, i) q.item, q.moved = i, os.clock() end
function W.press(q, what)
    if q.jobs then
        local squads = W.parties(q)
        if what == 'back' or what == 'left' or #squads == 0 then q.jobs = nil
        elseif what == 'up' then q.jobs = (q.jobs - 2) % #squads + 1 elseif what == 'down' then q.jobs = q.jobs % #squads + 1
        elseif what == 'select' then W.take(q, squads[math.min(q.jobs, #squads)]) end
        return
    end
    local m = q.list and opened(q)
    if m then
        local sets = G.sets[m.job] or {}
        if what == 'back' or what == 'left' then q.list = nil
        elseif #sets == 0 then return
        elseif what == 'up' then q.lrow = (q.lrow - 2) % #sets + 1 elseif what == 'down' then q.lrow = q.lrow % #sets + 1
        elseif what == 'select' and sets[q.lrow] then W.choose(q, m, sets[q.lrow]) end
        return
    end
    local list, mates = W.list(), out()
    local n, c = #list, W.COLS
    local fit = #W.parties(q) > 0 and 1 or 0       -- (the button with the ready-made parties, before the last one)
    local last = n + #mates + fit + 1
    q.item = math.max(1, math.min(q.item, last))
    local i = q.item
    if what == 'back' then q.pane = false
    elseif #mates == 0 or not W.ready() then if what == 'left' then q.pane = false end
    elseif i <= n then
        if what == 'left' then if (i - 1) % c == 0 then q.pane = false else set_part(q, i - 1) end
        elseif what == 'right' then if i % c ~= 0 and i < n then set_part(q, i + 1) end
        elseif what == 'up' then set_part(q, i > c and i - c or last)
        elseif what == 'down' then set_part(q, i + c <= n and i + c or math.ceil(i / c) < math.ceil(n / c) and n or n + 1)
        elseif what == 'select' then W.fill(q, list[i]) end
    elseif what == 'up' then set_part(q, i - 1) elseif what == 'down' then set_part(q, i % last + 1)
    elseif what == 'left' then q.pane = false
    elseif i == last then if what == 'select' then W.go(q) end
    elseif i == n + #mates + 1 then if what == 'select' or what == 'right' then q.jobs = 1 end
    elseif what == 'select' or what == 'right' then open(q, mates[i - n]) end
end
function W.wheel(q, step, low)
    if q.jobs then q.jobs = math.max(1, math.min(math.max(1, #W.parties(q)), q.jobs + step)); return end
    local m = q.list and opened(q)
    if m then local n = #(G.sets[m.job] or {}); q.ltop = math.max(1, math.min(math.max(1, n - W.SETS + 1), (q.ltop or 1) + step)); q.lrow = math.max(q.ltop, math.min(q.ltop + W.SETS - 1, q.lrow)); return end
    if not low then q.ptop = math.max(0, (q.ptop or 0) + step) end
end
function W.tick(now)
    for id, w in pairs(G.wait) do if now - w.at > 9 then G.wait[id] = nil; if not G.known then G.tries = G.tries + 1 end end end
    if G.tries >= 3 then return end
    if W.ready() then W.ask_parties() end
    if now - (G.mates_at or -99) > 15 then G.ask('mates', nil, 'all') end
    for _, m in ipairs(out()) do if now - (G.sets[m.job] and G.sets[m.job].at or -99) > 60 then G.ask('list', m.job, m.job) end end
end
-- ---------------------------------------------------------------- drawing
local function knob(g, words, x, y, w, h, lit, gold, fn)
    local dl, k = g.dl, g.k
    L.image(dl, (lit or gold) and 'glass/tab_on' or 'glass/tab_off', x, y, w, h)
    if lit then L.image(dl, 'glass/row_pick', x, y, w, h, g.pulse * 0.6) end
    L.text(dl, words, x + w / 2, y + h / 2 - 12 * k, 21 * k, gold and L.GOLD or L.WHITE, 0.5, gold)
    g.hit(x, y, w, h, fn)
end
local function draw_sets(g, q, m)
    local dl, k, x, w, y = g.dl, g.k, g.x, g.w, g.y
    local sets = G.sets[m.job] or {}
    L.text(dl, 'Choose a set for ' .. m.name, x, y, 32 * k, L.WHITE, 0, true)
    L.text(dl, ('Every saved %s set. Pick one, or go back.'):format(m.job), x, y + 42 * k, 22 * k, L.SOFT)
    knob(g, 'Back', x + w - 130 * k, y, 130 * k, 40 * k, false, false, function () q.list = nil end)
    L.image(dl, 'glass/divider', x - 6 * k, y + 78 * k, w + 12 * k, 10 * k, 0.8)
    if #sets == 0 then L.text(dl, 'No saved sets for this job yet.', x + w / 2, y + 190 * k, 25 * k, L.SOFT, 0.5); return end
    local top, rh = y + 104 * k, 48 * k
    q.lrow = math.max(1, math.min(q.lrow, #sets))
    q.ltop = math.max(1, math.min(math.max(q.lrow - W.SETS + 1, math.min(q.ltop or 1, q.lrow)), math.max(1, #sets - W.SETS + 1)))
    local gets = W.gets(q, m)
    for i = q.ltop, math.min(#sets, q.ltop + W.SETS - 1) do
        local s, ry = sets[i], top + (i - q.ltop) * rh
        L.image(dl, 'glass/row_dark', x, ry, w, rh - 4 * k, 0.55)
        if i == q.lrow then L.image(dl, 'glass/row_pick', x, ry, w, rh - 4 * k, g.pulse) end
        g.fit(dl, s.name, x + 16 * k, ry + 8 * k, 24 * k, w - 250 * k, gets and gets.num == s.num and L.YELLOW or L.WHITE)
        L.text(dl, s.num == now_on(m) and 'has it now' or gets and gets.num == s.num and 'chosen' or ('%d rules'):format(s.count), x + w - 16 * k, ry + 12 * k, 19 * k, s.num == now_on(m) and L.GOLD or GREY, 1)
        g.hit(x, ry, w, rh - 4 * k, function () q.pane = true; W.choose(q, m, s) end)
    end
    if q.ltop > 1 then L.image(dl, 'glass/scroll_up', x + w / 2 - 12 * k, top - 16 * k, 24 * k, 14 * k) end
    if q.ltop + W.SETS - 1 < #sets then L.image(dl, 'glass/scroll_down', x + w / 2 - 12 * k, top + W.SETS * rh - 2 * k, 24 * k, 14 * k) end
end
local function draw_jobs(g, q)
    local dl, k, x, w, y = g.dl, g.k, g.x, g.w, g.y
    local squads, mates = W.parties(q), {}
    if #squads == 0 then q.jobs = nil; return end
    q.jobs = math.min(q.jobs, #squads)
    for _, m in ipairs(S.mates) do mates[m.slot] = m end
    g.fit(dl, 'Ready-made parties', x, y, 32 * k, w - 150 * k, L.WHITE, 0, true)
    L.text(dl, 'Jobs, gambits and gear all change to fit.', x, y + 42 * k, 22 * k, L.SOFT)
    knob(g, 'Back', x + w - 130 * k, y, 130 * k, 40 * k, false, false, function () q.jobs = nil end)
    L.image(dl, 'glass/divider', x - 6 * k, y + 78 * k, w + 12 * k, 10 * k, 0.8)
    local top, rh = y + 104 * k, 146 * k
    local first = math.max(1, q.jobs - W.SQUADS + 1)
    for i = first, math.min(#squads, first + W.SQUADS - 1) do
        local s, ry = squads[i], top + (i - first) * rh
        local again = S.is_sure('jobs ' .. s.key)
        L.image(dl, 'glass/row_dark', x, ry, w, rh - 10 * k, 0.6)
        if i == q.jobs then L.image(dl, 'glass/row_pick', x, ry, w, rh - 10 * k, g.pulse * 0.7) end
        g.fit(dl, s.name, x + 16 * k, ry + 12 * k, 25 * k, w - 260 * k, L.WHITE, 0, true)
        local slots = {}
        for slot in pairs(s.jobs) do slots[#slots + 1] = slot end
        table.sort(slots)
        local cw = (w - 32 * k) / math.max(5, #slots)
        for c, slot in ipairs(slots) do
            local m, cx = mates[slot], x + 16 * k + (c - 1) * cw
            local new = m and m.job ~= s.jobs[slot]
            g.fit(dl, m and m.name or '?', cx, ry + 54 * k, 20 * k, cw - 8 * k, L.SOFT)
            L.text(dl, s.jobs[slot], cx, ry + 78 * k, 23 * k, new and L.YELLOW or L.WHITE, 0, new)
            if new then L.text(dl, 'was ' .. m.job, cx, ry + 105 * k, 17 * k, GREY) end
        end
        local function go() q.pane, q.jobs = true, i; W.take(q, s) end
        knob(g, again and 'Press again' or 'Use this squad', x + w - 206 * k, ry + 8 * k, 196 * k, 38 * k, false, again, go)
        g.hit(x, ry, w, rh - 10 * k, function () q.pane, q.jobs = true, i end)
    end
    if first > 1 then L.image(dl, 'glass/scroll_up', x + w / 2 - 12 * k, top - 16 * k, 24 * k, 14 * k) end
    if first + W.SQUADS - 1 < #squads then L.image(dl, 'glass/scroll_down', x + w / 2 - 12 * k, top + W.SQUADS * rh - 6 * k, 24 * k, 14 * k) end
end
function W.draw(g, q)
    local dl, k, x, w, y = g.dl, g.k, g.x, g.w, g.y
    local mates, list = out(), W.list()
    local wait = #mates == 0 and 'Nobody is with you. Call your squad first.' or G.tries >= 3 and 'This server has no gambits to show.' or not W.ready() and 'Asking the server...'
    local m = not wait and q.list and opened(q)
    if m then return draw_sets(g, q, m) end
    if not wait and q.jobs then draw_jobs(g, q); if q.jobs then return end end
    L.text(dl, 'Everyone\'s gambits', x, y, 34 * k, L.WHITE, 0, true)
    L.text(dl, 'Choose a squad mate to see all of their sets.', x, y + 42 * k, 22 * k, L.SOFT)
    L.image(dl, 'glass/divider', x - 6 * k, y + 78 * k, w + 12 * k, 10 * k, 0.8)
    if wait then L.text(dl, wait, x + w / 2, y + 190 * k, 25 * k, L.SOFT, 0.5); return end
    -- the list can change its order as answers come in: the one you're on stays the one you're on
    if q.on and list[q.item] and list[q.item].name ~= q.on and q.at == q.item then for i, p in ipairs(list) do if p.name == q.on then q.item = i end end end
    local n, c = #list, W.COLS
    local odd, isodd = W.misfits(q), {}
    for _, m in ipairs(odd) do isodd[m.slot] = true end
    local fits = #W.parties(q) > 0 and 1 or 0
    q.item = math.max(1, math.min(q.item, n + #mates + fits + 1))
    q.on, q.at = list[q.item] and list[q.item].name, q.item
    -- all at once
    local top = y + 98 * k
    if n > 0 then
        L.text(dl, 'Give everyone their set for', x, top, 22 * k, L.GOLD, 0, true)
        local rows = math.ceil(n / c)
        local shown = math.min(rows, W.SHOWN)
        local t = q.ptop or 0
        if q.moved ~= q.seen then q.seen = q.moved; if q.item <= n then local r = math.ceil(q.item / c); t = math.max(r - W.SHOWN, math.min(t, r - 1)) end end
        t = math.max(0, math.min(t, rows - shown)); q.ptop = t
        local cw, ch = (w - (c - 1) * 8 * k) / c, 42 * k
        for i = t * c + 1, math.min(n, (t + shown) * c) do
            local p, col, row = list[i], (i - 1) % c, math.floor((i - 1) / c) - t
            local bx, by = x + col * (cw + 8 * k), top + 32 * k + row * ch
            local on = W.fits(q, p)
            L.image(dl, on and 'glass/tab_on' or 'glass/tab_off', bx, by, cw, ch - 6 * k)
            if q.pane and q.item == i then L.image(dl, 'glass/row_pick', bx, by, cw, ch - 6 * k, g.pulse) end
            g.fit(dl, p.count == #mates and p.name or ('%s (%d of %d)'):format(p.name, p.count, #mates), bx + cw / 2, by + 7 * k, 20 * k, cw - 20 * k, on and L.GOLD or L.WHITE, 0.5)
            g.hit(bx, by, cw, ch - 6 * k, function () q.pane = true; set_part(q, i); W.fill(q, p) end)
        end
        if t > 0 then L.image(dl, 'glass/scroll_up', x + w - 30 * k, top + 10 * k, 24 * k, 14 * k) end
        if t + shown < rows then L.image(dl, 'glass/scroll_down', x + w / 2 - 12 * k, top + 32 * k + shown * ch - 4 * k, 24 * k, 14 * k) end
        top = top + 32 * k + shown * ch + 18 * k
    end
    -- each of them
    W.low = top
    L.text(dl, 'Or choose for each of them', x, top, 22 * k, L.GOLD, 0, true)
    local rh = 58 * k
    for i = 1, math.min(#mates, W.MATES) do
        local mt, ry = mates[i], top + 32 * k + (i - 1) * rh
        local s, new = W.gets(q, mt)
        local lit = q.pane and q.item == n + i
        L.image(dl, 'glass/row_dark', x, ry, w, rh - 5 * k, 0.55)
        if lit then L.image(dl, 'glass/row_pick', x, ry, w, rh - 5 * k, g.pulse) end
        g.fit(dl, mt.name, x + 14 * k, ry + 5 * k, 23 * k, 150 * k, L.WHITE, 0, true)
        L.text(dl, mt.job, x + 14 * k, ry + 29 * k, 18 * k, GREY)
        local state = G.mates[mt.slot].state
        g.fit(dl, s and s.name or 'Built-in rules', x + 176 * k, ry + 5 * k, 22 * k, w - 176 * k - 170 * k, new and L.YELLOW or L.SOFT)
        local none = isodd[mt.slot] and not new
        if none then g.fit(dl, ('No %s set for %s'):format(q.purpose, mt.job), x + 176 * k, ry + 29 * k, 18 * k, w - 176 * k - 170 * k, L.YELLOW)
        else L.text(dl, new and 'new, not used yet' or state == 'applying' and 'going on' or state == 'pending' and 'not on yet' or 'has this now', x + 176 * k, ry + 29 * k, 18 * k, new and L.YELLOW or GREY) end
        local function go() q.pane = true; set_part(q, n + i); open(q, mt) end
        knob(g, 'Choose set', x + w - 158 * k, ry + 8 * k, 150 * k, 38 * k, false, false, go)
        g.hit(x, ry, w, rh - 5 * k, go)
    end
    local many = W.changes(q)
    local by = top + 32 * k + math.min(#mates, W.MATES) * rh + 8 * k
    knob(g, many == 0 and 'Use these' or many == 1 and 'Use these: 1 change' or ('Use these: %d changes'):format(many), x + w - 300 * k, by, 300 * k, 46 * k, q.pane and q.item == n + #mates + fits + 1, many > 0, function () q.pane = true; set_part(q, n + #mates + fits + 1); W.go(q) end)
    if fits > 0 then knob(g, W.can_fit(q) and 'Change jobs to fit' or 'Ready-made parties', x, by, 300 * k, 46 * k, q.pane and q.item == n + #mates + 1, true, function () q.pane = true; set_part(q, n + #mates + 1); q.jobs = 1 end)
    elseif many > 0 then L.text(dl, 'Nothing changes until you press this.', x, by + 12 * k, 19 * k, GREY) end
end
return W
