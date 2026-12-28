-- The settings window: /mist, or Config > Mistglass in the game's own menu.
local imgui, Y, chat = require('imgui'), require('mist.layout'), require('mist.chat')
local L, F, K = require('mist.lib'), require('mist.portrait'), require('mist.skins')
local C = { open = { false } }
local tab, box = {}, {}

local COLORS = { [0] = { 0.95, 0.97, 1, 1 }, [2] = { 0.04, 0.13, 0.25, 0.95 }, [5] = { 0.45, 0.78, 0.90, 0.85 }, [7] = { 0.08, 0.26, 0.40, 1 },
    [8] = { 0.13, 0.38, 0.54, 1 }, [9] = { 0.16, 0.45, 0.62, 1 }, [10] = { 0.06, 0.22, 0.36, 1 }, [11] = { 0.10, 0.34, 0.50, 1 },
    [21] = { 0.11, 0.36, 0.52, 1 }, [22] = { 0.18, 0.50, 0.68, 1 }, [23] = { 0.80, 0.60, 0.20, 1 } }

local function toggle(o, key, label, help)
    box[1] = o[key]
    local hit = imgui.Checkbox(label .. '##' .. key, box)
    if hit then o[key] = box[1] end
    if help and imgui.IsItemHovered() then imgui.SetTooltip(help) end
    return hit
end
local function slide(o, key, label, lo, hi, whole, percent)
    box[1] = percent and o[key] * 100 or o[key]
    local hit
    if whole or percent then
        box[1] = math.floor(box[1] + 0.5)
        hit = imgui.SliderInt(label .. '##' .. key, box, percent and lo * 100 or lo, percent and hi * 100 or hi, percent and '%d%%' or '%d')
    else hit = imgui.SliderFloat(label .. '##' .. key, box, lo, hi) end
    if hit then o[key] = math.max(lo, math.min(hi, percent and box[1] / 100 or box[1])) end
    return hit
end

function tab.party(o)
    local c = slide(o, 'icons', 'Status icons per member', 0, 12, true)
    c = slide(o, 'plain', 'Bar darkness', 0, 1, false, true) or c
    c = toggle(o, 'tp', 'Show the TP bars') or c
    c = toggle(o, 'gauges', 'Show HP and MP lines') or c
    c = toggle(o, 'frame', 'Metal frame around the party') or c
    c = toggle(o, 'gambit', 'Gold G on squad members') or c
    return toggle(o, 'grow_up', 'Small parties sit at the bottom', 'Off: they sit at the top of the space.') or c
end
function tab.target(o)
    local c = toggle(o, 'distance', 'Show distance')
    return toggle(o, 'percent', 'Show HP percent') or c
end
function tab.status(o)
    local c = slide(o, 'per_row', 'Icons per row', 4, 32, true)
    c = toggle(o, 'timers', 'Show time left') or c
    return toggle(o, 'right', 'Line up on the right') or c
end
function tab.map(o, data)
    imgui.TextUnformatted("Mistglass's own maps (off: the game's, map packs included)")
    local ours = { small = not o.real, big = data.menu.atlas }
    local c = toggle(ours, 'small', 'On the minimap', 'Our engraved maps.')
    imgui.SameLine()
    c = toggle(ours, 'big', 'For the full map', 'With zoom, and people on it. Wide Scan and markers open the usual map. Needs the Command menu piece on.') or c
    if c then o.real, data.menu.atlas = not ours.small, ours.big end
    imgui.Separator()
    c = slide(o, 'range', 'Yalms shown (smaller is closer)', 30, 400, true) or c
    c = toggle(o, 'enemies', 'Show enemies') or c
    c = toggle(o, 'allies', 'Show party members') or c
    c = toggle(o, 'cone', 'Show the way you face') or c
    c = toggle(o, 'round', 'Round, in a metal ring', 'Off: the map fades out at its edges, like FF12.') or c
    c = toggle(o, 'zone', 'Show the zone name') or c
    c = toggle(o, 'place', 'Show your map square', 'Like (G-8), the same as <pos> gives.') or c
    c = toggle(o, 'clock', "Show Vana'diel's day and time") or c
    c = toggle(o, 'weather', 'Show the weather') or c
    return toggle(o, 'pc_time', 'Show your own time too', "Your computer's clock.") or c
