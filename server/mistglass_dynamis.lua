-----------------------------------
-- Mistglass's Dynamis timer (2026-12-25). Tells a player inside a Dynamis how long the run has left, and which monsters add
-- time and which of them are down already. For servers with the era Dynamis scripts (xi.dynamis.timeExtension). Pure Lua;
-- nothing about the run changes.
--
--   !mgdyna on | off        (Mistglass says it by itself, after the hello)
--
-- System lines that Mistglass reads and keeps out of the chat log:
--   [MG:D]hello                                        as you come into a Dynamis
--   [MG:D]run|<zone>|<seconds left>|<how many ext lines there are>
--   [MG:D]ext|<zone>|<id>|<minutes>|<1 = done>|<x>|<z>|<name>
--   [MG:D]off
-- "run" comes again when time was added and every 20 seconds; an "ext" again when it is done.
-- What is done is kept on the zone (local vars), with the run's start time, so an old run's never counts.
-----------------------------------
require('modules/module_utils')
-----------------------------------
local m = Module:new('mistglass_dynamis')

xi.mistglassDynamis = xi.mistglassDynamis or {}
local D = xi.mistglassDynamis
local BOTS = 16000000 -- characters from this number on are squad mates and bot players
local QM = { 'qmOne clicked', 'qmTwo clicked' } -- Tavnazia's two ??? (zonemechs/tavnazia.lua)
D.on = D.on or {}     -- [player id] = { zone, start, finish, at, done = { [ext id] = bool } }

local function tell(player, text)
    player:printToPlayer('[MG:D]' .. text, xi.msg.channel.SYSTEM_3)
end

local function runOf(zoneId)
    return GetServerVariable(string.format('[DYNA]StartTime_%s', zoneId)), GetServerVariable(string.format('[DYNA]ExpirationTime_%s', zoneId))
end

local function isDynamis(zoneId)
    return xi.dynamis ~= nil and xi.dynamis.timeExtension ~= nil and xi.dynamis.timeExtension[zoneId] ~= nil
end

-- everything that adds time in this area: { id, minutes, done, x, z, name }
D.list = function(zone, start)
    local zoneId = zone:getID()
    local list = {}
    for id, minutes in pairs(xi.dynamis.timeExtension[zoneId]) do
        local mob = GetMobByID(id)
        if mob then
            local pos = mob:getSpawnPos()
            table.insert(list,
            {
                id = id, minutes = minutes, x = pos.x, z = pos.z,
                done = zone:getLocalVar('[MGD]' .. id) == start,
                name = (mob:getName():gsub('_', ' ')),
            })
        end
    end

    local info = xi.dynamis.dynaInfoEra and xi.dynamis.dynaInfoEra[zoneId]
    for i, id in ipairs(info and info.timeExtensions or {}) do
        local npc = GetNPCByID(id)
        if npc and QM[i] then
            table.insert(list,
            {
                id = id, minutes = 30, x = npc:getXPos(), z = npc:getZPos(),
                done = zone:getLocalVar(QM[i]) == 1,
                name = '???',
            })
        end
    end

    table.sort(list, function(a, b)
        return a.id < b.id
    end)

    return list
end

-- tell this player what is new since the last time
D.look = function(player, was, now)
    local zone = player:getZone()
    local zoneId = player:getZoneID()
    local start, finish = runOf(zoneId)
    if not zone or start == 0 or finish <= now then
        return
    end

    if was.start ~= start then
        was.start, was.finish, was.done = start, nil, {}
    end

    local list = D.list(zone, start)
    if was.finish ~= finish or now - was.at >= 20 then
        was.finish, was.at = finish, now
        tell(player, string.format('run|%d|%d|%d', zoneId, finish - now, #list))
    end

    for _, e in ipairs(list) do
        if was.done[e.id] ~= e.done then
            was.done[e.id] = e.done
            tell(player, string.format('ext|%d|%d|%d|%d|%.1f|%.1f|%s', zoneId, e.id, e.minutes, e.done and 1 or 0, e.x, e.z, e.name))
        end
    end
end

D.tick = function(now)
    if now == D.last then
        return
    end

    D.last = now
    for id, was in pairs(D.on) do
        local player = GetPlayerByID(id)
        if not player or player:getZoneID() ~= was.zone then
            D.on[id] = nil
        else
            D.look(player, was, now)
        end
    end
end

local command = {}
command.cmdprops = { permission = 0, parameters = 's' } -- every player

command.onTrigger = function(player, what)
    if what == 'on' then
        if isDynamis(player:getZoneID()) then
            D.on[player:getID()] = { zone = player:getZoneID(), at = 0, done = {} }
        end
    elseif what == 'off' then
        D.on[player:getID()] = nil
        tell(player, 'off')
    end
end

xi.module.registerCommand('mgdyna', command)

-- a monster that adds time went down
m:addOverride('xi.dynamis.addTimeToDynamis', function(zone, mob)
    local ok, err = pcall(function()
        local zoneId = zone:getID()
        if isDynamis(zoneId) and xi.dynamis.timeExtension[zoneId][mob:getID()] then
            zone:setLocalVar('[MGD]' .. mob:getID(), (runOf(zoneId)))
        end
    end)

    if not ok then
        print('[mistglass_dynamis] ' .. tostring(err))
    end

    return super(zone, mob)
end)

m:addOverride('xi.player.onGameIn', function(player, firstLogin, zoning)
    super(player, firstLogin, zoning)

    if player:getID() < BOTS and isDynamis(player:getZoneID()) then
        local zoneId = player:getZoneID()
        player:timer(4000, function(playerArg)
            if playerArg:getZoneID() == zoneId then
                tell(playerArg, 'hello')
            end
        end)
    end
end)

m:addOverride('xi.server.onTimeServerTick', function(...)
    local result = super(...)
    local ok, err = pcall(D.tick, GetSystemTime())
    if not ok and os.time() >= (D.errorAt or 0) then
        D.errorAt = os.time() + 60
        print('[mistglass_dynamis] ' .. tostring(err))
    end

    return result
end)

return m
