-- luajit tests/test_dynamis.lua <server folder>    the server file against the server's own Dynamis lists, in a pretend zone
local S = assert(arg[1], 'the server folder')
local over, cmds, vars, heard, now = {}, {}, {}, {}, 1000000
package.loaded['modules/module_utils'] = true
local added
function super(zone, mob) if mob then added = mob:getID() end end
Module = { new = function() return { addOverride = function(_, n, f) over[n] = f end } end }
GetSystemTime = function() return now end
GetServerVariable = function(n) return vars[n] or 0 end
xi = { dynamis = {}, msg = { channel = { SYSTEM_3 = 1 } }, module = { registerCommand = function(n, c) cmds[n] = c end } }
-- the real lists: every "xi.<area>.mobs" and "timeExtension" table, taken out of the server's own files
local zones = { sandy = 185, bastok = 186, windurst = 187, jeuno = 188, beaucedine = 134, xarcabard = 135, valk = 39, buburimu = 40, qufim = 41, tav = 42 }
for file, id in pairs(zones) do
    local f = assert(io.open(S .. '/scripts/globals/dynamis/mobs/dynamis_mobs_' .. file .. '.lua')); local t = f:read('*a'); f:close()
    local short = assert(t:match('\nxi%.(%w+)%.mobs%s*=')); local mobs = assert(t:match('\nxi%.%w+%.mobs%s*=%s*(%b{})')); local ext = assert(t:match('timeExtension%[zoneID%]%s*=%s*(%b{})'), file)
    xi[short] = { mobs = assert(loadstring('return ' .. mobs))() }
    xi.dynamis.timeExtension = xi.dynamis.timeExtension or {}; xi.dynamis.timeExtension[id] = assert(loadstring('return ' .. ext))()
end
xi.dynamis.dynaInfoEra = { [42] = { timeExtensions = { 16949654, 16949655 } } }
-- the names, out of the server's monster files
local names, n = {}, 0
for _, area in ipairs({ 'san_doria', 'bastok', 'windurst', 'jeuno', 'beaucedine', 'xarcabard', 'valkurm', 'buburimu', 'qufim', 'tavnazia' }) do
    for _, from in ipairs({ '/data/zones/', '/modules/phoenix/data/zones/' }) do          -- (the module's own comes last: it wins)
        local f = io.open(S .. from .. 'dynamis_' .. area .. '/mobs.yaml')
        if f then
            local id
            for l in f:lines() do
                id = tonumber(l:match('^  (%d+):')) or (l:find('^  %S') and nil or id)
                local name = id and l:match("^    template:%s*([%w_'%-]+)"); if name then names[id] = name end
                if id and l:find('^    at:') then names[-id] = true end
            end
            f:close()
        end
    end
end
local missing = {}
GetMobByID = function(id) if not names[id] then missing[#missing + 1] = id end return { getID = function() return id end, getName = function() return names[id] or 'Unknown' end, getSpawnPos = function() return { x = 94.944, y = -3, z = -147.77 } end } end
GetNPCByID = function() return { getXPos = function() return 1 end, getZPos = function() return 2 end } end
local here = 187
local locals = {}
local zone = { getID = function() return here end, getLocalVar = function(_, k) return locals[k] or 0 end, setLocalVar = function(_, k, v) locals[k] = v end }
local function person(id) return { getID = function() return id end, getZoneID = function() return here end, getZone = function() return zone end, timer = function(p, _, f) f(p) end, printToPlayer = function(_, t) assert(#t < 150, t); heard[#heard + 1] = t end } end
local me = person(1); GetPlayerByID = function(id) return id == 1 and me or nil end
dofile('server/mistglass_dynamis.lua'); local D = xi.mistglassDynamis
local function tick(s) now = now + (s or 1); heard = {}; D.tick(now) end
local function run(id) here = id; locals = {}; vars['[DYNA]StartTime_' .. id] = now; vars['[DYNA]ExpirationTime_' .. id] = now + 3600; D.on = {} end
over['xi.player.onGameIn'](person(16000004), false, true); assert(#heard == 0, 'squad mates are left alone')
over['xi.player.onGameIn'](me, false, true); assert(heard[1] == '[MG:D]hello' and #heard == 1)
here = 239; heard = {}; over['xi.player.onGameIn'](me, false, true); cmds.mgdyna.onTrigger(me, 'on'); assert(#heard == 0 and not next(D.on), 'nothing outside')
local total = {}
for file, id in pairs(zones) do
    run(id); tick(); assert(#heard == 0, 'nothing unasked'); cmds.mgdyna.onTrigger(me, 'on'); tick()
    local count = tonumber(heard[1]:match('^%[MG:D%]run|' .. id .. '|%d+|(%d+)$')); assert(count == #heard - 1 and count > 0, heard[1])
    local sum = 0; for i = 2, #heard do local m, done, name = heard[i]:match('^%[MG:D%]ext|%d+|%d+|(%d+)|(%d)|[%d.-]+|[%d.-]+|(.+)$'); assert(done == '0' and name ~= 'Unknown', heard[i]); sum = sum + m end
    total[#total + 1] = ('%s %d (+%d min)'):format(file, count, sum)
    tick(); assert(#heard == 0, 'nothing new'); tick(20); assert(#heard == 1 and heard[1]:find('run|'), 'a sign of life')
end
-- one goes down, time is added
run(187); cmds.mgdyna.onTrigger(me, 'on'); tick(); local boss = 17543526
over['xi.dynamis.addTimeToDynamis'](zone, { getID = function() return 5 end }); tick(); assert(#heard == 0 and added == 5, 'an ordinary monster')
over['xi.dynamis.addTimeToDynamis'](zone, { getID = function() return boss end }); vars['[DYNA]ExpirationTime_187'] = vars['[DYNA]ExpirationTime_187'] + 1800; assert(added == boss, 'the server still adds the time')
tick(); assert(#heard == 2 and heard[1]:find('run|187|') and heard[2]:find('|' .. boss .. '|30|1|'), table.concat(heard, '\n'))
D.on = {}; cmds.mgdyna.onTrigger(me, 'on'); tick(); local done = 0; for _, l in ipairs(heard) do if l:find('|1|94') then done = done + 1 end end; assert(done == 1, 'kept for one who comes back in')
vars['[DYNA]StartTime_187'] = now + 50; tick(); for _, l in ipairs(heard) do assert(not l:find('|1|94'), 'a new run starts clean') end
vars['[DYNA]StartTime_187'] = 0; tick(30); assert(#heard == 0, 'no run'); here = 239; tick(); assert(not next(D.on), 'left')
run(42); cmds.mgdyna.onTrigger(me, 'on'); locals['qmOne clicked'] = 1; tick(); local q = 0; for _, l in ipairs(heard) do if l:find('|30|1|1.0|2.0|???', 1, true) then q = q + 1 end end; assert(q == 1)
cmds.mgdyna.onTrigger(me, 'off'); assert(heard[#heard] == '[MG:D]off'); tick(); assert(#heard == 0)
for _, list in pairs(xi.dynamis.timeExtension) do for id in pairs(list) do if not names[-id] then print('no fixed spot: ' .. id .. ' ' .. tostring(names[id])) end end end
print(table.concat(total, ', ')); print('DYNAMIS SERVER FILE: ALL PASSED')
