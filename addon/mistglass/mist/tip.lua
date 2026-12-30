-- What a piece of gear is, on a card beside it: its level and jobs, the game's own words for its stats, its augments, and
-- (in a list) what changes if you wear it. The words are this game's own files' first: VanaCore's tables are another server's.
local L = require('mist.lib')
local bit = require('bit')
local T = { on = true, words = {} }
local RARE, EX, ALL = 0x8000, 0x4000, 20
local cache = {}

local function jobs(mask)
    local t = {}
    for j = 1, 24 do
        local ok, e = pcall(function () return vana.gamedata.jobs[j] end)
        if ok and e and e.short and bit.band(mask, bit.lshift(1, j)) ~= 0 then t[#t + 1] = e.short end
    end
    return #t >= ALL and 'All jobs' or table.concat(t, ' ')
end
local function augments(e)
    local out = {}
    if not e.extra then return out end
    local ok, s = pcall(vana.gamedata.item_stats, { id = e.id, extra = e.extra })
    if not ok or not s then return out, true end                -- (not read yet: asked again)
    for n, v in pairs(s.augments or {}) do
        local how = s.stats and s.stats[n] or {}
        if type(v) == 'number' and v ~= 0 then
            local by = v / (how.unit or 1)
            out[#out + 1] = ('%s %s%s'):format(T.words[n] or how.label or n, (math.abs(by) % 1 < 0.005 and '%+d' or '%+.1f'):format(by), how.percent and '%' or '')
        end
    end
    table.sort(out)
    return out
end
function T.info(e)
    if not e or (e.id or 0) <= 0 then return nil end
    local key = e.id .. ':' .. tostring(e.extra)
    if cache[key] then return cache[key] end
    local ok, g = pcall(function () return vana.game.item and vana.game.item(e.id) end)
    local i = ok and type(g) == 'table' and g.name and g or L.itemdata(e.id)
    if not i then return nil end
    local flags, marks = i.flags or 0, {}
    if bit.band(flags, RARE) ~= 0 then marks[1] = 'Rare' end
    if bit.band(flags, EX) ~= 0 then marks[#marks + 1] = 'Ex' end
    local about = i.description or ''
    if about:find('^[%.%s]*$') then about = '' end
    local more, wait = augments(e)
    local r = { name = i.name, marks = table.concat(marks, ' '), about = about, augments = more,
        who = (i.level or 0) > 0 and 'Lv ' .. i.level .. ((i.item_level or 0) > 0 and ' (item level ' .. i.item_level .. ')' or '') .. '  ' .. jobs(i.jobs or 0) or '' }
    if not wait then cache[key] = r end
    return r
end

-- x = the edge it lies against, from there to the right (side 1) or to the left (side 2); y = the row it belongs to
function T.draw(dl, e, x, y, side, top, foot, k, diff)
    local i = T.on and T.info(e)
    if not i then return false end
    local w, pad = 410 * k, 26 * k
    local room = w - pad * 2
    local rows = {}
    local function add(s, size, col, gap) for n, l in ipairs(L.wrap(s, size, room)) do rows[#rows + 1] = { l, size, col, n == 1 and gap or 0 } end end
    add(i.who, 21 * k, L.GOLD, 0)
    add(i.about, 24 * k, L.WHITE, 8 * k)
    for n, a in ipairs(i.augments) do add(n == 1 and 'Augments: ' .. a or a, 23 * k, { 0.55, 0.85, 1 }, n == 1 and 8 * k or 0) end
    if diff then
        rows[#rows + 1] = { line = true, 0, 14 * k, nil, 4 * k }
        if #diff == 0 then add('No change to your numbers.', 22 * k, L.SOFT, 0) end
        for n = 1, math.min(#diff, 8) do
            local d = diff[n]
            local v = (math.abs(d.by) % 1 < 0.005 and '%+d' or '%+.1f'):format(d.by) .. (d.percent and '%' or '')
            rows[#rows + 1] = { L.cut(d.name, 22 * k, room - 90 * k), 22 * k, L.SOFT, 0, v, d.good and { 0.50, 1, 0.62 } or L.RED }
        end
    end
    local h = 78 * k
    for _, r in ipairs(rows) do h = h + r[4] + r[2] * (r.line and 1 or 1.16) end
    h = math.max(h, 98 * k)
    if side == 2 then x = x - w end
    y = math.max(top, math.min(foot - h, y))
    L.shadow(dl, x, y, w, h, k)
    dl:AddRectFilled({ x + 6 * k, y + 6 * k }, { x + w - 6 * k, y + h - 6 * k }, L.rgba(0.01, 0.05, 0.11, 0.55), 8 * k)
    L.frame(dl, 'glass/frame_dark', x, y, w, h, 0.155, 0.16, 24 * k)
    L.item(dl, e.id, x + pad, y + 16 * k, 40 * k)
    local mw = i.marks ~= '' and L.width(i.marks, 20 * k) + 10 * k or 0
    L.text(dl, L.cut(i.name, 28 * k, room - 50 * k - mw), x + pad + 50 * k, y + 21 * k, 28 * k, L.WHITE)
    if mw > 0 then L.text(dl, i.marks, x + w - pad, y + 26 * k, 20 * k, L.GOLD, 1) end
    local cy = y + 62 * k
    for _, r in ipairs(rows) do
        cy = cy + r[4]
        if r.line then L.three(dl, 'glass/line_gold', x + pad, cy, room, 4 * k, 0.1, 6); cy = cy + r[2]
        else
            L.text(dl, r[1], x + pad, cy, r[2], r[3])
            if r[5] then L.text(dl, r[5], x + w - pad, cy, r[2], r[6], 1) end
            cy = cy + r[2] * 1.16
        end
    end
    return true, x, y, w, h
end

-- which one to show: what the mouse is on once it moves, else what the keys or the controller are on, after a moment.
-- q = the page, at = the chosen row in words, over / chosen = { e, x, y, side, diff }
function T.pick(q, at, over, chosen)
    local imgui = require('imgui')
    local px, py = imgui.GetMousePos()
    local now = os.clock()
    if q.tip_x and (px ~= q.tip_x or py ~= q.tip_y) then q.tip_mouse = true end
    q.tip_x, q.tip_y = px, py
    if at ~= q.tip_at then
        if not imgui.IsMouseClicked(0) then q.tip_mouse = nil end          -- (the keys moved it, not a click)
        q.tip_at, q.tip_since = at, now
    end
    if q.tip_mouse then return over end
    return now - q.tip_since > 0.2 and chosen or nil
end
return T
