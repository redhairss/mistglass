-- Auto-gear's slot locks in the equipment screen. Only on a server with the auto-gear add-on: it answers "!autogear mg",
-- "mglock <slot>" and "mgunlock <slot>" with one "[MG:A]<off>|<mask>" line (bit n: slot n is locked), read here and kept
-- out of the chat log. Mistglass only asks once it has seen a line of auto-gear's own ("[Auto-gear] ...").
local L = require('mist.lib')
local bit = require('bit')
local A = { mask = nil, off = false, asked = -99 }
local SLOTS = { [0] = 'main', 'sub', 'range', 'ammo', 'head', 'body', 'hands', 'legs', 'feet', 'neck', 'waist', 'ear1', 'ear2', 'ring1', 'ring2', 'back' }

local function send(what) pcall(vana.chat.run, '/say !autogear ' .. what, nil, true) end
-- true: the line was ours, and stays out of the log
function A.text_in(e)
    if e.blocked or not e.message then return false end
    if not A.known and e.message:match('^[^%a%[]*%[Auto%-gear%] ') then
        A.known = true
        if A.on_known then A.on_known() end
    end
    local off, mask = e.message:match('^[^%a%[]*%[MG:A%](%d)|(%d+)')
    if not off then return false end
    A.off, A.mask, A.before = off == '1', tonumber(mask), nil
    e.blocked = true
    return true
end
function A.ask()
    if not A.known or os.clock() - A.asked < 1 then return end
    A.asked = os.clock()
    send('mg')
end
-- shown only while auto-gear is there and on
function A.shown() return A.known and A.mask ~= nil and not A.off end
function A.locked(slot) return A.mask ~= nil and bit.band(A.mask, bit.lshift(1, slot)) ~= 0 end
function A.toggle(slot)
    if not A.shown() then return end
    send((A.locked(slot) and 'mgunlock ' or 'mglock ') .. SLOTS[slot])
    A.before = A.before or { mask = A.mask }
    A.before.at = os.clock()
    A.mask = bit.bxor(A.mask, bit.lshift(1, slot))          -- (shown at once; the server's answer settles it)
end
-- no answer: back to what the server last said
function A.tick()
    if A.before and os.clock() - A.before.at > 4 then A.mask, A.before = A.before.mask, nil end
end
-- a small padlock around a centre: gold and shut, or dim with its bow raised
function A.draw(dl, cx, cy, size, shut, bright)
    local c = shut and L.rgba(1.0, 0.82, 0.34, 1) or L.rgba(0.62, 0.72, 0.86, bright and 0.95 or 0.42)
    if not shut and L.paper and L.paper(cx, cy) then c = L.rgba(0.42, 0.31, 0.20, bright and 0.95 or 0.6) end
    local w, t = size * 0.62, math.max(1.5, size * 0.10)
    local top, up = cy - size * 0.04, shut and 0 or size * 0.13
    local bx, by = w * 0.32, top - size * 0.36 - up
    dl:AddRectFilled({ cx - bx, by }, { cx + bx, by + t }, c, t / 2)                          -- the bow
    dl:AddRectFilled({ cx - bx, by }, { cx - bx + t, top + t }, c, 0)
    dl:AddRectFilled({ cx + bx - t, by }, { cx + bx, shut and top + t or by + size * 0.20 }, c, 0)
    dl:AddRectFilled({ cx - w / 2, top }, { cx + w / 2, top + size * 0.48 }, c, size * 0.08)  -- the body
    dl:AddRectFilled({ cx - t * 0.7, top + size * 0.15 }, { cx + t * 0.7, top + size * 0.33 }, L.rgba(0.02, 0.06, 0.14, 0.9), 0)
end
return A
