-- Enmity: who your target wants most. The game never tells, so the real numbers need a server that does: XI: Forever Offline
-- with Mistglass's own server file answers "!mghate on" with "[MG:E]" lines, about once a second while you have a monster
-- targeted, read here and kept out of the chat log. Without it, only who the monster last went for is known.
--   [MG:E]hello                                    the server can do it (sent as you come in)
--   [MG:E]<monster>|<level>|<its target>|<id>:<cumulative + volatile>,...
local L, A = require('mist.lib'), require('mist.action')
local E = { at = {}, after = {}, levels = {}, asked = -99, rows = {} }
E.TOP, E.ROW = 44, 34
local function send(what) pcall(vana.chat.run, '/say !mghate ' .. what, nil, true) end
function E.text_in(e)
    local s = e.message
    if type(s) ~= 'string' then return false end
    local at = select(2, s:find('^[^%w%[]*%[MG:E%]'))
    if not at then return false end
    local line = s:sub(at + 1)
    e.blocked = true
    E.known = true
    if line:find('^hello') then
        E.on, E.asked = nil, -99
        if E.on_known then E.on_known() end
        return true
    end
    E.on, E.tries = true, 0
    if line:find('^off') then E.on = nil; return true end
    local mob, level, who, rest = line:match('^(%d+)|(%d+)|(%d+)|([%d:,]*)')
    if not mob then return true end
    mob = tonumber(mob)
    local r = { at = os.clock(), who = tonumber(who) }
    for id, n in rest:gmatch('(%d+):(%d+)') do r[#r + 1] = { id = tonumber(id), n = tonumber(n) } end
    table.sort(r, function (a, b) if a.n ~= b.n then return a.n > b.n end return a.id < b.id end)
    E.at[mob], E.levels[mob] = r, tonumber(level)
    return true
end
-- wanted: a piece that uses the lines is on. Asked again now and then until the server has said yes
function E.tick(st, known, wanted)
    if st.zone ~= E.zone then E.zone, E.at, E.after, E.levels = st.zone, {}, {}, {} end
    E.known = E.known or known
    if not E.known then return end
    if wanted and not E.on and (E.tries or 0) < 5 and os.clock() - E.asked > 6 then E.asked, E.tries = os.clock(), (E.tries or 0) + 1; send('on')
    elseif not wanted and E.on then E.on, E.tries = nil, 0; send('off') end
end
function E.leave() if E.on then send('off') end end          -- (Mistglass is going: the lines would show in the chat)
function E.action(a)                              -- a monster went for somebody
    if a.actor < 0x1000000 or A.ours[a.actor] then return end
    local t = a.targets[1]
    if t and t.id ~= a.actor and (a.kind == 1 or a.kind == 2 or a.kind == 4 or a.kind == 11) then E.after[a.actor] = { id = t.id, at = os.clock() } end
end
A.hear(E.action)
-- levels the game itself hears: a wide scan, and /check
function E.packet(e)
    local d = e.data
    if e.id == 0x0F4 and #d >= 7 then
        local i, lv = d:byte(5) + d:byte(6) * 256, d:byte(7)
        if lv > 0 and lv < 150 then E.levels['i' .. i] = lv end
    elseif e.id == 0x029 and #d >= 0x1A then
        local msg = d:byte(0x19) + d:byte(0x1A) % 128 * 256
        if msg >= 170 and msg <= 178 then
            local lv, i = d:byte(0x0D) + d:byte(0x0E) * 256, d:byte(0x17) + d:byte(0x18) * 256
            if lv > 0 and lv < 150 then E.levels['i' .. i] = lv end
        end
    end
end
function E.level(id, index) return id and E.levels[id] or index and E.levels['i' .. index] or nil end

local EXAMPLE = { { id = 1, name = 'Aldric', n = 9200 }, { id = 2, name = 'Adventurer', n = 7100 }, { id = 3, name = 'Mirelle', n = 2600 } }
function E.draw(dl, x, y, k, st, o, w, h, editing)
    local id = st.target and st.target.active and st.entity and st.entity.is_monster and (st.entity.hpp or 1) > 0 and (st.target.id or st.entity.id)
    local r, now = id and E.at[id], os.clock()
    if r and now - r.at > 5 then r = nil end
    local list, who = {}, r and r.who
    for _, p in ipairs(r or {}) do
        local o2 = A.ours[p.id]
        list[#list + 1] = { id = p.id, n = p.n, name = o2 and (o2.pet or o2.name) or 'Someone else' }
    end
    E.rows = list
    if #list == 0 then
        local f = id and E.after[id]
        if f and now - f.at < 15 and A.ours[f.id] then
            local o2 = A.ours[f.id]
            L.image(dl, 'glass/shade', x - 22 * k, y - 12 * k, w + 44 * k, 58 * k, 0.85)
            L.text(dl, 'After', x, y, 23 * k, L.SOFT)
            L.text(dl, L.cut(o2.pet or o2.name, 25 * k, w - 80 * k), x + 64 * k, y - 1 * k, 25 * k, o2.slot == 1 and L.RED or L.GOLD, 0, true)
            E.rows = { { id = f.id, name = o2.pet or o2.name } }
            return
        end
        if not editing then return end
        list, who = EXAMPLE, 1
    end
    local n = math.min(#list, o.rows)
    L.image(dl, 'glass/shade', x - 22 * k, y - 12 * k, w + 44 * k, (E.TOP + n * E.ROW + 22) * k, 0.85)
    L.text(dl, 'Enmity', x, y, 25 * k, L.GOLD, 0, true)
    local me = editing and list == EXAMPLE and 2 or st.party and st.party.members[1].id
    -- how close you are to the one on top: worth a warning when it isn't you
    local top, mine = math.max(1, list[1].n), nil
    for _, p in ipairs(list) do if p.id == me then mine = p.n / top end end
    local close = mine and who ~= me and mine >= o.warn
    if close then L.text(dl, 'Careful', x + w, y + 1 * k, 23 * k, { 1, 0.46, 0.38 }, 1, true, 0.85 + 0.15 * math.sin(now * 6)) end
    for i = 1, n do
        local p, ry = list[i], y + (E.TOP + (i - 1) * E.ROW) * k
        local on = p.id == who
        dl:AddRectFilled({ x, ry }, { x + w, ry + (E.ROW - 4) * k }, L.rgba(0.01, 0.05, 0.12, 0.72), 0)
        local c = on and { 1, 0.42, 0.34 } or p.id == me and { 1, 0.80, 0.38 } or { 0.36, 0.74, 0.92 }
        L.part(dl, 'glass/gauge_fill', x, ry, w, (E.ROW - 4) * k, L.ease('hate' .. p.id, p.n / top, 8), 0.62, c[1], c[2], c[3])
        local rx, ty = x + w - 8 * k, ry + 3 * k
        L.text(dl, ('%d%%'):format(p.n / top * 100 + 0.5), rx, ty - 1 * k, 23 * k, L.WHITE, 1, true)
        local room = w - 84 * k
        if o.numbers then L.text(dl, tostring(p.n), rx - 66 * k, ty + 1 * k, 19 * k, L.SOFT, 1); room = room - 68 * k end
        local nx = x + 8 * k
        if on then                                -- (a small arrow: the one it is on)
            dl:AddTriangleFilled({ nx, ry + 7 * k }, { nx, ry + 23 * k }, { nx + 11 * k, ry + 15 * k }, L.rgba(1, 0.86, 0.45, 1)); nx = nx + 18 * k; room = room - 18 * k
        end
        L.text(dl, L.cut(p.name, 22 * k, room), nx, ty, 22 * k, L.WHITE)
    end
end
return E
