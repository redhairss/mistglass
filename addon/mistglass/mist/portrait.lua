-- Your portrait: the ready-made ones, and players' own pictures. Their pictures are copied into
-- settings\addons\mistglass\portraits, so an update never touches them. Nothing is sent anywhere.
local ffi, d3d, L = require('ffi'), require('d3d8'), require('mist.lib')
local F = { note = nil }
F.READY = { { 'swordsman', 'Swordsman' }, { 'mage', 'Mage' }, { 'knight', 'Knight' }, { 'archer', 'Archer' }, { 'wizard', 'Wizard' }, { 'huntress', 'Huntress' }, { 'giant', 'Giant' }, { 'ninja', 'Ninja' } }
local BY_RACE = { 'swordsman', 'mage', 'knight', 'archer', 'wizard', 'wizard', 'huntress', 'giant' }
local KINDS = { png = true, jpg = true, jpeg = true, bmp = true }
local MOST, PIXELS = 25 * 1024 * 1024, 40e6           -- (the game is a 32-bit program: a huge photo could use up its memory)

function F.dir() return vana.paths.install .. '\\settings\\addons\\mistglass\\portraits' end
local function kind(name) return (name:lower():match('%.(%w+)$')) end
local function stem(name) return (name:gsub('%.%w+$', '')) end
F.stem = stem

