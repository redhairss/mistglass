-- Boss Rush and Dungeons: their news as a banner across the screen, for those who keep their eyes on another chat. Nothing is asked of the
-- server: these are the add-on's own chat lines, which stay in the log.
local L = require('mist.lib')
local Y = require('mist.layout')
local O = require('mist.loot')
local B = { big = nil, coming = nil, act = nil, move = nil }
local TOTAL = 12                     -- seconds the run's marks stay
local LAST, SOON = 6, 5              -- seconds a banner stays; the next boss is shown again for its last few
local function clean(s) return (s:gsub('[\30\31].', ''):gsub('\127.', ''):gsub('[%c]', '')) end
local function big(head, sub) B.big = { head = head, sub = sub, at = os.clock() } end

-- the tricks: the server's words, what to do about it, how long it stands when no seconds are told, and how pressing it is
local RED, GOLD, GREEN = 1, 2, 3
local TRICKS = {
    { '^(.+) winds up for something big!', 'Stun it now!', 8, RED }, { '^(.+) begins to pray!', 'Stun or silence it!', 9, RED },
    { '^(.+) begins to raise ', 'Stop the Raise!', 8, RED }, { '^(.+) casts a cure!', 'Stop the cure!', 4, RED },
    { '^(.+) slips past your tank', 'Stun the thief!', 8, RED }, { '^(.+) casts at everybody', 'Big spell coming!', 4, RED },
    { '^(.+) lets loose!', 'Big hit coming!', 4, RED },
    { '^(.+) is guarded!', 'Use magic!', 6, GOLD }, { '^(.+) is warded!', 'Use weapons!', 6, GOLD },
    { '^(.+) attacks in a flurry', 'Heal the tank!', 6, GOLD }, { '^(.+) calls for help!', 'Helpers coming!', 5, GOLD },
    { '^(.+) refuses to stay down', 'It gets back up!', 5, GOLD }, { '^(.+) goes berserk!', 'Berserk!', 6, GOLD },
    { '^(.+) finishes the prayer', 'It healed!', 3, GOLD },
    { '^(The guard cracks)!', 'Weapons now!', 6, GREEN }, { '^(.+) is worn out', 'It is tired: attack!', 6, GREEN },
    -- Boss Rush 0.18.0: Heroic and Mythic
    { '^(.+) turns on .- for %d+ seconds!', 'Protect them!', 7, RED }, { '^(.+) makes a last stand!', 'Finish it!', 6, GOLD },
    { '^(You broke it off)!', 'Broken off!', 3, GREEN }, { '^(.+) fights at its side!', 'Two at once!', 6, GOLD }, { ' falls! (.+) fights on alone', 'One left!', 4, GOLD },
    { '^(.+) throws off his shell', 'Shell is off!', 6, GOLD }, { '^(.+) beats his war drum', 'War drum!', 6, GOLD },
    { '^(.+) drinks up the foam', 'Use magic now!', 6, GOLD }, { '^(.+) mourns aloud', 'The dead rise!', 6, GOLD },
    { '^(.+) loses his temper', 'Temper!', 6, GOLD }, { '^(.+) sings a battle hymn', 'Battle hymn!', 6, GOLD },
    { '^(.+) lights every fuse', 'Fuses are lit!', 6, GOLD }, { '^(.+) takes to the air', 'It is flying: use magic!', 6, GOLD },
    { '^(.+) crashes down', 'It is down!', 6, GREEN }, { '^(.+) sheds her plates', 'Plates are off!', 6, GOLD },
    { '^(.+) calls a storm', 'Storm: hold out!', 6, GOLD }, { '^(.+) has no wind left', 'No wind left!', 6, GREEN },
    { '^(.+) throws away caution', 'No more caution!', 6, GOLD }, { '^(.+) runs with lightning', 'Lightning!', 6, GOLD },
    { '^(.+) turns to mist', 'Mist: use magic!', 6, GOLD }, { '^(.+) takes his body back', 'He is back!', 6, GREEN },
    { '^The prayer is broken', 'Prayer broken!', 3, GREEN }, { '^The wind%-up is broken', 'Wind-up broken!', 3, GREEN }, { '^The Raise is broken', 'Raise broken!', 3, GREEN },
}
local function trick(s)
    for _, t in ipairs(TRICKS) do
        local who = s:match(t[1])
        if who then
            local sec = t[4] == RED and tonumber(s:match('within (%d+) seconds')) or t[3]
            B.act = { head = t[2], sub = s:match('^(.-[!%.])') or s, at = os.clock(), ends = os.clock() + sec, tone = t[4], count = t[4] == RED and sec > 4 }
            return true
        end
    end
