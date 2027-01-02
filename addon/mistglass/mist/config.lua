-- The settings: /mist, or Config > Mistglass in the game's own menu. A list of pages on the left, cards on the right, a search
-- over all of it, and a small bar while pieces are being moved. How cards and rows are drawn is in panel.lua.
local imgui, Y, chat = require('imgui'), require('mist.layout'), require('mist.chat')
local L, F, K, P = require('mist.lib'), require('mist.portrait'), require('mist.skins'), require('mist.panel')
local RD, VO = require('mist.radio'), require('mist.voice')
local C = { open = { false }, page = 'home', sub = {}, find = { '' }, kinds = 'all' }

-- options -------------------------------------------------------------------------------------------------------------------
local function switch(o, id, key, label, help, reclaim)
    return { kind = 'switch', id = id .. '.' .. key, label = label, help = help, reclaim = reclaim, get = function () return o[key] end, set = function (v) o[key] = v end }
end
local function slide(o, id, key, label, lo, hi, help)
    return { kind = 'slide', id = id .. '.' .. key, label = label, help = help, lo = lo, hi = hi, get = function () return o[key] end, set = function (v) o[key] = v end }
end
local function percent(o, id, key, label, lo, hi, help)
    return { kind = 'slide', id = id .. '.' .. key, label = label, help = help, lo = lo * 100, hi = hi * 100, get = function () return o[key] * 100 end,
        set = function (v) o[key] = v / 100 end, show = function (v) return ('%d%%'):format(v + 0.5) end }
