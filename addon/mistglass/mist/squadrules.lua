-- The squad page's Gambits view: which rule set each mate follows, what a set does in plain words, and changing to another one.
-- It asks the server with "!gsq" (the Gambits add-on's own words; lines "GSQ|<number>|..."), and chooses with "!squad ruleset".
-- Making and changing sets is in squadedit.lua: nothing here writes to a set.
local L, E = require('mist.lib'), require('mist.squadedit')
local G = { mates = {}, sets = {}, rules = {}, wait = {}, tries = 0 }
G.ROWS, G.SHOWN = 10, 8
local GREY = { 0.66, 0.73, 0.80 }
local S, V
function G.join(page, views) S, V = page, views; E.join(page, views, G) end
function G.forget() G.mates, G.sets, G.rules, G.wait, G.tries, G.mates_at, G.known, G.cant = {}, {}, {}, {}, 0, nil, nil, nil; E.forget() end

-- ------------------------------------------------------------------ asking and reading
local number = 770000000 + math.floor(os.time() % 1000000) * 10       -- (far from the Gambits add-on's own numbers)
function G.next() number = number + 1; return tostring(number) end
local function ask(kind, rest, key, first)
    for _, w in pairs(G.wait) do if w.kind == kind and w.key == key and os.clock() - w.at < 7 then return end end
    G.next()
    G.wait[tostring(number)] = { kind = kind, key = key, at = os.clock(), got = {} }
    S.ask(('!gsq %s %d%s'):format(kind, number, rest and ' ' .. rest or ''), first)
end
G.ask = ask
local function split(l, by) local f = {}; for p in (l .. by):gmatch('(.-)%' .. by) do f[#f + 1] = p end return f end
function G.line(l)                               -- what follows "GSQ|"
    local f = split(l, '|')
    if E.line(f) then return end
    local w = G.wait[f[1]]
    if not w then return end
    w.at = os.clock()
    local got = w.got
    if f[2] == 'mate' then
        got[#got + 1] = { slot = tonumber(f[3]), job = f[6], chosen = tonumber(f[9]) or 0, state = f[12] or '-', why = f[13], live = tonumber(f[14]) or 0, dropped = tonumber(f[16]) or 0 }
    elseif f[2] == 'set' then got[#got + 1] = { num = tonumber(f[3]), job = f[4], count = tonumber(f[5]) or 0, rev = f[7], name = f[9] or '?', own = (f[6] or ''):find('o') ~= nil and not f[6]:find('r') }
    elseif f[2] == 'cat' then got[#got + 1] = { f[4], f[5] or '' }
    elseif f[2] == 'wsl' or f[2] == 'itl' or f[2] == 'aml' then got[#got + 1] = f[3] or ''
    elseif f[2] == 'chk' then got[#got + 1] = { tonumber(f[3]) or 0, f[4] or '' }
    elseif f[2] == 'hdr' then w.rev, w.name = f[6], f[8]
    elseif f[2] == 'held' then got[tonumber(f[3]) or 0] = '?held ' .. (f[4] or '')
    elseif f[2] == 'rule' then local i = tonumber(f[3]) or 0; got[i] = (got[i] or '') .. (f[5] or '')
    elseif f[2] == 'err' then
        G.wait[f[1]] = nil
        if w.kind == 'get' then G.rules[w.key] = { gone = true, at = os.clock() } end
    elseif f[2] == 'end' then
        G.wait[f[1]] = nil
        G.known, G.tries = true, 0
        if #got ~= tonumber(f[3]) then return end                    -- (a line was lost: asked for again)
        if w.kind == 'mates' then G.mates, G.mates_at = {}, os.clock(); for _, m in ipairs(got) do G.mates[m.slot] = m end
        elseif w.kind == 'list' then got.at = os.clock(); G.sets[w.key] = got
        elseif w.kind == 'get' then
            local r = { rev = w.rev, at = os.clock(), text = got }
            for i, t in ipairs(got) do r[i] = G.read(t) end
            G.rules[w.key] = r
            E.read_back(w.key, w.name, got)
        elseif w.kind == 'catm' then E.catalog(w.key, got, f[5])
        elseif w.kind == 'wsl' or w.kind == 'itl' or w.kind == 'aml' then
            local t = {}
            for _, l in ipairs(got) do for n in l:gmatch('%d+:([%w_]+)') do t[#t + 1] = w.kind == 'wsl' and n:upper() or n end end
            if w.kind == 'wsl' then E.skills[w.key] = t else E.things[(w.kind == 'itl' and 'i' or 'x') .. w.key] = t end
        elseif w.kind == 'chk' then G.cant = { key = w.key, at = os.clock() }; for _, c in ipairs(got) do G.cant[c[1]] = c[2] end
        end
    end
end
function G.stale() G.mates_at = nil end          -- something changed: look again
function G.changed(job) G.mates_at, G.cant = nil, nil; if job and G.sets[job] then G.sets[job].at = -99 end end
function G.pending(m) local g = G.mates[m.slot]; return m.out and g ~= nil and g.state == 'pending' and S.caps.reapply1 == true end
function G.applied(m) local g = G.mates[m.slot]; if g then g.state = 'applying' end; G.mates_at = os.clock() - 14 end

-- ------------------------------------------------------------------ a rule in plain words
local WHO = { SELF = 'itself', PARTY = 'a party member', PARTY_LOWEST_HPP = 'whoever has the lowest HP', TANK = 'the tank', CASTER = 'a mage', MELEE = 'a melee fighter', RANGED = 'a ranged fighter',
    TOP_ENMITY = 'whoever the enemy is after', TARGET = 'the enemy', MASTER = 'you', TRIGGER_SELF_ACTION_TARGET = 'the enemy', ENEMY_ADD = 'another enemy', PARTY_FALLEN = 'a fallen party member',
    MAIN_TANK = 'the main tank', OFF_TANK = 'the off tank', HEALER = 'the healer' }
local ROLE = { TANK = 'tanks', MELEE = 'melee', CASTER = 'mages', RANGED = 'ranged', HEALER = 'healers' }
-- %s: the value as it is, %n: a name made readable
local WHEN = { HPP_LT = 'HP below %s%', HPP_GTE = 'HP at least %s%', MPP_LT = 'MP below %s%', MPP_GTE = 'MP at least %s%', TP_LT = 'TP below %s', TP_GTE = 'TP at least %s', LVL_LT = 'level below %s', LVL_GTE = 'level at least %s',
    HP_MISSING = 'missing at least %s HP', RANDOM = '%s% of the time', TIMER = 'every %s seconds', STATUS = 'has %n', NOT_STATUS = 'has no %n', HAS_TOP_ENMITY = 'has the enemy\'s attention',
    NOT_HAS_TOP_ENMITY = 'doesn\'t have the enemy\'s attention', PT_HAS_TANK = 'the party has a tank', NOT_PT_HAS_TANK = 'the party has no tank', SC_AVAILABLE = 'a skillchain is open', NOT_SC_AVAILABLE = 'no skillchain is open',
    MB_AVAILABLE = 'a magic burst is possible', READYING_WS = 'readying a weapon skill', READYING_MS = 'readying a special move', READYING_JA = 'readying a job ability', READYING_MS_AOE = 'readying an area move',
    CASTING_MA = 'casting a spell', CASTING_MA_AOE = 'casting an area spell', CASTING_DEBUFF = 'casting a debuff', HAS_MP = 'uses MP', HAS_MP_MPP_LT = 'uses MP and is below %s%', HAS_MP_MPP_GTE = 'uses MP and has at least %s%',
    JA_ON_COOLDOWN = '%n is on cooldown', JA_READY = '%n is ready', ENEMY_FAMILY = 'the enemy is %n', ENEMY_ECOSYSTEM = 'the enemy is %n', NOT_ENEMY_ECOSYSTEM = 'the enemy isn\'t %n', OUT_OF_COMBAT = 'out of combat',
    ERASABLE = 'has something Erase removes', DISPELLABLE = 'has a buff to dispel', ROLL_BELOW = 'the roll is below %s', ROLL_BELOW_LUCKY = 'the roll is below its lucky number', ROLL_UNLUCKY = 'the roll is unlucky',
    ROLL_LUCKY = 'the roll is lucky', ROLL_NOT_LUCKY = 'the roll isn\'t lucky', IMMUNE_TO = 'immune to %n', NOT_IMMUNE_TO = 'not immune to %n', PHYSICAL_IMMUNE = 'immune to physical damage', MAGIC_IMMUNE = 'immune to magic damage',
    PHYSICAL_TAKES = 'takes physical damage', MAGIC_TAKES = 'takes magic damage', HAS_PET = 'has a pet out', NOT_HAS_PET = 'has no pet out', PET_FIGHTS_ENEMY = 'the pet is on the enemy', NOT_PET_FIGHTS_ENEMY = 'the pet isn\'t on the enemy',
    SC_PARTNER_READY = 'a partner can close a skillchain', NOT_IN_MELEE_REACH = 'out of melee reach', IN_MELEE_REACH = 'in melee reach', WEAK_TO = 'weak to %n', RESISTS_TO = 'resists %n', HATE_LT = 'its hate is below %s%',
    HATE_GTE = 'its hate is at least %s%', HATE_LT_TANK = 'its hate is below %s% of the tank\'s', ENEMY_NAMED = 'the enemy is %n', NOT_ENEMY_NAMED = 'the enemy isn\'t %n', ENEMY_MOVE = 'the enemy readies %n', UNDER_TWO_HOUR = 'under %n',
    ENEMY_WATCH = 'the enemy starts something on the %n watchlist', ENEMY_EFFECTS = 'the enemy has %n', ENEMY_KILL_NEXT = 'it is the kill target', MAIN_TANK_NOT_ON = 'the main tank isn\'t on it', NOT_FOUGHT = 'nobody is fighting it' }
local function own(t) return (t:find('^[HMT]P ') and 'own ' or (t:find('^a ') or t:find('^not a ')) and 'it\'s ' or 'it ') .. t end
local SUBJECT = { E = 'enemy: ', T = 'enemy\'s target: ', P = 'pet: ' }
local CMP = { AT_LEAST = 'at least', EXACTLY = 'exactly', AT_MOST = 'at most', MORE_THAN = 'more than', FEWER_THAN = 'fewer than' }
local SHADOWS = { UTSUSEMI = 'Utsusemi shadows' }
local AILMENTS = { 'Petrification', 'Sleep', 'Silence', 'Paralysis', 'Doom / Curse', 'Blindness', 'Poison', 'Disease', 'Erase' }
local KIND = { r = 'Ranged attack', n = 'Best nuke for its weakness', b = 'Magic burst', g = 'Best -ga nuke for its weakness', e = 'Best Enspell for its weakness', h = 'The Cure that fits', z = 'Erase' }
local TIER = { 'I', 'II', 'III', 'IV', 'V', 'VI' }
local function names(a) local t = {}; for p in tostring(a or ''):gmatch('[^%.]+') do t[#t + 1] = tonumber(p) and TIER[tonumber(p)] or V.pretty(p:lower()) end return table.concat(t, ' ') end
G.names = names
function G.label(id)                              -- a condition without its value, for a list of them
    local t = id == 'ALWAYS' and 'Always' or id == 'MOD_LT' and 'Shadows running out' or id == 'PARTY_COUNT' and 'Number of party members' or id == 'ENEMY_COUNT' and 'Number of enemies' or id:find('IN_ROLE_') and (G.when(id, '')) or WHEN[id] or V.pretty(id:lower())
    return (t:gsub('%%[sn]', '...'):gsub('^%l', string.upper))
end
function G.when(id, arg)                         -- "HPP_LT.S", "40" -> "own HP below 40%"
    local name, tail = id:match('^([%w_]+)%.?(%u*)$')
    if not name then return '?' end
    local either = tail:find('O$') ~= nil
    local of = SUBJECT[tail:gsub('O$', '')] or ''
    local t
    if name == 'ALWAYS' then t, of = 'always', ''
    elseif name == 'MOD_LT' then local m, n = arg:match('^([%w_]+)%.(%d+)$'); t = ('%s below %s'):format(SHADOWS[m] or names(m), n or '?')
    elseif name == 'PARTY_COUNT' or name == 'ENEMY_COUNT' then
        local p = split(arg, '.')
        t = ('%s %s %s'):format(CMP[p[1]] or names(p[1]), p[2] or '?', name == 'PARTY_COUNT' and 'party members' or 'enemies')
        local low = tostring(p[3]):match('^HPLT(%d+)$')
        if low then t = t .. (' below %s%% HP'):format(low)
        elseif name == 'ENEMY_COUNT' then if (tonumber(p[3]) or 0) > 0 then t = t .. (' above %s%% HP'):format(p[3]) end
        elseif p[3] and p[3] ~= '' then t = t .. ' with ' .. names(p[3]) end
    elseif name:find('IN_ROLE_') then t = (name:find('^NOT') and 'not a ' or 'a ') .. name:match('_(%u+)$'):lower()
    else
        local form = WHEN[name]
        t = form and form:gsub('%%n', function () return names(arg) end):gsub('%%s', function () return tostring(arg) end) or (V.pretty(name:lower()) .. (arg ~= '' and ' ' .. names(arg) or ''))
    end
    if tail:find('^S') and t ~= 'always' then t = own(t) end
    return of .. t, either
end
function G.does(kind, name)
    if KIND[kind] then return KIND[kind] end
    local n = V.pretty(tostring(name or ''):lower())
    if kind == 'f' then return 'Best ' .. n
    elseif kind == 'c' then return 'Magic burst, up to ' .. (TIER[tonumber(name)] or '?')
    elseif kind == 'w' then return name == 'BEST' and 'Best weapon skill' or 'Weapon skill: ' .. n
    elseif kind == 'k' then return 'Sneak + Trick Attack, then ' .. (name == 'BEST' and 'the best weapon skill' or n)
    elseif kind == 'i' then return 'Use ' .. n elseif kind == 'x' then return 'Shoot ' .. n elseif kind == 't' then return 'Pet: ' .. n
    elseif kind == 'a' then
        local t, mask = {}, tonumber(name) or 0
        for i, a in ipairs(AILMENTS) do if math.floor(mask / 2 ^ (i - 1)) % 2 == 1 then t[#t + 1] = a end end
        return 'Cure ailments' .. (#t < #AILMENTS - 1 and ': ' .. table.concat(t, ', ') or '')
    end
    return n
end
function G.read(text)                            -- the server's line for one rule
    if text:find('^%?held') then
        local who, kind, name = text:match('^%?held ([%w_]+) %-> (%w+) ?([%w_]*)')
        return { held = true, on = true, act = name and name ~= '' and V.pretty(name:lower()) or 'A rule', who = who and WHO[who], when = 'Never used: over 4 conditions, or it needs alliances' }
    end
    if text == '?' then return { odd = true, on = true, act = 'A rule this page can\'t read', when = 'Open the Gambits add-on to change this set.' } end
    local f = split(text, ',')
    local target = f[2] or ''
    local base = target:match('^[%u_]+') or target
    local who, out = WHO[base] or V.pretty(base:lower()), {}
    for sign, role in target:sub(#base + 1):gmatch('([%.%-])([%u_]+)') do out[#out + 1] = (sign == '-' and 'not ' or 'or ') .. (ROLE[role] or role:lower()) end
    if #out > 0 then who = who .. ' (' .. table.concat(out, ', ') .. ')' end
    local itself = base == 'TRIGGER_SELF_ACTION_TARGET'
    if base == 'SELF' and (f[7] == 'w' or f[7] == 'k') then itself, who = true, 'the enemy' end       -- (a weapon skill always goes to its enemy)
    local when
    for _, at in ipairs({ 3, 5, 12, 14, 19, 21, 23, 25 }) do
        if f[at] and f[at] ~= '' then
            local t, either = G.when(f[at], f[at + 1] or '')
            if itself and (not f[at]:find('%.') or f[at]:find('%.O$')) and (t:find('^[HMT]P ') or t:find('^has ')) then t = own(t) end
            when = when == 'always' and t or when and t == 'always' and when or when and when .. (either and ' or ' or ' and ') .. t or t
        end
    end
    local flags = f[16] or ''
    when = (when or 'always'):gsub('^%l', string.upper)
    if flags:find('o') and not when:lower():find('out of combat', 1, true) then when = when .. ', out of combat too' end
    if tonumber(f[9]) and tonumber(f[9]) > 0 then when = when .. (', every %s s at most'):format(f[9]) end
    if tonumber(f[10]) and tonumber(f[10]) > 1 then when = when .. (', from level %s'):format(f[10]) end
    return { on = f[1] ~= '0', kind = f[7], name = f[8] or '', act = G.does(f[7], f[8]), who = who, when = when }
end
-- what a set lacks that its job is there for
local MELEE = { WAR = true, MNK = true, THF = true, PLD = true, DRK = true, BST = true, SAM = true, NIN = true, DRG = true, RNG = true }
function G.warnings(job, rules)
    local heals, skills, pulls = false, false, false
    for _, r in ipairs(rules) do
        if r.odd then return {} end              -- (one it can't read might be the very one)
        if r.on then
            heals = heals or r.kind == 'h' or (r.kind == 'f' or r.kind == 's') and r.name:find('^CUR[EA]') ~= nil
            skills = skills or r.kind == 'w' or r.kind == 'k'
            pulls = pulls or r.name == 'PROVOKE' or r.name == 'FLASH'
        end
    end
    local out = {}
    if job == 'WHM' and not heals then out[#out + 1] = 'This set has no healing rule.' end
    if MELEE[job] and not skills then out[#out + 1] = 'This set has no weapon skill rule, so none will be used.' end
    if job == 'PLD' and not pulls then out[#out + 1] = 'This set has no Provoke or Flash, so enemies may not stay on them.' end
    return out
end

-- ------------------------------------------------------------------ the view
function G.rows(m)                               -- the built-in rules, then the sets for this job
    local sets = G.sets[m.job]
    if not sets then return nil end
    local out = { { num = 0, name = 'Built-in rules' } }
    for _, s in ipairs(sets) do out[#out + 1] = s end
    if E.draft then out[#out + 1] = { name = 'Keep editing: ' .. E.draft.name, go = E.resume } end
    out[#out + 1] = { name = 'Make a new set', go = function () E.new(m) end }
    out[#out + 1] = { name = 'Make one from a copied share code', go = function () E.import(m) end }
    return out
end
local function mark(m, num)                      -- how a set stands with this mate
    local g = G.mates[m.slot]
    if not g then return '' end
    if g.state == 'pending' or g.state == 'applying' then return g.chosen == num and (g.state == 'applying' and 'going on...' or 'not on yet') or g.live == num and 'running now' or '', g.chosen == num end
    if g.chosen ~= num then return '' end
    return (g.state == 'set' or g.state == 'job') and 'in use' or 'chosen', false, true
end
function G.use(m, num)
    local g = G.mates[m.slot]
    if g and g.chosen == num and g.state ~= 'fallback' then S.note = { text = m.name .. ' has that one already.', at = os.clock() }; return end
    S.act(('!squad ruleset %d %s'):format(m.slot, num > 0 and num or 'off'), 'Changing ' .. m.name .. '\'s gambits...')
    G.stale()
    S.open.pick = nil
end
function G.open(m, row) local r = (G.rows(m) or {})[row]; if r and r.go then r.go() elseif r then S.open.pick = { set = r, scroll = 0 } end end
function G.count(m) return #(G.rows(m) or {}) end
function G.press(m, q, what)
    local p = q.pick
    if p and p.edit then E.press(what); return true end
    if p then
        local two = p.set.num > 0 and not select(3, mark(m, p.set.num)) and not select(2, mark(m, p.set.num))
        if what == 'back' or what == 'left' and not (two and p.edits) then q.pick = nil
        elseif what == 'left' then p.edits = false elseif what == 'right' then p.edits = two
        elseif what == 'up' then p.scroll = math.max(0, p.scroll - 1) elseif what == 'down' then p.scroll = p.scroll + 1
        elseif what == 'select' then if p.set.num > 0 and (p.edits or not two) then E.edit(m, p.set) else G.use(m, p.set.num) end end
        return true
    end
    if q.item >= 3 and what == 'select' then G.open(m, q.item - 2); return true end
    return false
end
function G.wheel(m, q, step)
    if q.pick and q.pick.edit then E.wheel(step) elseif q.pick then q.pick.scroll = math.max(0, q.pick.scroll + step) elseif q.item >= 3 then q.item = math.max(3, math.min(2 + G.count(m), q.item + step)) end
end
function G.tick(m, q, now)
    for id, w in pairs(G.wait) do if now - w.at > 9 then G.wait[id] = nil; if not G.known then G.tries = G.tries + 1 end end end
    if G.tries >= 3 then return end              -- (a server without gambits)
    local g = G.mates[m.slot]
    if now - (G.mates_at or -99) > ((not g or g.job ~= m.job or (g.state == 'off') == m.out) and 5 or 20) then ask('mates', nil, 'all') end
    local sets = G.sets[m.job]
    if now - (sets and sets.at or -99) > 60 then ask('list', m.job, m.job) end
    local s = q.pick and q.pick.set
    if s and s.num > 0 then
        for _, x in ipairs(sets or {}) do if x.num == s.num then q.pick.set = x; s = x end end               -- (changed meanwhile)
        local r = G.rules[s.num]
        if not r or r.rev ~= s.rev and now - r.at > 6 then ask('get', s.num .. ' h', s.num, true) end
        local key = m.slot .. ' ' .. s.num
        if r and m.out and not r.gone and (not G.cant or G.cant.key ~= key or now - G.cant.at > 60) then ask('chk', key, key) end
    end
end
local function set_page(g, m, q)
    local dl, k, x, w, p = g.dl, g.k, g.x, g.w, q.pick
    local s = p.set
    local t, waits, on = mark(m, s.num)
    local two = s.num > 0 and not on and not waits
    local function knob(words, bx, bw, lit, fn)
        L.image(dl, lit and 'glass/tab_on' or 'glass/tab_off', bx, g.y - 6 * k, bw, 38 * k); if lit then L.image(dl, 'glass/row_pick', bx, g.y - 6 * k, bw, 38 * k, g.pulse * 0.55) end
        L.text(dl, words, bx + bw / 2, g.y + 1 * k, 21 * k, lit and L.WHITE or L.SOFT, 0.5, lit); g.hit(bx, g.y - 6 * k, bw, 38 * k, fn)
    end
    local ew = s.num > 0 and (s.own and 80 or 130) * k or 0
    if s.num > 0 then knob(s.own and 'Edit' or 'Edit a copy', x + w - ew, ew, not two or p.edits, function () E.edit(m, s) end) end
    g.fit(dl, s.name, x, g.y, 26 * k, w - ew - (two and 170 or s.num == 0 and 180 or 120) * k, L.GOLD, 0, true)
    if on or waits then L.text(dl, t, x + w - ew - 12 * k, g.y + 4 * k, 21 * k, waits and L.YELLOW or L.GOLD, 1)
    elseif two then knob('Use this set', x + w - ew - 156 * k, 150 * k, not p.edits, function () G.use(m, s.num) end)
    else
        L.image(dl, 'glass/tab_on', x + w - 200 * k, g.y - 6 * k, 200 * k, 38 * k); L.image(dl, 'glass/row_pick', x + w - 200 * k, g.y - 6 * k, 200 * k, 38 * k, g.pulse * 0.55)
        L.text(dl, 'Use this set', x + w - 100 * k, g.y + 1 * k, 22 * k, L.WHITE, 0.5, true)
        g.hit(x + w - 200 * k, g.y - 6 * k, 200 * k, 38 * k, function () G.use(m, s.num) end)
    end
    local top = g.y + 44 * k
    if s.num == 0 then
        L.text(dl, 'The server\'s own rules for ' .. m.job .. '.', x + w / 2, top + 90 * k, 25 * k, L.SOFT, 0.5)
        L.text(dl, 'They\'re a safe choice, but the server doesn\'t list them.', x + w / 2, top + 124 * k, 21 * k, GREY, 0.5)
        return
    end
    local r = G.rules[s.num]
    if not r then L.text(dl, 'Asking the server...', x + w / 2, top + 90 * k, 26 * k, L.SOFT, 0.5); return end
    if r.gone then L.text(dl, 'The server doesn\'t have this set any more.', x + w / 2, top + 90 * k, 24 * k, L.SOFT, 0.5); return end
    for _, l in ipairs(G.warnings(s.job, r)) do g.fit(dl, l, x, top, 21 * k, w, L.YELLOW); top = top + 28 * k end
    local rh = 52 * k
    local fits = math.max(1, math.min(G.SHOWN, math.floor((g.bottom - top - 28 * k) / rh)))
    p.scroll = math.max(0, math.min(p.scroll, #r - fits))
    for i = p.scroll + 1, math.min(#r, p.scroll + fits) do
        local e, ry = r[i], top + (i - p.scroll - 1) * rh
        L.image(dl, 'glass/row_dark', x, ry, w, rh - 4 * k, 0.55)
        L.text(dl, tostring(i), x + 30 * k, ry + 13 * k, 20 * k, GREY, 1)
        g.fit(dl, e.act .. (e.who and ' on ' .. e.who or ''), x + 44 * k, ry + 3 * k, 22 * k, w - (e.on and 56 or 100) * k, e.on and L.WHITE or GREY)
        local cant = m.out and G.cant and G.cant.key == m.slot .. ' ' .. s.num and G.cant[i]
        g.fit(dl, cant and 'Can\'t be used now: ' .. cant or e.when, x + 44 * k, ry + 26 * k, 18 * k, w - 56 * k, (cant or e.held) and L.YELLOW or GREY)
        if not e.on then L.text(dl, 'off', x + w - 10 * k, ry + 5 * k, 19 * k, GREY, 1) end
    end
    L.text(dl, 'From the top down: the first rule that fits is used.', x, g.bottom - 22 * k, 18 * k, GREY)
    if #r > fits then L.text(dl, ('%d to %d of %d'):format(p.scroll + 1, math.min(#r, p.scroll + fits), #r), x + w, g.bottom - 22 * k, 18 * k, L.SOFT, 1) end
end
function G.draw(g, m, q)
    local dl, k, x, w = g.dl, g.k, g.x, g.w
    if q.pick and q.pick.edit then return E.draw(g) end
    if q.pick then return set_page(g, m, q) end
    local rows, now = G.rows(m), G.mates[m.slot]
    if not rows or not now then
        L.text(dl, G.tries >= 3 and 'This server has no gambits to show.' or 'Asking the server...', x + w / 2, g.y + 110 * k, 26 * k, L.SOFT, 0.5)
        return
    end
    L.text(dl, 'Rule sets for ' .. m.job, x, g.y, 26 * k, L.GOLD, 0, true)
    local top, rh, at = g.y + 40 * k, 41 * k, math.max(1, q.item - 2)
    q.itop = math.max(at - G.ROWS + 1, math.min(q.itop, at)); q.itop = math.max(1, math.min(q.itop, math.max(1, #rows - G.ROWS + 1)))
    for i = q.itop, math.min(#rows, q.itop + G.ROWS - 1) do
        local r, ry = rows[i], top + (i - q.itop) * rh
        L.image(dl, 'glass/row_dark', x, ry, w, rh - 4 * k, 0.55)
        if q.pane and q.item == i + 2 then L.image(dl, 'glass/row_pick', x, ry, w, rh - 4 * k, g.pulse) end
        local t, waits, on = '', false, false
        if r.num then t, waits, on = mark(m, r.num) end
        g.fit(dl, r.name, x + 14 * k, ry + 7 * k, 23 * k, w - 250 * k, waits and L.YELLOW or on and L.GOLD or r.go and L.SOFT or L.WHITE)
        L.text(dl, t, x + w - 100 * k, ry + 9 * k, 19 * k, waits and L.YELLOW or on and L.GOLD or L.SOFT, 1)
        if r.count then L.text(dl, r.count .. ' rules', x + w - 12 * k, ry + 9 * k, 19 * k, GREY, 1) end
        g.hit(x, ry, w, rh - 4 * k, function () q.pane, q.item = true, i + 2; G.open(m, i) end)
    end
    if q.itop > 1 then L.image(dl, 'glass/scroll_up', x + w / 2 - 12 * k, top - 15 * k, 24 * k, 14 * k) end
    if q.itop + G.ROWS - 1 < #rows then L.image(dl, 'glass/scroll_down', x + w / 2 - 12 * k, top + G.ROWS * rh, 24 * k, 14 * k) end
    local t = {}
    if now.state == 'pending' then t[1] = now.why == 'edited' and 'This set was changed. Press Apply changes to use the new rules.' or 'Press Apply changes to use it now.'
    elseif now.state == 'off' and not m.out then t[1] = m.name .. ' is away: the chosen set is used at the next call.'
    elseif now.state == 'fallback' then t[1] = 'The chosen set couldn\'t be used, so the built-in rules are running.'
    elseif now.state == 'addon' then t[1] = 'Another add-on is running ' .. m.name .. ' right now.' end
    if now.dropped > 0 and m.out then t[#t + 1] = ('%d rule%s left out: %s can\'t use %s yet.'):format(now.dropped, now.dropped == 1 and ' is' or 's are', m.name, now.dropped == 1 and 'it' or 'them') end
    for i, l in ipairs(t) do g.fit(dl, l, x, top + G.ROWS * rh + (18 + (i - 1) * 27) * k, 20 * k, w, now.state == 'off' and GREY or L.YELLOW) end
end
return G
