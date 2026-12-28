-- The game's own menus, drawn in glass: the command menu (main menu and Action Menu) and the help line.
-- The game's windows are hidden but still work: keys and pad go to them as ever, and clicks here are passed on.
local L = require('mist.lib')
local S = require('mist.list')
local P, X = require('mist.panes'), require('mist.macros')
local M = { up = {}, hid = {}, lost = {}, said = {}, told = {} }
M.WINDOWS = { 'menuwind', 'socialme', 'playermo' }
-- the menus those open that are plain lists of buttons: drawn against the main menu's right side. Others found while playing are added.
M.CHILDREN = { mgcmenu = 'Magic', cmbmenu = 'Synthesis', mcrmenu = 'Macros', mcres20 = 'Equipment Sets', mcresmn = 'Equipment Set', iuse = 'Item', sortyn = 'Sort', configwi = 'Config', commenu = 'Communication', missionm = 'Missions', statcom2 = 'Status', searchma = 'Search', region = 'Region Info', mogcont = 'Storage', bazaar = 'Bazaar', prty3 = 'Party',
    shopmain = 'Shop', auc1 = 'Auction House', auc2 = 'Auction House', aucweapo = 'Weapons', shopbuy = 'Buy This?', shopsell = 'Sell This?', mogpost = 'Delivery Box', storage = 'Storage', myroom = 'Moogle',
    mogext = 'Moogle', storage2 = 'Storage', itmstora = 'Storage', plnt1 = 'Gardening', plnt2 = 'Gardening', plnt3 = 'Gardening', plnt4 = 'Gardening', plnt5 = 'Gardening', plnt6 = 'Gardening',
    rmlo1 = 'Layout', rmlo2 = 'Layout', rmlo3 = 'Layout', rmlo4 = 'Layout', rmpost = 'Layout' }
local COMPLEX = { equip = true, inventor = true, itmsort2 = true, magic = true, joblevel = true, comyn = true, persona = true, iteminfo = true, money = true }

local ICONS = { { 'equip', 'equipment' }, { 'status', 'status' }, { 'magic', 'magic' }, { 'key item', 'keyitems' }, { 'item', 'items' }, { 'abilit', 'abilities' },
    { 'party', 'party' }, { 'trade', 'trade' }, { 'search', 'search' }, { 'check', 'search' }, { 'linkshell', 'linkshell' }, { 'synthesis', 'synthesis' },
    { 'region', 'region' }, { 'macro', 'macros' }, { 'map', 'map' }, { 'mission', 'missions' }, { 'quest', 'quests' }, { 'house', 'house' }, { 'bazaar', 'bazaar' },
    { 'config', 'config' }, { 'help', 'help' }, { 'communic', 'mail' }, { 'chat', 'mail' }, { 'tell', 'mail' }, { 'time', 'clock' }, { 'shut', 'exit' }, { 'log out', 'exit' }, { 'leave', 'exit' },
    { 'disengage', 'exit' }, { 'attack', 'attack' }, { 'weapon', 'attack' }, { 'skill', 'abilities' }, { 'switch', 'attack' }, { 'invite', 'party' }, { 'trust', 'party' } }
local function icon(text)
    text = text:lower()
    for _, i in ipairs(ICONS) do if text:find(i[1], 1, true) then return 'menu/' .. i[2] end end
end
local function utf8(s)
    local ok, u = pcall(vana.encoding.from_shift_jis, s or '')
    return ((ok and type(u) == 'string') and u or s or ''):gsub('[%z\1-\31]', ''):gsub('^%s+', ''):gsub('%s+$', '')
end
-- the game's own names for its commands. What's read back from the screen can have a letter wrong (the lit row's are drawn
-- differently), so it's matched to these; the main menu's buttons say their names themselves.
local COMMANDS = { 'Attack', 'Chat', 'Talk', 'Dig', 'Magic', 'Abilities', 'Trust', 'Items', 'Disengage', 'Call for Help', 'Trade', 'Invite', 'Dismiss', 'Treasure Pool', 'Treasure', 'Fish',
    'Search', 'Rook', 'Release', 'Dismount', 'Sprint', 'Join Party', 'Check', 'Switch Target', 'Request' }
