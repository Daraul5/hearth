--[[--
The only place where Hearth asks the e-ink screen to refresh (rule C5).

"ui" when a view appears or changes, at every step of the edit mode, and on the part that
changes by itself (the clock or a toast going away); "full" when a full-screen view goes away,
when the edit mode ends and every few view changes, to clear the ghosting e-ink leaves behind.
--]]

local UIManager = require("ui/uimanager")

local Refresh = {}

-- View changes since KOReader started, to space out the full refreshes.
local view_changes = 0

--- Shows a full-screen Hearth widget (koreader/frontend/ui/uimanager.lua:156).
---@param widget table
function Refresh.open(widget)
    UIManager:show(widget, "ui")
end

--- Closes a Hearth widget and fully refreshes what was under it (uimanager.lua:215).
---@param widget table
function Refresh.close(widget)
    UIManager:close(widget, "full")
end

--- Repaints a Hearth screen whose view changed: "ui" usually, "full" every `every` changes
--- (uimanager.lua:581).
---@param widget table
---@param every integer
function Refresh.viewChanged(widget, every)
    view_changes = view_changes + 1
    UIManager:setDirty(widget, view_changes % every == 0 and "full" or "ui")
end

--- Repaints a Hearth screen after a change in the edit mode: "ui" (uimanager.lua:581).
---@param widget table
function Refresh.changed(widget)
    UIManager:setDirty(widget, "ui")
end

--- Repaints a whole Hearth screen with a full refresh, to clear e-ink ghosting: when the edit
--- mode ends, as in the demos (uimanager.lua:581).
---@param widget table
function Refresh.full(widget)
    UIManager:setDirty(widget, "full")
end

--- Repaints a Hearth screen whose content changed in place (the clock, every minute): "ui",
--- and only on the screen rectangle `region` (uimanager.lua:581).
---@param widget table
---@param region table Geom in screen coordinates
function Refresh.region(widget, region)
    UIManager:setDirty(widget, "ui", region)
end

return Refresh
