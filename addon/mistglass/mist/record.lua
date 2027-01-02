-- /mist record: writes down how the game's windows are laid out while you use them, for drawing them in glass (or for a
-- problem report). Off until asked for. It goes to a file on your own PC and nowhere else. No chat windows are kept, but
-- it does hold what the windows showed: names, items, gil.
local L = require('mist.lib')
local R = { on = false, count = 0, last = '', size = 0 }
local SKIP = { '^chat', '^log', '^input', '^inline', '^fep', '^netstat', '^targetwi', '^gaugewin', '^casttime', '^party', '^compass', '^status$' }
local IN = { [0x021] = 1, [0x022] = 1, [0x023] = 1, [0x025] = 1, [0x032] = 1, [0x033] = 1, [0x034] = 1, [0x03C] = 1, [0x03D] = 1, [0x03E] = 1, [0x03F] = 1, [0x04B] = 1, [0x04C] = 1, [0x116] = 1, [0x117] = 1 }
local OUT = { [0x032] = 1, [0x033] = 1, [0x034] = 1, [0x036] = 1, [0x04D] = 1, [0x04E] = 1, [0x051] = 1, [0x052] = 1, [0x05B] = 1, [0x083] = 1, [0x084] = 1, [0x085] = 1 }
local MOST, EACH = 12 * 1024 * 1024, 60           -- the file's largest size, and how many looks of one window are kept
local kept, seen, ids, next_at, start = {}, {}, {}, 0, 0

local function put(s)
    if not R.file or R.size > MOST then return end
    s = ('%8.2f  %s\n'):format(os.clock() - start, s)
    R.size = R.size + #s
    R.file:write(s); R.file:flush()
end
local function clean(s) return (tostring(s or ''):gsub('[%c"|]', function (c) return ('\\x%02X'):format(c:byte()) end)) end
function R.describe(w)
    local t = { ('window "%s" at %d,%d %dx%d scale %.3f cursor %s count %s focused %s'):format(w.name or '?', w.x or 0, w.y or 0, w.w or 0, w.h or 0, w.scale or 1, tostring(w.cursor), tostring(w.count), tostring(w.focused)) }
    for _, r in ipairs(w.rows or {}) do t[#t + 1] = ('row %s "%s" %d,%d %dx%d%s%s state %s'):format(tostring(r.id), clean(r.text), r.x or 0, r.y or 0, r.w or 0, r.h or 0, r.drawn and ' drawn' or '', r.disabled and ' disabled' or '', tostring(r.state)) end
    for _, r in ipairs(w.lines or {}) do t[#t + 1] = ('line "%s" %d,%d %dx%d %s'):format(clean(r.text), r.x or 0, r.y or 0, r.w or 0, r.h or 0, tostring(r.color)) end
    for _, r in ipairs(w.pictures or {}) do t[#t + 1] = ('picture "%s" %d,%d %dx%d %s'):format(clean(r.name), r.x or 0, r.y or 0, r.w or 0, r.h or 0, tostring(r.color)) end
    return table.concat(t, ' | ')
end
local function packet(way, e)
    local n = math.min(#e.data, 512)
    put(('packet %s %03X %d %s'):format(way, e.id, #e.data, (e.data:sub(1, n):gsub('.', function (c) return ('%02X'):format(c:byte()) end))))
end
function R.start(say)
    if R.on then return end
    local dir = vana.paths.install .. '\\settings\\addons\\mistglass'
    vana.fs.create_dir(dir)
    local why
    R.file, why = io.open(dir .. '\\recording.txt', 'ab')
    if not R.file then say('could not start recording: ' .. tostring(why)); return end
    R.on, R.count, R.last, R.size, kept, seen, start = true, 0, '', 0, {}, {}, os.clock()
    put('=== Mistglass ' .. addon.version .. ', screen ' .. table.concat({ vana.ui.screen() }, 'x'))
    ids = {}
    local ok, id = pcall(vana.gameui.on, '*', '*', function (e) if R.on then put(('event %s %s item %s'):format(tostring(e.menu), tostring(e.event), tostring(e.item))) end end)
    if ok and id then ids[1] = id end
    say('recording the game\'s windows. Use them as you normally would, then type /mist record again.')
end
function R.stop(say)
    if not R.on then return end
    R.on = false
    for _, id in ipairs(ids) do pcall(vana.gameui.off, id) end
    put('=== end'); R.file:close(); R.file = nil
    if say then say(('recording saved: %d windows, in VanaCore\\settings\\addons\\mistglass\\recording.txt'):format(R.count)) end
end
vana.on('packet_in', function (e) if R.on and IN[e.id] then packet('in', e) end end)
vana.on('packet_out', function (e) if R.on and OUT[e.id] then packet('out', e) end end)
vana.on('unload', function () R.stop() end)
function R.tick()
    local now = os.clock()
    if not R.on or now < next_at then return end
    next_at = now + 0.05
    local ok, names = pcall(vana.gameui.windows)
    local up = {}
    for _, n in ipairs(ok and type(names) == 'table' and names or {}) do
        local skip = up[n]
        for _, p in ipairs(SKIP) do skip = skip or n:find(p) end
        if not skip then
            up[n] = true
            local good, w = pcall(vana.gameui.window, n)
            if good and w and w.drawn and not w.closing then
                local d = R.describe(w)
                local s = seen[n]
                if not s then s = { n = 0 }; seen[n] = s; R.count = R.count + 1 end
                if s.last ~= d then
                    s.last = d
                    if not kept[d] and s.n < EACH then kept[d] = true; s.n = s.n + 1; R.last = n; put(d)
                    end
                end
            end
        end
    end
    for n, s in pairs(seen) do if s.last and not up[n] then s.last = nil; put('gone "' .. n .. '"') end end
end
function R.draw(dl, sw, sh)
    if not R.on then return end
    local k = sh / 1080
    local s = R.size > MOST and 'Recording is full. Type /mist record' or ('Recording windows: %d   %s'):format(R.count, R.last)
    L.image(dl, 'glass/row_dark', sw / 2 - 330 * k, 4 * k, 660 * k, 34 * k, 0.85)
    dl:AddCircleFilled({ sw / 2 - L.width(s, 22 * k) / 2 - 20 * k, 21 * k }, 7 * k, L.rgba(1, 0.25, 0.2, 0.6 + 0.4 * math.sin(os.clock() * 4)), 16)
    L.text(dl, s, sw / 2, 8 * k, 22 * k, L.WHITE, 0.5)
end
return R
