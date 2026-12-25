-- The settings window: /mist, or Config > Mistglass in the game's own menu.
local imgui, Y, chat = require('imgui'), require('mist.layout'), require('mist.chat')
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
function tab.map(o)
    local c = slide(o, 'range', 'Yalms shown (smaller is closer)', 30, 400, true)
    c = toggle(o, 'enemies', 'Show enemies') or c
    c = toggle(o, 'allies', 'Show party members') or c
    c = toggle(o, 'cone', 'Show the way you face') or c
    c = toggle(o, 'real', "The game's own maps", 'Map packs included. Off: our engraved ones.') or c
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
    c = toggle(o, 'map', 'Glass frame around the big map', 'It shows the maps your game has, map packs included.') or c
    c = toggle(o, 'auction', 'Mistglass auction house', 'Search, past prices, bidding and selling in one window. Opens at a counter, or with /mist ah.') or c
    c = toggle(o, 'atlas', "Mistglass's own maps instead", 'Our engraved maps, with zoom and people on them. Wide Scan and markers open the usual map.') or c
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

function C.draw(data, sw, sh, save, claim)
    if not C.open[1] then return end
    local u = sh / 1080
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
                    changed = tab[id](o) or changed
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
