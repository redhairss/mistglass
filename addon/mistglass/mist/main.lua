local imgui = require('imgui')
local W, B = require('mist.menu'), require('mist.bars')
local L, H, M, Y, C, T = require('mist.lib'), require('mist.hud'), require('mist.minimap'), require('mist.layout'), require('mist.config'), require('mist.chat')
local S, Q = require('mist.list'), require('mist.equip')
local P, X = require('mist.panes'), require('mist.macros')
local U, A, R = require('mist.update'), require('mist.atlas'), require('mist.record')
local H2, K = require('mist.auction'), require('mist.skins')
local PR, SQ = require('mist.prestige'), require('mist.squad')
local store = vana.settings.register({ defaults = Y.defaults() })
local function fill()                              -- (settings with no version yet are brand new: that's who the welcome is for)
    if store.data.version == nil then store.data.welcome = 'new' end
    Y.fill(store.data)
end
fill()
local GL = require('mist.locks')
local N, RD = require('mist.chain'), require('mist.radio')
local D, V, F = require('mist.cooldowns'), require('mist.vitals'), require('mist.portrait')
local AC, FO, ME, HA = require('mist.action'), require('mist.foe'), require('mist.meter'), require('mist.hate')
local DY, BR, LO, TM = require('mist.dyna'), require('mist.rush'), require('mist.loot'), require('mist.timers')
local VO, TK, SP = require('mist.voice'), require('mist.talk'), require('mist.speak')
local HB = require('mist.hotbar')
local XB = require('mist.crossbar')
local SH = require('mist.shortcuts')
local SC, MT = require('mist.scene'), require('mist.mates')
local O, OP = require('mist.outfits'), require('mist.outfitpage')
local GS, GP, TP = require('mist.gearsets'), require('mist.gearpage'), require('mist.tip')
local NW = { BG = require('mist.bag'), BF = require('mist.buffs'), WA = require('mist.watch'), SE = require('mist.session'), SU = require('mist.summary'), PN = require('mist.pins'), NM = require('mist.nmtimes'), AU = require('mist.puppet'), SL = require('mist.sell') }      -- (together: a function can only reach so many names)
LO.ears = { NW.SE.got, NW.SU.got }
A.changed = function () store:save() end
DY.on_known = function () if not store.data.dynamis.seen then store.data.dynamis.seen = true; store:save() end end
HA.on_known = function () if not store.data.enmity.seen then store.data.enmity.seen = true; store:save() end end
GL.on_known = function () if not store.data.autogear.seen then store.data.autogear.seen = true; store:save() end end
PR.on_seen = function () if not store.data.prestige.seen then store.data.prestige.seen = true; store:save() end end
local function squad_button()                      -- a way in from the main menu, once a server with squads is known
    local o = store.data.squad
    pcall(o.seen and o.button and vana.gameui.add or vana.gameui.remove, 'main_menu', o.seen and o.button and 'Squad' or nil, o.seen and o.button and function () PR.close(); SQ.show() end or nil)
end
SQ.on_seen = function () if not store.data.squad.seen then store.data.squad.seen = true; store:save(); squad_button() end end
local PIECES = { party = { 'party_list' }, target = { 'target_window' }, status = { 'status_icons' }, chat = { 'chat_log', 'chat_input', 'logwindo', 'fulllog' }, help = { 'helpwind', 'titlewin' }, macros = { 'macro_bar' }, vitals = { 'gaugewin' } }

-- an older VanaCore can't hide the game's windows (or only a few of them): every call says no, instead of stopping us
local function no_gameui()
    if vana.gameui == nil then vana.gameui = setmetatable({}, { __index = function () return function () error('this VanaCore has no vana.gameui', 0) end end }) end
end
local function claim()       -- the game's own windows: hidden while ours is on, back when it's off or unloaded
    pcall(no_gameui)
    local stuck
    for piece, windows in pairs(PIECES) do
        for _, w in ipairs(windows) do 
            local ok, why = pcall(function () return vana.gameui[store.data[piece].on and 'hide' or 'show'](w) end)
            if not ok then stuck = stuck or store.data[piece].on; vana.log('mistglass: ' .. w .. ': ' .. tostring(why)) end
        end
    end
    return stuck
end

local function say(t) print('Mistglass: ' .. t); T.add(255, 'Mistglass: ' .. t) end   -- (our own prints don't come back to our chat)
local st, next_read = { mine = {}, left = {}, mates = {} }, 0
local told = {}
local function try(what, f, ...)                        -- (a piece that stops says why in the log, once)
    local ok, why = pcall(f, ...)
    if not ok and not told[what] then told[what] = true; vana.log('mistglass ' .. what .. ': ' .. tostring(why)) end
end
local EPOCH, WRAP = 0x3C307D70, 4294967296 / 60
-- logged out: the game keeps its last party list at the title screen, so the server's own words count (a zone-out of the
-- kind "log out", until the next zone-in), and whether the game has a character at all (a lost connection)
local gone = false
vana.on('packet_in', function (e)
    if e.id == 0x00A then gone = false
    elseif e.id == 0x00B and e.data and e.data:byte(5) == 1 then gone, next_read = true, 0; NW.SE.over() end
end)
local function read()
    local g = vana.game
    st.party, st.target = g.party(), g.target()
    local first = st.party and st.party.members[1]
    st.on = first and first.active and not g.zoning() and not gone and (not g.character or g.character() ~= nil)
    if not st.on then B.settle = os.clock() + 8; return end
    st.entity = st.target and st.target.active and g.entity(st.target.index) or nil
    st.zone = g.player_zone(first.zone)
    if st.zone ~= st.named then
        st.named = st.zone
        local z = vana.gamedata.zones[st.zone]
        st.zone_name = z and z.name or nil
    end
    for i = 2, 6 do
        local m = st.party.members[i]
        if m.active and m.target_index ~= 0 then
            local e = g.entity(m.target_index)
            m.auto = e ~= nil and not e.is_pc            -- a trust or squad mate: it acts on its own (gambits)
        end
    end
    local p = g.player()
    st.player, st.name = p, first.name
    AC.look(st)
    local self = first.target_index ~= 0 and g.entity(first.target_index)
    st.race = self and self.race or st.race
    st.event = SC.event(self)
    if p and (p.main_job_level or 0) > 0 then B.track(p) end
    st.mine, st.left, st.slot, st.hp_max = {}, {}, {}, p and p.hp_max
    if p then
        local now = (g.world() or {}).server_time or 0
        if now == 0 then now = os.time() end
        for i = 1, 32 do
            local id = p.status_icons and p.status_icons[i]
            if id and id >= 0 and id ~= 255 then
                local raw, left = p.status_timers and p.status_timers[i] or 0, nil
                if raw < 0 then raw = raw + 4294967296 end
                if raw ~= 0 and raw ~= 0x7FFFFFFF then
                    left = (raw / 60 - (now - EPOCH)) % WRAP
                    if left > WRAP / 2 then left = 0 end
                end
                st.mine[#st.mine + 1] = id
                st.left[#st.mine], st.slot[#st.mine] = left or false, i
            end
        end
    end
end

local failed = {}
-- windows of the game's that are left to it (their pictures can't be read, or their cursor can't): nothing of ours stands on them
local OWN = { 'mcresed', 'faqsub', 'stringdl' }
local function room()
    st.room = nil
    if not store.data.menu.on or Y.edit then return end
    for _, n in ipairs(OWN) do local ok, w = pcall(vana.gameui.window, n); if ok and w and not w.closing and (w.w or 0) > 0 then st.room = { x = w.x - 10, y = w.y - 14, w = w.w + 20, h = w.h + 24, menu = n == 'stringdl' } end end       -- (who a parcel goes to is typed into the game's own box; its menu stays)
end
local STAYS = { chat = true, help = true, menu = true, talk = true }      -- in a cutscene: what is said, and what you're asked
local function piece(name, fn, dl, sw, sh)   -- one piece's mistake never takes the others down
    local o = store.data[name]
    if not o.on or failed[name] or st.scene and (not STAYS[name] or name == 'chat' and store.data.talk.on and store.data.talk.alone and not failed.talk) then return end
    local x, y, w, h, k = Y.box(store.data, name, sw, sh)
    if name == 'help' and store.data.vitals.on and not failed.vitals and not Y.edit then      -- the help line never runs across the portrait
        local vx, vy, vw, vh = Y.box(store.data, 'vitals', sw, sh)
        if x < vx + vw and x + w > vx and y < vy + vh and y + h > vy then
            if vx + vw / 2 < sw / 2 then x = vx + vw + 6 * k elseif vy + vh / 2 < sh / 2 then y = vy + vh else y = vy - h end
        end
    end
    local r = not (name == 'menu' and st.room and st.room.menu) and st.room
    if r and x < r.x + r.w and x + w > r.x and y < r.y + r.h and y + h > r.y then
        if name ~= 'help' then return end
        y = r.y + r.h + h < sh and r.y + r.h or math.max(0, r.y - h)          -- (the help line: under it)
    end
    L.a = o.alpha
    local ok, why = pcall(fn, dl, x, y, k, st, o, w, h, Y.edit)
    L.a = 1
    if not ok then
        failed[name] = true
        say('the ' .. name .. ' stopped: ' .. tostring(why))
        vana.log('mistglass ' .. name .. ': ' .. tostring(why))
    end
end
local function save() store:save() end
local lent = false                                -- the game has its own chat and questions for now (see scene.lua)
local function lend(on)
    lent = on
    vana.log('mistglass: add-ons are hidden in a cutscene: the game\'s own chat is ' .. (on and 'back' or 'ours again'))
    if not on then claim(); return end
    T.look(false); X.close('a cutscene'); W.release(); P.release()
    for _, n in ipairs({ 'chat', 'help' }) do for _, w in ipairs(PIECES[n]) do pcall(function () vana.gameui.show(w) end) end end
end
RD.changed = save
SH.st, SH.tell = st, say
HB.save, O.save, GS.save, GS.tell, NW.WA.save = save, save, save, say, save
NW.PN.save, NW.NM.save, NW.NM.say, NW.SL.say = save, save, say, say
NW.PN.where = function ()
    local m = st.on and st.party and st.party.members[1]
    local e = m and (m.target_index or 0) ~= 0 and vana.game.entity(m.target_index)
    return e and { zone = st.zone, x = e.x, y = e.y, z = e.z } or nil
end
NW.hear = function (e) require('mist.way').hear(e); NW.SL.hear(e) end
NW.packet = function (e) NW.NM.packet(e); NW.AU.packet(e) end
W.learned = function (name, title) store.data.learned = store.data.learned or {}; store.data.learned[name] = title; save() end
P.learned = function (name) store.data.panes = store.data.panes or {}; store.data.panes[name] = true; save() end
P.keep = function (name) store.data.kept = store.data.kept or {}; store.data.kept[name] = true; if store.data.panes then store.data.panes[name] = nil end; save() end
C.check = function () U.check(store.data, say, true) end
C.outfits = function () SQ.close(); PR.close(); H2.close('outfits'); A.close('outfits'); GP.close(); C.open[1], Y.edit = false, false; OP.show() end
C.sets = function () SQ.close(); PR.close(); H2.close('gear sets'); A.close('gear sets'); OP.close(); C.open[1], Y.edit = false, false; GP.show() end
local function recall() for n in pairs(store.data.kept or {}) do P.off[n] = true end for n in pairs(store.data.panes or {}) do if not W.CHILDREN[n] then P.extra[n] = true end end for n, t in pairs(store.data.learned or {}) do if not W.CHILDREN[n] then W.CHILDREN[n] = t end end end
local function reclaim() failed = {}; claim(); squad_button(); Q.close('settings'); A.close('settings'); H2.close('settings'); W.release(); P.release(); X.close('settings') end

vana.on('load', function ()
    L.fonts()
    if claim() then
        say("the game's own windows can't be hidden, so you may see both. Your VanaCore is " .. tostring(vana.version or 'an old version') .. ', which looks too old. Update VanaCore, then start the game again.')
    end
    local seen, gfx = pcall(function () return vana.graphics.info() end)      -- (seen 2026-12-25: with the game's own Direct3D 8 its menus were drawn behind ours)
    if seen and type(gfx) == 'table' and gfx.running == 'd3d8' and not gfx.active then
        say("VanaCore is drawing with DirectX 8, so you may see the game's own menus behind these. To fix it: /vana > Graphics > Renderer, pick DirectX 12 or 11, then close the game and the launcher and start again.")
    end
    recall(); squad_button()
    if store.data.menu.on then pcall(W.names) end          -- (hidden before the first one opens)
    for _, w in ipairs({ 'menuwind', 'socialme', 'playermo', 'helpwind', 'titlewin' }) do pcall(vana.gameui.watch, w, function () end) end   -- (watched: their words are kept)
    pcall(vana.gameui.add, 'config_menu', 'Mistglass', function () C.open[1] = true end)
    local ok, d = pcall(vana.packets.last, true, 0x076)
    if ok and type(d) == 'string' then H.packet({ id = 0x076, data = d }) end
end)
XB.events(); require('mist.list').events(); PR.events(); SQ.events(); Q.events(); require('mist.slots').events(); require('mist.give').events(); H2.events(); T.events(); X.events(); HB.events(); C.events(); O.events(); OP.events(); GP.events(); TK.events(); SP.events(); L.events()
vana.on('unload', function () pcall(HB.unload); pcall(SH.unload); X.close('unloaded'); X.listen(false); P.release(); require('mist.list').release(); pcall(VO.close); pcall(SP.release); pcall(RD.unload); pcall(HA.leave); pcall(DY.leave) end)
vana.on('packet_in', require('mist.marks').packet); pcall(vana.on, 'addon_message', NW.hear); vana.on('packet_in', NW.packet); vana.on('packet_in', H.packet); vana.on('packet_in', AC.packet); vana.on('packet_in', HA.packet); vana.on('packet_in', RD.packet); vana.on('packet_in', TK.packet); vana.on('packet_in', SP.packet)
vana.on('text_in', function (e) if B.asked(e) then say(B.switch(vana.game.player())); return true end if HA.text_in(e) or DY.text_in(e) or PR.text_in(e) or GL.text_in(e) then return true end local sq = SQ.text_in(e); if sq then return sq == 'ours' or nil end pcall(BR.text_in, e); pcall(LO.text_in, e, st.name, store.data.loot) local good, spoke = pcall(TK.text_in, e, store.data.talk); pcall(SP.text_in, e, store.data.speak); T.text_in(e, good and spoke and not store.data.talk.chat and not failed.talk); B.text_in(e, st.name); D.text_in(e, st.name) end)
vana.on('present', function ()
    fill()                                    -- (another character's settings may just have been read)
    L.outline = store.data.outline
    L.lettering(store.data.font, store.data.words)
    K.use(store.data.skin)
    L.pressing(); L.turn(); if not (C.open[1] or Y.edit or C.hello) then L.cover = MT.rect() end
    HB.data, O.data, GS.data = store.data, store.data.outfits, store.data.gearsets
    NW.BF.data, NW.WA.data, NW.BF.st, NW.WA.st = store.data, store.data, st, st
    NW.PN.data, NW.NM.data, NW.SL.data, P.sell, P.give, require('mist.give').seen = store.data, store.data, store.data, store.data.menu.sell, store.data.menu.give, store.data.squad.seen
    do                                        -- (its keys are the player's own again while anything can be typed or is in the way)
        local o, ok, io = store.data.hotbar, pcall(imgui.GetIO)
        local free = o.on and o.press and not st.scene and not failed.hotbar and st.on and not (Y.edit or C.open[1] or Q.open or A.open or H2.open or X.open or PR.open or SQ.open or OP.open or GP.open or HB.pick or T.mode)
        local xo = store.data.crossbar
        if xo.on and not xo.placed then try('crossbar place', Y.settle, store.data, vana.ui.screen()) end
        XB.on = xo.on and not failed.crossbar and st.on and not Y.edit or false
        XB.free = XB.on and not st.scene and not (C.open[1] or Q.open or A.open or H2.open or X.open or PR.open or SQ.open or OP.open or GP.open or T.mode) and not (ok and io and io.WantTextInput) and not (vana.ui.interface_hidden and vana.ui.interface_hidden()) and true or false
        if not xo.on then XB.change, XB.swap = nil, nil end
        try('hotbar keys', HB.keys, free and not (ok and io and io.WantTextInput) and not (vana.ui.interface_hidden and vana.ui.interface_hidden()) and true or false)
        SH.data = store.data
        if SH.asking and not C.open[1] then SH.quiet() end
        SH.captured(save)
        local t = st.on and vana.game.target() or {}
        local ours = st.on and not st.event and not (Y.edit or C.open[1] or C.hello or H2.open or X.open or PR.open or SQ.open or OP.open or GP.open or HB.pick or T.mode) and not (ok and io and io.WantTextInput) and not (vana.ui.interface_hidden and vana.ui.interface_hidden())
        try('keys', SH.keys, ours and not t.sub_cursor or false, store.data.aim.on and not t.menu_open)
        try('menu keys', SH.tick)
        if HB.pick and not (HB.pick.i > 100 and xo or o).on then HB.shut() end
    end
    if not RD.broken then                     -- (first: the music goes on behind every screen, and between zones)
        local ok, why = pcall(RD.tick, store.data.radio, st.on, SC.playing())
        if not ok then RD.broken = true; pcall(RD.unload); say('the radio stopped: ' .. tostring(why)); vana.log('mistglass radio: ' .. tostring(why)) end
    end
    try('voice', VO.tick, store.data.voice)
    SP.cutscene = SC.playing() and true or false
    try('speak', SP.tick, st, store.data.speak)
    if vana.ui.interface_hidden and vana.ui.interface_hidden() then Q.close('the interface is hidden'); A.close('the interface is hidden'); H2.close('the interface is hidden'); OP.close(); GP.close(); return end
    local now = os.clock()
    if now >= next_read then next_read = now + 0.1; read() end
    st.scene = st.on and store.data.scenes and not (Y.edit or C.open[1]) and SC.playing() or false
    try('prestige', PR.tick, st, store.data.prestige.seen)
    GL.known = GL.known or store.data.autogear.seen
    if not st.on then Q.close('not in the world'); A.close('not in the world'); H2.close('not in the world'); OP.close(); GP.close(); PR.close(); SQ.quiet(); return end
    if SC.unseen(st.event) ~= lent then lend(not lent) end
    if lent then return end
    try('speech', TK.tick, st, store.data.talk)
    try('squad', SQ.tick, st)
    try('outfits', O.tick, st)
    try('gear sets', GS.tick, st)
    try('session', NW.SE.tick, st)
    try('item watch', NW.WA.look)
    try('monster times', NW.NM.tick, st)
    try('automaton', NW.AU.tick, st)
    NW.SU.me = st.party.members[1].id
    try('run summary', NW.SU.tick, st, store.data.summary)
    try('enmity', HA.tick, st, store.data.enmity.seen, store.data.hate.on or store.data.foe.on)
    try('dynamis', DY.tick, st, store.data.dynamis.seen, store.data.dyna.on)
    if not U.looked then                         -- (once, a little after you're in)
        U.since = U.since or now
        if now - U.since > 8 then
            U.looked = true
            local u = store.data.update
            if store.data.news ~= addon.version then      -- (a new version, however it came here: said once. Not to somebody who is new)
                if store.data.welcome ~= 'new' and not st.brand_new then say('this is ' .. addon.version .. ' now. /mist new shows what changed.') end
                store.data.news, u.done = addon.version, ''; save()
            elseif u.done ~= '' then u.done = ''; save() end
            if u.check then U.check(store.data, say) end
        end
    end
    local g, sw, sh = vana.game, vana.ui.screen()
    if not sw or sw <= 0 then return end
    st.me, st.mates = nil, {}
    if store.data.map.on or A.open then                    -- places every frame, so the map moves smoothly
        for i = 1, 6 do
            local m = st.party.members[i]
            local e = m.active and m.target_index ~= 0 and g.entity(m.target_index)
            if e then if i == 1 then st.me = e else st.mates[#st.mates + 1] = e end end
        end
    end
    local dl = imgui.GetBackgroundDrawList()
    S.equip_on = store.data.menu.equip and store.data.menu.on and not Y.edit
    TP.on = store.data.menu.cards ~= false
    if Q.open and not S.equip_on then Q.close('turned off') end
    local fine, why = pcall(Q.draw, dl, st, sw, sh, store.data.scale)       -- (your gear: the screen is its own while it's open)
    if not fine then L.a = 1; Q.close('error'); store.data.menu.equip = false; say('the equipment screen stopped: ' .. tostring(why)); vana.log('mistglass equip: ' .. tostring(why)) end
    if Q.open then
        if now >= (Q.hush or 0) then Q.hush = now + 0.4; pcall(function () vana.addons.send('wayfarer', 'quiet', 1) end) end     -- (Wayfarer's cards make room)
        return
    end
    if OP.open then
        local good, bad = pcall(OP.draw, dl, st, sw, sh, store.data.scale)
        if not good then L.a = 1; OP.close(); say('the outfits page stopped: ' .. tostring(bad)); vana.log('mistglass outfits: ' .. tostring(bad)) end
        if now >= (Q.hush or 0) then Q.hush = now + 0.4; pcall(function () vana.addons.send('wayfarer', 'quiet', 1) end) end
        return
    end
    if GP.open then
        local good, bad = pcall(GP.draw, dl, st, sw, sh, store.data.scale)
        if not good then L.a = 1; GP.close(); say('the gear sets page stopped: ' .. tostring(bad)); vana.log('mistglass gear sets: ' .. tostring(bad)) end
        if now >= (Q.hush or 0) then Q.hush = now + 0.4; pcall(function () vana.addons.send('wayfarer', 'quiet', 1) end) end
        return
    end
    R.tick()
    T.look(store.data.chat.on and not Y.edit)
    H2.on = store.data.menu.auction and store.data.menu.on and not Y.edit
    if H2.open and not H2.on then H2.close('turned off') end
    local fine5, why5 = pcall(H2.draw, dl, st, sw, sh, store.data.scale)
    if not fine5 then L.a = 1; H2.close('error'); store.data.menu.auction = false; say('the auction house stopped, so the game\'s own is back: ' .. tostring(why5)); vana.log('mistglass auction: ' .. tostring(why5)) end
    if H2.open then
        if now >= (Q.hush or 0) then Q.hush = now + 0.4; pcall(function () vana.addons.send('wayfarer', 'quiet', 1) end) end
        R.draw(dl, sw, sh)
        return
    end
    S.map_on = store.data.menu.atlas and store.data.menu.on and not Y.edit
    if A.open and not S.map_on then A.close('turned off') end
    local fine4, why4 = pcall(A.draw, dl, st, sw, sh, store.data.scale, store.data.marks)
    if not fine4 then L.a = 1; A.close('error'); store.data.menu.atlas = false; say('the big map stopped: ' .. tostring(why4)); vana.log('mistglass map: ' .. tostring(why4)) end
    if A.open then
        if now >= (Q.hush or 0) then Q.hush = now + 0.4; pcall(function () vana.addons.send('wayfarer', 'quiet', 1) end) end
        R.draw(dl, sw, sh)
        return
    end
    H.spots = {}
    -- the game's big maps fill the screen: our pieces make room, and glass goes round the edge
    room()
    local chart
    if store.data.menu.map and store.data.menu.on and not Y.edit then
        for _, n in ipairs({ 'mapframe', 'cnqframe' }) do local ok, w = pcall(vana.gameui.window, n); if ok and w and not w.closing then chart = w end end
    end
    if chart then
        local k = sh / 1080 * store.data.scale
        local ok, bad = pcall(function ()
            L.border(dl, 'glass/frame', 4 * k, 4 * k, sw - 8 * k, sh - 8 * k, 0.155, 0.16, 60 * k, 0.078)
            local at
            for _, l in ipairs(chart.lines or {}) do at = at or chart.name == 'mapframe' and (l.text or ''):match('^%(%u+%-%d+%)$') end
            local t = chart.name == 'cnqframe' and 'Conquest' or at and (st.zone_name or 'Map') .. '  ' .. at or 'Map'   -- (without your place on it, it can be another zone's: a teleport's)
            local tw = math.max(380 * k, L.width(t, 28 * k) + 130 * k)
            L.three(dl, 'glass/plaque', (sw - tw) / 2, 2 * k, tw, 60 * k, 0.23, 0.85); L.text(dl, t, sw / 2, 16 * k, 28 * k, L.WHITE, 0.5)
        end)
        if not ok then store.data.menu.map = false; vana.log('mistglass map frame: ' .. tostring(bad)) end
    else
    if not Y.edit and not st.scene then pcall(PR.draw_name, dl, st, store.data.prestige) end
    piece('hotbar', HB.draw_tray, dl, sw, sh)
    piece('crossbar', XB.draw_frame, dl, sw, sh)
    piece('map', M.draw, dl, sw, sh)
    piece('vitals', V.draw, dl, sw, sh)
    piece('gil', V.draw_gil, dl, sw, sh)
    piece('party', H.party, dl, sw, sh)
    piece('target', H.target, dl, sw, sh)
    piece('status', H.status, dl, sw, sh)
    T.other = store.data.chat2.on and store.data.chat2.split and not failed.chat2 and store.data.chat2 or nil
    Y.beside(store.data)
    piece('chat', T.draw, dl, sw, sh)
    piece('chat2', T.draw2, dl, sw, sh)
    piece('xp', B.draw_xp, dl, sw, sh)
    piece('cast', B.draw_cast, dl, sw, sh)
    piece('cooldowns', D.draw, dl, sw, sh)
    piece('foe', FO.draw, dl, sw, sh)
    piece('chain', N.draw, dl, sw, sh)
    piece('meter', ME.draw, dl, sw, sh)
    piece('hate', HA.draw, dl, sw, sh)
    piece('dyna', DY.draw, dl, sw, sh)
    piece('timers', TM.draw, dl, sw, sh)
    piece('loot', LO.draw, dl, sw, sh)
    piece('buffs', NW.BF.draw, dl, sw, sh)
    piece('watch', NW.WA.draw, dl, sw, sh)
    piece('session', NW.SE.draw, dl, sw, sh)
    piece('bag', NW.BG.draw, dl, sw, sh)
    piece('nms', NW.NM.draw, dl, sw, sh)
    piece('puppet', NW.AU.draw, dl, sw, sh)
    piece('hotbar', HB.draw, dl, sw, sh)
    piece('crossbar', XB.draw, dl, sw, sh)
    if not RD.broken then piece('radio', RD.draw, dl, sw, sh) end
    end
    require('mist.list').tick(st); W.study()
    piece('help', W.draw_help, dl, sw, sh)
    piece('talk', TK.draw, dl, sw, sh)
    if not chart then piece('macros', X.draw_bar, dl, sw, sh) end
    local mo = store.data.menu
    local fine2, why2 = pcall(function ()                -- the game's other windows, and the macro editor: beside the menu
        local want = mo.on and mo.panes and not P.broken
        P.set_npc(mo.npc)
        if want and not P.on then P.claim() elseif P.on and not want then P.release() end
        X.listen(mo.on and mo.editor and not X.broken)
        P.read()
    end)
    if not fine2 then P.broken = true; vana.log('mistglass panes: ' .. tostring(why2)); pcall(P.release) end
    if st.room then W.edge, W.picked, W.late = nil, nil, nil else piece('menu', W.draw, dl, sw, sh) end
    if mo.on then
        local x, y, _, h, k = Y.box(store.data, 'menu', sw, sh)
        L.a = mo.alpha
        P.right = nil
        local side = st.room and math.max(x, st.room.x + st.room.w + 10 * k) or W.edge or x
        fine2, why2 = pcall(P.draw, dl, side, y + h, k, st, mo, W.picked)
        if fine2 and W.late then L.a = mo.alpha; fine2, why2 = pcall(W.draw_late, dl, P.right or side, y, y + h, k, mo) end
        if not fine2 then P.broken = true; pcall(P.release); say('the glass windows stopped: ' .. tostring(why2)); vana.log('mistglass panes: ' .. tostring(why2)) end
        L.a = mo.alpha
        fine2, why2 = pcall(X.draw, dl, W.edge or x, y + h, k, st, mo)
        if not fine2 then X.broken = true; X.close('error'); say('the macro editor stopped: ' .. tostring(why2)); vana.log('mistglass macros: ' .. tostring(why2)) end
        L.a = 1
    end
    if not Y.edit and not st.scene then
        local fine3, why3 = pcall(U.draw, dl, sw, sh, store.data.scale, store.data, say, save)
        if not fine3 then U.shown = false; vana.log('mistglass update: ' .. tostring(why3)) end
    end
    if T.mode == 'full' then
        local ok, bad = pcall(T.draw_full, dl, st, store.data.chat, sw, sh, store.data.scale)
        if not ok then L.a = 1; T.mode = nil; vana.log('mistglass chat log: ' .. tostring(bad)) end
    end
    if (store.data.hotbar.on or store.data.crossbar.on) and not failed.hotbar and not Y.edit and not chart and not st.scene then
        local ok, bad = pcall(HB.draw_over, dl, sw, sh, store.data.scale, store.data.hotbar)
        if not ok then L.a = 1; failed.hotbar = true; HB.shut(); say('the hotbar stopped: ' .. tostring(bad)); vana.log('mistglass hotbar: ' .. tostring(bad)) end
    end
    if not Y.edit then
        local okp, whyp = pcall(PR.draw, dl, st, sw, sh, store.data.scale)
        if not okp then L.a = 1; PR.close(); vana.log('mistglass prestige: ' .. tostring(whyp)) end
        if not st.scene then okp, whyp = pcall(BR.draw, dl, sw, sh, store.data) end
        if not okp then L.a = 1; BR.big, BR.coming = nil, nil; vana.log('mistglass boss rush: ' .. tostring(whyp)) end
        if not st.scene and not C.open[1] and not chart then
            okp, whyp = pcall(NW.SU.draw, dl, sw, sh, store.data.scale)
            if not okp then L.a = 1; NW.SU.close(); vana.log('mistglass run summary: ' .. tostring(whyp)) end
        end
        okp, whyp = pcall(SQ.draw, dl, st, sw, sh, store.data.scale)
        if not okp then L.a = 1; SQ.close(); say('the squad page stopped: ' .. tostring(whyp)); vana.log('mistglass squad: ' .. tostring(whyp)) end
    end
    if MT.on and (st.scene or Y.edit or C.open[1] or C.hello or chart or not store.data.party.on or not store.data.party.click) then MT.close() end
    if MT.on then
        local ok, bad = pcall(MT.draw, dl, st, sw, sh, store.data.scale)
        if not ok then L.a = 1; MT.close(); vana.log('mistglass party menu: ' .. tostring(bad)) end
    end
    if store.data.status.tips and not failed.tips and not Y.edit and not C.open[1] and not C.hello and not MT.on then
        local ok, bad = pcall(H.point, dl, sh / 1080 * store.data.scale, sw, sh)
        if not ok then L.a = 1; failed.tips = true; vana.log('mistglass status help: ' .. tostring(bad)) end
    end
    if Y.edit then Y.edit_mode(store.data, sw, sh, save) end
    R.draw(dl, sw, sh)
    C.me, C.race = st.name, st.race
    if store.data.welcome == 'new' and st.event ~= true then C.hello, st.brand_new = true, true end
    local okc, whyc = pcall(C.draw, store.data, sw, sh, save, reclaim)
    if not okc then say('the settings window stopped: ' .. tostring(whyc)); vana.log('mistglass settings: ' .. tostring(whyc)) end
    C.file(store.data, save)
end)

vana.on('command', function (e)
    local a = e.command:lower():match('^/mist%s*$') and '' or e.command:lower():match('^/mist%s+(%S+)')
    if not a then return end
    local typed = a
    if OP.open and a ~= 'outfit' and a ~= 'outfits' and a ~= 'press' then OP.close() end
    if GP.open and a ~= 'set' and a ~= 'sets' and a ~= 'press' then GP.close() end
    if a == 'helpline' then a = 'help' elseif a == 'help' then a = 'commands' end      -- (help is what someone new types: it doesn't switch anything)
    if a == 'portrait' then a = 'vitals' elseif a == 'skillchain' or a == 'skillchains' then a = 'chain' elseif a == 'mob' or a == 'monster' then a = 'foe' elseif a == 'dps' or a == 'damage' then a = 'meter' elseif a == 'enmity' then a = 'hate' elseif a == 'nm' then a = 'nms' elseif a == 'automaton' or a == 'pup' then a = 'puppet' elseif a == 'inventory' or a == 'bags' then a = 'bag' elseif a == 'hotbars' then a = 'hotbar' elseif a == 'cross' or a == 'controller' then a = 'crossbar' elseif a == 'balloon' or a == 'speech' or a == 'dialogue' or a == 'dialog' then a = 'talk' elseif a == 'dynamis' then a = 'dyna' elseif a == 'buff' then a = 'buffs' elseif a == 'items' then a = 'watch' end
    if a == '' or a == 'config' then if Y.edit then Y.edit = false; C.open[1] = true else C.open[1] = not C.open[1] end
    elseif a == 'edit' or a == 'move' then C.moving(store.data, not Y.edit)
    elseif a == 'update' then U.start(store.data, say, save)
    elseif a == 'record' then if R.on then R.stop(say) else R.start(say) end
    elseif a == 'ah' or a == 'auction' then if H2.open then H2.close('command') elseif H2.on then H2.show() else say('the auction house window is turned off in /mist, under Command menu.') end
    elseif a == 'new' or a == 'news' or a == 'share' then C.open[1], Y.edit = true, false; C.go(a == 'share' and a or 'news')
    elseif a == 'summary' then if NW.SU.open then NW.SU.close() elseif not NW.SU.show() then say('no Boss Rush or dungeon run yet since you started the game.') end
    elseif a == 'watch' and e.command:match('^%S+%s+%S+%s+%S') then NW.WA.data = store.data; NW.WA.command(e.command:match('^%S+%s+%S+%s+(.-)%s*$'), say)
    elseif a == 'pin' or a == 'pins' then NW.PN.data = store.data; NW.PN.command(a == 'pins' and 'list' or e.command:match('^%S+%s+%S+%s+(.-)%s*$'), st, NW.PN.where(), say)
    elseif a == 'nms' and e.command:match('^%S+%s+%S+%s+%S') then NW.NM.data = store.data; NW.NM.command(e.command:match('^%S+%s+%S+%s+(.-)%s*$'), say)
    elseif a == 'session' and e.command:lower():match('^%S+%s+%S+%s+reset') then NW.SE.over(); say('this session is counted from now on.')
    elseif a == 'later' then U.later()
    elseif a == 'welcome' then C.open[1], Y.edit, store.data.welcome = false, false, 'new'
    elseif a == 'prestige' then if PR.open then PR.close() else SQ.close(); PR.show() end
    elseif a == 'skin' then
        local want = e.command:match('^%S+%s+%S+%s+(.-)%s*$')
        local id = K.find(want)
        if id then store.data.skin = id; save(); say('skin: ' .. K.names[id] .. '.')
        else local t = {}; for i, s in ipairs(K.order) do t[i] = K.names[s] end; say((want and want ~= '' and "there's no skin called " .. want .. '. ' or '') .. 'Skins: ' .. table.concat(t, ', ') .. '. Type /mist skin and a name.') end
    elseif a == 'font' then                          -- a name from the list, or a text size: /mist font inter, /mist font 120
        local want = (e.command:match('^%S+%s+%S+%s+(.-)%s*$') or ''):lower()
        local n, hit, names = tonumber((want:gsub('%%$', ''))), nil, {}
        for i, f in ipairs(L.FONTS) do names[i] = f[2]; if want ~= '' and not hit and (f[2]:lower():find(want, 1, true) or f[1]:lower() == want) then hit = f end end
        if n then store.data.words = math.max(80, math.min(150, n)) / 100; save(); say(('text size: %d%%.'):format(store.data.words * 100 + 0.5))
        elseif hit then store.data.font = hit[1]; save(); say('font: ' .. hit[2] .. '.')
        else say((want ~= '' and "there's no font called " .. want .. '. ' or '') .. 'Fonts: ' .. table.concat(names, ', ') .. '. Type /mist font and a name, or a text size from 80 to 150.') end
    elseif a == 'layout' then
        local what = e.command:lower():match('^/mist%s+layout%s+(%S+)')
        if what == 'ffxiv' or what == 'xiv' then Y.xiv(store.data); reclaim(); save(); say('every piece is where FFXIV has it. /mist layout back brings yours back; /mist skin ffxiv gives it the look.')
        elseif what == 'back' then if Y.back(store.data) then reclaim(); save(); say('your own layout is back.') else say('this is your own layout already.') end
        else say('/mist layout ffxiv puts every piece where FFXIV has it, /mist layout back brings yours back.') end
    elseif a == 'speak' or a == 'auto' then
        local o, what = store.data.speak, e.command:lower():match('^/mist%s+%S+%s+(%S+)')
        local key = a == 'auto' and 'auto' or 'on'
        if what == 'on' or what == 'off' then o[key] = what == 'on' else o[key] = not o[key] end
        save()
        if a == 'auto' then say(o.auto and 'quests, missions and cutscenes go to the next line by themselves.' or 'you go to the next line yourself again.')
        elseif o.on and not SP.installed() then say('the voices are a separate, free download. /mist, Chat, NPC speech has the link and the folder.')
        else say(o.on and 'quests and missions are read aloud.' or 'the voices are off.') end
    elseif a == 'voice' then
        local o, what = store.data.voice, e.command:lower():match('^/mist%s+voice%s+(%S+)')
        VO.data = o
        local who = what and VO.pick(e.command:lower():match('^/mist%s+voice%s+(.-)%s*$'))
        if who then save(); say('the narrator is ' .. who .. ' now.')
        elseif what == 'test' then VO.test(); say('the narrator says a few of its lines.')
        elseif what == 'all' or what == 'warnings' then o.talk = what; save(); say(what == 'all' and 'the narrator calls out everything, moves too.' or 'the narrator only says what matters: no names of moves.')
        elseif what == nil or what == 'on' or what == 'off' then
            if what then o.on = what == 'on' else o.on = not o.on end
            save(); say(o.on and 'the narrator is on. /mist voice test to hear it, /mist voice 1 to 10 picks another.' or 'the narrator is off.')
        else say('/mist voice on | off | test | all | warnings | 1 to 10') end
    elseif a == 'merits' or a == 'merit' then say(B.switch(vana.game.player()))
    elseif a == 'outfit' or a == 'outfits' then
        local rest = e.command:match('^%S+%s+%S+%s+(.-)%s*$')
        O.data = store.data.outfits
        if rest and rest ~= '' then say(O.command(rest)) elseif OP.open then OP.close() elseif not st.on then say('outfits need you in the world.') else C.outfits() end
    elseif a == 'set' or a == 'sets' then
        local rest = e.command:match('^%S+%s+%S+%s+(.-)%s*$')
        GS.data = store.data.gearsets
        if not st.on then say('gear sets need you in the world.')
        elseif rest and rest ~= '' then local t = GS.command(rest); if t then say(t) end
        elseif GP.open then GP.close() else C.sets() end
    elseif a == 'squad' then if SQ.open then SQ.close() else PR.close(); SQ.show() end
    elseif (a == 'hotbar' or a == 'crossbar') and e.command:match('^%S+%s+%S+%s+%S') then
        local what, name = e.command:match('^%S+%s+%S+%s+(%S+)%s*(.-)%s*$')
        what, HB.data = what:lower(), store.data
        local done, why
        if what == 'save' then done, why = HB.store(name); say(done and 'this hotbar is saved as "' .. done .. '".' or why)
        elseif what == 'load' and name ~= '' then done, why = HB.wear(name); say(done and '"' .. done .. '" is on the hotbar' .. (HB.whose() and ' for ' .. HB.whose() or '') .. '. /mist hotbar undo brings the last one back.' or why)
        elseif what == 'delete' and name ~= '' then done, why = HB.drop(name); say(done and 'the setup "' .. done .. '" is deleted.' or why)
        elseif what == 'undo' then done, why = HB.undo(); say(done and 'the hotbar is back as it was.' or why or 'there is nothing to bring back.')
        elseif what == 'list' then local t = {}; for i, s in ipairs(HB.setups()) do t[i] = s.name .. (s.job and ' (' .. s.job .. ')' or '') end; say(#t > 0 and 'hotbar setups: ' .. table.concat(t, ', ') .. '.' or 'no hotbar setups saved yet. /mist hotbar save and a name saves this one.')
        else say('/mist ' .. a .. ' save NAME | load NAME | delete NAME | undo | list. Only /mist ' .. a .. ' turns it on or off.') end
    elseif a == 'onkey' or a == 'open' then
        local what = e.command:lower():match('^%S+%s+%S+%s+(%S+)')
        SH.data = store.data
        if not what or not SH.go(what) then local t = {}; for i, q in ipairs(SH.LIST) do t[i] = q[1] end; say('/mist open and one of these: ' .. table.concat(t, ', ') .. '.') end
    elseif a == 'tab' then SH.data = store.data; SH.go(e.command:lower():match('^%S+%s+%S+%s+back') and 'back' or 'next')
    elseif a == 'keys' then C.open[1], Y.edit = true, false; C.go('keys')
    elseif a == 'press' then local n = tonumber(e.command:match('(%d+)%s*$')); if n and store.data.hotbar.on and not failed.hotbar then HB.press(n) end
    elseif a == 'reset' then Y.reset(store.data); reclaim(); save(); say('everything is back to its first settings.')
    elseif a == 'radio' and e.command:lower():match('^/mist%s+radio%s+%S') then
        local what, o = e.command:lower():match('^/mist%s+radio%s+(%S+)'), store.data.radio
        if RD.broken or not o.on then say('the radio is off: /mist radio turns it on.')
        elseif what == 'play' then RD.play(o) elseif what == 'pause' or what == 'stop' then RD.pause() elseif what == 'next' then RD.go(o, 1) elseif what == 'back' then RD.go(o, -1)
        else say('/mist radio play | pause | next | back') end
    elseif a == 'meter' and e.command:lower():match('^/mist%s+%S+%s+reset') then ME.reset(); say('the damage count starts over.')
    elseif a == 'split' then
        local what, o = e.command:lower():match('^/mist%s+split%s+(%S+)'), store.data.chat2
        what = ({ ls = 'linkshell', tell = 'tells' })[what] or what
        if what == 'off' or (not what and o.on) then o.on = false; reclaim(); save(); say('one chat window again.')
        elseif not what or T.split(o, what) then o.on = true; reclaim(); save(); say('second chat window: ' .. T.name2(o) .. '. /mist edit moves it, /mist split off puts it away.')
        else say('/mist split battle | linkshell | party | tells | off. More choices in /mist, under Second chat.') end
    elseif Y.pieces[a] then
        local o = store.data[a]
        o.on = not o.on; reclaim(); save()
        say(('%s: %s'):format(Y.pieces[a].name, o.on and 'on.' or 'off. /mist ' .. typed .. ' brings it back.'))
    else
        if a ~= 'commands' then say("there is no /mist " .. a .. '. These work:') end
        for _, t in ipairs({ '/mist opens the settings. /mist edit moves and resizes the pieces.',
            'On or off: /mist party, target, status, map, chat, menu, cast, xp, cooldowns, skillchains, monster, dps, enmity, dynamis, portrait, radio, loot, hotbar, crossbar, bag, gil, macros, helpline, balloon, buffs, watch, session, nms, automaton',
            'Your own map pins: /mist pin NOTE puts one where you stand, /mist pin off, /mist pin name NOTE, /mist pins lists them',
            'NM timers: /mist nms list or clear',
            'Item watch: /mist watch Beehive Chip 12, watch low Shihei 30, watch off NAME, list or clear',
            'Looks: /mist skin NAME, /mist font NAME or a size like 120, /mist layout ffxiv or back',
            'Hotbar setups: /mist hotbar save, load, delete, undo or list',
            'Keys: /mist keys. In a macro: /mist open equipment, /mist tab, /mist tab back',
            'Gear sets: /mist sets, /mist set NAME, list or save NAME',
            'Outfits: /mist outfits, /mist outfit NAME, off, list or save NAME',
            'Second chat: /mist split battle, linkshell, party, tells or off',
            'Pages: /mist ah, squad, prestige. Radio: /mist radio play, pause, next or back',
            'What\'s new: /mist new. Codes for others: /mist share. The last run: /mist summary. /mist session reset',
            'More: /mist welcome (the first choices again), /mist dps reset, /mist update, /mist record, /mist reset' }) do say(t) end
    end
    return true
end)
