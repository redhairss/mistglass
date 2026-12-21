-- The auction house in one window: every item with a search, what it last sold for, bidding, selling from your bag, and what
-- you have up. It opens in place of the game's own when you talk to a counter (or with /mist ah).
-- The idea is CatsEyeXI's auction house add-on by Carver; this one is written anew. What it says to the server is what the
-- game's own window says: packet 0x04E out, 0x04C back, and the search server for stock and past sales (mist/ahnet.lua).
local imgui, bit = require('imgui'), require('bit')
local L, S, N = require('mist.lib'), require('mist.list'), require('mist.ahnet')
local A = { open = nil, stock = {}, asked = {}, sales = {}, mine = {}, known = {}, cats = {}, scan = 1 }
local MOST = 999999999
local held                                                       -- the arrow being held down
local GROUPS = {
    { 'Weapons', { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 62 } }, { 'Armor', { 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26 } }, { 'Scrolls', { 28, 29, 30, 31, 32, 45, 60 } },
    { 'Medicines', { 33 } }, { 'Food', { 52, 53, 54, 55, 56, 57, 58, 59, 51 } }, { 'Materials', { 38, 39, 40, 41, 42, 43, 44, 63, 50 } }, { 'Crystals', { 35 } }, { 'Furnishings', { 34 } },
    { 'Others', { 46, 64, 65, 36, 37, 47, 48, 49, 61 } } }
local NAMES = { 'Hand-to-Hand', 'Daggers', 'Swords', 'Great Swords', 'Axes', 'Great Axes', 'Scythes', 'Polearms', 'Katana', 'Great Katana', 'Clubs', 'Staves', 'Ranged', 'Instruments', 'Ammo & Misc.', 'Shields', 'Head', 'Body',
    'Hands', 'Legs', 'Feet', 'Neck', 'Waist', 'Earrings', 'Rings', 'Back', [28] = 'White Magic', [29] = 'Black Magic', [30] = 'Summoning', [31] = 'Ninjutsu', [32] = 'Songs', [33] = 'Medicines', [34] = 'Furnishings', [35] = 'Crystals',
    [36] = 'Cards', [37] = 'Cursed Items', [38] = 'Smithing', [39] = 'Goldsmithing', [40] = 'Clothcraft', [41] = 'Leathercraft', [42] = 'Bonecraft', [43] = 'Woodworking', [44] = 'Alchemy', [45] = 'Geomancy', [46] = 'Misc.', [47] = 'Fishing Gear',
    [48] = 'Pet Items', [49] = 'Ninja Tools', [50] = 'Beast-made', [51] = 'Fish', [52] = 'Meat & Eggs', [53] = 'Seafood', [54] = 'Vegetables', [55] = 'Soups', [56] = 'Breads & Rice', [57] = 'Sweets', [58] = 'Drinks', [59] = 'Ingredients',
    [60] = 'Dice', [61] = 'Automaton', [62] = 'Grips', [63] = 'Alchemy 2', [64] = 'Misc. 2', [65] = 'Misc. 3' }
local function item(id) return id and vana.gamedata.items[id] end
local function name(id) local i = item(id); return i and i.name or 'Item ' .. tostring(id) end
local function gil(n) return (tostring(math.floor(n or 0)):reverse():gsub('(%d%d%d)', '%1,'):reverse():gsub('^,', '')) end
local function fit(s, size, w) s = tostring(s); if L.width(s, size) <= w then return s end while #s > 1 and L.width(s .. '..', size) > w do s = s:sub(1, -2) end return s .. '..' end
local function note(q, t, bad) q.note, q.note_at, q.note_bad = t, os.clock(), bad end

-- what the house sells, from the game's own item list: learned a little each frame while the window is open
local function learn()
    if A.scan > 30000 then return end
    for id = A.scan, math.min(30000, A.scan + 999) do
        local ok, i = pcall(item, id)
        if ok and i and NAMES[i.ah or 0] and (i.name or '') ~= '' and not A.known[id] then
            local no = false
            for _, f in ipairs(i.flag_names or {}) do if f == 'noauction' then no = true end end
            if not no then A.known[id] = i.ah; A.cats[i.ah] = A.cats[i.ah] or {}; table.insert(A.cats[i.ah], id) end
        end
    end
    A.scan = A.scan + 1000
    if A.open then A.open.stale = true end
