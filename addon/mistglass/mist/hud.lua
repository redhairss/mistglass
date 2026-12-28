-- Party list, target bar and your status icons.
local L, S = require('mist.lib'), require('mist.statuses')
local bit, imgui = require('bit'), require('imgui')
local FX = require('mist.effects')
local H = { buffs = {}, spots = {} }

-- the other members' effects: the server sends them in packet 0x076
function H.packet(e)
    if e.id ~= 0x076 or #e.data < 0xF4 then return end
    local out, d = {}, e.data
    for m = 0, 4 do
        local o = 5 + m * 0x30
        local a, b, c, f = d:byte(o, o + 3)
        local id = a + b * 256 + c * 65536 + f * 16777216
        if id > 0 then
            local list = {}
            for j = 0, 31 do
                local high = bit.band(bit.rshift(d:byte(o + 8 + math.floor(j / 4)), (j % 4) * 2), 3)
                local s = d:byte(o + 16 + j) + high * 256
                if s == 255 then break end
                list[#list + 1] = s
            end
            out[id] = list
        end
    end
    H.buffs = out
end

-- pointed at: what it is, what it does and how long it lasts
local function lasts(s)
    if s >= 3600 then return ('%d h %d min left'):format(math.floor(s / 3600), math.floor(s % 3600 / 60)) end
    return s >= 60 and ('%d min %d s left'):format(math.floor(s / 60), math.floor(s % 60)) or ('%d s left'):format(math.floor(s))
end
function H.tell(dl, id, left, x, y, z, k, sw, sh, short)         -- x, y, z = the icon; k = pixels per unit
    local name, s, rows = FX.name(id), 25 * k, {}
    local says, small, room, line = not short and FX.says(id), 21 * k, 400 * k, nil
    for word in (says or ''):gmatch('%S+') do
        local more = line and line .. ' ' .. word or word
        if line and L.width(more, small) > room then rows[#rows + 1] = line; line = word else line = more end
    end
    rows[#rows + 1] = line
    local time = not short and left and lasts(left) or nil
    local w = L.width(name, s)
    for _, r in ipairs(rows) do w = math.max(w, L.width(r, small)) end
    if time then w = math.max(w, L.width(time, small)) end
    w = w + 28 * k
    local h = (34 + (#rows + (time and 1 or 0)) * 25 + ((#rows > 0 or time) and 8 or 0)) * k
    local tx, ty = math.max(4 * k, math.min(x + z / 2 - w / 2, sw - w - 4 * k)), y + z + 24 * k
    if ty + h > sh - 4 then ty = y - h - 8 * k end
    dl:AddRectFilled({ tx, ty }, { tx + w, ty + h }, L.rgba(0.02, 0.10, 0.20, 0.96), 6 * k)
    dl:AddRect({ tx, ty }, { tx + w, ty + h }, L.rgba(1, 0.86, 0.45, 0.8), 6 * k)
    L.text(dl, name, tx + w / 2, ty + 4 * k, s, L.WHITE, 0.5)
    for i, r in ipairs(rows) do L.text(dl, r, tx + w / 2, ty + (11 + i * 25) * k, small, L.SOFT, 0.5) end
    if time then L.text(dl, time, tx + w / 2, ty + (36 + #rows * 25) * k, small, L.GOLD, 0.5) end
end
local function gold(dl, x, y, z, k)
    local g = 0.82 + 0.18 * math.sin(os.clock() * 5)
    for i = 1, 4 do dl:AddRect({ x - i * k, y - i * k }, { x + z + i * k, y + z + i * k }, L.rgba(1, 0.86, 0.45, i == 4 and g * 0.4 or g), 5 * k) end
end
function H.point(dl, k, sw, sh)                                  -- (after everything else is drawn; the mouse is only looked at, clicks stay the game's)
    local mx, my = imgui.GetMousePos()
    local held = H.held; H.held = false                          -- (the party list says so again each frame it's drawn)
    if not mx or not my then return end
    for i = #H.spots, 1, -1 do                                   -- (the last one drawn lies on top)
        local s = H.spots[i]
        if mx >= s[1] and mx < s[1] + s[3] and my >= s[2] and my < s[2] + s[3] then
            local ok, over = pcall(imgui.IsWindowHovered, 4)     -- (a window lies over it)
            if ok and over and not held then return end
            gold(dl, s[1], s[2], s[3], k * 0.6)
            return H.tell(dl, s[4], s[5], s[1], s[2], s[3], k, sw, sh)
        end
    end
end

function H.icon(dl, id, x, y, z, a, left)
    H.spots[#H.spots + 1] = { x, y, z, id, left }
    local s = S[id]
    L.image(dl, 'status/' .. (s and s[1] or 'generic'), x, y, z, z, a)
    local m = s and s[2]
    if m == 'up' or m == 'down' then
        local r, cx, cy = z * 0.17, x + z * 0.78, y + z * 0.76
        local k = (m == 'up') and -1 or 1
        local col = (m == 'up') and { 0.45, 1, 0.5 } or { 1, 0.36, 0.3 }
        for i, g in ipairs({ r * 1.45, r }) do
            dl:AddTriangleFilled({ cx - g, cy - k * g * 0.8 }, { cx + g, cy - k * g * 0.8 }, { cx, cy + k * g },
                i == 1 and L.rgba(0.02, 0.05, 0.12, 0.9 * (a or 1)) or L.rgba(col[1], col[2], col[3], a))
        end
    elseif m then
        L.text(dl, m, x + z * 0.94, y + z * 0.5, z * 0.5, L.WHITE, 1, true, a)
    end
end

local function hp_color(p) return p <= 25 and L.RED or p <= 50 and L.YELLOW or L.WHITE end

local hit = {}
-- the row under the mouse lights up; a click targets who is on it, a right click asks what to do with them (mates.lua). x, y = the first row
function H.pick(dl, name, x, y, w, rh, rows, opt, editing)
    H.held = false
    if not opt.click or editing or #rows == 0 then return end
    local hover, click, _, mx, my, right = L.mouse('party', x, y, w, #rows * rh)
    if not hover then return end
    H.held = true                                                -- (that window is ours: the icons under it still answer)
    local n = math.max(1, math.min(#rows, math.floor((my - y) / rh) + 1))
    L.image(dl, name, x, y + (n - 1) * rh - 3 * rh / 48, w, rh * 50 / 48, 0.35)
    if click then vana.chat.run('/target <p' .. rows[n].place .. '>') elseif right then require('mist.mates').show(rows[n], mx, y + (n - 1) * rh) end
end
function H.party(dl, bx, by, k, st, opt, _, _, editing)
    local p = st.party
    if not p then return end
    local boss = p.party_leaders and p.party_leaders[1] or 0
    if boss == 0 then boss = p.leader end
    local rows = {}
    for i = 1, 6 do if p.members[i] and p.members[i].active then rows[#rows + 1] = p.members[i]; p.members[i].place = i - 1 end end
    if L.xiv then return L.xiv.party(dl, bx, by, k, st, opt, rows, boss, H, editing) end
    local w, rh, now = 792 * k, 48 * k, os.clock()
    local pad = 24 * k
    local x, y = bx + 14 * k, by + pad + (opt.grow_up and (6 - #rows) * rh or 0)
    if opt.frame then
        L.shadow(dl, bx, y - pad, w + 28 * k, #rows * rh + pad * 2, k)
        L.frame(dl, 'glass/frame_dark', bx, y - pad, w + 28 * k, #rows * rh + pad * 2, 0.126, 0.183, 42 * k, nil, opt.plain)
    end
    H.pick(dl, 'glass/row_pick', x, y, w, rh, rows, opt, editing)
    local me = rows[1]
    for i, m in ipairs(rows) do
        local ry = y + (i - 1) * rh
        local here = me and m.zone == me.zone
        local a = here and 1 or 0.55
        local picked = st.target and st.target.active and m.target_index ~= 0 and st.target.index == m.target_index
        if i == 1 and opt.frame then L.three(dl, 'glass/select', x - 42 * k, ry - 5 * k, w + 84 * k, rh + 7 * k, 0.11, 1.38)
        elseif i == 1 then L.image(dl, 'glass/row_me', x, ry - 3 * k, w, rh + 2 * k)
        elseif not opt.frame then L.image(dl, 'glass/row_dark', x, ry - 2 * k, w, rh, opt.plain)
        elseif i > 2 then dl:AddRectFilled({ x + 34 * k, ry - 2 * k }, { x + w - 34 * k, ry - 1 * k }, L.rgba(0.55, 0.82, 0.95, 0.16), 0) end
        if picked and i > 1 then L.image(dl, 'glass/row_pick', x, ry - 3 * k, w, rh + 2 * k) end
        -- hurt: the row flashes red
        local h = hit[m.id] or { hp = m.hp, at = -9 }; hit[m.id] = h
        if m.hp < h.hp and here then h.at = now end
        h.hp = m.hp
        local red = math.max(0, 1 - (now - h.at) / 0.6)
        if red > 0 then L.image(dl, 'glass/row_pick', x, ry - 3 * k, w, rh + 2 * k, red * 0.9, 1, 0.25, 0.2) end
        if i > 1 and opt.gambit then L.image(dl, 'ui/gambit_g', x + 44 * k, ry + 6 * k, 37 * k, 29 * k, a) end
        L.text(dl, m.name, x + 90 * k, ry + 2 * k, 33 * k, m.hpp == 0 and here and L.RED or L.WHITE, 0, false, a)
        if boss == m.id then L.image(dl, 'markers/leader', x + (i == 1 and 60 or 24) * k, ry + 11 * k, 23 * k, 19 * k, a) end
        if here then
            local list, n = (i == 1) and st.mine or H.buffs[m.id] or {}, 0
            local z = 27 * k
            local step = math.min(z + 2 * k, 170 * k / math.max(1, opt.icons))
            for _, id in ipairs(list) do
                if n >= opt.icons then break end
                H.icon(dl, id, x + 292 * k + n * step, ry + 6 * k, z, a); n = n + 1
            end
            local hp = math.floor(L.ease('hp' .. m.id, m.hp, 9) + 0.5)
            local most, mp = (i == 1 and st.hp_max) or m.hp_max or (m.hpp .. '%'), math.floor(L.ease('mp' .. m.id, m.mp, 9) + 0.5)
            L.text(dl, hp, x + 552 * k, ry - 1 * k, L.fit(hp, 39 * k, 86 * k), hp_color(m.hpp), 1)
            L.text(dl, most, x + 560 * k, ry + 8 * k, L.fit(most, 28 * k, 82 * k), L.SOFT)
            local big = L.fit(mp, 39 * k, w - 726 * k)
            L.text(dl, 'MP', x + 648 * k, ry + 11 * k, L.fit('MP', 24 * k, w - 701 * k - L.width(mp, big)), L.SOFT)
            L.text(dl, mp, x + w - 48 * k, ry - 1 * k, big, (m.mpp <= 25 and m.mp > 0) and L.YELLOW or L.WHITE, 1)
            -- lines under the row: TP in three gold steps of 1000, then HP, then MP
            local ly = ry + rh - 15 * k
            if opt.tp then
                local gx, gw, tp = x + 86 * k, 118 * k, L.ease('tp' .. m.id, m.tp, 7)
                for s = 0, 2 do
                    local part, lx = (tp - s * 1000) / 1000, gx + s * gw
                    if part >= 0.999 then L.image(dl, 'glass/line_glow', lx, ly, gw, 13 * k, 0.88 + 0.12 * math.sin(now * 3 - s * 0.9))
                    else L.image(dl, 'glass/line_empty', lx, ly, gw, 13 * k, 0.85); L.part(dl, 'glass/line_gold', lx, ly, gw, 13 * k, part) end
                end
            end
            if opt.gauges then
                local c = m.hpp <= 25 and { 1, 0.40, 0.34 } or m.hpp <= 50 and { 1, 0.86, 0.40 } or { 0.62, 1, 0.72 }
                L.image(dl, 'glass/line_empty', x + 452 * k, ly, 176 * k, 13 * k, 0.85)
                L.part(dl, 'glass/line_fill', x + 452 * k, ly, 176 * k, 13 * k, L.ease('hpp' .. m.id, m.hpp / 100, 7), 1, c[1], c[2], c[3])
                if m.mp > 0 or m.mpp > 0 then
                    L.image(dl, 'glass/line_empty', x + 642 * k, ly, 106 * k, 13 * k, 0.85)
                    L.part(dl, 'glass/line_fill', x + 642 * k, ly, 106 * k, 13 * k, L.ease('mpp' .. m.id, m.mpp / 100, 7), 1, 0.78, 0.86, 1)
                end
            end
        else
            L.text(dl, 'Away', x + w - 48 * k, ry + 6 * k, 27 * k, L.SOFT, 1, false, a)
        end
    end
end

local ghost = {}
function H.target(dl, bx, by, k, st, opt)
    local t, e = st.target, st.entity
    if not (t and t.active and e) then return end
    if L.xiv then return L.xiv.target(dl, bx, by, k, st, opt) end
    local w, cx = 472 * k, bx + 236 * k
    local foe, p = e.is_monster, e.hpp or 0
    L.image(dl, 'glass/shade', bx - 30 * k, by - 14 * k, w + 60 * k, 104 * k, 0.8)
    local nw = L.width(e.name, 34 * k)
    local gem = foe and 'glass/gem_enemy' or 'glass/gem_ally'
    L.image(dl, gem, cx - nw / 2 - 38 * k, by + 3 * k, 28 * k, 33 * k)
    L.text(dl, e.name, cx, by, 34 * k, (foe and e.claimed) and { 1, 0.78, 0.68 } or L.WHITE, 0.5)
    if t.locked then L.image(dl, 'markers/lock', cx + nw / 2 + 10 * k, by + 7 * k, 17 * k, 22 * k) end
    local show = foe or e.is_pc or p < 100
    if show then
        local key = st.target.index
        if ghost.key ~= key then ghost.key, ghost.v, ghost.slow = key, p / 100, p / 100 end
        ghost.v = L.ease('foe' .. key, p / 100, 12)
        ghost.slow = math.max(ghost.v, L.ease('foeslow' .. key, p / 100, 2.2))
        local c = { 0.42, 0.93, 0.95 }
        if foe and p <= 25 then c = { 1, 0.36, 0.28 } elseif foe and p <= 50 then c = { 1, 0.80, 0.36 } elseif not foe then c = { 0.62, 0.95, 0.50 } end
        -- the frame's hollow runs from 9.4% to 90.6% of its width and 14% to 86% of its height
        local fx, fw, fy, fh = bx + 6 * k, 460 * k, by + 38 * k, 31 * k
        local ix, iw, iy, ih = fx + fw * 0.082, fw * 0.836, fy + fh * 0.17, fh * 0.66
        dl:AddRectFilled({ ix, iy }, { ix + iw, iy + ih }, L.rgba(0.02, 0.06, 0.13, 0.88), 0)
        L.part(dl, 'glass/gauge_fill', ix, iy, iw, ih, ghost.slow, 0.8, 1, 0.92, 0.8)
        L.part(dl, 'glass/gauge_fill', ix, iy, iw, ih, ghost.v, 1, c[1], c[2], c[3])
        L.image(dl, 'glass/gauge_frame', fx, fy, fw, fh)
    end
    local ly = by + (show and 66 or 36) * k
    if opt.percent and show then L.text(dl, p .. '%', opt.distance and not e.is_self and cx - 14 * k or cx, ly, 24 * k, L.WHITE, opt.distance and not e.is_self and 1 or 0.5) end
    if opt.distance and not e.is_self then L.text(dl, ('%.1f'):format(e.distance_yalms or 0), opt.percent and show and cx + 14 * k or cx, ly, 24 * k, L.SOFT, opt.percent and show and 0 or 0.5) end
end

local function clock(s)
    if s >= 3600 then return ('%dh'):format(math.floor(s / 3600 + 0.5)) end
    return ('%d:%02d'):format(math.floor(s / 60), math.floor(s % 60))
end
function H.status(dl, bx, by, k, st, opt)
    local z, gap = 42 * k, 13 * k
    if #st.mine > 0 and not opt.right then
        local c = math.min(#st.mine, opt.per_row)
        L.image(dl, 'glass/shade', bx - 34 * k, by - 16 * k, c * (z + gap) + 56 * k, math.ceil(#st.mine / opt.per_row) * (z + 32 * k) + 24 * k, 0.8)
    end
    local on                                                         -- the one the game's cursor is on, when you're picking one
    local ok, w = pcall(vana.gameui.window, 'buff')
    if ok and w and w.focused and not w.closing then for i = 1, #st.mine do if (st.slot and st.slot[i] or i) == w.cursor then on = i end end end
    local mark
    for i, id in ipairs(st.mine) do
        local c, r = (i - 1) % opt.per_row, math.floor((i - 1) / opt.per_row)
        local x, y = bx + c * (z + gap), by + r * (z + 32 * k)
        if opt.right then x = bx + 660 * k - z - c * (z + gap) end
        local left = st.left[i]
        local a = (left and left < 10) and (0.6 + 0.4 * math.sin(os.clock() * 6)) or 1
        if i == on then mark = { x, y, id, left } end
        H.icon(dl, id, x, y, z, on and i ~= on and a * 0.6 or i == on and 1 or a, left)
        if left and opt.timers then L.text(dl, clock(left), x + z / 2, y + z, L.fit(clock(left), 21 * k, z + gap - 4 * k), left < 10 and L.RED or L.WHITE, 0.5) end
    end
    if mark then                                                     -- a gold frame and its name
        gold(dl, mark[1], mark[2], z, k)
        local sw, sh = vana.ui.screen()
        H.tell(dl, mark[3], mark[4], mark[1], mark[2], z, k, sw, sh, not opt.tips)
    end
end
return H
