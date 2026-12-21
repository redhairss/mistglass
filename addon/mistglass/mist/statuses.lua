-- Status effect id -> { icon, mark }. mark: 'up', 'down', or a short text. Effects not listed show the plain glass tile.
local S = {}
local function set(icon, mark, ...) for _, id in ipairs({ ... }) do S[id] = { icon, mark } end end
local function run(from, icons, mark) for i, icon in ipairs(icons) do S[from + i - 1] = { icon, mark } end end
run(0, { 'ko', 'weakness', 'sleep', 'poison', 'paralysis', 'blindness', 'silence', 'petrification', 'disease', 'curse', 'stun',
    'bind', 'slow', 'slow', 'charm', 'doom', 'amnesia', 'charm', 'petrification', 'sleep', 'curse', 'addle', 'terror', 'dark' })
set('terror', nil, 28); set('silence', nil, 29); set('bane', nil, 30); set('plague', nil, 31)
run(32, { 'flee', 'haste', 'blaze_spikes', 'ice_spikes', 'blink', 'stoneskin', 'shock_spikes', 'aquaveil', 'protect', 'shell',
    'regen', 'refresh', 'mighty_strikes', 'boost', 'hundred_fists', 'manafont', 'chainspell', 'perfect_dodge', 'invincible',
    'blood_weapon', 'soul_voice', 'sharpshot', 'meikyo_shisui', 'astral_flow', 'berserk', 'defender', 'aggressor', 'focus', 'dodge',
    'counterstance', 'sentinel', 'souleater', 'last_resort', 'sneak_attack', 'copy_image', 'third_eye', 'warcry', 'invisible',
    'deodorize', 'sneak', 'sharpshot', 'barrage', 'holy_circle', 'arcane_circle', 'hide', 'camouflage', 'divine_seal',
    'elemental_seal' })
local base = { 'str', 'dex', 'vit', 'agi', 'int', 'mnd', 'chr' }
run(80, base, 'up'); set('trick_attack', nil, 87)
local more = { 'max_hp', 'max_mp', 'accuracy', 'attack', 'evasion', 'defense' }
run(88, more, 'up')
local el = { 'fire', 'ice', 'wind', 'earth', 'thunder', 'water' }
run(94, el, 'En'); run(277, el, 'En2'); run(100, el, 'Bar'); run(178, el, 'St')
run(106, { 'sleep', 'poison', 'paralysis', 'blindness', 'silence', 'petrification', 'disease' }, 'Bar')
run(113, { 'reraise', 'cover', 'sharpshot', 'phalanx', 'holy_circle', 'holy_circle' })
set('impetus', nil, 126); set('costume', nil, 127)
run(128, el, 'down'); set('light', 'Dia', 134); set('dark', 'Bio', 135)
run(136, base, 'down'); set('level_sync', nil, 143, 157, 269); run(144, more, 'down')
run(150, { 'protect', 'protect', 'shell', 'blaze_spikes', 'light' }); set('medicine', nil, 155); set('flash', nil, 156)
set('enmity', nil, 158); set('flee', nil, 161); set('enchantment', nil, 162); set('fire', nil, 163); set('level_sync', nil, 164, 165)
set('overload', nil, 166, 299); set('magic_defense', 'down', 167); set('tp', 'down', 168, 189); set('tp', 'up', 170, 227, 587)
set('dark', nil, 173, 288); set('accuracy', 'down', 174); set('magic_attack', 'down', 175); set('encumbrance', nil, 177, 261, 263, 259)
set('light', 'St', 184); set('dark', 'St', 185); set('helix', nil, 186); set('sublimation', nil, 187, 188)
set('magic_attack', 'up', 190); set('magic_defense', 'up', 191)
for id = 192, 223 do S[id] = { 'song' } end
set('sleep', nil, 193); set('ballad', nil, 196); set('minuet', nil, 198); set('madrigal', nil, 199); set('march', nil, 214)
set('regen', nil, 195, 233); set('refresh', nil, 234); set('defense', 'up', 197); set('sharpshot', 'up', 200); set('slow', nil, 194)
for id = 235, 244 do S[id] = { 'crafting' } end
set('dedication', nil, 249); set('food', nil, 251); set('mounted', nil, 252); set('signet', nil, 253, 268); set('sanction', nil, 256, 512)
set('battlefield', nil, 254, 257, 267, 276); set('invisible', nil, 258); set('haste', nil, 265, 580)
set('aftermath', '1', 270); set('aftermath', '2', 271); set('aftermath', '3', 272); set('aftermath', nil, 273, 489)
set('light', nil, 274, 275); set('enmity', 'up', 289); set('enmity', 'down', 291)
for id = 300, 307 do S[id] = { 'maneuver' } end
set('double_up', nil, 308); set('bust', nil, 309)
for id = 310, 339 do S[id] = { 'roll' } end
set('roll', nil, 600)
set('light_arts', nil, 358, 360, 362, 364, 366, 401, 412, 414, 416, 469); set('dark_arts', nil, 359, 361, 363, 365, 367, 402, 413, 415, 470)
set('hasso', nil, 353); set('seigan', nil, 354); set('samba', nil, 368, 369, 370, 375, 376, 410, 411, 442, 443, 468, 472, 507)
for id = 378, 400 do S[id] = { 'daze' } end
for id = 448, 452 do S[id] = { 'daze' } end
for id = 381, 385 do S[id] = { 'finishing_move', tostring(id - 380) } end
set('finishing_move', '6', 588)
set('reprisal', nil, 403); set('magic_defense', 'down', 404); set('retaliation', nil, 405); set('footwork', nil, 406)
set('afflatus_solace', nil, 417, 453); set('afflatus_misery', nil, 418); set('composure', nil, 419); set('enmity', nil, 420)
set('hide', nil, 421); set('saboteur', nil, 454); set('restraint', nil, 435); set('impetus', nil, 461)
for id = 422, 431 do S[id] = { 'favor' } end
set('favor', nil, 577, 625); set('copy_image', '2', 444); set('copy_image', '3', 445); set('copy_image', '4', 446)
set('mighty_strikes', nil, 432, 490); set('sharpshot', nil, 433, 467)
for id = 523, 530 do S[id] = { 'rune' } end
set('vallation', nil, 531, 535, 533, 537); set('geomancy', nil, 508, 513, 612, 584, 515, 516, 517, 518)
set('accuracy', 'up', 555); set('magic_defense', 'up', 556); set('protect', nil, 621, 623)
return S
