-- Keys of your own: one press opens Equipment, Items, the map and so on, and Tab goes through who is near in the order you pick.
-- A game menu is opened as you would: the game's own menu key, then its row. So whatever Mistglass draws for that row opens too.
local ffi = require('ffi')
local B, L = require('mist.hotbar'), require('mist.lib')
local K = { bound = {}, taken = {} }
local RUN = '/mist onkey '
K.LIST = {                                         -- id, name, the main menu's page and row (or our own command), the key we suggest
    { 'equipment', 'Equipment', 1, 2, 'c' }, { 'items', 'Items', 1, 4, 'i' }, { 'map', 'Map', 1, 12, 'm' }, { 'magic', 'Magic', 1, 3 }, { 'abilities', 'Abilities', 1, 5 },
    { 'status', 'Status', 1, 1 }, { 'party', 'Party', 1, 6 }, { 'search', 'Search', 1, 8 }, { 'linkshell', 'Linkshell', 1, 9 }, { 'synthesis', 'Synthesis', 1, 10 },
    { 'missions', 'Missions', 2, 1 }, { 'quests', 'Quests', 2, 2 }, { 'keyitems', 'Key items', 2, 3 }, { 'macros', 'Macros', 2, 6 }, { 'config', 'Config', 2, 7 },
    { 'gearsets', 'Gear sets', '/mist sets' }, { 'outfits', 'Outfits', '/mist outfits' }, { 'settings', 'Mistglass settings', '/mist' },
}
K.TAB = { { 'next', 'Next target', nil, nil, 'tab' }, { 'back', 'The one before', nil, nil, '+tab' } }
local by = {}
for _, t in ipairs({ K.LIST, K.TAB }) do for _, a in ipairs(t) do by[a[1]] = a end end
function K.defaults() local t = { menukey = 'num' }; for id in pairs(by) do t[id] = '' end; t.next, t.back = 'tab', '+tab'; return t end

