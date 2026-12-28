-- What each status effect does, in a few words. What isn't here comes from the game's own help text for the spell or ability
-- of the same name. (Those are written for who casts it, so what an enemy does to you is worded here.)
local E = {}
local function set(text, ...) for _, id in ipairs({ ... }) do E[id] = text end end
set('You have been knocked out.', 0); set('Your HP, MP and attributes are lower for a while after being raised.', 1)
set("You can't act. Taking damage wakes you up.", 2, 19, 193); set('You lose HP over time.', 3, 540)
set('Now and then you fail to act.', 4, 566); set('Your accuracy is much lower.', 5, 156); set("You can't cast spells.", 6, 29)
set("You can't move or act.", 7, 10, 28); set("You don't recover HP or MP while resting.", 8)
set('Your maximum HP and MP are lower.', 9, 20, 30); set("You can't move from where you stand, but you can act.", 11)
set('You move slower and evade less.', 12, 567); set('You attack slower, and spells and abilities take longer to come back.', 13, 565)
set('You are under the control of an enemy.', 14, 17); set('You are knocked out when the time runs out. Holy Water or Cursna can remove it.', 15)
set("You can't use abilities or weapon skills.", 16); set('You are slowly turning to stone.', 18)
set('Your spells take longer to cast and are less accurate.', 21); set('Now and then you are too scared to act.', 22)
set('You lose MP and TP over time.', 31); set('You attack faster, and spells and abilities come back sooner.', 33, 580)
set('Shadow images take hits for you. Each hit removes one.', 36, 66, 444, 445, 446); set('Absorbs damage until it is used up.', 37)
set('Your spells are interrupted less often.', 39); set('Raises your defense.', 40); set('You take less damage from magic.', 41)
set('You recover HP over time.', 42, 233, 539); set('You recover MP over time.', 43, 234, 541)
set('You look like something else.', 127, 585)
for id, stat in pairs({ [128] = 'INT', [129] = 'AGI', [130] = 'VIT', [131] = 'DEX', [132] = 'MND', [133] = 'STR' }) do set('You lose HP over time, and your ' .. stat .. ' is lower.', id) end
set('You lose HP over time, and your defense is lower.', 134); set('You lose HP over time, and your attack is lower.', 135)
set('Your level is limited here.', 143); set('Your level is matched to a party member.', 269)
set('Protects you from physical attacks.', 150); set('Protects you from ranged attacks.', 151); set('Protects you from magic.', 152)
set('Enemies that hit you take damage.', 153, 573, 605, 606, 607); set("You can't take another medicine of this kind yet.", 155)
set("You can't use your support job.", 157); set('You are drawn to attack whoever did this.', 158); set('You move faster.', 161, 176)
set('An item gives you its effect.', 162); set('You gain less TP.', 168); set('You gain TP over time.', 170); set('Some of your equipment is locked.', 177, 259)
set('Your attributes are held down.', 261, 263); set('Thunder weather: helps lightning magic.', 182, 593)
set('You take damage over time.', 186); set('Your HP is being stored as MP. Use Sublimation again to get it.', 187); set('Full: use Sublimation to get the stored MP.', 188)
set('You gain more TP with each hit.', 227); set('You take damage over time from this song.', 192); set('You attack slower.', 194); set('You recover HP over time.', 195)
set('You recover MP over time.', 196); set('Raises your defense.', 197); set('Raises your attack.', 198); set('Raises your accuracy.', 199)
set('Raises your ranged accuracy.', 200); set('Raises your evasion.', 201); set('Raises your resistance to sleep.', 202); set('Raises your resistance to poison.', 203)
set('Raises your resistance to paralysis.', 204); set('Raises your resistance to blindness.', 205); set('Raises your resistance to silence.', 206)
set('Raises your resistance to petrification.', 207); set('Raises your resistance to curses.', 209); set('Raises your resistance to stun.', 210); set('You attack faster.', 214)
set('Raises one of your attributes.', 215); set('Raises your resistance to an element.', 216); set('Lowers your resistance to an element.', 217)
set('You get up again after being knocked out.', 218); set('You move faster.', 219); set('You lose less enmity when you are hit.', 220); set('You build up less enmity.', 221)
set('Lowers damage when a hit would be a big one.', 222)
for id, craft in pairs({ [235] = 'Fishing', [236] = 'Woodworking', [237] = 'Smithing', [238] = 'Goldsmithing', [239] = 'Clothcraft', [240] = 'Leathercraft', [241] = 'Bonecraft', [242] = 'Alchemy', [243] = 'Cooking' }) do set('Raises your ' .. craft .. ' skill.', id) end
set('You earn extra experience points.', 249); set('The food you ate gives you its bonuses.', 251); set('You are riding.', 252)
set('Bonuses from your nation out in the field, like crystals from enemies.', 253); set('Bonuses in the lands of Aht Urhgan.', 256); set('Bonuses in the past.', 268)
set('You are in a battle with its own rules. It ends when you leave.', 254, 276); set('You are taking part in Besieged.', 257)
set('The bonus your weapon gives after its special weapon skill.', 270, 271, 272, 273, 489); set('Physical and magical damage against you is much lower.', 283)
set('Enemies go for you more.', 289); set('Enemies go for you less.', 291); set('Critical hits land on you more often.', 298)
set("Your automaton is overloaded and can't fight well.", 299); set('You can use Double-Up on your last roll.', 308); set('Your roll went over 11, so it works against you.', 309)
set('Whoever hits you drains your HP.', 378); set('Whoever hits you drains your MP.', 379); set('Whoever fights you attacks faster.', 380)
set('Used by flourishes. Steps give you more.', 381, 382, 383, 384, 385, 588)
set('Your evasion is lower.', 386, 387, 388, 389, 390); set('Your defense is lower.', 391, 392, 393, 394, 395); set('Your magic defense is lower.', 396, 397, 398, 399, 400)
set('Critical hits land on you more often.', 448, 449, 450, 451, 452); set("The avatar's favor helps party members nearby.", 422, 423, 424, 425, 426, 427, 428, 429, 430, 577, 625)
set('Your next attacks hit more than once.', 432, 447); set('Absorbs most of one very hard hit.', 471); set('Your attacks drain HP.', 487); set('Your attacks drain MP.', 488)
set('Your spells cast faster.', 574); set('Your weapon skills act as if you had more TP.', 587); set('An aura helps party members nearby.', 612); set('You block with your shield more often.', 622)

