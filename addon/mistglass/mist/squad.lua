-- Squad: your squad mates on one page (who is with you, levels, EXP, call and dismiss) and the merits of each one that has
-- its own. Their stats, gear and spells are in squadview.lua, their gambits in squadrules.lua and squadedit.lua.
-- Only on an XI: Forever Offline server. It uses the commands a player could type (!squad, !recruit) and reads the server's
-- "squadpanel:" and "squadexp:" lines. Nothing is asked until the page is opened.
local L, K, V, R, E = require('mist.lib'), require('mist.keys'), require('mist.squadview'), require('mist.squadrules'), require('mist.squadedit')
local W = require('mist.squadswap')
local S = { open = nil, mates = {}, recs = {}, exp = {}, sheets = {}, caps = {}, perks = nil, queue = {}, answered = false }
S.GROUPS = { { 'hp', 'HP / MP' }, { 'attributes', 'Stats' }, { 'combat', 'Combat' }, { 'magic', 'Magic' }, { 'others', 'Others' }, { 'job1', 'Job 1' }, { 'job2', 'Job 2' } }
local PANEL_EVERY, EXP_OUT, EXP_AWAY, MERITS_EVERY, SURE = 15, 20, 300, 30, 4
local SAY_GAP, CHANNEL_GAP = 2.2, 0.6            -- (the game drops a chat line sent too soon after another)
local CHANNEL = 0x1F0                            -- the server's own packet for add-on commands, used once it says it has it
local ROWS, ITEMS = 9, 9
local GREY = { 0.66, 0.73, 0.80 }                 -- (a lighter grey than the other pages': there is more glass behind this one)
local last_send, asked_until, panel_at, act_until = -99, -99, -99, -99
local tidy_wait = {}

function S.forget()                              -- another character, or out of the world: another squad
    S.mates, S.recs, S.exp, S.sheets, S.caps, S.perks, S.queue, S.answered, S.note = {}, {}, {}, {}, {}, nil, {}, false, nil
    S.feed, S.coming, S.sheet_in, S.camera, tidy_wait = nil, nil, nil, nil, {}
    S.channel, panel_at = false, -99
    V.forget(); W.forget()
end

-- ------------------------------------------------------------------ asking
local function send(line)
    if S.channel and #line <= 120 then
        local p = '\0\0\0\0\1\0\0\0' .. line .. '\0'
        p = p .. ('\0'):rep(-#p % 4)
        if pcall(vana.packets.inject, false, CHANNEL, p) then return end
        S.channel = false
    end
    pcall(vana.chat.run, '/say ' .. line, nil, true)
end
-- first: something the player chose, before our own refreshes (in the order they were chosen)
function S.ask(line, first)
    for _, q in ipairs(S.queue) do if q.line == line then return end end
    local at = #S.queue + 1
    if first then at = 1; while S.queue[at] and S.queue[at].first do at = at + 1 end end
    table.insert(S.queue, at, { line = line, first = first })
end
local function pump(now)
    local q = S.queue[1]
    if not q or now - last_send < (S.channel and CHANNEL_GAP or SAY_GAP) then return end
    if not S.channel and vana.chat.input and select(2, vana.chat.input()) then return end        -- (never while the player types)
    table.remove(S.queue, 1)
    last_send, asked_until = now, now + 8
    send(q.line)
end
function S.ask_panel()
    panel_at = os.clock()
    -- (only what changed since the answer we hold; "p1": the short form, the servers that have it)
    S.ask(S.caps.paneldiff and ('!squad panel all k%d p1'):format(S.feed and S.feed.id or 0) or '!squad panel')
end
function S.ask_merits(rec) rec.asked = os.clock(); S.ask('!recruit merits ' .. rec.name .. ' panel') end

-- ------------------------------------------------------------------ the server's lines
-- a short answer names the lines of the last one it repeats ("1-20,+2,23-54"): the whole answer again, or nil
function S.rebuild(old, map, fresh)
    local out, n = {}, 0
    for part in map:gmatch('[^,]+') do
        local plus = tonumber(part:match('^%+(%d+)$'))
        local a, b = part:match('^(%d+)%-?(%d*)$')
        a = tonumber(a); b = tonumber(b) or a
        if plus then for _ = 1, plus do n = n + 1; if not fresh[n] then return nil end out[#out + 1] = fresh[n] end
        elseif a and a >= 1 and b <= #old then for i = a, b do out[#out + 1] = old[i] end
        else return nil end
    end
    return n == #fresh and out or nil
end
local function whole(lines)                      -- one full answer: the squad as it stands
    local mates, recs, by, now = {}, {}, {}, os.clock()
    local away, slots, perks, caps = {}, {}, nil, {}
    for _, l in ipairs(lines) do
        local f = {}
        for part in (l .. '|'):gmatch('(.-)|') do f[#f + 1] = part end
        local slot = tonumber(f[1])
        if slot and #f >= 9 then
            local m = { slot = slot, name = f[2], job = f[3], level = tonumber(f[4]) or 0, sub = f[5] ~= '-' and f[5] or nil, sub_level = tonumber(f[6]) or 0, out = f[9] == '1' }
            mates[#mates + 1], by[slot] = m, m
        elseif f[1] == 'vn' then for s in (f[2] or ''):gmatch('%d+') do away[tonumber(s)] = true end
        elseif f[1] == 'cd' and by[tonumber(f[2])] then by[tonumber(f[2])].ready = now + (tonumber(f[3]) or 0)
        elseif f[1] == 'rec' then recs[tonumber(f[2]) or 0] = { id = tonumber(f[2]), name = f[3], status = tonumber(f[8]) or 0 }
        elseif f[1] == 'recslot' then slots[tonumber(f[3]) or 0] = tonumber(f[2])
        elseif f[1] == 'recperks' then perks = {}; for p in (f[3] or ''):gmatch('[%w_]+') do perks[p] = true end
        elseif f[1]:match('^cap%d?$') then for c in (f[2] or ''):gmatch('[%w_]+') do caps[c] = true end
        elseif f[1] == 'chan' then S.channel = f[2] == '1' end
    end
    table.sort(mates, function (a, b) return a.slot < b.slot end)
    for _, m in ipairs(mates) do
        m.venture = away[m.slot]
        local r = slots[m.slot] and recs[slots[m.slot]]
        if r then
            for _, old in ipairs(S.mates) do if old.rec and old.rec.id == r.id then r.asked = old.rec.asked end end
            m.rec, m.coming = r, r.status == 2 and not m.out
        end
    end
    S.mates, S.recs, S.perks, S.caps, S.answered = mates, recs, perks, caps, true
end
local function merit_line(l)
    local f = {}
    for part in (l .. '|'):gmatch('(.-)|') do f[#f + 1] = part end
    if f[1] == 'recm' then
        S.sheet_in = { id = tonumber(f[2]), name = f[3], points = tonumber(f[4]) or 0, most = tonumber(f[5]) or 0, limit = tonumber(f[6]) or -1, level = tonumber(f[9]) or 0, here = f[10] == '1', items = {}, at = os.clock() }
    elseif f[1] == 'recmi' then
        local s = S.sheet_in
        local max = tonumber(f[7]) or 0
        if s and s.id == tonumber(f[2]) then
            s.count = (s.count or 0) + 1
            if max > 0 then s.items[#s.items + 1] = { id = tonumber(f[3]), group = f[4], name = f[5], count = tonumber(f[6]) or 0, max = max, cost = tonumber(f[8]) or 0 } end
        end
    elseif f[1] == 'recmend' then
        local s = S.sheet_in
        if s and s.id == tonumber(f[2]) and (s.count or 0) == tonumber(f[3]) then S.sheets[s.id] = s end     -- (one with lines missing isn't shown)
        S.sheet_in, S.busy = nil, nil
    else return false end
    return true
end
function S.panel_line(l)
    if merit_line(l) or V.list_line(l) then return end
    local id, base, new, map = l:match('^full|(%d+)|%d+$'), l:match('^dlt|(%d+)|(%d+)|(.*)$')
    if id then S.coming = { id = tonumber(id), count = tonumber(l:match('(%d+)$')), lines = {} }; return end
    if base then S.coming = { base = tonumber(base), id = tonumber(new), map = map, lines = {} }; return end
    local c = S.coming
    if l:match('^d|') then if c and c.base then c.lines[#c.lines + 1] = l:sub(3) end return end
    if l:match('^dend|') then
        S.coming = nil
        if not (c and c.base) then return end
        local lines = S.feed and S.feed.id == c.base and S.rebuild(S.feed.lines, c.map, c.lines)
        if lines then S.feed = { id = c.id, lines = lines }; whole(lines)
        elseif S.feed and S.feed.id ~= c.id then S.feed = nil; if S.open then S.ask_panel() end end          -- (another add-on's answer, or one lost: the whole one again)
        return
    end
    if l == 'end' then
        S.coming = nil
        if not c or c.base then return end
        if c.id and #c.lines == c.count then S.feed = { id = c.id, lines = c.lines } elseif c.id then return end
        whole(c.lines)
        return
    end
    -- (a server or an ask without numbers: the first mate's line begins the answer)
    if not c then
        if not l:match('^%d+|') and not l:match('^page|') and not l:match('^chan|') then return end
        c = { lines = {} }; S.coming = c
    end
    if not c.base then c.lines[#c.lines + 1] = l end
end
function S.exp_line(l)
    local f = {}
    for part in (l .. '|'):gmatch('(.-)|') do f[#f + 1] = part end
    local slot = tonumber(f[1])
    if slot and #f >= 8 then S.exp[slot] = { job = f[2], level = tonumber(f[6]) or 0, cur = tonumber(f[7]) or 0, need = tonumber(f[8]) or 0, at = os.clock() } end
end
local function plain(s) return (s:gsub('[\30\31\127].', ''):gsub('[%z\1-\31]', '')) end
-- the squad's own answers carry no mark: a line about calling or dismissing, that nobody said and no fight made
local ABOUT = { 'dismiss', 'call', 'not out', 'already', 'venture', 'your party', 'squad mate', 'squadmate', 'minute', 'second',
    'now wears', 'took off', 'cannot wear', 'needs level', 'you give', 'keep yours', 'auto-equip', 'now follows', 'job rules', 'rule set' }
local SURELY = { 'cannot be worn', 'does not fit that slot', 'not an equippable', 'has not been given' }
function S.is_answer(t)
    if t:find('^[%(<%[]') or t:find('^%S+ : ') or t:find('^%S+>> ') then return false end
    local l = t:lower()
    for _, w in ipairs(SURELY) do if l:find(w, 1, true) then return true end end
    local about; for _, w in ipairs(ABOUT) do about = about or l:find(w, 1, true) end
    if not about then return false end
    if l:find('party', 1, true) or l:find('squad', 1, true) then return true end
    for _, m in ipairs(S.mates) do if t:find(m.name, 1, true) then return true end end
    return false
end
-- a line of the chat: 'ours' (we asked, so it is kept from the log), 'data' (another add-on asked: read, not shown in our chat) or nil
function S.text_in(e)
    local s = e.message_modified or e.message
    if type(s) ~= 'string' then return nil end
    local at, tail = select(2, s:find('squadpanel:', 1, true)), nil
    if at then tail = S.panel_line
    else
        at = select(2, s:find('squadexp:', 1, true)); if at then tail = S.exp_line
        else at = select(2, s:find('squadsheet:', 1, true)); if at then tail = V.sheet_line
        else at = select(2, s:find('^[%c%s]*GSQ|')); if at then tail = R.line
        else at = select(2, s:find('^[%c%s]*squadjobs:')); if at then tail = W.line end end end end
    end
    local mine = os.clock() < asked_until
    if tail then
        tail(plain(s:sub(at + 1)))
        if S.on_seen then S.on_seen() end
        if mine then e.blocked = true end
        return mine and 'ours' or 'data'
    end
    if mine and (s:find('^!squad ') or s:find('^!recruit ') or s:find('^!gsq ') or s:find('^!rebuild ') or s:find(': !gsq ', 1, true) or s:find(': !squad ', 1, true) or s:find(': !recruit ', 1, true)) then e.blocked = true; return 'ours' end   -- (our own words, echoed)
    -- the server's answer to a press, shown on the page too
    if S.open and os.clock() < act_until then
        local t = plain(s)
        V.heard(t)
        local said = t:match('^%[Recruit%]%s*(.+)') or S.is_answer(t) and t
        if said then S.note = { text = said, at = os.clock() } end
    end
    return nil
end

-- ------------------------------------------------------------------ what the page knows
function S.merits_count() return not (S.perks and S.perks.ownerMerits) end      -- false: the squad fights with its owner's merits
function S.status(m, now)
    if m.out then return 'With you', 1 end
    if m.venture then return 'On a venture', 2 end
    if m.coming then return 'On its way', 2 end
    local left = (m.ready or 0) - (now or os.clock())
    if left > 0 then return ('Ready in %d:%02d'):format(math.floor(left / 60), math.floor(left % 60)), 2 end
    return 'Away', 0
end
local WORDS = { Hp = 'HP', Mp = 'MP', Str = 'STR', Dex = 'DEX', Vit = 'VIT', Agi = 'AGI', Int = 'INT', Mnd = 'MND', Chr = 'CHR' }
function S.merit_name(n)
    local t = n:gsub('_SKILL$', ''):gsub('^MAX_', 'Max '):gsub('_', ' '):lower()
    return (t:gsub('(%a)(%a*)', function (a, b) local w = a:upper() .. b; return WORDS[w] or w end))
end
function S.items(m, group)
    local s, out = m and m.rec and S.sheets[m.rec.id], {}
    for _, it in ipairs(s and s.items or {}) do if it.group == group then out[#out + 1] = it end end
    return out
end
-- why a merit can't go up now; nil when it can
function S.why_not(s, it)
    if it.count >= it.max then return 'At its maximum.' end
    if s.points < it.cost then return ('The next upgrade costs %d merit point%s, and %s has %d.'):format(it.cost, it.cost == 1 and '' or 's', s.name, s.points) end
end

-- ------------------------------------------------------------------ the page
local keys
function S.show()
    S.open = { row = 1, top = 1, pane = false, item = 1, itop = 1, group = 1, view = 1, made = os.clock(), moved = os.clock() }
    S.note, S.busy, V.trying = nil, nil, nil
    if keys then keys.clear() end
    S.ask_panel()
end
function S.close() S.open, S.queue, E.type = nil, {}, nil end
function S.quiet() if S.open then S.close() end end
function S.act(line, note)
    act_until, S.note = os.clock() + 8, { text = note, at = os.clock() }
    S.ask(line, true)
    S.again = { os.clock() + 2.5, os.clock() + 7 }        -- (then see what became of it)
end
function S.sure(what)                                 -- true the second time within a few seconds
    local q = S.open
    if q.sure == what and os.clock() < q.sure_until then q.sure = nil; return true end
    q.sure, q.sure_until = what, os.clock() + SURE
    return false
end
function S.is_sure(what) local q = S.open; return q and q.sure == what and os.clock() < q.sure_until end
local act, sure = S.act, S.sure
function S.pending(m) return V.pending(m) or R.pending(m) end
function S.toggle(m)
    if S.pending(m) then act('!squad reapply ' .. m.slot, m.name .. ' is being called again...'); V.applied(m); R.applied(m)
    elseif m.out or m.coming then act('!squad dismiss ' .. m.slot, 'Dismissing ' .. m.name .. '...')
    elseif m.venture then S.note = { text = m.name .. ' is away on a venture.', at = os.clock() }
    else act('!squad call ' .. m.slot, 'Calling ' .. m.name .. '...') end
end
function S.all(call)
    if call then act('!squad call all', 'Calling your squad...')
    elseif sure('dismiss all') then act('!squad dismiss all', 'Dismissing your squad...') end
end
function S.spend(m, it, down)
    local s = m.rec and S.sheets[m.rec.id]
    if not s or not s.here then return end
    if S.busy and os.clock() < S.busy then return end                -- (one at a time: the answer brings the new costs)
    if down then if it.count <= 0 then return end
    else
        local why = S.why_not(s, it)
        if why then S.note = { text = why, at = os.clock() }; return end
    end
    if not sure((down and 'down ' or 'up ') .. s.id .. ' ' .. it.id) then return end
    S.busy = os.clock() + 6
    act_until, m.rec.asked = os.clock() + 8, os.clock()
    S.ask(('!recruit merit %s %d %spanel'):format(m.rec.name, it.id, down and 'down ' or ''), true)
end
local function press(what)
    local q = S.open
    if not q or os.clock() - q.made < 0.25 then return end           -- (the press that opened it)
    local n = #S.mates
    if what == 'back' and q.pick and not q.pick.edit then q.pick = nil; return end
    if what == 'back' and not (q.pick and S.mates[q.row]) and not (q.pane and q.row == #S.mates + 3 and W.inner(q)) then if q.pane then q.pane = false else S.close() end return end
    if not S.answered then return end
    if not q.pane then
        if what == 'up' then q.row = (q.row - 2) % (n + 3) + 1; q.moved, q.scroll, q.pick = os.clock(), 0, nil
        elseif what == 'down' then q.row = q.row % (n + 3) + 1; q.moved, q.scroll, q.pick = os.clock(), 0, nil
        elseif q.row == n + 3 then if what == 'select' or what == 'right' then q.pane, q.item, q.list, q.jobs = true, 1, nil, nil end
        elseif q.row > n then if what == 'select' then S.all(q.row == n + 1) end
        elseif what == 'right' or what == 'select' then q.pane, q.item, q.itop = true, 1, 1 end
        return
    end
    if q.row == n + 3 then W.press(q, what); return end
    local m = S.mates[q.row]
    if not m then q.pane = false; return end
    if V.press(m, q, what) then return end
    local items = S.items(m, S.GROUPS[q.group][1])
    local s = m.rec and S.sheets[m.rec.id]
    local side = what == 'right' and 1 or what == 'left' and -1
    -- 1 the button, 2 the views, then what the view has: for merits 3 the groups and 4 on the merits
    local last = q.view > 1 and 2 + V.count(m, q) or s and s.here and 3 + #items or 2
    if what == 'up' then q.item = (q.item - 2) % last + 1
    elseif what == 'down' then q.item = q.item % last + 1
    elseif q.item == 2 and side then S.view((q.view - 1 + side) % #V.NAMES + 1)
    elseif q.view == 1 and q.item == 3 and side then q.group = (q.group - 1 + side) % #S.GROUPS + 1; q.itop = 1
    elseif what == 'left' then q.pane = false
    elseif what == 'select' then
        if q.item == 1 then S.toggle(m) elseif q.view == 1 and q.item > 3 and items[q.item - 3] then S.spend(m, items[q.item - 3]) end
    end
end
function S.view(i) local q = S.open; q.view, q.item, q.itop, q.scroll, q.pick = i, 2, 1, 0, nil end
S.press = press
-- (keys are only taken while the page is really on the screen)
function S.events() keys = K.new(function () return S.open ~= nil and not E.type and os.clock() - (S.drawn or -99) < 0.3 end, press, { up = true, down = true, left = true, right = true, select = true, back = true }) end

function S.tick(st)
    if S.who ~= st.name then S.who = st.name; S.forget(); if S.open then S.close() end end
    if not S.open then return end
    local now = os.clock()
    if S.again and S.again[1] and now >= S.again[1] then table.remove(S.again, 1); S.ask_panel() end
    if now - panel_at > (S.answered and PANEL_EVERY or 5) then S.ask_panel() end
    local m = S.mates[S.open.row]
    E.tick(now)
    if m then V.tick(m, S.open, now) elseif S.answered and S.open.row == #S.mates + 3 then W.tick(now) end
    if m and m.rec and S.open.view == 1 and now - S.open.moved > 0.6 and now - (m.rec.asked or -99) > (S.sheets[m.rec.id] and MERITS_EVERY or 6) then S.ask_merits(m.rec) end
    if #S.queue == 0 then
        for _, x in ipairs(S.mates) do
            local e = S.exp[x.slot]
            if now - math.max(e and e.at or -999, tidy_wait[x.slot] or -999) > (e and not x.out and EXP_AWAY or EXP_OUT) then
                tidy_wait[x.slot] = now; S.ask(('!squad sheet %d exp'):format(x.slot)); break
            end
        end
    end
    pump(now)
end
function S.pump() if not S.open then pump(os.clock()) end end       -- (give.lua asks who your squad mates are, with the page closed)

local function fit(dl, s, x, y, size, max, col, align, bold)      -- a line made smaller until it fits
    return L.text(dl, s, x, y, math.min(size, size * max / math.max(1, L.width(s, size, bold))), col, align, bold)
end
local function comma(n) local s = tostring(math.floor(n)); while true do local c; s, c = s:gsub('^(%d+)(%d%d%d)', '%1,%2'); if c == 0 then return s end end end
local function jobs(m) return ('%s %d'):format(m.job, m.level) .. (m.sub and (' / %s %d'):format(m.sub, m.sub_level) or '') end
local function exp_text(e)
    if not e then return '' end
    return e.need > 0 and ('%s / %s EXP'):format(comma(e.cur), comma(e.need)) or 'Level cap'
end
local function pulse(now) return 0.75 + 0.15 * math.sin(now * 4) end

function S.draw(dl, st, sw, sh, scale)
    local q = S.open
    if not q then return end
    local now = os.clock()
    S.drawn = now
    if keys then keys.tick() end
    local k = sh / 1080 * math.max(0.72, math.min(1.15, (scale or 1) * 1.2))
    k = math.min(k, sw / 1420, sh / 960)
    L.a = math.min(1, (now - q.made) / 0.2)
    dl:AddRectFilled({ 0, 0 }, { sw, sh }, L.rgba(0.01, 0.04, 0.10, 0.55), 0)
    local w, h = 1340 * k, 800 * k
    local x, y = (sw - w) / 2, (sh - h) / 2 + 6 * k
    local hits = {}
    local function hit(hx, hy, hw, hh, fn) hits[#hits + 1] = { hx, hy, hx + hw, hy + hh, fn } end
    local function button(t, bx, by, bw, on, hot, fn)
        L.image(dl, on and 'glass/tab_on' or 'glass/tab_off', bx, by, bw, 40 * k)
        if on then L.image(dl, 'glass/row_pick', bx, by, bw, 40 * k, 0.55 * pulse(now)) end
        fit(dl, t, bx + bw / 2, by + 8 * k, 22 * k, bw - 16 * k, hot and L.YELLOW or on and L.WHITE or L.SOFT, 0.5, on)
        if fn then hit(bx, by, bw, 40 * k, fn) end
    end
    L.shadow(dl, x, y, w, h, k); L.frame(dl, 'glass/frame', x, y, w, h, 0.155, 0.16, 46 * k, 0.078, 0.96)
    L.three(dl, 'glass/plaque', x + w / 2 - 150 * k, y - 46 * k, 300 * k, 62 * k, 0.23, 0.85); L.text(dl, 'Squad', x + w / 2, y - 31 * k, 30 * k, L.WHITE, 0.5)

    local n, out = #S.mates, 0
    for _, m in ipairs(S.mates) do if m.out then out = out + 1 end end
    if not S.answered then
        local waited = now - q.made
        L.text(dl, waited < 12 and 'Asking the server...' or 'No squad here.', x + w / 2, y + h / 2 - 40 * k, 32 * k, L.SOFT, 0.5)
        if waited >= 12 then L.text(dl, 'This page needs an XI: Forever Offline server with squad mates.', x + w / 2, y + h / 2 + 4 * k, 24 * k, GREY, 0.5) end
    else
        q.row = math.max(1, math.min(n + 3, q.row))
        L.text(dl, n == 0 and 'You have no squad mates yet.' or ('%d with you'):format(out), x + 44 * k, y + 30 * k, 28 * k, L.GOLD, 0, true)
        if n > 0 then L.text(dl, ('%d in your squad'):format(n), x + 44 * k + 540 * k, y + 34 * k, 22 * k, L.SOFT, 1) end

        -- the mates
        local lx, lw, top, rh = x + 34 * k, 560 * k, y + 74 * k, 66 * k
        if q.row <= n then q.top = math.max(q.row - ROWS + 1, math.min(q.top, q.row)) end
        q.top = math.max(1, math.min(q.top, math.max(1, n - ROWS + 1)))
        for i = q.top, math.min(n, q.top + ROWS - 1) do
            local m, ry = S.mates[i], top + (i - q.top) * rh
            if i == q.row then L.image(dl, 'glass/row_pick', lx, ry, lw, rh - 4 * k, q.pane and 0.55 or pulse(now)); dl:AddRectFilled({ lx + 3 * k, ry + 8 * k }, { lx + 7 * k, ry + rh - 12 * k }, L.rgba(1, 0.82, 0.34, 0.95), 2 * k) end
            fit(dl, m.name, lx + 18 * k, ry + 6 * k, 25 * k, 190 * k, m.out and L.WHITE or L.SOFT, 0, true)
            L.text(dl, jobs(m), lx + 18 * k, ry + 34 * k, 20 * k, m.out and L.SOFT or GREY)
            local e = S.exp[m.slot]
            L.image(dl, 'glass/line_empty', lx + 222 * k, ry + 36 * k, 180 * k, 13 * k, 0.85)
            if e then L.part(dl, 'glass/line_gold', lx + 222 * k, ry + 36 * k, 180 * k, 13 * k, e.need > 0 and e.cur / e.need or 1, m.out and 1 or 0.55) end
            fit(dl, exp_text(e), lx + 222 * k, ry + 9 * k, 18 * k, 180 * k, GREY)
            local t, kind = S.status(m, now)
            L.text(dl, t, lx + lw - 16 * k, ry + 8 * k, 20 * k, kind == 1 and L.GOLD or kind == 2 and L.SOFT or GREY, 1)
            local s = m.rec and S.sheets[m.rec.id]
            if s and s.here and s.points > 0 then L.text(dl, ('%d merit point%s'):format(s.points, s.points == 1 and '' or 's'), lx + lw - 16 * k, ry + 34 * k, 18 * k, S.merits_count() and L.YELLOW or GREY, 1) end
            hit(lx, ry, lw, rh - 4 * k, function () q.row, q.pane, q.item, q.itop, q.moved, q.scroll, q.pick = i, false, 1, 1, now, 0, nil end)
        end
        if q.top > 1 then L.image(dl, 'glass/scroll_up', lx + lw / 2 - 12 * k, top - 20 * k, 24 * k, 16 * k) end
        if q.top + ROWS - 1 < n then L.image(dl, 'glass/scroll_down', lx + lw / 2 - 12 * k, top + ROWS * rh - 2 * k, 24 * k, 16 * k) end
        local by = y + h - 78 * k
        local off = S.is_sure('dismiss all')
        button('Call everyone', lx, by, 180 * k, q.row == n + 1, false, function () q.row, q.pane = n + 1, false; S.all(true) end)
        button(off and 'Again: dismiss' or 'Dismiss everyone', lx + 190 * k, by, 180 * k, q.row == n + 2, off, function () q.row, q.pane = n + 2, false; S.all(false) end)
        button('Everyone\'s gambits', lx + 380 * k, by, 180 * k, q.row == n + 3, false, function () q.row, q.pane, q.item, q.pick, q.list, q.jobs = n + 3, true, 1, nil, nil, nil end)
        dl:AddRectFilled({ x + 616 * k, y + 40 * k }, { x + 618 * k, y + h - 40 * k }, L.rgba(0.55, 0.74, 0.95, 0.35), 0)

        -- the chosen one
        local px, pw = x + 642 * k, w - 642 * k - 40 * k
        local m = S.mates[q.row]
        if q.row == n + 3 then W.draw({ dl = dl, k = k, x = px, y = y + 34 * k, w = pw, bottom = y + h - 36 * k, hit = hit, fit = fit, pulse = pulse(now) }, q) end
        if m then
            fit(dl, m.name, px, y + 32 * k, 34 * k, 380 * k, L.WHITE, 0, true)
            L.text(dl, jobs(m), px, y + 74 * k, 24 * k, L.SOFT)
            local t, kind = S.status(m, now)
            L.text(dl, t, px + 250 * k, y + 74 * k, 24 * k, kind == 1 and L.GOLD or GREY)
            button(S.pending(m) and 'Apply changes' or (m.out or m.coming) and 'Dismiss' or 'Call', px + pw - 210 * k, y + 40 * k, 210 * k, q.pane and q.item == 1, false, function () q.pane, q.item = true, 1; S.toggle(m) end)
            L.image(dl, 'glass/divider', px - 6 * k, y + 110 * k, pw + 12 * k, 10 * k, 0.8)
            local vw = pw / #V.NAMES
            for i, name in ipairs(V.NAMES) do
                local vx, on = px + (i - 1) * vw, i == q.view
                L.image(dl, on and 'glass/tab_on' or 'glass/tab_off', vx, y + 124 * k, vw - 6 * k, 40 * k)
                if on and q.pane and q.item == 2 then L.image(dl, 'glass/row_pick', vx, y + 124 * k, vw - 6 * k, 40 * k, pulse(now)) end
                L.text(dl, name, vx + vw / 2 - 3 * k, y + 131 * k, 23 * k, on and L.GOLD or L.SOFT, 0.5, on)
                hit(vx, y + 124 * k, vw - 6 * k, 40 * k, function () q.pane = true; S.view(i) end)
            end
            if q.view > 1 then
                if q.pane and q.item > 2 + V.count(m, q) then q.item = 2 end
                V.draw({ dl = dl, k = k, x = px, y = y + 180 * k, w = pw, bottom = y + h - 36 * k, now = now, hit = hit, fit = fit, pulse = pulse(now) }, m, q)
            else
            local s = m.rec and S.sheets[m.rec.id]
            local my = y + 176 * k
            local wait
            if not m.rec then wait = { 'This one has no merits of its own.', 'Recruited squad mates earn theirs from level 75.' }
            elseif not S.caps.recmerits then wait = { 'This server is too old to show merits here.' }
            elseif not s then wait = { 'Asking the server...' }
            elseif not s.here then wait = { m.name .. ' is away.', 'Call them to see and spend their merit points.' } end
            if wait then
                if q.item > 2 then q.item = 2 end
                L.text(dl, 'Merits', px, my, 26 * k, L.GOLD, 0, true)
                for i, l in ipairs(wait) do L.text(dl, l, px + pw / 2, my + (96 + i * 34) * k, (i == 1 and 26 or 22) * k, i == 1 and L.SOFT or GREY, 0.5) end
            else
                L.text(dl, ('%d of %d points'):format(s.points, s.most), px + pw, my + 2 * k, 26 * k, s.points > 0 and L.YELLOW or L.SOFT, 1, true)
                if s.limit >= 0 then L.text(dl, ('%s / 10,000 limit points'):format(comma(s.limit)), px, my + 6 * k, 20 * k, GREY) end
                local gw = pw / #S.GROUPS
                for i, g in ipairs(S.GROUPS) do
                    local gx, on = px + (i - 1) * gw, i == q.group
                    L.image(dl, on and 'glass/tab_on' or 'glass/tab_off', gx, my + 42 * k, gw - 4 * k, 36 * k)
                    if on and q.pane and q.item == 3 then L.image(dl, 'glass/row_pick', gx, my + 42 * k, gw - 4 * k, 36 * k, pulse(now)) end
                    fit(dl, g[2], gx + gw / 2 - 2 * k, my + 49 * k, 20 * k, gw - 14 * k, on and L.WHITE or GREY, 0.5, on)
                    hit(gx, my + 42 * k, gw - 4 * k, 36 * k, function () q.pane, q.group, q.item, q.itop = true, i, 3, 1 end)
                end
                local items = S.items(m, S.GROUPS[q.group][1])
                q.item = math.max(1, math.min(q.item, 3 + #items))
                if q.item > 3 then q.itop = math.max(q.item - 3 - ITEMS + 1, math.min(q.itop, q.item - 3)) end
                q.itop = math.max(1, math.min(q.itop, math.max(1, #items - ITEMS + 1)))
                local itop, ih = my + 92 * k, 44 * k
                if #items == 0 then L.text(dl, 'Nothing in this group for this job.', px + pw / 2, itop + 60 * k, 22 * k, GREY, 0.5) end
                for i = q.itop, math.min(#items, q.itop + ITEMS - 1) do
                    local it, iy = items[i], itop + (i - q.itop) * ih
                    local up, down = S.is_sure('up ' .. s.id .. ' ' .. it.id), S.is_sure('down ' .. s.id .. ' ' .. it.id)
                    if q.pane and q.item == i + 3 then L.image(dl, 'glass/row_pick', px, iy, pw, ih - 4 * k, pulse(now)) end
                    local can = not S.why_not(s, it)
                    fit(dl, S.merit_name(it.name), px + 14 * k, iy + 8 * k, 23 * k, 250 * k, it.count >= it.max and L.GOLD or can and L.WHITE or GREY)
                    local pip = math.min(20 * k, 150 * k / math.max(1, it.max))
                    for p = 1, it.max do
                        local a, c = px + 280 * k + (p - 1) * pip, p <= it.count
                        dl:AddRectFilled({ a, iy + 14 * k }, { a + pip - 3 * k, iy + 26 * k }, c and L.rgba(1, 0.82, 0.34, 0.95) or L.rgba(0.16, 0.24, 0.40, 0.8), 2 * k)
                    end
                    L.text(dl, it.count .. '/' .. it.max, px + 440 * k, iy + 10 * k, 20 * k, L.SOFT)
                    L.text(dl, down and 'Lower it?' or up and ('Spend %d?'):format(it.cost) or it.count >= it.max and 'Full' or ('%d pt%s'):format(it.cost, it.cost == 1 and '' or 's'), px + pw - 88 * k, iy + 10 * k, 20 * k, (up or down) and L.YELLOW or GREY, 1)
                    L.text(dl, '-', px + pw - 56 * k, iy + 4 * k, 28 * k, it.count > 0 and (down and L.YELLOW or L.SOFT) or GREY, 0.5, true)
                    L.text(dl, '+', px + pw - 20 * k, iy + 4 * k, 28 * k, can and (up and L.YELLOW or L.WHITE) or GREY, 0.5, true)
                    hit(px, iy, pw - 76 * k, ih - 4 * k, function () q.pane, q.item = true, i + 3 end)
                    hit(px + pw - 74 * k, iy, 36 * k, ih - 4 * k, function () q.pane, q.item = true, i + 3; S.spend(m, it, true) end)
                    hit(px + pw - 38 * k, iy, 38 * k, ih - 4 * k, function () q.pane, q.item = true, i + 3; S.spend(m, it) end)
                end
                if q.itop > 1 then L.image(dl, 'glass/scroll_up', px + pw / 2 - 12 * k, itop - 14 * k, 24 * k, 14 * k) end
                if q.itop + ITEMS - 1 < #items then L.image(dl, 'glass/scroll_down', px + pw / 2 - 12 * k, itop + ITEMS * ih - 4 * k, 24 * k, 14 * k) end
            end
            if m.rec and not S.merits_count() then
                L.text(dl, 'These don\'t count right now: your squad fights with your merits.', px, y + h - 92 * k, 21 * k, L.YELLOW)
                L.text(dl, 'To change that, in the launcher: Rules > Squad > Squad perks.', px, y + h - 64 * k, 20 * k, L.SOFT)
            end
            end
        end
    end
    -- what the server said last, or how it works
    local note = S.note and now - S.note.at < 7 and S.note.text
    L.image(dl, 'glass/row_dark', x + w * 0.08, y + h + 14 * k, w * 0.84, 40 * k, 0.85)
    fit(dl, note or 'Directions: move.   Confirm: choose.   Cancel: back.' .. (q.row == #S.mates + 3 and '   Best between fights: they leave and come back.' or q.view == 1 and '   Spending a merit point takes two presses, and it is never given back.' or q.pick and q.pick.edit and '   Left and right: change a value.' or ''), sw / 2, y + h + 21 * k, 23 * k, w * 0.8, note and L.YELLOW or L.WHITE, 0.5)
    local _, click, wheel, mx, my = L.mouse('squad page', 0, 0, sw, sh)
    if E.type then click, wheel = false, 0 end      -- (a click elsewhere only ends the typing)
    if wheel ~= 0 and S.answered then
        local step = wheel > 0 and -1 or 1
        if mx < x + 616 * k then q.row = math.max(1, math.min(math.max(1, n), q.row + step)); q.pane, q.moved = false, now
        elseif q.row == n + 3 then W.wheel(q, step, my > (W.low or sh))
        elseif q.view > 1 then if S.mates[q.row] then V.wheel(S.mates[q.row], q, step) end
        elseif q.pane and q.item >= 3 then q.item = math.max(3, q.item + step) end
    end
    if click then
        if mx < x or mx > x + w or my < y - 46 * k or my > y + h + 60 * k then S.close()
        else for _, b in ipairs(hits) do if mx >= b[1] and mx < b[3] and my >= b[2] and my < b[4] then b[5](); break end end end
    end
    L.a = 1
end
vana.on('unload', function () S.close() end)
V.join(S); W.join(S)
return S
