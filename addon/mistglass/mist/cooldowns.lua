-- Cooldowns: what you've used that isn't ready again yet, soonest first, each with its time left and a thin bar.
-- The game keeps the timers (vana.game.recasts: abilities by timer number, spells by spell number, in 1/60 s).
local L, S = require('mist.lib'), require('mist.statuses')
local bit = require('bit')
local D = { rows = {}, used = {} }
local seen, next_look = {}, 0
local FLASH = 3                                   -- seconds "Ready" stays
D.ROW = 36                                        -- a row's height, for the piece's box

local function has(bits, n)
    local b = bits and bits:byte(math.floor(n / 8) + 1)
    return b ~= nil and bit.band(b, bit.lshift(1, n % 8)) ~= 0
end
-- timer number -> its abilities. Several can share one (every samba, every roll, every one-hour ability)
local timers, by_name
local function index()
    timers, by_name = {}, {}
    for id, a in pairs(vana.gamedata.abilities) do
        if a.name and a.recast_id then
            timers[a.recast_id] = timers[a.recast_id] or {}
            table.insert(timers[a.recast_id], { id = id, name = a.name })
            if by_name[a.name] == nil then by_name[a.name] = a.recast_id end
        end
    end
    for _, l in pairs(timers) do table.sort(l, function (a, b) return a.id < b.id end) end
