-----------------------------------
-- Mistglass's enmity numbers (2026-12-25). The game never tells a player how much each one is hated; this does, for the
-- monster you have targeted, to a player whose Mistglass asked for it. Pure Lua; nothing about a fight changes.
--
--   !mghate on | off
--
-- Sends system lines that Mistglass reads and keeps out of the chat log:
--   [MG:E]hello                                  as you log in, until you've turned it on once
--   [MG:E]ok, [MG:E]off                          the answers
--   [MG:E]<monster id>|<level>|<id it is after, or 0>|<id>:<cumulative + volatile enmity>,...
-- at most once a second, and only when something changed or 3 seconds went by.
-- Char var: MISTGLASS_ENMITY (1 = on, so it goes on after a zone line or a restart).
-----------------------------------
require('modules/module_utils')
-----------------------------------
local m = Module:new('mistglass_enmity')

xi.mistglassEnmity = xi.mistglassEnmity or {}
local E  = xi.mistglassEnmity
local VAR = 'MISTGLASS_ENMITY'
local MOST = 7            -- people in a line (the game cuts a chat line after 150 letters)
local BOTS = 16000000     -- characters from this number on are squad mates and bot players
E.on = E.on or {}         -- [player id] = { line, at }

local function tell(player, text)
    player:printToPlayer('[MG:E]' .. text, xi.msg.channel.SYSTEM_3)
end

-- the line for a monster
E.line = function(mob)
    local list = {}
    for _, entry in pairs(mob:getEnmityList()) do
        local who = entry.entity
        if who then
            local n = mob:getCE(who) + mob:getVE(who)
            if n > 0 then
                table.insert(list, { id = who:getID(), n = n })
            end
        end
    end

    table.sort(list, function(a, b)
        if a.n ~= b.n then
            return a.n > b.n
        end

        return a.id < b.id
    end)

    local parts = {}
    for i = 1, math.min(MOST, #list) do
        parts[i] = string.format('%d:%d', list[i].id, list[i].n)
    end

    local after = mob:isEngaged() and mob:getTarget()
    return string.format('%d|%d|%d|%s', mob:getID(), mob:getMainLvl(), after and after:getID() or 0, table.concat(parts, ','))
end

E.tick = function(now)
    if now == E.last then
        return
    end

    E.last = now
    for id, was in pairs(E.on) do
        local player = GetPlayerByID(id)
        if not player then
            E.on[id] = nil
        else
            local mob = player:getCursorTarget()
            if mob and mob:isMob() and mob:isAlive() then
                local line = E.line(mob)
                if line ~= was.line or now - was.at >= 3 then
                    was.line, was.at = line, now
                    tell(player, line)
                end
            end
        end
    end
end

local command = {}
command.cmdprops = { permission = 0, parameters = 's' } -- every player

command.onTrigger = function(player, what)
    if what == 'on' then
        player:setCharVar(VAR, 1)
        E.on[player:getID()] = { line = '', at = 0 }
        tell(player, 'ok')
    elseif what == 'off' then
        player:setCharVar(VAR, 0)
        E.on[player:getID()] = nil
        tell(player, 'off')
    end
end

xi.module.registerCommand('mghate', command)

m:addOverride('xi.player.onGameIn', function(player, firstLogin, zoning)
    super(player, firstLogin, zoning)

    if player:getID() < BOTS then
        if player:getCharVar(VAR) == 1 then
            E.on[player:getID()] = { line = '', at = 0 }
        elseif not zoning then
            player:timer(4000, function(playerArg)
                tell(playerArg, 'hello')
            end)
        end
    end
end)

m:addOverride('xi.server.onTimeServerTick', function(...)
    local result = super(...)
    local ok, err = pcall(E.tick, os.time())
    if not ok and os.time() >= (E.errorAt or 0) then
        E.errorAt = os.time() + 60
        print('[mistglass_enmity] ' .. tostring(err))
    end

    return result
end)

return m
