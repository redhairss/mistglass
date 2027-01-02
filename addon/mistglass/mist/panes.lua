-- The game's other windows in glass: whatever a window shows (its words, item pictures, gauges, the cursor's row) is read
-- each frame and drawn our way, beside the menu it came from. The game's own window keeps running, unseen, behind it.
local L, Z = require('mist.lib'), require('mist.slots')
local SL, GV = require('mist.sell'), require('mist.give')
local P = { trouble = {}, on = false, hid = {}, up = {}, extra = {}, off = {} }
GV.bag = function () return P.up.inventor and P.up.inventor.w end
local WHITE = { 1, 1, 1 }
-- name = { column, place in it, title }. Column 1 stands against the menu, 2 beside that.
P.KNOWN = {
    persona = { 1, 1 }, level = { 1, 2 }, profile = { 2, 5 }, btlskill = { 2, 5 }, joblevel = { 2, 5 },
    inventor = { 1, 1, 'Items' }, bank = { 1, 1, 'Storage' }, furnitur = { 1, 1, 'Furniture' }, money = { 1, 3 }, iteminfo = { 1, 4 }, itmsort2 = { 2, 1, 'Sort' }, itmsortw = { 2, 1, 'Sort' },
    link6 = { 1, 1 }, link5 = { 1, 2, 'Linkshell' }, quest00 = { 1, 2 }, evitem = { 1, 2 }, comyn = { 3, 1 }, conquer1 = { 1, 1 }, conq6sta = { 1, 2 }, conq3pts = { 1, 3 }, mgcskill = { 2, 5 }, trdskill = { 2, 5 }, miss00 = { 1, 2 },
}
-- windows other people and shops open: only with 'npc' on
P.NPC = { query = { 4, 1 }, mogdoor = { 4, 1 }, gmtell = { 4, 1 }, shop = { 1, 1, 'Shop' }, auclist = { 1, 1, 'Auction House' }, itemctrl = { 2, 5 }, moneyctr = { 2, 5 }, handover = { 1, 0 }, trade = { 1, -1 }, gift = { 1, 0 }, post1 = { 1, 1 }, post2 = { 1, 2 }, delivery = { 1, 1 }, comment = { 1, 2 }, jobcselu = { 1, 2 }, merit1 = { 1, 1 }, merit2 = { 1, 2 }, merit3 = { 2, 2 }, raid1 = { 1, 1 }, raid2 = { 1, 2 } }
-- never drawn by us: things that aren't menus, the maps, and what another part of Mistglass draws
local NOT = { '^netstat', '^targetwi', '^gaugewin', '^casttime', '^subwindo', '^map', '^cnq', '^conq', '^scan', '^mcr', '^prty', '^party', '^log', '^fulllog', '^buff$', '^chat', '^input', '^inline', '^helpwind', '^titlewin', '^menuwind',
    '^socialme', '^playermo', '^equip', '^magic', '^mgc', '^magsel', '^abi', '^query', '^status', '^compass', '^string', '^delivery', '^post', '^shop', '^trade', '^loot', '^auc', '^gift', '^faq', '^inspect', '^ut_', '^vc' }
local function hide(name, on)
    if (P.hid[name] or false) == on then return end
    if pcall(vana.gameui[on and 'hide' or 'show'], name) then P.hid[name] = on or nil end