end
function tab.menu(o)
    local c = slide(o, 'glass', 'Glass strength', 0, 1, false, true)
    c = toggle(o, 'header', 'Show the title') or c
    c = toggle(o, 'icons', 'Show an icon for each command') or c
    c = toggle(o, 'lists', 'Magic, Abilities, Items and Trust open beside it', "Off: the game's own windows open.") or c
    c = toggle(o, 'equip', 'Equipment screen with your character', "Off: the game's own Equipment window.") or c
    c = toggle(o, 'map', 'Glass frame around the big map', "It shows the maps your game has. Mistglass's own maps are on the Minimap tab.") or c
    c = toggle(o, 'auction', 'Mistglass auction house', 'Search, past prices, bidding and selling in one window. Opens at a counter, or with /mist ah.') or c
    c = toggle(o, 'panes', 'Items, Status pages, quests and the rest in glass', "Off: they stay the game's own.") or c
    c = toggle(o, 'npc', 'Shops, trades, delivery and NPC choices in glass', "Off: they stay the game's own.") or c
    c = toggle(o, 'editor', 'Macro editor', "Off: the game's own macro window.") or c
    c = toggle(o, 'children', 'Config, Status and other sub-menus open beside it', "Off: they stay the game's own.") or c
    return toggle(o, 'mouse', 'Mouse: click a command') or c
end
function tab.cooldowns(o)
    local c = slide(o, 'rows', 'Most shown at once', 1, 12, true)
    c = toggle(o, 'abilities', 'Show abilities') or c
    c = toggle(o, 'spells', 'Show spells') or c
    c = toggle(o, 'trusts', 'Show Trust spells') or c
    c = slide(o, 'least', 'Leave out cooldowns under (seconds)', 0, 60, true) or c
    c = toggle(o, 'flash', 'Say "Ready" for a moment') or c
    return toggle(o, 'grow_up', 'Fill from the bottom up') or c
end
function tab.chain(o)
    imgui.TextUnformatted('Shows while a skillchain is open on your target.')
    local c = slide(o, 'rows', 'Most weapon skills shown', 0, 10, true)
    return toggle(o, 'burst', 'Show what to Magic Burst with') or c
end
function tab.foe(o)
    local c = toggle(o, 'traits', 'Show whether it attacks, how it notices you, and links')
    c = toggle(o, 'weak', 'Show what it is weak to') or c
    c = toggle(o, 'strong', 'Show what it resists') or c
    c = toggle(o, 'immune', 'Show what never works on it') or c
    c = toggle(o, 'numbers', 'Show how much, in percent') or c
    imgui.TextUnformatted(require('mist.foe').ever and "This replaces the MobDB add-on: you can turn that one off.\nKeep its folder, because the monster data is read from there."
        or "The monster data comes from the MobDB add-on's folder.\nIt has to be in your addons folder, but it doesn't have to be on.")
    return c
end
function tab.meter(o)
    imgui.TextUnformatted("Your party's damage. A pet's goes to its owner.\nPoison, Dia and other damage over time can't be seen by the game.")
    local c = slide(o, 'rows', 'Most people shown', 1, 18, true)
    c = toggle(o, 'each', 'Start over with each fight', 'Off: everything adds up until you press Start over.') or c
    c = toggle(o, 'total', "Show everybody's total") or c
    c = toggle(o, 'accuracy', 'Show how often they hit', 'Swings and shots only.') or c
    c = slide(o, 'stay', 'Hide after (seconds, 0 = never)', 0, 300, true) or c
    if imgui.Button('Start over') then require('mist.meter').reset() end
    return c
