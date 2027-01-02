-- The way there, from Wayfarer when it's loaded (1.14.0 on): it is asked to lead to a place, and says which areas that goes through
-- and where the line runs in this one, for the maps to draw. Wayfarer's own arrow and line on the ground do the rest.
local L = require('mist.lib')
local W = { now = nil, version = 0 }
function W.hear(e)
    if e.from ~= 'wayfarer' or e.topic ~= 'way' or type(e.data) ~= 'table' then return end
    W.now = e.data.on and e.data or nil
    W.version, W.asked, W.known = W.version + 1, nil, true
end
local function send(topic, data) local ok, yes = pcall(function () return vana.addons.send('wayfarer', topic, data) end); return ok and yes == true end
-- lead to the nearest of these places (mist/marks.lua's)
function W.go(quest, places)
    local t = {}
    for _, p in ipairs(places) do t[#t + 1] = { p.zone, p.x, p.y, p.z or false, p.what } end      -- (false: its height isn't known)
    W.version = W.version + 1
    W.missing = not send('go', { name = quest, places = t })
    W.asked = not W.missing and os.clock() or nil
end
function W.stop() send('stop', true); W.now, W.version = nil, W.version + 1 end
-- what stands in the way of it, in words
function W.trouble()
    if W.missing then return 'This needs the Wayfarer add-on, loaded.' end
    if W.asked and os.clock() - W.asked > 2 then return 'No answer: Wayfarer 1.14.0 or newer is needed.' end
    if W.now and W.now.why then return 'Wayfarer: ' .. tostring(W.now.why) end
end
-- the line in an area: f(x0, y0, x1, y1) for each piece
function W.line(zone, f)
    local n = W.now
    local p = n and n.here == zone and type(n.points) == 'table' and n.points
    for i = 1, p and #p - 5 or 0, 3 do f(p[i], p[i + 1], p[i + 3], p[i + 4]) end
end
return W