end
-- which windows are ours now, and the ones the game keeps (their items can't be read)
local function banned(n) if P.KNOWN[n] or P.NPC[n] then return true end for _, p in ipairs(NOT) do if n:find(p) then return true end end return false end
function P.set_npc(on)
    if P.npc == on then return end
    P.npc = on
    if P.on then for n in pairs(P.NPC) do hide(n, on and not P.off[n]) end end
end
function P.claim() if P.npc then for n in pairs(P.NPC) do hide(n, not P.off[n]) end end for n in pairs(P.extra) do if banned(n) then P.extra[n] = nil end end for n in pairs(P.KNOWN) do hide(n, not P.off[n]) end for n in pairs(P.extra) do hide(n, not P.off[n]) end P.on = true end
function P.release() for n in pairs(P.hid) do hide(n, false) end P.on, P.up = false, {} end
-- a window opened from our menus that nobody draws yet
function P.adopt(w, from)
    if not P.on or not from or P.KNOWN[w.name] or P.extra[w.name] or w.name:find('^fep') then return end
    for _, n in ipairs(NOT) do if w.name:find(n) then return end end
    local sw, sh = vana.ui.screen()
    if (w.w or 0) < 60 or (w.h or 0) < 24 or w.w > sw * 0.45 or w.h > sh * 0.6 or #(w.lines or {}) == 0 or (w.x or 0) < 0 then return end
    P.extra[w.name] = true
    hide(w.name, true)
    if P.learned then P.learned(w.name) end
end
local function utf8(s)
    local ok, u = pcall(vana.encoding.from_shift_jis, s or '')
    return ((ok and type(u) == 'string') and u or s or ''):gsub('[%z\1-\31]', ''):gsub('^%s+', ''):gsub('%s+$', '')
        :gsub('\239([\188\189])([\128-\191])', function (a, b)       -- full-width letters and brackets: the plain ones, which our lettering has
            local n = (a == '\189' and 64 or 0) + b:byte() - 128 + 32
            return n >= 33 and n <= 126 and string.char(n) or nil
        end)
end
local function number(t) return t:match('^[%d,%./%%%+%-]+$') ~= nil end
-- the words of a window in lines, letters printed one by one (its numbers) put together again
function P.words(w)
    local l, out = {}, {}
    for _, t in ipairs(w.lines or {}) do local s = utf8(t.text); if s ~= '' and s ~= ':' and not (s:find('^%+ ') and w.name:find('^itmsort')) then l[#l + 1] = { t = s, x = t.x, y = t.y, w = t.w or #s * 7, h = t.h or 14, color = t.color, num = number(s) } end end
    table.sort(l, function (a, b) if math.abs(a.y - b.y) > 0.5 then return a.y < b.y end return a.x < b.x end)
    for _, t in ipairs(l) do
        local home
        if t.num then
            for i = #out, math.max(1, #out - 12), -1 do
                local o = out[i]
                if o.num and math.abs(o.y - t.y) < 11 and (math.abs(o.y - t.y) < 3 or t.t == '/' or o.t:sub(-1) == '/' or t.y < w.y) and t.x >= o.x - 1 and t.x - (o.x + o.w) < 7 then home = o; break end
            end
        end
        if not home and w.name == 'conquer1' and #t.t == 1 and out[#out] and not out[#out].num and #out[#out].t < 8 and math.abs(out[#out].y - t.y) < 4 and t.x - out[#out].x - out[#out].w < 4 then home = out[#out] end   -- ("days", a letter at a time)
        local last = out[#out]
        if not home and w.name == 'auclist' and last and last.t:find('^%[') and not last.t:find('%]$') and math.abs(last.y - t.y) < 4 then home = last end   -- (how many are up for sale: "[2]")
        if home then home.t = home.t .. t.t; home.w = t.x + t.w - home.x
        else out[#out + 1] = { t = t.t, x = t.x, y = t.y, w = t.w, h = t.h, color = t.color, num = t.num } end
    end
    return out
end
-- an item's number from its name, out of what the player has
local names, named_at = {}, -99
local function item(name, soon)
    local now = os.clock()
    name = name:lower()
    if not names[name] and now - named_at > (soon and 0.5 or 2) then
        named_at = now
        for b = 0, 16 do
            local ok, bag = pcall(vana.game.container, b)
            for _, e in pairs(ok and type(bag) == 'table' and bag or {}) do
                local i = type(e) == 'table' and (e.id or 0) > 0 and e.id < 65535 and L.itemdata(e.id)
                if i then for _, n in ipairs({ i.name, i.log_name, i.log_plural }) do if n then names[n:lower()] = e.id end end end
            end
        end
    end
    return names[name]
end
Z.find = function (name) return item(utf8(name)) end
Z.know = function (id) local i = id and L.itemdata(id); for _, n in ipairs(i and { i.name, i.log_name } or {}) do names[n:lower()] = id end end
-- a shop's or the auction house's goods aren't in anyone's bag: every item's name, learned a few at a time while one is open
-- (and while something you just got isn't known by its name: loot.lua)
local scan, gaps, gap = 1, {}, 1
local function know(id, i) for _, n in ipairs({ i.name, i.log_name, i.log_plural }) do if n and n ~= '' and not names[n:lower()] then names[n:lower()] = id end end end
function P.number(name) return item(name, true) end
local function learn()
    if not (P.up.shop or P.up.auclist or P.names_wanted or P.names_asked) then return end
    if scan <= 30000 then                              -- VanaCore's own tables first: quick
        for id = scan, scan + 249 do
            local i = L.listed(id)
            if i then know(id, i) else gaps[#gaps + 1] = id end
        end
        scan = scan + 250
    else                                               -- then what isn't in them, from the game's files: a few each frame
        for n = gap, math.min(#gaps, gap + 11) do local i = L.itemdata(gaps[n], true); if i then know(gaps[n], i) end end
        gap = math.min(#gaps + 1, gap + 12)
        P.names_all = gap > #gaps
    end
end
local function tint(c, lit)
    local r, g, b = (c or ''):match('^#(%x%x)(%x%x)(%x%x)')
    if not r then return lit and L.WHITE or L.SOFT end
    r, g, b = tonumber(r, 16) / 255, tonumber(g, 16) / 255, tonumber(b, 16) / 255
    local top, low = math.max(r, g, b), math.min(r, g, b)
    if top - low < 0.16 then return top < 0.62 and L.GREY or lit and L.WHITE or L.SOFT end
    local up = 1 / math.max(top, 0.01)                          -- (a colour the game chose keeps its hue, brighter)
    return { 0.25 + 0.75 * r * up, 0.25 + 0.75 * g * up, 0.25 + 0.75 * b * up }
end
function P.read()
    P.up, P.focused = {}, false
    if not P.on then return end
    local ok, list = pcall(vana.gameui.windows)
    for _, n in ipairs(ok and type(list) == 'table' and list or {}) do
        local spec = not P.off[n] and (P.KNOWN[n] or P.npc and P.NPC[n] or P.extra[n] and { 0, 5 })
        if spec and not P.up[n] then
            hide(n, true)
            local good, w = pcall(vana.gameui.window, n)
            if good and w and w.x and w.y and w.w and w.h and not w.closing then
                if w.focused then P.focused = true end
                local was = P.born and P.born[n]
                P.born = P.born or {}
                if not was or os.clock() - was.seen > 0.2 then was = { at = os.clock() }; P.born[n] = was end
                was.seen = os.clock()
                if w.drawn ~= false then P.up[n] = { w = w, spec = spec, born = was.at, name = n } end
            end
        end
    end
    SL.off = P.sell == false; SL.see(ok and type(list) == 'table' and list or {}, P.up); GV.read(P.up, P.give == false)
    Z.read(P.up); learn()
    for n in pairs(P.trouble) do if not P.up[n] then P.trouble[n] = nil end end
end

-- the character's card: what the game's two small Status panels say, together
local STATS = { 'str', 'dex', 'vit', 'agi', 'int', 'mnd', 'chr' }
local function card(dl, x, y, w, k, st)
    local p, me = st.player or {}, st.party and st.party.members[1] or {}
    local job, sub = vana.gamedata.jobs[p.main_job or 0], vana.gamedata.jobs[p.sub_job or 0]
    local ry = y + 24 * k
    L.text(dl, me.name or '', x + 34 * k, ry, 33 * k, L.WHITE)
    L.text(dl, ('%s %d%s'):format(job and job.name or '', p.main_job_level or 0, sub and (p.sub_job_level or 0) > 0 and (' / %s %d'):format(sub.short or sub.name, p.sub_job_level) or ''), x + 34 * k, ry + 36 * k, 25 * k, L.GOLD)
    ry = ry + 74 * k
    for _, b in ipairs({ { 'HP', me.hp or 0, p.hp_max or me.hp_max or 0, 0.55, 1, 0.70 }, { 'MP', me.mp or 0, p.mp_max or 0, 0.55, 0.80, 1 }, { 'TP', me.tp or 0, 3000, 1, 0.82, 0.45 } }) do
        L.text(dl, b[1], x + 34 * k, ry, 25 * k, L.GOLD)
        L.text(dl, b[1] == 'TP' and tostring(b[2]) or b[2] .. ' / ' .. b[3], x + w - 34 * k, ry - 1 * k, 27 * k, L.WHITE, 1)
        L.image(dl, 'glass/line_empty', x + 34 * k, ry + 27 * k, w - 68 * k, 7 * k, 0.9)
        L.part(dl, 'glass/line_fill', x + 34 * k, ry + 27 * k, w - 68 * k, 7 * k, b[3] > 0 and b[2] / b[3] or 0, 1, b[4], b[5], b[6])
        ry = ry + 41 * k
    end
    ry = ry + 4 * k
    for i, n in ipairs(STATS) do
        local plus = (p.stat_modifiers or {})[n] or 0
        local cx, cy = x + 34 * k + ((i - 1) % 2) * (w - 68 * k) / 2, ry + math.floor((i - 1) / 2) * 31 * k
        L.text(dl, n:upper(), cx, cy + 2 * k, 23 * k, L.SOFT)
        local vw = L.text(dl, (p.stats or {})[n] or '-', cx + 56 * k, cy, 27 * k, L.WHITE)
        if plus ~= 0 then L.text(dl, ('%+d'):format(plus), cx + 62 * k + vw, cy + 3 * k, 22 * k, plus > 0 and { 0.50, 1, 0.62 } or L.RED) end
    end
    ry = ry + 4 * 31 * k + 6 * k
    L.three(dl, 'glass/line_gold', x + 34 * k, ry, w - 68 * k, 4 * k, 0.1, 6)
    for i, t in ipairs({ { 'Attack', p.attack }, { 'Defense', p.defense }, { 'EXP', p.exp and p.exp_needed and p.exp .. ' / ' .. p.exp_needed } }) do
        L.text(dl, t[1], x + 34 * k, ry + (i * 31 - 20) * k, 23 * k, L.SOFT); L.text(dl, t[2] or '-', x + w - 34 * k, ry + (i * 31 - 22) * k, 27 * k, L.WHITE, 1)
    end
end
local CARD_W, CARD_H = 330, 492

-- one window: its size here first, then the drawing
local PAD = 20
local WIDE = { shop = true, query = true, mogdoor = true, gmtell = true }
local SAYS = { BalanceofPower = 'Balance of Power', ConquestPoints = 'Conquest Points', RegionalControl = 'Regional Control' }
local function measure(u, k)
    if u.name == 'persona' then return CARD_W * k, CARD_H * k, 0 end
    if Z.IS[u.name] then return Z.measure(u, k) end
    local w = setmetatable({}, { __index = u.w })                   -- (what's changed below is ours, not the game's)
    u.w = w
    local sw, sh = vana.ui.screen()
    u.words = P.words(w)
    -- buttons side by side (Yes and No): each word goes in the middle of its button, and a question's two in the middle of it
    local side, x0, x1 = {}, nil, nil
    for _, r in ipairs(w.rows or {}) do for _, q in ipairs(w.rows) do
        if q ~= r and (r.text or '') ~= '' and (q.text or '') ~= '' and math.abs(q.y - r.y) < 4 and math.abs(q.x - r.x) > 8 then side[r.id] = true end
    end end
    if next(side) then
        local rows = {}
        for i, r in ipairs(w.rows) do
            rows[i] = { id = r.id, text = r.text, x = r.x, y = r.y, w = r.w, h = r.h, drawn = r.drawn, disabled = r.disabled, side = side[r.id] }
            if side[r.id] then
                x0, x1 = math.min(x0 or r.x, r.x), math.max(x1 or 0, r.x + r.w)
                for _, t in ipairs(u.words) do local cx = t.x + t.w / 2; if cx >= r.x - 4 and cx < r.x + r.w + 4 and math.abs(t.y + t.h / 2 - r.y - r.h / 2) < 9 then t.mid = rows[i] end end
            end
        end
        if u.name == 'comyn' then local dx = w.x + w.w / 2 - (x0 + x1) / 2; for _, r in ipairs(rows) do if r.side then r.x = r.x + dx end end end
        w.rows = rows
    end
    -- pictures of items with no name beside them can't be told apart from here: such a window stays the game's
    local blind = 0
    for _, p in ipairs(w.pictures or {}) do
        if (p.name or ''):find('itemslot') and p.w >= 30 then
            local named = false
            for _, t in ipairs(u.words) do local dx = t.x - (p.x + p.w); if not t.num and dx > -4 and dx < 40 and math.abs(t.y + t.h / 2 - p.y - p.h / 2) < p.h * 0.75 then named = true end end
            if not named then blind = blind + 1 end
        end
    end
    if blind > 1 then if P.keep then P.keep(u.name) end error('its items can\'t be read') end
    -- a heading in the window's own top line goes on our plaque
    u.title = u.spec[3]
    local head, above = 0, {}
    for i = #u.words, 1, -1 do local t = u.words[i]; if t.y + 8 < w.y then table.insert(above, 1, t); table.remove(u.words, i) end end
    if #above > 0 then local t = {}; for i, a in ipairs(above) do t[i] = a.t end; u.title = (u.title or '') .. '  ' .. table.concat(t) end
    local first = u.words[1]
    if first and first.y - w.y <= 6 and not first.num and #first.t < 24 and u.name ~= 'comyn' and #(w.rows or {}) ~= 1 then
        local alone = true
        for i = 2, #u.words do if math.abs(u.words[i].y - first.y) < 9 then alone = false end end
        for _, r in ipairs(w.rows or {}) do if first.y >= r.y - 2 and first.y < r.y + (r.h or 0) then alone = false end end
        if alone then u.title = first.t; table.remove(u.words, 1); head = first.h or 14 end
    end
    if SAYS[u.title or ''] then u.title = SAYS[u.title] end
    for _, t in ipairs(u.words) do t.t = SAYS[t.t] or t.t end
    if WIDE[u.name] then                                            -- (its buttons are narrower than what's written on them)
        local rows = {}
        for i, r in ipairs(w.rows or {}) do rows[i] = { id = r.id, text = r.text, x = r.x, y = r.y, w = w.x + w.w - r.x - 8, h = r.h, drawn = r.drawn, disabled = r.disabled } end
        w.rows = rows
    end
    if #(w.rows or {}) == 0 then                                    -- (a page of words can be longer than the game says its window is: craft skills, the profile)
        local foot = 0
        for _, t in ipairs(u.words) do foot = math.max(foot, t.y + (t.h or 14)) end
        if foot + 6 > w.y + w.h then w.h = foot + 6 - w.y end
    end
    u.head = head
    local s = math.min(2.3 * k / (w.scale or 1), (sh - 150 * k) / math.max(1, w.h - head))
    u.s = s
    u.foot = (u.name == 'shop' and SL.on or u.name == 'inventor' and GV.on) and SL.FOOT * k or nil      -- (selling: a line under the list says what is known of an item)
    return w.w * s + PAD * 2 * k, (w.h - head) * s + PAD * 1.6 * k + (u.foot or 0), head
end
local function pane(dl, u, x, y, pw, ph, k, o, st, mouse)
    local now, w, s, base = os.clock(), u.w, u.s, L.a
    local open = math.min(1, (now - u.born) / 0.14)
    L.a = base * open
    x = x - (1 - open) * 22 * k
    L.shadow(dl, x, y, pw, ph, k)
    L.frame(dl, 'glass/frame', x, y, pw, ph, 0.155, 0.16, 46 * k, nil, o.glass)
    if u.name == 'persona' then
        L.frame(dl, 'glass/frame', x, y, pw, ph, 0.155, 0.16, 46 * k, 0.078, 0)
        card(dl, x, y, pw, k, st); L.a = base; return
    end
    if u.title and u.title ~= '' then
        local tw = math.min(pw - 12 * k, math.max(L.width(u.title, 28 * k) + 100 * k, math.min(pw - 60 * k, 260 * k)))
        L.three(dl, 'glass/plaque', x + (pw - tw) / 2, y - 44 * k, tw, 60 * k, 0.23, 0.85)
        L.text(dl, u.title, x + pw / 2, y - 30 * k, 28 * k, L.WHITE, 0.5)
    end
    if Z.IS[u.name] then Z.draw(dl, u, x, y, pw, ph, k, mouse); L.a = base; return end
    local ox, oy = x + PAD * k - w.x * s, y + PAD * 0.8 * k - (w.y + u.head) * s
    local function at(px, py) return ox + px * s, oy + py * s end
    local size = math.min(29 * k, 14 * s)
    -- the row the cursor is on, and the one the mouse is over
    local lit, over, click
    if mouse and #(w.rows or {}) > 0 then
        local hover, hit, wheel, mx, my = L.mouse('pane ' .. u.name, x, y, pw, ph)
        if hover then
            for _, r in ipairs(w.rows) do
                local rx, ry = at(r.x, r.y)
                if r.drawn ~= false and mx >= rx and mx < rx + r.w * s and my >= ry and my < ry + r.h * s then over = r end
            end
            click = hit
            if wheel ~= 0 and w.focused then L.press(u.name, nil, wheel > 0 and 'up' or 'down') end
        end
    end
    for _, r in ipairs(w.rows or {}) do
        if r.id == w.cursor then                                 -- (the bar stands on the row's words: some windows' buttons are a little off them)
            local best, far
            for _, t in ipairs(u.words) do
                local d = math.abs(t.y + t.h / 2 - r.y - r.h / 2)
                if t.mid and t.mid.id == r.id then best, far = t, -1000
                elseif not t.num and t.x >= r.x - 12 and t.x < r.x + r.w and d < 18 then
                    if d < 7 then d = t.x - 10000 end                -- (on the row itself: its first word, not the small "G" at its end)
                    if not far or d < far then best, far = t, d end
                end
            end
            if best then r = { id = r.id, x = r.x, w = r.w, y = best.y - 1, h = 16, drawn = r.drawn, disabled = r.disabled, side = r.side, mid = best.y } end
        end
        local rx, ry = at(r.x, r.y)
        if r.id == w.cursor and (w.focused or u.name == 'inventor' or u.name == 'bank' or u.name == 'furnitur') then
            lit = r
            local bh = 16 * s + 6 * k
            local bx, bw, by = rx - 8 * k, r.w * s + 16 * k, ry + r.h * s / 2 - bh / 2
            if r.mid then local _, ty = at(r.x, r.mid); by = ty + size / 2 - bh / 2 end      -- (level with its words)
            if not r.side and r.w > w.w * 0.6 then bx, bw = x - 14 * k, pw + 28 * k end         -- a list: right across, as in the menus
            lit.bx, lit.cy = bx, by + bh / 2
            L.three(dl, 'glass/select', bx, by, bw, bh, 0.11, 1.38, w.focused and 0.92 + 0.08 * math.sin(now * 4) or 0.5)
        elseif r == over then L.image(dl, 'glass/row_pick', rx, ry, r.w * s, r.h * s, 0.55) end
    end
    if over and click and not (u.name == 'inventor' and GV.click(over)) and not over.disabled then L.press(u.name, over.id) end
    -- pictures: items, bullets and gauges; the game's own frames and buttons are left out
    for _, p in ipairs(w.pictures or {}) do
        local px, py = at(p.x, p.y)
        local n = (p.name or ''):gsub('%s+', ' ')
        if n:find('itemslot') then
            local best, far = nil, 99
            for _, t in ipairs(u.words) do
                local dx, dy = t.x - (p.x + p.w), math.abs(t.y + t.h / 2 - (p.y + p.h / 2))
                if not t.num and dx > -4 and dx < 40 and dy < p.h * 0.75 and dx + dy < far then best, far = t, dx + dy end
            end
            local z = p.h * s
            if p.w >= 30 then dl:AddRectFilled({ px, py }, { px + z, py + z }, L.rgba(0.01, 0.05, 0.11, 0.65), 5 * k) end
            local id = best and item(best.t)
            if not (id and L.item(dl, id, px, py, z)) and best then L.image(dl, 'menu/items', px, py, z, z, 0.55) end
        elseif n:find('gauge') then
            if p.w <= 10 and p.h >= 8 then
                if p.w == 8 then L.image(dl, 'glass/gem_ally', px, py - 1 * k, p.w * s, p.h * s * 1.15) end
            elseif p.h == 8 and p.w > 20 then L.image(dl, 'glass/line_empty', px, py + 2 * s, p.w * s, 5 * s, 0.9)
            end
        end
    end
    for _, p in ipairs(w.pictures or {}) do                         -- (what fills a gauge goes over it)
        if (p.name or ''):find('gauge') and p.h == 6 and p.w > 1 then local px, py = at(p.x, p.y); L.image(dl, 'glass/line_fill', px, py + 1 * s, p.w * s, 5 * s) end
    end
    for _, t in ipairs(u.words) do
        local tx, ty = at(t.x, t.y)
        local on = lit and t.y + t.h / 2 >= lit.y and t.y + t.h / 2 < lit.y + lit.h and t.x >= lit.x - 4 and t.x < lit.x + lit.w
        if t.mid then on = lit and lit.id == t.mid.id end
        local col = tint(t.color, on)
        for _, r in ipairs(w.rows or {}) do if r.disabled and t.y + t.h / 2 >= r.y and t.y + t.h / 2 < r.y + r.h and t.x >= r.x and t.x < r.x + r.w then col = L.GREY end end
        if u.foot and u.name == 'inventor' and not t.num then              -- (a trade with a squad mate: what can go to them, and what can't)
            local g = GV.says(item(t.t))
            if g then col = g == 'no' and L.GREY or on and L.WHITE or L.SOFT end
        end
        local text, z = t.t:gsub('\239\188\154', ':'):gsub('%?%(', '? ('), size
        if (text == 'G' or text:find('^%[%d+%]$')) and t.h < 12 then z, ty = size * 0.86, ty - 1 * k end   -- (level with its price)
        if t.mid then
            for _, r in ipairs(w.rows) do if r.id == t.mid.id then L.text(dl, text, at(r.x + r.w / 2, 0), ty, z, col, 0.5) end end
        elseif t.num then
            local small = t.h < 12 and size * 0.86 or size
            L.text(dl, text, tx + t.w * s, ty - 1 * k, small, on and L.WHITE or col, 1)
        else
            -- never into what stands to its right, nor out of the panel
            local room = x + pw - (u.foot and 48 or 14) * k - tx
            for _, q in ipairs(u.words) do if q ~= t and math.abs(q.y - t.y) < 6 and q.x > t.x then room = math.min(room, (q.x - t.x + (q.num and q.w * 0.3 or 0)) * s - 4 * k) end end
            local wide = L.width(text, z)
            if room > 20 * k and wide > room then z = math.max(z * 0.62, z * room / wide) end
            L.text(dl, text, tx, ty, z, col)
        end
    end
    if u.foot then                                                  -- selling: a mark for each row, and words for the one you are on
        local function on(r)
            local best
            for _, t in ipairs(u.words) do if not t.num and t.t:find('%a') and t.y + t.h / 2 >= r.y and t.y + t.h / 2 < r.y + r.h then best = best or t end end
            return best and item(best.t)
        end
        local now_on
        for _, r in ipairs(w.rows or {}) do
            local id = r.drawn ~= false and on(r)
            if id and u.name == 'shop' then local _, ry = at(r.x, r.y); SL.mark(dl, (SL.says(id)), x + pw - 30 * k, ry + r.h * s / 2 - 4 * k, 24 * k) end
            if id and r.id == w.cursor then now_on = id end
        end
        if now_on then SL.foot(dl, x, y + ph - u.foot - 4 * k, pw, k, now_on, u.name == 'inventor' and GV.says) end
    end
    if lit and w.focused then L.image(dl, 'ui/cursor_hand', math.max(3 * k, lit.bx - 44 * k) + math.sin(now * 5) * 3 * k, lit.cy - 17 * k, 50 * k, 34 * k) end
    L.a = base
end
-- a window we can't draw goes back to the game, by itself
-- (a window's words can come a moment after the window itself: it gets a second to become readable)
function P.fail(name, why)
    local now = os.clock()
    P.trouble[name] = P.trouble[name] or now
    if now - P.trouble[name] < 1 and not tostring(why):find('its items can') then return end
    P.off[name] = true; hide(name, false); vana.log('mistglass pane ' .. name .. ': ' .. tostring(why))
end
-- every window that's up, in columns to the right of x, their feet level with the menu's
-- a list with an item's description under it keeps room for the longest one (the game's go up to eight lines), so the list
-- stays where it is while you go through it
local LONGEST, LISTS = 136, { inventor = true, bank = true, furnitur = true, shop = true, auclist = true }
local room = { of = nil, seen = false }
local function spare(col, k)
    local list, info
    for _, u in ipairs(col) do if LISTS[u.name] then list = u elseif u.name == 'iteminfo' then info = u end end
    if not list then return 0 end
    local id = list.name .. ':' .. tostring(list.born)
    if room.of ~= id then room.of, room.seen = id, list.name == 'inventor' or list.name == 'bank' end
    room.seen = room.seen or info ~= nil
    if not room.seen then return 0 end
    local most = LONGEST * 2.3 * k + PAD * 1.6 * k + 50 * k         -- (its title too)
    return info and math.max(0, most - (info.ph or 0) - (info.gap or 0)) or most      -- (none now: an empty place in the bag)
end
function P.draw(dl, x, bottom, k, st, o, titled)
    local cols, sw, sh = { {}, {}, {}, {} }, vana.ui.screen()
    local status = P.up.persona ~= nil
    for n, u in pairs(P.up) do
        if not (n == 'level' and status) then
            local c = u.spec[1]
            if c == 1 and (n == 'inventor' or n == 'iteminfo') and (P.up.trade or P.up.gift or P.up.handover or P.up.delivery or P.up.post1) then c = 2 end
            -- storage and your bag side by side; what an item is stands under the list you're in
            local store = P.up.bank or P.up.furnitur
            if c == 1 and store and (n == 'inventor' or n == 'iteminfo' and P.up.inventor and P.up.inventor.w.focused) then c = 2 end
            if c == 0 then c = (status or P.up.inventor or P.up.bank) and 2 or 1 end
            cols[c][#cols[c] + 1] = u
        end
    end
    for c = 1, 2 do
        table.sort(cols[c], function (a, b) if a.spec[2] ~= b.spec[2] then return a.spec[2] < b.spec[2] end return a.name < b.name end)
        local wide, tall = 0, 0
        for _, u in ipairs(cols[c]) do
            local fine, pw, ph = pcall(measure, u, k)
            if not fine then P.fail(u.name, pw); pw, ph, u.bad = 0, 0, true end
            u.pw, u.ph = pw, ph
            if not u.title and titled and titled ~= '' and (u.w.focused or c == 2) and u.name ~= 'persona' then u.title = titled end
            u.gap = (u.title and u.title ~= '') and 50 * k or 8 * k
            wide, tall = math.max(wide, u.pw), tall + u.ph + u.gap
        end
        if #cols[c] > 0 then
            tall = tall + spare(cols[c], k)
            if x + wide > sw - 8 then x = math.max(8, sw - wide - 8) end
            local y = math.max(8, math.min(bottom - tall, sh - tall - 10 * k))
            for _, u in ipairs(cols[c]) do
                y = y + u.gap
                if not u.bad then local a = L.a; local fine, why = pcall(pane, dl, u, x, y, u.pw, u.ph, k, o, st, o.mouse); if fine then P.trouble[u.name] = nil else L.a = a; P.fail(u.name, why) end end
                y = y + u.ph
            end
            x = x + wide + 6 * k
        end
    end
    P.right = x
    for i, u in ipairs(cols[4]) do cols[3][#cols[3] + 1] = u; u.low = true end
    for _, u in ipairs(cols[3]) do                                  -- a question: in the middle, over everything; what you're asked by someone lower, under them
        local a = L.a
        local fine, why = pcall(function () local pw, ph = measure(u, k * 1.15); pane(dl, u, (sw - pw) / 2, u.low and math.min(sh * 0.60, sh - ph - 90 * k) or sh * 0.44 - ph / 2, pw, ph, k * 1.15, o, st, o.mouse) end)
        if fine then P.trouble[u.name] = nil else L.a = a; P.fail(u.name, why) end
    end
end
return P
