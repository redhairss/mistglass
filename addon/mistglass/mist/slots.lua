-- Windows made of item slots (trades with people and NPCs, the delivery box) and the amount pickers, in glass.
-- Those windows only show pictures, so which item is where comes from what the game and server say about each slot.
local L = require('mist.lib')
local Z = { ids = { trade = {}, gift = {}, handover = {}, post1 = {}, delivery = {} }, from = {}, gil = { post1 = {}, delivery = {} } }
Z.IS = { trade = 'slots', gift = 'slots', handover = 'slots', post1 = 'slots', delivery = 'slots', post2 = 'post', itemctrl = 'amount', moneyctr = 'amount' }
local TITLE = { trade = 'You Give', gift = 'You Receive', handover = 'Trade', post1 = 'Received', delivery = 'To Send', post2 = 'Parcel', itemctrl = 'How Many?', moneyctr = 'How Much?' }
local PLACES = { [0] = 'ones', 'tens', 'hundreds', 'thousands', 'ten thousands', 'hundred thousands', 'millions', 'ten millions', 'hundred millions' }

local function u16(s, at) return (s:byte(at + 1) or 0) + (s:byte(at + 2) or 0) * 256 end
local function u32(s, at) return u16(s, at) + u16(s, at + 2) * 65536 end
local function real(id) return id > 0 and id < 65535 and id or nil end
-- the packets that name a slot's item
function Z.packet_in(e)
    local d = e.data
    if e.id == 0x023 and #d >= 14 then                            -- what the other one puts in (0 is gil)
        local slot = d:byte(14)
        if slot >= 1 and slot <= 8 then Z.ids.gift[slot] = u32(d, 4) > 0 and real(u16(d, 10)) or nil; Z.know(Z.ids.gift[slot]) end
    elseif e.id == 0x022 then Z.ids.trade, Z.ids.gift = {}, {}    -- a trade begins or ends
    elseif e.id == 0x04B and #d >= 60 then                        -- the delivery box: 1 what came, 2 what goes
        local box, slot = d:byte(6), d:byte(7)
        local name = box == 1 and 'post1' or box == 2 and 'delivery'
        if name and slot <= 7 then
            Z.ids[name][slot + 1] = real(u16(d, 48)); Z.know(Z.ids[name][slot + 1])
            Z.gil[name][slot + 1] = u16(d, 48) == 65535 and u32(d, 56) > 0 and u32(d, 56) or nil      -- (money, such as what the auction house sends)
            if name == 'post1' then Z.from[slot + 1] = (d:sub(21, 36):match('^[^%z]*')) end
        end
    elseif e.id == 0x03C then                                     -- a shop's stock: its names are known from now on
        for at = 8, #d - 12, 12 do Z.know(real(u16(d, at + 4))) end
    end
end
function Z.packet_out(e)
    local d = e.data
    if e.id == 0x034 and #d >= 12 then
        local slot = d:byte(12)
        if slot >= 1 and slot <= 8 then Z.ids.trade[slot] = u32(d, 4) > 0 and real(u16(d, 8)) or nil end
    end
