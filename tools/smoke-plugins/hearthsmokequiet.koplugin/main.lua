--[[--
A user plugin for Hearth's smoke test (tools/smoke-plugins.lua) with no entry in KOReader's
menu, like one that only changes settings: Hearth cannot open it. Never shipped.
--]]

local WidgetContainer = require("ui/widget/container/widgetcontainer")

return WidgetContainer:extend {
    name = "hearthsmokequiet",
    is_doc_only = false,
}