end

-- the dungeon mod's lines: which fight is next, which way it is, the bosses, and what it paid
local function dungeon(s)
    local n, of, goal = s:match('^%((%d+) of (%d+)%) (.+)$')
    if n then
        B.fight, B.rivals, B.act, B.move, B.coming = nil, nil, nil, nil, nil
        if n == '1' then B.coins, B.sum = nil, nil end
        B.part = ('Fight %s of %s'):format(n, of); big(goal, B.part); return
    end
    local who, does = s:match('^Boss ahead: (.-)! (.+)$')
    if who then B.fight, B.act, B.move = who, nil, nil; big(who, B.part and 'Boss.  ' .. B.part or 'Boss'); return end
    local steps, way = s:match('^Follow the Scout: (%d+) steps ([%a]+)%.')
    if not steps then who, steps, way = s:match('^(.+): (%d+) steps ([%a]+)%.$') end
    if steps then                                           -- (never over what a boss or the next fight has to say)
        if not B.act and not (B.big and os.clock() - B.big.at < LAST) then big(('%s steps %s'):format(steps, way), who and 'to ' .. who or 'to the Scout') end
        return
    end
    local paid, all = s:match('^You get (%d+) dungeon coins?%. You have (%d+) now')
    if paid then B.coins = (B.coins or 0) + tonumber(paid); B.purse = all; return end
    local place, took = s:match('^(.+) is cleared in (%d+:%d+)!')
    if place then
        B.fight, B.act, B.move, B.big, B.part = nil, nil, nil, nil, nil
        B.sum = { head = ('%s cleared in %s!'):format(place, took), sub = B.coins and ('+%d dungeon coin%s.  You have %s now.'):format(B.coins, B.coins == 1 and '' or 's', B.purse) or nil, at = os.clock() }
        B.coins = nil; return
    end
    if s:find('^Welcome to ') then big(s:match('^Welcome to (.-)%.'), 'Follow the Scout'); return end
    if s:find('^Your squad has fallen') then B.act, B.move = nil, nil; big('Your squad has fallen', 'Accept the Raise: this fight starts over'); return end
    if s:find('^Everyone is up') then big('Everyone is up', 'Try again!'); return end
    if s:find('^Time is up') then B.fight, B.act, B.move, B.part, B.coins = nil, nil, nil, nil, nil; big('Time is up'); return end
    if s:find('^A RARE FIND!') then B.act = { head = 'A rare find!', sub = 'Look in your inventory.', at = os.clock(), ends = os.clock() + 6, tone = GREEN }; return end
    if B.fight then trick(s) end
end

function B.text_in(e)
    local s = e.message
    if type(s) ~= 'string' then return end
    if B.fight and s:find(' readies ', 1, true) then        -- the game's own line: a special move begins
        local who, what = clean(s):match('^%s*(.-) readies (.-)%.')
        who = who and who:gsub('^The ', '')
        if who and (who == B.fight or B.rivals) then B.move = { who = who, what = what, at = os.clock() } end
        return
    end
    if s:find('[Dungeon] ', 1, true) then
        s = clean(s):match('^%s*%[Dungeon%] (.+)$')         -- (at the start: not somebody quoting it)
        if s then dungeon(s:gsub('%s+$', '') .. '') end
        return
    end
    if not s:find('[Boss Rush] ', 1, true) then return end
    s = clean(s):match('^%s*%[Boss Rush%] (.+)$')      -- (at the start: not somebody quoting it)
    if not s then return end
    local kind, paid, all = O.mark(e.message)
    if kind == 'relic' then local r = B.run or { n = 0 }; r.n, r.all, B.run = r.n + paid, all, r; return end
    if s:find('^Boss 1 of ') then B.run, B.sum = nil, nil end
    -- the run is over: what it paid (the bonuses for a full clear come before this line)
    if s:find('^All five are down') or s:find('^Your squad has fallen%. You keep') or s:find('^Time is up') or s:find(' won this time%. You keep') or s:find('The run is over; your marks', 1, true) then
        local r = B.run
        if r and r.n > 0 then B.sum = { head = ('+%d Relic Mark%s'):format(r.n, r.n == 1 and '' or 's'), sub = ('earned this run.  You have %d now.'):format(r.all), at = os.clock() } end
        B.run = nil
    end
    local name, sec = s:match('^Rest: .- healed%. (.+) comes in (%d+) seconds')
    if name then
        B.fight, B.rivals, B.act, B.move = nil, nil, nil, nil
        B.coming = { name = name, ends = os.clock() + tonumber(sec) }
        B.big = { head = 'Next: ' .. name, count = true, at = os.clock() }
        return
    end
    local n, of, who = s:match('^Boss (%d+) of (%d+): (.-)[!,]')
    if n then B.coming, B.act, B.move, B.fight, B.rivals = nil, nil, nil, who, s:find('a rival squad', 1, true) ~= nil; big(who, ('Boss %s of %s'):format(n, of)); return end
    local what, does = s:match('^Blessing: (.-)! Until the run is over: (.-)%.?$')
    if what then big('Blessing: ' .. what, does:sub(1, 1):upper() .. does:sub(2)); return end
    local left, hp = s:match('^Only (.+) is left, at (%d+)%% HP')
    if not left then left, hp = s:match('^Not over yet: (.+) is still standing, at (%d+)%% HP') end
    if left then big(left .. ' is still standing', hp .. '% HP left'); return end
    if s:find('^Time is up') or s:find('^All five are down') or s:find('has fallen%.') or s:find('^See this run again') then B.coming, B.fight, B.rivals, B.act, B.move = nil, nil, nil, nil, nil; return end
    if B.fight then trick(s) end
