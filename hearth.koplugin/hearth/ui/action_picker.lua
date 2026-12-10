--[[--
Chooses what a Hearth button runs with KOReader's own action menu, the one its gestures use
(hearth/core/compat.lua actionMenu): every action of KOReader and of its plugins, in KOReader's
sections, ticked as the reader taps them. Shown as KOReader shows its main menu
(koreader/frontend/apps/filemanager/filemanagermenu.lua:1028-1068); a tap outside it, or the
Back key, closes it (koreader/frontend/ui/widget/touchmenu.lua:949-961).
--]]

local CenterContainer = require("ui/widget/container/centercontainer")
local Device = require("device")
local TouchMenu = require("ui/widget/touchmenu")
local UIManager = require("ui/uimanager")
local Compat = require("hearth/core/compat")
local ShortcutList = require("hearth/core/shortcut_list")

local Screen = Device.screen

local ActionPicker = {}

--- Shows the action menu, starting from `action`. Once it closes, `on_done` gets the actions
--- chosen (a Dispatcher settings table, maybe empty), only if they changed.
---@param action table|nil
---@param on_done function
function ActionPicker.pick(action, on_done)
    local location = { action = action and ShortcutList.copy(action) or {} }
    local caller = { updated = false }
    local items = Compat.actionMenu(caller, location, "action")
    -- KOReader's icon for its tools tab (koreader/resources/icons/mdlight/appbar.tools.svg).
    items.icon = "appbar.tools"
    local container = CenterContainer:new {
        ignore = "height",
        dimen = Screen:getSize(),
    }
    local menu = TouchMenu:new {
        width = Screen:getWidth(),
        tab_item_table = { items },
        show_parent = container,
    }
    menu.close_callback = function()
        UIManager:close(container)
        if caller.updated then
            on_done(location.action or {})
        end
    end
    container[1] = menu
    UIManager:show(container)
end

return ActionPicker
