-- Your automaton: its HP, MP and TP (the server's pet status), the maneuvers on you with their time left, and how close it came
-- to an overload. The server says the chance itself after each maneuver; it isn't told again while the burden wears off, so what
-- is shown is always "at the last use", never a guess at what it is by now.
local L = require('mist.lib')
local A = { risk = {} }
A.ELEMENTS = { { 'Fire', 1, 0.45, 0.35 }, { 'Ice', 0.62, 0.92, 1 }, { 'Wind', 0.50, 1, 0.55 }, { 'Earth', 0.92, 0.74, 0.40 }, { 'Thunder', 0.86, 0.60, 1 }, { 'Water', 0.42, 0.62, 1 }, { 'Light', 1, 0.97, 0.78 }, { 'Dark', 0.66, 0.52, 0.80 } }
local PUP, OVERLOAD, FIRST, ABILITY = 18, 299, 300, 141          -- (status 300 to 307 and abilities 141 to 148: fire, ice, wind, earth, thunder, water, light, dark)
local CHANCE, OVERLOADED = 798, 799                              -- (the server's messages: "overload chance" and "overloaded")
local STALE = 90
local OTHERS = {}
for n in ('Carbuncle Fenrir Ifrit Titan Leviathan Garuda Shiva Ramuh Diabolos Odin Alexander Atomos Siren Wyvern'):gmatch('%a+') do OTHERS[n] = true end
function A.packet(e)                                              -- your job's own data (0x044, job 18): the automaton's name
    local d = e.data
    if e.id ~= 0x044 or type(d) ~= 'string' or d:byte(5) ~= PUP or #d < 0x68 then return end
    local n = d:sub(0x59, 0x68):match('^%a[%a%-\' ]+')
    if n and #n >= 3 then A.name = n end
end
function A.heard(act)                                             -- (action.lua reads the packet)
    if not A.me or act.actor ~= A.me or act.kind ~= 6 then return end
    for _, t in ipairs(act.targets) do for _, r in ipairs(t) do
        if r.msg == CHANCE or r.msg == OVERLOADED then
            local i = act.id - ABILITY + 1
            if i >= 1 and i <= 8 then A.risk[i] = { n = math.min(100, r.n), at = os.clock(), over = r.msg == OVERLOADED }; A.last = i end
            return
        end
    end end
end
require('mist.action').hear(A.heard)
function A.job(st) local p = st and st.player; return p and (p.main_job == PUP or p.sub_job == PUP) or false end
-- the automaton that is out, or nil. A puppetmaster can have another kind of pet from the second job
function A.pet(st)
    if not A.job(st) then return end
    local ok, p = pcall(vana.game.pet)
    if not ok or not p then return end
    local name = p.name or ''
    if name:find(' Spirit$') or name:find('Spirit$') or OTHERS[name] and name ~= A.name then return end
    local o = st.player.main_job == PUP and st.player.sub_job or st.player.main_job
    if A.name and name ~= '' and name ~= A.name and (o == 9 or o == 14 or o == 15) then return end      -- (a beast, a wyvern or an avatar)
    return p
end
function A.maneuvers(st)                                          -- { element, seconds left }, the oldest first as the game has them
    local t, over = {}, nil
    for i, id in ipairs(st.mine or {}) do
        if id >= FIRST and id < FIRST + 8 then t[#t + 1] = { id - FIRST + 1, st.left and st.left[i] or nil }
        elseif id == OVERLOAD then over = st.left and st.left[i] or 0 end
    end
    return t, over
end
function A.tick(st)
    A.me = st.party and st.party.members[1] and st.party.members[1].id
    if next(A.risk) and not A.pet(st) then
        A.gone = A.gone or os.clock()
        if os.clock() - A.gone > 3 then A.risk, A.last = {}, nil end
    else A.gone = nil end
end
function A.risks()                                                -- the elements used lately, the newest first
    local t, now = {}, os.clock()
    for i, r in pairs(A.risk) do if now - r.at < STALE and now >= r.at then t[#t + 1] = { i, r.n, now - r.at, r.over } end end
    table.sort(t, function (a, b) if a[3] ~= b[3] then return a[3] < b[3] end return a[1] < b[1] end)
    return t
end
local function orb(dl, x, y, r, i, a)
    local e = A.ELEMENTS[i]
    dl:AddCircleFilled({ x, y }, r, L.rgba(0.02, 0.05, 0.10, 0.9 * a), 24)
    dl:AddCircleFilled({ x, y }, r * 0.84, L.rgba(e[2] * 0.75, e[3] * 0.75, e[4] * 0.75, a), 24)
    dl:AddCircleFilled({ x - r * 0.18, y - r * 0.22 }, r * 0.48, L.rgba(e[2], e[3], e[4], a), 20)
end
A.orb = orb
local function secs(s) return s and s > 0 and (s >= 100 and ('%d:%02d'):format(math.floor(s / 60), s % 60) or tostring(math.floor(s + 0.5))) or '' end
function A.draw(dl, x, y, k, st, o, w, h, editing)
    local p, list, over = A.pet(st), A.maneuvers(st)
    local risks = o.risk and A.risks() or {}
    if not p then
        if not editing then return end
        p, list, over, risks = { name = 'Automaton', hpp = 82, mpp = 55, tp = 1240 }, { { 1, 48 }, { 1, 31 }, { 7, 12 } }, nil, o.risk and { { 1, 12, 3 }, { 7, 0, 30 } } or {}
    end
    L.image(dl, 'glass/shade', x - 18 * k, y - 10 * k, w + 36 * k, h + 20 * k, 0.85)
    local hp = math.max(0, math.min(100, p.hpp or 0))
    L.text(dl, L.cut((p.name or '') ~= '' and p.name or A.name or 'Automaton', 25 * k, w - 110 * k), x, y, 25 * k, L.WHITE, 0, true)
    L.text(dl, ('TP %d'):format(p.tp or 0), x + w, y + 3 * k, 21 * k, (p.tp or 0) >= 1000 and L.GOLD or L.SOFT, 1)
    for i, b in ipairs({ { 'HP', hp, 0.55, 1, 0.70 }, { 'MP', math.max(0, math.min(100, p.mpp or 0)), 0.55, 0.80, 1 } }) do
        local by = y + (11 + i * 23) * k
        local low = i == 1 and hp <= 30
        L.text(dl, b[1], x, by, 20 * k, L.GOLD)
        L.image(dl, 'glass/line_empty', x + 34 * k, by + 8 * k, w - 92 * k, 7 * k, 0.9)
        L.part(dl, 'glass/line_fill', x + 34 * k, by + 8 * k, w - 92 * k, 7 * k, b[2] / 100, 1, low and 1 or b[3], low and 0.45 or b[4], low and 0.40 or b[5])
        L.text(dl, ('%d%%'):format(b[2]), x + w, by, 20 * k, low and L.RED or L.WHITE, 1)
    end
    local my, each = y + 100 * k, w / 3
    for i = 1, 3 do                                               -- three places: what is up, and how long
        local m, cx = list[i], x + (i - 1) * each + 15 * k
        if m then
            local short = m[2] and m[2] > 0 and m[2] <= 10
            orb(dl, cx, my, 13 * k, m[1], short and 0.65 + 0.35 * math.sin(os.clock() * 8) or 1)
            L.text(dl, secs(m[2]), cx + 20 * k, my - 12 * k, 22 * k, short and L.YELLOW or L.WHITE)
        else dl:AddCircleFilled({ cx, my }, 7 * k, L.rgba(0.5, 0.6, 0.75, 0.28), 20) end
    end
    local ry = y + 122 * k
    if over then
        L.image(dl, 'glass/row_pick', x - 8 * k, ry, w + 16 * k, 28 * k, 0.6 + 0.3 * math.sin(os.clock() * 6))
        L.text(dl, 'Overloaded' .. (over > 0 and '  ' .. secs(over) or ''), x + w / 2, ry + 2 * k, 23 * k, L.RED, 0.5, true)
    elseif #risks > 0 then
        L.text(dl, 'Overload chance, last use', x, ry + 3 * k, 18 * k, L.SOFT)
        local rx = x + w
        for n = 1, math.min(2, #risks) do
            local r = risks[n]
            local a = math.max(0.4, 1 - r[3] / STALE)
            local s = r[2] .. '%'
            local c = r[2] >= o.warn and L.RED or r[2] > 0 and L.YELLOW or L.SOFT
            L.text(dl, s, rx, ry + 1 * k, 21 * k, c, 1, true, a)
            rx = rx - L.width(s, 21 * k, true) - 14 * k
            orb(dl, rx, ry + 13 * k, 8 * k, r[1], a)
            rx = rx - 16 * k
        end
    end
end
return A