end

-- One slim banner, right above the target bar. No room there (the bar is at the very top): under the bar and the monster info.
local HIGH = 76
local function top(data, sw, sh, k)
    local _, y = Y.box(data, 'target', sw, sh)
    if not data.target.on then return 8 * k end
    if y >= (HIGH + 6) * k then return y - (HIGH + 4) * k end
    local low = 0
    for _, id in ipairs({ 'target', 'foe' }) do
        if data[id].on then local _, t, _, h = Y.box(data, id, sw, sh); low = math.max(low, t + h) end
    end
    return low + 6 * k
end
local function banner(dl, sw, y, k, head, sub, tone, widest)
    local w = math.max(430 * k, L.width(widest or head, 30 * k) + 150 * k, sub and L.width(sub, 19 * k) + 150 * k or 0)
    L.three(dl, 'glass/plaque', (sw - w) / 2, y, w, HIGH * k, 0.23, 0.92)
    L.text(dl, head, sw / 2, y + (sub and 13 or 23) * k, 30 * k, tone, 0.5, true)
    if sub then L.text(dl, sub, sw / 2, y + 44 * k, 19 * k, L.WHITE, 0.5) end
    L.a = 1
end

function B.draw(dl, sw, sh, data)
    local now = os.clock()
    if B.coming and now >= B.coming.ends + 3 then B.coming = nil end
    if B.big and now - B.big.at >= LAST then B.big = nil end
    if B.act and now >= B.act.ends then B.act = nil end
    if B.move and now - B.move.at >= 4 then B.move = nil end
    if B.sum and now - B.sum.at >= TOTAL then B.sum = nil end
    if not data.rush.on then return end
    local k = sh / 1080 * math.max(0.72, math.min(1.15, (data.scale or 1) * 1.2))
    local y, m = top(data, sw, sh, k), B.move
    local move = m and m.who .. ':  ' .. m.what
    if B.act then                   -- what to do now goes before anything else; a move's name goes in its second line
        local c = B.act
        local head = c.count and ('%s  %d'):format(c.head, math.max(1, math.ceil(c.ends - now))) or c.head
        L.a = math.min(1, (now - c.at) / 0.12, (c.ends - now) / 0.3)
        banner(dl, sw, y, k, head, move or c.sub, c.tone == RED and { 1, 0.50 + 0.2 * math.sin(now * 9), 0.40 } or c.tone == GREEN and { 0.55, 1, 0.6 } or L.GOLD, c.head .. '  00')
        return
    end
    if m then                       -- (before the boss's own introduction)
        L.a = math.min(1, (now - m.at) / 0.15, (4 - (now - m.at)) / 0.5)
        return banner(dl, sw, y, k, m.what, m.who, L.WHITE)
    end
    if B.sum then
        L.a = math.min(1, (now - B.sum.at) / 0.3, (TOTAL - (now - B.sum.at)) / 0.6)
        return banner(dl, sw, y, k, B.sum.head, B.sum.sub, L.GOLD)
    end
    local b = B.big
    local left = B.coming and math.max(0, math.ceil(B.coming.ends - now))
    if b then L.a = math.min(1, (now - b.at) / 0.3, (LAST - (now - b.at)) / 0.6)
    elseif left and left <= SOON then b = { head = 'Next: ' .. B.coming.name, count = true }
    end
    if not b then return end
    local sub = b.sub
    if b.count then sub = left and left > 0 and ('in %d second%s'):format(left, left == 1 and '' or 's') or 'now!' end
    banner(dl, sw, y, k, b.head, sub, L.GOLD)
end
return B