end
local function seconds(i, never) i.show = function (v) v = math.floor(v + 0.5); return v == 0 and never or v .. ' s' end return i end
local function note(s, gold) return { kind = 'note', label = s, gold = gold } end
local function buttons(...) return { kind = 'buttons', of = { ... } } end
local function voices(o, from, to)                       -- the narrators, each says a line when picked
    local b = {}
    for i = from, to do local w = VO.WHO[i]; b[#b + 1] = { w[2], function () VO.data = o; VO.pick(w[1]) end, gold = o.who == w[1] } end
    return { kind = 'buttons', of = b }
end

-- each piece's own cards ------------------------------------------------------------------------------------------------------
local tab = {}
function tab.party(o)
    return { { 'What it shows', {
        slide(o, 'party', 'icons', 'Status icons per member', 0, 12), switch(o, 'party', 'tp', 'TP bars'), switch(o, 'party', 'gauges', 'HP and MP lines'),
        switch(o, 'party', 'gambit', 'Gold G on squad members'), switch(o, 'party', 'click', 'Use it with the mouse', 'Click someone to target them, right click for more: follow, check, assist, tell. Off: clicks go through to the game.') } },
        { 'Look', { percent(o, 'party', 'plain', 'Bar darkness', 0, 1), switch(o, 'party', 'frame', 'Metal frame around the party'),
        switch(o, 'party', 'grow_up', 'Small parties sit at the bottom', 'Off: they sit at the top of the space.') } } }
end
function tab.target(o)
    return { { 'What it shows', { switch(o, 'target', 'distance', 'Distance'), switch(o, 'target', 'percent', 'HP percent') } } }
end
function tab.status(o)
    return { { 'What it shows', { slide(o, 'status', 'per_row', 'Icons per row', 4, 32), switch(o, 'status', 'timers', 'Time left'), switch(o, 'status', 'tips', 'What they do', "Point at an icon with the mouse, here or in the party list, or pick one with the game's cursor."), switch(o, 'status', 'right', 'Line up on the right') } } }
end
local function pin_card(o, data)                  -- your own pins: put one down, and each one's name, colour and way out
    local PN = require('mist.pins')
    local P2 = C.pin and C.has_pin(C.pin) and C.pin or nil
    C.pin = P2
    local function tell(s) C.said = s and s:sub(1, 1):upper() .. s:sub(2) end
    local function keep()                          -- the note in the box: for a new pin, or the one picked
        local ok, why
        if C.pin then ok, why = PN.name(C.pin, C.name[1]); tell(ok and 'It is called ' .. ok .. '.' or why); if ok then C.pin = nil end
        else
            local me = PN.where and PN.where()
            if not me then ok, why = nil, 'You need to be in the world for that.' else ok, why = PN.add(me.zone, me.x, me.y, me.z, C.name[1]) end
            tell(ok and ('"%s" is where you stand.'):format(ok.name) or why)
        end
        if ok then C.name[1] = '' end
        C.typing = nil
    end
    local t = { switch(o, 'map', 'pins', 'On the minimap'), switch(data.marks, 'marks', 'pins', 'On our full map', 'There, My pins puts one on any spot. With a mouse, right click the map.'),
        C.namebox(keep, 'Click here to type a note (Good camp, Coffer)', PN.LONG),
        { kind = 'buttons', of = { { P2 and 'Rename it' or 'Put a pin where I stand', keep, id = 'pin.add', gold = true }, P2 and { 'Cancel', function () C.pin, C.name[1], C.typing = nil, '', nil end, id = 'pin.cancel' } or nil } } }
    if C.said then t[#t + 1] = note(C.said, true) end
    local all, zone = PN.sorted(PN.where and (PN.where() or {}).zone)
    for i = 1, math.min(#all, 30) do
        local p, id = all[i], 'pin.' .. i
        t[#t + 1] = note(zone(p) .. ':  ' .. p.name)
        t[#t + 1] = buttons({ 'Rename', function () C.pin, C.name[1], C.said, C.typing, C.typed_in = p, p.name, nil, 'new', 'name' end, id = id .. '.name' },
            { 'Colour: ' .. p.color, function () local at = 1; for n, c in ipairs(PN.COLORS) do if c[1] == p.color then at = n end end; PN.paint(p, PN.COLORS[at % #PN.COLORS + 1][1]) end, id = id .. '.color' },
            { 'Take it away', function () PN.drop(p); tell('"' .. p.name .. '" is gone.') end, id = id .. '.drop' })
    end
    if #all > 30 then t[#t + 1] = note(('And %d more: My pins, on the full map, has them all.'):format(#all - 30)) end
    t[#t + 1] = note('In chat: /mist pin and a note puts one where you stand, /mist pin off takes the nearest away.')
    return { 'My pins', t }
end
function C.has_pin(p) for _, q in ipairs(require('mist.pins').list()) do if q == p then return true end end end
function tab.map(o, data)
    return { { 'Which maps', {
        { kind = 'switch', id = 'map.ours', label = 'Our maps on the minimap', help = "Mistglass's own engraved maps. Off: the game's maps, map packs included.", get = function () return not o.real end, set = function (v) o.real = not v end },
        { kind = 'switch', id = 'map.big', label = 'Our full map', help = 'With zoom, the places of your quests, ways out and shops. Wide Scan and markers open the usual map. The Command menu has to be on.', get = function () return data.menu.atlas end, set = function (v) data.menu.atlas = v end },
        switch(data.marks, 'marks', 'real', "The game's own pictures on our full map", 'Your map packs too. An area can have several levels there.'),
        switch(data.menu, 'menu', 'map', "Glass frame around the game's big map") } },
        { 'What it shows', { switch(o, 'map', 'enemies', 'Enemies'), switch(o, 'map', 'allies', 'Party members'), switch(o, 'map', 'cone', 'The way you face'), switch(o, 'map', 'zone', 'Zone name'),
        switch(o, 'map', 'quests', 'Quest and mission places', 'For what you have open. Those farther away stand at the edge, in their direction.'), switch(o, 'map', 'way', 'The way Wayfarer leads you', 'With the Wayfarer add-on, 1.14.0 or newer.'), switch(o, 'map', 'exits', 'Ways out'), switch(o, 'map', 'travel', 'Home points and travel'), switch(o, 'map', 'shops', 'Shops and services'), switch(o, 'map', 'place', 'Your map square', 'Like (G-8), the same as <pos> gives.'), switch(o, 'map', 'clock', "Vana'diel's day and time"), switch(o, 'map', 'weather', 'Weather'), switch(o, 'map', 'pc_time', 'Your own time', "Your computer's clock.") } },
        pin_card(o, data),
        { 'Look', { slide(o, 'map', 'range', 'Yalms shown', 30, 400, 'Smaller is closer.'), switch(o, 'map', 'round', 'Round, in a metal ring', 'Off: the map fades out at its edges.') } } }
end
function tab.menu(o)
    return { { 'Windows drawn by Mistglass', { note("Any of these off: the game's own window opens instead."),
        switch(o, 'menu', 'lists', 'Magic, Abilities, Items and Trust'), switch(o, 'menu', 'again', 'Remember your place', 'After you use an item, spell or ability, the command menu opens on that row again. For half a minute, on the same target.'), switch(o, 'menu', 'equip', 'Equipment, with your character'), switch(o, 'menu', 'cards', 'What your gear does', 'A card with the stats of the piece you point at or move to, on the equipment screen and in your gear sets.'), switch(o, 'menu', 'npc', 'Shops, trades, delivery and NPC choices'),
        switch(o, 'menu', 'auction', 'Auction house', 'Search, past prices, bids and sales in one window. Opens at a counter, or with /mist ah.'),
        switch(o, 'menu', 'sell', 'Marks while you sell', 'At a shop, each item of yours gets a sign if a quest, a gear set, an outfit or you still need it, and a tick if nothing known does. Quests need the Wayfarer add-on, 1.16.0 or newer. It never sells anything.'), switch(o, 'menu', 'give', 'Ex gear for squad mates', 'In a trade with your own squad mate, Ex gear can be offered too, and what can\'t be traded is grey. The server decides. On XI: Forever Offline.'), switch(o, 'menu', 'editor', 'Macro editor'), switch(o, 'menu', 'panes', 'Items, Status pages, quests and the rest'), switch(o, 'menu', 'children', 'Config, Status and other sub-menus') } },
        { 'Look', { percent(o, 'menu', 'glass', 'Glass strength', 0, 1), switch(o, 'menu', 'header', 'Title'), switch(o, 'menu', 'icons', 'An icon for each command'), switch(o, 'menu', 'mouse', 'Click commands with the mouse') } } }
end
function tab.timers(o)
    return { { 'What it shows', { switch(o, 'timers', 'next', 'What the boss does next', 'In the dungeons: the next trick, and the health it comes at. Boss Rush only gets the bars.'), slide(o, 'timers', 'rows', 'Most bars at once', 1, 8) } } }
end
function tab.cooldowns(o)
    return { { 'What it shows', { switch(o, 'cooldowns', 'abilities', 'Abilities'), switch(o, 'cooldowns', 'spells', 'Spells'), switch(o, 'cooldowns', 'trusts', 'Trust spells'), switch(o, 'cooldowns', 'flash', 'Say "Ready" for a moment') } },
        { 'List', { slide(o, 'cooldowns', 'rows', 'Most at once', 1, 12), seconds(slide(o, 'cooldowns', 'least', 'Leave out those under', 0, 60), 'None'), switch(o, 'cooldowns', 'grow_up', 'Fill from the bottom up') } } }
end
function tab.chain(o)
    return { { 'What it shows', { note('Shows while a skillchain is open on your target.'), slide(o, 'chain', 'rows', 'Most weapon skills', 0, 10), switch(o, 'chain', 'burst', 'What to Magic Burst with') } } }
end
function tab.foe(o)
    return { { 'What it shows', { switch(o, 'foe', 'traits', 'Whether it attacks, how it notices you, and links'), switch(o, 'foe', 'weak', 'What it is weak to'), switch(o, 'foe', 'strong', 'What it resists'),
        switch(o, 'foe', 'immune', 'What never works on it'), switch(o, 'foe', 'numbers', 'How much, in percent'),
        note(require('mist.foe').ever and 'This replaces the MobDB add-on: you can turn that one off. Keep its folder, because the monster data is read from there.'
            or "The monster data comes from the MobDB add-on's folder. It has to be in your addons folder, but it doesn't have to be on.") } } }
end
function tab.meter(o)
    return { { 'What it shows', { slide(o, 'meter', 'rows', 'Most people', 1, 18), switch(o, 'meter', 'total', "Everybody's total"), switch(o, 'meter', 'accuracy', 'How often they hit', 'Swings and shots only.'),
        note("A pet's damage goes to its owner. Poison, Dia and other damage over time can't be seen by the game.") } },
        { 'When', { switch(o, 'meter', 'each', 'Start over with each fight', 'Off: everything adds up until you press Start over.'), seconds(slide(o, 'meter', 'stay', 'Hide after', 0, 300), 'Never'),
        buttons({ 'Start over', function () require('mist.meter').reset() end }) } } }
end
function tab.hate(o)
    local t = { slide(o, 'hate', 'rows', 'Most people', 1, 8), percent(o, 'hate', 'warn', 'Warn me this close to the top', 0.5, 1), switch(o, 'hate', 'numbers', 'The numbers behind it') }
    if not require('mist.hate').on then table.insert(t, 1, note("This server doesn't tell the numbers, so only who the monster last went for is shown.")) end
    return { { 'What it shows', t } }
end
function tab.dyna(o)
    local t = { switch(o, 'dyna', 'list', 'The monsters that add time'), switch(o, 'dyna', 'done', 'Keep the ones already down in the list'), switch(o, 'dyna', 'place', 'The map square they start at'), switch(o, 'dyna', 'more', 'How much time can still be added') }
    if not require('mist.dyna').known then table.insert(t, 1, note("Shows inside Dynamis, on a server that runs Mistglass's own server file for it.")) end
    return { { 'What it shows', t } }
end
function tab.radio(o)
    if not RD.found then RD.find() end
    local t = { percent(o, 'radio', 'volume', 'Volume', 0, 1), switch(o, 'radio', 'auto', 'Start by itself when you log in'), switch(o, 'radio', 'scenes', 'Pause in cutscenes', 'It goes on by itself when the cutscene is over.'), note("The game's own music is off while the radio plays.") }
    for _, a in ipairs(vana.addons and vana.addons.loaded and vana.addons.loaded() or {}) do
        if a.name == 'vanasync' then t[#t + 1] = note("VanaSync's own add-on is on too. Turn it off in the launcher (OPTIONS > Addons) and its browser window stays closed.", true) end
    end
    local s = {}
    for _, a in ipairs(RD.albums) do
        local key = 'album_' .. a.id
        s[#s + 1] = { kind = 'switch', id = 'radio.' .. key, label = ('%s (%d)'):format(a.name, a.n), get = function () return o[key] ~= false end, set = function (v) o[key] = v end }
    end
    if #s == 0 then s[1] = note('No songs found.') end
    s[#s + 1] = buttons({ 'Look for songs again', function () vana.fs.create_dir(RD.own()); RD.find() end })
    s[#s + 1] = note("The albums are VanaSync's. Your own MP3s go in VanaCore\\settings\\addons\\mistglass\\music. A folder in there becomes its own album.")
    return { { 'Playing', t }, { 'Albums to shuffle', s } }
end
local listed = 0
local function faces(o)                            -- the pictures to pick from
    if os.clock() - listed > 2 then listed = os.clock(); F.refresh() end          -- (pictures put in the folder show up by themselves)
    local all = { { '', 'Automatic: one named after your character, or one that fits your race' } }
    for _, n in ipairs(F.mine()) do all[#all + 1] = { 'mine/' .. n, F.stem(n) } end
    for _, r in ipairs(F.READY) do all[#all + 1] = r end
    local function grid(w, k) local n = math.max(1, math.floor((w + 8 * k) / (92 * k))); return n, (w - (n - 1) * 8 * k) / n end
    return { kind = 'custom', id = 'vitals.picture', find = 'pick a portrait picture face',
        h = function (w, k) local n, z = grid(w, k); return math.ceil(#all / n) * (z + 8 * k) + 30 * k end,
        draw = function (P, g, x, y, w)
            local k, dl, hit = g.k, g.dl, nil
            local n, z = grid(w, k)
            local says = F.note
            for i, r in ipairs(all) do
                local px, py = x + (i - 1) % n * (z + 8 * k), y + math.floor((i - 1) / n) * (z + 8 * k)
                local over, on = P.over('face.' .. i, px, py, z, z), o.picture == r[1]
                dl:AddRectFilled({ px, py }, { px + z, py + z }, L.rgba(0.02, 0.06, 0.12, 1), 4 * k)
                if py + z > g.top and py < g.foot then         -- (only what can be seen is read)
                    local t, why = F.get('small' .. i, r[1] ~= '' and r[1] or F.which('', C.me, C.race), 84 * g.k)
                    if t then
                        local u0, v0, u1, v1 = F.crop(t, 1, 0.5, 0.5)
                        dl:AddImage(t.ptr, { px + 2 * k, py + 2 * k }, { px + z - 2 * k, py + z - 2 * k }, { u0, v0 }, { u1, v1 }, L.rgba(1, 1, 1, (on or over) and 1 or 0.78))
                    end
                    if over then says = why and (r[2] .. ': ' .. why) or r[2] end
                end
                if r[1] == '' then
                    if L.laid then L.laid('glass/gauge_fill', px, py, z, z, 1) end           -- (dark, on paper too)
                    dl:AddRectFilled({ px + 2 * k, py + z - 24 * k }, { px + z - 2 * k, py + z - 2 * k }, L.rgba(0.02, 0.05, 0.10, 0.85), 0)
                    L.text(dl, 'Auto', px + z / 2, py + z - 24 * k, 20 * k, { 0.95, 0.98, 1 }, 0.5, false, 1, true)
                end
                P.edge(px, py, z, z, on or over, on and 1 or over and 0.8 or 0.4, 4 * k)
                if over and g.click and not on then o.picture, o.zoom, o.across, o.down, o.flip = r[1], 1, 0.5, 0.5, false; hit = true end
            end
            L.text(dl, L.cut(says or 'Put the mouse on a picture to see its name.', 19 * k, w), x, y + math.ceil(#all / n) * (z + 8 * k), 19 * k, L.SOFT, 0, false, 1, true)
            return hit
        end }
end
function tab.vitals(o)
    return { { 'Pick a portrait', { faces(o), buttons({ 'Use my own picture...', function () C.wants_file = true end }),
        note('PNG, JPG or BMP. The game waits while the file window is open. The picture stays on your computer, in VanaCore\\settings\\addons\\mistglass\\portraits') } },
        { 'What it shows', { switch(o, 'vitals', 'face', 'The portrait', 'Off: only slim HP, MP and TP bars, side by side.'), switch(o, 'vitals', 'name', 'My name'), switch(o, 'vitals', 'job', 'My jobs and levels'), switch(o, 'vitals', 'most', 'The most HP and MP I can have') } },
        { 'Picture', { percent(o, 'vitals', 'zoom', 'Zoom', 1, 4), percent(o, 'vitals', 'across', 'Left / right', 0, 1), percent(o, 'vitals', 'down', 'Up / down', 0, 1), switch(o, 'vitals', 'flip', 'Face the other way') } } }
end
function tab.gil(o) return { { 'Where', { switch(o, 'gil', 'follow', 'Stay with the portrait', 'Turns off by itself when you move it.') } } } end
function tab.macros(o) return { { 'Look', { percent(o, 'macros', 'glass', 'Glass strength', 0, 1) } } } end
function tab.xp(o)
    return { { 'What it shows', { switch(o, 'xp', 'text', 'Level, job and numbers'), switch(o, 'xp', 'rate', 'Points an hour', 'From what you earned in the last half hour.') } } }
end
local function window_look(o, id, low)
    return { 'Window', { slide(o, id, 'width', 'Width', 320, 1200), slide(o, id, 'height', 'Height', low, 800), slide(o, id, 'size', 'Text size', 14, 40), percent(o, id, 'glass', 'Glass strength', 0, 1),
        seconds(slide(o, id, 'fade', 'Fade after', 0, 60), 'Never'), percent(o, id, 'idle', 'Faded strength', 0, 1) } }
end
function tab.chat(o)
    local pick, t = { kind = 'buttons', of = {}, quiet = true }, nil
    for i, q in ipairs(chat.TABS) do pick.of[i] = { q[2], function () C.kinds = q[1] end, id = 'kinds.' .. q[1], gold = C.kinds == q[1] } end
    t = { note('Pick a tab, then what it shows.'), pick }
    for _, kind in ipairs(chat.KINDS) do t[#t + 1] = switch(o, 'chat', C.kinds .. '_' .. kind[1], kind[2]) end
    return { window_look(o, 'chat', 140), { 'What each tab shows', t },
        { 'Details', { switch(o, 'chat', 'tabs', 'Tabs'), switch(o, 'chat', 'trim', 'Metal corners'), switch(o, 'chat', 'stamps', 'The time on each line'), switch(o, 'chat', 'mouse', 'Use it with the mouse', 'The wheel scrolls, a click picks a tab. Off: clicks go through to the game.') } } }
end
function tab.chat2(o)
    local one, t = { kind = 'buttons', of = {} }, nil
    for i, q in ipairs({ { 'battle', 'Battle' }, { 'linkshell', 'Linkshell' }, { 'party', 'Party and tells' }, { 'tells', 'Tells' } }) do one.of[i] = { 'Only ' .. q[2], function () chat.split(o, q[1]) end } end
    t = { one }
    for _, kind in ipairs(chat.KINDS) do t[#t + 1] = switch(o, 'chat2', 'show_' .. kind[1], kind[2]) end
    t[#t + 1] = switch(o, 'chat2', 'split', 'Take these out of the first window', 'Only out of its All tab: its other tabs still have them, and so does the full log.')
    return { window_look(o, 'chat2', 100), { 'What it shows', t },
        { 'Details', { switch(o, 'chat2', 'tabs', 'Its name'), switch(o, 'chat2', 'trim', 'Metal corners'), switch(o, 'chat2', 'stamps', 'The time on each line'), switch(o, 'chat2', 'mouse', 'Scroll with the mouse wheel', 'Off: clicks go through to the game.') } } }
end
local VOICES = { off = 'The voices are off.', starting = 'The voices are starting...', ready = 'The voices are ready.', failed = 'The voices could not start. Look in log.txt in their folder, or unzip the download again.',
    missing = 'To use the voices, get the free extra download (about 350 MB) and unzip it into the folder below. Mistglass works the same without it.' }
local function speaking(o)
    local S = require('mist.speak')
    local t = { switch(o, 'speak', 'on', 'Read quests and missions aloud', 'An extra: it needs a separate download. The voices are made on your own PC.') }
    if o.on then
        t[#t + 1] = note(VOICES[S.state] or VOICES.off, S.state == 'missing' or S.state == 'failed')
        if S.state == 'missing' or S.state == 'failed' then t[#t + 1] = buttons({ 'Get the voices', function () vana.system.open_url(S.PAGE) end }, { 'Open their folder', function () S.folder() end })
        else t[#t + 1] = percent(o, 'speak', 'volume', 'Volume', 0, 1); t[#t + 1] = { kind = 'switch', id = 'speak.where', label = 'Everybody else you talk to as well', help = 'Off: only quests and missions.', get = function () return o.where == 'scenes' end, set = function (v) o.where = v and 'scenes' or 'quests' end } end
    end
    return t
end
local function going(o)
    local gap = slide(o, 'speak', 'gap', 'Wait after each line', 0, 5); gap.show = function (v) return ('%.1f s'):format(v) end
    return { switch(o, 'speak', 'auto', 'Go to the next line by itself', 'In quests, missions and cutscenes. It waits until the voice is done, or long enough to read. It never answers a question for you.'), gap }
end
function tab.talk(o, data)
    local styles = { kind = 'buttons', of = {} }
    for i, q in ipairs(require('mist.talk').STYLES) do styles.of[i] = { q[2], function () o.style = q[1] end, id = 'talk.style.' .. q[1], gold = o.style == q[1] } end
    return { { 'Window style', { styles } }, { 'Voices', speaking(data.speak) }, { 'Auto-advance', going(data.speak) }, { 'What it shows', { note('What an NPC says, in a window of its own. Your Confirm button goes to the next line, as always.'),
            switch(o, 'talk', 'system', 'Messages without a speaker too', 'Like what a Home Point says. In a cutscene they always show.'), switch(o, 'talk', 'fights', 'While you fight'),
            switch(o, 'talk', 'faces', 'Their face', 'Mistglass has no pictures of NPCs. It uses the ones in the Balloon add-on\'s folder if you have it, or your own: a PNG with the NPC\'s name in VanaCore\\settings\\addons\\mistglass\\npcs.') } },
        { 'The chat', { switch(o, 'talk', 'chat', 'Keep these lines in the chat too', 'Off: they only show here, and you can\'t scroll back to them.'), switch(o, 'talk', 'alone', 'Hide the chat in cutscenes', 'You won\'t see tells or party chat until it ends. They are in the chat afterwards.') } },
        { 'Look', { slide(o, 'talk', 'size', 'Letter size', 18, 40, 'A long line gets smaller letters by itself.'), slide(o, 'talk', 'speed', 'Letters per second', 0, 200, '0 shows the whole line at once.'), seconds(slide(o, 'talk', 'stay', 'Lines you don\'t have to confirm stay for', 2, 30)), percent(o, 'talk', 'glass', 'Glass strength', 0, 1) } } }
end
function tab.loot(o)
    return { { 'What it shows', { switch(o, 'loot', 'items', 'Items and key items'), switch(o, 'loot', 'gil', 'Gil'), switch(o, 'loot', 'marks', 'Relic Marks and Battle Marks', 'On a server that pays them: how many you earned, and how many you have now.'), switch(o, 'loot', 'others', 'What others in my party get too') } },
        { 'List', { seconds(slide(o, 'loot', 'stay', 'Stays for', 2, 15)), slide(o, 'loot', 'rows', 'Most at once', 1, 10), switch(o, 'loot', 'grow_up', 'Newest at the bottom') } } }
end
C.name = { '' }                                    -- the setup's name, as it's typed
function C.has(all, name) for _, s in ipairs(all) do if s.name == name then return true end end end
function C.namebox(keep, hint, long)
    return { kind = 'custom', id = 'setup.name', find = 'name', h = function (_, k) return 48 * k end,
        draw = function (P, g, x, y, w)
            local k, h, mine = g.k, 38 * g.k, C.typing and C.typed_in == 'name'
            local by = y + 4 * k
            local over = P.over('setup.name', x, by, w, h)
            L.well(g.dl, x, by, w, h, false, 0.7, 7 * k); P.edge(x, by, w, h, mine or over, mine and 1 or 0.6)
            C.spot = { x + 12 * k, by + h / 2 - 12, w - 24 * k }
            C.spot.seen = not g.top or by >= g.top and by + h <= g.foot
            local empty = not C.name[1]:find('%S')
            if not mine then L.text(g.dl, L.cut(empty and (hint or 'Click here to type a name (Raid, Solo, Healing)') or C.name[1], 22 * k, w - 30 * k), x + 14 * k, by + 6 * k, 22 * k, empty and L.SOFT or L.WHITE, 0, false, 1, true) end
            C.long = long or 24
            if C.entered then C.entered = nil; keep(); return true end
            if over and g.click and not mine then C.typing, C.typed_in, C.said = 'new', 'name', nil end
        end }
end
function tab.buffs(o)                               -- the list is each job's own (buffs.lua)
    local B = require('mist.buffs')
    local job, mine = B.job(), B.mine()
    local function want(q) return { kind = 'switch', id = 'want.' .. q[1], label = q[2], get = function () return mine[q[1]] == true end, set = function (v) B.set(q[1], v); mine = B.mine() end } end
    local pick = { note(job and 'These are for ' .. job .. '. Each job keeps its own list.' or 'Each job keeps its own list. You need to be in the world to pick.'),
        buttons({ 'Pick the usual ones for me', B.suggest, id = 'want.suggest', gold = not next(mine) }, { 'None', B.clear, id = 'want.clear' }) }
    for _, q in ipairs(B.KINDS) do pick[#pick + 1] = want(q) end
    local more, on = {}, { kind = 'buttons', of = {} }
    for _, q in ipairs(B.others()) do more[#more + 1] = want(q) end
    for i, q in ipairs(B.on_now()) do if i <= 12 then on.of[i] = { q[2], function () B.set(q[1], true) end, id = 'want.add.' .. q[1] } end end
    more[#more + 1] = note(#on.of > 0 and 'Not in the list? These are on you right now. Click one to add it:' or 'Not in the list? Get the buff first, then it shows up here to add.')
    if #on.of > 0 then more[#more + 1] = on end
    return { { 'Remind me of', pick }, { 'Any other buff', more },
        { 'When', { seconds(slide(o, 'buffs', 'warn', 'Warn me when one has less than', 0, 120), 'Never'), switch(o, 'buffs', 'fight', 'Only while I fight'), switch(o, 'buffs', 'town', 'Not in towns') } } }
end
function tab.watch(o, data)
    local W = require('mist.watch')
    local function tell(t) C.said = t:sub(1, 1):upper() .. t:sub(2) end
    local function add(low) return function () local s = C.name[1]; C.typing = nil; W.add(low and s:find('%S') and 'low ' .. s or s, tell); if s:find('%S') then C.name[1] = '' end end end
    local t = { note('Type an item and a number, like Beehive Chip 12. Without a number it only counts.'), C.namebox(add(false), 'Click here to type an item', 40),
        buttons({ 'Count up to it', add(false), id = 'watch.count', gold = true }, { 'Warn me when I run low', add(true), id = 'watch.low' }) }
    if C.said then t[#t + 1] = note(C.said, true) end
    local on = {}
    for _, e in ipairs(W.list()) do
        local id = 'watch.' .. e.id
        on[#on + 1] = note(('%s: %s. You have %d.'):format(e.name, W.phrase(e), W.count(e.id)), true)
        local s = slide(e, id, 'n', e.low and 'Warn me at' or 'How many I want', 0, 99); s.hi = math.max(99, e.n)
        on[#on + 1] = s
        on[#on + 1] = switch(e, id, 'low', 'Warn me when I run low')
        on[#on + 1] = buttons({ 'Take it off', function () W.drop(e.id) end, id = id .. '.drop' })
    end
    if #on == 0 then on[1] = note('Nothing yet.') end
    local bag = { kind = 'buttons', of = {} }
    for _, e in ipairs(W.in_bag()) do if #bag.of < 24 then bag.of[#bag.of + 1] = { e.name, function () local ok, why = W.put(e.id, 0, false); tell(ok and 'watching ' .. e.name .. '.' or why) end, id = 'watch.bag.' .. e.id } end end
    return { { 'Watch an item', t }, { 'On the list', on },
        { 'From my bag', { note(#bag.of > 0 and 'Click one to count it.' or 'Nothing in your bag that comes in stacks.'), #bag.of > 0 and bag or nil } },
        { 'Ammo and tools', { switch(o, 'watch', 'ammo', 'Warn me by itself', 'What you shoot or throw, and ninja tools.'), slide(o, 'watch', 'few', 'When this many are left', 1, 99), slide(o, 'watch', 'rows', 'Most at once', 1, 12) } } }
end
function tab.session(o)
    return { { 'What it shows', { switch(o, 'session', 'exp', 'EXP and limit points'), switch(o, 'session', 'next', 'How long to the next level', 'At the pace of the last half hour. Shows after a few kills.'), switch(o, 'session', 'gil', 'Gil'), switch(o, 'session', 'items', 'Items'), slide(o, 'session', 'last', 'Newest items by name', 0, 8) } },
        { 'This session', { note('Counts from when you log in, or from when Mistglass was loaded.'), buttons({ 'Start counting again', function () require('mist.session').over() end, id = 'session.over' }) } } }
end
function tab.nms(o)
    local N = require('mist.nmtimes')
    local r, t = N.rules(), {}
    for _, q in ipairs(N.sorted()) do
        local big, small = N.words(q)
        t[#t + 1] = note(('%s, %s:  %s%s'):format(q.name, N.place(q.zone), big, small and ' (' .. small .. ')' or ''))
        t[#t + 1] = buttons({ 'Take it off', function () N.drop(q.id) end, id = 'nms.drop.' .. q.id })
    end
    if #t == 0 then t[1] = note('Nothing yet. One starts when a notorious monster falls near you.') else t[#t + 1] = buttons({ 'Take all of them off', N.clear, id = 'nms.clear' }) end
    local away = not r.here and switch(o, 'nms', 'pause', 'Timers stop while I am out of the game', 'A server on your own PC keeps them for you. Turn this off for a server that is always on.')
        or note(({ stop = 'Your server stops the timers while it is off, so they stop here too.', run = 'Your server lets the timers run while it is off, so they run here too.', over = 'Your server starts every timer anew when it starts, so those of before are taken off.' })[N.away()])
    return { { 'What it shows', { slide(o, 'nms', 'rows', 'Most at once', 1, 10), switch(o, 'nms', 'here', 'Only the area I am in'), switch(o, 'nms', 'tell', 'Say it in chat', 'When one can be back, and when you see one alive.'), away } },
        { 'The list', t },
        { 'What the times mean', { note("The times are the server's own. Most monsters have a soonest and a latest time, and come somewhere in between."), note('Some take the place of an ordinary monster. Those can be back from the time shown, but it stays a matter of luck each time a stand-in falls.'), note('It only knows of those you saw fall. Monsters that are called with an item have no timer.') } } }
end
function tab.puppet(o)
    return { { 'What it shows', { note('Shows while your automaton is out, as a puppetmaster or with it as your second job.'), switch(o, 'puppet', 'risk', 'Overload chance', 'The server says it after each maneuver. It falls while you wait, but the server does not say how far, so this is always the one from the last use.'), slide(o, 'puppet', 'warn', 'Turn red from this chance on', 1, 60) } } }
end
local function setups()                            -- the hotbar's saved setups
    local HB = require('mist.hotbar')
    local job, all, t = HB.whose(), HB.setups(), nil
    local function go(fn, a) return function () local ok, why = fn(a); C.said = not ok and why and why:sub(1, 1):upper() .. why:sub(2) or nil; C.sure = nil end end
    if C.renaming and not C.has(all, C.renaming) then C.renaming = nil end
    local function keep()                                -- the name in the box: a new setup, or the one being renamed
        local ok, why
        if C.renaming then ok, why = HB.rename(C.renaming, C.name[1]) else ok, why = HB.store(C.name[1]) end
        C.said, C.sure = not ok and why and why:sub(1, 1):upper() .. why:sub(2) or ok and (C.renaming and 'It is called ' or 'Saved as ') .. ok .. '.' or nil, nil
        if ok then C.name[1], C.renaming = '', nil end
        C.typing = nil
    end
    local top = { { C.renaming and 'Rename it' or 'Save this bar', keep, id = 'setup.save', gold = true } }
    if C.renaming then top[2] = { 'Cancel', function () C.renaming, C.name[1], C.typing = nil, '', nil end, id = 'setup.cancel' } end
    if HB.can_undo() then top[#top + 1] = { 'Undo', go(HB.undo), id = 'setup.undo' } end
    t = { note(job and 'Each job keeps its own bar by itself: this one is for ' .. job .. '. Save it as a setup to have more than one, or to use it on another job.' or 'One bar for every job. Save it as a setup to have more than one.'), C.namebox(keep), { kind = 'buttons', of = top } }
    if C.said then t[#t + 1] = note(C.said, true) end
    for _, s in ipairs(all) do
        t[#t + 1] = note(s.name .. '   (' .. (s.job and s.job .. ', ' or '') .. s.n .. (s.n == 1 and ' box)' or ' boxes)'))
        local id = 'setup.' .. s.name
        t[#t + 1] = C.sure == id and buttons({ 'Yes, delete it', go(HB.drop, s.name), id = id .. '.yes', gold = true }, { 'No', function () C.sure = nil end, id = id .. '.no' })
            or buttons({ 'Use it', go(HB.wear, s.name), id = id .. '.use' }, { 'Save this bar over it', go(HB.store, s.name), id = id .. '.over' }, { 'Rename', function () C.renaming, C.name[1], C.sure, C.said, C.typing, C.typed_in = s.name, s.name, nil, nil, 'new', 'name' end, id = id .. '.name' }, { 'Delete', function () C.sure = id end, id = id .. '.drop' })
    end
    local from = {}
    for i, j in ipairs(HB.others()) do from[i] = { j.name, go(HB.from, j.id), id = 'setup.from.' .. j.id } end
    if #from > 0 then t[#t + 1] = note("Copy another job's bar to this one:"); t[#t + 1] = { kind = 'buttons', of = from } end
    t[#t + 1] = buttons({ 'Give one to somebody else', function () C.go('share') end, id = 'setup.share' })
    t[#t + 1] = note('In a macro or in chat: /mist hotbar load Raid puts the setup called Raid on. A setup holds both hotbars, the keyboard\'s and the controller\'s, with all of its sets.')
    return { 'Saved setups', t }
end
function tab.hotbar(o)
    local bars = { kind = 'choice', id = 'hotbar.bars', label = 'Bars of 12', of = { { 1, '1' }, { 2, '2' }, { 3, '3' } }, get = function () return o.bars end, set = function (v) o.bars = v end }
    return { { nil, { { kind = 'custom', id = 'hotbar.preview', h = function (_, k) return 190 * k end, draw = function (_, g, x, y, w, h) require('mist.hotbar').preview(g.dl, x, y + 4 * g.k, w, h - 8 * g.k, g.k, o) end },
        note('Click a box to use it, right click to choose what it does, drag one onto another to swap them.') }, wide = true },
        setups(),
        { 'Boxes', { bars, slide(o, 'hotbar', 'per_row', 'Boxes in a row', 1, 12), switch(o, 'hotbar', 'tray', 'Decorated tray', 'Each skin has its own. Off: only the boxes.'), switch(o, 'hotbar', 'names', 'Names'), switch(o, 'hotbar', 'keys', 'Keys'), switch(o, 'hotbar', 'tips', 'Say what it is under the mouse') } },
        { 'Keyboard', { switch(o, 'hotbar', 'press', 'Use it with the keyboard', "The first bar has the keys 1 to =, the second Shift with them. Right click a box and pick Its key for another one. Only boxes with something on them take a key, never while you type, and a key you've bound yourself stays yours."),
        switch(o, 'hotbar', 'per_job', 'Each job has its own', 'Off: one hotbar for every job.'), switch(o, 'hotbar', 'lock', 'Lock it', 'Nothing on it can be changed or moved until you turn this off.') } } }
end
function tab.crossbar(o, data)
    local XB = require('mist.crossbar')
    local bars = { kind = 'choice', id = 'crossbar.sets', label = 'Sets', of = { { 1, '1' }, { 2, '2' }, { 3, '3' }, { 4, '4' } }, get = function () return o.sets end, set = function (v) o.sets = v; o.set = math.min(o.set, v) end }
    local open = { kind = 'choice', id = 'crossbar.open', label = 'Hold', of = { { 'two', 'L2 and R2' }, { 'one', 'L1 and R1' } }, get = function () return o.open end, set = function (v) o.open = v; XB.let_go() end }
    local signs = { kind = 'buttons', of = {} }
    for n, q in ipairs({ { 'auto', 'Automatic' }, { 'ps', 'PlayStation' }, { 'xbox', 'Xbox' }, { 'switch', 'Nintendo' } }) do signs.of[n] = { q[2], function () o.look = q[1] end, id = 'crossbar.look.' .. q[1], gold = o.look == q[1] } end
    return { { nil, { { kind = 'custom', id = 'crossbar.preview', h = function (_, k) return 210 * k end, draw = function (_, g, x, y, w, h) XB.preview(g.dl, x, y + 4 * g.k, w, h - 8 * g.k, g.k, o) end },
        note('For a controller. Hold L2 or R2, then press the D-pad or a button. Press an empty box to put something on it.') }, wide = true },
        setups(),
        { 'Buttons', { open, note('They no longer open the macros on the controller. Ctrl and Alt on the keyboard still do.'), switch(o, 'crossbar', 'both', 'Both together: eight more'), bars, note('While you hold it, the other two shoulder buttons go through the sets.') } },
        { 'Changing it', { note('Hold L2 or R2 and press Create (Share, Back), then the box you want to change.'), switch(o, 'crossbar', 'ask', 'An empty box asks what to put there', 'Never while you fight.'), switch(o, 'crossbar', 'lock', 'Lock it', 'Nothing on it can be changed until you turn this off.'),
            switch(data.hotbar, 'crossbar', 'per_job', 'Each job has its own', 'Off: one for every job. The keyboard hotbar follows this too.') } },
        { 'Looks', { note('Which buttons are drawn:'), signs, switch(o, 'crossbar', 'keys', 'Button signs on the boxes'), switch(o, 'crossbar', 'names', 'Names'), switch(o, 'crossbar', 'frame', 'Decorated frame', 'Each skin has its own. The FFXIV style has none, as in the real one.'), switch(o, 'crossbar', 'hide', 'Only show it while you hold a button') } } }
end
function tab.bag(o)
    return { { 'What it shows', { switch(o, 'bag', 'grid', 'A square for each place'), slide(o, 'bag', 'warn', 'Turn yellow with this many left', 0, 30, 'It turns red when it is full.') } },
        { 'Count these too', { switch(o, 'bag', 'satchel', 'Mog Satchel'), switch(o, 'bag', 'sack', 'Mog Sack'), switch(o, 'bag', 'case', 'Mog Case') } } }
end

-- pages -----------------------------------------------------------------------------------------------------------------------
-- id, name, icon, the pieces on it
C.GROUPS = {
    { 'Start', { { 'home', 'Home', 'menu/house' }, { 'skins', 'Skins', 'menu/synthesis' }, { 'layout', 'Layout', 'menu/config' } } },
    { 'On screen', { { 'you', 'You', 'menu/status', { 'vitals', 'status', 'buffs', 'cast', 'xp', 'session', 'puppet' } }, { 'party', 'Party', 'menu/party', { 'party' } }, { 'target', 'Target', 'markers/enemy', { 'target', 'foe', 'chain' } },
        { 'map', 'Map', 'menu/map', { 'map', 'nms' } }, { 'chat', 'Chat', 'menu/linkshell', { 'chat', 'chat2', 'talk' } }, { 'hotbar', 'Hotbar', 'menu/macros', { 'hotbar', 'crossbar', 'macros' } },
        { 'bag', 'Bag and gil', 'menu/items', { 'bag', 'gil', 'loot', 'watch' } }, { 'battle', 'Battle', 'menu/attack', { 'cooldowns', 'meter', 'hate', 'dyna', 'rush', 'timers' } } } },
    { 'Game menus', { { 'menus', 'Menus and shops', 'menu/bazaar', { 'menu', 'help' } } } },
    { 'More', { { 'keys', 'Keys and Tab', 'menu/search' }, { 'radio', 'Radio', 'note', { 'radio' } }, { 'gearsets', 'Gear sets', 'menu/equipment' }, { 'outfits', 'Outfits', 'menu/equipment' }, { 'share', 'Share codes', 'menu/mail' }, { 'news', "What's new", 'menu/quests' }, { 'updates', 'Updates', 'down' } } },
}
local SAYS = { nms = 'When monsters you saw fall can be back.', puppet = 'Your automaton, its maneuvers and the overload chance.', buffs = 'The buffs you want and do not have.', watch = 'How many you have of what you are after.', session = 'What you earned since you logged in.', party = 'Your party and its status icons.', target = 'Who you are fighting or talking to.', status = 'What is on you, and for how long.', map = 'The map in the corner, and the full one.',
    chat = 'The chat window and its tabs.', chat2 = 'A window of its own for battle, linkshell or tells.', menu = "The game's own menus, drawn in your skin.", cast = 'What you are casting.', xp = 'How far to the next level.',
    talk = 'What NPCs say to you, big and in the middle.', help = 'The explanation of what the cursor is on.', macros = 'Your macros while Ctrl or Alt is held.', cooldowns = 'What you have to wait for.', chain = 'Which weapon skill closes the skillchain.', vitals = 'You: HP, MP and TP.',
    radio = 'Music while you play.', foe = 'What a monster is weak to.', meter = 'Who does how much damage.', hate = 'Who the monster is after.', dyna = 'The time left in Dynamis.', timers = 'What a boss is doing, for how long, and what comes next.', loot = 'What you just got, on the screen.',
    hotbar = 'Spells, abilities, items and macros for keyboard and mouse.', crossbar = 'Spells, abilities, items and macros for a controller.', bag = 'How many places are left in your bag.', gil = 'How much gil you have.', rush = 'The next boss, blessings and what to do about its tricks.' }
local function name(id) return id == 'rush' and 'Boss Rush, Dungeons' or Y.pieces[id].name end
local function entry(id) for _, g in ipairs(C.GROUPS) do for _, e in ipairs(g[2]) do if e[1] == id then return e end end end end
function C.go(page, sub) C.renaming, C.name[1], C.spot = nil, '', nil; C.page, C.find[1], C.typing, P.scroll, C.gave, C.shared, C.got = page, '', nil, 0, nil, nil, nil; if sub then C.sub[page] = sub end end
local function show_piece(id) for _, g in ipairs(C.GROUPS) do for _, e in ipairs(g[2]) do for _, p in ipairs(e[4] or {}) do if p == id then C.go(e[1], id) end end end end end

local function gallery(data, across, big)
    return { kind = 'custom', id = 'skin', find = 'pick a skin look theme ' .. table.concat(K.order, ' '),
        h = function (w, k) local bw = (w - (across - 1) * 12 * k) / across; return math.ceil(#K.order / across) * (bw * 0.64 + 48 * k) end,
        draw = function (P, g, x, y, w)
            local k, dl, hit = g.k, g.dl, nil
            local bw = (w - (across - 1) * 12 * k) / across
            local bh = bw * 0.64 + 36 * k
            for i, id in ipairs(K.order) do
                local bx, by = x + (i - 1) % across * (bw + 12 * k), y + math.floor((i - 1) / across) * (bh + 12 * k)
                local on, over = data.skin == id, P.over('skin.' .. id, bx, by, bw, bh)
                L.well(dl, bx, by, bw, bh, on, on and 0.55 or over and 0.8 or 0.5, 7 * k); P.edge(bx, by, bw, bh, on or over, on and 1 or over and 0.8 or 0.35)
                local pw = bw - 16 * k
                L.image(dl, 'thumbs/' .. id, bx + 8 * k, by + 7 * k, pw, pw * 190 / 300, (on or over) and 1 or 0.9)
                L.text(dl, L.cut(K.names[id], (big and 25 or 21) * k, bw - 10 * k), bx + bw / 2, by + bh - 31 * k, (big and 25 or 21) * k, on and L.GOLD or L.WHITE, 0.5, false, 1, true)
                if over and g.click and not on then data.skin = id; hit = true end
            end
            return hit
        end }
end
local function letterings(data)                    -- each name in its own lettering, so it's always readable here
    return { kind = 'custom', id = 'font', find = 'font lettering letters words text readable', h = function (_, k) return math.ceil(#L.FONTS / 3) * 50 * k end,
        draw = function (P, g, x, y, w)
            local k, hit = g.k, nil
            local bw = (w - 20 * k) / 3
            for i, f in ipairs(L.FONTS) do
                local bx, by, on = x + (i - 1) % 3 * (bw + 10 * k), y + math.floor((i - 1) / 3) * 50 * k, L.font == f[1]
                local over = P.over('font.' .. f[1], bx, by, bw, 42 * k)
                local face, z = { f[1] == 'SecretCode' and 'Sans' or f[1] }, 24 * k
                while z > 12 * k and L.width(f[2], z, face) > bw - 20 * k do z = z - k end
                L.well(g.dl, bx, by, bw, 42 * k, on, on and 0.55 or over and 0.8 or 0.5, 7 * k); P.edge(bx, by, bw, 42 * k, on or over, on and 1 or over and 0.8 or 0.35)
                L.text(g.dl, f[2], bx + bw / 2, by + 21 * k - z * 0.58, z, on and L.GOLD or L.WHITE, 0.5, face, 1, true)
                if g.click and over and not on then data.font = f[1]; hit = true end
            end
            return hit
        end }
end
local TILES = { 'vitals', 'gil', 'bag', 'party', 'status', 'buffs', 'cast', 'target', 'foe', 'chain', 'map', 'xp', 'session', 'macros', 'chat', 'chat2', 'talk', 'hotbar', 'crossbar', 'cooldowns', 'meter', 'hate', 'loot', 'watch', 'dyna', 'rush', 'timers', 'nms', 'puppet', 'menu', 'help', 'radio' }
local function tiles(data)                         -- every piece, on or off
    return { kind = 'custom', id = 'on', reclaim = true, h = function (_, k) return math.ceil(#TILES / 3) * 48 * k end,
        draw = function (P, g, x, y, w)
            local k, hit = g.k, nil
            local bw = (w - 20 * k) / 3
            for i, id in ipairs(TILES) do
                local bx, by, o = x + (i - 1) % 3 * (bw + 10 * k), y + math.floor((i - 1) / 3) * 48 * k, data[id]
                local over = P.over('on.' .. id, bx + bw - 66 * k, by, 66 * k, 40 * k)
                local word = P.over('to.' .. id, bx, by, bw - 66 * k, 40 * k)
                L.well(g.dl, bx, by, bw, 40 * k, false, (over or word) and 0.75 or 0.5, 7 * k); P.edge(bx, by, bw, 40 * k, over or word, (over or word) and 0.8 or 0.35)
                L.text(g.dl, L.cut(name(id), 23 * k, bw - 84 * k), bx + 14 * k, by + 7 * k, 23 * k, word and L.GOLD or o.on and L.WHITE or L.SOFT, 0, false, 1, true)
                P.switch(bx + bw - 60 * k, by + 7 * k, o.on, over)
                if g.click and over then o.on = not o.on; hit = true elseif g.click and word then show_piece(id) end
            end
            return hit
        end }
end
local function move_buttons(data)
    local t = { kind = 'buttons', reclaim = true, of = { { 'Move everything', function () C.moving(data, true) end, gold = true }, { 'FFXIV layout', function () Y.xiv(data) end } } }
    if data.before then t.of[3] = { 'Back to my own layout', function () Y.back(data) end } end
    return t
end
local fixed = {}
function fixed.news()                              -- what's new, and a button to each of them
    local out = {}
    for n, v in ipairs(require('mist.whatsnew')) do
        local t = {}
        for i = 2, #v do
            local q = v[i]
            t[#t + 1] = note(q[1], true); t[#t + 1] = note(q[2])
            t[#t + 1] = buttons({ q[3], function () if q[5] then show_piece(q[5]) else C.go(q[4]) end end, id = ('news.%d.%d'):format(n, i) })
        end
        out[n] = { 'Mistglass ' .. v[1], t }
    end
    return out
end
-- share codes: what is in one is shown before it is used (share.lua reads and cleans it)
local function shared(data)
    local X, HB, GS = require('mist.share'), require('mist.hotbar'), require('mist.gearsets')
    local q = C.got
    local t = { note('Copy a code somebody gave you, then press the button.'), buttons({ 'Paste a code', function ()
        C.shared = nil
        local ok, text = pcall(vana.system.clipboard)
        local kind, v = X.read(ok and text or '')
        C.got = nil
        if not kind then C.shared = v; return end
        local s, extra = v, nil
        if kind == 'H' then s, extra = X.read_hotbar(v) elseif kind == 'G' then s, extra = X.read_gear(v) end
        if not s then C.shared = extra; return end
        C.got = { kind = kind, v = s, lines = kind == 'H' and extra or {} }
    end, id = 'share.paste', gold = not q }) }
    if q then
        if q.kind == 'L' then t[#t + 1] = note('A layout: where every piece is, its size and options, the skin and the font. Yours is kept for Undo until you close the game.', true)
        elseif q.kind == 'H' then
            t[#t + 1] = note(('A hotbar: "%s"%s, %d box%s. It goes to your saved setups. Your own bar stays as it is.'):format(q.v.name, q.v.job and ' for ' .. q.v.job or '', q.v.n, q.v.n == 1 and '' or 'es'), true)
            if #q.lines > 0 then
                local s = {}
                for i, e in ipairs(q.lines) do if i <= 12 then s[i] = (e[2] ~= '' and e[2] .. ': ' or '') .. table.concat(e[3], '  |  ') end end
                t[#t + 1] = note('These boxes type commands for you when you press them. Only take it if you know what they do:\n' .. table.concat(s, '\n') .. (#q.lines > 12 and ('\nand %d more'):format(#q.lines - 12) or ''))
            end
        else
            local s = {}
            for _, z in ipairs(GS.SLOTS) do local e = q.v.pieces[z[1]]; if e and e.id > 0 then local i = L.itemdata(e.id); s[#s + 1] = z[3] .. ': ' .. (i and i.name or 'item ' .. e.id) end end
            t[#t + 1] = note(('A gear set for %s: "%s". You need the pieces yourself.'):format(q.v.job, q.v.name), true); t[#t + 1] = note(table.concat(s, ', ') .. '.')
        end
        t[#t + 1] = { kind = 'buttons', reclaim = q.kind == 'L', of = { { q.kind == 'L' and 'Use this layout' or 'Save it', function ()
            C.got = nil
            if q.kind == 'L' then X.use_layout(data, q.v); C.shared = 'The layout is on.'
            else
                local ok, why
                if q.kind == 'H' then ok, why = HB.adopt(q.v) else ok, why = GS.adopt(q.v) end
                C.shared = ok and ('Saved as "%s"%s.'):format(ok, q.kind == 'H' and '. It is under Hotbar, Saved setups' or ' in the gear sets of ' .. q.v.job) or why:sub(1, 1):upper() .. why:sub(2)
            end
        end, id = 'share.use', gold = true }, { 'No', function () C.got = nil end, id = 'share.no' } } }
    end
    if C.shared then t[#t + 1] = note(C.shared, true) end
    if X.was then t[#t + 1] = { kind = 'buttons', reclaim = true, of = { { 'Undo: my old layout', function () X.undo(data); C.shared = 'Your own layout is back.' end, id = 'share.undo' } } } end
    return t
end
function fixed.share(data)
    local X, HB, GS = require('mist.share'), require('mist.hotbar'), require('mist.gearsets')
    local function give(what, code) return function ()
        local ok, done = pcall(vana.system.set_clipboard, code())
        C.gave = ok and done and what .. ' is copied. Paste it anywhere.' or 'The clipboard couldn\'t be used.'
    end end
    local bars, sets = { kind = 'buttons', of = {} }, { kind = 'buttons', of = {} }
    local now = HB.current()
    if now then bars.of[1] = { 'The bar I use now', give('Your hotbar', function () return X.hotbar(HB.current()) end), id = 'share.bar' } end
    for _, s in ipairs(HB.setups()) do bars.of[#bars.of + 1] = { s.name, give('"' .. s.name .. '"', function () return X.hotbar(HB.saved(s.name)) end), id = 'share.bar.' .. s.name } end
    for _, s in ipairs(GS.mine().list) do sets.of[#sets.of + 1] = { s.name, give('"' .. s.name .. '"', function () return X.gear(GS.job(), s) end), id = 'share.set.' .. s.name } end
    local t = { note('Click one and its code is copied. Your name is not in it.'), note('Layout, skin and font', true), buttons({ 'My layout', give('Your layout', function () return X.layout(data) end), id = 'share.layout' }), note('Hotbar', true) }
    t[#t + 1] = #bars.of > 0 and bars or note('There is nothing on your hotbar yet.')
    t[#t + 1] = note('Gear sets of this job', true)
    t[#t + 1] = #sets.of > 0 and sets or note('None saved yet.')
    if C.gave then t[#t + 1] = note(C.gave, true) end
    return { { 'Give', t }, { 'Get', shared(data) } }
end
function fixed.home(data)
    return { { 'Pick a skin', { gallery(data, 5) }, wide = true },
        { 'What is on your screen', { note("Click a switch to turn a piece on or off, or its name for all of its options."), tiles(data), switch(data, 'all', 'scenes', 'Hide it all in cutscenes', 'The chat and questions stay. Talking to someone hides nothing.') }, wide = true },
        { 'Place and size', { percent(data, 'all', 'scale', 'Size of everything', 0.5, 2), move_buttons(data) }, wide = true } }
end
function fixed.skins(data)
    return { { 'Pick a skin', { gallery(data, 3, true) }, wide = true }, { 'Font', { letterings(data), percent(data, 'all', 'words', 'Text size', 0.8, 1.5, 'Only the words, everywhere. The chat window also has a size of its own.'), percent(data, 'all', 'outline', 'Text outline', 0, 1, 'The dark edge that keeps words readable on a bright background.') }, wide = true } }
end
function fixed.layout(data)
    local reset = C.sure and buttons({ 'Yes, reset', function () C.sure = nil; Y.reset(data) end, gold = true }, { 'No', function () C.sure = nil end }) or buttons({ 'Reset everything', function () C.sure = true end })
    reset.reclaim = true
    return { { 'Move and resize', { note('Drag a piece to move it, or one of its corners to make it bigger or smaller.'), move_buttons(data), switch(data, 'all', 'snap', 'Snap to a grid while moving') } },
        { 'Size', { percent(data, 'all', 'scale', 'Size of everything', 0.5, 2, 'Each piece also has a size of its own, on its page.') } },
        { 'About the FFXIV layout', { note('It puts every piece where FFXIV has it: party at the top left, two rows of hotbar at the bottom, slim HP, MP and TP bars under them. Made for the FFXIV style skin. Your own layout is kept, and one button brings it back.') } },
        { 'Start over', { note(C.sure and 'Put every piece and option back to how it first was? What you put on the hotbar stays.' or 'Puts every piece and option back to how it first was.', C.sure), reset } } }
end
function fixed.gearsets(data)
    local o, t = data.gearsets, {}
    for _, f in ipairs(require('mist.gearsets').mine().list) do t[#t + 1] = f.name end
    local out = { { 'Gear sets', { note('Save what you wear under a name and put all of it back on in one go. Each job has its own sets.'),
            buttons({ 'Open my gear sets', function () if C.sets then C.sets() end end, gold = true }), note('The Gear sets button on the equipment screen opens them too.'), buttons({ 'Give one to somebody else', function () C.go('share') end, id = 'gearsets.share' }) } },
        { 'In a macro or on the hotbar', { note('/mist set NAME puts one on. On the hotbar: right click a box, then Gear sets. Another weapon costs you your TP, as always.' .. (#t > 0 and '\nThis job\'s: ' .. table.concat(t, ', ') .. '.' or '')) } } }
    if data.autogear.seen then out[#out + 1] = { 'Auto-gear', { switch(o, 'gearsets', 'lock', 'Lock the slots of a set I put on', 'Otherwise auto-gear picks for them again in the next area. "Auto-gear\'s choice" on the page unlocks them all.') } } end
    return out
end
function fixed.outfits(data)
    local o, t = data.outfits, {}
    for _, f in ipairs(o.list) do t[#t + 1] = f.name end
    return { { 'Outfits', { note('How you look, whatever you wear. Your gear and its numbers stay as they are. It is the game\'s own Style Lock, so everyone sees it.'),
            buttons({ 'Open my outfits', function () if C.outfits then C.outfits() end end, gold = true }), note('The Outfits button on the equipment screen opens them too.') } },
        { 'Changing jobs', { switch(o, 'outfits', 'keep', 'Keep my outfit on', 'A job change takes every look off. This puts it back. A job with an outfit of its own gets that one either way.') } },
        { 'In a macro', { note('/mist outfit NAME puts one on, /mist outfit off shows your real gear.' .. (#t > 0 and '\nYours: ' .. table.concat(t, ', ') .. '.' or '')) } } }
end
local function keyrow(a, off)                      -- a name, its key, and a cross to take it away
    local SH, HB = require('mist.shortcuts'), require('mist.hotbar')
    local id = 'key.' .. a[1]
    return { kind = 'custom', id = id, find = a[2] .. ' key keyboard shortcut bind', h = function (_, k) return 44 * k end, draw = function (P, g, x, y, w)
        local k, key, ask = g.k, SH.data.keys[a[1]], SH.asking == a[1]
        local clash = not ask and key ~= '' and SH.taken[a[1]]
        L.text(g.dl, L.cut(a[2] .. (clash and ' (key in use)' or ''), 24 * k, w - 226 * k), x, y + 8 * k, 24 * k, clash and L.GOLD or L.WHITE, 0, false, 1, true)
        if P.button(id, ask and 'Press a key' or HB.label(key, true), x + w - 218 * k, y + 4 * k, 174 * k, 35 * k, ask, off) then if ask then SH.quiet() else SH.quiet(); SH.ask(a[1]) end end
        if P.button(id .. '.none', 'x', x + w - 38 * k, y + 4 * k, 38 * k, 35 * k, false, key == '') and key ~= '' then SH.quiet(); SH.set(a[1], ''); return true end
    end }
end
function fixed.keys(data)
    local SH = require('mist.shortcuts')
    SH.data = data
    local o, open, tab = data.aim, {}, {}
    open[1] = note('Click a key to change it. Works while the chat line is closed. The same key closes it again.')
    if SH.said then open[2] = note(SH.said, true) end
    open[#open + 1] = buttons({ 'Fill in C, I and M', SH.suggest, id = 'key.suggest', gold = true })
    for _, a in ipairs(SH.LIST) do open[#open + 1] = keyrow(a) end
    open[#open + 1] = { kind = 'choice', id = 'key.menukey', label = "The game's menu key", of = { { 'num', 'Numpad -' }, { 'minus', '-' } }, get = function () return data.keys.menukey end, set = function (v) data.keys.menukey = v end }
    open[#open + 1] = note('Mistglass presses it for you to open a menu. Try the other one if nothing opens (the - beside 0 only works if your hotbar doesn\'t use it).')
    local function order(p) local t = {}; for _, q in ipairs(SH.KINDS) do
        t[#t + 1] = { kind = 'choice', id = 'aim.' .. p .. q[1], label = q[2], of = { { 1, '1' }, { 2, '2' }, { 3, '3' }, { 0, 'No' } }, get = function () return o[p .. q[1]] end, set = function (v) o[p .. q[1]] = v end } end return t end
    tab = { switch(o, 'aim', 'on', 'Tab picks targets my way', "Off: Tab is the game's own."), keyrow(SH.TAB[1], not o.on), keyrow(SH.TAB[2], not o.on), slide(o, 'aim', 'range', 'How far, in yalms', 5, 50),
        switch(o, 'aim', 'seen', 'Only what is on the screen', 'Your party is always included.'), switch(o, 'aim', 'mine', 'Enemies my party fights come first', 'Off: the nearest enemy comes first.'), switch(o, 'aim', 'others', 'Enemies other people are fighting too') }
    local usual, heal, jobs = order('n_'), order('h_'), {}
    table.insert(usual, 1, note('1 comes first, then 2, then 3. The nearest of each first.')); table.insert(heal, 1, note('For the jobs under "Healer jobs".'))
    heal[#heal + 1] = switch(o, 'aim', 'hurt', 'Whoever has the least HP first', 'Off: the nearest one first.')
    for i, j in ipairs(SH.HEALERS) do jobs[i] = switch(o, 'aim', 'job' .. j[1], j[2]) end
    return { { 'Open with a key', open }, { 'Tab', tab }, { 'Tab order', usual }, { 'Tab order for healers', heal }, { 'Healer jobs', jobs } }
end
function fixed.updates(data)
    return { { 'New versions', { note('You have Mistglass ' .. tostring(addon.version) .. '.'), switch(data.update, 'update', 'check', 'Tell me when a new version is out', 'Looks on GitHub once each time Mistglass loads. Nothing is installed until you say so.'),
        buttons({ 'Check for updates', function () C.check() end }, { "What's new", function () C.go('news') end, id = 'updates.news' }) } },
        { 'Good to know', { note('/mist opens and closes this window.\n/mist edit moves and resizes pieces.\n/mist help lists every command.') } } }
end
local function cards_of(data, id, sw, sh)            -- a piece's cards: where and how big first, always the same
    if id == 'rush' then return { { 'What it shows', { switch(data.rush, 'rush', 'on', 'Boss Rush and Dungeon banners', "On a server with the Boss Rush or Dungeons mod: the next fight and the way to it, what to do about a boss's tricks, and at the end what you earned.") }, wide = true },
        { 'Run summary', { switch(data.summary, 'summary', 'on', 'A summary after every run', 'How long it took, who fell, everyone\'s share of the damage and what you got. /mist summary shows the last one again.'),
            seconds(slide(data.summary, 'summary', 'stay', 'Closes by itself after', 0, 300), 'Never'), buttons({ 'Show the last one', function () if require('mist.summary').show() then C.open[1] = false else C.said = 'There was no run yet since you started the game.' end end, id = 'summary.show' }), C.said and note(C.said, true) or nil }, wide = true },
        { 'Narrator', { switch(data.voice, 'voice', 'on', 'A voice calls out what the boss does', 'Only with the Boss Rush and Dungeons mods, it was made for those two: what to do about a boss\'s tricks, and the names of its moves. The radio plays on.'),
            { kind = 'switch', id = 'voice.talk', label = 'Say the names of moves too', help = 'Off: only the warnings and the news of the fight.', get = function () return data.voice.talk ~= 'warnings' end, set = function (v) data.voice.talk = v and 'all' or 'warnings' end },
            percent(data.voice, 'voice', 'volume', 'Volume', 0, 1), voices(data.voice, 1, 5), voices(data.voice, 6, 10),
            buttons({ 'Hear a few lines', function () VO.data = data.voice; VO.test() end }) }, wide = true } } end
    local o, x, y, w, h = data[id], Y.box(data, id, sw, sh)
    local function at(axis, label, most) return { kind = 'slide', id = id .. '.' .. axis, label = label, lo = 0, hi = math.max(1, math.floor(most)), get = function () return math.floor((axis == 'x' and x or y) + 0.5) end,
        set = function (v) if axis == 'x' then Y.place(data, id, v, y, sw, sh) else Y.place(data, id, x, v, sw, sh) end end } end
    local m = 20 * sh / 1080
    local place = { 'Size and place', { percent(o, id, 'scale', 'Size', 0.4, 2.5), percent(o, id, 'alpha', 'Opacity', 0.1, 1),
        { kind = 'place', id = id .. '.place', label = 'Place', help = 'A corner, a side or the middle.', get = function () return o.ax, o.ay end, set = function (a, b) Y.place(data, id, m + a * (sw - w - 2 * m), m + b * (sh - h - 2 * m), sw, sh) end },
        at('x', 'Left / right', sw - w), at('y', 'Up / down', sh - h) } }
    local t = tab[id] and tab[id](o, data) or {}
    table.insert(t, t[1] and t[1].wide and 2 or 1, place)
    if id == 'party' then
        local e = { switch(data.prestige, 'prestige', 'stars', 'Prestige stars by my name', 'On a server with the Prestige add-on: a star for every few jobs you prestige. /mist prestige shows the page.') }
        if data.squad.seen then e[2] = switch(data.squad, 'squad', 'button', 'Squad in the main menu', "A Squad button at the end of the game's main menu. /mist squad opens the page too.", true) end
        t[#t + 1] = { 'Squad and prestige', e }
    end
    t[#t + 1] = { 'Start over', { { kind = 'buttons', reclaim = true, of = { { 'Reset this piece', function () Y.reset(data, id) end } } } } }
    return t
end
local function plain(t) for _, c in ipairs(t) do c.title, c.items = c[1], c[2] end return t end
local function sub_of(e) if e[4] then local s = C.sub[e[1]]; for _, id in ipairs(e[4]) do if id == s then return s end end return e[4][1] end end
function C.cards(data, sw, sh)
    local e = entry(C.page) or entry('home')
    return plain(e[4] and cards_of(data, sub_of(e), sw, sh) or fixed[e[1]](data))
end
function C.options(data, id) return plain(cards_of(data, id, 1920, 1080)) end      -- (what a share code may hold)
function C.search(data, sw, sh, words)
    local out, seen = {}, {}
    local function add(cards, title, page, sub)
        for _, c in ipairs(plain(cards)) do
            local head, hits = (title .. ' ' .. (c.title or '')):lower(), {}
            for _, i in ipairs(c.items) do
                local own = i.label or i.find
                if i.kind == 'buttons' then own = ''; for _, b in ipairs(i.of) do own = own .. ' ' .. b[1] end end
                if own and i.kind ~= 'note' then
                    local text, all, some = own:lower() .. ' ' .. (i.help or ''):lower(), true, false
                    for w in words:lower():gmatch('%S+') do local here = text:find(w, 1, true); some = some or here; all = all and (here or head:find(w, 1, true)) end
                    if all and (some or head:find(words:lower(), 1, true)) and not seen[i.id or own] then hits[#hits + 1] = i; seen[i.id or own] = true end
                end
            end
            if #hits > 0 then out[#out + 1] = { title = title .. (c.title and ': ' .. c.title or ''), items = hits, wide = c.wide, go = function () C.go(page, sub) end } end
        end
    end
    for _, g in ipairs(C.GROUPS) do for _, e in ipairs(g[2]) do
        if e[4] then for _, id in ipairs(e[4]) do add(cards_of(data, id, sw, sh), name(id), e[1], id) end elseif e[1] ~= 'home' then add(fixed[e[1]](data), e[2], e[1]) end
    end end
    if #out == 0 then out[1] = { title = 'Nothing found', wide = true, items = { note('Try another word, like "timer", "size" or "portrait".') } } end
    return out
end

-- (after the window is drawn: Windows' own file window stops the game until it's closed)
function C.file(data, save)
    if not C.wants_file then return end
    C.wants_file = nil
    local ok, pick, why = pcall(F.add)
    if not ok then pick, why = nil, tostring(pick) end
    if pick then
        local o = data.vitals
        o.picture, o.zoom, o.across, o.down, o.flip, F.note = pick, 1, 0.5, 0.5, false, 'Done.'
        save()
    elseif why then F.note = "That didn't work: " .. why .. '.' end
end

-- moving pieces: what they were like when it began, for Undo
local PLACE = { 'ax', 'ay', 'x', 'y', 'scale', 'width', 'height', 'follow' }
function C.moving(data, on)
    Y.edit, C.bar = on, nil
    if on then C.was_at = { scale = data.scale }; for _, id in ipairs(Y.order) do local t = {}; for _, k in ipairs(PLACE) do t[k] = data[id][k] end; C.was_at[id] = t end end
end
local function undo(data)
    if not C.was_at then return end
    data.scale = C.was_at.scale
    for _, id in ipairs(Y.order) do for k, v in pairs(C.was_at[id]) do data[id][k] = v end end
end

-- drawing ---------------------------------------------------------------------------------------------------------------------
local FLAGS = 1 + 2 + 4 + 8 + 16 + 32 + 128 + 256 + 65536 + 131072       -- (unlike our other mouse windows it comes to the front: it lies over them)
local function events(name, x, y, w, h, field)
    imgui.SetNextWindowPos({ x, y }, 1); imgui.SetNextWindowSize({ w, h }, 1)
    local mx, my = imgui.GetMousePos()
    mx, my = mx or -1, my or -1
    if not C.typing and not imgui.IsMouseDown(0) and mx >= x and mx < x + w and my >= y and my < y + h then pcall(function () imgui.SetNextWindowFocus() end) end
    imgui.PushStyleVar(ImGuiStyleVar_WindowPadding, { 0, 0 }); imgui.PushStyleColor(7, { 0, 0, 0, 0 }); imgui.PushStyleColor(0, { L.WHITE[1], L.WHITE[2], L.WHITE[3], 1 })
    local hover, click, wheel = false, false, 0
    if imgui.Begin(name, { true }, FLAGS) then
        local naming = C.typed_in == 'name'
        if naming then field = C.spot; if C.typing and not (field and field.seen) then C.typing = nil end end
        if field and C.typing then
            imgui.SetCursorScreenPos({ field[1], field[2] })
            if C.typing == 'new' then C.typing = 'wait'; imgui.SetKeyboardFocusHere() end
            imgui.PushItemWidth(field[3])
            local done = L.typed(naming and '##mistname' or '##mistfind', naming and C.name or C.find, naming and (C.long or 24) + 1 or 40)
            if done and naming then C.entered = true end
            imgui.PopItemWidth()
            if imgui.IsItemActive() then C.typing = 'live' elseif C.typing == 'live' then done = true end
            if done then C.typing = nil end
            imgui.SetCursorScreenPos({ x, y })
        end
        imgui.InvisibleButton('all', { w, h })
        hover = L.hovers(imgui.IsItemHovered(), x, y, w, h, mx, my, true)
        click = hover and imgui.IsMouseClicked(0) or false
        if hover then wheel = imgui.GetIO().MouseWheel or 0 end
    end
    imgui.End(); imgui.PopStyleColor(2); imgui.PopStyleVar(1)
    L.cover = { x, y, w, h }
    return hover, click, wheel, mx, my
end
local function typing() return C.typing and C.open[1] and not Y.edit end
local function leaving(key, down) if key == 0x01 and C.hello and not C.open[1] and not Y.edit then if down then C.bye = true end return true end end
function C.events()                                -- (what's typed in the search doesn't reach the game)
    vana.on('key_data', function (e) if e.down and (typing() or leaving(e.key, true)) then return true end end)
    vana.on('key_state', function (e) if typing() then pcall(function () local all = require('ffi').cast('uint8_t*', e.data_raw); for i = 0, 255 do all[i] = 0 end end) end end)
end
local function gold(a) local c = L.ink and L.ink(L.GOLD) or L.GOLD; return L.rgba(c[1], c[2], c[3], a) end      -- (ink on paper)
local function icon(dl, what, x, y, z, a)
    local c = gold(a)
    if what == 'note' then
        dl:AddCircleFilled({ x + z * 0.30, y + z * 0.78 }, z * 0.16, c, 14); dl:AddCircleFilled({ x + z * 0.78, y + z * 0.68 }, z * 0.16, c, 14)
        dl:AddRectFilled({ x + z * 0.38, y + z * 0.18 }, { x + z * 0.46, y + z * 0.78 }, c, 0); dl:AddRectFilled({ x + z * 0.86, y + z * 0.10 }, { x + z * 0.94, y + z * 0.68 }, c, 0)
        dl:AddLine({ x + z * 0.38, y + z * 0.22 }, { x + z * 0.94, y + z * 0.14 }, c, z * 0.13)
    elseif what == 'down' then
        dl:AddRectFilled({ x + z * 0.42, y + z * 0.10 }, { x + z * 0.58, y + z * 0.45 }, c, 0); dl:AddTriangleFilled({ x + z * 0.22, y + z * 0.42 }, { x + z * 0.78, y + z * 0.42 }, { x + z * 0.5, y + z * 0.72 }, c)
        dl:AddRectFilled({ x + z * 0.14, y + z * 0.82 }, { x + z * 0.86, y + z * 0.92 }, c, 0)
    else L.image(dl, what, x, y, z, z, a) end
end
local function cross(id, x, y, z)
    local g = P.g
    local over = P.over(id, x, y, z, z)
    L.well(g.dl, x, y, z, z, over, over and 0.9 or 0.5, 6 * g.k); P.edge(x, y, z, z, over, over and 1 or 0.6, 6 * g.k)
    local a, c = z * 0.3, gold(1)
    g.dl:AddLine({ x + a, y + a }, { x + z - a, y + z - a }, c, 2.5 * g.k); g.dl:AddLine({ x + z - a, y + a }, { x + a, y + z - a }, c, 2.5 * g.k)
    return over and g.click
end
local function framed(dl, x, y, w, h, k)
    L.shadow(dl, x, y, w, h, k); L.frame(dl, 'glass/frame', x, y, w, h, 0.155, 0.16, 46 * k, 0.078, 0.98)
end
-- the bar while pieces are moved
local function moving_bar(data, sw, sh)
    local dl, k = imgui.GetForegroundDrawList(), math.min(sh / 1080, sw / 1000)
    local w, h = 760 * k, 178 * k
    local at = C.bar or { (sw - w) / 2, sh * 0.42 - h / 2 }
    local x, y = math.max(0, math.min(sw - w, at[1])), math.max(0, math.min(sh - h, at[2]))
    local hover, click, _, mx, my = events('Mistglass moving', x, y, w, h)
    P.begin(dl, k, hover, click, mx, my); P.dark = true
    if P.drag == 'bar' and C.hold then x, y = math.max(0, math.min(sw - w, mx - C.hold[1])), math.max(0, math.min(sh - h, my - C.hold[2])); C.bar = { x, y } end
    dl:AddRectFilled({ x, y }, { x + w, y + h }, L.rgba(L.edge[1], L.edge[2], L.edge[3], 0.94), 10 * k); P.edge(x, y, w, h, true, 0.9, 10 * k)
    if L.laid then L.laid('glass/gauge_fill', x, y, w, h, 1) end
    L.text(dl, 'Move everything', x + 24 * k, y + 14 * k, 30 * k, L.GOLD, 0, false, 1, true)
    L.text(dl, 'Drag a piece to move it, a corner to resize it. The mouse wheel resizes too.', x + 24 * k, y + 50 * k, 21 * k, L.WHITE, 0, false, 1, true)
    L.text(dl, 'Size of everything', x + 24 * k, y + 84 * k, 22 * k, L.WHITE, 0, false, 1, true)
    local changed = false
    local new = P.slider('bar.scale', x + 220 * k, y + 98 * k, 420 * k, data.scale * 100, 50, 200)
    if new then new = math.floor(new + 0.5) / 100; if new ~= data.scale then data.scale = new; changed = true end end
    L.text(dl, ('%d%%'):format(data.scale * 100 + 0.5), x + w - 24 * k, y + 84 * k, 22 * k, L.SOFT, 1, false, 1, true)
    local by = y + 126 * k
    local over = P.over('bar.snap', x + 20 * k, by, 200 * k, 38 * k)
    L.text(dl, 'Snap to a grid', x + 24 * k, by + 6 * k, 22 * k, over and L.GOLD or L.WHITE, 0, false, 1, true); P.switch(x + 168 * k, by + 6 * k, data.snap, over)
    if over and click then data.snap = not data.snap; changed = true end
    if P.button('bar.undo', 'Undo', x + w - 312 * k, by, 130 * k, 38 * k) then undo(data); changed = true end
    if P.button('bar.done', 'Done', x + w - 168 * k, by, 144 * k, 38 * k, true) then C.moving(data, false) end
    if click and not P.drag then local any; for _, r in pairs(P.hits) do any = any or mx >= r[1] and mx < r[1] + r[3] and my >= r[2] and my < r[2] + r[4] end; if not any then P.drag, C.hold = 'bar', { mx - x, my - y } end end
    return changed
end
C.W, C.H = 1200, 860
local function window(data, sw, sh)
    local dl, k = imgui.GetBackgroundDrawList(), math.min(sh / 1080, sw * 0.94 / C.W, sh * 0.90 / C.H)
    local w, h = C.W * k, C.H * k
    C.unit = k
    local at = C.at or { (sw - w) / 2, (sh - h) / 2 }
    local x, y = math.max(0, math.min(sw - w, at[1])), math.max(0, math.min(sh - h, at[2]))
    if P.drag == 'window' and C.hold and imgui.IsMouseDown(0) then
        local mx, my = imgui.GetMousePos()
        x, y = math.max(0, math.min(sw - w, mx - C.hold[1])), math.max(0, math.min(sh - h, my - C.hold[2])); C.at = { x, y }
    end
    local sx, sy, side = x + 26 * k, y + 92 * k, 238 * k
    local hover, click, wheel, mx, my = events('Mistglass settings', x, y, w, h, { sx + 34 * k, sy + 20 * k - 12, side - 44 * k })
    P.begin(dl, k, hover, click, mx, my); P.dark = nil
    framed(dl, x, y, w, h, k)
    -- the top: its name, moving, closing; pulled by it, the window moves
    L.image(dl, 'markers/gem_ally', x + 30 * k, y + 27 * k, 32 * k, 32 * k, 1)
    L.text(dl, 'Mistglass', x + 72 * k, y + 22 * k, 38 * k, L.GOLD)
    local mw = P.width('Move everything')
    if P.button('move', 'Move everything', x + w - 84 * k - mw, y + 24 * k, mw, 40 * k, true) then C.moving(data, true) end
    if cross('close', x + w - 68 * k, y + 24 * k, 40 * k) then C.open[1] = false end
    if click and not P.drag and my < y + 76 * k and mx < x + w - 90 * k - mw then P.drag, C.hold = 'window', { mx - x, my - y } end
    local line = L.tone(1.25)
    dl:AddRectFilled({ x + 20 * k, y + 76 * k }, { x + w - 20 * k, y + 77.5 * k }, L.rgba(line[1], line[2], line[3], 0.8), 0)
    dl:AddRectFilled({ sx + side + 14 * k, y + 88 * k }, { sx + side + 15.5 * k, y + h - 26 * k }, L.rgba(line[1], line[2], line[3], 0.6), 0)
    -- the left: search, and the pages
    local over = P.over('find', sx, sy, side, 40 * k)
    local seeking = C.typing and C.typed_in ~= 'name'
    L.well(dl, sx, sy, side, 40 * k, false, 0.7, 7 * k); P.edge(sx, sy, side, 40 * k, seeking or over, seeking and 1 or 0.6)
    L.image(dl, 'menu/search', sx + 7 * k, sy + 9 * k, 22 * k, 22 * k, 0.9)
    local empty = not C.find[1]:find('%S')
    if not seeking then L.text(dl, L.cut(empty and 'Search settings' or C.find[1], 22 * k, side - 80 * k), sx + 36 * k, sy + 7 * k, 22 * k, empty and L.SOFT or L.WHITE, 0, false, 1, true) end
    if not empty and cross('clear', sx + side - 34 * k, sy + 7 * k, 26 * k) then C.find[1], C.typing = '', nil
    elseif over and click and not seeking then C.typing, C.typed_in = 'new', nil end
    if C.found ~= C.find[1] then C.found = C.find[1]; P.scroll = 0 end
    local ly, pages = sy + 48 * k, 0
    for _, g in ipairs(C.GROUPS) do pages = pages + #g[2] end
    local step = math.min(39 * k, (y + h - 28 * k - ly - #C.GROUPS * 31 * k) / pages)          -- (however many there are, they stay inside)
    local rh = step - 3 * k
    for _, g in ipairs(C.GROUPS) do
        L.text(dl, g[1]:upper(), sx + 4 * k, ly + 4 * k, 17 * k, L.SOFT, 0, false, 1, true); ly = ly + 25 * k
        for _, e in ipairs(g[2]) do
            local on, hot = empty and C.page == e[1], P.over('page.' .. e[1], sx, ly, side, rh)
            if on or hot then L.well(dl, sx, ly, side, rh, on, on and 0.8 or 0.5, 7 * k); P.edge(sx, ly, side, rh, true, on and 0.95 or 0.4) end
            icon(dl, e[3], sx + 10 * k, ly + rh / 2 - 13 * k, 26 * k, on and 1 or 0.88)
            L.text(dl, e[2], sx + 46 * k, ly + rh / 2 - 13 * k, 23 * k, on and not L.ink and L.GOLD or L.WHITE, 0, false, 1, true)
            if hot and click then C.go(e[1]); C.sure, C.said = nil, nil end
            ly = ly + step
        end
        ly = ly + 6 * k
    end
    -- the right: the page's name and its pieces, then its cards
    local px, py, pw = sx + side + 32 * k, y + 90 * k, w - side - 92 * k
    local e, changed = entry(C.page), false
    empty = not C.find[1]:find('%S')
    local sub = empty and e[4] and sub_of(e)
    if sub then
        if #e[4] > 1 then
            local bx = px
            for _, id in ipairs(e[4]) do
                local bw = P.width(name(id))
                if P.button('sub.' .. id, name(id), bx, py, bw, 38 * k, id == sub) and id ~= sub then C.sub[C.page], P.scroll = id, 0; sub = id end
                bx = bx + bw + 8 * k
            end
            py = py + 48 * k
        end
        local o = data[sub]
        local tw = L.text(dl, name(sub), px, py, 34 * k, L.GOLD)
        local on = P.over('show.' .. sub, px + tw + 14 * k, py + 2 * k, 60 * k, 34 * k)
        P.switch(px + tw + 18 * k, py + 7 * k, o.on, on)
        if on and click then o.on = not o.on; changed = 'reclaim' end
        L.text(dl, SAYS[sub], px + tw + 86 * k, py + 9 * k, 21 * k, L.SOFT, 0, false, 1, true)
        if not o.on then L.text(dl, 'Off', px + pw, py + 9 * k, 21 * k, L.GOLD, 1, false, 1, true) end
        py = py + 48 * k
    else
        L.text(dl, empty and e[2] or 'Found: ' .. C.find[1], px, py, 34 * k, L.GOLD); py = py + 48 * k
    end
    if wheel ~= 0 then P.scroll = P.scroll - wheel * 70 * k end
    local cards = empty and C.cards(data, sw, sh) or C.search(data, sw, sh, C.find[1])
    local hit = P.page(cards, px, py, pw, y + h - 30 * k - py)
    return changed or hit
end
-- the first time: a skin, a layout and the hotbar, in one window. data.welcome is 'new' until it's closed
local function welcome(data, sw, sh)
    local dl, k = imgui.GetBackgroundDrawList(), math.min(sh / 1080, sw * 0.94 / 1000, sh * 0.92 / 860)
    local w, h = 1000 * k, 770 * k
    local x, y = (sw - w) / 2, (sh - h) / 2
    local hover, click, _, mx, my = events('Mistglass welcome', x, y, w, h)
    P.begin(dl, k, hover, click, mx, my); P.dark = nil
    framed(dl, x, y, w, h, k)
    L.text(dl, 'Welcome to Mistglass', x + w / 2, y + 24 * k, 40 * k, L.GOLD, 0.5)
    L.text(dl, 'Three quick choices. You can change all of them later: type /mist', x + w / 2, y + 70 * k, 23 * k, L.SOFT, 0.5, false, 1, true)
    local b, cb, xiv = data.hotbar, data.crossbar, data.before ~= nil
    local hit = P.page(plain({ { '1. Pick a skin', { gallery(data, 5) }, wide = true },
        { '2. Where things go', { { kind = 'buttons', of = { { 'Mistglass', function () Y.back(data) end, id = 'hello.own', gold = not xiv }, { 'Like FFXIV', function () if not xiv then Y.xiv(data) end end, id = 'hello.xiv', gold = xiv } } }, note('Move and resize anything later with /mist edit.') } },
        { '3. How you play', { { kind = 'buttons', of = { { 'Controller', function () b.on, cb.on = false, true end, id = 'hello.pad', gold = not b.on }, { 'Keyboard and mouse', function () b.on, cb.on = true, false end, id = 'hello.keys', gold = b.on } } }, note('Each has a hotbar of its own. Controller: hold L2 or R2 and press a button. Mouse: right click a box.') } } }), x + 34 * k, y + 108 * k, w - 68 * k, h - 190 * k)
    if P.button('hello.done', 'Start playing', x + w / 2 - 130 * k, y + h - 70 * k, 260 * k, 44 * k, true) then C.bye = true end
    L.text(dl, 'or press Escape', x + w / 2 + 146 * k, y + h - 60 * k, 20 * k, L.SOFT, 0, false, 1, true)
    return hit and 'reclaim'
end
function C.draw(data, sw, sh, save, claim)
    local shown = C.open[1] or Y.edit
    L.cover = nil
    if C.hello and (shown or C.bye) then C.hello, C.bye, data.welcome = nil, nil, ''; save() end       -- (/mist or /mist edit: they found their way)
    if C.hello then
        local a = L.a; L.a = 1
        local ok, hit = pcall(welcome, data, sw, sh)
        L.a = a
        if not ok then C.hello, data.welcome = nil, ''; save(); error(hit, 0) end
        if hit then claim(); save() end
        return
    end
    if not shown then
        if C.was then C.was, C.typing, C.sure, P.drag = nil, nil, nil, nil; F.drop(); if C.dirty then C.dirty = nil; save() end end
        return
    end
    C.was = true
    if Y.edit and not C.was_at then C.moving(data, true) elseif not Y.edit then C.was_at = nil end
    local a = L.a; L.a = 1
    local ok, hit = pcall(Y.edit and moving_bar or window, data, sw, sh)
    L.a = a
    if not ok then C.open[1], Y.edit = false, false; error(hit, 0) end
    if hit == 'reclaim' then claim() end
    if hit then C.dirty = true end
    if C.dirty and not P.drag then C.dirty = nil; save() end      -- (once, as a slider is let go)
end
return C