local STAT = { ['Max HP'] = 'maximum HP', ['Max MP'] = 'maximum MP', ['Max TP'] = 'maximum TP', ['Accuracy'] = 'accuracy', ['Attack'] = 'attack', ['Evasion'] = 'evasion', ['Defense'] = 'defense', ['Magic Atk.'] = 'magic attack',
    ['Magic Def.'] = 'magic defense', ['Magic Acc.'] = 'magic accuracy', ['Magic Evasion'] = 'magic evasion' }
local texts                                        -- a spell's or ability's name -> the game's words for it
local function game(name)
    if not texts then
        texts = {}
        for _, t in ipairs({ 'spells', 'abilities' }) do                  -- (an ability of the same name counts more)
            for _, r in pairs(vana.gamedata[t] or {}) do
                local d = type(r.name) == 'string' and type(r.description) == 'string' and r.description:gsub('%s+', ' '):gsub('^ ', ''):gsub(' $', '')
                if d and #d > 3 then texts[r.name:lower()] = d end
            end
        end
    end
    return texts[name:lower()]
end
local M = {}
function M.name(id)
    local e = vana.gamedata.status_effects and vana.gamedata.status_effects[id]
    local n = e and e.name or 'Status ' .. id
    return n:sub(1, 1):upper() .. n:sub(2)
end
function M.says(id)                                -- nil: nothing is known about it
    if E[id] then return E[id] end
    local n = M.name(id)
    local s, way = n:match('^(.+) (%u%l+)$')
    if way == 'Boost' or way == 'Down' then
        local stat = STAT[s] or s:match('^%u%u%u$')
        if stat then return 'Your ' .. stat .. ' is ' .. (way == 'Boost' and 'higher.' or 'lower.') end
    end
    if n:find('^Negate ') then local w = n:sub(8):lower(); return 'Protects you from ' .. (({ petrify = 'petrification', virus = 'disease' })[w] or w) .. '.' end
    return game(n)
end
return M
