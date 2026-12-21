-- Asking the search server what's for sale and what it last sold for, as the game's own auction window does.
-- Its packets: a length, "IXFF", the question enciphered with the server's own kind of Blowfish, an MD5 of it, and the
-- four bytes the key was made with. One question at a time, never waiting: N.tick() moves it along each frame.
local bit = require('bit')
local band, bor, bxor, bnot, shl, shr, rol, tobit, swap = bit.band, bit.bor, bit.bxor, bit.bnot, bit.lshift, bit.rshift, bit.rol, bit.tobit, bit.bswap
local N = { port = 54002, wait = 6, queue = {} }

local function r16(s, at) return s:byte(at + 1) + s:byte(at + 2) * 256 end
local function r32(s, at) return r16(s, at) + r16(s, at + 2) * 65536 end
local function w32(v) return string.char(band(v, 255), band(shr(v, 8), 255), band(shr(v, 16), 255), shr(v, 24)) end
N.r16, N.r32 = r16, r32

local SINES, TURNS = {}, { { 7, 12, 17, 22 }, { 5, 9, 14, 20 }, { 4, 11, 16, 23 }, { 6, 10, 15, 21 } }
for i = 0, 63 do SINES[i] = tobit(math.floor(math.abs(math.sin(i + 1)) * 4294967296)) end
function N.md5(s)
    local bits = #s * 8
    s = s .. '\128' .. ('\0'):rep((55 - #s) % 64) .. w32(bits) .. '\0\0\0\0'
    local a, b, c, d = 0x67452301, tobit(0xefcdab89), tobit(0x98badcfe), 0x10325476
    for block = 0, #s - 64, 64 do
        local w, A, B, C, D = {}, a, b, c, d
        for i = 0, 15 do w[i] = tobit(r32(s, block + i * 4)) end
        for i = 0, 63 do
            local part, f, g = math.floor(i / 16), nil, nil
            if part == 0 then f, g = bor(band(B, C), band(bnot(B), D)), i
            elseif part == 1 then f, g = bor(band(D, B), band(bnot(D), C)), (5 * i + 1) % 16
            elseif part == 2 then f, g = bxor(B, C, D), (3 * i + 5) % 16
            else f, g = bxor(C, bor(B, bnot(D))), 7 * i % 16 end
            A, B, C, D = D, tobit(B + rol(tobit(tobit(A + f) + tobit(SINES[i] + w[g])), TURNS[part + 1][i % 4 + 1])), B, C
        end
        a, b, c, d = tobit(a + A), tobit(b + B), tobit(c + C), tobit(d + D)
    end
    return w32(a) .. w32(b) .. w32(c) .. w32(d)
end

-- the cipher. Its round is the server's own: two of the four boxes give one bit each
local start
local function round(x, s)
    local one = bxor(band(s[256 + band(shr(x, 8), 255)], 1), 32) + bxor(band(s[768 + shr(x, 24)], 1), 32)
    return tobit(one + s[512 + band(shr(x, 16), 255)] + s[band(x, 255)])
end
local function forth(l, r, p, s)
    for i = 0, 15 do l = bxor(l, p[i]); r = bxor(r, round(l, s)); l, r = r, l end
    return bxor(r, p[17]), bxor(l, p[16])
end
local function back(l, r, p, s)
    for i = 17, 2, -1 do l = bxor(l, p[i]); r = bxor(r, round(l, s)); l, r = r, l end
    return bxor(r, p[0]), bxor(l, p[1])
end
local function boxes(key)
    if not start then local d = require('mist.pi'); start = {}; for i = 0, 1041 do start[i] = tobit(tonumber(d:sub(i * 8 + 1, i * 8 + 8), 16)) end end
    local p, s, at = {}, {}, 0
    for i = 0, 1023 do s[i] = start[18 + i] end
    for i = 0, 17 do
        local v = 0
        for _ = 1, 4 do local b = key:byte(at + 1); v = bor(shl(v, 8), b >= 128 and b - 256 or b); at = (at + 1) % #key end     -- (its bytes count as signed there)
        p[i] = bxor(start[i], v)
    end
    local l, r = 0, 0
    for i = 0, 16, 2 do l, r = forth(l, r, p, s); p[i], p[i + 1] = l, r end
    for i = 0, 1022, 2 do l, r = forth(l, r, p, s); s[i], s[i + 1] = l, r end
    return p, s
end
local function through(data, key, way)
    local p, s = boxes(N.md5(key))
    local out, whole = { data:sub(1, 8) }, math.floor((#data - 12) / 8) * 8
    for at = 8, 8 + whole - 8, 8 do local l, r = way(tobit(r32(data, at)), tobit(r32(data, at + 4)), p, s); out[#out + 1] = w32(l) .. w32(r) end
    out[#out + 1] = data:sub(8 + whole + 1)
    return table.concat(out)
end
local KEY = '\48\115\61\109\60\49\73\90\50\122\66\67\99\56\123\126'
local function any() return w32(tobit(math.random(0, 65535) * 65536 + math.random(0, 65535))) end
function N.seal(ask, salt, tail)
    salt, tail = salt or any(), tail or any()
    local body, size = ask .. tail, #ask + 32
    local whole = string.char(size % 256, math.floor(size / 256), 0, 0) .. 'IXFF' .. body .. N.md5(body) .. salt
    return through(whole, KEY .. salt, forth):sub(1, size - 4) .. salt, salt .. tail
end
function N.unseal(data, key)
    if #data < 32 then return nil, 'too short' end
    local plain = through(data, KEY .. key, back)
    if N.md5(plain:sub(9, #plain - 20)) ~= plain:sub(#plain - 19, #plain - 4) then return nil, 'the answer could not be read' end
    return plain
end

-- the questions
local function ask(size, at) local t = {}; for i = 8, size - 1 do t[#t + 1] = string.char(at[i] or 0) end return table.concat(t) end
function N.ask_list(cat) return ask(0x20, { [0x0B] = 0x15, [0x12] = 1, [0x16] = cat, [0x18] = 9 }) end
function N.ask_sales(id, stack) return ask(0x18, { [0x0B] = stack and 6 or 5, [0x12] = id % 256, [0x13] = math.floor(id / 256), [0x15] = stack and 1 or 0 }) end
function N.read_list(d)
    local t = {}
    for at = 0x18, math.min(r16(d, 0x08), #d - 20) - 10, 10 do
        local one, many = r32(d, at + 2), r32(d, at + 6)
        t[#t + 1] = { id = r16(d, at), one = one < 0x80000000 and one or 0, many = many < 0x80000000 and many or 0 }     -- (-1: never sold that way)
    end
    return t, r16(d, 0x0E), band(d:byte(0x0B), 0x80) ~= 0
end
function N.read_sales(d)
    local t = {}
    for at = 0x20, math.min(r16(d, 0x08), #d - 20) - 40, 40 do
        t[#t + 1] = { price = r32(d, at), date = r32(d, at + 4), seller = d:sub(at + 9, at + 23):match('^[^%z]*'), buyer = d:sub(at + 25, at + 39):match('^[^%z]*') }
    end
    table.sort(t, function (a, b) return a.date > b.date end)
    return t
end

-- where it is: the address the game itself logged in to
local function host()
    if N.host then return N.host end
    pcall(function ()
        local f = io.open(vana.paths.install .. '\\logs\\vanacore.log', 'rb')
        if f then for h in (f:read(262144) or ''):gmatch('Server: ([%w%.%-]+)') do N.host = h end f:close() end
    end)
    N.host = N.host or '127.0.0.1'
    return N.host
end
local function done(q, answer, why)
    if q.sock then pcall(q.sock.close, q.sock) end
    N.now = nil
    if why then vana.log('mistglass auction: the search server: ' .. tostring(why)) end
    q.tell(answer, why)
end
function N.list(cat, tell) table.insert(N.queue, { list = true, text = N.ask_list(cat), tell = tell, got = {} }) end
function N.sales(id, stack, tell) table.insert(N.queue, 1, { text = N.ask_sales(id, stack), tell = tell }) end
function N.stop() N.queue = {}; local q = N.now; N.now = nil; if q and q.sock then pcall(q.sock.close, q.sock) end end
local function step(q)
    local now = os.clock()
    if not q.sock then
        local core = require('socket.core')
        q.sock, q.at = assert(core.tcp()), now
        q.sock:settimeout(0)
        q.wire, q.key = N.seal(q.text)
        q.sent, q.data = 0, ''
        q.sock:connect(host(), N.port)
    end
    if now - q.at > N.wait then return done(q, nil, 'no answer') end
    if q.sent < #q.wire then
        local core = require('socket.core')
        local _, ready = core.select(nil, { q.sock }, 0)
        if not ready or not ready[q.sock] then return end
        local n, why, part = q.sock:send(q.wire, q.sent + 1)
        q.sent = n or part or q.sent
        if why and why ~= 'timeout' then return done(q, nil, why) end
        return
    end
    local all, why, part = q.sock:receive(65536)
    q.data = q.data .. (all or part or '')
    while #q.data >= 2 do
        local size = r16(q.data, 0)
        if size < 32 then return done(q, nil, 'an odd answer') end
        if #q.data < size then break end
        local plain, bad = N.unseal(q.data:sub(1, size), q.key)
        q.data = q.data:sub(size + 1)
        if not plain then return done(q, nil, bad) end
        if not q.list then return done(q, N.read_sales(plain)) end
        local rows, total, last = N.read_list(plain)
        for _, r in ipairs(rows) do q.got[#q.got + 1] = r end
        if last or #rows == 0 or #q.got >= total then return done(q, q.got) end
        q.sent, q.at = 0, now                                          -- (asked again, it gives the next page)
    end
    if why and why ~= 'timeout' then done(q, nil, why) end
end
function N.tick()
    N.now = N.now or table.remove(N.queue, 1)
    local q = N.now
    if not q then return end
    local ok, why = pcall(step, q)
    if not ok and N.now == q then done(q, nil, why) end
end
function N.busy() return N.now ~= nil or #N.queue > 0 end
return N
