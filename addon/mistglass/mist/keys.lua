-- Arrow keys and pad for a window of ours the game has no menu for: read here and kept from the game while it's up.
-- One press can come several ways (the keyboard twice over, a pad as itself and as an XInput one): it counts once.
local ffi = require('ffi')
local K = {}
local KEYS = { [0xC8] = 'up', [0xD0] = 'down', [0xCB] = 'left', [0xCD] = 'right', [0x1C] = 'select', [0xC9] = 'pageup', [0xD1] = 'pagedown', [0x01] = 'back' }
local POV = { [0] = 'up', [9000] = 'right', [18000] = 'down', [27000] = 'left' }
local XPAD = { [0] = 'up', 'down', 'left', 'right' }
local function chatting() return vana.chat.input and select(2, vana.chat.input()) end
local function bound(name, x)                     -- the game's own Confirm or Cancel button
    local ok, b = pcall(vana.gamepad.bindings)
    local n = ok and b and tonumber(b[name]) or -1
    if x then return (n >= 12 and n <= 15) and n or name == 'cancel' and 13 or 12 end
    return 48 + ((n >= 0 and n < 32) and n or name == 'cancel' and 2 or 1)
end
K.bound, K.chatting = bound, chatting
-- up(): is it open; act(what): a press, and again while it's held; only: what it takes (the rest stays the game's)
function K.new(up, act, only)
    local me, held, down, last = {}, nil, {}, {}
    local function hear(what, on, from)                             -- true: the press (or its end) is ours
        local now, k = os.clock(), from .. what
        if not on then
            local was = down[k]
            down[k] = nil
            if held and held.what == what and held.from == from then held = nil end
            return was
        end
        if down[k] then return true end
        down[k] = true
        if last[what] and now - last[what] < 0.09 then return true end
        last[what] = now
        if what ~= 'select' and what ~= 'back' then held = { what = what, from = from, next = now + 0.35 } end
        act(what)
        return true
    end
    local function let_go(from) local was; for _, w in pairs(POV) do if down[from .. w] then hear(w, false, from); was = true end end return was end
    function me.clear() held = nil end
    function me.tick() if held then if not up() then held = nil elseif os.clock() >= held.next then held.next = os.clock() + 0.06; act(held.what) end end end
    vana.on('key_data', function (e)
        local what = KEYS[e.key]
        if not what or not only[what] then return end
        if not e.down then return hear(what, false, 'key') and up() and not chatting() or nil end
        if up() and not chatting() then return hear(what, true, 'key') end
    end)
    vana.on('key_state', function (e)
        local all = up() and not chatting()             -- (and a key that shut the window, until it's let go)
        if all or next(down) then pcall(function () local keys = ffi.cast('uint8_t*', e.data_raw); for at, what in pairs(KEYS) do if only[what] and (all or down['key' .. what]) then keys[at] = 0 end end end) end
    end)
    vana.on('dinput_button', function (e)
        if e.button == 32 then
            if K.cross and K.cross() then return end
            local what = POV[e.state]
            local ours = not (what and down['pad' .. what]) and let_go('pad')
            if not up() then return end
            if what then return hear(what, true, 'pad') end
            return ours or nil                                      -- (a direction let go that the game saw pressed: it hears that too)
        end
        if K.cross and K.cross() then return end                    -- (it's the cross hotbar's)
        local what = only.select and e.button == bound('confirm') and 'select' or only.back and e.button == bound('cancel') and 'back'
        if what then
            if (e.state or 0) >= 128 then if up() then return hear(what, true, 'pad') end else return hear(what, false, 'pad') and up() or nil end
        end
    end)
    vana.on('xinput_button', function (e)
        local what = XPAD[e.button] or only.select and e.button == bound('confirm', true) and 'select' or only.back and e.button == bound('cancel', true) and 'back' or nil
        if not what or K.cross and K.cross() then return end
        if (e.state or 0) == 0 then return hear(what, false, 'xpad') and up() or nil end
        if up() then return hear(what, true, 'xpad') end
    end)
    return me
end
return K
