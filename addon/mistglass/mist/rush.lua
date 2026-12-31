-- Boss Rush and Dungeons: their news as a banner across the screen, for those who keep their eyes on another chat. Nothing is asked of the
-- server: these are the add-on's own chat lines, which stay in the log.
local L = require('mist.lib')
local Y = require('mist.layout')
local O = require('mist.loot')
local V = require('mist.voice')
local TM = require('mist.timers')
local SU = require('mist.summary')
local B = { big = nil, coming = nil, act = nil, move = nil }
local TOTAL = 12                     -- seconds the run's marks stay
local LAST, SOON = 6, 5              -- seconds a banner stays; the next boss is shown again for its last few
local function clean(s) return (s:gsub('[\30\31].', ''):gsub('\127.', ''):gsub('[%c]', '')) end
local function big(head, sub) B.big = { head = head, sub = sub, at = os.clock() } end

-- the tricks: the server's words, what to do about it, how long it stands when no seconds are told, and how pressing it is
local RED, GOLD, GREEN = 1, 2, 3
local TRICKS = {
    { '^(.+) winds up for something big!', 'Stun it now!', 8, RED, 'stun' }, { '^(.+) begins to pray!', 'Stun or silence it!', 9, RED, 'silence' },
    { '^(.+) begins to raise ', 'Stop the Raise!', 8, RED, 'raise' }, { '^(.+) casts a cure!', 'Stop the cure!', 4, RED, 'cure' },
    { '^(.+) slips past your tank', 'Stun the thief!', 8, RED, 'thief' }, { '^(.+) casts at everybody', 'Big spell coming!', 4, RED, 'bigspell' },
    { '^(.+) lets loose!', 'Big hit coming!', 4, RED, 'hit' },
    { '^(.+) is guarded!', 'Use magic!', 6, GOLD, 'magic' }, { '^(.+) is warded!', 'Use weapons!', 6, GOLD, 'weapons' },
    { '^(.+) attacks in a flurry', 'Heal the tank!', 6, GOLD, 'flurry' }, { '^(.+) calls for help!', 'Helpers coming!', 5, GOLD, 'helpers' },
    { '^(.+) refuses to stay down', 'It gets back up!', 5, GOLD, 'getsup' }, { '^(.+) goes berserk!', 'Berserk!', 6, GOLD, 'berserk' },
    { '^(.+) finishes the prayer', 'It healed!', 3, GOLD, 'healed' },
    { '^(The guard cracks)!', 'Weapons now!', 6, GREEN, 'crack' }, { '^(.+) is worn out', 'It is tired: attack!', 6, GREEN, 'tired' },
    -- Boss Rush 0.18.0: Heroic and Mythic
    { '^(.+) turns on .- for %d+ seconds!', 'Protect them!', 7, RED, 'protect' }, { '^(.+) makes a last stand!', 'Finish it!', 6, GOLD, 'laststand' },
    { '^(You broke it off)!', 'Broken off!', 3, GREEN, 'brokenoff' }, { '^(.+) fights at its side!', 'Two at once!', 6, GOLD, 'two' }, { ' falls! (.+) fights on alone', 'One left!', 4, GOLD, 'oneleft' },
    { '^(.+) throws off his shell', 'Shell is off!', 6, GOLD, 'shell' }, { '^(.+) beats his war drum', 'War drum!', 6, GOLD, 'drum' },
    { '^(.+) drinks up the foam', 'Use magic now!', 6, GOLD, 'foam' }, { '^(.+) mourns aloud', 'The dead rise!', 6, GOLD, 'dead' },
    { '^(.+) loses his temper', 'Temper!', 6, GOLD, 'temper' }, { '^(.+) sings a battle hymn', 'Battle hymn!', 6, GOLD, 'hymn' },
    { '^(.+) lights every fuse', 'Fuses are lit!', 6, GOLD, 'fuses' }, { '^(.+) takes to the air', 'It is flying: use magic!', 6, GOLD, 'fly' },
    { '^(.+) crashes down', 'It is down!', 6, GREEN, 'down' }, { '^(.+) sheds her plates', 'Plates are off!', 6, GOLD, 'plates' },
    { '^(.+) calls a storm', 'Storm: hold out!', 6, GOLD, 'storm' }, { '^(.+) has no wind left', 'No wind left!', 6, GREEN, 'nowind' },
    { '^(.+) throws away caution', 'No more caution!', 6, GOLD, 'caution' }, { '^(.+) runs with lightning', 'Lightning!', 6, GOLD, 'lightning' },
    { '^(.+) turns to mist', 'Mist: use magic!', 6, GOLD, 'mist' }, { '^(.+) takes his body back', 'He is back!', 6, GREEN, 'heback' },
    { '^The prayer is broken', 'Prayer broken!', 3, GREEN, 'prayer' }, { '^The wind%-up is broken', 'Wind-up broken!', 3, GREEN, 'windup' }, { '^The Raise is broken', 'Raise broken!', 3, GREEN, 'raisebroken' },
}
local function tell(id, level) pcall(V.say, id, level or V.NOTE) end
local function trick(s)
    TM.line(s)
    for _, t in ipairs(TRICKS) do
        local who = s:match(t[1])
        if who then
            local sec = t[4] == RED and tonumber(s:match('within (%d+) seconds')) or t[3]
            B.act = { head = t[2], sub = s:match('^(.-[!%.])') or s, at = os.clock(), ends = os.clock() + sec, tone = t[4], count = t[4] == RED and sec > 4 }
            tell(t[5], t[4] == RED and V.NOW or V.NOTE)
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
        TM.clear()
        B.part = ('Fight %s of %s'):format(n, of); big(goal, B.part); return
    end
    local who, does = s:match('^Boss ahead: (.-)! (.+)$')
    if who then B.fight, B.act, B.move = who, nil, nil; big(who, B.part and 'Boss.  ' .. B.part or 'Boss'); tell('boss'); TM.boss(who); return end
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
        TM.clear(); B.coins = nil; tell('clear'); return
    end
    if s:find('^Welcome to ') then TM.place(s); big(s:match('^Welcome to (.-)%.'), 'Follow the Scout'); return end
    if s:find('^Your squad has fallen') then TM.clear(); B.act, B.move = nil, nil; tell('wipe'); big('Your squad has fallen', 'Accept the Raise: this fight starts over'); return end
    if s:find('^Everyone is up') then big('Everyone is up', 'Try again!'); return end
    if s:find('^Time is up') then TM.clear(); B.fight, B.act, B.move, B.part, B.coins = nil, nil, nil, nil, nil; big('Time is up'); return end
    if s:find('^A RARE FIND!') then B.act = { head = 'A rare find!', sub = 'Look in your inventory.', at = os.clock(), ends = os.clock() + 6, tone = GREEN }; return end
    if B.fight then trick(s) end
