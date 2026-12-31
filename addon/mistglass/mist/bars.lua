-- The cast bar and the experience bar.
local L = require('mist.lib')
local B = { cast = { pct = 0, moved = -9, ended = -9 }, gains = {}, seen = nil }

function B.text_in(e, me)                    -- what's being cast, from the game's own line about you
    if not me or not e.message then return end
    local s = e.message:gsub('[\30\31].', ''):gsub('\127.', '')
    if s:sub(1, #me) ~= me then return end
    local spell, on = s:match(' starts casting (.-) on (.-)%.')
    spell = spell or s:match(' starts casting (.-)%.') or s:match(' uses an? (.-)%.')
    if spell then B.cast.name, B.cast.on, B.cast.heard = spell, on, os.clock() end
end
local function percent()
    local ok, p = pcall(function () return AshitaCore:GetMemoryManager():GetCastBar():GetPercent() end)
    return ok and tonumber(p) or 0
end
function B.draw_cast(dl, x, y, k, st, o, w, h, editing)
    local c, now = B.cast, os.clock()
    local p = math.max(0, math.min(1, percent()))
    if p ~= c.pct then
        if p > c.pct and p > 0 then
            if not c.active then c.active, c.started = true, now; if (c.heard or -9) < now - 1.5 then c.name, c.on = nil, nil end end
            c.last, c.moved = p, now
        end
        c.pct = p
    end
    if c.active and (p >= 0.999 or p < (c.last or 0) or now - c.moved > 0.4) then
        c.active, c.ended, c.broke = false, now, (c.last or 0) < 0.93
    end
    local a, part, label = 1, p, c.name or 'Casting'
    if not c.active then
        local gone = (now - c.ended) / 0.7
        if gone < 1 then a, part = 1 - gone, c.broke and c.last or 1
        elseif editing then part, label = 0.62, 'Cure IV'
        else return end
    end
    local base = L.a
    L.a = base * a
    if L.xiv then
        local broke = not c.active and c.broke and not editing
        L.xiv.cast(dl, x, y, k, w, label, c.on and c.active and c.on or math.floor(part * 100) .. '%', part, broke)
        L.a = base
        return
    end
    local by, bh = y + 30 * k, 52 * k
    L.image(dl, 'glass/shade', x - 20 * k, y - 10 * k, w + 40 * k, h + 22 * k, 0.85)
    local ix, iw, iy, ih = x + bh * 1.06, w - bh * 1.75, by + bh * 0.35, bh * 0.36
    dl:AddRectFilled({ ix, iy }, { ix + iw, iy + ih }, L.rgba(0.01, 0.05, 0.12, 0.92), 0)
    local col = (not c.active and c.broke and not editing) and { 1, 0.35, 0.3 } or { 0.45, 0.88, 1 }
    L.part(dl, 'glass/gauge_fill', ix, iy, iw, ih, part, 1, col[1], col[2], col[3])
    if part > 0.02 and part < 1 then       -- a bright spark at the front
        for i = 1, 3 do dl:AddRectFilled({ ix + iw * part - i * 3 * k, iy }, { ix + iw * part, iy + ih }, L.rgba(1, 1, 1, 0.3), 0) end
    end
    L.three(dl, 'glass/cast', x, by, w, bh, 0.16, 1.44)
    if not c.active and not c.broke and not editing then L.three(dl, 'glass/cast', x, by, w, bh, 0.16, 1.44, (1 - (now - c.ended) / 0.7) * 0.8) end
    L.text(dl, label, x + bh * 1.2, y + 4 * k, 31 * k, L.WHITE)
    local right = (not c.active and c.broke and not editing) and 'Interrupted' or c.on and c.active and c.on or math.floor(part * 100) .. '%'
    L.text(dl, right, x + w - bh * 0.8, y + 9 * k, 24 * k, (not c.active and c.broke and not editing) and L.RED or L.SOFT, 1)
    L.a = base
end

local function commas(n)
    local s = tostring(math.floor(n or 0))
    while true do local t, c = s:gsub('^(%-?%d+)(%d%d%d)', '%1,%2'); s = t; if c == 0 then return s end end
end
B.commas = commas
-- experience, or limit points when the game is counting those; gains kept for the hourly rate
function B.points(p)
    if (p.limit_mode or p.exp_locked) and p.limit_breaker then return p.limit_points or 0, 10000, 'Limit' end
    return p.exp or 0, math.max(1, p.exp_needed or 1), 'EXP'
end
-- the game's own switch between earning EXP and merits (packet 0x0BE); returns what to tell
function B.switch(p)
    if not p or not p.main_job_level then return 'you need to be in the world for that.' end
    if not p.limit_breaker then return 'you need the Limit Breaker first: at level 75, talk to the Nomad Moogle in Ru\'Lude Gardens.' end
    if p.main_job_level < 75 then return 'merits are earned on a level 75 job.' end
    local on = not p.limit_mode
    vana.packets.inject(false, 0x0BE, '\0\0\0\0' .. string.char(2, on and 1 or 0, 0, 0, 0, 0, 0, 0))
    return on and 'you earn limit points now: every 10,000 make a merit point.' or 'you earn EXP now.'
end
-- a server's !mog menu asks for it with this line
function B.asked(e)
    if e.blocked or not e.message or not e.message:find('[MG:M]switch', 1, true) then return false end
    e.blocked = true
    return true
end
function B.track(p)
    local cur, need, kind = B.points(p)
    local s, now = B.seen, os.clock()
    if now < (B.settle or 0) or need <= 1 then B.seen = nil; return end      -- (just logged in or zoned: not all there yet)
    if s and s.kind == kind and s.job == p.main_job then
        local got = cur - s.cur
        if got < 0 and (p.main_job_level > s.level or kind == 'Limit') then got = got + s.need end
        if got > 0 then
            B.gains[#B.gains + 1] = { t = now, n = got }
            B.pop = { t = now, n = got }
            if B.on_gain then B.on_gain(got, kind, math.max(0, p.main_job_level - s.level)) end
        end
        if p.main_job_level > s.level then B.leveled = now end
    elseif s then B.gains = {} end
    B.seen = { cur = cur, need = need, kind = kind, job = p.main_job, level = p.main_job_level }
end
function B.rate()
    local now, sum = os.clock(), 0
    while B.gains[1] and now - B.gains[1].t > 1800 do table.remove(B.gains, 1) end
    if #B.gains < 2 then return nil end
    for _, g in ipairs(B.gains) do sum = sum + g.n end
    return sum / math.max(120, now - B.gains[1].t) * 3600
end
function B.draw_xp(dl, x, y, k, st, o, w, h)
    local p = st.player
    if not p or not p.main_job_level then return end
    local cur, need, kind = B.points(p)
    local now = os.clock()
    local bh = w * 56 / 1160
    if bh > 40 * k then bh = 40 * k end
    local by = y + h - bh
    local ix, iw, iy, ih = x + w * 0.058, w * 0.884, by + bh * 0.39, bh * 0.24
    local q = L.shaped('glass/xp')
    if q then iy, ih = iy - ih * (q.tall - 1) / 2, ih * q.tall end     -- (a painted one has a taller slot)
    local part = math.max(0, math.min(1, L.ease('xp', cur / need, 4)))
    local limit = kind == 'Limit'
    local lit, text_y = B.pop and math.max(0, 1 - (now - B.pop.t) / 1.6) or 0, y - (q and q.lift or 1) * k
    if L.xiv then ix, iw, text_y = L.xiv.xp(dl, x, y, k, w, part, limit, lit)
    else
    L.image(dl, 'glass/shade', x + w * 0.02, y - 4 * k, w * 0.96, h + 10 * k, 0.75)
    dl:AddRectFilled({ ix, iy }, { ix + iw, iy + ih }, L.rgba(0.01, 0.04, 0.10, 0.92), 0)
    L.part(dl, 'glass/gauge_fill', ix, iy, iw, ih, part, 1, limit and 0.78 or 0.42, limit and 0.60 or 0.86, 1)
    if lit > 0 then L.part(dl, 'glass/gauge_fill', ix, iy, iw, ih, part, lit * 0.8, 1, 0.9, 0.5) end
    L.image(dl, 'glass/xp', x, by, w, bh)
    end
    if o.text then
        local job = vana.gamedata.jobs[p.main_job]
        local ty, size = text_y, 24 * k
        L.text(dl, ('Lv %d  %s'):format(p.main_job_level, job and job.name or ''), ix, ty, size, L.WHITE)
        local right = limit and ('Merits %d / %d     %s / %s'):format(p.merit_points or 0, p.merit_points_max or 0, commas(cur), commas(need))
            or ('%s / %s'):format(commas(cur), commas(need))
        L.text(dl, right, ix + iw, ty, size, L.SOFT, 1)
        local rate = o.rate and B.rate()
        if rate and lit <= 0 then L.text(dl, commas(rate) .. ' an hour', x + w / 2, ty, size, L.SOFT, 0.5) end
    end
    if lit > 0 then L.text(dl, '+' .. commas(B.pop.n), x + w / 2, y - 6 * k - (1 - lit) * 14 * k, 30 * k, L.GOLD, 0.5, true, math.min(1, lit * 2)) end
    if B.leveled and now - B.leveled < 4 then
        local a = math.min(1, (4 - (now - B.leveled)) / 1)
        L.image(dl, 'glass/crest', x + w / 2 - 62 * k, y - 104 * k, 124 * k, 75 * k, a)
        L.text(dl, 'Level Up!', x + w / 2, y - 38 * k, 36 * k, L.GOLD, 0.5, true, a)
    end
end
return B