end
-- how many are up: asked by category, as the game does, and again once it's a minute and a half old
local function ask(cat)
    local a = A.asked[cat]
    if not cat or (a and (a.waiting or os.clock() - a.at < 90)) then return end
    A.asked[cat] = { waiting = true, at = os.clock(), known = a and a.known }
    N.list(cat, function (rows)
        A.asked[cat] = { at = os.clock() - (rows and 0 or 80), known = rows ~= nil or a and a.known }
        if not rows then if A.open then A.open.offline = true end return end
        local list = {}
        for _, r in ipairs(rows) do if item(r.id) then A.stock[r.id] = r; A.known[r.id] = cat; list[#list + 1] = r.id end end
        if #list > 0 then A.cats[cat] = list end                    -- (its own answer is the last word on what it sells)
        if A.open then A.open.stale, A.open.offline = true, nil end
    end)
end
local function key(id, stack) return id .. (stack and 's' or '') end
local function past(id, stack)
    local s = A.sales[key(id, stack)]
    if s and (s.waiting or os.clock() - s.at < 60) then return s end
    s = { waiting = true, at = os.clock(), rows = s and s.rows }
    A.sales[key(id, stack)] = s
    N.sales(id, stack, function (rows)
        s.waiting, s.at, s.failed = nil, os.clock() - (rows and 0 or 50), rows == nil
        if rows then
            s.rows = rows
            local p = {}; for i, r in ipairs(rows) do p[i] = r.price end; table.sort(p)
            s.low, s.high, s.mid = p[1], p[#p], #p > 0 and math.floor((p[math.ceil(#p / 2)] + p[math.floor(#p / 2) + 1]) / 2 + 0.5) or nil
        end
        local q = A.open
        if q and q.id == id and q.stack == stack and q.price[1] == '' and rows and rows[1] then q.price[1] = tostring(rows[1].price) end
    end)
    return s
end

-- talking to the house
local function put(b, at, v, n) for i = 0, n - 1 do b[at + i] = math.floor(v / 256 ^ i) % 256 end end
local function send(cmd, slot, fields)
    local b, t = {}, {}
    b[4], b[5] = cmd, slot or 255
    for _, f in ipairs(fields or {}) do put(b, f[1], f[2], f[3]) end
    for i = 0, 59 do t[i + 1] = string.char(b[i] or 0) end
    vana.packets.inject(false, 0x04E, table.concat(t))
end
local function wait(q, kind, more) more = more or {}; more.kind, more.at = kind, os.clock(); q.wait = more end
local function price(q) return tonumber((q.price[1]:gsub('%D', ''))) or 0 end
local function bag()
    local ok, b = pcall(vana.game.container, 0)
    local t, money = {}, 0
    for i, e in pairs(ok and type(b) == 'table' and b or {}) do
        if type(i) == 'number' and type(e) == 'table' and (e.id or 0) > 0 then
            if e.id == 65535 then money = e.count or 0
            else
                local why, it = nil, item(e.id)
                if not it or not NAMES[it.ah or 0] then why = 'Not sold here' end
                for _, f in ipairs(it and it.flag_names or {}) do if f == 'noauction' or f == 'ex' then why = 'Not sold here' end end
                if (e.price or 0) > 0 then why = why or 'In your bazaar' elseif (e.flags or 0) ~= 0 then why = why or 'In use' end
                t[#t + 1] = { id = e.id, slot = e.index or i, count = e.count or 1, why = why }
            end
        end
    end
    table.sort(t, function (a, b2) if (a.why == nil) ~= (b2.why == nil) then return a.why == nil end return a.slot < b2.slot end)
    return t, money
end
-- your listings: this server shows six at a time, the next six each time it's asked, at most every second and a half
local function look(q) A.sweep = { pages = {}, want = q and q.want }; A.page = nil end
local function sweep()
    local s, now = A.sweep, os.clock()
    if not s then return end
    if s.sent and not s.full and now - s.sent > 0.6 then
        if A.page and #A.page.rows >= A.page.n or now - s.sent > 2.5 then
            s.full = true
            local p = A.page or { no = 1, n = 0, rows = {}, slots = {}, only = true }
            A.page = p
            s.pages[p.no] = p.rows
            if p.only or p.n < 6 then s.last = p.no end
            local w = s.want
            if w then
                for slot, r in pairs(p.slots) do if r.id == w.id and r.stack == w.stack and r.price == w.price then
                    A.sweep = nil; send(0x0C, slot); if A.open then wait(A.open, 'down', { slot = slot, row = w }) end; return
                end end
            end
            local all = s.last ~= nil
            for i = 1, s.last or 0 do if not s.pages[i] then all = false end end
            s.steps = (s.steps or 0) + 1
            if all or s.steps > 40 then
                A.mine, A.read = {}, now
                for i = 1, s.last or 0 do for _, r in ipairs(s.pages[i] or {}) do A.mine[#A.mine + 1] = r end end
                A.sweep = nil
                if A.open then A.open.stale = true; if w then note(A.open, 'That one isn\'t up any more. It may just have sold.', true); A.open.wait = nil end end
                return
            end
        end
    end
    if (not s.sent or s.full) and now - (A.info_at or -9) > 1.7 then s.sent, s.full, A.page, A.info_at = now, nil, nil, now; send(0x05) end
end
local function take_down(q, r)
    for slot, p in pairs(A.page and A.page.slots or {}) do if p.id == r.id and p.stack == r.stack and p.price == r.price then send(0x0C, slot); wait(q, 'down', { slot = slot, row = r }); return end end
    q.want = r; look(q); q.want = nil
    wait(q, 'down', { row = r, long = true })
end
local function forget(id, stack) local s = A.sales[key(id, stack)]; if s then s.at = -99 end end
function A.packet(e)
    local d = e.data
    if e.id == 0x017 and A.sweep then                                -- it says the page in chat: read, and kept out of it
        local no, n = d:match('Current page: (%d+) of %d+%. Showing (%d+)')
        if no then A.page = { no = tonumber(no), n = tonumber(n), rows = {}, slots = {} }; return true end
        local none = d:match('No results for page: (%d+)')
        if none then A.sweep.last = math.max(1, tonumber(none) - 1); return true end
        return d:find('items listed for sale', 1, true) ~= nil or nil
    end
    if e.id ~= 0x04C or #d < 20 then return end
    local cmd, slot, result, state = d:byte(5), d:byte(6), d:byte(7), d:byte(8)
    if cmd == 0x02 then
        if A.on and not e.blocked then A.want = true; return true end
        return
    end
    local q = A.open
    local w = q and q.wait
    if cmd == 0x0C and w and w.kind == 'down' and w.slot == slot then
        q.wait = nil
        if result == 0 then
            for i, r in ipairs(A.mine) do if r.id == w.row.id and r.stack == w.row.stack and r.price == w.row.price then table.remove(A.mine, i); break end end
            if A.page then A.page.slots[slot] = nil end
            q.id, q.stale, q.bag_at = nil, true, nil; q.side = 'list'
            note(q, name(w.row.id) .. ' is back in your bag.')
        else note(q, 'It couldn\'t be taken down. Your bag may be full.', true) end
    elseif (cmd == 0x0C or cmd == 0x0D) and #d >= 48 and d:byte(21) ~= 0 and A.sweep and A.sweep.sent then
        if not A.page then A.page = { no = 1, n = 0, rows = {}, slots = {}, only = true } end
        if not A.page.slots[slot] then
            local r = { id = N.r16(d, 0x28), stack = d:byte(0x2B) == 0, price = N.r32(d, 0x2C) }
            A.page.slots[slot] = r; A.page.rows[#A.page.rows + 1] = r
        end
    elseif cmd == 0x04 and w and w.kind == 'fee' then
        q.wait = nil
        if result == 1 and state == 2 then q.sure = { kind = 'sell', id = w.id, stack = w.stack, price = w.price, slot = w.slot, fee = N.r32(d, 8), yes = false }
        else note(q, 'The auction house won\'t take that.', true) end
    elseif cmd == 0x0B and w and w.kind == 'sell' and result ~= 2 then
        q.wait = nil
        if result == 1 then
            note(q, name(w.id) .. ' is up for ' .. gil(w.price) .. ' gil.'); A.read = nil
            q.id, q.stale, q.bag_at, q.side = nil, true, nil, 'list'
        else note(q, 'It couldn\'t be put up. Check that you can pay the fee.', true) end
    elseif cmd == 0x0E and w and w.kind == 'bid' and result ~= 2 then
        q.wait = nil
        if result == 1 then
            note(q, 'Yours: ' .. name(w.id) .. ' for ' .. gil(w.price) .. ' gil.')
            local s = A.stock[w.id]
            if s then local f = w.stack and 'many' or 'one'; s[f] = math.max(0, s[f] - 1) end
            forget(w.id, w.stack); q.bag_at = nil
        elseif result == 0xE5 then note(q, 'Your bag is full, or you already have one and can\'t carry two.', true)
        else note(q, 'Nobody sells it for that little. Try a higher bid.', true) end
    end
end

-- the list in the middle
local function mine_name(q, id)
    local i = item(id)
    if not i then return false end
    local n = ((i.name or '') .. ' ' .. (i.log_name or '')):lower()
    for w in q.find[1]:lower():gmatch('%S+') do if not n:find(w, 1, true) then return false end end
    return true
end
local function wears(q, i)
    if i.category ~= 'weapon' and i.category ~= 'armor' then return true end
    local p = A.st and A.st.player or {}
    return bit.band(i.jobs or 0, bit.lshift(1, p.main_job or 0)) ~= 0 and (i.level or 0) <= (p.main_job_level or 0)
end
local function gather(q)
    q.stale = nil
    local t = {}
    if q.tab == 'sell' then
        local all = q.bag or {}
        for _, e in ipairs(all) do if mine_name(q, e.id) then t[#t + 1] = e end end
    elseif q.tab == 'mine' then for _, r in ipairs(A.mine) do if mine_name(q, r.id) then t[#t + 1] = r end end
    else
        local words = q.find[1]:find('%S') ~= nil
        local function add(id)
            local i, s = item(id), A.stock[id]
            if i and (not q.instock or (s and s.one + s.many > 0)) and (not q.usable or wears(q, i)) then t[#t + 1] = { id = id, name = i.name, level = i.level or 0, up = s and s.one + s.many or 0 } end
        end
        if words then for id in pairs(A.known) do if mine_name(q, id) then add(id) end end
        elseif q.cat then for _, id in ipairs(A.cats[q.cat] or {}) do add(id) end end
        table.sort(t, function (a, b)
            if q.sort == 'level' and a.level ~= b.level then return a.level > b.level end
            if q.sort == 'up' and a.up ~= b.up then return a.up > b.up end
            if a.name ~= b.name then return a.name < b.name end
            return a.id < b.id
        end)
        if words then                                               -- (how many are up: asked for the first few kinds found)
            local seen, n = {}, 0
            for _, r in ipairs(t) do local c = A.known[r.id]; if c and not seen[c] and n < 8 then seen[c] = true; n = n + 1; ask(c) end end
        end
    end
    q.rows = t
    q.at = math.max(1, math.min(#t, q.at or 1))
end
local function left(q)
    local t = { { 'tab', 'buy', 'Buy' }, { 'tab', 'sell', 'Sell' }, { 'tab', 'mine', 'My Listings' }, { 'find', nil, 'Search' } }
    if q.tab == 'buy' then
        for i, g in ipairs(GROUPS) do
            t[#t + 1] = { 'group', i, g[1] }
            if q.group == i and #g[2] > 1 then for _, c in ipairs(g[2]) do t[#t + 1] = { 'cat', c, NAMES[c] } end end
        end
    end
    return t
end
local function choose(q, r)
    if not r then return end
    q.id, q.pick = r.id, r
    local i = item(r.id)
    local full = i and (i.stack or 1) > 1
    q.stack = false
    if q.tab == 'sell' then q.stack = full and r.count >= i.stack or false elseif q.tab == 'mine' then q.stack = r.stack
    elseif full then local s = A.stock[r.id]; q.stack = s ~= nil and s.one == 0 and s.many > 0 end
    q.price[1] = q.tab == 'mine' and tostring(r.price) or ''
    q.line, q.side = q.tab == 'mine' and 1 or 2, 'card'
    A.price(q)
end
function A.price(q)
    local s = past(q.id, q.stack)
    if q.tab ~= 'mine' and s.rows and s.rows[1] and q.price[1] == '' then q.price[1] = tostring(s.rows[1].price) end
end
local function tab(q, t)
    q.tab, q.at, q.first, q.id, q.stale, q.typing = t, 1, 1, nil, true, nil
    if t == 'mine' and not A.sweep and (not A.read or os.clock() - A.read > 60) then look() end
end
local function go(q, r)                                              -- a row of the left panel
    if r[1] == 'tab' then tab(q, r[2]); q.find[1] = ''
    elseif r[1] == 'find' then q.typing, q.focus = 'find', true
    elseif r[1] == 'group' then
        local g = GROUPS[r[2]]
        q.find[1] = ''
        if #g[2] == 1 then q.group, q.cat = r[2], g[2][1] else q.group = q.group ~= r[2] and r[2] or nil end
        q.id, q.stale, q.at, q.first = nil, true, 1, 1
    else q.cat, q.id, q.find[1], q.stale, q.at, q.first, q.side = r[2], nil, '', true, 1, 1, 'list' end
    if q.cat then ask(q.cat) end
end
-- the card's own rows, and what pressing one does
local function lines(q)
    local i = item(q.id)
    if q.tab == 'mine' then return { 'down' } end
    return { i and (i.stack or 1) > 1 and 'kind' or nil, 'price', 'do' }
end
local function row(q) return ({ 'kind', 'price', 'do' })[q.line] end
local function press(q, what)
    if q.wait then return end
    local n = price(q)
    if what == 'kind' then
        local i = item(q.id)
        if i and (i.stack or 1) > 1 then q.stack = not q.stack; q.price[1] = ''; A.price(q) end
    elseif what == 'price' then q.typing, q.focus = 'price', true
    elseif what == 'down' then q.sure = { kind = 'down', id = q.id, stack = q.stack, price = q.pick.price, row = q.pick, yes = false }
    elseif what == 'do' then
        q.typing = nil
        if n < 1 or n > MOST then note(q, 'Give a price first.', true)
        elseif q.tab == 'buy' then
            if n > (q.gil or 0) then note(q, 'You only have ' .. gil(q.gil) .. ' gil.', true)
            else q.sure = { kind = 'buy', id = q.id, stack = q.stack, price = n, yes = false } end
        else
            local i = item(q.id)
            if q.pick.why then note(q, q.pick.why .. '.', true)
            elseif q.stack and q.pick.count < i.stack then note(q, 'That takes a full stack of ' .. i.stack .. '.', true)
            else
                send(0x04, 255, { { 0x08, n, 4 }, { 0x0C, q.pick.slot, 2 }, { 0x0E, q.id, 2 }, { 0x10, q.stack and 0 or 1, 4 } })
                wait(q, 'fee', { id = q.id, stack = q.stack, price = n, slot = q.pick.slot })
            end
        end
    end
end
local function answer(q, yes)
    local s = q.sure
    q.sure = nil
    if not s or not yes then return end
    if s.kind == 'buy' then send(0x0E, 0, { { 0x08, s.price, 4 }, { 0x0C, s.id, 2 }, { 0x10, s.stack and 0 or 1, 4 } }); wait(q, 'bid', s)
    elseif s.kind == 'sell' then
        -- (still the same thing in that place of the bag?)
        local same
        for _, e in ipairs((bag())) do if e.slot == s.slot and e.id == s.id then same = true end end
        if not same then note(q, 'Your bag has changed. Pick it again.', true); return end
        send(0x0B, 0, { { 0x08, s.price, 4 }, { 0x0C, s.slot, 2 }, { 0x10, s.stack and 0 or 1, 4 } }); wait(q, 'sell', s)
    else take_down(q, s.row) end
end

function A.show(t)
    if A.open or not A.st or not A.st.on then return end
    if S.modal then return end
    S.close('the auction house opens')
    local q = { tab = t or 'buy', find = { '' }, price = { '' }, side = 'left', row = 1, at = 1, first = 1, top = 1, line = 2, sort = 'name', made = os.clock(), rows = {}, stale = true, group = 1, back = A.back }
    A.open, S.modal = q, q
    A.asked = {}
    if t then tab(q, t) end
    vana.log('mistglass auction: open')
end
function A.close(why)
    if not A.open then return end
    A.open, S.modal, A.sweep, held = nil, nil, nil, nil
    N.stop(); A.asked = {}
    for k, s in pairs(A.sales) do if s.waiting then A.sales[k] = nil end end
    vana.log('mistglass auction: closed, ' .. (why or 'cancel'))
end
function A.back()
    local q = A.open
    if not q then return end
    if q.typing then q.typing = nil
    elseif q.sure then q.sure = nil
    elseif q.side == 'card' then q.side, q.id = 'list', nil
    elseif q.side == 'list' then q.side = 'left'
    else A.close(); S.acted = os.clock() end
end
function A.act(what)
    local q = A.open
    if not q or q.typing or (what == 'select' and q.typed and os.clock() - q.typed < 0.2) then return end   -- (the Enter that ends typing presses nothing)
    local up = what == 'up' and -1 or what == 'down' and 1
    if q.sure then
        if what == 'select' then answer(q, q.sure.yes) else q.sure.yes = not q.sure.yes end
    elseif q.side == 'left' then
        local t = left(q)
        if up then q.row = (q.row + up - 1) % #t + 1 elseif what == 'select' then go(q, t[math.min(q.row, #t)]) elseif what == 'right' and #q.rows > 0 then q.side = 'list' end
    elseif q.side == 'list' then
        if up and #q.rows > 0 then q.at = (q.at + up - 1) % #q.rows + 1 elseif what == 'left' then q.side = 'left' elseif not up then choose(q, q.rows[q.at]) end
    elseif q.tab == 'mine' then if what == 'left' then A.back() elseif what == 'select' then press(q, 'down') end
    elseif up then
        q.line = math.max(#lines(q) == 3 and 1 or 2, math.min(3, q.line + up))
        if lines(q)[1] == nil then q.line = math.max(2, q.line) end
    elseif what == 'select' then press(q, row(q))
    elseif row(q) == 'price' then                                    -- a little less, a little more: a round step near a twentieth
        local n = price(q)
        local s = 10 ^ math.max(0, math.floor(math.log(math.max(1, n) / 5) / math.log(10)))
        q.price[1] = tostring(math.max(1, math.min(MOST, n + (what == 'left' and -s or s))))
    elseif row(q) == 'kind' then press(q, 'kind')
    elseif what == 'left' then A.back() end
end
-- keys and pad: no menu of the game's is open behind this window, so they're read here and kept from the game
-- One press can come several ways (keyboard twice over, a pad as itself and as an XInput one): it counts once.
local down, last = {}, {}
local function hear(what, on, from)
    local now, k = os.clock(), from .. what
    if not on then
        down[k] = nil
        if held and held.what == what and held.from == from then held = nil end
        return
    end
    if down[k] then return end
    down[k] = true
    if last[what] and now - last[what] < 0.09 then return end
    last[what] = now
    if what ~= 'select' then held = { what = what, from = from, next = now + 0.35 } end
    A.act(what)
end
local function let_go(from) for _, w in ipairs({ 'up', 'down', 'left', 'right' }) do if down[from .. w] then hear(w, false, from) end end end
function A.events()
    local ffi = require('ffi')
    local KEYS = { [0xC8] = 'up', [0xD0] = 'down', [0xCB] = 'left', [0xCD] = 'right', [0x1C] = 'select' }
    local POV = { [0] = 'up', [9000] = 'right', [18000] = 'down', [27000] = 'left' }
    local XPAD = { [0] = 'up', 'down', 'left', 'right' }
    local function chatting() return vana.chat.input and select(2, vana.chat.input()) end
    vana.on('key_data', function (e) 
        local what = KEYS[e.key]
        if not what then return end
        if not e.down then hear(what, false, 'key') return A.open and not chatting() or nil end
        if A.open and not chatting() then hear(what, true, 'key'); return true end
     end)
    vana.on('key_state', function (e)
        if A.open and not chatting() then pcall(function () local keys = ffi.cast('uint8_t*', e.data_raw); for at in pairs(KEYS) do keys[at] = 0 end end) end
    end)
    local function confirm(x) local ok, b = pcall(vana.gamepad.bindings); local n = ok and b and tonumber(b.confirm) or -1; if x then return (n >= 12 and n <= 15) and n or 12 end return 48 + ((n >= 0 and n < 32) and n or 1) end
    vana.on('dinput_button', function (e)
        if not A.open then let_go('pad'); down.padselect = nil return end
        if e.button == 32 then
            local what = POV[e.state]
            if not (what and down['pad' .. what]) then let_go('pad') end
            if what then hear(what, true, 'pad') end
            return true
        end
        if e.button == confirm(false) then hear('select', (e.state or 0) >= 128, 'pad'); return true end
    end)
    vana.on('xinput_button', function (e)
        if not A.open then let_go('xpad'); down.xpadselect = nil return end
        if XPAD[e.button] then hear(XPAD[e.button], (e.state or 0) ~= 0, 'xpad'); return true end
        if e.button == confirm(true) then hear('select', (e.state or 0) ~= 0, 'xpad'); return true end
    end)
    vana.on('packet_in', A.packet)
    vana.on('unload', function () A.close('unloaded') end)
end

-- drawing ---------------------------------------------------------------------------------------------------------------
local function box(dl, title, x, y, w, h, k)
    L.shadow(dl, x, y, w, h, k); L.frame(dl, 'glass/frame', x, y, w, h, 0.155, 0.16, 46 * k, 0.078, 0.96)
    if title then local tw = math.min(w - 20 * k, math.max(240 * k, L.width(title, 28 * k) + 110 * k)); L.three(dl, 'glass/plaque', x + (w - tw) / 2, y - 44 * k, tw, 60 * k, 0.23, 0.85); L.text(dl, title, x + w / 2, y - 30 * k, 28 * k, L.WHITE, 0.5) end
end
local function bar(dl, x, y, w, h, on, k) L.three(dl, 'glass/select', x, y - 3 * k, w, h + 6 * k, 0.11, 1.38, on and 0.92 + 0.08 * math.sin(os.clock() * 4) or 0.45) end
local FLAGS = 1 + 2 + 4 + 8 + 16 + 32 + 128 + 256
local function field(dl, q, id, b, hint, x, y, w, h, k, over, click, lit)
    dl:AddRectFilled({ x, y }, { x + w, y + h }, L.rgba(0.01, 0.06, 0.13, 0.72), 6 * k)
    dl:AddRect({ x, y }, { x + w, y + h }, (q.typing == id or lit) and L.rgba(1, 0.86, 0.45, 0.95) or L.rgba(0.45, 0.78, 0.92, over and 0.8 or 0.4), 6 * k)
    if over and click then q.typing, q.focus = id, true end
    if q.typing ~= id then
        local t = b[1]
        if id == 'price' and t ~= '' then t = gil(tonumber((t:gsub('%D', ''))) or 0) .. ' gil' end
        L.text(dl, t ~= '' and fit(t, 27 * k, w - 24 * k) or hint, x + 14 * k, y + h / 2 - 14 * k, 27 * k, t ~= '' and L.WHITE or L.GREY)
        return
    end
    imgui.SetNextWindowPos({ x + 6 * k, y + h / 2 - 12 }, 1); imgui.SetNextWindowSize({ w - 12 * k, 26 }, 1)
    imgui.PushStyleVar(ImGuiStyleVar_WindowPadding, { 0, 0 }); imgui.PushStyleColor(7, { 0.02, 0.12, 0.22, 0.98 }); imgui.PushStyleColor(0, { 0.95, 0.98, 1, 1 })
    local was, done = b[1], false
    if imgui.Begin('Mistglass auction ' .. id, { true }, FLAGS) then
        if q.focus then q.focus, q.live = nil, nil; imgui.SetKeyboardFocusHere() end
        imgui.PushItemWidth(w - 12 * k)
        done = imgui.InputText('##mist' .. id, b, id == 'price' and 12 or 40, 32)
        imgui.PopItemWidth()
        if imgui.IsItemActive() then q.live = true elseif q.live then done = true end
    end
    imgui.End(); imgui.PopStyleColor(2); imgui.PopStyleVar(1)
    if b[1] ~= was and id == 'find' then q.stale, q.at, q.first, q.id = true, 1, 1, nil end
    if id == 'price' then b[1] = b[1]:gsub('%D', ''); if (tonumber(b[1]) or 0) > MOST then b[1] = tostring(MOST) end end
    if done then
        q.typing, q.live, q.typed = nil, nil, os.clock()
        if id == 'find' and #q.rows > 0 then q.side = 'list' elseif id == 'price' then q.side, q.line = 'card', 3 end
    end
end
local function ago(t)
    local now = (vana.game.world() or {}).server_time or 0
    local s = (now > 0 and now or os.time()) - t
    if s < 3600 then return math.max(1, math.floor(s / 60)) .. ' min' elseif s < 86400 then return math.floor(s / 3600) .. ' h' end
    return math.floor(s / 86400) .. ' d'
end
local function who(i)
    if i.category ~= 'weapon' and i.category ~= 'armor' then return (i.stack or 1) > 1 and 'Stacks to ' .. i.stack or '' end
    local t = {}
    for _, j in ipairs(i.job_ids or {}) do local e = vana.gamedata.jobs[j]; if e and e.short then t[#t + 1] = e.short end end
    return 'Lv ' .. (i.level or 1) .. '  ' .. (#t >= 20 and 'All jobs' or table.concat(t, ' '))
end
local function wrap(s, size, w)
    local out = {}
    for part in (s .. '\n'):gmatch('(.-)%s*\n') do
        local l = ''
        for word in part:gmatch('%S+') do
            local try = l == '' and word or l .. ' ' .. word
            if l ~= '' and L.width(try, size) > w then out[#out + 1] = l; l = word else l = try end
        end
        if l ~= '' then out[#out + 1] = l end
    end
    return out
end
function A.help()
    local q = A.open
    if not q then return nil end
    if q.note and os.clock() - q.note_at < 6 then return q.note, q.note_bad end
    if q.wait then return q.wait.long and 'Finding that listing..' or 'Asking the auction house..' end
    if q.typing == 'find' then return 'Type part of a name. Enter when done.' end
    if q.offline then return 'Stock and past sales can\'t be reached right now. Trying again.' end
    if q.side == 'card' and q.tab == 'buy' then return 'You pay what you bid, and get the cheapest one at or under it.' end
    if q.tab == 'sell' then return 'Pick something from your bag to put it up for sale.' end
    if q.tab == 'mine' then return A.sweep and 'Reading your listings..' or 'What you have up for sale.' end
    return 'Search for an item, or pick a kind on the left.'
end
local function card(dl, q, x, y, w, h, k, mouse)
    local i, now = item(q.id), os.clock()
    if not i then L.text(dl, 'Pick an item to see what it goes for.', x + w / 2, y + h / 2 - 14 * k, 27 * k, L.GREY, 0.5); return end
    local over, click, _, mx, my = L.mouse('auction card', x, y, w, h)
    local function at(bx, by, bw, bh) return over and mouse and mx >= bx and mx < bx + bw and my >= by and my < by + bh end
    local px, pw, cy = x + 32 * k, w - 64 * k, y + 28 * k
    if not L.item(dl, q.id, px, cy, 64 * k) then L.image(dl, 'menu/items', px, cy, 64 * k, 64 * k, 0.6) end
    L.text(dl, fit(i.name, 34 * k, pw - 80 * k), px + 80 * k, cy, 34 * k, L.WHITE)
    L.text(dl, fit(who(i), 23 * k, pw - 80 * k), px + 80 * k, cy + 38 * k, 23 * k, L.GOLD)
    cy = cy + 78 * k
    for n, l in ipairs(wrap(i.description or '', 23 * k, pw)) do if n <= 5 then L.text(dl, l, px, cy, 23 * k, L.SOFT); cy = cy + 26 * k end end
    cy = cy + 8 * k
    L.three(dl, 'glass/line_gold', px, cy, pw, 4 * k, 0.1, 6); cy = cy + 14 * k
    local function button(what, t, bx, bw, on)
        local hot = at(bx, cy, bw, 42 * k)
        if on then bar(dl, bx - 8 * k, cy, bw + 16 * k, 42 * k, true, k) else dl:AddRectFilled({ bx, cy }, { bx + bw, cy + 42 * k }, L.rgba(0.10, 0.40, 0.60, hot and 0.55 or 0.28), 6 * k) end
        L.text(dl, t, bx + bw / 2, cy + 7 * k, 27 * k, q.wait and L.GREY or L.WHITE, 0.5)
        if hot and click then q.side = 'card'; press(q, what); return true end
    end
    local focus, s = q.side == 'card' and not q.typing and not q.sure, A.stock[q.id]
    if q.tab ~= 'mine' then
        if (i.stack or 1) > 1 then
            for n, t in ipairs({ 'One', 'Stack of ' .. i.stack }) do
                local bw = pw / 2 - 5 * k
                local bx, on = px + (n - 1) * (pw / 2 + 5 * k), q.stack == (n == 2)
                local hot = at(bx, cy, bw, 38 * k)
                dl:AddRectFilled({ bx, cy }, { bx + bw, cy + 38 * k }, on and L.rgba(0.10, 0.46, 0.66, 0.85) or L.rgba(0.01, 0.06, 0.13, hot and 0.4 or 0.62), 6 * k)
                if on then dl:AddRect({ bx, cy }, { bx + bw, cy + 38 * k }, L.rgba(1, 0.86, 0.45, focus and row(q) == 'kind' and 1 or 0.45), 6 * k) end
                L.text(dl, t, bx + bw / 2, cy + 6 * k, 25 * k, on and L.WHITE or L.SOFT, 0.5)
                if hot and click and not on then press(q, 'kind') end
            end
            cy = cy + 48 * k
        end
        if not s then ask(A.known[q.id]) end
        local n = s and (q.stack and s.many or s.one)
        L.text(dl, 'For sale now', px, cy, 25 * k, L.SOFT); L.text(dl, n and (n == 0 and 'None' or gil(n)) or '..', px + pw, cy, 25 * k, n == 0 and L.RED or L.WHITE, 1); cy = cy + 32 * k
    else
        L.text(dl, q.stack and 'Your price for the stack' or 'Your price', px, cy, 25 * k, L.SOFT); L.text(dl, gil(q.pick.price) .. ' gil', px + pw, cy, 25 * k, L.WHITE, 1); cy = cy + 32 * k
    end
    local p = past(q.id, q.stack)
    if p.rows and p.rows[1] then
        for _, t in ipairs({ { 'Last price', gil(p.rows[1].price) }, { 'Usual price', gil(p.mid) }, { 'From / to', gil(p.low) .. ' / ' .. gil(p.high) } }) do
            L.text(dl, t[1], px, cy, 25 * k, L.SOFT); L.text(dl, t[2], px + pw, cy, 25 * k, L.GOLD, 1); cy = cy + 30 * k
        end
    end
    cy = cy + 6 * k; L.text(dl, 'Past sales', px, cy, 23 * k, L.GOLD); cy = cy + 28 * k
    local foot = y + h - (q.tab == 'mine' and 80 or 134) * k
    if not p.rows or #p.rows == 0 then L.text(dl, p.waiting and 'Asking..' or p.failed and 'No answer. Trying again.' or 'None yet.', px, cy, 23 * k, L.GREY)
    else for _, r in ipairs(p.rows) do if cy + 27 * k < foot then
        L.text(dl, gil(r.price), px, cy, 23 * k, L.WHITE); L.text(dl, fit(r.seller .. ' > ' .. r.buyer, 21 * k, pw * 0.50), px + pw * 0.28, cy + 1 * k, 21 * k, L.SOFT); L.text(dl, ago(r.date), px + pw, cy + 1 * k, 21 * k, L.GREY, 1)
        cy = cy + 27 * k
    end end end
    cy = foot
    if q.tab == 'mine' then cy = cy + 12 * k; button('down', 'Take it down', px, pw, focus); return end
    local hot = at(px, cy, pw, 46 * k)
    if hot and click then q.side, q.line = 'card', 2 end
    field(dl, q, 'price', q.price, q.tab == 'buy' and 'Your bid' or 'Your price', px, cy, pw, 46 * k, k, hot, click, focus and row(q) == 'price')
    cy = cy + 58 * k
    button('do', q.tab == 'buy' and 'Bid' or 'Put it up for sale', px, pw, focus and row(q) == 'do')
end
local function sure(dl, q, sw, sh, k)
    local s, w, h = q.sure, 640 * k, 250 * k
    local x, y = (sw - w) / 2, (sh - h) / 2
    dl:AddRectFilled({ 0, 0 }, { sw, sh }, L.rgba(0.01, 0.03, 0.08, 0.6), 0)
    box(dl, s.kind == 'buy' and 'Bid' or s.kind == 'sell' and 'Sell' or 'Take Down', x, y, w, h, k)
    local what = name(s.id) .. (s.stack and ' (stack)' or '')
    L.text(dl, fit(what, 32 * k, w - 60 * k), x + w / 2, y + 34 * k, 32 * k, L.WHITE, 0.5)
    L.text(dl, s.kind == 'down' and 'It goes back to your bag.' or gil(s.price) .. ' gil', x + w / 2, y + 78 * k, 30 * k, L.GOLD, 0.5)
    L.text(dl, s.kind == 'sell' and 'The house keeps ' .. gil(s.fee) .. ' gil as its fee, now.' or s.kind == 'buy' and 'You pay this much even if it was up for less.' or 'The fee isn\'t given back.', x + w / 2, y + 118 * k, 24 * k, L.SOFT, 0.5)
    local over, click, _, mx, my = L.mouse('auction sure', x, y, w, h)
    for n, t in ipairs({ 'Yes', 'No' }) do
        local bw = 200 * k
        local bx, by, on = x + w / 2 + (n == 1 and -bw - 20 * k or 20 * k), y + h - 80 * k, s.yes == (n == 1)
        if over and mx >= bx and mx < bx + bw and my >= by and my < by + 44 * k then
            if click then answer(q, n == 1); return end
            if s.mx and (mx ~= s.mx or my ~= s.my) then s.yes = n == 1 end      -- (only a mouse that moves: one lying there leaves the keys alone)
        end
        if on then bar(dl, bx, by, bw, 44 * k, true, k) end
        L.text(dl, t, bx + bw / 2, by + 7 * k, 29 * k, on and L.WHITE or L.SOFT, 0.5)
    end
    if over then s.mx, s.my = mx, my end
end
function A.draw(dl, st, sw, sh, scale)
    A.st = st
    if A.want then A.want = nil; A.show() end
    local q = A.open
    if not q then return end
    local now = os.clock()
    if q.zone and st.zone ~= q.zone then A.close('another zone'); return end
    q.zone = st.zone
    learn(); N.tick(); sweep()
    if held then if now >= held.next then held.next = now + 0.06; A.act(held.what) end if A.open ~= q then return end end
    if q.wait and now - q.wait.at > (q.wait.long and 75 or 8) then q.wait = nil; note(q, 'No answer. Bids and sales only work where the auction house does.', true) end
    if not q.bag_at or now - q.bag_at > 1 then q.bag_at = now; q.bag, q.gil = bag(); if q.tab == 'sell' then q.stale = true end end
    if q.cat and q.tab == 'buy' and not q.find[1]:find('%S') then ask(q.cat) end
    if q.stale then gather(q) end
    local k = math.min(sh / 1080 * math.max(0.96, math.min(1.15, scale * 1.2)), sw * 0.95 / 1640, sh * 0.80 / 860)
    L.a = math.min(1, (now - q.made) / 0.2)
    dl:AddRectFilled({ 0, 0 }, { sw, sh }, L.rgba(0.01, 0.04, 0.10, 0.60), 0)
    local free = not q.sure
    local lw, mw, cw, gap, h = 320 * k, 720 * k, 560 * k, 20 * k, 860 * k
    local x, y = (sw - lw - mw - cw - gap * 2) / 2, (sh - h) / 2 + 10 * k
    -- left: what to do, and the kinds of things
    box(dl, 'Auction House', x, y, lw, h, k)
    local t = left(q)
    local rh = math.min(44 * k, (h - 48 * k) / #t)
    q.row = math.min(q.row, #t)
    local over, click, _, mx, my = L.mouse('auction left', x, y + 24 * k, lw, h - 48 * k)
    local now_on = q.side == 'left' and not q.typing and free
    local hit
    for n, r in ipairs(t) do
        local ry = y + 24 * k + (n - 1) * rh
        local on = (r[1] == 'tab' and r[2] == q.tab) or (r[1] == 'cat' and r[2] == q.cat and not q.find[1]:find('%S')) or (r[1] == 'group' and #GROUPS[r[2]][2] == 1 and GROUPS[r[2]][2][1] == q.cat)
        if now_on and n == q.row then bar(dl, x + 4 * k, ry, lw - 8 * k, rh, true, k)
        elseif free and over and my >= ry and my < ry + rh then L.image(dl, 'glass/row_pick', x + 14 * k, ry, lw - 28 * k, rh, 0.5); if click then hit = n end end
        if free and over and click and my >= ry and my < ry + rh then hit = n end
        local z = math.min(28 * k, rh * 0.74)
        L.text(dl, r[3], x + (r[1] == 'cat' and 74 or 46) * k, ry + (rh - z) / 2, r[1] == 'cat' and z * 0.92 or z, on and L.GOLD or r[1] == 'cat' and L.SOFT or L.WHITE)
        if r[1] == 'group' and #GROUPS[r[2]][2] > 1 then L.image(dl, q.group == r[2] and 'glass/scroll_up' or 'glass/scroll_down', x + lw - 54 * k, ry + rh / 2 - 6 * k, 20 * k, 12 * k, 0.8) end
    end
    if hit then q.side, q.row = 'left', hit; go(q, t[hit]); if q.stale then gather(q) end end
    -- the middle: search, then the list
    x = x + lw + gap
    local title = q.tab == 'sell' and 'Your Bag' or q.tab == 'mine' and 'My Listings' or q.find[1]:find('%S') and 'Found' or q.cat and NAMES[q.cat] or 'Items'
    box(dl, title, x, y, mw, h, k)
    over, click, _, mx, my = L.mouse('auction top', x + 24 * k, y + 24 * k, mw - 48 * k, 96 * k)
    over, click = over and free, click and free
    field(dl, q, 'find', q.find, 'Search by name', x + 28 * k, y + 28 * k, mw - 56 * k, 44 * k, k, over and my < y + 74 * k, click)
    local tx = x + 32 * k
    if q.tab == 'buy' then
        for _, c in ipairs({ { 'instock', 'For sale now' }, { 'usable', 'I can wear it' }, { 'sort', 'Sort: ' .. ({ name = 'name', level = 'level', up = 'how many' })[q.sort] } }) do
            local on, cwid = q[c[1]] == true, L.width(c[2], 23 * k) + 28 * k
            local hot = over and mx >= tx and mx < tx + cwid and my >= y + 82 * k and my < y + 114 * k
            dl:AddRectFilled({ tx, y + 82 * k }, { tx + cwid, y + 114 * k }, on and L.rgba(0.10, 0.46, 0.66, 0.85) or L.rgba(0.01, 0.06, 0.13, hot and 0.35 or 0.6), 6 * k)
            L.text(dl, c[2], tx + 14 * k, y + 86 * k, 23 * k, on and L.WHITE or L.SOFT)
            if hot and click then if c[1] == 'sort' then q.sort = ({ name = 'level', level = 'up', up = 'name' })[q.sort] else q[c[1]] = not on end q.at, q.first = 1, 1; gather(q) end
            tx = tx + cwid + 10 * k
        end
    end
    L.text(dl, gil(q.gil) .. ' gil', x + mw - 34 * k, y + 85 * k, 25 * k, L.GOLD, 1)
    local ly, lh = y + 128 * k, 46 * k
    local fits = math.floor((h - 128 * k - 28 * k) / lh)
    local wheel
    over, click, wheel, mx, my = L.mouse('auction list', x + 14 * k, ly, mw - 28 * k, fits * lh)
    if free and wheel ~= 0 then q.first = q.first + (wheel > 0 and -3 or 3) elseif q.shown_at ~= q.at then q.first = math.max(q.at - fits + 1, math.min(q.first, q.at)) end
    q.shown_at = q.at
    q.first = math.max(1, math.min(q.first, #q.rows - fits + 1))
    local chosen
    for n = q.first, math.min(#q.rows, q.first + fits - 1) do
        local r = q.rows[n]
        local i, ry = item(r.id), ly + (n - q.first) * lh
        local on = n == q.at and q.side ~= 'left'
        if on then bar(dl, x + 6 * k, ry, mw - 12 * k, lh, q.side == 'list' and free and not q.typing, k)
        elseif n % 2 == 0 then dl:AddRectFilled({ x + 20 * k, ry }, { x + mw - 20 * k, ry + lh }, L.rgba(0.5, 0.85, 1, 0.045), 4 * k) end
        if free and over and my >= ry and my < ry + lh then if not on then L.image(dl, 'glass/row_pick', x + 14 * k, ry, mw - 28 * k, lh, 0.5) end if click then chosen = n end end
        if not L.item(dl, r.id, x + 44 * k, ry + 6 * k, 34 * k, r.why and 0.4 or 1) then L.image(dl, 'menu/items', x + 44 * k, ry + 6 * k, 34 * k, 34 * k, 0.5) end
        local col = r.why and L.GREY or on and L.WHITE or L.SOFT
        L.text(dl, fit((i and i.name or '?') .. ((r.count or 1) > 1 and '  x' .. r.count or r.stack and '  (stack)' or ''), 28 * k, 330 * k), x + 90 * k, ry + 9 * k, 28 * k, col)
        local rx, right, rc = x + mw - 46 * k, '', L.SOFT
        if q.tab == 'mine' then right, rc = gil(r.price) .. ' gil', L.GOLD
        elseif q.tab == 'sell' then right, rc = r.why or '', L.GREY
        else
            if i and (i.category == 'weapon' or i.category == 'armor') then L.text(dl, 'Lv ' .. (i.level or 1), x + 440 * k, ry + 11 * k, 24 * k, wears(q, i) and L.GOLD or L.GREY) end
            local s = A.stock[r.id]
            if s then
                local one, many = s.one > 0 and gil(s.one) or nil, s.many > 0 and gil(s.many) .. (s.many == 1 and ' stack' or ' stacks') or nil
                right = one and many and one .. ', ' .. many or one or many or '-'
                if right == '-' then rc = L.GREY end
            else right, rc = '..', L.GREY end
        end
        L.text(dl, right, rx, ry + 11 * k, 24 * k, rc, 1)
    end
    if #q.rows == 0 then
        local a = q.cat and A.asked[q.cat]
        local s = q.tab == 'mine' and (A.sweep and 'Reading your listings..' or 'You have nothing up for sale.') or q.tab == 'sell' and 'Nothing here.' or A.scan <= 30000 and 'Looking through the shelves..'
            or (q.find[1]:find('%S') or q.cat) and (a and a.waiting and 'Asking the auction house..' or 'Nothing found.') or 'Search for an item, or pick a kind on the left.'
        L.text(dl, s, x + mw / 2, ly + 90 * k, 27 * k, L.GREY, 0.5)
    end
    if q.first > 1 then L.image(dl, 'glass/scroll_up', x + mw / 2 - 11 * k, ly - 12 * k, 22 * k, 13 * k) end
    if q.first + fits - 1 < #q.rows then L.image(dl, 'glass/scroll_down', x + mw / 2 - 11 * k, y + h - 24 * k, 22 * k, 13 * k) end
    if chosen then q.typing = nil; q.at = chosen; q.shown_at = chosen; choose(q, q.rows[chosen]) end
    -- the right: the item
    x = x + mw + gap
    box(dl, q.tab == 'buy' and 'Bid' or q.tab == 'sell' and 'Sell' or 'Listing', x, y, cw, h, k)
    card(dl, q, x, y, cw, h, k, free)
    local says, bad = A.help()
    L.text(dl, says, sw / 2, y + h + 16 * k, 27 * k, bad and L.RED or L.WHITE, 0.5)
    if q.sure then sure(dl, q, sw, sh, k) end
    L.a = 1
end
return A
