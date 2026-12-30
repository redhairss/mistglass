-- Drawing: textures, stretchable panels, text. Everything is drawn in screen pixels.
local ffi, d3d, imgui = require('ffi'), require('d3d8'), require('imgui')
local L = { tex = {}, a = 1, outline = 1, edge = { 0.02, 0.09, 0.23 }, glow = { 0.05, 0.26, 0.52 } }
local root = (addon.path:gsub('[\\/]+$', '')) .. '\\'
L.root = root

function L.load(file)
    local f = io.open(root .. file, 'rb')
    if not f then return nil end
    local data = f:read('*a'); f:close()
    return L.texture(data)
end
function L.texture(data)
    local ptr = ffi.new('IDirect3DTexture8*[1]')
    local hr = ffi.C.D3DXCreateTextureFromFileInMemoryEx(d3d.get_device(), data, #data, 0xFFFFFFFF, 0xFFFFFFFF, 1, 0,
        ffi.C.D3DFMT_A8R8G8B8, ffi.C.D3DPOOL_MANAGED, ffi.C.D3DX_DEFAULT, ffi.C.D3DX_DEFAULT, 0, nil, nil, ptr)
    if hr ~= ffi.C.S_OK then return nil end
    local keep = d3d.gc_safe_release(ffi.cast('IDirect3DTexture8*', ptr[0]))
    return { keep = keep, ptr = tonumber(ffi.cast('uint32_t', keep)) }
end
-- a picture by name, loaded once; false when it can't be
function L.get(name)
    local t = L.tex[name]
    if t == nil then
        local ok, r
        if L.skin and name:sub(1, 6) == 'glass/' then ok, r = pcall(L.load, 'art\\skins\\' .. L.skin .. '\\' .. name:sub(7) .. '.png') end
        if not (ok and r) then ok, r = pcall(L.load, 'art\\' .. name:gsub('/', '\\') .. '.png') end
        t = ok and r or false
        L.tex[name] = t
        if not t then print('Mistglass: missing picture ' .. name) end
    end
    return t
end

-- another skin: its pictures are read as they're needed. The ones before are kept until the next change: this frame may still draw them
function L.reskin()
    L.before = {}
    for name, t in pairs(L.tex) do if name:sub(1, 6) == 'glass/' then L.before[name] = t end end
    for name in pairs(L.before) do L.tex[name] = nil end
end

