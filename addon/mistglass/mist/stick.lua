-- The camera stick (the right one) for a window of ours: read while it's up, and the game sees it at rest, so the camera stays put.
local ffi = require('ffi')
pcall(ffi.cdef, [[
    typedef struct { uint32_t packet; uint16_t buttons; uint8_t lt, rt; int16_t lx, ly, rx, ry; } MIST_XSTATE;
]])
local T = {}
local REST = 0.22                                -- (a stick never rests quite in the middle)
local function pad_map()                         -- the game's own list of what is on which button, or nil
    for _, ask in ipairs({
        function ()                              -- (one kept for this pad alone; VanaCore names it in capitals, or 'auto')
            local g = (vana.config.get('ffxi', 'gamepad.guid') or ''):upper()
            return vana.config.get('gamepads', ((g == '' or g == '{00000000-0000-0000-0000-000000000000}') and 'auto' or g) .. '.buttons')
        end,
        function () return vana.config.game('padsin000') end,
        function () return vana.config.get('ffxi', 'gamepad.buttons') end }) do
        local ok, s = pcall(ask)
        if ok and type(s) == 'string' then
            local l = {}
            for n in s:gmatch('[^,]+') do l[#l + 1] = tonumber(n) or -1 end
            if #l >= 21 then return l end
        end
    end
end
function T.axes()                                -- where a DirectInput pad has it: across, down (offsets in its data)
    local l = pad_map()
    local function at(a, b) for _, n in ipairs({ l[a], l[b] }) do n = math.abs(n); if n >= 32 and n <= 37 then return (n - 32) * 4 end end end
    if l then local x, y = at(20, 21), at(18, 19); if x and y and x ~= y then return x, y end end
    local ok, pads = pcall(vana.gamepad.list)
    for _, p in ipairs(ok and type(pads) == 'table' and pads or {}) do
        local n = (tostring(p.name) .. ' ' .. tostring(p.product)):lower()
        if p.reading and (n:find('xbox') or n:find('x%-box')) then return 12, 16 end
    end
    return 8, 20                                 -- (a PlayStation pad's)
end
function T.new(up)
    local me = {}
    local x, d, ax, ay, state_at, signed, far
    function me.clear() x, d, ax, ay, state_at = { 0, 0 }, { 0, 0 }, nil, nil, nil end
    me.clear()
    local function part(s)                       -- a DirectInput axis, -1 to 1: 0 to 65535, or as many below nothing as above it
        if s < 0 then signed = true end
        if not signed then return (s - 32768) / 32768, 32768 end
        far = math.max(far or 1000, math.abs(s))
        return s / (far <= 1000 and 1000 or far <= 10000 and 10000 or 32768), 0
    end
    vana.on('xinput_state', function (e)
        if not up() or e.state == nil then return end
        pcall(function ()
            local g = ffi.cast('MIST_XSTATE*', e.state)
            local a, b = g.rx / 32768, -g.ry / 32768
            local id = e.user or 0
            if me.user == nil or me.user == id or math.max(math.abs(a), math.abs(b)) > REST then me.user = id; x[1], x[2], state_at = a, b, os.clock() end
            g.rx, g.ry = 0, 0
        end)
    end)
    vana.on('xinput_button', function (e)
        if e.button ~= 20 and e.button ~= 21 or not up() then return end
        if not state_at or os.clock() - state_at > 0.5 then x[e.button - 19] = (tonumber(e.state) or 0) / (e.button == 20 and 32768 or -32768) end
        e.state = 0
    end)
    vana.on('dinput_button', function (e)
        if (e.button or 99) >= 32 or not up() then return end
        if not ax then ax, ay = T.axes() end
        local i = e.button == ax and 1 or e.button == ay and 2
        if not i then return end
        local v, rest = part(tonumber(e.state) or 0)
        d[i], e.state = v, rest
    end)
    -- how far it's pushed, across and down: one pad can come both ways, so the stronger one counts
    function me.read()
        local best, far2 = nil, REST
        for _, v in ipairs({ x, d }) do local r = math.sqrt(v[1] * v[1] + v[2] * v[2]); if r > far2 then best, far2 = v, r end end
        if not best then return 0, 0 end
        local push = math.min(1, (far2 - REST) / (0.95 - REST))
        push = push * push
        return best[1] / far2 * push, best[2] / far2 * push
    end
    return me
end
return T
