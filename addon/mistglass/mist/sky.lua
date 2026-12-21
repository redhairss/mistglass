-- Under the minimap: your square on the map, Vana'diel's day and time, and the weather.
local L = require('mist.lib')
local K = {}
local DAYS = { { 'Firesday', 'fire' }, { 'Earthsday', 'earth' }, { 'Watersday', 'water' }, { 'Windsday', 'wind' }, { 'Iceday', 'ice' }, { 'Lightningday', 'thunder' }, { 'Lightsday', 'light' }, { 'Darksday', 'dark' } }
-- the server's order: four plain ones, then two an element, the second the stronger
local WEATHER = { [0] = { 'Clear' }, { 'Sunny' }, { 'Cloudy' }, { 'Fog' }, { 'Hot spell', 'fire' }, { 'Heat wave', 'fire' }, { 'Rain', 'water' }, { 'Squall', 'water' }, { 'Dust storm', 'earth' }, { 'Sandstorm', 'earth' },
    { 'Wind', 'wind' }, { 'Gales', 'wind' }, { 'Snow', 'ice' }, { 'Blizzard', 'ice' }, { 'Thunder', 'thunder' }, { 'Thunderstorm', 'thunder' }, { 'Auroras', 'light' }, { 'Stellar glare', 'light' }, { 'Gloom', 'dark' }, { 'Darkness', 'dark' } }

-- 25 Vana'diel seconds to one of ours, counted from 1009810800
function K.time(now)
    local v = (now - 1009810800) * 25
    return DAYS[math.floor(v / 86400) % 8 + 1], math.floor(v / 3600) % 24, math.floor(v / 60) % 60
end
function K.weather(id) return WEATHER[id] end

-- the plain weathers have no element: a small sun, moon or cloud
local function plain(dl, id, x, y, z, night)
    local cx, cy = x + z / 2, y + z / 2
    local function cloud(ox, oy, s, c)
        for _, p in ipairs({ { -0.26, 0.08, 0.17 }, { 0, -0.05, 0.24 }, { 0.26, 0.08, 0.17 } }) do dl:AddCircleFilled({ cx + (ox + p[1] * s) * z, cy + (oy + p[2] * s) * z }, p[3] * s * z, c, 20) end
        dl:AddRectFilled({ cx + (ox - 0.28 * s) * z, cy + (oy + 0.06 * s) * z }, { cx + (ox + 0.28 * s) * z, cy + (oy + 0.25 * s) * z }, c, 3)
    end
    if id == 3 then
        for i = -1, 1 do local w = (i == 0 and 0.42 or 0.32) * z; dl:AddRectFilled({ cx - w, cy + (i * 0.24 - 0.05) * z }, { cx + w, cy + (i * 0.24 + 0.05) * z }, L.rgba(0.80, 0.88, 0.94, 0.95), 3) end
        return
    end
    if id == 2 then cloud(0, 0, 1.15, L.rgba(0.80, 0.87, 0.94, 1)); return end
    if night then
        dl:AddCircleFilled({ cx, cy }, z * 0.32, L.rgba(0.93, 0.93, 0.78, 1), 28); dl:AddCircleFilled({ cx + z * 0.15, cy - z * 0.10 }, z * 0.27, L.rgba(0.04, 0.12, 0.22, 1), 28)
        return
    end
    for i = 0, 7 do
        local a = math.pi * i / 4
        dl:AddLine({ cx + math.cos(a) * z * 0.30, cy + math.sin(a) * z * 0.30 }, { cx + math.cos(a) * z * 0.44, cy + math.sin(a) * z * 0.44 }, L.rgba(1, 0.84, 0.36, 1), math.max(1.5, z * 0.07))
    end
    dl:AddCircleFilled({ cx, cy }, z * 0.23, L.rgba(1, 0.86, 0.42, 1), 24)
end

-- a line under the map: an icon and its words, in the middle, on a soft plate; smaller if it doesn't fit
local function row(dl, cx, y, k, words, icon)
    local size, z = 25 * k, 28 * k
    local w = L.width(words, size)
    while w > 270 * k and size > 14 * k do size = size - k; w = L.width(words, size) end
    local x = cx - (w + z + 8 * k) / 2
    dl:AddRectFilled({ x - 12 * k, y - 1 * k }, { x + w + z + 20 * k, y + 31 * k }, L.rgba(0.02, 0.09, 0.18, 0.62), 15 * k)
    icon(x, y + 1 * k, z)
    L.text(dl, words, x + z + 8 * k, y + 15 * k - size * 0.46, size, L.WHITE)
end
function K.draw(dl, cx, y, k, st, opt, square)
    local w = vana.game.world() or {}
    local now = w.server_time or 0
    if now <= 0 then now = os.time() end
    local day, h, m = K.time(now)
    local name = opt.zone and st.zone_name or nil
    if opt.place and square then name = (name and name .. '  ' or '') .. square end
    if name then
        local size = 25 * k
        while size > 14 * k and L.width(name, size) > 320 * k do size = size - k end
        L.text(dl, name, cx, y, size, L.WHITE, 0.5); y = y + 34 * k
    end
    if opt.clock then
        row(dl, cx, y, k, ('%s  %d:%02d'):format(day[1], h, m), function (x, iy, z) L.image(dl, 'status/' .. day[2], x, iy, z, z) end); y = y + 36 * k
    end
    local now_wx = opt.weather and WEATHER[w.weather or -1]
    if now_wx then
        row(dl, cx, y, k, now_wx[1], function (x, iy, z)
            if now_wx[2] then L.image(dl, 'status/' .. now_wx[2], x, iy, z, z) else plain(dl, w.weather, x, iy, z, h < 6 or h >= 18) end
        end); y = y + 36 * k
    end
    if opt.pc_time then L.text(dl, 'Your time  ' .. os.date('%H:%M'), cx, y, 22 * k, L.SOFT, 0.5) end
end
return K