-- A fancy skin's picture has its own shape: parts of it stand out past the place it's drawn at. Its line in mist\\fancy.lua says
-- w, h = the picture; box = where in it that place is; x, y = the bands that repeat to fill a wide or tall one (every other
-- one turned round, so they join); mid = what is between two bands is left out where there's no room for it (both sides mirror each
-- other, so they join too); u = its size for a corner's size; without bands the box is fitted to the place.
function L.shaped(name) return L.fancy and L.fancy[name:sub(7)] end
local function spans(at, long, p0, p1, bands, s, less)       -- -> { screen from, to, picture from, to }...
    local out, fixed = {}, p1 - p0
    for _, b in ipairs(bands) do fixed = fixed - (b[2] - b[1]) end
    fixed = fixed - (less or 0)
    local each = (long - fixed * s) / #bands           -- (what is left is shared out)
    return function(first, last)
        local pos, from = at - (p0 - first) * s, first
        for nth, b in ipairs(bands) do
            local e = pos + (nth > 1 and less and 0 or b[1] - from) * s
            if e > pos then out[#out + 1] = { pos, e, from, b[1] } end
            local n = math.max(1, math.min(7, math.floor(each / ((b[2] - b[1]) * s) + 0.5)))
            if n % 2 == 0 then n = n - 1 end
            for i = 1, n do
                local a, z = b[1], b[2]
                if i % 2 == 0 then a, z = z, a end
                out[#out + 1] = { e + each * (i - 1) / n, e + each * i / n, a, z }
            end
            pos, from = e + each, b[2]
        end
        out[#out + 1] = { pos, pos + (last - from) * s, from, last }
        return out
    end
end
function L.shape(dl, name, q, x, y, w, h, s, a, r, g, b, hollow)
    local t = L.get(name)
    if not t then return end
    local col, B = L.rgba(r or 1, g or 1, b or 1, a), q.box
    if not (q.x or q.y) then
        local sx, sy = w / (B[3] - B[1]), h / (B[4] - B[2])
        dl:AddImage(t.ptr, { x - B[1] * sx, y - B[2] * sy }, { x + (q.w - B[1]) * sx, y + (q.h - B[2]) * sy }, { 0, 0 }, { 1, 1 }, col)
        return
    end
    local function fixed(p0, p1, bands) local f = p1 - p0; for _, c in ipairs(bands or {}) do f = f - (c[2] - c[1]) end return f end
    local fx, fy = q.x and fixed(B[1], B[3], q.x), fixed(B[2], B[4], q.y)
    if not q.x then s = w / (B[3] - B[1]); fx = w * 0.96 / s end       -- (one that is always as wide as its place)
    local less = q.x and q.mid and #q.x == 2 and w * 0.96 < fx * s and q.x[2][1] - q.x[1][2] or nil
    fx = fx - (less or 0)
    s = math.min(s, w * 0.96 / fx, q.y and h * 0.96 / fy or s)
    local wide = w / (B[3] - B[1])
    local X = q.x and spans(x, w, B[1], B[3], q.x, s, less)(0, q.w) or { { x - B[1] * wide, x + (q.w - B[1]) * wide, 0, q.w } }
    local sy = q.y and s or h / (B[4] - B[2])
    local Y = q.y and spans(y, h, B[2], B[4], q.y, s)(0, q.h) or { { y - B[2] * sy, y + (q.h - B[2]) * sy, 0, q.h } }
    local function mid(i, j) return i > 1 and i < #X and j > 1 and j < #Y end
    if #X > 2 and #Y > 2 and not hollow then                          -- the panel itself, in one piece
        local c, l, m, f = B[1] + (B[3] - B[1]) / 2, #X, #Y, q.y[1]
        dl:AddImage(t.ptr, { X[2][1], Y[2][1] }, { X[l - 1][2], Y[m - 1][2] }, { (c - 2) / q.w, f[1] / q.h }, { (c + 2) / q.w, f[2] / q.h }, col)
    end
    for i, u in ipairs(X) do for j, v in ipairs(Y) do
        if u[2] - u[1] > 0.01 and v[2] - v[1] > 0.01 and not mid(i, j) then
            dl:AddImage(t.ptr, { u[1], v[1] }, { u[2], v[2] }, { u[3] / q.w, v[3] / q.h }, { u[4] / q.w, v[4] / q.h }, col)
        end
    end end
end

local function byte(v) return math.floor(math.max(0, math.min(1, v)) * 255 + 0.5) end
function L.rgba(r, g, b, a) return byte((a or 1) * L.a) * 0x1000000 + byte(b) * 0x10000 + byte(g) * 0x100 + byte(r) end
function L.image(dl, name, x, y, w, h, a, r, g, b)
    local t = L.get(name)
    if L.laid then L.laid(name, x, y, w, h, a) end
    local q = L.shaped(name)
    if q then return L.shape(dl, name, q, x, y, w, h, h / (q.box[4] - q.box[2]), a, r, g, b) end
    if t then dl:AddImage(t.ptr, { x, y }, { x + w, y + h }, { 0, 0 }, { 1, 1 }, L.rgba(r or 1, g or 1, b or 1, a)) end
end
-- a panel stretched from its middle, its corners kept: u, v = how much of the picture a corner is; c = its size here
function L.panel(dl, name, x, y, w, h, u, v, c, a)
    local t = L.get(name)
    if not t then return end
    if L.laid then L.laid(name, x, y, w, h, a) end
    local cx, cy = math.min(c, w / 2), math.min(c, h / 2)
    local X, Y = { x, x + cx, x + w - cx, x + w }, { y, y + cy, y + h - cy, y + h }
    local U, V = { 0, u, 1 - u, 1 }, { 0, v, 1 - v, 1 }
    local col = L.rgba(1, 1, 1, a)
    for i = 1, 3 do
        for j = 1, 3 do
            if X[i + 1] > X[i] and Y[j + 1] > Y[j] then
                dl:AddImage(t.ptr, { X[i], Y[j] }, { X[i + 1], Y[j + 1] }, { U[i], V[j] }, { U[i + 1], V[j + 1] }, col)
            end
        end
    end
end

-- a framed panel: metal corners kept (u, v of the picture; c pixels here) and, with gem, the jewel in the middle of the top and bottom
function L.frame(dl, name, x, y, w, h, u, v, c, gem, a)
    local t = L.get(name)
    if not t then return end
    if L.laid then L.laid(name, x, y, w, h, a) end
    local q = L.shaped(name)
    if q then return L.shape(dl, name, q, x, y, w, h, c * q.u, a) end
    c = math.min(c, w / 3, h / 2.2)
    local X, U = { x, x + c, x + w - c, x + w }, { 0, u, 1 - u, 1 }
    if gem then
        local g = c * gem / u
        X, U = { x, x + c, x + w / 2 - g, x + w / 2 + g, x + w - c, x + w }, { 0, u, 0.5 - gem, 0.5 + gem, 1 - u, 1 }
    end
    local Y, V = { y, y + c, y + h - c, y + h }, { 0, v, 1 - v, 1 }
    local col = L.rgba(1, 1, 1, a)
    for i = 1, #X - 1 do for j = 1, 3 do
        if X[i + 1] > X[i] and Y[j + 1] > Y[j] then dl:AddImage(t.ptr, { X[i], Y[j] }, { X[i + 1], Y[j + 1] }, { U[i], V[j] }, { U[i + 1], V[j + 1] }, col) end
    end end
end
-- only the metal of a frame: its corners, and thin strips of its sides (m = how much of the corner's size is metal)
function L.border(dl, name, x, y, w, h, u, v, c, gem)
    local t = L.get(name)
    if not t then return end
    local q = L.shaped(name)
    if q then return L.shape(dl, name, q, x, y, w, h, c * q.u, 1, 1, 1, 1, true) end
    local m = 0.30
    local col, d = L.rgba(1, 1, 1), c * m
    local g = c * gem / u
    local function im(x0, y0, x1, y1, u0, v0, u1, v1) dl:AddImage(t.ptr, { x0, y0 }, { x1, y1 }, { u0, v0 }, { u1, v1 }, col) end
    for j = 0, 1 do                                                 -- top and bottom, then the sides
        local y0, v0, v1 = j == 0 and y or y + h - d, j == 0 and 0 or 1 - v * m, j == 0 and v * m or 1
        im(x, y0, x + c, y0 + d, 0, v0, u, v1); im(x + w - c, y0, x + w, y0 + d, 1 - u, v0, 1, v1)
        im(x + c, y0, x + w / 2 - g, y0 + d, u, v0, 0.5 - gem, v1); im(x + w / 2 - g, y0, x + w / 2 + g, y0 + d, 0.5 - gem, v0, 0.5 + gem, v1); im(x + w / 2 + g, y0, x + w - c, y0 + d, 0.5 + gem, v0, 1 - u, v1)
        local x0, u0, u1 = j == 0 and x or x + w - d, j == 0 and 0 or 1 - u * m, j == 0 and u * m or 1
        im(x0, y + d, x0 + d, y + c, u0, v * m, u1, v); im(x0, y + c, x0 + d, y + h - c, u0, v, u1, 1 - v); im(x0, y + h - c, x0 + d, y + h - d, u0, 1 - v, u1, 1 - v * m)
    end
end
-- a bar with ends that keep their shape: u = how much of the picture an end is, ratio = its width for this height
function L.three(dl, name, x, y, w, h, u, ratio, a)
    local t = L.get(name)
    if not t then return end
    if L.laid then L.laid(name, x, y, w, h, a) end
    local q = L.shaped(name)
    if q then return L.shape(dl, name, q, x, y, w, h, h / (q.box[4] - q.box[2]), a) end
    local c, col = math.min(h * ratio, w / 2), L.rgba(1, 1, 1, a)
    dl:AddImage(t.ptr, { x, y }, { x + c, y + h }, { 0, 0 }, { u, 1 }, col)
    if w > c * 2 then dl:AddImage(t.ptr, { x + c, y }, { x + w - c, y + h }, { u, 0 }, { 1 - u, 1 }, col) end
    dl:AddImage(t.ptr, { x + w - c, y }, { x + w, y + h }, { 1 - u, 0 }, { 1, 1 }, col)
end
function L.shadow(dl, x, y, w, h, k)             -- a soft shadow under a panel
    for i = 1, 5 do
        local g = i * 3 * k
        dl:AddRectFilled({ x - g + 3 * k, y - g + 6 * k }, { x + w + g + 3 * k, y + h + g + 6 * k }, L.rgba(0, 0.02, 0.06, 0.09), 14 * k + g)
    end
end
-- a bare window over our drawing, so the mouse can use it: hover, click, wheel, mouse x, y, right click
local FLAGS = 1 + 2 + 4 + 8 + 16 + 32 + 128 + 256 + 4096 + 8192 + 65536 + 131072   -- it never takes the keyboard
-- a line to type in: true once Enter is pressed (64 is "Enter ends it" in this ImGui; it was 32, which now means something
-- else, so a box shut after every letter)
function L.typed(id, box, most)
    local done = imgui.InputText(id, box, most, 64)
    return done and (not imgui.IsKeyPressed or imgui.IsKeyPressed(525)) and true or false
end
-- VanaCore can move and scale any add-on's ImGui windows (its Addon Scale, the Addon View, /vana layout) without the add-on
-- knowing. Ours can't be seen, so only the clicks would move away from the picture. So what counts is where the mouse is on
-- the picture; the window only keeps the click from the game, and where it isn't, zones do.
local turn, astray, right_on, taken, zones, was = 0, -9, -9, -9, {}, {}
function L.turn() turn = turn + 1; zones, was = {}, zones end          -- (a new frame)
local function within(r, mx, my) return mx >= r[1] and mx < r[1] + r[3] and my >= r[2] and my < r[2] + r[4] end
-- item = ImGui says it's hovered; top = it lies over all the others (L.cover: its place, where the others hear nothing)
function L.hovers(item, x, y, w, h, mx, my, top)
    local r = { x, y, w, h }
    if not within(r, mx, my) then if item then astray = turn end return false end
    if not top and L.cover and within(L.cover, mx, my) then if item then right_on = turn end return false end
    if item then right_on = turn; return true end
    local ok, any = pcall(imgui.IsWindowHovered, 4)                     -- (4: any window at all)
    if not ok then return false end
    if any and turn - astray > 1 and not (top and turn - right_on <= 1) then return false end       -- (somebody else's lies over it)
    if taken == turn and not top then return false end
    taken = turn; zones[#zones + 1] = r
    return true
end
function L.events()                                -- (a press on the picture, beside its window: not the game's)
    vana.on('mouse', function (kind, x, y, _, blocked)
        if blocked or not (kind == 1 or kind == 4 or kind == 10) then return end
        for _, z in ipairs(was) do if within(z, x, y) then return true end end
        for _, z in ipairs(zones) do if within(z, x, y) then return true end end
    end)
end
function L.mouse(name, x, y, w, h)
    local px, py = imgui.GetMousePos()             -- (asked outside the window: inside a scaled one it could be the window's own)
    imgui.SetNextWindowPos({ x, y }, 1); imgui.SetNextWindowSize({ w, h }, 1)
    imgui.PushStyleVar(ImGuiStyleVar_WindowPadding, { 0, 0 })
    local hover, click, wheel, mx, my, right = false, false, 0, 0, 0, false
    if imgui.Begin('Mistglass ' .. name, { true }, FLAGS) then
        imgui.InvisibleButton(name, { w, h })
        hover = L.hovers(imgui.IsItemHovered(), x, y, w, h, px or -1, py or -1)
        click = hover and imgui.IsMouseClicked(0) or false        -- as the button goes down, not once it's let go
        right = hover and imgui.IsMouseClicked(1) or false
        if hover or click then wheel = imgui.GetIO().MouseWheel or 0; mx, my = px, py end
    end
    imgui.End(); imgui.PopStyleVar(1)
    return hover, click, wheel, mx, my, right
end

-- a press handed to the game's window. It takes none for a moment after another one: tried again each frame until it does
local presses = {}
-- the game's own names for left and right are the other way round: pressing right is heard as 'left' (measured in recordings)
local SIDES = { left = 'right', right = 'left' }
function L.side(what) return SIDES[what] or what end
function L.press(window, row, event)
    presses[#presses + 1] = { w = window, r = row, e = event, at = os.clock() }
    L.pressing()
end
function L.pressing()
    local p = presses[1]
    if not p then return end
    local ok, took = pcall(vana.gameui.press, p.w, p.r, L.side(p.e))
    if (ok and took) or os.clock() - p.at > 0.6 then table.remove(presses, 1) end
end
-- an item's data: VanaCore's tables (vana.gamedata.items, made from CatsEyeXI's files), else this game's own files
-- (vana.game.item): items a server made itself (ours: the Bulwark of Forever) are only in the second
local own, told = {}, {}
local function note(id, what)
    if told[id .. what] then return end
    told[id .. what] = true
    pcall(vana.log, string.format('mistglass item %d: %s', id, what))
end
function L.itemdata(id, quiet)                     -- quiet: one of many looked through, so nothing about it goes in the log
    if not id or id <= 0 or id >= 65535 then return nil end
    local ok, i = pcall(function () return vana.gamedata.items[id] end)
    if ok and i then return i end
    if own[id] == nil then
        own[id] = false
        local okG, g = pcall(function () return vana.game and vana.game.item and vana.game.item(id) end)
        if okG and type(g) == 'table' and g.name then
            g.shield_size = g.shield_size
            g.category = (g.slots or 0) ~= 0 and (((g.damage or 0) > 0 or (g.skill or 0) > 0) and 'weapon' or 'armor') or g.category
            g.own = true
            own[id] = g
            if not quiet then note(id, string.format('not in VanaCore\'s tables; from the game\'s own files: "%s" slots %s level %s jobs %s',
                g.name, tostring(g.slots), tostring(g.level), tostring(g.jobs))) end
        elseif not quiet then
            note(id, 'in neither VanaCore\'s tables nor the game\'s own files (' .. tostring(okG and g or 'error') .. ')')
        end
    end
    return own[id] or nil
end

-- an item's own icon, read from the game once
local icons = {}
local function icon_from(bytes, size)
    local ptr = ffi.new('IDirect3DTexture8*[1]')
    if ffi.C.D3DXCreateTextureFromFileInMemoryEx(d3d.get_device(), bytes, size, 0xFFFFFFFF, 0xFFFFFFFF, 1, 0,
        ffi.C.D3DFMT_A8R8G8B8, ffi.C.D3DPOOL_MANAGED, ffi.C.D3DX_DEFAULT, ffi.C.D3DX_DEFAULT, 0xFF000000, nil, nil, ptr) ~= ffi.C.S_OK then return nil end
    local keep = d3d.gc_safe_release(ffi.cast('IDirect3DTexture8*', ptr[0]))
    return { keep = keep, ptr = tonumber(ffi.cast('uint32_t', keep)) }
end
function L.listed(id) local ok, i = pcall(function () return vana.gamedata.items[id] end); return ok and i or nil end      -- (in VanaCore's own tables: quick to ask)
function L.item(dl, id, x, y, size, a)
    if icons[id] == nil then
        icons[id] = false
        pcall(function ()
            local item = AshitaCore:GetResourceManager():GetItemById(id)
            icons[id] = icon_from(item.Bitmap, item.ImageSize) or false
        end)
        if not icons[id] then                    -- (an item the resource manager hasn't: read from its DAT instead)
            local ok, bmp = pcall(function () return vana.ashita and vana.ashita.item_icon and vana.ashita.item_icon(id) end)
            if ok and type(bmp) == 'string' and #bmp > 0 then
                icons[id] = icon_from(bmp, #bmp) or false
                note(id, icons[id] and ('icon read from its DAT (' .. #bmp .. ' bytes)') or ('its DAT\'s icon (' .. #bmp .. ' bytes) would not load'))
            elseif own[id] then
                note(id, 'no icon anywhere (' .. tostring(ok and (bmp == '' and 'empty' or type(bmp)) or bmp) .. ')')
            end
        end
    end
    if icons[id] then dl:AddImage(icons[id].ptr, { x, y }, { x + size, y + size }, { 0, 0 }, { 1, 1 }, L.rgba(1, 1, 1, a)) end
    return icons[id] and true or false
end

-- the letterings to pick from: key (its files are Mistglass<key>-Medium and -Bold), the name shown. The first is Mistglass's own.
L.FONTS = { { 'Sans', 'Mistglass' }, { 'Clear', 'Atkinson Hyperlegible' }, { 'Open', 'Lexend' }, { 'Screen', 'Inter' }, { 'Round', 'Nunito' }, { 'Scholar', 'Scholar' }, { 'Sturdy', 'Fira Sans' },
    { 'Plain', 'Noto Sans' }, { 'Soft', 'Rubik' }, { 'Primer', 'Primer' }, { 'Journal', 'Journal' }, { 'SecretCode', 'Secret Code (joke)' } }
L.font, L.words = 'Sans', 1                   -- the one in use, and how big words are (1 = as drawn)
local font, tried = {}, {}
local function load(k, f)
    if not tried[k] then tried[k] = true; local ok, r = pcall(imgui.AddFontFromFileTTF, root .. 'fonts\\' .. f, 24); font[k] = ok and r or nil end
    return font[k]
end
local function own(key, bold) return load(key .. (bold and '+' or ''), 'Mistglass' .. key .. (bold and '-Bold.ttf' or '-Medium.ttf')) end
function L.fonts() own('Sans'); own('Sans', true); load('wide', 'MistglassWide-Medium.ttf') end
-- bold: true, 'wide' (numbers and capitals of the FFXIV-style skin, in Mistglass's own lettering), or { key } for that lettering whatever is picked
local function face(bold)
    if type(bold) == 'table' then return own(bold[1]) or font.Sans end
    if bold == 'wide' and L.font == 'Sans' then return font.wide or font.Sans end
    bold = bold == true
    return own(L.font, bold) or own('Sans', bold) or font.Sans
end
function L.lettering(key, words)              -- what the settings say; anything unknown is Mistglass's own
    local known = false
    for _, f in ipairs(L.FONTS) do known = known or f[1] == key end
    L.font, L.words = known and key or 'Sans', math.max(0.8, math.min(1.5, tonumber(words) or 1))
end
function L.width(s, size, bold)
    local f = face(bold)
    s, size = tostring(s), size * L.words
    local pushed = f and pcall(imgui.PushFont, f, size)
    local w = imgui.CalcTextSize(s)
    if pushed then imgui.PopFont() end
    return w
end
-- a size that fits the room there is: for numbers in tight places, when words are set bigger or another lettering is wider
function L.fit(s, size, room, bold)
    local w = L.width(s, size, bold)
    return w > room and size * math.max(0.3, room / w) or size
end
-- words shortened to the room there is
function L.cut(s, size, room, bold)
    if L.width(s, size, bold) <= room then return s end
    while #s > 3 and L.width(s .. '..', size, bold) > room do s = s:sub(1, -2) end
    return (s:gsub('[ ,]+$', '')) .. '..'
end
-- words over as many lines as they need
function L.wrap(s, size, w)
    local out = {}
    for part in (s .. '\n'):gmatch('(.-)%s*\n') do
        local l = ''
        for word in part:gmatch('%S+') do
            local try = l == '' and word or l .. ' ' .. word
            if l ~= '' and L.width(try, size) > w then out[#out + 1] = l; l = word else l = try end
        end
        if l ~= '' then out[#out + 1] = l end
    end
    return out
end
-- letters with a navy edge and a soft blue glow; align 0 left, 0.5 middle, 1 right; light = fewer passes (chat). Returns the width.
local EDGE = { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 }, { 0, -1.3 }, { 0, 1.3 }, { -1.3, 0 }, { 1.3, 0 } }
local GLOW = { { -2.3, 0 }, { 2.3, 0 }, { 0, -2.3 }, { 0, 2.6 } }
function L.text(dl, s, x, y, size, col, align, bold, a, light)
    s = tostring(s)
    local f = face(bold)
    y, size = y - size * (L.words - 1) / 2, size * L.words          -- (bigger words grow around their middle)
    local pushed = f and pcall(imgui.PushFont, f, size)
    local w = imgui.CalcTextSize(s)
    x = math.floor(x - w * (align or 0) + 0.5); y = math.floor(y + 0.5)
    local inked = L.paper and L.paper(x + w / 2, y + size / 2)
    if inked then col = L.ink(col)                       -- (on paper: no edge)
    elseif L.outline > 0 then
        local o, k = math.max(1, size / 22), L.outline * (a or 1)
        if not light then
            local glow = L.rgba(L.glow[1], L.glow[2], L.glow[3], 0.34 * k)
            for _, d in ipairs(GLOW) do dl:AddText({ x + d[1] * o, y + d[2] * o }, glow, s) end
        end
        local edge = L.rgba(L.edge[1], L.edge[2], L.edge[3], (light and 0.8 or 0.72) * k)
        for i = light and 1 or 1, light and 4 or 8 do dl:AddText({ x + EDGE[i][1] * o, y + EDGE[i][2] * o }, edge, s) end
    end
    dl:AddText({ x, y }, L.rgba(col[1], col[2], col[3], a), s)
    if pushed then imgui.PopFont() end
    return w
end
-- the left part of a picture, as wide as it is full
function L.part(dl, name, x, y, w, h, part, a, r, g, b)
    local t = L.get(name)
    part = math.max(0, math.min(1, part))
    if L.laid then L.laid(name, x, y, w, h, a) end
    if t and part > 0 then dl:AddImage(t.ptr, { x, y }, { x + w * part, y + h }, { 0, 0 }, { part, 1 }, L.rgba(r or 1, g or 1, b or 1, a)) end
end
-- a value that glides to where it's going
local eased = {}
function L.ease(key, to, speed)
    local now, e = os.clock(), eased[key]
    if not e or now - e.t > 1 then e = { v = to, t = now }; eased[key] = e end
    e.v = e.v + (to - e.v) * (1 - math.exp(-(now - e.t) * (speed or 8)))
    if math.abs(to - e.v) < 0.002 then e.v = to end
    e.t = now
    return e.v
end
L.WHITE, L.SOFT, L.GOLD = { 0.95, 0.98, 1.0 }, { 0.74, 0.87, 0.97 }, { 1.0, 0.86, 0.45 }
L.RED, L.YELLOW, L.GREY = { 1.0, 0.42, 0.36 }, { 1.0, 0.88, 0.40 }, { 0.55, 0.60, 0.66 }

return L