-- the keys themselves: VanaCore's binds, put on and taken off one by one -----------------------------------------------------------
local function spec_of(b) return (b.ctrl and '^' or '') .. (b.alt and '!' or '') .. (b.shift and '+' or '') .. (b.win and '@' or '') .. (b.apps and '#' or '') .. tostring(b.key):lower() end
function K.keys(free, tab)                         -- free: ours may work now; tab: the target keys too
    if not vana.binds or not K.data then return end
    local want, sig = {}, ''
    local function add(list) for _, a in ipairs(list) do local k = K.data.keys[a[1]]; if k ~= '' and not want['%' .. k] then want['%' .. k] = a[1]; sig = sig .. a[1] .. '=' .. k .. ' ' end end end
    if free then if tab then add(K.TAB) end add(K.LIST) end
    if sig == K.sig then return end
    K.sig = sig
    for spec, id in pairs(K.bound) do if want[spec] ~= id then pcall(vana.binds.remove, spec); K.bound[spec] = nil end end
    if not next(want) then return end
    local theirs, ok, list = {}, pcall(vana.binds.list)
    for _, b in ipairs(ok and type(list) == 'table' and list or {}) do
        if type(b.command) == 'string' and b.command:sub(1, #RUN) == RUN then
            local mine; for spec, id in pairs(K.bound) do mine = mine or b.command == RUN .. id end
            if not mine then pcall(vana.binds.remove, b) end                                          -- (left from before)
        elseif b.when ~= 'open' then theirs[spec_of(b)] = true end
    end
    for spec, id in pairs(want) do
        if not K.bound[spec] then
            K.taken[id] = nil
            local bare = spec:sub(2)
            if theirs[bare] or theirs[B.label(bare):lower()] then K.taken[id] = true                  -- (the player's own bind stays theirs)
            else
                local good, done, why = pcall(vana.binds.add, spec, RUN .. id)
                if good and done then K.bound[spec] = id else K.taken[id] = true; pcall(vana.log, ('mistglass keys: %s: %s'):format(spec, tostring(good and why or done))) end
            end
        end
    end
end
local NEVER = { escape = 1, ['return'] = 1, up = 1, down = 1, left = 1, right = 1, lbutton = 1, rbutton = 1 }      -- (the game's menus are worked with these)
function K.set(id, key)                            -- true, or what is wrong with it
    if NEVER[key] then return false, 'The game needs that key itself. Pick another one.' end
    if key ~= '' then for other in pairs(by) do if other ~= id and K.data.keys[other] == key then K.data.keys[other] = '' end end end      -- (one key, one thing)
    K.data.keys[id] = key; K.taken[id] = nil
    return true
end
function K.suggest() for _, a in ipairs(K.LIST) do if a[5] and K.data.keys[a[1]] == '' then K.set(a[1], a[5]) end end end
function K.ask(id)                                 -- "press a key"
    if not vana.binds or not vana.binds.capture_begin then K.said = 'This VanaCore has no key binds.'; return end
    pcall(vana.binds.capture_begin); K.asking, K.said = id, nil
end
function K.quiet() if K.asking then pcall(vana.binds.capture_end); K.asking = nil end end
function K.captured(save)
    if not K.asking then return end
    local ok, c = pcall(vana.binds.capture)
    if not ok or type(c) ~= 'table' then K.quiet(); return end
    if not (c.done or c.cancelled) then return end
    local id = K.asking
    K.quiet()
    if c.done and c.key then
        local good, why = K.set(id, spec_of(c))
        K.said = not good and why or nil
        if good then save() end
    end
end

-- opening a menu --------------------------------------------------------------------------------------------------------------------
local MENU = { num = { 0x6D, 0x4A }, minus = { 0xBD, 0x0C } }                                         -- the numpad's minus, the one beside 0
local user32
pcall(function ()
    pcall(ffi.cdef, 'void __stdcall keybd_event(unsigned char bVk, unsigned char bScan, unsigned long dwFlags, uintptr_t dwExtraInfo);')
    pcall(ffi.cdef, 'short __stdcall GetAsyncKeyState(int vKey);')
    user32 = ffi.load('user32')
end)
function K.tap(vk, scan) return user32 ~= nil and pcall(function () user32.keybd_event(vk, scan, 0, 0); user32.keybd_event(vk, scan, 2, 0) end) end
function K.held() for _, vk in ipairs({ 0x10, 0x11, 0x12, 0x5B, 0x5C }) do local ok, v = pcall(function () return user32.GetAsyncKeyState(vk) end); if ok and v < 0 then return true end end return false end
local function window(n) local ok, w = pcall(vana.gameui.window, n); return ok and w and not w.closing and w or nil end
local function front()                             -- the game's window that has the keys
    local ok, names = pcall(vana.gameui.windows)
    for _, n in ipairs(ok and type(names) == 'table' and names or {}) do local w = window(n); if w and w.focused then return w end end
end
local function target() local ok, t = pcall(vana.game.target); return ok and t or {} end
local function screen_of_ours() return require('mist.equip').open or require('mist.atlas').open or require('mist.list').open end
function K.go(id)
    local a = by[id]
    if not a then return false end
    if id == 'next' or id == 'back' then K.aim(id == 'back'); return true end
    if type(a[3]) == 'string' then vana.chat.run(a[3]); return true end
    local st = K.st
    if K.job or not st or not st.on or st.event or target().sub_cursor then return true end           -- (never over a shop, an NPC or a choice of target)
    local w = front()
    local main = w and (w.name == 'menuwind' or w.name == 'socialme')
    if target().menu_open and not main and not K.open and not (w and w.name == 'playermo') then return true end      -- (a window the player opened: left alone)
    K.job = { a = a, at = os.clock(), step = target().menu_open and (not main or screen_of_ours()) and 'close' or 'open', only = K.open == id }
    return true
end
local function stop(why) if why then K.tell(why) end K.job = nil end
function K.tick()
    local j, now, up = K.job, os.clock(), target().menu_open
    if up then K.shut = nil elseif not j then K.shut = K.shut or now; if now - K.shut > 0.3 then K.open = nil end end
    if not j then return end
    if K.st.event or not K.st.on or now - j.at > 4 then stop(); return end
    if now < (j.wait or 0) then return end
    if j.step == 'close' then
        if not up then
            for _, m in ipairs({ 'equip', 'atlas', 'list' }) do local o = require('mist.' .. m); if o.open then pcall(o.close, 'a key') end end      -- (they'd take the next menu for their own)
            K.open = nil; if j.only then stop() else j.step, j.wait = 'open', now + 0.15 end
            return
        end
        local w = front()
        if w then L.press(w.name, nil, 'cancel') end
        j.wait = now + 0.15
        return
    end
    local w = window('menuwind') or window('socialme')
    local both = window('socialme'); if both and both.focused then w = both end
    if not w or not w.focused then
        j.seen = nil
        if not j.tapped then
            if K.held() then return end                                                               -- (Ctrl still down: it would be another key)
            local m = MENU[K.data.keys.menukey] or MENU.num
            if not K.tap(m[1], m[2]) then stop("this PC doesn't let add-ons press a key, so menus can't be opened this way."); return end
            j.tapped = now
        elseif now - j.tapped > 1.5 then stop("the game's main menu didn't open. In /mist > Keys and Tab, try the other key under \"The game's menu key\".") end
        return
    end
    j.seen = j.seen or now
    if now - j.seen < 0.12 then return end                                                            -- (our own lists put themselves on its rows first)
    local row, page, one = j.a[4], j.a[3], false
    for _, r in ipairs(w.rows or {}) do if r.id == 27 then one = true end end
    if page == 2 and w.name == 'menuwind' and one then row = row + 15                                 -- (both pages in one list)
    elseif (page == 2) ~= (w.name == 'socialme') then
        if not j.turned then j.turned = true; L.press(w.name, nil, 'right') end
        j.seen = nil
        return
    end
    for _, r in ipairs(w.rows or {}) do if r.id == row and r.disabled then stop(j.a[2] .. " can't be opened right now."); return end end
    L.press(w.name, row); K.open = j.a[1]; stop()
end

-- Tab -------------------------------------------------------------------------------------------------------------------------------------
K.KINDS = { { 'foe', 'Enemies' }, { 'chest', 'Chests and caskets' }, { 'ally', 'My party' }, { 'npc', 'NPCs' }, { 'thing', 'Doors, points and ???' }, { 'player', 'Other players' } }
K.HEALERS = { { 3, 'White Mage' }, { 5, 'Red Mage' }, { 20, 'Scholar' }, { 10, 'Bard' }, { 19, 'Dancer' }, { 7, 'Paladin' }, { 15, 'Summoner' }, { 21, 'Geomancer' } }
function K.aims()                                  -- 1 first, 2 then, 3 last, 0 never; n_ for most jobs, h_ for healers
    return { on = false, range = 30, seen = true, others = false, mine = false, hurt = true, n_foe = 1, n_chest = 2, n_ally = 0, n_npc = 3, n_thing = 3, n_player = 0,
        h_foe = 2, h_chest = 3, h_ally = 1, h_npc = 0, h_thing = 0, h_player = 0, job3 = true, job5 = false, job20 = true, job10 = false, job19 = false, job7 = false, job15 = false, job21 = false }
end
function K.healing() local p = K.st and K.st.player; return p ~= nil and K.data.aim['job' .. tostring(p.main_job)] == true end
local function kind_of(e)
    if e.is_monster then return 'foe' elseif e.is_pc then return 'player' end
    local n, f = (e.name or ''):lower(), e.spawn_flags or 0
    if bit.band(f, 0x100) ~= 0 then return nil end                                                    -- (somebody's pet)
    for _, w in ipairs({ 'chest', 'coffer', 'casket', 'pyxis', 'crate', 'strongbox' }) do if n:find(w, 1, true) then return 'chest' end end
    if n == '???' or n:find(' point$') or e.type == 3 or bit.band(f, 0x20) ~= 0 then return 'thing' end
    return e.is_npc and 'npc' or nil
end
function K.near()                                  -- everybody Tab may go to, in its order
    local o, all, party, ids, me = K.data.aim, {}, {}, {}, nil
    local h, g = K.healing() and 'h_' or 'n_', vana.game
    for i, m in ipairs(K.st.party and K.st.party.members or {}) do
        if m.active then
            if m.id and m.id ~= 0 then ids[m.id] = true end
            if m.target_index and m.target_index ~= 0 then if i == 1 then me = m.target_index else party[m.target_index] = m end end
        end
    end
    local sw, sh = vana.ui.screen()
    local function shown(e)
        if not o.seen or not (vana.world and vana.world.to_screen) then return true end
        local mine = me and g.entity(me)
        local ok, x = pcall(function () return vana.world.to_screen(mine.x, mine.y, mine.z - 1) end)
        if not ok or not x then return true end                                                       -- (it doesn't know where the camera is)
        local good, ex, ey = pcall(vana.world.to_screen, e.x, e.y, e.z - 1)
        return good and ex ~= nil and ex >= 0 and ex <= sw and ey >= -sh * 0.2 and ey <= sh * 1.2
    end
    for i = 0, g.entity_count() - 1 do
        local e = i ~= me and g.entity(i)
        if e and e.valid_target and (e.name or '') ~= '' and (e.distance or 1e9) <= o.range * o.range then
            local m = party[i]
            local kind = m and 'ally' or kind_of(e)
            local tier = kind and o[h .. kind] or 0
            local ours = kind == 'foe' and (e.claim_id or 0) ~= 0 and ids[e.claim_id]
            if kind == 'foe' and ((e.hpp or 0) <= 0 or not o.others and (e.claim_id or 0) ~= 0 and not ours) then tier = 0 end
            if tier > 0 and (kind == 'ally' or shown(e)) then
                local rank = 0
                if kind == 'foe' and o.mine then rank = ours and 0 or 1
                elseif kind == 'ally' and o.hurt then local hp = m.hpp or e.hpp or 100; rank = hp <= 0 and 101 or hp end      -- (the fallen after everyone standing)
                all[#all + 1] = { i = i, tier = tier, rank = rank, far = e.distance, kind = kind }
            end
        end
    end
    table.sort(all, function (a, b)
        if a.tier ~= b.tier then return a.tier < b.tier end
        if a.kind == b.kind and a.rank ~= b.rank then return a.rank < b.rank end
        if a.far ~= b.far then return a.far < b.far end
        return a.i < b.i
    end)
    return all
end
local round = { at = -99, been = {}, trail = {} }
function K.aim(back)
    if not K.st or not K.st.on or K.st.event then return end
    local t, now = target(), os.clock()
    if t.menu_open or t.sub_cursor then return end
    if now - round.at > 4 then round.been, round.trail = {}, {} end                                   -- (a while ago: from the nearest again)
    round.at = now
    local at, all = t.active and t.index or nil, K.near()
    if back then
        local here = {}
        for _, c in ipairs(all) do here[c.i] = true end
        while #round.trail > 0 do
            local i = table.remove(round.trail)
            if here[i] and i ~= at and vana.game.set_target(i) then if at then round.been[at] = nil end return i end
        end
        for n = #all, 1, -1 do local i = all[n].i; if i ~= at and vana.game.set_target(i) then return i end end
        return
    end
    for pass = 1, 2 do
        if at then round.been[at] = true end
        for _, c in ipairs(all) do
            if not round.been[c.i] and vana.game.set_target(c.i) then round.been[c.i] = true; if at then round.trail[#round.trail + 1] = at end return c.i end
        end
        round.been = {}                                                                               -- (everybody had a turn: round again)
    end
end
function K.unload() K.quiet(); for spec in pairs(K.bound) do pcall(vana.binds.remove, spec) end K.bound, K.sig, K.job = {}, nil, nil end
return K
