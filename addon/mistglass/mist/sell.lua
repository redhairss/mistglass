-- Selling at a shop: each row of the list gets a mark. A warning where something still needs the item (a quest, a gear set, an
-- outfit, what you wear), a tick where nothing known does, and no mark at all where that can't be told. It never sells anything.
-- What quests need comes from Wayfarer (1.16.0 on): asked with 'keep?', answered, and sent again when it changes, as 'keep'.
local L = require('mist.lib')
local S = { on = false, keep = nil }
local GREEN, AMBER = { 0.50, 1, 0.58 }, { 1, 0.70, 0.30 }
function S.hear(e)
    if e.from ~= 'wayfarer' or e.topic ~= 'keep' or type(e.data) ~= 'table' or type(e.data.items) ~= 'table' then return end
    local t = {}
    for _, r in ipairs(e.data.items) do
        local id = type(r) == 'table' and tonumber(r[1])
        if id then t[id] = { quest = tostring(r[3] or ''), more = tonumber(r[4]) or 0 } end
    end
    S.keep, S.asked, S.version = t, nil, (S.version or 0) + 1
end
function S.ask()
    local ok, yes = pcall(function () return vana.addons.send('wayfarer', 'keep?', true) end)
    S.asked = os.clock()
    if not (ok and yes == true) then S.asked = -99; S.keep = nil end      -- (not loaded: what it said before may be old)
end
-- which windows are up, each frame (panes.lua). Buy and Sell open the same window, 'shop': which of the two it is, is the row
-- the shop's own menu was left on (the second is Sell, in every language)
function S.see(names, up)
    if S.off then S.on = false; return end
    local now, shop, with = os.clock(), false, false
    for _, n in ipairs(names) do
        if n == 'shopmain' or n == 'shopsell' then shop = true end
        if n == 'shop' or n == 'shopbuy' or n == 'itemctrl' then with = true end
        if n == 'shopmain' then
            local ok, w = pcall(vana.gameui.window, n)
            if ok and w and (w.cursor or 0) > 0 then S.row = w.cursor end
        end
    end
    if shop then
        if not S.shop then S.shop = true; S.ask(); S.made = nil end
        S.at = now
    elseif S.shop then if with then S.at = now elseif now - (S.at or 0) > 0.6 then S.shop, S.made, S.row = nil, nil, nil end end
    S.on = S.shop and S.row == 2 and up.shop ~= nil or false
    if S.on and not S.keep and not S.told and S.asked and now - S.asked > 2 then
        S.told = true
        if S.say then S.say('what quests still need can\'t be marked while selling: that takes the Wayfarer add-on, 1.16.0 or newer.') end
    end
end
-- money of a kind, and things people collect: no quest asks for them by name, but nobody should be told to sell them
local PRECIOUS = { ' Seal$', ' Crest$', '[Bb]eastcoin$', 'Byne Bill$', 'piece$', 'shell$', ' Voucher', ' Coupon', ' Key$', ' Crystal$', ' Cluster$', 'Testimony$', ' Cell$', 'Alexandrite', 'Plasm' }
local GEAR = { armor = true, weapon = true }
local function flagged(i, name) for _, f in ipairs(i.flag_names or {}) do if f == name then return true end end end
-- everything of yours that names an item: { [id] = words }
local function mine()
    local now = os.clock()
    if S.made and now - S.made_at < 1 and now >= S.made_at then return S.made end
    local t, d = {}, S.data or {}
    local function put(id, s) id = tonumber(id); if id and id > 0 and id < 65535 and not t[id] then t[id] = s end end
    local ok, eq = pcall(vana.game.equipment)
    local okb, bag = pcall(vana.game.container, 0)
    bag = okb and type(bag) == 'table' and bag or {}
    for _, s in pairs(ok and type(eq) == 'table' and eq or {}) do
        if type(s) == 'table' and (s.index or 0) > 0 then
            local b = (s.container or 0) == 0 and bag or select(2, pcall(vana.game.container, s.container))
            local e = type(b) == 'table' and b[s.index]
            if type(e) == 'table' then put(e.id, 'You are wearing one.') end
        end
    end
    for job, j in pairs(d.gearsets and d.gearsets.jobs or {}) do for _, q in ipairs(type(j) == 'table' and j.list or {}) do for _, p in pairs(q.pieces or {}) do
        if type(p) == 'table' then put(p.id, ('In your gear set %s (%s).'):format(q.name, job)) end
    end end end
    for _, q in ipairs(d.outfits and d.outfits.list or {}) do for _, p in pairs(q.pieces or {}) do put(type(p) == 'table' and p.id or p, ('In your outfit %s.'):format(q.name)) end end
    for _, q in ipairs(d.watched and d.watched.list or {}) do put(q.id, 'On your item watch.') end
    for i, e in pairs(bag) do
        if type(i) == 'number' and type(e) == 'table' and (e.id or 0) > 0 then
            if (e.price or 0) > 0 then put(e.id, 'In your bazaar.') elseif (e.flags or 0) ~= 0 then put(e.id, 'In use, or locked.') end
        end
    end
    S.made, S.made_at = t, now
    return t