end
function tab.hate(o)
    if not require('mist.hate').on then imgui.TextUnformatted("This server doesn't tell the numbers, so only who the\nmonster last went for is shown.") end
    local c = slide(o, 'rows', 'Most people shown', 1, 8, true)
    c = slide(o, 'warn', 'Warn me when I am this close to the top', 0.5, 1, false, true) or c
    return toggle(o, 'numbers', 'Show the numbers behind it') or c
end
function tab.dyna(o)
    if not require('mist.dyna').known then imgui.TextUnformatted("Shows inside Dynamis, on a server that runs Mistglass's\nown server file for it.") end
    local c = toggle(o, 'list', 'List the monsters that add time')
    c = toggle(o, 'done', 'Keep the ones already down in the list') or c
    c = toggle(o, 'place', 'Show the map square they start at') or c
    return toggle(o, 'more', 'Show how much time can still be added') or c
end
local RD = require('mist.radio')
function tab.radio(o)
    if not RD.found then RD.find() end
    local c = slide(o, 'volume', 'Volume', 0, 1, false, true)
    c = toggle(o, 'auto', 'Start by itself when you log in') or c
    imgui.TextUnformatted("The game's own music is off while the radio plays.")
    for _, a in ipairs(vana.addons and vana.addons.loaded and vana.addons.loaded() or {}) do
        if a.name == 'vanasync' then imgui.TextUnformatted("VanaSync's own add-on is on too. Turn it off in the launcher\n(OPTIONS > Addons) and its browser window stays closed.") end
    end
    imgui.Separator()
    imgui.TextUnformatted(#RD.albums > 0 and 'Albums to shuffle' or 'No songs found.')
    for _, a in ipairs(RD.albums) do
        box[1] = o['album_' .. a.id] ~= false
        if imgui.Checkbox(('%s (%d)##%s'):format(a.name, a.n, a.id), box) then o['album_' .. a.id] = box[1]; c = true end
    end
    imgui.Separator()
    if imgui.Button('Look for songs again') then vana.fs.create_dir(RD.own()); RD.find() end
    imgui.TextUnformatted('The albums are VanaSync\'s. Your own MP3s: VanaCore\\settings\\addons\\mistglass\\music')
    return c
end
local listed = 0
function tab.vitals(o)
    local now, c = os.clock(), false
    if now - listed > 2 then listed = now; F.refresh() end          -- (pictures put in the folder show up by themselves)
    local all = { { '', 'Automatic: one of yours named after your character, or one that fits your race' } }
    for _, n in ipairs(F.mine()) do all[#all + 1] = { 'mine/' .. n, F.stem(n) } end
    for _, r in ipairs(F.READY) do all[#all + 1] = r end
    imgui.TextUnformatted('Pick a portrait')
    local z, u = 84 * C.unit, C.unit
    for i, r in ipairs(all) do
        if (i - 1) % 6 > 0 then imgui.SameLine() end
        local x, y = imgui.GetCursorScreenPos()
        local hit = imgui.InvisibleButton('pick' .. i, { z, z })
        local over, dl = imgui.IsItemHovered(), imgui.GetWindowDrawList()
        local on = o.picture == r[1]
        dl:AddRectFilled({ x, y }, { x + z, y + z }, L.rgba(0.02, 0.09, 0.17, 1), 0)
        local t, why = F.get('small' .. i, r[1] ~= '' and r[1] or F.which('', C.me, C.race), z)
        if t then
            local u0, v0, u1, v1 = F.crop(t, 1, 0.5, 0.5)
            dl:AddImage(t.ptr, { x + 2 * u, y + 2 * u }, { x + z - 2 * u, y + z - 2 * u }, { u0, v0 }, { u1, v1 }, L.rgba(1, 1, 1, (on or over) and 1 or 0.75))
        end
        if r[1] == '' then
            dl:AddRectFilled({ x + 2 * u, y + z - 24 * u }, { x + z - 2 * u, y + z - 2 * u }, L.rgba(0.02, 0.06, 0.13, 0.85), 0)
            L.text(dl, 'Auto', x + z / 2, y + z - 24 * u, 20 * u, L.WHITE, 0.5)
        end
        if on or over then dl:AddRect({ x, y }, { x + z, y + z }, on and L.rgba(1, 0.86, 0.45, 1) or L.rgba(0.5, 0.9, 1, 0.9), 0) end
        if over then imgui.SetTooltip(why and (r[2] .. ': ' .. why) or r[2]) end
        if hit and not on then o.picture, o.zoom, o.across, o.down, o.flip = r[1], 1, 0.5, 0.5, false; c = true end
    end
    if imgui.Button('Use my own picture...') then C.wants_file = true end
    if imgui.IsItemHovered() then imgui.SetTooltip('PNG, JPG or BMP from your computer. The game waits while the file window is open.\nThe picture is copied to your portraits folder and stays on your computer.') end
    imgui.SameLine(); imgui.TextUnformatted(F.note or 'PNG, JPG or BMP')
    imgui.TextUnformatted('Or put pictures in VanaCore\\settings\\addons\\mistglass\\portraits')
    imgui.Separator()
    c = slide(o, 'zoom', 'Zoom', 1, 4, false, true) or c
    c = slide(o, 'across', 'Picture left / right', 0, 1, false, true) or c
    c = slide(o, 'down', 'Picture up / down', 0, 1, false, true) or c
    c = toggle(o, 'flip', 'Face the other way') or c
    imgui.Separator()
    c = toggle(o, 'name', 'Show my name') or c
    c = toggle(o, 'job', 'Show my jobs and levels') or c
    c = toggle(o, 'most', 'Show the most HP and MP I can have') or c
    return toggle(o, 'gil', 'Show my gil') or c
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
function tab.cast() return false end
function tab.help() return false end
function tab.macros(o) return slide(o, 'glass', 'Glass strength', 0, 1, false, true) end
function tab.xp(o)
    local c = toggle(o, 'text', 'Show level, job and numbers')
    return toggle(o, 'rate', 'Show points an hour', 'From what you earned in the last half hour.') or c
end
function tab.chat(o)
    local c = slide(o, 'width', 'Width', 320, 1200, true)
    c = slide(o, 'height', 'Height', 140, 800, true) or c
    c = slide(o, 'size', 'Text size', 14, 40, true) or c
    c = slide(o, 'glass', 'Glass strength', 0, 1, false, true) or c
    c = slide(o, 'fade', 'Fade after (seconds, 0 = never)', 0, 60, true) or c
    c = slide(o, 'idle', 'Faded strength', 0, 1, false, true) or c
    c = toggle(o, 'tabs', 'Show tabs') or c
    c = toggle(o, 'trim', 'Metal corners') or c
    c = toggle(o, 'stamps', 'Show the time on each line') or c
    c = toggle(o, 'mouse', 'Mouse: wheel scrolls, click a tab', 'Off: clicks go through the chat to the game.') or c
    imgui.Separator()
    imgui.TextUnformatted('What each tab shows')
    for _, t in ipairs(chat.TABS) do
        if imgui.CollapsingHeader(t[2] .. ' tab') then
            for _, kind in ipairs(chat.KINDS) do c = toggle(o, t[1] .. '_' .. kind[1], kind[2]) or c end
        end
    end
    return c
end

function tab.loot(o)
    local c = slide(o, 'stay', 'Stays for (seconds)', 2, 15, true)
    c = slide(o, 'rows', 'Most at once', 1, 10, true) or c
    c = toggle(o, 'items', 'Items and key items') or c
    c = toggle(o, 'gil', 'Gil') or c
    c = toggle(o, 'marks', 'Relic Marks and Battle Marks', 'On a server that pays them: how many you earned, and how many you have now.') or c
    c = toggle(o, 'others', 'What others in my party get too') or c
    return toggle(o, 'grow_up', 'Newest at the bottom') or c
end
function tab.hotbar(o)
    imgui.TextUnformatted('Click a box to use it, right click to choose what it does,\ndrag one onto another to swap them. For keyboard and mouse.')
    local c = slide(o, 'bars', 'Bars of 12', 1, 3, true)
    c = slide(o, 'per_row', 'Boxes in a row', 1, 12, true) or c
    c = toggle(o, 'press', 'Use it with the keyboard', "The first bar has the keys 1 to =, the second Shift with them. Right click a box and pick Its key for another one.\nOnly boxes with something on them take a key, never while you type, and a key you've bound yourself stays yours.") or c
    c = toggle(o, 'keys', 'Show the keys') or c
    c = toggle(o, 'names', 'Show the names') or c
    c = toggle(o, 'tips', 'Say what it is under the mouse') or c
    c = toggle(o, 'per_job', 'Each job has its own', 'Off: one hotbar for every job.') or c
    return toggle(o, 'lock', 'Lock it', "Nothing on it can be changed or moved until you turn this off.") or c
end
function tab.bag(o)
    local c = toggle(o, 'grid', 'Show a square for each place')
    c = slide(o, 'warn', 'Turn yellow with this many places left', 0, 30, true) or c
    imgui.TextUnformatted('It turns red when it is full. Count these too:')
    c = toggle(o, 'satchel', 'Mog Satchel') or c
    c = toggle(o, 'sack', 'Mog Sack') or c
    return toggle(o, 'case', 'Mog Case') or c
end
function tab.chat2(o)
    local c = false
    imgui.TextUnformatted('Show in this window:')
    for i, p in ipairs({ { 'battle', 'Battle' }, { 'linkshell', 'Linkshell' }, { 'party', 'Party and tells' }, { 'tells', 'Tells' } }) do
        if i > 1 then imgui.SameLine() end
        if imgui.Button('Only ' .. p[2] .. '##split') then chat.split(o, p[1]); c = true end
    end
    for _, kind in ipairs(chat.KINDS) do c = toggle(o, 'show_' .. kind[1], kind[2]) or c end
    c = toggle(o, 'split', 'Take these out of the first window', "Only out of its All tab: the Battle, Linkshell and other tabs still have them, and so does the full log.") or c
    imgui.Separator()
    c = slide(o, 'width', 'Width', 320, 1200, true) or c
    c = slide(o, 'height', 'Height', 100, 800, true) or c
    c = slide(o, 'size', 'Text size', 14, 40, true) or c
    c = slide(o, 'glass', 'Glass strength', 0, 1, false, true) or c
    c = slide(o, 'fade', 'Fade after (seconds, 0 = never)', 0, 60, true) or c
    c = slide(o, 'idle', 'Faded strength', 0, 1, false, true) or c
    c = toggle(o, 'tabs', 'Show its name') or c
    c = toggle(o, 'trim', 'Metal corners') or c
    c = toggle(o, 'stamps', 'Show the time on each line') or c
    return toggle(o, 'mouse', 'Mouse: wheel scrolls', 'Off: clicks go through the chat to the game.') or c
end

function C.draw(data, sw, sh, save, claim)
    if not C.open[1] then if C.was then C.was = nil; F.drop() end return end
    C.was = true
    local u = sh / 1080
    C.unit = u
    for i, c in pairs(COLORS) do imgui.PushStyleColor(i, c) end
    imgui.PushStyleVar(ImGuiStyleVar_WindowRounding, 8); imgui.PushStyleVar(ImGuiStyleVar_FrameRounding, 5)
    imgui.SetNextWindowSize({ 560 * u, 520 * u }, 4); imgui.SetNextWindowPos({ sw / 2 - 280 * u, sh / 2 - 260 * u }, 4)
    if imgui.Begin('Mistglass settings', C.open, 32) then
        local changed, reclaim = false, false
        if imgui.Button(Y.edit and 'Done moving' or 'Move everything') then Y.edit = not Y.edit; changed = true end
        imgui.SameLine()
        imgui.TextUnformatted(Y.edit and 'Drag a box to move it, mouse wheel to resize.' or 'Drag pieces around the screen.')
        if imgui.BeginTabBar('pieces') then
            if imgui.BeginTabItem('General') then
                imgui.TextUnformatted('Skin: ' .. (K.names[data.skin] or 'Blue glass'))
                for i, id in ipairs(K.order) do
                    if i > 1 then imgui.SameLine() end
                    if imgui.Button((id == data.skin and '> ' or '') .. K.names[id] .. '##skin') then data.skin = id; changed = true end
                end
                imgui.Separator()
                changed = slide(data, 'scale', 'Size of everything', 0.5, 2, false, true) or changed
                changed = slide(data, 'outline', 'Text outline', 0, 1, false, true) or changed
                changed = toggle(data, 'snap', 'Snap to a grid while moving') or changed
                imgui.Separator()
                for _, id in ipairs(Y.order) do
                    imgui.PushID(id)
                    if toggle(data[id], 'on', Y.pieces[id].name) then changed, reclaim = true, true end
                    imgui.PopID()
                end
                imgui.Separator()
                changed = toggle(data.update, 'check', 'Tell me when a new version is out', 'Looks on GitHub once each time Mistglass loads. Nothing is installed until you say so.') or changed
                if imgui.Button('Check for updates') then C.check() end
                imgui.SameLine(); imgui.TextUnformatted('You have ' .. addon.version)
                imgui.Separator()
                changed = toggle(data.prestige, 'stars', 'Prestige stars by my name', 'On a server with the Prestige add-on: a star by your name for every few jobs you prestige. /mist prestige shows the page.') or changed
                changed = toggle(data.rush, 'on', 'Boss Rush banners', 'On a server with the Boss Rush add-on: the next boss, the blessing picked, what to do about a boss\'s tricks, and at the end the Relic Marks you earned, across the screen.') or changed
                if data.squad.seen and toggle(data.squad, 'button', 'Squad in the main menu', 'A Squad button at the end of the game\'s main menu. /mist squad opens the page too.') then changed, reclaim = true, true end
                imgui.Separator()
                if imgui.Button('Reset everything') then imgui.OpenPopup('sure') end
                if imgui.BeginPopup('sure') then
                    imgui.TextUnformatted('Put every piece and option back?')
                    if imgui.Button('Yes, reset') then Y.reset(data); changed, reclaim = true, true; imgui.CloseCurrentPopup() end
                    imgui.SameLine()
                    if imgui.Button('No') then imgui.CloseCurrentPopup() end
                    imgui.EndPopup()
                end
                imgui.EndTabItem()
            end
            for _, id in ipairs(Y.order) do
                if imgui.BeginTabItem(Y.pieces[id].name) then
                    imgui.PushID(id)
                    local o = data[id]
                    if toggle(o, 'on', 'Show') then changed, reclaim = true, true end
                    changed = slide(o, 'scale', 'Size', 0.4, 2.5, false, true) or changed
                    changed = slide(o, 'alpha', 'Opacity', 0.1, 1, false, true) or changed
                    local x, y, w, h = Y.box(data, id, sw, sh)
                    local at = { x = math.floor(x + 0.5), y = math.floor(y + 0.5) }
                    local a = slide(at, 'x', 'Left / right', 0, math.max(1, math.floor(sw - w)), true)
                    if slide(at, 'y', 'Up / down', 0, math.max(1, math.floor(sh - h)), true) or a then Y.place(data, id, at.x, at.y, sw, sh); changed = true end
                    imgui.Separator()
                    changed = tab[id](o, data) or changed
                    imgui.Separator()
                    if imgui.Button('Reset this piece') then Y.reset(data, id); changed, reclaim = true, true end
                    imgui.PopID()
                    imgui.EndTabItem()
                end
            end
            imgui.EndTabBar()
        end
        if reclaim then claim() end
        if changed then save() end
    end
    imgui.End()
    imgui.PopStyleVar(2)
    local n = 0
    for _ in pairs(COLORS) do n = n + 1 end
    imgui.PopStyleColor(n)
    if not C.open[1] then Y.edit = false; save() end
end
return C
