-- Ex gear for your own squad mate (XI: Forever Offline). The game's trade window never offers an Ex item to a player character,
-- and the newer squad mates are player characters. That server does take Ex gear for your own squad mate, so the offer is sent
-- for you when you choose it, and the server decides. What it can't take is grey, with the reason. In a trade with anyone else
-- nothing here does anything.
local L, Z, SQ = require('mist.lib'), require('mist.slots'), require('mist.squad')
local G = { on = false, seen = false }
local WAIT, KEPT = 2.5, 6                                         -- (seconds: for the server's answer; a reason stays this long)
local CIPHER_FIRST, CIPHER_LAST = 10112, 10193
local function u16(s, at) return (s:byte(at + 1) or 0) + (s:byte(at + 2) or 0) * 256 end
local function u32(s, at) return u16(s, at) + u16(s, at + 2) * 65536 end
local function le(n, size) local t = {}; for i = 1, size do t[i] = string.char(n % 256); n = math.floor(n / 256) end return table.concat(t) end
local function log(s) pcall(vana.log, 'mistglass give: ' .. s) end
local function over() G.with, G.on, G.row, G.wait, G.note, G.chosen, Z.mine = nil, false, nil, nil, nil, nil, {} end
over()
function G.packet_in(e)
    local d = e.data
    if type(d) ~= 'string' then return end
    if e.id == 0x022 and #d >= 12 then                            -- 0 begins; 2 and 3: an OK and an OK taken back; the rest end it
        local kind = u32(d, 8)
        if kind == 0 then over(); G.with = u32(d, 4) elseif kind ~= 2 and kind ~= 3 then over() end
    elseif e.id == 0x025 and #d >= 12 and G.with then             -- one of your own places, as the server has it
        local n, id, slot = u32(d, 4), u16(d, 8), d:byte(11)
        if slot < 1 or slot > 8 then return end
        local w = G.wait
        if w and w.slot == slot then
            G.wait = nil
            if n > 0 and id == w.id then
                Z.mine[slot], Z.ids.trade[slot] = { id = id, index = w.index }, id
                log(('item %d is in place %d'):format(id, slot))
                if G.focused then L.press('inventor', nil, 'cancel') end      -- (back to the slots, as after any other item)
                return
            end
            log(('item %d was not taken'):format(w.id))
            G.note = { id = w.id, at = os.clock(), text = 'Not taken: your squad may have it already. If not, try Bag in the Squads menu.' }
        end
        if Z.mine[slot] and (n == 0 or id ~= Z.mine[slot].id) then Z.mine[slot] = nil; if n == 0 then Z.ids.trade[slot] = nil end end
    end
end
function G.packet_out(e) if e.id == 0x034 and not e.injected then G.chosen = nil end end      -- (the game took it after all)
-- the squad mate you trade with, as the server's own list of your squad names them
function G.mate() return G.with and SQ.recs and SQ.recs[G.with] or nil end
-- 'give', 'no' or nil (an ordinary item: the game's business), and why
function G.says(id)
    local i = id and L.itemdata(id, true)
    if not i then return end
    local ex
    for _, f in ipairs(i.flag_names or {}) do if f == 'ex' then ex = true end end
    if not ex then return end
    if G.note and G.note.id == id and os.clock() - G.note.at < KEPT then return 'no', G.note.text end
    if G.wait and G.wait.id == id then return 'give', 'Asking the server...' end
    if i.category == 'armor' or i.category == 'weapon' then return 'give', 'Ex gear: your own squad mate can take it.' end
    if i.category == 'usable' then return 'give', 'Ex: the server decides if a squad mate can take it.' end
    if id >= CIPHER_FIRST and id <= CIPHER_LAST then return 'no', 'This kind of squad mate can\'t use a Cipher. Only Classic ones can wear its look.' end
    return 'no', 'Ex: this can\'t be traded.'
end
-- where it is in your bag: not worn, not locked, not in your bazaar, and not in this trade already
local function place(id)
    local ok, bag = pcall(vana.game.container, 0)
    local oke, worn = pcall(vana.game.equipment)
    local used, best = {}, nil
    for _, s in pairs(oke and type(worn) == 'table' and worn or {}) do if type(s) == 'table' and (s.container or 0) == 0 and (s.index or 0) > 0 then used[s.index] = true end end
    for _, m in pairs(Z.mine) do used[m.index] = true end
    for i, e in pairs(ok and type(bag) == 'table' and bag or {}) do
        if type(i) == 'number' and i > 0 and i < 256 and type(e) == 'table' and e.id == id and (e.flags or 0) == 0 and (e.price or 0) == 0 and not used[i] and (not best or i < best) then best = i end
    end
    return best
end
function G.take()
    local r = G.row
    if not (G.on and r) or G.wait then return end
    local kind = G.says(r.id)
    if kind ~= 'give' then return end
    local index = place(r.id)
    if not index then G.note = { id = r.id, at = os.clock(), text = 'You are wearing it, or it is in use.' }; return end
    local slot = G.slot
    if not slot then for n = 8, 1, -1 do if not Z.ids.trade[n] then slot = n end end end
    if not slot then G.note = { id = r.id, at = os.clock(), text = 'The trade is full.' }; return end
    G.wait = { id = r.id, index = index, slot = slot, at = os.clock() }
    log(('item %d from bag place %d to trade place %d'):format(r.id, index, slot))
    if not pcall(vana.packets.inject, false, 0x034, '\0\0\0\0' .. le(1, 4) .. le(r.id, 2) .. string.char(index, slot)) then
        G.wait = nil; G.note = { id = r.id, at = os.clock(), text = 'It could not be sent.' }
    end
end
-- each frame, with the windows that are up (panes.lua) and how a row's item is found there
function G.read(up, off)
    local t, b = up.trade and up.trade.w, up.inventor and up.inventor.w
    if off or not G.with then G.on, G.row, G.focused = false, nil, false; return end
    if t and not SQ.answered and G.seen and G.asked ~= G.with then G.asked = G.with; SQ.ask_panel() end       -- (only on a server known to have squads)
    if t and G.asked == G.with then SQ.pump() end
    G.on = t ~= nil and b ~= nil and G.mate() ~= nil
    G.focused = G.on and b.focused or false
    local now = os.clock()
    if G.wait and now - G.wait.at > WAIT then log('no answer'); G.note = { id = G.wait.id, at = now, text = 'The server did not answer.' }; G.wait = nil end
    if not G.focused then G.row, G.chosen = nil, nil; return end
    G.slot = t.cursor and t.cursor >= 1 and t.cursor <= 8 and t.cursor or nil
    local id = Z.row_item(b, b.cursor)
    if not (id and G.says(id)) then G.row = nil
    elseif not G.row or G.row.id ~= id or G.row.cursor ~= b.cursor then G.row = { id = id, cursor = b.cursor, at = now } end
    if G.chosen and now - G.chosen > 0.5 then G.chosen = nil; G.take() end
end
-- a click on a row: true when it's ours
function G.click(row)
    if not G.focused then return false end
    local b = G.bag and G.bag()
    local id = b and Z.row_item(b, row.id)
    if not (id and G.says(id)) then return false end
    G.row = { id = id, cursor = row.id, at = os.clock() }; G.take()
    return true
end
function G.events()
    vana.on('packet_in', G.packet_in); vana.on('packet_out', G.packet_out)
    -- (Confirm is ours only while the cursor stands on an Ex item in a trade with a squad mate; held over from the slots it doesn't count)
    require('mist.keys').new(function () return G.focused and G.row ~= nil end, function () if G.row and os.clock() - G.row.at > 0.1 then G.take() end end, { select = true })
    pcall(vana.gameui.on, 'inventor', 'select', function () if G.focused and G.row then G.chosen = os.clock() end end)      -- (chosen in a way we don't hear)
end
return G