local mine
function F.refresh() mine = nil end
function F.mine()                                     -- the player's own pictures
    if mine then return mine end
    mine = {}
    local ok, names = pcall(vana.fs.list, F.dir(), '', 'files')
    for _, n in ipairs(ok and names or {}) do if KINDS[kind(n) or ''] then mine[#mine + 1] = n end end
    table.sort(mine, function (a, b) return a:lower() < b:lower() end)
    return mine
end
-- which picture: the one you picked, else one of yours named after your character, else one that fits your race
function F.which(pick, me, race)
    if pick:sub(1, 5) == 'mine/' then
        for _, n in ipairs(F.mine()) do if n == pick:sub(6) then return pick end end
    else
        for _, r in ipairs(F.READY) do if pick == r[1] then return pick end end
    end
    for _, n in ipairs(F.mine()) do if me and me ~= '' and stem(n):lower() == me:lower() then return 'mine/' .. n end end
    return BY_RACE[race or 0] or 'swordsman'
end

local function read(path)
    local f = io.open(path, 'rb')
    if not f then return nil, 'it could not be opened' end
    local n = f:seek('end')
    if n > MOST then f:close(); return nil, 'it is over 25 MB' end
    f:seek('set'); local b = f:read('*a'); f:close()
    if not b or #b == 0 then return nil, 'it is empty' end
    return b
end
function F.size(d)                                    -- a picture's width and height, from its first bytes
    local function be(i, n) local v = 0; for j = i, i + n - 1 do v = v * 256 + (d:byte(j) or 0) end return v end
    local function le(i) return (d:byte(i) or 0) + (d:byte(i + 1) or 0) * 256 + (d:byte(i + 2) or 0) * 65536 + (d:byte(i + 3) or 0) * 16777216 end
    if d:sub(1, 8) == '\137PNG\r\n\26\n' then return be(17, 4), be(21, 4) end
    if d:sub(1, 2) == 'BM' then
        local w, h = le(19), le(23)
        return w, h >= 2147483648 and 4294967296 - h or h     -- (a negative height: stored from the top)
    end
    if d:sub(1, 2) == '\255\216' then                  -- JPG: its parts, up to the one with the size
        local i = 3
        while i < #d do
            if d:byte(i) ~= 255 then return nil end
            local m = d:byte(i + 1)
            if not m then return nil end
            if m == 255 then i = i + 1
            elseif m == 1 or m >= 208 and m <= 216 then i = i + 2
            elseif m >= 192 and m <= 207 and m ~= 196 and m ~= 200 and m ~= 204 then return be(i + 7, 2), be(i + 5, 2)
            else local n = be(i + 2, 2); if n < 2 then return nil end i = i + 2 + n end
        end
    end
end
function F.decode(data, w, h)                         -- shrunk well, to the size it's drawn at
    local ptr = ffi.new('IDirect3DTexture8*[1]')
    local hr = ffi.C.D3DXCreateTextureFromFileInMemoryEx(d3d.get_device(), data, #data, w, h, 1, 0,
        ffi.C.D3DFMT_A8R8G8B8, ffi.C.D3DPOOL_MANAGED, ffi.C.D3DX_DEFAULT, ffi.C.D3DX_DEFAULT, 0, nil, nil, ptr)
    if hr ~= ffi.C.S_OK then return nil end
    local keep = d3d.gc_safe_release(ffi.cast('IDirect3DTexture8*', ptr[0]))
    return { keep = keep, ptr = tonumber(ffi.cast('uint32_t', keep)) }
end
local function check(data)
    local ok, w, h = pcall(F.size, data)
    if not ok or not w or w < 1 or h < 1 then return nil, 'it is not a PNG, JPG or BMP picture the game can read' end
    if w * h > PIXELS then return nil, 'it is too big (over 40 megapixels)' end
    return w, h
end
local function load(which, side)
    local path = which:sub(1, 5) == 'mine/' and F.dir() .. '\\' .. which:sub(6) or L.root .. 'art\\portraits\\' .. which .. '.png'
    local data, why = read(path)
    if not data then return nil, why end
    local w, h = check(data)
    if not w then return nil, h end
    local tw, th = side, side                         -- the shorter side is `side`; a long picture keeps its shape
    if w > h then tw = math.min(side * 4, math.floor(side * w / h + 0.5)) else th = math.min(side * 4, math.floor(side * h / w + 0.5)) end
    local t = F.decode(data, tw, th)
    if not t then return nil, 'the game could not read it' end
    t.w, t.h, t.side = w, h, side
    return t
end
-- the picture for a use ('plate' or a small one in the settings), read again only when it or its size changes
local held, busy = {}, 0
function F.get(use, which, side)
    side = math.min(1024, math.max(32, math.ceil(side / 32) * 32))
    local c, now = held[use], os.clock()
    if c and c.which == which and (c.side == side or now - c.at < 0.5) then return c.tex or nil, c.why end
    if use ~= 'plate' and now == busy then return c and c.which == which and c.tex or nil end    -- (one small one a frame)
    busy = now
    local ok, t, why = pcall(load, which, side)
    if not ok then t, why = nil, tostring(t) end
    held[use] = { which = which, side = side, at = now, tex = t or false, why = why }
    return t, why
end
function F.drop(all) for u in pairs(held) do if all or u ~= 'plate' then held[u] = nil end end end
-- the square of the picture to show: zoom 1 = as much as fits, px and py = which part (0 to 1)
function F.crop(t, zoom, px, py)
    local s = math.min(t.w, t.h) / math.max(1, zoom)
    local u, v = s / t.w, s / t.h
    return (1 - u) * px, (1 - v) * py, (1 - u) * px + u, (1 - v) * py + v
end

-- the player's own picture: Windows' Open dialog, then a copy in our folder. Returns its pick, or nil and why (nil: cancelled)
function F.add(path)
    if not path then
        local block = vana.window and vana.window.block_mouse
        if block then pcall(block, true, 600000) end   -- (the game waits while the dialog is open)
        local ok, got = pcall(vana.ui.open_file, 'Choose your portrait', '*.png;*.jpg;*.jpeg;*.bmp')
        if block then pcall(block, true, 400) end
        if not ok then return nil, 'the file window could not be opened. Put the picture in the portraits folder instead' end
        if not got then return nil end
        path = got
    end
    local name = path:match('([^\\/]+)$') or ''
    if not KINDS[kind(name) or ''] then return nil, 'only PNG, JPG and BMP pictures work' end
    local data, why = read(path)
    if not data then return nil, why end
    local w, bad = check(data)
    if not w then return nil, bad end
    local fine, tex = pcall(F.decode, data, 32, 32)
    if not fine or not tex then return nil, 'the game cannot open this one. Save it again as a normal PNG or JPG' end
    local base = stem(name):gsub('[^%w%-_ ]', '_'):sub(1, 40)
    if not base:find('%w') then base = 'portrait' end
    if not vana.fs.create_dir(F.dir()) and not vana.fs.is_dir(F.dir()) then return nil, 'the portraits folder could not be made' end
    F.refresh()
    local file, n = base .. '.' .. kind(name), 1
    while vana.fs.exists(F.dir() .. '\\' .. file) do   -- (never over another picture; the same one again is simply picked)
        if read(F.dir() .. '\\' .. file) == data then return 'mine/' .. file end
        n = n + 1; file = base .. '-' .. n .. '.' .. kind(name)
    end
    local ok, err = vana.fs.write(F.dir() .. '\\' .. file, data)
    if not ok then return nil, 'it could not be saved: ' .. tostring(err) end
    return 'mine/' .. file
end
return F
