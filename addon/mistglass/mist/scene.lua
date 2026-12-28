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
function S.event(e) return e and (e.status == EVENT or e.status_server == EVENT) or false end
return S
