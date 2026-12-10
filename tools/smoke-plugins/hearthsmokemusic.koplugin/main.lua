--[[--
A user plugin for Hearth's smoke test (tools/smoke-plugins.lua), like a downloaded music
player: one entry in KOReader's main menu with its options. Never shipped.
--]]

local WidgetContainer = require("ui/widget/container/widgetcontainer")
local logger = require("logger")

local SmokeMusic = WidgetContainer:extend {
    name = "hearthsmokemusic",
    is_doc_only = false,
}

function SmokeMusic:init()
    self.ui.menu:registerToMainMenu(self)
end

function SmokeMusic:addToMainMenu(menu_items)
    menu_items.hearthsmokemusic = {
        text = "Smoke music",
        sorting_hint = "tools",
        sub_item_table = {
            {
                text = "Play",
                callback = function()
                    logger.info("Hearth smoke: plugin music play")
                end,
            },
            {
                text = "Playlist",
                callback = function()
                    logger.info("Hearth smoke: plugin music playlist")
                end,
            },
        },
    }
end

return SmokeMusic