end
function Z.know() end                                             -- (panes.lua: an item's number to its name)
function Z.find() end                                             -- (panes.lua: and back)

local function words_at(w, x0, y0, x1, y1)                        -- what's written there, left to right
    local t = {}
    for _, l in ipairs(w.lines or {}) do
        local cx, cy = l.x + (l.w or 8) / 2, l.y + (l.h or 12) / 2
        if cx >= x0 and cx <= x1 and cy >= y0 and cy <= y1 then t[#t + 1] = l end
    end
    table.sort(t, function (a, b) return a.x < b.x end)
    return t
end
local function join(t) local s = {}; for i, l in ipairs(t) do s[i] = l.text end return table.concat(s) end
local function commas(n) n = tostring(n):gsub('%D', ''); return (n:reverse():gsub('(%d%d%d)', '%1,'):reverse():gsub('^,', '')) end

-- An NPC is told of the items only at the end, so what's picked from the bag is noted as you pick it. The game names the
-- item under the cursor itself: that always wins.
-- The game puts a number on what stacks only: anything else in an NPC's window has nothing written on it, so what went in
-- is remembered (Z.put) once the keys are back on that window. (The bag's list stays up beside it all the while.)
local pick, bag, trying, took
Z.put = {}
local function under_cursor(name, row)
    local ok, w = pcall(vana.gameui.window, name)
    if not (ok and w) then w = bag end                            -- (heard a frame later: the bag can be closed already)
    if not w then return nil end
    row = row or w.cursor
    for _, r in ipairs(w.rows or {}) do if r.id == row then
        for _, l in ipairs(words_at(w, r.x, r.y - 2, w.x + w.w, r.y + r.h + 2)) do if (l.text or ''):find('%a%a') then return Z.find(l.text) end end
    end end
end
Z.row_item, Z.mine = function (w, row) for _, r in ipairs(w and w.rows or {}) do if r.id == row then
    for _, l in ipairs(words_at(w, r.x, r.y - 2, w.x + w.w, r.y + r.h + 2)) do if (l.text or ''):find('%a%a') then return Z.find(l.text) end end
end end end, {}                                                      -- (mine: what give.lua put in the trade)
function Z.events()
    pcall(vana.gameui.on, 'handover', 'select', function (e) if (e.item or 0) >= 1 and e.item <= 8 then pick = { slot = e.item, at = os.clock() } end end)
    pcall(vana.gameui.on, 'inventor', 'select', function (e)
        if not pick then return end
        local n = pick.slot
        if not trying then trying = { slot = n, id = Z.ids.handover[n], put = Z.put[n] } end
        Z.ids.handover[n], Z.put[n] = under_cursor('inventor', e and e.item), nil
        pcall(vana.log, ('mistglass trade: slot %d, bag row %s, item %s'):format(n, tostring(e and e.item), tostring(Z.ids.handover[n])))
    end)
    pcall(vana.gameui.on, 'inventor', 'cancel', function ()        -- nothing was taken after all: what was there before is
        local was = trying or took and os.clock() - took.at < 0.3 and took   -- (heard a frame late: the keys can be back already)
        if was then Z.ids.handover[was.slot], Z.put[was.slot] = was.id, was.put end
        trying, took = nil, nil
    end)
    vana.on('packet_in', Z.packet_in); vana.on('packet_out', Z.packet_out)
end
function Z.read(up)
    if up.handover then Z.gone = nil else
        Z.gone = Z.gone or os.clock()
        if os.clock() - Z.gone > 0.3 then pick, bag, trying, took, Z.ids.handover, Z.put = nil, nil, nil, nil, {}, {} end
    end
    if up.handover then
        if up.inventor then bag = up.inventor.w end
        if trying and up.handover.w.focused then
            Z.put[trying.slot], took, trying = true, trying, nil
            took.at = os.clock()
            pcall(vana.log, 'mistglass trade: slot ' .. took.slot .. ' shown')
        end
    end
    local info = up.iteminfo and up.iteminfo.w
    for _, n in ipairs({ 'handover', 'trade', 'gift' }) do
        local w = up[n] and up[n].w
        local c = w and w.focused and w.cursor
        if info and c and c >= 1 and c <= 8 then
            local r
            for _, q in ipairs(w.rows or {}) do if q.id == c then r = q end end
            local top
            for _, l in ipairs(info.lines or {}) do if not top or l.y < top.y or (l.y == top.y and l.x < top.x) then top = l end end
            local id = r and top and join(words_at(w, r.x, r.y + r.h / 2, r.x + r.w, r.y + r.h + 2)):match('%d') and Z.find(top.text)
            if id then
                -- (believed once it has said the same for a moment: it can be a frame behind the cursor)
                local key = n .. c .. ':' .. id
                if Z.says == key then if os.clock() - Z.said > 0.1 then Z.ids[n][c] = id end else Z.says, Z.said = key, os.clock() end
            end
        end
    end
end

local CELL, GAP = 74, 8
local function buttons(w) local t = {}; for _, r in ipairs(w.rows or {}) do if (r.text or '') ~= '' then t[#t + 1] = r end end return t end
local SIDE = 150
-- OK and Cancel stand one over the other beside the slots, as in the game's window: its arrow keys go between them that way
local function beside(w)
    local list, last = buttons(w), 0
    for _, r in ipairs(w.rows or {}) do if (r.text or '') == '' and r.w < 60 then last = math.max(last, r.x + r.w) end end
    for _, r in ipairs(list) do if r.x < last then return false end end
    return #list > 0
end
function Z.measure(u, k)
    u.title = TITLE[u.name]
    local kind = Z.IS[u.name]
    if kind == 'amount' then return 420 * k, 182 * k, 0 end
    if kind == 'post' then return 4 * CELL * k + 3 * GAP * k + 60 * k, 168 * k, 0 end
    if beside(u.w) then return (4 * CELL + 3 * GAP + 60 + SIDE) * k, (26 + 44 + 2 * CELL + GAP + 44 + 24) * k, 0 end
    return (4 * CELL + 3 * GAP + 60) * k, (26 + 44 + 2 * CELL + GAP + 44 + (#buttons(u.w) > 0 and 54 or 24)) * k, 0
end
local function fit(s, size, w) while #s > 4 and L.width(s, size) > w do s = s:sub(1, -2) end return s end
function Z.draw(dl, u, x, y, pw, ph, k, mouse)
    local w, now, kind = u.w, os.clock(), Z.IS[u.name]
    local spots = {}
    local lit = w.focused and w.cursor
    local pulse = 0.92 + 0.08 * math.sin(now * 4)
    local hand
    local function foot(by)                                        -- its buttons, side by side
        local list = buttons(w)
        local bw = (pw - 50 * k) / math.max(1, #list)
        for i, r in ipairs(list) do
            local bx = x + 25 * k + (i - 1) * bw
            if r.id == lit then L.three(dl, 'glass/select', bx, by, bw, 42 * k, 0.11, 1.38, pulse); hand = { bx, by + 21 * k } end
            L.text(dl, r.text, bx + bw / 2, by + 8 * k, 26 * k, r.disabled and L.GREY or r.id == lit and L.WHITE or L.SOFT, 0.5)
            spots[#spots + 1] = { bx, by, bw, 42 * k, r }
        end
    end
    if kind == 'amount' then
        local main = w.rows and w.rows[1] or { x = w.x + 34, y = w.y + 22, w = 24, h = 16 }
        local sum, of, place
        if u.name == 'itemctrl' then
            sum, of = join(words_at(w, main.x, main.y - 3, main.x + 50, main.y + main.h + 3)):gsub('%s', ''):match('^(%d+)/(%d+)')
        else
            sum = join(words_at(w, main.x - 4, main.y - 3, main.x + main.w, main.y + main.h + 3)):gsub('%D', '')
            of = join(words_at(w, main.x, main.y + main.h - 2, w.x + w.w, main.y + main.h + 22)):match('/%s*([%d,]+)')
            place = tonumber((join(words_at(w, w.rows and w.rows[3] and w.rows[3].x + 6 or main.x + main.w + 20, main.y - 4, w.x + w.w, main.y + 12)):match('^%d$')))
        end
        if not sum or sum == '' then error('its amount can\'t be read') end
        local size, cx = 46 * k, x + pw / 2
        L.text(dl, commas(sum), cx, y + 34 * k, size, L.WHITE, 0.5, true)
        if of then L.text(dl, 'of ' .. commas(of) .. (place and ' gil' or ''), cx, y + 106 * k, 25 * k, L.SOFT, 0.5) end
        if place then L.text(dl, 'Changing the ' .. (PLACES[place] or 'amount'), cx, y + 134 * k, 22 * k, L.GOLD, 0.5) end
        L.image(dl, 'ui/arrow_left', x + 34 * k, y + 44 * k, 25 * k, 30 * k); L.image(dl, 'ui/arrow_right', x + pw - 59 * k, y + 44 * k, 25 * k, 30 * k)
        L.image(dl, 'glass/scroll_up', cx - 11 * k, y + 22 * k, 22 * k, 13 * k); L.image(dl, 'glass/scroll_down', cx - 11 * k, y + 86 * k, 22 * k, 13 * k)
        if mouse and w.focused then
            local hover, click, wheel, mx, my = L.mouse('pane ' .. u.name, x, y, pw, ph)
            if hover and wheel ~= 0 then L.press(u.name, nil, wheel > 0 and 'up' or 'down') end
            if click then L.press(u.name, nil, mx < x + 80 * k and 'left' or mx > x + pw - 80 * k and 'right' or my < y + 38 * k and 'up' or my > y + 82 * k and my < y + 104 * k and 'down' or 'select') end
        end
        return
    end
    if kind == 'post' then                                         -- one parcel: who it's from, and what to do with it
        local said, name = {}, nil
        for _, l in ipairs(w.lines or {}) do if l.y < w.y + 45 then said[#said + 1] = l end end
        table.sort(said, function (a, b) return a.y < b.y end)
        L.text(dl, 'From', x + 32 * k, y + 38 * k, 23 * k, L.GOLD)
        name = said[2] and said[2].text or ''
        L.text(dl, fit(name, 28 * k, pw - 120 * k), x + 92 * k, y + 34 * k, 28 * k, L.WHITE)
        foot(y + ph - 66 * k)
    else
        local ids, gil, who = Z.ids[u.name], nil, nil
        for _, r in ipairs(w.rows or {}) do if r.w > 60 and r.h < 24 then gil = r end end
        local first = w.rows and w.rows[1] or { y = w.y + 22 }
        local sum = join(words_at(w, w.x + 58, w.y, w.x + w.w - 10, first.y - 1)):gsub('%D', '')
        for _, l in ipairs(words_at(w, w.x, w.y, w.x + 90, first.y - 1)) do if (l.text or ''):find('%a%a') then who = l.text end end
        if u.name == 'trade' or u.name == 'gift' then L.text(dl, fit(who or '', 26 * k, 170 * k), x + 32 * k, y + 26 * k, 26 * k, L.SOFT) end
        if gil and gil.id == lit then L.three(dl, 'glass/select', x + pw / 2 - 10 * k, y + 20 * k, pw / 2 - 6 * k, 40 * k, 0.11, 1.38, pulse); hand = { x + pw / 2 - 10 * k, y + 40 * k } end
        L.text(dl, commas(sum ~= '' and sum or 0) .. ' G', x + pw - 36 * k, y + 26 * k, 26 * k, gil and gil.id == lit and L.WHITE or L.GOLD, 1)
        if gil then spots[#spots + 1] = { x + pw / 2, y + 20 * k, pw / 2 - 16 * k, 40 * k, gil } end
        local says
        for _, r in ipairs(w.rows or {}) do if r.id >= 1 and r.id <= 8 and r.w < 60 and (r.text or '') == '' then
            local n = r.id - 1
            local cx, cy = x + (30 + (n % 4) * (CELL + GAP)) * k, y + (70 + math.floor(n / 4) * (CELL + GAP)) * k
            local z, on = CELL * k, r.id == lit
            dl:AddRectFilled({ cx, cy }, { cx + z, cy + z }, L.rgba(0.01, 0.05, 0.11, 0.70), 6 * k)
            L.image(dl, 'glass/row_dark', cx, cy, z, z, 0.35)
            if on then
                local g = L.rgba(1, 0.86, 0.45, pulse)
                for i = 0, 2 do dl:AddRect({ cx - i * k, cy - i * k }, { cx + z + i * k, cy + z + i * k }, g, 6 * k) end
                hand = { cx, cy + z / 2 }
            end
            local count = join(words_at(w, r.x, r.y + r.h / 2, r.x + r.w, r.y + r.h + 2)):gsub('%D', '')
            local id = ids[r.id]
            local post = u.name == 'post1' or u.name == 'delivery'
            local info = id and L.itemdata(id)
            local one = not (info and (info.stack or 1) > 1)        -- (what doesn't stack has no number on it, there or not)
            local there = count ~= '' or one and (u.name == 'handover' and Z.put[r.id] or (post or u.name ~= 'handover') and id) or u.name == 'trade' and Z.mine[r.id] ~= nil
            local money = post and Z.gil[u.name][r.id]
            if money then
                L.image(dl, 'ui/gil', cx + 14 * k, cy + 14 * k, z - 28 * k, z - 28 * k)
                if on then says = commas(money) .. ' gil' end
            elseif post and id or there then
                if not (id and L.item(dl, id, cx + 5 * k, cy + 5 * k, z - 10 * k)) then L.image(dl, 'menu/items', cx + 12 * k, cy + 12 * k, z - 24 * k, z - 24 * k, 0.6) end
                if count ~= '' and count ~= '1' then L.text(dl, count, cx + z - 5 * k, cy + z - 27 * k, 24 * k, L.WHITE, 1, true) end
                if on then local i = id and L.itemdata(id); says = i and i.name or 'Something from your bag' end
            elseif on then says = 'Empty' end
            spots[#spots + 1] = { cx, cy, z, z, r }
        end end
        if says then L.text(dl, fit(says, 25 * k, pw - 60 * k), x + pw / 2, y + (78 + 2 * CELL + GAP) * k, 25 * k, says == 'Empty' and L.GREY or L.WHITE, 0.5) end
        if beside(w) then
            local bx, bw = x + (30 + 4 * CELL + 3 * GAP + 12) * k, (SIDE - 6) * k
            for i, r in ipairs(buttons(w)) do
                local by = y + (70 + (i - 1) * (CELL + GAP) + CELL / 2 - 21) * k
                if r.id == lit then L.three(dl, 'glass/select', bx, by, bw, 42 * k, 0.11, 1.38, pulse); hand = { bx, by + 21 * k } end
                L.text(dl, r.text, bx + bw / 2, by + 8 * k, 26 * k, r.disabled and L.GREY or r.id == lit and L.WHITE or L.SOFT, 0.5)
                spots[#spots + 1] = { bx, by, bw, 42 * k, r }
            end
        else foot(y + ph - 62 * k) end
    end
    if mouse then
        local hover, click, _, mx, my = L.mouse('pane ' .. u.name, x, y, pw, ph)
        if hover then for _, s in ipairs(spots) do
            if mx >= s[1] and mx < s[1] + s[3] and my >= s[2] and my < s[2] + s[4] then
                if s[5].id ~= lit then dl:AddRectFilled({ s[1], s[2] }, { s[1] + s[3], s[2] + s[4] }, L.rgba(0.5, 0.9, 1, 0.16), 6 * k) end
                if click and w.focused and not s[5].disabled then L.press(u.name, s[5].id) end
            end
        end end
    end
    if hand then L.image(dl, 'ui/cursor_hand', math.max(3 * k, hand[1] - 40 * k) + math.sin(now * 5) * 3 * k, hand[2] - 17 * k, 50 * k, 34 * k) end
end
return Z
