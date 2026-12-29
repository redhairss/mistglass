-- Cutscenes. Some players have add-ons hidden while one plays (VanaCore's "Hide Addons during Cutscenes", or an add-on such as
-- cleancs). Our chat goes with them, and the game's own is hidden because of ours: nothing would show what is being said.
-- So as long as that lasts the game gets its own chat and question windows back.
local S = {}
local EVENT = 4                                    -- the status of someone in a cutscene or talking to an NPC
local asked, hides = -9, false
local function setting(key) local ok, v = pcall(function () return vana.config.get('addons', key) end); return ok and tonumber(v) or nil end
function S.unseen(event)                           -- are we hidden by one of those now?
    if not event then return false end
    local ok, seen = pcall(function () return vana.ashita.gui_visible() end)
    if ok and seen == false then return true end
    local now = os.clock()
    if now - asked > 1 or now < asked then
        asked = now
        hides = (setting('hide.cutscenes') or 0) ~= 0 and (setting('cutscene.addon.mistglass') or 0) == 0
    end
    return hides
end
-- A real cutscene is one that has the camera: talking to an NPC sets the same status, but you can still look around. The game
-- keeps a mark for each, and VanaCore's own switch goes by the same two. Not found (another game version): never a cutscene.
local EVENT_ON = 'A0????????84C07403B001C366833D????????00'
local CAMERA = 'A0????????33C93C010F94C1516A028BCEE8'
local marks, last = nil, -9
local function mark(pattern)
    local ok, a = pcall(ashita.memory.find, 'FFXiMain.dll', 0, pattern, 0, 0)
    if not ok or not a or a == 0 then return nil end
    local good, to = pcall(ashita.memory.read_uint32, a + 1)
    return good and to and to ~= 0 and to or nil
end
function S.playing()                               -- (and half a second after: one part often follows another)
    if not marks then
        marks = { mark(EVENT_ON), mark(CAMERA) }
        if not (marks[1] and marks[2]) then marks = {}; vana.log('mistglass: this game has no cutscene marks we know, so nothing hides in one') end
    end
    if not marks[1] then return false end
    local ok, on = pcall(function () return ashita.memory.read_uint8(marks[1]) ~= 0 and ashita.memory.read_uint8(marks[2]) == 0 end)
    local now = os.clock()
    if ok and on then last = now end
    return now >= last and now - last < 0.5
end
function S.event(e) return e and (e.status == EVENT or e.status_server == EVENT) or false end
return S
