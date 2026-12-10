--[[--
A user plugin for Hearth's smoke test (tools/smoke-plugins.lua), like a downloaded game: one
entry in KOReader's main menu that opens it. Never shipped.
--]]

local WidgetContainer = require("ui/widget/container/widgetcontainer")
local logger = require("logger")

local SmokeGame = WidgetContainer:extend {
    name = "hearthsmokegame",
    is_doc_only = false,
}

function SmokeGame:init()
    self.ui.menu:registerToMainMenu(self)
end

function SmokeGame:addToMainMenu(menu_items)
    menu_items.hearthsmokegame = {
        text = "Smoke game",
        sorting_hint = "tools",
        callback = function()
            logger.info("Hearth smoke: plugin game opened")
        end,
    }
end

return SmokeGame
