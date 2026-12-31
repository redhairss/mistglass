-- The buffs you want to have: the ones that are missing, or about to run out, with their icons. You pick them, for each job.
-- What is wanted is kept in the settings under wanted: wanted[job] = { food = true, s126 = true } (s and a number: any status effect by its own).
local L, H = require('mist.lib'), require('mist.hud')
local B = { data = nil, st = nil }
B.CELL, B.ICON = 96, 50
-- key, name, the status effects that count as it (the first one's icon is shown)
B.KINDS = {
    { 'food', 'Food', { 251 } }, { 'protect', 'Protect', { 40 } }, { 'shell', 'Shell', { 41 } }, { 'haste', 'Haste', { 33, 580 } }, { 'refresh', 'Refresh', { 43 } }, { 'regen', 'Regen', { 42 } },
    { 'reraise', 'Reraise', { 113 } }, { 'phalanx', 'Phalanx', { 116 } }, { 'stoneskin', 'Stoneskin', { 37 } }, { 'blink', 'Blink', { 36 } }, { 'aquaveil', 'Aquaveil', { 39 } }, { 'shadows', 'Utsusemi', { 66, 444, 445, 446 } },
    { 'enspell', 'Enspell', { 94, 95, 96, 97, 98, 99, 274, 277, 278, 279, 280, 281, 282, 288 } }, { 'spikes', 'Spikes', { 34, 35, 38, 173 } }, { 'signet', 'Signet', { 253, 256, 268, 512 } }, { 'ring', 'EXP ring', { 249 } },
    { 'hasso', 'Hasso', { 353 } }, { 'arts', 'Light or Dark Arts', { 358, 359, 401, 402 } }, { 'composure', 'Composure', { 419 } }, { 'solace', 'Afflatus Solace', { 417 } },
}
local KIND = {}
for _, q in ipairs(B.KINDS) do KIND[q[1]] = q end
local FIT = { WHM = 'food protect shell haste reraise stoneskin', RDM = 'food protect shell haste refresh phalanx', BLM = 'food protect shell stoneskin', NIN = 'food shadows haste', SAM = 'food hasso haste', SCH = 'food arts protect shell', PLD = 'food protect shell haste phalanx' }

function B.job() local p = B.st and B.st.player; local j = p and vana.gamedata.jobs[p.main_job or 0]; return j and j.short or nil end
function B.mine(make)
    local j = B.job()
    if not j or not B.data then return {} end
    if type(B.data.wanted[j]) ~= 'table' then if not make then return {} end B.data.wanted[j] = {} end
    return B.data.wanted[j]
end
function B.set(key, on) local m = B.mine(true); m[key] = on and true or nil end
function B.suggest() for k in (FIT[B.job() or ''] or 'food protect shell haste'):gmatch('%S+') do B.set(k, true) end end
function B.clear() local m = B.mine(true); for k in pairs(m) do m[k] = nil end end
-- what nobody wants: ailments, and what enemies cast
local function bad(id) return id < 32 or id >= 128 and id <= 149 or id == 156 or id == 167 or id == 168 or id == 174 or id == 175 or id >= 186 and id <= 194 end
local function own_name(id) local ok, s = pcall(function () return vana.gamedata.status_effects[id].name end); return ok and s or 'Effect ' .. id end
local function kind(key)                           -- a kind of ours, or one status effect
    if KIND[key] then return KIND[key] end
    local id = tonumber(key:match('^s(%d+)$'))
    return id and { key, own_name(id), { id } } or nil
end
function B.others()                                -- the ones added by number, by name
    local t = {}
    for k in pairs(B.mine()) do local q = not KIND[k] and kind(k); if q then t[#t + 1] = q end end
    table.sort(t, function (a, b) return a[2] < b[2] end)
    return t
end
function B.on_now()                                -- what is on you and not on the list yet
    local known, t = {}, {}
    for _, q in ipairs(B.KINDS) do for _, id in ipairs(q[3]) do known[id] = true end end
    for _, id in ipairs(B.st and B.st.mine or {}) do
        if not known[id] and not bad(id) and vana.gamedata.status_effects[id] and not B.mine()['s' .. id] then known[id] = true; t[#t + 1] = { 's' .. id, own_name(id) } end
    end
    return t
end

-- what is wrong now: { key, name, id, left } (left: it runs out in that many seconds; none: it isn't there)
function B.check(st, warn)
    local out, m = {}, B.mine()
    local function look(q)
        local there, most = false, nil
        for i, id in ipairs(st.mine) do
            for _, want in ipairs(q[3]) do
                if id == want then there = true; local l = st.left[i] or math.huge; most = math.max(most or 0, l) end
            end
        end
        if not there then out[#out + 1] = { q[1], q[2], q[3][1] } elseif most < warn then out[#out + 1] = { q[1], q[2], q[3][1], most } end
    end
    for _, q in ipairs(B.KINDS) do if m[q[1]] then look(q) end end
    for _, q in ipairs(B.others()) do look(q) end
    return out
end
local function city(zone)
    local ok, z = pcall(function () return vana.gamedata.zones[zone] end)
    for _, n in ipairs(ok and z and z.type_names or {}) do if n == 'city' then return true end end
    return false
end
local function quiet(st, o)                        -- no time for it
    local me, now = st.party and st.party.members[1], os.clock()
    if st.zone ~= B.zone then B.zone, B.wait = st.zone, now + 6 end        -- (the icons come a moment after the area does)
    if now < (B.wait or 0) or not me or (me.hp or 0) <= 0 then return true end
    if o.town and city(st.zone) then return true end
    if o.fight then local e = me.target_index and me.target_index ~= 0 and vana.game.entity(me.target_index); return not (e and e.status == 1) end
    return false
end
local SAMPLE = { { 'food', 'Food', 251 }, { 'haste', 'Haste', 33 }, { 'protect', 'Protect', 40, 24 } }
function B.draw(dl, x, y, k, st, o, w, h, editing)
    B.st = st
    local list = not quiet(st, o) and B.check(st, o.warn) or {}
    if #list == 0 then if not editing then return end list = SAMPLE end
    local cell, z, now = B.CELL * k, B.ICON * k, os.clock()
    local n = math.min(#list, math.floor(w / cell + 0.01))
    L.image(dl, 'glass/shade', x - 16 * k, y - 10 * k, n * cell + 32 * k, h + 20 * k, 0.85)
    for i = 1, n do
        local q = list[i]
        if i == n and #list > n then L.text(dl, ('+%d'):format(#list - n + 1), x + (i - 0.5) * cell, y + 8 * k, 30 * k, L.RED, 0.5, true); break end
        local cx = x + (i - 0.5) * cell
        local ix, soon = cx - z / 2, q[4]
        local c = soon and L.YELLOW or L.RED
        H.icon(dl, q[3], ix, y, z, soon and 1 or 0.45, soon)
        dl:AddRect({ ix - 2 * k, y - 2 * k }, { ix + z + 2 * k, y + z + 2 * k }, L.rgba(c[1], c[2], c[3], 0.65 + 0.35 * math.sin(now * 5)), 6 * k)
        if soon then L.text(dl, ('%d'):format(math.max(0, math.ceil(soon))), cx, y + z / 2 - 15 * k, 27 * k, L.WHITE, 0.5, true)
        else                                       -- (a line through it: it isn't there)
            dl:AddLine({ ix + 7 * k, y + z - 7 * k }, { ix + z - 7 * k, y + 7 * k }, L.rgba(c[1], c[2], c[3], 0.95), 4 * k)
        end
        L.text(dl, L.cut(q[2], 19 * k, cell - 6 * k), cx, y + z + 4 * k, 19 * k, c, 0.5)
    end
end
return B