end

local function ours(name)                               -- (your own squad readies things too)
    local p = vana.game.party()
    for _, m in pairs(p and p.members or {}) do if m.active and m.name == name then return true end end
    return false
end
function B.text_in(e)
    local s = e.message
    if type(s) ~= 'string' then return end
    if B.fight and s:find(' readies ', 1, true) then        -- the game's own line: a special move begins
        local who, what = clean(s):match('^%s*(.-) readies (.-)%.')
        who = who and who:gsub('^The ', '')
        if who and (who == B.fight or B.rivals and not ours(who)) then B.move = { who = who, what = what, at = os.clock() }; pcall(V.move, what) end
        return
    end
    if s:find('[Dungeon] ', 1, true) then
        s = clean(s):match('^%s*%[Dungeon%] (.+)$')         -- (at the start: not somebody quoting it)
        if s then SU.line('Dungeon', s); dungeon(s:gsub('%s+$', '') .. '') end
        return
    end
    if not s:find('[Boss Rush] ', 1, true) then return end
    s = clean(s):match('^%s*%[Boss Rush%] (.+)$')      -- (at the start: not somebody quoting it)
    if not s then return end
    SU.line('Boss Rush', s)
    local kind, paid, all = O.mark(e.message)
    if kind == 'relic' then if s:find(' falls! ', 1, true) then TM.clear(); tell('win') end local r = B.run or { n = 0 }; r.n, r.all, B.run = r.n + paid, all, r; return end
    if s:find('^Your squad has fallen') or s:find('^All five are down') or s:find(' falls! ', 1, true) and not s:find('fights on alone', 1, true) and not s:find('is left', 1, true) then TM.clear() end
    if s:find(' falls! That was practice', 1, true) then tell('win') elseif s:find('^All five are down') then tell('clear') elseif s:find('^Your squad has fallen') then tell('wipe') end
    if s:find('^Boss 1 of ') then B.run, B.sum = nil, nil end
    -- the run is over: what it paid (the bonuses for a full clear come before this line)
    if s:find('^All five are down') or s:find('^Your squad has fallen%. You keep') or s:find('^Time is up') or s:find(' won this time%. You keep') or s:find('The run is over; your marks', 1, true) then
        local r = B.run
        if r and r.n > 0 then B.sum = { head = ('+%d Relic Mark%s'):format(r.n, r.n == 1 and '' or 's'), sub = ('earned this run.  You have %d now.'):format(r.all), at = os.clock() } end
        B.run = nil
    end
    local name, sec = s:match('^Rest: .- healed%. (.+) comes in (%d+) seconds')
    if name then
        TM.clear(); B.fight, B.rivals, B.act, B.move = nil, nil, nil, nil
        B.coming = { name = name, ends = os.clock() + tonumber(sec) }
        B.big = { head = 'Next: ' .. name, count = true, at = os.clock() }; tell('next')
        return
    end
    local n, of, who = s:match('^Boss (%d+) of (%d+): (.-)[!,]')
    if n then B.coming, B.act, B.move, B.fight, B.rivals = nil, nil, nil, who, s:find('a rival squad', 1, true) ~= nil; big(who, ('Boss %s of %s'):format(n, of)); tell('boss'); TM.boss(who); return end
    local what, does = s:match('^Blessing: (.-)! Until the run is over: (.-)%.?$')
    if what then big('Blessing: ' .. what, does:sub(1, 1):upper() .. does:sub(2)); return end
    local left, hp = s:match('^Only (.+) is left, at (%d+)%% HP')
    if not left then left, hp = s:match('^Not over yet: (.+) is still standing, at (%d+)%% HP') end
    if left then if s:find('^Only ') then tell('oneleft') end big(left .. ' is still standing', hp .. '% HP left'); return end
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
    if B.sum and not SU.open then   -- (the run's summary says it too)
        L.a = math.min(1, (now - B.sum.at) / 0.3, (TOTAL - (now - B.sum.at)) / 0.6)
        return banner(dl, sw, y, k, B.sum.head, B.sum.sub, L.GOLD)
    end
    local b = B.big
    local left = B.coming and math.max(0, math.ceil(B.coming.ends - now))
    if b then L.a = math.min(1, (now - b.at) / 0.3, (LAST - (now - b.at)) / 0.6)
    elseif left and left <= SOON then b = { head = 'Next: ' .. B.coming.name, count = true }
    end
    if not b or SU.open then return end
    local sub = b.sub
    if b.count then sub = left and left > 0 and ('in %d second%s'):format(left, left == 1 and '' or 's') or 'now!' end
    banner(dl, sw, y, k, b.head, sub, L.GOLD)
end
return B