local function letters(t) return (t:lower():gsub('[^%a]', '')) end
local function distance(a, b)
    local last = {}
    for j = 0, #b do last[j] = j end
    for i = 1, #a do
        local row = { [0] = i }
        for j = 1, #b do row[j] = math.min(last[j] + 1, row[j - 1] + 1, last[j - 1] + (a:byte(i) == b:byte(j) and 0 or 1)) end
        last = row
    end
    return last[#b]
end
function M.command(t)
    local k, best, d = letters(t), nil, 99
    if k == '' then return nil end
    for _, c in ipairs(COMMANDS) do
        local n = distance(k, letters(c))
        if n < d then best, d = c, n end
    end
    return d <= math.max(1, math.floor(#letters(best) / 3)) and best or nil
end
local NICE = { ['CombatSkl.'] = 'Combat Skills', ['MagicSkl.'] = 'Magic Skills', ['CraftSkl.'] = 'Craft Skills', ['Currencies2'] = 'Currencies 2', ['Edit Equip.Set'] = 'Edit Equipment Set', ['VanaCore'] = 'VanaCore', ['Ammo&Misc.'] = 'Ammo & Misc.' }
local function nice(t)
    if NICE[t] then return NICE[t] end
    t = t:gsub('^Mouse.Cam%.$', 'Mouse / Camera'):gsub('^Add.ons$', 'Add-ons')
    return (t:gsub('(%l)(%u)', '%1 %2'))
end
-- the equipment sets' list draws its names as pictures. The set under the cursor is told in words, its number in the title and
-- its name in the help line; the others' names come from the game's own files (es0.dat to es9.dat, twenty in each).
local sets = { base = 0, files = {}, live = {} }
local function words_of(name) local ok, w = pcall(vana.gameui.window, name); local t = ''; for _, l in ipairs(ok and w and w.lines or {}) do t = t .. utf8(l.text) end return t end
local function set_name(n)
    local page, now = math.floor((n - 1) / 20), os.clock()
    local f = sets.files[page]
    if not f or now - f.at > 1 then
        f = { at = now }; sets.files[page] = f
        local id = ((vana.game.party() or {}).members or {})[1]
        id = id and id.id or 0
        local h = id ~= 0 and (vana.paths.game or '') ~= '' and io.open(('%s\\USER\\%x\\es%d.dat'):format(vana.paths.game, id, page), 'rb')
        local d = h and h:read('*a')
        if h then h:close() end
        if d and #d == 1624 then for i = 0, 19 do f[i] = utf8(d:sub(25 + i * 80, 40 + i * 80):match('^[^%z]*')) end end
    end
    local s = sets.live[n] or f[(n - 1) % 20]
    return s and s ~= '' and s or ('Set%03d'):format(n)
end
function M.sets(w)
    local n, at, now = tonumber(words_of('titlewin'):match('#%s*(%d+)')), tonumber(w.cursor) or 1, os.clock()
    if not sets.seen or now - sets.seen > 0.5 then sets.live, sets.files = {}, {} end      -- (opened again: names can have changed)
    sets.seen = now
    if n and at >= 1 and at <= 20 and (n - at) % 20 == 0 then                -- (a moment behind the cursor otherwise)
        sets.base = n - at
        local s = words_of('helpwind')
        if sets.last == n .. s and s ~= '' and #s <= 16 then sets.live[n] = s end      -- (the same twice: both lines have caught up)
        sets.last = n .. s
    end
    local out = {}
    for _, r in ipairs(w.rows or {}) do if r.id <= 20 then out[#out + 1] = { id = r.id, text = ('%d  %s'):format(sets.base + r.id, set_name(sets.base + r.id)), x = r.x, y = r.y, w = r.w, cursor = r.id == w.cursor, disabled = r.disabled } end end
    return out
end
-- the window's rows in the order they stand on the screen, as { id, text, cursor, disabled }
function M.rows(w)
    if w.name == 'mcres20' then return M.sets(w) end
    local out, lines = {}, {}
    for _, l in ipairs(w.lines or {}) do local t = utf8(l.text); if t ~= '' then lines[#lines + 1] = { t = t, x = l.x, y = l.y, mid = l.y + (l.h or 0) / 2, used = false } end end
    table.sort(lines, function (a, b) return a.x < b.x end)
    for _, r in ipairs(w.rows or {}) do
        local written = ''
        for _, l in ipairs(lines) do
            if l.mid >= r.y and l.mid <= r.y + r.h and l.x >= r.x - 6 and l.x <= r.x + r.w then written = written .. (written ~= '' and ' ' or '') .. l.t; l.used = true end
        end
        -- what the game wrote there wins: the Action Menu's buttons keep fixed names ("Chat") whatever stands on them ("Attack")
        local label, text = utf8(r.text), nil
        if w.name == 'playermo' then
            text = written ~= '' and (M.command(written) or written) or ''
            local was = M.said[r.id]                      -- (its letters can be gone for a moment as it's chosen)
            if text ~= '' then M.said[r.id] = { text = text, at = os.clock() } elseif was and os.clock() - was.at < 0.4 then text, written = was.text, was.text end
        else text = label ~= '' and nice(label) or written end
        if text ~= '' and (r.drawn or written ~= '' or (w.name == 'menuwind' and (r.id == 12 or r.id == 27))) then
            out[#out + 1] = { id = r.id, text = text, x = r.x, y = r.y, w = r.w, cursor = r.id == w.cursor, disabled = r.disabled }
        end
    end
    if #out == 0 then                        -- buttons that don't say where they are: the words themselves, line by line
        table.sort(lines, function (a, b) return a.y < b.y end)
        for _, l in ipairs(lines) do
            local last = out[#out]
            if last and math.abs(last.y - l.y) < 5 then last.text = last.text .. ' ' .. l.t
            else out[#out + 1] = { text = l.t, x = 0, y = l.y, w = 1 } end
        end
        for n, r in ipairs(out) do r.id = n; r.cursor = n == w.cursor end
    end
    table.sort(out, function (a, b)          -- column by column, top to bottom: the way the cursor goes
        if math.abs(a.x - b.x) > math.max(20, a.w * 0.6) then return a.x < b.x end
        if a.y ~= b.y then return a.y < b.y end
        return a.id < b.id
    end)
    return out
end
-- what a window looks like, into VanaCore's log once: for finding out why one can't be drawn
function M.describe(w, why)
    if M.told[w.name .. why] then return end
    M.told[w.name .. why] = true
    local t = { ('mistglass menu %s (%s): at %d,%d %dx%d cursor %s count %s drawn %s focused %s'):format(w.name, why, w.x or 0, w.y or 0, w.w or 0, w.h or 0,
        tostring(w.cursor), tostring(w.count), tostring(w.drawn), tostring(w.focused)) }
    for i, r in ipairs(w.rows or {}) do if i <= 60 then t[#t + 1] = ('row %s "%s" %d,%d %dx%d%s%s'):format(tostring(r.id), utf8(r.text), r.x or 0, r.y or 0, r.w or 0, r.h or 0, r.drawn and ' drawn' or '', r.disabled and ' off' or '') end end
    for i, l in ipairs(w.lines or {}) do if i <= 80 then t[#t + 1] = ('line "%s" %d,%d'):format(utf8(l.text), l.x or 0, l.y or 0) end end
    for i, p in ipairs(w.pictures or {}) do if i <= 40 then t[#t + 1] = ('picture "%s" %d,%d %dx%d'):format(utf8(p.name), p.x or 0, p.y or 0, p.w or 0, p.h or 0) end end
    vana.log(table.concat(t, ' | '))
end
-- the game's other menus, as they're opened: each one's layout into the log once, for drawing them in glass later
local SKIP = { helpwind = true, titlewin = true, menuwind = true, socialme = true, playermo = true, chat = true }
local study = { next = 0, seen = {} }
function M.study()
    local now = os.clock()
    if now < study.next then return end
    study.next = now + 0.05
    local ok, names = pcall(vana.gameui.windows)
    if not ok or type(names) ~= 'table' then return end
    for _, n in ipairs(names) do
        if not SKIP[n] and not n:find('^chat') and not n:find('^log') and not n:find('^input') then
            local s = study.seen[n]
            if not s then s = { at = now }; study.seen[n] = s end
            if not s.done then
                local good, w = pcall(vana.gameui.window, n)
                if good and w and w.drawn and not w.closing and (#(w.lines or {}) > 0 or now - s.at > 2) and now - s.at > 0.25 then s.done = true; M.describe(w, 'layout'); M.adopt(w); if not M.CHILDREN[n] then P.adopt(w, M.root) end end
            end
        end
    end
end
local function set_hidden(name, on)
    if (M.hid[name] or false) == on then return end
    local ok = pcall(vana.gameui[on and 'hide' or 'show'], name)
    if ok then M.hid[name] = on end
end
local all                                          -- (the windows' names, once they're hidden)
function M.release() S.release(); for n in pairs(M.hid) do set_hidden(n, false) end; all = nil; M.up, M.root, M.said = {}, nil, {} end
-- the windows we draw: the three commands' and their children, each hidden as soon as it's known
function M.names()
    if not all then all = {}; for _, n in ipairs(M.WINDOWS) do all[#all + 1] = n; set_hidden(n, true) end; for n in pairs(M.CHILDREN) do all[#all + 1] = n; set_hidden(n, M.children_on) end end
    return all
end
-- a window seen for the first time under the main menu: a plain list of named buttons joins the children
function M.adopt(w)
    if M.CHILDREN[w.name] or COMPLEX[w.name] or not M.root or not w.focused or (w.count or 0) < 2 then return end
    local named, rows = 0, {}
    for _, r in ipairs(w.rows or {}) do
        if utf8(r.text) ~= '' then named = named + 1; rows[letters(utf8(r.text))] = true; if (r.h or 0) > 24 or r.id > w.count then return end end
    end
    if named < 2 or named < w.count - 1 then return end
    for _, l in ipairs(w.lines or {}) do                 -- anything else written in it: not a plain list, the game keeps it
        local t, ok = letters(utf8(l.text)), false
        for k in pairs(rows) do if t == '' or distance(t, k) <= 2 then ok = true end end
        if not ok then return end
    end
    M.CHILDREN[w.name], all = M.root.title or 'Menu', nil
    if M.learned then M.learned(w.name, M.CHILDREN[w.name]) end      -- (kept: next time it's hidden before it's drawn)
    M.describe(w, 'adopted')
end
-- the menus as they are this frame. A window is hidden only once its rows can be read, and handed back if they can't.
function M.read()
    local now = os.clock()
    for _, name in ipairs(M.names()) do
        local ok, w = pcall(vana.gameui.window, name)
        if not ok or not w or w.closing then
            M.up[name], M.lost[name] = nil, nil
            if name == 'playermo' and not (ok and w) then M.said = {} end
        elseif w.drawn ~= false then
            local rows = M.rows(w)
            if #rows > 0 then
                M.describe(w, 'read')
                M.up[name] = { name = name, rows = rows, focused = w.focused ~= false, born = M.up[name] and M.up[name].born or (M.root and M.root.name == name and 0) or now }   -- (back from what it opened: it never left, so it doesn't slide in again)
                M.lost[name] = nil
                set_hidden(name, M.CHILDREN[name] == nil or M.children_on)
            else
                M.lost[name] = M.lost[name] or now
                if now - M.lost[name] > 0.4 then
                    M.describe(w, 'no rows'); M.up[name] = nil
                    if M.hid[name] then
                        set_hidden(name, false)
                    end
                end
            end
        end
    end
end
local SAMPLE = { name = 'sample', title = 'Commands', focused = true, rows = {} }
for i, t in ipairs({ 'Attack', 'Magic', 'Abilities', 'Items', 'Trade', 'Check' }) do SAMPLE.rows[i] = { id = i, text = t, cursor = i == 1 } end

-- one menu in glass. m: name, rows, title, focused; bottom = where its foot stands; still = it waits behind another
local function panel(dl, m, x, y, bottom, w, k, o, editing, still)
    local now, rh = os.clock(), 42 * k
    local _, sh = vana.ui.screen()
    local head = o.header and 50 * k or 0
    local fit = math.max(3, math.floor(((still == nil and m.child) and (sh - 100 * k) or (bottom - y - head - 44 * k)) / rh))
    local n, at = #m.rows, 1
    for i, r in ipairs(m.rows) do if r.cursor then at = i end end
    local first = 1
    if n > fit then first = math.max(1, math.min(n - fit + 1, at - math.floor(fit / 2))) end
    local count = math.min(n, fit)
    local ph = count * rh + 44 * k
    local base = L.a
    local open = (m == SAMPLE or still) and 1 or math.min(1, (now - (m.born or 0)) / 0.14)
    L.a = base * open * (still and 0.72 or 1)
    x = x - (1 - open) * 22 * k
    local top = math.min(math.max(bottom - ph, 0), sh - ph)
    if m.child then top = math.min(math.max(bottom - ph, 60 * k), sh - ph - 12 * k) end
    L.shadow(dl, x, top, w, ph, k)
    L.frame(dl, 'glass/frame', x, top, w, ph, 0.155, 0.16, 46 * k, 0.078, o.glass)
    if o.header then
        L.three(dl, 'glass/plaque', x + 24 * k, top - 44 * k, w - 48 * k, 60 * k, 0.23, 0.85)
        L.text(dl, m.title or 'Menu', x + w / 2, top - 30 * k, 28 * k, L.WHITE, 0.5)
    end
    local hover, click, _, _, my = false, false, 0, 0, 0
    if o.mouse and not editing and not still then hover, click, _, _, my = L.mouse('menu', x, top + 22 * k, w, count * rh) end
    local rows_y = top + 22 * k
    -- the selection bar glides to the cursor's row
    local sy = rows_y + L.ease('menu' .. m.name, at - first, 22) * rh
    -- (its points stay inside where another panel stands against this one)
    local beside = m.child and M.root
    local l, r_ = beside and 6 * k or 36 * k, (beside or still) and 6 * k or 36 * k
    if still then l = r_ end
    L.three(dl, 'glass/select', x - l, sy - 4 * k, w + l + r_, rh + 8 * k, 0.11, 1.38, 0.92 + 0.08 * math.sin(now * 4))
    for i = first, first + count - 1 do
        local r = m.rows[i]
        local ry = rows_y + (i - first) * rh
        if hover and my >= ry and my < ry + rh then
            if not r.cursor then L.image(dl, 'glass/row_pick', x + 14 * k, ry, w - 28 * k, rh, 0.55) end
            if click and not r.disabled then L.press(m.name, r.id) end
        end
        local tx, pic = x + 40 * k, o.icons and (icon(r.text) or 'glass/gem_ally')
        if pic then
            local small = pic == 'glass/gem_ally'
            L.image(dl, pic, x + (small and 43 or 36) * k, ry + (small and 9 or 4) * k, (small and 20 or 34) * k, (small and 24 or 34) * k, r.disabled and 0.4 or 1)
            tx = x + 82 * k
        end
        L.text(dl, r.text, tx, ry + 5.5 * k, 31 * k, r.disabled and L.GREY or r.cursor and L.WHITE or L.SOFT)
    end
    if not still then L.image(dl, 'ui/cursor_hand', math.max(3 * k, x - (beside and 44 or 74) * k) + math.sin(now * 5) * 3 * k, sy + 4 * k, 50 * k, 34 * k) end
    if first > 1 then L.image(dl, 'glass/scroll_up', x + w / 2 - 11 * k, top + 8 * k, 22 * k, 13 * k) end
    if first + count - 1 < n then L.image(dl, 'glass/scroll_down', x + w / 2 - 11 * k, top + ph - 21 * k, 22 * k, 13 * k) end
    if not still and (m.name == 'menuwind' or m.name == 'socialme') then
        L.image(dl, 'ui/arrow_left', x - 13 * k, top + ph / 2 - 15 * k, 25 * k, 30 * k); L.image(dl, 'ui/arrow_right', x + w - 12 * k, top + ph / 2 - 15 * k, 25 * k, 30 * k)
    end
    L.a = base
end
local function copy(m) local t = { name = m.name, title = m.title, rows = {} }; for i, r in ipairs(m.rows) do t.rows[i] = { id = r.id, text = r.text, cursor = r.cursor, disabled = r.disabled } end; return t end
M.GAP = 6                                         -- between a menu and what it opened: they stand side by side

local LATE = { iuse = true, sortyn = true }
function M.draw_late(dl, x, y, bottom, k, o)
    local m = M.late
    if not m then return end
    local widest, sw = 0, vana.ui.screen()
    for _, r in ipairs(m.rows) do widest = math.max(widest, L.width(r.text, 31 * k)) end
    local cw = math.max(290 * k, math.min(520 * k, widest + 124 * k))
    panel(dl, m, math.max(8, math.min(x, sw - cw - 12 * k)), y, bottom, cw, k, o)
end
function M.draw(dl, x, y, k, st, o, w, h, editing)
    M.children_on = o.children ~= false
    M.edge, M.picked, M.late = nil, nil, nil       -- where the next window stands, and what was chosen to open it
    local waits = P.focused or X.open ~= nil
    local function chosen(m) for _, r in ipairs(m.rows) do if r.cursor then return r.text end end end
    M.read()
    local now, main, child = os.clock(), nil, nil
    for _, name in ipairs({ 'playermo', 'socialme', 'menuwind' }) do   -- the one the keys go to, else the one on top
        local u = M.up[name]
        if u and (not main or (u.focused and not main.focused)) then main = u end
    end
    if M.children_on then
        for name, title in pairs(M.CHILDREN) do
            local u = M.up[name]
            if u and (not child or u.focused) then child = u; u.title, u.child = title, true end
        end
    end
    if main then
        local job = st.player and vana.gamedata.jobs[st.player.main_job]
        main.title = main.name == 'playermo' and (job and job.name or 'Commands') or 'Menu'
        if main.focused and not child then M.root, M.root_at = copy(main), now end
    end
    S.again(main, o)
    S.follow(main, o)
    -- the main menu closes or waits while what it opened is up: it's kept on the left as it was left
    local others = false
    if M.root and not main and not child then
        local ok, names = pcall(vana.gameui.windows)
        for _, n in ipairs(ok and type(names) == 'table' and names or {}) do     -- (another of the game's windows has the keys)
            if not SKIP[n] then local good, v = pcall(vana.gameui.window, n); if good and v and v.focused and not v.closing then others = v end end
        end
    end
    if child or others then M.root_at = now end
    if not main and not child and M.root and now - (M.root_at or 0) > 0.3 then M.root = nil end
    local bottom = y + h
    if child and LATE[child.name] and (P.up.inventor or P.up.bank) then      -- what to do with an item: right of the bag, which stays where it is
        M.edge, M.late = x, child
        if M.root then panel(dl, M.root, x, y, bottom, w, k, o, editing, true); M.edge, M.picked = x + w + M.GAP * k, chosen(M.root) end
        return
    end
    if child then
        local widest = 0
        for _, r in ipairs(child.rows) do widest = math.max(widest, L.width(r.text, 31 * k)) end
        local cw, left = math.max(290 * k, math.min(520 * k, widest + 124 * k)), x
        local sw = vana.ui.screen()
        if M.root then
            panel(dl, M.root, x, y, bottom, w, k, o, editing, true)
            left = x + w + M.GAP * k
            if left + cw + 36 * k > sw then left = x - cw - M.GAP * k end
        end
        panel(dl, child, left, y, bottom, cw, k, o, editing, waits and true or nil)
        M.edge, M.picked = left + cw + M.GAP * k, chosen(child)
        return
    end
    if S.pending then M.root = nil; return end                      -- (used: the menu is on its way out)
    if not main and M.root and not editing and M.root.name ~= 'playermo' then
        -- between two menus, or behind one of the game's own: it waits where it was, and fades if nothing came of it
        local sw, sh = vana.ui.screen()
        local big = others and (others.w or 0) > sw * 0.6 and (others.h or 0) > sh * 0.6         -- (the map: the whole screen is its own)
        if not big then
            local a = L.a
            L.a = a * (others and 1 or math.max(0, 1 - (now - M.root_at) / 0.3))
            panel(dl, M.root, x, y, bottom, w, k, o, editing, true)
            L.a = a
            M.edge, M.picked = x + w + M.GAP * k, chosen(M.root)
        end
        return
    end
    main = main or (editing and SAMPLE)
    if not main then return end
    local picked = S.open and S.open.host == main.name and S.open.row     -- (its list is open: the bar stays on what was chosen)
    if picked then for _, r in ipairs(main.rows) do r.cursor = r.id == picked end end
    panel(dl, main, x, y, bottom, w, k, o, editing, (picked or (waits and not main.focused)) and true or nil)
    M.edge, M.picked = x + w + M.GAP * k, chosen(main)
    if picked then S.draw(dl, x + w + M.GAP * k, bottom, k, st, o, x) end
end

-- the help line: FF12's gold "?" and one line of words
local function words(name)
    local ok, w = pcall(vana.gameui.window, name)
    if not ok or not w or w.closing then return nil end
    local lines = {}
    for _, l in ipairs(w.lines or {}) do lines[#lines + 1] = l end
    table.sort(lines, function (a, b) if math.abs(a.y - b.y) > 4 then return a.y < b.y end return a.x < b.x end)
    local t = {}
    for _, l in ipairs(lines) do local s = utf8(l.text); if s ~= '' then t[#t + 1] = s end end
    return #t > 0 and table.concat(t, ' ') or nil
end
function M.draw_help(dl, x, y, k, st, o, w, h, editing)
    local s = X.help() or S.help(st) or words('helpwind') or words('titlewin') or (editing and 'Attack with weapon in hand.')
    if not s then return end
    L.image(dl, 'glass/row_dark', x - w * 0.22, y, w * 1.22, h, 0.8)
    L.image(dl, 'ui/badge_help', x + 4 * k, y + 5 * k, 37 * k, 38 * k)
    local size = 32 * k
    local long = L.width(s, size)
    if long > w - 60 * k then size = math.max(18 * k, size * (w - 60 * k) / long) end
    L.text(dl, s, x + 52 * k, y + h / 2 - size * 0.58, size, L.WHITE)
end
return M