end
-- 'keep', 'safe' or nil, and why
function S.says(id)
    local i = id and L.itemdata(id, true)
    if not i then return nil, 'Mistglass does not know this one.' end
    local q = S.keep and S.keep[id]
    if q then return 'keep', ('Keep it: %s still needs it%s.'):format(q.quest ~= '' and q.quest or 'a quest', q.more > 0 and (q.more == 1 and ', and one more quest' or (', and %d more quests'):format(q.more)) or '') end
    local own = mine()[id]
    if own then return 'keep', own end
    local rare, ex = flagged(i, 'rare'), flagged(i, 'ex')
    if rare or ex then return 'keep', (rare and ex and 'Rare and Ex' or rare and 'Rare' or 'Ex') .. ': it can be hard to get again.' end
    if flagged(i, 'nosale') then return nil, 'Shops do not take this one.' end
    if i.category == 'currency' then return 'keep', 'A currency: somebody takes it for more than gil.' end
    local name = i.name or ''
    for _, p in ipairs(PRECIOUS) do if name:find(p) then return nil, 'No quest of yours asks for it, but it may have another use.' end end
    if not S.keep then return nil, 'Whether a quest needs it is not known: that takes Wayfarer 1.16.0.' end
    if GEAR[i.category or ''] then return nil, 'No quest or set of yours has it. It is gear, so have a look at it first.' end
    if i.category ~= 'general' and i.category ~= 'usable' then return nil, 'No quest or set of yours has it. Have a look at it first.' end
    return 'safe', 'No quest, set or outfit of yours needs it.'
end
-- a mark beside a row: an amber sign, or a green tick
function S.mark(dl, what, cx, cy, s)
    if what == 'keep' then
        dl:AddTriangleFilled({ cx, cy - s * 0.56 }, { cx + s * 0.62, cy + s * 0.50 }, { cx - s * 0.62, cy + s * 0.50 }, L.rgba(0.05, 0.04, 0.03, 0.95))
        dl:AddTriangleFilled({ cx, cy - s * 0.42 }, { cx + s * 0.48, cy + s * 0.41 }, { cx - s * 0.48, cy + s * 0.41 }, L.rgba(AMBER[1], AMBER[2], AMBER[3], 1))
        dl:AddRectFilled({ cx - s * 0.055, cy - s * 0.16 }, { cx + s * 0.055, cy + s * 0.14 }, L.rgba(0.10, 0.06, 0.02, 1), 0)
        dl:AddRectFilled({ cx - s * 0.055, cy + s * 0.22 }, { cx + s * 0.055, cy + s * 0.33 }, L.rgba(0.10, 0.06, 0.02, 1), 0)
    elseif what == 'safe' then require('mist.marks').tick(dl, cx, cy, s * 0.8) end
end
S.FOOT = 82
-- under the list: what is known about the one the cursor is on
function S.foot(dl, x, y, w, k, id, says)
    local what, why = (says or S.says)(id)
    if not why then return end
    L.three(dl, 'glass/line_gold', x + 16 * k, y, w - 32 * k, 4 * k, 0.1, 6)
    local size, left = 21 * k, x + 24 * k
    if what then S.mark(dl, what == 'give' and 'safe' or what == 'no' and 'keep' or what, left + 9 * k, y + 21 * k, 20 * k); left = left + 28 * k end
    for n, s in ipairs(L.wrap(why, size, x + w - 20 * k - left)) do if n <= 2 then L.text(dl, s, left, y + (9 + (n - 1) * 24) * k, size, (what == 'keep' or what == 'no') and AMBER or (what == 'safe' or what == 'give') and GREEN or L.SOFT) end end
end
return S