end
-- "Name uses Berserk.": which one of a shared timer it was
function D.text_in(e, me)
    if not me or not e.message then return end
    local s = e.message:gsub('[\30\31].', ''):gsub('\127.', '')
    if s:sub(1, #me + 6) ~= me .. ' uses ' then return end
    if not timers then index() end
    local what = s:sub(#me + 7):match('^(.-)%.') or s:sub(#me + 7)
    if by_name[what] then D.used[by_name[what]] = what end
end
local GROUP = { [0] = 'One-hour ability', [173] = 'Blood Pact: Rage', [174] = 'Blood Pact: Ward', [193] = 'Phantom Roll', [195] = 'Quick Draw', [210] = 'Maneuvers', [216] = 'Sambas',
    [217] = 'Waltzes', [218] = 'Jigs', [220] = 'Steps', [221] = 'Flourishes I', [222] = 'Flourishes II', [226] = 'Flourishes III', [231] = 'Stratagems', [102] = 'Ready', [10] = 'Runes' }
local function ability(timer, bits)               -- its name, or nil when it's none of yours
    if not timers then index() end
    local mine, n, held = nil, 0, false
    for _, a in ipairs(timers[timer] or {}) do
        if has(bits, a.id + 512) then
            if a.name == D.used[timer] then return a.name end
            held = true
            if a.name ~= GROUP[timer] then mine, n = a.name, n + 1 end
        end
    end
    if not held then return nil end
    return n == 1 and mine or GROUP[timer] or mine
end
local icons
local function icon(name, spell)                  -- the status it gives, if there's a picture of it; else the menu's
    if not icons then
        icons = {}
        for id, e in pairs(vana.gamedata.status_effects or {}) do
            if type(e) == 'table' and e.name and S[id] and (icons[e.name] == nil or id < icons[e.name]) then icons[e.name] = id end
        end
    end
    local id = icons[name] or icons[(name:gsub(' [IV]+$', ''))]
    return id and 'status/' .. S[id][1] or spell and 'menu/magic' or 'menu/abilities'
end

D.icon = icon

local function look(o, now)
    local r = vana.game.recasts() or {}
    local bits, live = vana.game.abilities(), {}
    local function add(key, name, left, spell)
        local s = seen[key]
        if not s or s.ready or left > s.left + 1 then s = { key = key, full = left, icon = icon(name, spell) }; seen[key] = s end   -- (used, or used again)
        s.name, s.left, s.at, s.full = name, left, now, math.max(s.full, left)
        live[key] = true
    end
    if o.abilities then
        for t, v in pairs(r.abilities or {}) do
            local name = v > 0 and ability(t, bits)
            if name then add('a' .. t, name, v / 60) end
        end
    end
    if o.spells or o.trusts then
        for id, v in pairs(r.spells or {}) do
            local s = v > 0 and vana.gamedata.spells[id]
            if s and s.name then
                local trust = s.type == 'trust'
                if (trust and o.trusts) or (not trust and o.spells) then add('s' .. id, s.name, v / 60, true) end
            end
        end
    end
    for key, s in pairs(seen) do
        if s.ready then if now - s.ready > FLASH then seen[key] = nil end
        elseif not live[key] then                 -- it ran out: "Ready" for a moment. Gone earlier than that (another job, a zone): no word of it
            if o.flash and s.left - (now - s.at) < 1.5 then s.ready = now else seen[key] = nil end
        end
    end
end
function D.forget() seen, next_look = {}, 0 end
function D.fresh() D.forget(); icons, timers, by_name = nil, nil, nil end

local EXAMPLE = { { name = 'Provoke', left = 12, full = 30, icon = 'menu/abilities' }, { name = 'Berserk', left = 171, full = 300, icon = 'status/berserk' }, { name = 'Cure IV', ready = 0, full = 10, icon = 'menu/magic' } }
function D.time(s)
    s = math.ceil(s)
    if s >= 3600 then return ('%d:%02d:%02d'):format(math.floor(s / 3600), math.floor(s / 60) % 60, s % 60) end
    return s >= 60 and ('%d:%02d'):format(math.floor(s / 60), s % 60) or tostring(s)
end
function D.draw(dl, x, y, k, st, o, w, h, editing)
    local now = os.clock()
    if now >= next_look then next_look = now + 0.1; look(o, now) end
    local rows = {}
    for _, s in pairs(seen) do
        s.now = s.ready and 0 or math.max(0, s.left - (now - s.at))
        if s.full >= o.least then rows[#rows + 1] = s end
    end
    table.sort(rows, function (a, b)
        if a.now ~= b.now then return a.now < b.now end
        return a.key < b.key
    end)
    if #rows == 0 and editing then rows = EXAMPLE; for _, s in ipairs(rows) do s.now = s.left or 0 end end
    D.rows = rows
    local n = math.min(#rows, o.rows)
    if n == 0 then return end
    local rh = D.ROW * k
    local top = o.grow_up and y + h - n * rh or y
    L.image(dl, 'glass/shade', x - 22 * k, top - 12 * k, w + 44 * k, n * rh + 24 * k, 0.8)
    for i = 1, n do
        local s = rows[o.grow_up and n + 1 - i or i]            -- (the soonest is always at the piece's own edge)
        local ry, z = top + (i - 1) * rh, 30 * k
        local a = s.ready and not editing and math.max(0, math.min(1, (FLASH - (now - s.ready)) / 0.8)) or 1
        L.image(dl, s.icon, x, ry + 2 * k, z, z, a)
        local tx, size = x + z + 9 * k, 23 * k
        local time = s.ready and 'Ready' or D.time(s.now)
        local tw = L.width(time, size)
        local name = s.name
        if L.width(name, size) > w - z - 20 * k - tw then
            while #name > 3 and L.width(name .. '..', size) > w - z - 20 * k - tw do name = name:sub(1, -2) end
            name = name:gsub(' $', '') .. '..'
        end
        L.text(dl, name, tx, ry, size, L.WHITE, 0, false, a)
        L.text(dl, time, x + w, ry, size, s.ready and L.GOLD or s.now <= 5 and L.YELLOW or L.SOFT, 1, false, a)
        local bx, by, bw, bh = tx, ry + 27 * k, x + w - tx, math.max(2, 4 * k)
        dl:AddRectFilled({ bx, by }, { bx + bw, by + bh }, L.rgba(0.01, 0.05, 0.12, 0.85 * a), 0)
        local part = s.ready and 1 or 1 - s.now / math.max(0.1, s.full)      -- (it fills up as it comes back)
        if s.ready then L.part(dl, 'glass/gauge_fill', bx, by, bw, bh, 1, a, 1, 0.86, 0.45)
        else L.part(dl, 'glass/gauge_fill', bx, by, bw, bh, part, a, 0.45, 0.88, 1) end
    end
end
return D
