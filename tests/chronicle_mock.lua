-- Draws Chronicle's tracker, arrow, an alert and its window with a pretend ImGui. usage: chronicle_mock.lua chronicle_dir mistglass_dir
local cd, md = arg[1], arg[2]
local raw, last = io.open, nil
local function fix(p) p = p:gsub('\\', '/'):gsub('^.*/mistglass/', md .. '/'); return p end
io.open = function(p, m) p = fix(p); if p:find('%.png$') or p:find('%.jpg$') then last = p end return raw(p, m) end
package.path = cd .. '/?.lua;' .. package.path
bit = require('bit'); T = function(t) return t end
local W = {}; for l in raw('tests/mock.lua'):lines() do if l:find('^WIDTHS') then loadstring(l)(); break end end
local names, n = {}, 0
package.loaded.ffi = { new = function() return {} end, cast = function(_, v) return v end, C = { S_OK = 0, D3DXCreateTextureFromFileInMemoryEx = function(...) local p = select(15, ...) ; n = n + 1; names[n] = last; p[0] = n; return 0 end } }
package.loaded.d3d8 = { get_device = function() end, gc_safe_release = function(t) return t end }
local function out(...) local t = { ... }; for i = 1, #t do t[i] = tostring(t[i]) end; print(table.concat(t, '\t')) end
local font, cx, cy, sx, sy, wx, wy, ww, wh = { 'x', 16 }, 0, 0, 0, 0, 0, 0, 0, 0
local fonts, tc, stack, size_y = {}, { { 1, 1, 1, 1 } }, {}, 16
local function U(c) local function b(v) return math.floor(math.max(0, math.min(1, v)) * 255 + 0.5) end return b(c[4] or 1) * 0x1000000 + b(c[3]) * 0x10000 + b(c[2]) * 0x100 + b(c[1]) end
local function width(s) local w = 0; for i = 1, #s do w = w + (WIDTHS[s:byte(i)] or 0.47) end return w * font[2] * 0.84 end
local dl = setmetatable({}, { __index = function() return function() end end })
function dl:AddImage(t, a, b, u, v, c) out('IMG', names[t], a[1], a[2], b[1], b[2], u and u[1] or 0, u and u[2] or 0, v and v[1] or 1, v and v[2] or 1, c or 4294967295) end
function dl:AddImageRounded(t, a, b, u, v, c) dl:AddImage(t, a, b, u, v, c) end
function dl:AddRectFilled(a, b, c, r) out('RECT', a[1], a[2], b[1], b[2], c, r or 0) end
function dl:AddRectFilledMultiColor(a, b, c, _, d) out('GRAD', a[1], a[2], b[1], b[2], c, d) end
function dl:AddRect(a, b, c) for _, l in ipairs({ { a[1], a[2], b[1], a[2] + 1 }, { a[1], b[2] - 1, b[1], b[2] }, { a[1], a[2], a[1] + 1, b[2] }, { b[1] - 1, a[2], b[1], b[2] } }) do out('RECT', l[1], l[2], l[3], l[4], c, 0) end end
function dl:AddLine(a, b, c) out('RECT', a[1], a[2], math.max(b[1], a[1] + 1), math.max(b[2], a[2] + 1), c, 0) end
function dl:AddCircleFilled(a, r, c) out('RECT', a[1] - r, a[2] - r, a[1] + r, a[2] + r, c, r) end
function dl:AddTriangleFilled(a, b, c, col) out('TRI', a[1], a[2], b[1], b[2], c[1], c[2], col) end
function dl:AddQuadFilled(a, b, c, d, col) dl:AddTriangleFilled(a, b, c, col); dl:AddTriangleFilled(a, c, d, col) end
function dl:AddText(p, c, s) out('TXT', font[1], font[2], p[1], p[2], c, (s:gsub('[\n\t]', ' '))) end
local spos, ssize, pad = { 0, 0 }, { 0, 0 }, { 8, 8 }
local I = setmetatable({}, { __index = function() return function() end end })
function I.GetColorU32(c) return U(c) end
function I.AddFontFromFileTTF(f, px) return { fix(f), px } end
function I.PushFont(f, px) stack[#stack + 1] = font; font = { f[1], px or f[2] } end
function I.PopFont() font = table.remove(stack) end
function I.CalcTextSize(s) return width(s), font[2] end
function I.GetTextLineHeight() return font[2] end
function I.SetNextWindowPos(p) spos = p end
function I.SetNextWindowSize(p) ssize = p end
function I.PushStyleVar(i, v) if type(v) == 'table' then pad = v end end
function I.Begin() wx, wy, ww, wh = spos[1], spos[2], ssize[1], ssize[2] ~= 0 and ssize[2] or (HEIGHT or 200); cx, cy = wx + pad[1], wy + pad[2]; sx = cx; return true end
function I.BeginChild(_, s) stack[#stack + 1] = { cx, cy, ww, sx, child = s }; if s and s[1] and s[1] > 0 then ww = s[1] end; sx = cx; return true end
function I.EndChild() local t = table.remove(stack); cx, cy, ww, sx = t[4], t[2] + ((t.child and t.child[2]) or 0), t[3], t[4] end
function I.GetWindowPos() return wx, wy end
function I.GetWindowSize() return ww, wh end
function I.GetWindowDrawList() return dl end
I.GetForegroundDrawList, I.GetBackgroundDrawList = I.GetWindowDrawList, I.GetWindowDrawList
function I.GetCursorScreenPos() return cx, cy end
function I.SetCursorScreenPos(p) cx, cy = p[1], p[2] end
function I.GetCursorPosX() return cx - wx end
function I.GetContentRegionAvail() return ww - (cx - wx) - pad[1], 400 end
function I.Dummy(s) cy = cy + s[2] + 4; cx = sx end
function I.InvisibleButton(_, s) cy = cy + s[2] + 4; cx = sx; return false end
function I.PushStyleColor(i, c) tc[#tc + 1] = (i == 0 and type(c) == 'table') and c or tc[#tc] end
function I.PopStyleColor(k) for _ = 1, k or 1 do table.remove(tc) end end
function I.Text(s) dl:AddText({ cx, cy }, U(tc[#tc]), s); cy = cy + font[2] + 4; cx = sx end
I.TextUnformatted, I.TextDisabled = I.Text, I.Text
function I.TextWrapped(s) local S = require('core.style'); for _, l in ipairs(S.wrap(s, ww - (cx - wx) - 30)) do dl:AddText({ cx, cy }, U(tc[#tc]), l); cy = cy + font[2] end cy = cy + 4; cx = sx end
function I.GetIO() return { DisplaySize = { x = 1920, y = 1080 }, MouseWheel = 0 } end
for _, f in ipairs({ 'IsItemHovered', 'IsItemClicked', 'IsWindowHovered', 'IsMouseClicked', 'IsMouseDoubleClicked', 'Checkbox', 'InputText', 'InputTextWithHint', 'Selectable', 'SmallButton', 'Button', 'IsKeyPressed' }) do I[f] = function() return false end end
function I.GetScrollY() return 0 end
package.loaded.imgui = I
setmetatable(_G, { __index = function(_, k) if type(k) == 'string' and k:find('^ImGui') then return k == 'ImGuiCol_Text' and 0 or 1 end end })
local S = require('core.style'); S.addon_path = cd .. '/'
if arg[3] ~= 'classic' then assert(require('core.skin').apply(S, 'C:\\x\\addons\\ashita\\chronicle\\'), 'skin not applied') end
S.load_fonts(cd .. '/')
local db = require('core.db')
local e = { key = 'q1', name = 'Truth, Justice, and the Onion Way!', kind = 'quest', npc = 'Baehu-Faehu', zone = 'Windurst Waters', steps = { 'Talk to Kohlo-Lakolo in Port Windurst', 'Find a Rarab Tail' } }
local e2 = { key = 'q2', name = 'The Rescue', kind = 'quest', npc = 'Paujean', zone = 'Valkurm Dunes', steps = {} }
db.by_key = { q1 = e, q2 = e2 }; db.entries = { e, e2 }; db.status = function() return 'active' end; db.current_step = function(x) return x.steps[1] and 1, x.steps[1] end
local win = require('ui.window')
win.ctx = { level = 32, zone_id = 126, zone_name = 'Qufim Island', x = 0, y = 0 }
win.cfg = { tracker_on = true, pins = { 'q1', 'q2' }, ticks = {}, camp = { zone = 'Qufim Island', items = { { 'Kills', 9, 10 } } }, tracker_x = 1220, tracker_y = 66, guide_on = true, guide_x = 24, guide_y = 262, guide_key = 'q1', alerts_on = true, tab = 'overview', filter = 'all', selected = '', win_w = 1080, win_h = 660, guide_mark = false, alert_y = 90 }
package.loaded['core.guide'] = { resolve = function() return { kind = 'npc', npc = 'Baehu-Faehu', zone = 'Windurst Waters', zone_id = 238, why = 'step' }, '' end, update = function() end, mark = function() end, reset_index = function() end }
HEIGHT = 212; require('ui.tracker').draw(win); require('ui.arrow').draw(win, function() end)
if arg[4] == 'window' then win.open = { true }; spos = { 420, 380 }; win.draw(win) end
