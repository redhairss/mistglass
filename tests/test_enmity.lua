-- luajit tests/test_enmity.lua    the server file against a pretend server, then its lines through Mistglass's own reader
local over, cmds = {}, {}
package.loaded['modules/module_utils'] = true
function super() end
Module = { new = function() return { addOverride = function(_, n, f) over[n] = f end } end }
xi = { msg = { channel = { SYSTEM_3 = 1 } }, module = { registerCommand = function(n, c) cmds[n] = c end } }
local heard, vars, target = {}, {}, nil
local function being(id, extra) local e = { getID = function() return id end }; for k, v in pairs(extra or {}) do e[k] = v end return e end
local me = being(1, { getCharVar = function(_, v) return vars[v] or 0 end, setCharVar = function(_, v, n) vars[v] = n end, printToPlayer = function(_, t) heard[#heard + 1] = t; assert(#t < 150, 'too long: ' .. #t) end,
    getCursorTarget = function() return target end, timer = function(self, _, f) f(self) end })
GetPlayerByID = function(id) return id == 1 and me or nil end
local hate, alive = {}, true
local mob = being(17190913, { isMob = function() return true end, isAlive = function() return alive end, isEngaged = function() return true end, getMainLvl = function() return 36 end, getTarget = function() return being(16000003) end,
    getEnmityList = function() local t = {}; for id in pairs(hate) do t[#t + 1] = { entity = being(id), active = true } end t[#t + 1] = {}; return t end,
    getCE = function(_, w) return hate[w:getID()][1] end, getVE = function(_, w) return hate[w:getID()][2] end })
dofile('server/mistglass_enmity.lua')
local E, now = xi.mistglassEnmity, 100
local function tick(n) now = now + (n or 1); heard = {}; E.tick(now) end
over['xi.player.onGameIn'](me, true, false); assert(heard[1] == '[MG:E]hello' and #heard == 1)
over['xi.player.onGameIn'](being(16000005), true, false)                       -- (a squad mate is left alone: it has none of these functions)
heard = {}; over['xi.player.onGameIn'](me, false, true); assert(#heard == 0, 'not at every zone line')
target = mob; tick(); assert(#heard == 0, 'nothing to someone who never asked')
cmds.mghate.onTrigger(me, 'on'); assert(heard[1] == '[MG:E]ok' and vars.MISTGLASS_ENMITY == 1)
hate = { [1] = { 300, 1200 }, [16000003] = { 2000, 1000 }, [16000004] = { 0, 0 } }
tick(); assert(heard[1] == '[MG:E]17190913|36|16000003|16000003:3000,1:1500', heard[1])
heard = {}; E.tick(now); assert(#heard == 0, 'once a second'); tick(); assert(#heard == 0, 'nothing new'); tick(2); assert(#heard == 1, 'a sign of life')
hate = {}; for i = 1, 18 do hate[16000000 + i] = { 30000, 30000 } end; tick(); assert(#heard == 1 and select(2, heard[1]:gsub(':', '')) == 8)
alive = false; tick(4); assert(#heard == 0); alive = true; target = nil; tick(4); assert(#heard == 0); target = being(5, { isMob = function() return false end }); tick(4); assert(#heard == 0)
E.on = {}; target = mob; over['xi.player.onGameIn'](me, false, true); tick(); assert(#heard == 1, 'on again after a zone line'); E.on[99] = { line = '', at = 0 }; tick(); assert(not E.on[99], 'someone who left')
cmds.mghate.onTrigger(me, 'off'); tick(4); assert(#heard == 0 and vars.MISTGLASS_ENMITY == 0)
assert(over['xi.server.onTimeServerTick']); print('ENMITY SERVER FILE: ALL PASSED')
