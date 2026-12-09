--[[--
The only place where Hearth asks the e-ink screen to refresh (rule C5).

"ui" when a view appears; "full" when a full-screen view goes away, to clear ghosting.
--]]

local UIManager = require("ui/uimanager")

local Refresh = {}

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

return Refresh
