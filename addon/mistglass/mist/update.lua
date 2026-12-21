-- New versions: looks for one on GitHub, says so in a small glass window, and installs it when you say yes.
-- Only the files that changed are fetched. Each is checked (SHA-256) before anything of yours is touched, and if a file
-- can't be written the old ones go back. files.json lists what this version holds; the same list comes with each release.
local bit, L = require('bit'), require('mist.lib')
local U = { state = 'idle', shown = false, note = '', part = 0 }
local LIST = 'https://github.com/redhairss/mistglass/releases/latest/download/files.json'
local FILES = 'https://raw.githubusercontent.com/redhairss/mistglass/v%s/addon/mistglass/%s'
local PAGE = 'github.com/redhairss/mistglass/releases'

local band, bxor, rol, ror, rshift, bnot, tobit = bit.band, bit.bxor, bit.rol, bit.ror, bit.rshift, bit.bnot, bit.tobit
local K, H0 = {}, {}
do                                              -- SHA-256's constants: the first primes' roots
    local n, p = 0, 2
    local function frac(v) return tobit(math.floor((v - math.floor(v)) * 4294967296)) end
    local function cube(v)                      -- (v ^ (1/3) alone is a digit short for some)
        local r = v ^ (1 / 3)
        return r - (r * r * r - v) / (3 * r * r)
    end
    while n < 64 do
        local prime = true
        for d = 2, math.floor(math.sqrt(p)) do if p % d == 0 then prime = false break end end
        if prime then n = n + 1; K[n] = frac(cube(p)); if n <= 8 then H0[n] = frac(math.sqrt(p)) end end
        p = p + 1
    end
end
function U.sha256(s)
    local len = #s
    s = s .. '\128' .. ('\0'):rep((55 - len) % 64)
    local bits, tail = len * 8, {}
    for i = 8, 1, -1 do tail[i] = string.char(bits % 256); bits = math.floor(bits / 256) end
    s = s .. table.concat(tail)
    local h, w = { unpack(H0) }, {}
    for at = 1, #s, 64 do
        for i = 1, 16 do
            local a, b, c, d = s:byte(at + i * 4 - 4, at + i * 4 - 1)
            w[i] = tobit(a * 16777216 + b * 65536 + c * 256 + d)
        end
        for i = 17, 64 do
            local x, y = w[i - 15], w[i - 2]
            w[i] = tobit(w[i - 16] + bxor(ror(x, 7), ror(x, 18), rshift(x, 3)) + w[i - 7] + bxor(ror(y, 17), ror(y, 19), rshift(y, 10)))
        end
        local a, b, c, d, e, f, g, z = unpack(h)
        for i = 1, 64 do
            local t1 = tobit(z + bxor(ror(e, 6), ror(e, 11), ror(e, 25)) + bxor(band(e, f), band(bnot(e), g)) + K[i] + w[i])
            local t2 = tobit(bxor(ror(a, 2), ror(a, 13), ror(a, 22)) + bxor(band(a, b), band(a, c), band(b, c)))
            z, g, f, e, d, c, b, a = g, f, e, tobit(d + t1), c, b, a, tobit(t1 + t2)
        end
        h[1], h[2], h[3], h[4] = tobit(h[1] + a), tobit(h[2] + b), tobit(h[3] + c), tobit(h[4] + d)
        h[5], h[6], h[7], h[8] = tobit(h[5] + e), tobit(h[6] + f), tobit(h[7] + g), tobit(h[8] + z)
    end
    local out = {}
    for i = 1, 8 do out[i] = bit.tohex(h[i]) end
    return table.concat(out)
end

