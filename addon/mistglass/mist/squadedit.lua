-- Making and changing a rule set on the squad page. Everything is one kind of screen: a list of rows, some with a value to
-- turn left and right. The set is changed here only; nothing goes to the server before Save, and what it saved is read back.
local L, imgui = require('mist.lib'), require('imgui')
local E = { cats = {}, skills = {}, things = {}, stack = {}, cant = {} }
E.SHOWN, E.MOST, E.NAME = 11, 32, 24
local GREY = { 0.66, 0.73, 0.80 }
local S, V, G
function E.join(page, views, rules) S, V, G = page, views, rules end
function E.forget() E.cats, E.skills, E.things, E.stack, E.cant = {}, {}, {}, {}, {}; E.draft, E.saving, E.type, E.check = nil, nil, nil, nil end
local function say(t) S.note = { text = t, at = os.clock() } end
local function set_of(s) local t = {}; for w in s:gmatch('%S+') do t[#t + 1] = w; t[w] = true end return t end

-- ------------------------------------------------------------------ a rule: the server's line and back
local AT = { { 3, 4 }, { 5, 6 }, { 12, 13 }, { 14, 15 }, { 19, 20 }, { 21, 22 }, { 23, 24 }, { 25, 26 } }
function E.parse(text)
    if not text or text == '?' then return { odd = true } end
    local f = {}
    for p in (text .. ','):gmatch('(.-),') do f[#f + 1] = p end
    local base, tail = (f[2] or ''):match('^([%u_]+)(.*)$')
    if #f < 8 or not base then return { odd = true } end
    local function v(i) return f[i] ~= nil and f[i] ~= '' and f[i] or nil end
    local r = { on = f[1] ~= '0', target = base, roles = {}, conds = {}, kind = f[7], name = v(8), retry = v(9), level = v(10), id = v(11), flags = f[16] or '', gs = v(17), gss = v(18), scope = v(27), tactics = v(28) }
    for sign, role in tail:gmatch('([%.%-])([%u_]+)') do r.roles[#r.roles + 1] = { role, sign } end
    for _, at in ipairs(AT) do
        if v(at[1]) then
            local id, more = f[at[1]]:match('^([%w_]+)%.?(%u*)$')
            if not id then return { odd = true } end
            r.conds[#r.conds + 1] = { id = id, of = more:gsub('O$', ''), either = more:find('O$') ~= nil, arg = f[at[2]] or '' }
        end
    end
    if r.id and r.id:find('^r%d+$') then r.id = nil end               -- (only where it once stood)
    return r
end
function E.write(r)
    local f = { r.on and '1' or '0', r.target }
    for _, sign in ipairs({ '.', '-' }) do for _, x in ipairs(r.roles) do if x[2] == sign then f[2] = f[2] .. sign .. x[1] end end end
    local wide = #r.conds > 4 or r.scope or r.tactics or r.flags:find('[tx]')
    local long = wide or #r.conds > 2 or r.flags ~= '' or r.gs or r.gss
    for _, c in ipairs(r.conds) do long = long or c.of ~= '' or c.either end
    local function cond(i)
        local c = r.conds[i]
        if not c then return '', '' end
        local more = c.of .. (c.either and i > 1 and 'O' or '')
        return c.id .. (more ~= '' and '.' .. more or ''), c.arg
    end
    f[3], f[4] = cond(1); f[5], f[6] = cond(2)
    f[7], f[8], f[9] = r.kind, r.name or '', r.retry or ''
    if long then
        f[10], f[11] = r.level or '', r.id or ''
        f[12], f[13] = cond(3); f[14], f[15] = cond(4)
        f[16] = r.flags
        if wide or r.gs or r.gss then f[17] = r.gs or '' end
        if wide or r.gss then f[18] = r.gss or '' end
        if wide then for i = 5, 8 do f[9 + i * 2], f[10 + i * 2] = cond(i) end; f[27], f[28] = r.scope or '', r.tactics or '' end
    elseif r.level or r.id then f[10] = r.level or ''; if r.id then f[11] = r.id end end
    return table.concat(f, ',')
end
local function text_of(d) local t = { d.name }; for i, r in ipairs(d.rules) do t[i + 1] = r.odd and '?' or E.write(r) end return table.concat(t, ';') end
function E.dirty() local d = E.draft; return d ~= nil and text_of(d) ~= d.was end

-- ------------------------------------------------------------------ what there is to choose from
local TARGETS = { SELF = 'Itself', PARTY = 'A party member', PARTY_LOWEST_HPP = 'Whoever has the lowest HP', TANK = 'The tank', CASTER = 'A mage', MELEE = 'A melee fighter', RANGED = 'A ranged fighter', TOP_ENMITY = 'Whoever the enemy is after',
    TARGET = 'The enemy', MASTER = 'You', TRIGGER_SELF_ACTION_TARGET = 'The enemy, checked on itself', ENEMY_ADD = 'Another enemy', HEALER = 'The healer', PARTY_FALLEN = 'A fallen party member' }
local ROLES = { { 'TANK', 'Tanks' }, { 'MELEE', 'Melee' }, { 'CASTER', 'Mages' }, { 'RANGED', 'Ranged' }, { 'HEALER', 'Healers' } }
local IS_ROLE = set_of('TANK MELEE CASTER RANGED HEALER')
local KINDS = { { 'h', 'The Cure that fits' }, { 'f', 'Best spell of a kind' }, { 's', 'One spell' }, { 'j', 'Job ability' }, { 'w', 'Weapon skill' }, { 'a', 'Cure ailments' }, { 'z', 'Erase' }, { 'r', 'Ranged attack' },
    { 'n', 'Best nuke for its weakness' }, { 'g', 'Best -ga nuke for its weakness' }, { 'b', 'Magic burst' }, { 'c', 'Magic burst, up to a tier' }, { 'e', 'Best Enspell for its weakness' }, { 'k', 'Sneak + Trick Attack, then a weapon skill' },
    { 'x', 'Shoot special ammunition' }, { 'i', 'Use an item' }, { 't', 'Pet command' } }
local PET = { BST = 'CALL FIGHT HEEL REWARD RELEASE', DRG = 'CALL RELEASE', PUP = 'CALL FIGHT HEEL REPAIR RELEASE MANEUVER', SMN = 'CALL FIGHT HEEL RELEASE' }
local AILMENTS = { 'Petrification', 'Sleep', 'Silence', 'Paralysis', 'Doom / Curse', 'Blindness', 'Poison', 'Disease' }
local ERASES = { 'Slow', 'Bind', 'Weight', 'Elegy', 'Addle', 'Max HP / MP down', 'Bio', 'Dia', 'Requiem', 'Elemental', 'Attack / Defense down', 'Accuracy / Evasion down', 'Magic down', 'Stat down', 'Anything else' }
E.EFFECTS = set_of([[PROTECT SHELL REGEN REFRESH HASTE BLINK STONESKIN AQUAVEIL PHALANX RERAISE COPY_IMAGE INVISIBLE SNEAK SLEEP_I SLEEP_II LULLABY POISON PARALYSIS BLINDNESS SILENCE PETRIFICATION DISEASE PLAGUE CURSE_I DOOM CHARM_I
    BIND WEIGHT SLOW STUN ELEGY REQUIEM DIA BIO ADDLE FLASH TERROR AMNESIA BURN FROST CHOKE RASP SHOCK DROWN ENFIRE ENBLIZZARD ENAERO ENSTONE ENTHUNDER ENWATER
    BERSERK DEFENDER AGGRESSOR WARCRY FOCUS DODGE COUNTERSTANCE SNEAK_ATTACK TRICK_ATTACK SENTINEL COVER RAMPART LAST_RESORT SOULEATER ARCANE_CIRCLE HOLY_CIRCLE WARDING_CIRCLE THIRD_EYE HASSO SEIGAN MEDITATE SHARPSHOT BARRAGE CAMOUFLAGE
    DIVINE_SEAL ELEMENTAL_SEAL AFFLATUS_SOLACE COMPOSURE YONIN INNIN MINUET MARCH MINNE PAEON BALLAD MADRIGAL PRELUDE BUST DOUBLE_UP_CHANCE SNAKE_EYE FOOD MEDICINE WEAKNESS]])
local FAMILIES = set_of([[GOBLIN ORC QUADAV YAGUDO SAHAGIN TONBERRY ANTICA GIGAS BUGBEAR LAMIAE MAMOOL_JA TROLL DEMON AHRIMAN HECTEYES IMP SKELETON GHOST CORSE HOUND DOOMED QUTRUB SHADOW BAT FLOCK_BAT BIRD COCKATRICE BEE BEETLE CRAWLER SPIDER SCORPION
    FLY ANTLION WORM SLIME FLAN LEECH CRAB PUGIL FROG SEA_MONK URAGNITE BOMB CLUSTER GOLEM DOLL EVIL_WEAPON MAGIC_POT BEHEMOTH BUFFALO COEURL DHALMEL MANTICORE RABBIT RAM SHEEP TIGER OPO_OPO LIZARD RAPTOR EFT ADAMANTOISE BUGARD MANDRAGORA FUNGUAR
    SAPLING TREANT CACTAUR MORBOL DRAGON WYVERN HYDRA PUK ELEMENTAL HIPPOGRYPH CRAVER GORGER RECEPTACLE SEETHER THINKER WANDERER WEEPER]])
local ECOS = set_of('UNDEAD ARCANA DEMON DRAGON BEASTMEN BEAST BIRD AQUAN AMORPH LIZARD PLANTOID VERMIN ELEMENTAL EMPTY LUMINIAN LUMINION HUMANOID ARCHAIC_MACHINE VORAGEAN')
local IMMUNE = set_of('SLOW PARALYZE BLIND SILENCE POISON GRAVITY BIND STUN LIGHT_SLEEP DARK_SLEEP PETRIFY ELEGY REQUIEM ADDLE ASPIR TERROR DISPEL PLAGUE CURSE')
local DAMAGE = set_of('SLASHING PIERCING BLUNT HAND_TO_HAND MAGIC FIRE ICE WIND EARTH THUNDER WATER LIGHT DARK')
local TWO_HOURS = set_of('ANY CHAINSPELL MIGHTY_STRIKES HUNDRED_FISTS MANAFONT PERFECT_DODGE INVINCIBLE BLOOD_WEAPON SOUL_VOICE EAGLE_EYE_SHOT MEIKYO_SHISUI ASTRAL_FLOW SPIRIT_SURGE AZURE_LORE OVERDRIVE TRANCE')
E.LISTS = { effect = E.EFFECTS, mobFamily = FAMILIES, ecosystem = ECOS, immunity = IMMUNE }           -- (the tests hold these against the server's own)
local GROUPS = { { 'HP, MP and TP', '^HPP ^MPP ^TP_ ^HP_M ^HAS_MP' }, { 'Buffs and ailments', 'STATUS ^ERASABLE ^DISPELL ^MOD_LT ^UNDER_TWO' }, { 'The enemy\'s attention', 'ENMITY ^HATE' },
    { 'What the enemy is or does', '^READYING ^CASTING ^CAST_ ^ENEMY_[FENM] ^NOT_ENEMY IMMUNE TAKES ^WEAK ^RESISTS REACH' }, { 'Weapon skills and bursts', '^SC_ ^NOT_SC ^MB_ ^JA_' }, { 'How many, and who is there', 'COUNT ROLE PT_HAS ^LVL' }, { 'Pets', 'PET' }, { 'Corsair rolls', '^ROLL' }, { 'Anything else', '.' } }
-- conditions that are about the fight and not about someone
local NOBODY = set_of('ALWAYS RANDOM TIMER PARTY_COUNT ENEMY_COUNT ENEMY_FAMILY PT_HAS_TANK NOT_PT_HAS_TANK JA_ON_COOLDOWN JA_READY ENEMY_ECOSYSTEM NOT_ENEMY_ECOSYSTEM OUT_OF_COMBAT SC_PARTNER_READY NOT_IN_MELEE_REACH IN_MELEE_REACH HATE_LT HATE_GTE ENEMY_NAMED NOT_ENEMY_NAMED ENEMY_MOVE')
local ABOUT = { { '', 'Whoever the rule is for' }, { 'S', 'Itself' }, { 'E', 'Its enemy' }, { 'T', 'Its enemy\'s target' }, { 'P', 'Its pet' } }
local CMP = { { 'AT_LEAST', 'At least' }, { 'EXACTLY', 'Exactly' }, { 'AT_MOST', 'At most' }, { 'MORE_THAN', 'More than' }, { 'FEWER_THAN', 'Fewer than' } }
local function nice(n) return V.pretty(tostring(n or ''):lower()) end

-- the server's answers: what this mate can use (its lines carry a check number)
function E.catalog(slot, got, check)
    local h, c = 7, { t = {}, c = {}, f = {}, j = {}, s = {}, u = {} }
    for _, l in ipairs(got) do for item in l[2]:gmatch('[^,]+') do
        for b in (l[1] .. ':' .. item .. '\n'):gmatch('.') do h = (h * 31 + b:byte()) % 1000000007 end
        if c[l[1]] then table.insert(c[l[1]], item) end
    end end
    if h ~= tonumber(check) then return end
    c.at, c.cond = os.clock(), {}
    for _, x in ipairs(c.c) do local id, k, lo, hi = x:match('^([%w_]+):(%a):?(%d*):?(%d*)$'); if id then c.cond[id] = { kind = k, lo = tonumber(lo), hi = tonumber(hi) } end end
    for _, m in ipairs(S.mates) do if m.slot == slot then c.job = m.job end end
    E.cats[slot] = c
end
local function mate() local d = E.draft; for _, m in ipairs(S.mates) do if d and m.slot == d.slot then return m end end end
local function cat() return E.draft and E.cats[E.draft.slot] end

-- ------------------------------------------------------------------ screens
local function top() return E.stack[#E.stack] end
local function push(title, rows, at) E.stack[#E.stack + 1] = { title = title, rows = rows, row = at or 1, top = 1 } end
local function pop(n) for _ = 1, n or 1 do if #E.stack > 1 then E.stack[#E.stack] = nil end end end
local function choices(title, list, now, pick)   -- list: { value, words, note, grey }
    local at = 1
    for i, x in ipairs(list) do if x[1] == now then at = i end end
    push(title, function ()
        local out = {}
        for i, x in ipairs(list) do out[i] = { t = x[2], v = x[1] == now and now ~= nil and 'now' or x[3], grey = x[4], go = function () pick(x[1]) end } end
        if #out == 0 then out[1] = { t = 'Nothing to choose from here.', grey = true } end
        return out
    end, at)
    top().long = true
end
local function named(list) local t = {}; for i, n in ipairs(list) do t[i] = { n, nice(n) } end table.sort(t, function (a, b) return a[2] < b[2] end) return t end
local function cycle(list, now, step) for i, x in ipairs(list) do if x[1] == now then return list[(i - 1 + step) % #list + 1][1] end end return list[1][1] end
local function word(list, now) for _, x in ipairs(list) do if x[1] == now then return x[2] end end return nice(now) end
local function ask_text(text, most, good) E.type = { box = { text }, most = most, good = good, focus = true } end
-- a number's row: turned left and right, or typed
local function number(t, now, lo, hi, step, set, words)
    local n = tonumber(now)
    return { t = t, v = words and words(n) or tostring(n or lo), side = function (s) set(math.max(lo, math.min(hi, (n or lo) + s * step))) end,
        go = function () ask_text(tostring(n or ''), 5, function (x) x = tonumber(x:match('%d+')); if x then set(math.max(lo, math.min(hi, x))) end end) end }
end
local function step_of(id) return id:find('^TP') and 100 or id:find('MISSING') and 25 or (id:find('^LVL') or id:find('^ROLL')) and 1 or 5 end

-- a condition --------------------------------------------------------------
local function abilities() local t = {}; for _, x in ipairs(cat().j) do local n = x:match('^([%w_]+)'); t[#t + 1] = { n, nice(n) } end table.sort(t, function (a, b) return a[2] < b[2] end) return t end
local function value_of(c, done)                 -- choose the name a condition takes
    local k = (cat().cond[c.id] or {}).kind
    local function took(v) c.arg = v; done() end
    if k == 'e' then local t = named(E.EFFECTS); table.insert(t, { false, 'Another one: type its name' }); choices('Which effect?', t, c.arg, function (v) if v then took(v) else ask_text('', 30, function (x) x = x:upper():gsub('[^%w]+', '_'):gsub('^_+', ''):gsub('_+$', ''); if x ~= '' then took(x) end end) end end)
    elseif k == 'j' then choices('Which ability?', abilities(), c.arg, took)
    elseif k == 'y' then choices('Which kind of enemy?', named(FAMILIES), c.arg, took)
    elseif k == 'o' then choices('Which kind of enemy?', named(ECOS), c.arg, took)
    elseif k == 'i' then choices('Immune to what?', named(IMMUNE), c.arg, took)
    elseif k == 'k' then choices('Which one?', named(c.id == 'UNDER_TWO_HOUR' and TWO_HOURS or DAMAGE), c.arg, took)
    elseif k == 'w' then ask_text(nice(c.arg), 40, function (x) x = x:upper():gsub('[\'’]', ''):gsub('[^%w]+', '_'):gsub('^_+', ''):gsub('_+$', ''); if x ~= '' then took(x) end end)
    else done() end
end
local NAMES = set_of('e j y o i k w')
local FIRST = { HPP_LT = '50', HPP_GTE = '50', MPP_LT = '50', MPP_GTE = '30', TP_LT = '1000', TP_GTE = '1000', HP_MISSING = '100', TIMER = '30', RANDOM = '50', LVL_LT = '50', LVL_GTE = '50', HATE_LT = '80', HATE_GTE = '80', HAS_MP_MPP_LT = '50', HAS_MP_MPP_GTE = '50' }
local function pick_condition(c, done)
    local by, known = {}, cat().cond
    for i = 1, #GROUPS do by[i] = {} end
    for id, x in pairs(known) do
        if x.kind ~= 'x' then for i, g in ipairs(GROUPS) do
            local hit; for p in g[2]:gmatch('%S+') do hit = hit or id:find(p) end
            if hit then table.insert(by[i], { id, (G.label(id)) }); break end
        end end
    end
    local list = {}
    for i, g in ipairs(GROUPS) do if #by[i] > 0 then table.sort(by[i], function (a, b) return a[2] < b[2] end); list[#list + 1] = { i, g[1], #by[i] .. '' } end end
    local depth = #E.stack
    choices('When?', list, nil, function (i)
        choices(GROUPS[i][1], by[i], c.id, function (id)
            local n = { id = id, of = NOBODY[id] and '' or c.of or '', either = c.either or false, arg = '' }
            local x = known[id]
            if x.lo then n.arg = tostring(math.max(x.lo, math.min(x.hi or x.lo, tonumber(FIRST[id]) or x.lo)))
            elseif x.kind == 'm' then n.arg = 'UTSUSEMI.2' elseif x.kind == 'p' then n.arg = 'AT_LEAST.2' elseif x.kind == 'q' then n.arg = 'AT_LEAST.2' end
            value_of(n, function () pop(#E.stack - depth); done(n) end)
        end)
    end)
end
local function condition_page(r, i)
    push('Condition', function ()
        local c = r.conds[i]
        if not c then return { { t = 'Gone.', grey = true } } end
        local x, out = cat() and cat().cond[c.id] or {}, {}
        out[1] = { t = 'When', v = G.label(c.id), go = function () pick_condition(c, function (n) r.conds[i] = n end) end }
        if x.lo then out[#out + 1] = number('Value', c.arg, x.lo, x.hi or 9999, step_of(c.id), function (n) c.arg = tostring(n) end)
        elseif NAMES[x.kind or ''] then out[#out + 1] = { t = 'Which', v = G.names(c.arg), go = function () local d = #E.stack; value_of(c, function () pop(#E.stack - d) end) end }
        elseif x.kind == 'm' then
            local m, n = c.arg:match('^([%w_]+)%.(%d+)$')
            out[#out + 1] = { t = 'What', v = m == 'BLINK' and 'Blink' or 'Utsusemi shadows', side = function () c.arg = (m == 'BLINK' and 'UTSUSEMI' or 'BLINK') .. '.2' end }
            out[#out + 1] = number('Below', n, 1, m == 'BLINK' and 3 or 7, 1, function (v) c.arg = m .. '.' .. v end)
        elseif x.kind == 'p' or x.kind == 'q' then
            local p = {}; for w in c.arg:gmatch('[^%.]+') do p[#p + 1] = w end
            local function put() c.arg = table.concat(p, '.') end
            out[#out + 1] = { t = 'How many', v = word(CMP, p[1]), side = function (s) p[1] = cycle(CMP, p[1], s); put() end }
            out[#out + 1] = number('Number', p[2], 0, x.kind == 'p' and 6 or 20, 1, function (n) p[2] = tostring(n); put() end)
            if x.kind == 'q' then out[#out + 1] = number('Counting those with HP above', p[3] or '0', 0, 95, 5, function (n) p[3] = tostring(n); if n == 0 and not p[4] then p[3] = nil end put() end, function (n) return (n or 0) .. '%' end)
            else
                local low = (p[3] or ''):match('^HPLT(%d+)$')
                local kinds = { { '', 'All of them' }, { 'ASLEEP', 'Asleep' }, { 'HPLT', 'With low HP' } }
                if p[3] and not low and p[3] ~= 'ASLEEP' then kinds[4] = { p[3], 'With ' .. nice(p[3]) } end
                out[#out + 1] = { t = 'Counting', v = word(kinds, low and 'HPLT' or p[3] or ''), side = function (s) local n = cycle(kinds, low and 'HPLT' or p[3] or '', s); p[3] = n == 'HPLT' and 'HPLT50' or n ~= '' and n or nil; put() end }
                if low then out[#out + 1] = number('HP below', low, 1, 99, 5, function (n) p[3] = 'HPLT' .. n; put() end, function (n) return n .. '%' end) end
            end
        end
        if not NOBODY[c.id] then out[#out + 1] = { t = 'About', v = word(ABOUT, c.of), side = function (s) c.of = cycle(ABOUT, c.of, s) end } end
        if i > 1 then out[#out + 1] = { t = 'With the one before', v = c.either and 'Either is enough' or 'Both must be true', side = function () c.either = not c.either end } end
        if #r.conds > 1 then out[#out + 1] = { t = 'Remove this condition', hot = true, go = function () table.remove(r.conds, i); r.conds[1].either = false; pop() end } end
        out[#out + 1] = { t = 'Done', go = function () pop() end }
        return out
    end)
end

-- what a rule does ---------------------------------------------------------
-- a sensible beginning for a new rule: whom it is for, and when
local START = { CURE = { 'PARTY_LOWEST_HPP', 'HPP_LT', '60' }, CURAGA = { 'PARTY', 'PARTY_COUNT', 'AT_LEAST.3.HPLT60' }, DIA = { 'TARGET', 'NOT_STATUS', 'DIA' }, BIO = { 'TARGET', 'NOT_STATUS', 'BIO' }, SLOW = { 'TARGET', 'NOT_STATUS', 'SLOW' },
    PARALYZE = { 'TARGET', 'NOT_STATUS', 'PARALYSIS' }, BLIND = { 'TARGET', 'NOT_STATUS', 'BLINDNESS' }, SILENCE = { 'TARGET', 'NOT_STATUS', 'SILENCE' }, POISON = { 'TARGET', 'NOT_STATUS', 'POISON' }, SLEEP = { 'ENEMY_ADD', 'NOT_STATUS', 'SLEEP_I' },
    PROTECTRA = { 'PARTY', 'NOT_STATUS', 'PROTECT' }, SHELLRA = { 'PARTY', 'NOT_STATUS', 'SHELL' }, UTSUSEMI = { 'SELF', 'MOD_LT', 'UTSUSEMI.1' }, PROVOKE = { 'TARGET', 'NOT_HAS_TOP_ENMITY', '' }, FLASH = { 'TARGET', 'NOT_HAS_TOP_ENMITY', '' },
    ELEGY = { 'TARGET', 'NOT_STATUS', 'ELEGY' }, RAISE = { 'PARTY_FALLEN', 'ALWAYS', '' }, VALOR_MINUET = { 'MELEE', 'NOT_STATUS', 'MINUET' }, MARCH = { 'MELEE', 'NOT_STATUS', 'MARCH' }, MADRIGAL = { 'MELEE', 'NOT_STATUS', 'MADRIGAL' }, MAGES_BALLAD = { 'CASTER', 'NOT_STATUS', 'BALLAD' } }
for w in ('PROTECT SHELL HASTE REGEN'):gmatch('%S+') do START[w] = { 'PARTY', 'NOT_STATUS', w } end
for w in ('BLINK STONESKIN AQUAVEIL PHALANX'):gmatch('%S+') do START[w] = { 'SELF', 'NOT_STATUS', w } end
START.REFRESH = { 'CASTER', 'NOT_STATUS', 'REFRESH' }
local ENEMY = set_of('r n g b c x')
local HURTS = set_of('BANISH BANISHGA HOLY REPOSE GRAVITY FIRE BLIZZARD AERO STONE THUNDER WATER FIRAGA BLIZZAGA AEROGA STONEGA THUNDAGA WATERGA POISONGA DRAIN ASPIR ABSORB SLEEPGA KATON HYOTON HUTON DOTON RAITON SUITON JUBAKU HOJO KURAYAMI DOKUMORI FOE_REQUIEM FOE_LULLABY HORDE_LULLABY STUN DISPEL DISTRACT FRAZZLE SHIELD_BASH WEAPON_BASH JUMP HIGH_JUMP SUPER_JUMP STEAL MUG CHI_BLAST')
function E.start(r)
    local base = (r.name or ''):gsub('_[IV]+$', ''):gsub('_ICHI$', ''):gsub('_NI$', '')
    local s = r.kind == 'h' and { 'PARTY_LOWEST_HPP', 'HPP_LT', '75' } or r.kind == 'a' and { 'PARTY', 'ALWAYS', '' } or r.kind == 'z' and { 'PARTY', 'ALWAYS', '' } or (r.kind == 'w' or r.kind == 'k') and { 'SELF', 'TP_GTE', '1000' }
        or (r.kind == 'f' or r.kind == 's' or r.kind == 'j') and START[base] or (ENEMY[r.kind] or HURTS[base]) and { 'TARGET', 'ALWAYS', '' } or { 'SELF', 'ALWAYS', '' }
    local c = cat()
    if c then
        local ok; for _, t in ipairs(c.t) do ok = ok or t == s[1] end
        if s[1] ~= 'PARTY_FALLEN' and not ok or not c.cond[s[2]] then s = { 'SELF', 'ALWAYS', '' } end
    end
    r.target, r.conds = s[1], { { id = s[2], of = '', either = false, arg = s[3] } }
end
local function spells(kind)
    local c, out, has, later = cat(), {}, {}, {}
    for _, k in ipairs({ 's', 'u' }) do for _, x in ipairs(c[k]) do
        local n, lv = x:match('^([%w_]+):(%d+)')
        if n then (k == 's' and has or later)[n] = lv; out[#out + 1] = { n, nice(n), k == 's' and 'Lv ' .. lv or 'not sure yet', k == 'u' } end
    end end
    if kind == 's' then table.sort(out, function (a, b) if a[4] ~= b[4] then return not a[4] end return a[2] < b[2] end); return out end
    local now, rest = {}, {}
    for _, f in ipairs(c.f) do
        local mine; for n in pairs(has) do mine = mine or n == f or n:sub(1, #f + 1) == f .. '_' end
        table.insert(mine and now or rest, { f, nice(f), not mine and 'not at this level' or nil, not mine })
    end
    local function by(a, b) return a[2] < b[2] end
    table.sort(now, by); table.sort(rest, by)
    for _, x in ipairs(rest) do now[#now + 1] = x end
    return now
end
local function ticks(title, list, mask, done)
    push(title, function ()
        local out = {}
        for i, n in ipairs(list) do
            local on = math.floor(mask / 2 ^ (i - 1)) % 2 == 1
            local function turn() mask = mask + (on and -1 or 1) * 2 ^ (i - 1) end
            out[i] = { t = n, v = on and 'yes' or 'no', side = turn, go = turn, grey = not on }
        end
        out[#out + 1] = { t = 'All of them', go = function () mask = 2 ^ #list - 1 end }
        out[#out + 1] = { t = 'Done', go = function () if mask < 1 then say('Choose at least one.') else done(tostring(mask)) end end }
        return out
    end)
end
local function pick_action(r, done)
    local m, depth = mate(), #E.stack
    local list = {}
    for _, k in ipairs(KINDS) do if (k[1] ~= 'k' or m and (m.job == 'THF' or m.sub == 'THF')) and (k[1] ~= 't' or PET[E.draft.job]) then list[#list + 1] = k end end
    choices('What should it do?', list, r.kind, function (k)
        local function took(n)
            r.kind, r.name = k, n
            if k == 'e' or k == 't' or k == 'i' then r.target, r.roles = 'SELF', {} end
            pop(#E.stack - depth); done()
        end
        if k == 'f' or k == 's' then choices(k == 'f' and 'Best spell of which kind?' or 'Which spell?', spells(k), r.kind == k and r.name or nil, took)
        elseif k == 'j' then choices('Which ability?', abilities(), r.name, took)
        elseif k == 'w' or k == 'k' then
            local t, had = { { 'BEST', 'The best one' } }, {}
            for _, n in ipairs(E.skills[E.draft.slot] or {}) do t[#t + 1] = { n, nice(n) }; had[n] = true end
            if r.name and (r.kind == 'w' or r.kind == 'k') and r.name ~= 'BEST' and not had[r.name] then t[#t + 1] = { r.name, nice(r.name) } end
            choices(m and m.out and 'Which weapon skill?' or 'Which one? (call them to see all)', t, r.name, took)
        elseif k == 'c' then choices('Up to which tier?', { { '1', 'I' }, { '2', 'II' }, { '3', 'III' }, { '4', 'IV' }, { '5', 'V' }, { '6', 'VI' } }, r.name, took)
        elseif k == 'a' then ticks('Which ailments?', AILMENTS, r.kind == 'a' and tonumber(r.name) % 256 or 255, took)
        elseif k == 'z' then ticks('Erase what?', ERASES, r.kind == 'z' and tonumber(r.name) or 32767, took)
        elseif k == 't' then choices('Which command?', named(set_of(PET[E.draft.job])), r.name, took)
        elseif k == 'i' or k == 'x' then
            local t = {}; for _, n in ipairs(E.things[k .. E.draft.slot] or {}) do t[#t + 1] = { n, nice(n) } end
            if #t == 0 then say(k == 'i' and 'Your squad has no unlocked items to use.' or 'Nothing to shoot with. Call them first, with a ranged weapon on.') end
            choices(k == 'i' and 'Which item?' or 'Which ammunition?', t, r.name, took)
        else took(nil) end
    end)
end
local function flag(r, f, on)                    -- (the server wants them in this order)
    local t = ''
    for c in ('woetx'):gmatch('.') do if c == f and on or c ~= f and r.flags:find(c, 1, true) then t = t .. c end end
    r.flags = t
end
local function rule_page(r)
    push('Rule', function ()
        local d, at = E.draft, 0
        for i, x in ipairs(d.rules) do if x == r then at = i end end
        local e, out = G.read(E.write(r)), {}
        local t = top(); if t then t.title = ('Rule %d of %d'):format(at, #d.rules); t.about = e end
        out[1] = { t = 'Do', v = e.act, go = function () pick_action(r, function () end) end }
        out[2] = { t = 'To', v = TARGETS[r.target] or nice(r.target), go = function ()
            local list, fallen = {}, false; for _, n in ipairs(cat().t) do list[#list + 1] = { n, TARGETS[n] or nice(n) }; fallen = fallen or n == 'PARTY_FALLEN' end
            if not fallen then list[#list + 1] = { 'PARTY_FALLEN', TARGETS.PARTY_FALLEN } end
            choices('To whom?', list, r.target, function (n) r.target = n; if not IS_ROLE[n] then r.roles = {} else for i = #r.roles, 1, -1 do if r.roles[i][1] == n then table.remove(r.roles, i) end end end pop() end)
        end }
        if IS_ROLE[r.target] then for _, x in ipairs(ROLES) do if x[1] ~= r.target then
            local i, now; for j, y in ipairs(r.roles) do if y[1] == x[1] then i, now = j, y[2] end end
            out[#out + 1] = { t = '     ' .. x[2], v = now == '.' and 'as well' or now == '-' and 'never' or 'either way', grey = not now, side = function (s)
                local n = cycle({ { '' }, { '.' }, { '-' } }, now or '', s); if i then table.remove(r.roles, i) end if n ~= '' then r.roles[#r.roles + 1] = { x[1], n } end end }
        end end end
        for i, c in ipairs(r.conds) do out[#out + 1] = { t = i == 1 and 'When' or c.either and '     or' or '     and', v = (G.when(c.id .. (c.of ~= '' and '.' .. c.of or ''), c.arg)), go = function () condition_page(r, i) end } end
        if #r.conds < 4 then out[#out + 1] = { t = 'Add a condition', go = function () pick_condition({}, function (n)
            if #r.conds == 1 and r.conds[1].id == 'ALWAYS' then r.conds[1] = n else r.conds[#r.conds + 1] = n end end) end } end
        out[#out + 1] = number('Wait between uses', r.retry or 0, 0, 600, 5, function (n) r.retry = n > 0 and tostring(n) or nil end, function (n) return n and n > 0 and n .. ' s' or 'no wait' end)
        out[#out + 1] = number('From level', r.level or 1, 1, 75, 1, function (n) r.level = n > 1 and tostring(n) or nil end, function (n) return n and n > 1 and tostring(n) or 'any' end)
        local o, w = r.flags:find('o') ~= nil, r.flags:find('w') ~= nil
        out[#out + 1] = { t = 'Out of combat too', v = o and 'yes' or 'no', side = function () flag(r, 'o', not o) end }
        out[#out + 1] = { t = 'Get up from resting for it', v = w and 'yes' or 'no', side = function () flag(r, 'w', not w) end }
        out[#out + 1] = { t = 'Switched', v = r.on and 'on' or 'off', side = function () r.on = not r.on end }
        out[#out + 1] = { t = 'Place in the list', v = ('%d of %d'):format(at, #d.rules), side = function (s) local to = at + s; if to >= 1 and to <= #d.rules then table.remove(d.rules, at); table.insert(d.rules, to, r) end end }
        if #d.rules < E.MOST then out[#out + 1] = { t = 'Copy this rule', go = function () local c = E.parse(E.write(r)); c.id = nil; table.insert(d.rules, at + 1, c); pop(); say('Copied, right below it.') end } end
        out[#out + 1] = { t = S.is_sure('drop rule') and 'Remove it? Again: yes' or 'Remove this rule', hot = S.is_sure('drop rule'), go = function () if S.sure('drop rule') then table.remove(d.rules, at); pop() end end }
        out[#out + 1] = { t = 'Done', go = function () pop() end }
        return out
    end)
end

-- the set ------------------------------------------------------------------
local function set_page()
    E.stack = {}
    push('Set', function ()
        local d, out = E.draft, {}
        if not d then return { { t = 'Nothing to edit.', grey = true } } end
        local s = E.saving
        top().title = d.num > 0 and 'Editing' or 'New set'
        out[1] = { t = s and 'Saving...' or E.dirty() and (d.num > 0 and 'Save' or 'Save as a new set') or 'Saved', v = s and ('%d of %d'):format(s.count, #s.lines) or E.dirty() and 'not saved yet' or nil, grey = not E.dirty(), hot = E.dirty(), go = E.save }
        out[2] = { t = 'Name', v = d.name, go = function () ask_text(d.name, E.NAME + 1, function (x) x = x:gsub('[^%w %-]', ''):gsub('^%s+', ''):sub(1, E.NAME):gsub('%s+$', ''); if x ~= '' then d.name = x end end) end }
        for i, r in ipairs(d.rules) do
            local e = G.read(r.odd and '?' or E.write(r))
            out[#out + 1] = { n = i, t = e.act .. (e.who and ' on ' .. e.who or ''), sub = e.when, v = not r.on and 'off' or nil, grey = not r.on, go = function () rule_page(r) end }
        end
        if #d.rules < E.MOST then out[#out + 1] = { t = 'Add a rule', go = function ()
            local r = { on = true, target = 'SELF', roles = {}, conds = { { id = 'ALWAYS', of = '', either = false, arg = '' } }, kind = nil, flags = '' }
            pick_action(r, function () E.start(r); d.rules[#d.rules + 1] = r; top().row = 2 + #d.rules; rule_page(r) end)
        end } end
        out[#out + 1] = { t = 'Copy a share code', v = 'to paste in Discord', go = E.share }
        if d.num > 0 then out[#out + 1] = { t = S.is_sure('drop set') and 'Delete it for good? Again: yes' or 'Delete this set', hot = S.is_sure('drop set'), go = function () if not E.saving and S.sure('drop set') then E.delete() end end } end
        out[#out + 1] = { t = not E.dirty() and 'Close' or S.is_sure('drop draft') and 'Throw your changes away? Again: yes' or 'Close without saving', hot = S.is_sure('drop draft'), go = function () if E.saving then return end if not E.dirty() or S.sure('drop draft') then E.leave(true) end end }
        return out
    end)
end
function E.leave(drop) if drop then E.draft = nil end E.stack = {}; if S.open then S.open.pick = nil end end
local function free_name(name, job)              -- a name no set of this job has
    local had = {}
    for _, s in ipairs(G.sets[job] or {}) do had[s.name:lower()] = true end
    name = name:gsub('[^%w %-]', ''):sub(1, E.NAME):gsub('%s+$', '')
    if name == '' then name = job .. ' set' end
    local out, n = name, 2
    while had[out:lower()] do out = name:sub(1, E.NAME - #tostring(n) - 1):gsub('%s+$', '') .. ' ' .. n; n = n + 1 end
    return out
end
local function begin(d)
    if E.saving then say('Still saving. One moment.'); return false end
    if E.dirty() and not S.sure('other draft') then say('"' .. E.draft.name .. '" isn\'t saved. Press again to drop those changes.'); return false end
    E.draft = d; set_page(); S.open.pick = { edit = true }
    return true
end
function E.new(m) begin({ num = 0, job = m.job, slot = m.slot, name = free_name(m.job .. ' My set', m.job), rules = {}, was = '' }) end
-- a set of the server's: your own is changed, any other becomes a copy of yours
function E.edit(m, s)
    local r = G.rules[s.num]
    if not r or not r.text then say('Still reading this set. One moment.'); return end
    local d = { num = s.own and s.num or 0, rev = s.own and r.rev or nil, job = s.job, slot = m.slot, rules = {} }
    local held = 0
    for i, t in ipairs(r.text) do
        local x = E.parse(t)
        if t:find('^%?held') then held = held + 1 else d.rules[#d.rules + 1] = x end
        if x.odd and not t:find('^%?held') then say('Rule ' .. i .. ' is one this page can\'t read, so the set can\'t be changed here.'); return end
    end
    d.name = s.own and s.name or free_name(s.name, s.job)
    d.was = s.own and text_of(d) or ''
    if not begin(d) then return end
    if held > 0 then say(s.own and 'The rules this server never uses aren\'t shown here. They stay in the set.' or ('Your own copy, without the %s this server never uses.'):format(held == 1 and 'rule' or held .. ' rules'))
    elseif not s.own then say('This makes your own copy. The first one stays as it is.') end
end
function E.resume() if E.draft then if #E.stack == 0 then set_page() end S.open.pick = { edit = true } end end

-- share codes: read and written by the Gambits add-on's own file, so they fit everybody else's
local WORDS = { f = 'family', j = 'ja', s = 'spell', r = 'ranged', n = 'nuke', b = 'burst', c = 'burstcap', g = 'gaweak', p = 'pact', e = 'enweak', i = 'item', t = 'pet', w = 'ws', h = 'curefit', a = 'cleanse', k = 'sata', x = 'shot', z = 'erase' }
local CODES = {}; for k, v in pairs(WORDS) do CODES[v] = k end
local SUBJECT = { S = 'SELF', E = 'ENEMY', T = 'ENEMY_TARGET', P = 'PET' }
local LETTER = {}; for k, v in pairs(SUBJECT) do LETTER[v] = k end
local function codes()
    if E.coder == nil then
        E.coder = false
        local ok, c = pcall(function () return assert(loadfile(E.coder_path or ((addon and addon.path or ''):gsub('[\\/]+$', '') .. '\\..\\Gambits\\share_code.lua')))() end)
        if ok and type(c) == 'table' and c.encode and c.decode then E.coder = c else vana.log('mistglass: share codes: ' .. tostring(c)) end
    end
    return E.coder or nil
end
local function key(k, i) return i == 1 and k or k .. i end
function E.to_row(r)
    local x = { on = r.on, target = r.target, kind = WORDS[r.kind], name = r.name, retry = r.retry, level = r.level, id = r.id, gs = r.gs and r.gs:gsub('_', ' ') or nil, gss = r.gss and r.gss:gsub('_', ' ') or nil,
        wake = r.flags:find('w') and true or nil, ooc = r.flags:find('o') and true or nil, early = r.flags:find('e') and true or nil }
    for _, y in ipairs(r.roles) do local k = y[2] == '.' and 'rolesIn' or 'rolesOut'; x[k] = (x[k] and x[k] .. '.' or '') .. y[1] end
    for i, c in ipairs(r.conds) do x[key('cond', i)], x[key('arg', i)], x['of' .. i] = c.id, c.arg ~= '' and c.arg or nil, SUBJECT[c.of]; if c.either then x['or' .. i] = true end end
    return x
end
function E.from_row(x)
    local r = { on = x.on ~= false, target = x.target, roles = {}, conds = {}, kind = CODES[x.kind], name = x.name and tostring(x.name) or nil, retry = x.retry and tostring(x.retry) or nil, level = x.level and tostring(x.level) or nil,
        flags = (x.wake and 'w' or '') .. (x.ooc and 'o' or '') .. (x.early and 'e' or ''), gs = x.gs and x.gs:gsub(' ', '_') or nil, gss = x.gss and x.gss:gsub(' ', '_') or nil }
    for n in (x.rolesIn or ''):gmatch('[%u_]+') do r.roles[#r.roles + 1] = { n, '.' } end
    for n in (x.rolesOut or ''):gmatch('[%u_]+') do r.roles[#r.roles + 1] = { n, '-' } end
    for i = 1, 8 do local id = x[key('cond', i)]; if id then r.conds[i] = { id = id, of = LETTER[x['of' .. i] or ''] or '', either = x['or' .. i] == true, arg = tostring(x[key('arg', i)] or '') } end end
    if not r.kind or not r.target or #r.conds == 0 or x.scope or x.tacticsIn or x.tacticsNot or x.turn or x.free2hr then return nil end
    return E.parse(E.write(r))
end
function E.share()
    local d, c = E.draft, codes()
    if not c then say('Share codes need the Gambits add-on\'s folder, and it isn\'t there.'); return end
    local rows = {}
    for i, r in ipairs(d.rules) do
        if r.scope or r.tactics or r.flags:find('[tx]') then say('Rule ' .. i .. ' is for alliances and can\'t go in a code.'); return end
        rows[i] = E.to_row(r)
    end
    local ok, code, why = pcall(c.encode, { job = d.job, name = d.name, rules = rows })
    if not ok or not code then say('No code: ' .. tostring(ok and why or code)); return end
    say(vana.system.set_clipboard(code) and ('Copied. Paste it anywhere (%d characters).'):format(#code) or 'The clipboard couldn\'t be used.')
end
function E.import(m)
    local c = codes()
    if not c then say('Share codes need the Gambits add-on\'s folder, and it isn\'t there.'); return end
    local text = tostring(vana.system.clipboard() or ''):gsub('[%s`]', '')
    if #text > 6000 or not text:find('^GS%w') then say('Copy a share code first (it starts with GS), then choose this again.'); return end
    local ok, s, why = pcall(c.decode, text)
    if not ok or not s then say('That code can\'t be used: ' .. tostring(ok and why or 'it is damaged')); return end
    if s.job ~= m.job then say(('That code is for %s. Pick a mate who is a %s first.'):format(s.job, s.job)); return end
    local d = { num = 0, job = s.job, slot = m.slot, name = free_name(s.name or '', s.job), rules = {}, was = '' }
    for i, x in ipairs(s.rules) do d.rules[i] = E.from_row(x); if not d.rules[i] then say('Rule ' .. i .. ' of that code can\'t be used here.'); return end end
    if begin(d) then say('Read from the code. Look it over, then save it.') end
end

-- ------------------------------------------------------------------ saving: in numbered parts, and read back afterwards
function E.save()
    local d = E.draft
    if E.saving or not d or not E.dirty() then return end
    if #d.rules == 0 then say('Add at least one rule first.'); return end
    local t = { ('%d,%s,%s,%d,%s'):format(d.num, d.rev or '-', d.job, #d.rules, (d.name:gsub(' ', '_'))) }
    for i, r in ipairs(d.rules) do t[i + 1] = E.write(r) end
    local text, token = table.concat(t, ';'), G.next()
    local size = 120 - #('!gsq x %s 64 64 '):format(token)
    local total = math.ceil(#text / size)
    if total > 64 or #text > 6144 then say('This set is too long to save. Take out a few rules.'); return end
    local s = { token = token, lines = {}, got = {}, count = 0, tries = 0, at = os.clock(), text = text_of(d) }
    for i = 1, total do s.lines[i] = ('!gsq x %s %d %d %s'):format(token, i, total, text:sub((i - 1) * size + 1, i * size)); S.ask(s.lines[i], true) end
    E.saving = s
end
function E.delete()
    local d = E.draft
    E.saving = { token = G.next(), lines = {}, got = {}, count = 0, tries = 0, at = os.clock(), delete = true }
    E.saving.lines[1] = ('!gsq del %s %d %s'):format(E.saving.token, d.num, d.rev or '-')
    S.ask(E.saving.lines[1], true)
end
local WHY = { stale = 'This set was changed somewhere else since you opened it. Close it and open it again.', readonly = 'The server keeps this set as it is. Make a copy instead.', owner = 'This set belongs to another of your characters.', full = 'The server has no room for another set.' }
function E.line(f)                               -- true: an answer to a save of ours
    local s, d = E.saving, E.draft
    if not s or f[1] ~= s.token then return f[2] == 'now' or f[2] == 'ack' end
    s.at = os.clock()
    if f[2] == 'ack' then local i = tonumber(f[3]) or 0; if not s.got[i] then s.got[i] = true; s.count = s.count + 1 end
    elseif f[2] == 'err' then E.saving = nil; say('Not saved. ' .. (WHY[f[3]] or tostring(f[4] or 'The server refused it.')))
    elseif f[2] == 'ok' then
        E.saving = nil
        G.changed(d.job)
        if s.delete then G.rules[d.num] = nil; say('"' .. d.name .. '" is deleted. Anyone who used it is back on the built-in rules.'); E.leave(true); return true end
        d.num, d.rev, d.was = tonumber(f[3]) or d.num, f[4], s.text
        G.rules[d.num] = nil
        E.check = { num = d.num, text = s.text }
        G.ask('get', d.num .. ' h', d.num, true)
        say('Saved.')
        if not E.dirty() and S.open and S.open.pick and S.open.pick.edit and #E.stack == 1 then
            S.open.pick = { set = { num = d.num, rev = d.rev, job = d.job, name = d.name, count = #d.rules, own = true }, scroll = 0 }
            E.draft, E.stack = nil, {}
        end
    end
    return true
end
function E.read_back(num, name, text)            -- what the server really has now
    local c = E.check
    if not c or c.num ~= num then return end
    E.check = nil
    local t = { name }
    for _, x in ipairs(text) do if not x:find('^%?held') then local r = E.parse(x); t[#t + 1] = r.odd and '?' or E.write(r) end end
    if table.concat(t, ';') == c.text then say('Saved, and checked: the server has every rule.') else say('Saved, but the server has it a little differently. Look it over.'); vana.log('mistglass: saved set differs: ' .. c.text .. ' / ' .. table.concat(t, ';')) end
end
function E.tick(now)
    local s = E.saving
    if s and now - s.at > 9 then
        for _, q in ipairs(S.queue) do if q.line:find(s.token, 1, true) then s.at = now; return end end       -- (still on their way)
        s.tries, s.at = s.tries + 1, now
        if s.tries > 3 then E.saving = nil; G.changed(E.draft and E.draft.job); say('The server didn\'t answer. Your changes are still here: try Save again.'); return end
        for i, l in ipairs(s.lines) do if not s.got[i] then S.ask(l, true) end end
    end
    local d = E.draft
    if d and S.open and S.open.pick and S.open.pick.edit then
        local c, m = E.cats[d.slot], mate()
        if not c or now - c.at > 300 or m and c.job ~= m.job then G.ask('catm', d.slot .. ' jmfsohgw', d.slot) end
        if m and m.out and c and now - (d.asked or -99) > 60 then d.asked = now; G.ask('wsl', tostring(d.slot), d.slot); G.ask('itl', nil, d.slot); G.ask('aml', tostring(d.slot), d.slot) end
    end
end

-- ------------------------------------------------------------------ keys and drawing
function E.press(what)
    local p = top()
    if not p or E.type or E.typed and os.clock() - E.typed < 0.2 then return end
    if not cat() then if what == 'back' or what == 'left' then E.leave() end return end
    local rows = p.rows()
    p.row = math.max(1, math.min(p.row, #rows))
    local r = rows[p.row]
    if what == 'up' then p.row = (p.row - 2) % #rows + 1 elseif what == 'down' then p.row = p.row % #rows + 1
    elseif (what == 'left' or what == 'right') and r.side then if not E.saving then r.side(what == 'left' and -1 or 1) end
    elseif p.long and #rows > E.SHOWN and (what == 'right' or what == 'left' and p.row > 1) then p.row = math.max(1, math.min(#rows, p.row + (what == 'right' and 10 or -10)))      -- (a long list: ten at a time)
    elseif what == 'back' or what == 'left' then if #E.stack > 1 then pop() else E.leave(not E.dirty() and not E.saving) end
    elseif what == 'select' and not E.saving then if r.go then r.go() elseif r.side then r.side(1) end end
end
function E.wheel(step) local p = top(); if p and cat() and not E.type then p.row = math.max(1, math.min(#p.rows(), p.row + step)) end end
local INPUT = 1 + 2 + 4 + 8 + 16 + 32 + 128 + 256
local function box(x, y, w, h)
    local t, done = E.type, nil
    imgui.SetNextWindowPos({ x, y }, 1); imgui.SetNextWindowSize({ w, h }, 1)
    imgui.PushStyleVar(ImGuiStyleVar_WindowPadding, { 0, 0 })
    imgui.PushStyleColor(7, { 0.02, 0.12, 0.22, 0.98 }); imgui.PushStyleColor(0, { 0.95, 0.98, 1, 1 })
    if imgui.Begin('Mistglass squad line', { true }, INPUT) then
        if t.focus then t.focus = nil; imgui.SetKeyboardFocusHere() end
        imgui.PushItemWidth(w)
        done = imgui.InputText('##mistsquad', t.box, t.most, 32)
        imgui.PopItemWidth()
        if t.live and not imgui.IsItemActive() and not done then done = true end
        if imgui.IsItemActive() then t.live = true end
    end
    imgui.End(); imgui.PopStyleColor(2); imgui.PopStyleVar(1)
    if done then E.type, E.typed = nil, os.clock(); t.good(tostring(t.box[1] or ''):gsub('[%z\1-\31]', '')) end
end
function E.draw(g)
    local dl, k, x, w = g.dl, g.k, g.x, g.w
    local p, d = top(), E.draft
    if not p or not d then return end
    if not cat() then L.text(dl, 'Asking what they can use...', x + w / 2, g.y + 110 * k, 26 * k, L.SOFT, 0.5); return end
    local rows = p.rows()
    p.row = math.max(1, math.min(p.row, #rows))
    p.top = math.max(p.row - E.SHOWN + 1, math.min(p.top, p.row)); p.top = math.max(1, math.min(p.top, math.max(1, #rows - E.SHOWN + 1)))
    g.fit(dl, p.title, x, g.y, 26 * k, w - 260 * k, L.GOLD, 0, true)
    g.fit(dl, #E.stack == 1 and #d.rules .. ' of ' .. E.MOST .. ' rules' or d.name, x + w, g.y + 4 * k, 20 * k, 250 * k, GREY, 1)
    local y, rh = g.y + 40 * k, 44 * k
    for i = p.top, math.min(#rows, p.top + E.SHOWN - 1) do
        local r, ry = rows[i], y + (i - p.top) * rh
        L.image(dl, 'glass/row_dark', x, ry, w, rh - 4 * k, 0.55)
        if i == p.row then L.image(dl, 'glass/row_pick', x, ry, w, rh - 4 * k, g.pulse) end
        local col = r.hot and L.YELLOW or r.grey and GREY or L.WHITE
        local tx = x + (r.n and 44 or 14) * k
        if r.n then L.text(dl, tostring(r.n), x + 32 * k, ry + 10 * k, 19 * k, GREY, 1) end
        if r.sub then
            g.fit(dl, r.t, tx, ry + 1 * k, 21 * k, w - (r.v and 110 or 56) * k, col); g.fit(dl, r.sub, tx, ry + 21 * k, 17 * k, w - 56 * k, GREY)
            if r.v then L.text(dl, r.v, x + w - 12 * k, ry + 3 * k, 18 * k, GREY, 1) end
        else
            local tw = math.min(L.width(r.t, 22 * k), r.v and w * 0.5 or w - 28 * k)
            g.fit(dl, r.t, tx, ry + 8 * k, 22 * k, r.v and w * 0.5 or w - 28 * k, col)
            if r.v then g.fit(dl, r.v, x + w - (r.side and 44 or 12) * k, ry + 9 * k, 21 * k, w - tw - (r.side and 110 or 46) * k, i == p.row and L.WHITE or L.SOFT, 1) end
            if r.side then
                L.text(dl, '>', x + w - 20 * k, ry + 8 * k, 22 * k, L.SOFT, 0.5, true)
                L.text(dl, '<', x + w - 34 * k, ry + 8 * k, 22 * k, L.SOFT, 0.5, true)
                g.hit(x + w - 27 * k, ry, 27 * k, rh - 4 * k, function () p.row = i; if not E.saving then r.side(1) end end)
                g.hit(x + w - 50 * k, ry, 23 * k, rh - 4 * k, function () p.row = i; if not E.saving then r.side(-1) end end)
            end
        end
        g.hit(x, ry, w, rh - 4 * k, function () p.row = i; if not E.saving and r.go then r.go() end end)
        if E.type and i == p.row then E.box_at = { x + w * 0.42, ry + 4 * k, w * 0.56, rh - 12 * k } end
    end
    if p.top > 1 then L.image(dl, 'glass/scroll_up', x + w / 2 - 12 * k, y - 15 * k, 24 * k, 14 * k) end
    if p.top + E.SHOWN - 1 < #rows then L.image(dl, 'glass/scroll_down', x + w / 2 - 12 * k, y + E.SHOWN * rh - 2 * k, 24 * k, 14 * k) end
    local by = y + E.SHOWN * rh + 16 * k
    if p.about then g.fit(dl, p.about.act .. (p.about.who and ' on ' .. p.about.who or '') .. ': ' .. p.about.when:gsub('^%u', string.lower), x, by, 20 * k, w, L.YELLOW)
    elseif #E.stack == 1 and #d.rules > 0 then
        local read = {}; for i, r in ipairs(d.rules) do read[i] = G.read(r.odd and '?' or E.write(r)) end
        g.fit(dl, G.warnings(d.job, read)[1] or 'From the top down: the first rule that fits is used.', x, by, 19 * k, w, G.warnings(d.job, read)[1] and L.YELLOW or GREY)
    end
    if E.type and E.box_at then box(unpack(E.box_at)) end
end
return E
