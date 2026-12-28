-- Right click someone in the party list: what you can do with them. Only what the game has a command for (it has none for a trade).
local imgui, L = require('imgui'), require('mist.lib')
local T = {}
local function rows_for(m, st)
    local p, me = '<p' .. m.place .. '>', st.party.members[1]
    local near = m.zone == me.zone
    if m.place == 0 then return { { 'Target yourself', '/target <p0>', 'markers/gem_ally' }, { 'Rest', '/heal', 'menu/status' } } end
    local t = {}
    if near then
        t[1] = { 'Target', '/target ' .. p, 'markers/gem_ally' }
        t[2] = { 'Target what they fight', '/assist ' .. p, 'menu/attack' }
        t[3] = { 'Follow', '/follow ' .. p, 'menu/map' }
        t[4] = { 'Check', '/check ' .. p, 'menu/search' }
    end
    local name = (m.name or ''):match('^%a+$')
    if name and m.auto ~= true then                     -- (a player, not one of your squad)
        t[#t + 1] = { 'Send a tell', nil, 'menu/mail', tell = '/tell ' .. name .. ' ' }
        local boss = st.party.party_leaders and st.party.party_leaders[1] or 0
        if boss == 0 then boss = st.party.leader end
        if boss == me.id and m.auto == false then
            t[#t + 1] = { 'Make party leader', '/pcmd leader ' .. name, 'markers/leader', sure = true }
            t[#t + 1] = { 'Remove from the party', '/pcmd kick ' .. name, 'menu/exit', sure = true }
        end
    end
    return t
end
function T.show(m, x, y) T.on = { id = m.id, place = m.place, x = x, y = y, at = os.clock() } end
function T.close() T.on = nil end
function T.rect() local o = T.on; return o and o.box or nil end
local function find(st)                                 -- them, wherever they stand in the list by now
    for i, m in ipairs(st.party and st.party.members or {}) do if m.active and m.id == T.on.id then m.place = i - 1; return m end end
end
function T.draw(dl, st, sw, sh, scale)
    local o = T.on
    if not o then return end
    local m = find(st)
    if not m then T.on = nil; return end
    local rows = rows_for(m, st)
    if #rows == 0 then T.on = nil; return end
    local k = sh / 1080 * scale
    local rh, w = 38 * k, 340 * k
    local h = 66 * k + #rows * rh + 20 * k
    local x, y = math.max(4, math.min(sw - w - 4, o.x - w / 2)), math.max(4, math.min(sh - h - 4, o.y - h - 6 * k))
    o.box = { x, y, w, h }
    L.shadow(dl, x, y, w, h, k); for _ = 1, 3 do L.frame(dl, 'glass/frame', x, y, w, h, 0.155, 0.16, 36 * k) end      -- (it lies over the names: nothing shines through)
    L.text(dl, L.cut(m.name or '', 27 * k, w - 50 * k), x + w / 2, y + 20 * k, 27 * k, L.GOLD, 0.5)
    L.cover = nil                                        -- (it kept the mouse from what's under this)
    local hover, click, _, _, my = L.mouse('party menu', x, y, w, h)
    for i, r in ipairs(rows) do
        local ry = y + 56 * k + (i - 1) * rh
        local lit = hover and my >= ry and my < ry + rh
        if lit then L.three(dl, 'glass/select', x + 16 * k, ry - 1 * k, w - 32 * k, rh + 2 * k, 0.11, 1.38) end
        L.image(dl, r[3], x + 34 * k, ry + 6 * k, 26 * k, 26 * k)
        local ask = r.sure and o.sure == r[1]
        L.text(dl, ask and 'Sure? Click again' or r[1], x + 70 * k, ry + 6 * k, 25 * k, ask and L.GOLD or lit and L.WHITE or L.SOFT)
        if lit and click then
            if r.sure and not ask then o.sure = r[1]; return end
            if r.tell then pcall(vana.chat.set_input, r.tell) else vana.chat.run(r[2]) end
            T.on = nil
            return
        end
    end
    if not hover and os.clock() - o.at > 0.2 and (imgui.IsMouseClicked(0) or imgui.IsMouseClicked(1)) then T.on = nil end
end
return T