function U.newer(a, b)                          -- is version a newer than b?
    local x, y = {}, {}
    for n in tostring(a):gmatch('%d+') do x[#x + 1] = tonumber(n) end
    for n in tostring(b):gmatch('%d+') do y[#y + 1] = tonumber(n) end
    for i = 1, math.max(#x, #y) do
        if (x[i] or 0) ~= (y[i] or 0) then return (x[i] or 0) > (y[i] or 0) end
    end
    return false
end
-- a list is only used when all of it makes sense; a file's name can never lead out of the add-on's folder
local function safe(p) return type(p) == 'string' and #p < 200 and p:match('^[%w_][%w_./-]*$') and not p:find('..', 1, true) and not p:find('//', 1, true) and p ~= 'files.json' end
function U.valid(m)
    if type(m) ~= 'table' or type(m.version) ~= 'string' or not m.version:match('^%d+%.%d+%.%d+$') or type(m.files) ~= 'table' then return false end
    for p, f in pairs(m.files) do
        if not safe(p) or type(f) ~= 'table' or type(f[1]) ~= 'number' or type(f[2]) ~= 'string' or not f[2]:match('^%x+$') or #f[2] ~= 64 then return false end
    end
    return m.files['mistglass.lua'] ~= nil
end

local function read(path)
    local f = io.open(path, 'rb')
    if not f then return nil end
    local s = f:read('*a'); f:close()
    return s
end
local function here(p) return L.root .. p:gsub('/', '\\') end
local function log(t) vana.log('mistglass update: ' .. t) end
local function decode(s) local ok, m = pcall(vana.json.decode, s or ''); return ok and U.valid(m) and m or nil end
local function why(e) return type(e) == 'table' and (e.message or e.code) or tostring(e) end

-- asked: you asked for it, so "nothing new" and a failure are said too
function U.check(data, say, asked)
    if U.state == 'checking' or U.state == 'working' or U.state == 'done' then return end
    if not (vana.http and vana.async) then if asked then say('this VanaCore cannot fetch updates. See ' .. PAGE) end return end
    U.state = 'checking'
    vana.async(function ()
        local ok, res = pcall(function () return vana.http.get(LIST, { strict = true, timeout = 15, max_size = 1048576 }):await() end)
        local m = ok and decode(res.body)
        U.state = 'idle'
        if not m then
            log('could not look: ' .. (ok and 'the list makes no sense' or why(res)))
            if asked then say('could not look for a new version. Try again later, or see ' .. PAGE) end
        elseif not U.newer(m.version, addon.version) then
            if asked then say('you have the newest version (' .. addon.version .. ').') end
        elseif asked or data.update.skip ~= m.version then
            U.found, U.state, U.shown = m, 'found', true
            log(m.version .. ' is out')
            say(m.version .. ' is out. Click Update now, or type /mist update')
        end
    end)
end

local function wanted(new)                      -- the files that differ from what is here, mistglass.lua last
    local old, list, size = decode(read(here('files.json'))), {}, 0
    for p, f in pairs(new.files) do
        local same
        if old and old.version == addon.version and old.files[p] then same = old.files[p][2] == f[2] and vana.fs.exists(here(p))
        else local s = read(here(p)); same = s ~= nil and #s == f[1] and U.sha256(s) == f[2]; coroutine.sleepf(1) end
        if not same then list[#list + 1] = p; size = size + f[1] end
    end
    table.sort(list, function (a, b)            -- (cut short, the old version number is still there: it is offered again)
        if (a == 'mistglass.lua') ~= (b == 'mistglass.lua') then return b == 'mistglass.lua' end
        return a < b
    end)
    return list, size, old
end

local function install(data, save)
    local new = U.found
    local list, size, old = wanted(new)
    local store = vana.paths.install .. '\\settings\\addons\\mistglass\\update'
    if not vana.fs.create_dir(store .. '\\old') then error('no room for the download', 0) end
    local got = 0
    for i, p in ipairs(list) do                 -- all of it first: nothing of yours is touched yet
        U.note = ('Fetching %d of %d'):format(i, #list)
        local f, body = new.files[p], nil
        for try = 1, 3 do
            local ok, res = pcall(function () return vana.http.get(FILES:format(new.version, p), { strict = true, max_size = 33554432 }):await() end)
            if ok and type(res.body) == 'string' and #res.body == f[1] and U.sha256(res.body) == f[2] then body = res.body break end
            log(p .. ': ' .. (ok and 'not the file it should be' or why(res)))
            if try < 3 then coroutine.sleep(try * 2) end
        end
        if not body then error('a file could not be fetched', 0) end
        if not vana.fs.write(store .. '\\' .. i, body) then error('the download could not be saved', 0) end
        got = got + f[1]; U.part = got / math.max(1, size) * 0.9
        coroutine.sleepf(1)
    end
    U.note = 'Putting it in place'
    local done = {}
    local ok, bad = pcall(function ()
        for i, p in ipairs(list) do
            local was, body = read(here(p)), read(store .. '\\' .. i)
            if not body or #body ~= new.files[p][1] then error(p .. ': the download is gone', 0) end
            if was and not vana.fs.write(store .. '\\old\\' .. i, was) then error(p .. ': no backup', 0) end
            local dir = here(p):match('^(.*)\\')
            if not vana.fs.exists(dir) then vana.fs.create_dir(dir) end
            done[#done + 1] = { i = i, p = p, was = was ~= nil }
            local fine, reason = vana.fs.write(here(p), body)
            if not fine then error(p .. ': ' .. tostring(reason), 0) end
        end
    end)
    if not ok then
        log(tostring(bad))
        local back = true
        for n = #done, 1, -1 do
            local d = done[n]
            if d.was then local s = read(store .. '\\old\\' .. d.i); back = s ~= nil and vana.fs.write(here(d.p), s) and back
            else vana.fs.remove(here(d.p)) end
        end
        error(back and 'a file could not be written, so the old version is back' or 'some files could not be put back. Install it again from ' .. PAGE, 0)
    end
    vana.fs.write(here('files.json'), vana.json.encode(new, true))
    if old then for p in pairs(old.files) do if not new.files[p] then vana.fs.remove(here(p)) end end end   -- (only files of ours)
    for i = 1, #list do vana.fs.remove(store .. '\\' .. i); vana.fs.remove(store .. '\\old\\' .. i) end
    data.update.done = new.version; save()
    log(('%s installed, %d files'):format(new.version, #list))
end

function U.start(data, say, save)
    if U.state == 'failed' and U.found then U.state = 'found' end
    if U.state ~= 'found' then return U.check(data, say, true) end
    U.state, U.shown, U.part, U.note = 'working', true, 0, 'Looking at what changed'
    vana.async(function ()
        local ok, bad = pcall(install, data, save)
        if ok then
            U.state, U.part, U.note = 'done', 1, 'Done. Starting it again'
            coroutine.sleep(1)
            vana.chat.run('/addon reload mistglass')
        else
            U.state, U.note = 'failed', tostring(bad)
            log('stopped: ' .. tostring(bad)); say('the update stopped: ' .. tostring(bad))
        end
    end)
end
function U.later() if U.state ~= 'working' and U.state ~= 'done' then U.shown = false end end
function U.skip(data, save) if U.found then data.update.skip = U.found.version; save() end; U.later() end

local function fit(s, size, w)                  -- cut to the width, at a whole word
    if L.width(s, size) <= w then return s end
    while #s > 1 and L.width(s .. '...', size) > w do s = s:match('^(.*)%s+%S*$') or s:sub(1, -2) end
    return s .. '...'
end
function U.draw(dl, sw, sh, scale, data, say, save)
    if not U.shown or not U.found then return end
    local k = sh / 1080 * scale
    local m, busy = U.found, U.state == 'working' or U.state == 'done'
    local notes = {}
    if U.state == 'found' then for i, n in ipairs(type(m.notes) == 'table' and m.notes or {}) do if i <= 5 and type(n) == 'string' then notes[#notes + 1] = n end end end
    local w = 700 * k
    local h = (busy and 170 or U.state == 'failed' and 190 or 164 + #notes * 32) * k
    local x, y = (sw - w) / 2, sh * 0.27
    L.shadow(dl, x, y, w, h, k); L.frame(dl, 'glass/frame', x, y, w, h, 0.155, 0.16, 46 * k, 0.078, 0.97)
    L.three(dl, 'glass/plaque', x + w / 2 - 190 * k, y - 44 * k, 380 * k, 60 * k, 0.23, 0.85)
    L.text(dl, 'Mistglass ' .. m.version, x + w / 2, y - 30 * k, 28 * k, L.WHITE, 0.5)
    if busy then
        L.text(dl, U.note, x + w / 2, y + 42 * k, 26 * k, L.WHITE, 0.5)
        dl:AddRectFilled({ x + 60 * k, y + 92 * k }, { x + w - 60 * k, y + 106 * k }, L.rgba(0.01, 0.04, 0.10, 0.92), 0)
        L.part(dl, 'glass/gauge_fill', x + 60 * k, y + 92 * k, w - 120 * k, 14 * k, L.ease('update', U.part, 6), 1, 0.42, 0.86, 1)
        return
    end
    if U.state == 'failed' then
        L.text(dl, 'The update stopped', x + w / 2, y + 32 * k, 28 * k, L.GOLD, 0.5)
        L.text(dl, fit(U.note, 22 * k, w - 80 * k), x + w / 2, y + 74 * k, 22 * k, L.SOFT, 0.5)
    else
        L.text(dl, 'A new version is out. You have ' .. addon.version .. '.', x + w / 2, y + 30 * k, 26 * k, L.WHITE, 0.5)
        for i, n in ipairs(notes) do L.text(dl, fit('-  ' .. n, 22 * k, w - 100 * k), x + 50 * k, y + (44 + i * 32) * k, 22 * k, L.SOFT) end
    end
    local by, bh = y + h - 66 * k, 42 * k
    local hover, click, _, mx, my = L.mouse('update', x, by, w, bh)
    local bw = (w - 80 * k) / 3
    for i, b in ipairs({ { U.state == 'failed' and 'Try again' or 'Update now', function () U.start(data, say, save) end },
        { 'Later', U.later }, { 'Skip this one', function () U.skip(data, save) end } }) do
        local bx = x + 40 * k + (i - 1) * bw
        local on = hover and mx >= bx and mx < bx + bw
        if on or (i == 1 and not hover) then L.three(dl, 'glass/select', bx, by, bw, bh, 0.11, 1.38) end
        L.text(dl, b[1], bx + bw / 2, by + 7 * k, 26 * k, on and L.GOLD or L.WHITE, 0.5)
        if on and click then b[2]() end
    end
end
return U
