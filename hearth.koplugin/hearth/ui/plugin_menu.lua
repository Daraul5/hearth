--[[--
Opens one of the reader's plugins from a Hearth button (milestone M7), doing what its entry in
KOReader's main menu does (hearth/core/compat.lua pluginMenu). An entry that opens something runs
at once, as if tapped in that menu; an entry with options shows them in KOReader's own menu, the
widget and look of its main menu (koreader/frontend/ui/widget/touchmenu.lua). A tap outside the
menu, or the Back key, closes it (touchmenu.lua:949-961).
--]]

local CenterContainer = require("ui/widget/container/centercontainer")
local Device = require("device")
local TouchMenu = require("ui/widget/touchmenu")
local UIManager = require("ui/uimanager")
local Compat = require("hearth/core/compat")

local Screen = Device.screen

local PluginMenu = {}

-- KOReader's menu with `items` as its only tab, shown as KOReader shows its main menu
-- (koreader/frontend/apps/filemanager/filemanagermenu.lua:1028-1068). The plugin's own table is
-- copied, not changed, to give the tab its icon (koreader/resources/icons/mdlight/
-- appbar.tools.svg).
local function showMenu(items)
    local tab = {}
    for key, value in pairs(items) do
        tab[key] = value
    end
    tab.icon = "appbar.tools"
    local container = CenterContainer:new {
        ignore = "height",
        dimen = Screen:getSize(),
    }
    local menu = TouchMenu:new {
        width = Screen:getWidth(),
        tab_item_table = { tab },
        show_parent = container,
    }
    menu.close_callback = function()
        UIManager:close(container)
    end
    container[1] = menu
    UIManager:show(container)
    return menu
end

--- Opens a plugin by its name: its options, or what its only entry opens.
---@param ui table the file browser or the reader
---@param name string
---@return boolean opened false when the plugin is not running here or has no menu
function PluginMenu.open(ui, name)
    local entries = Compat.pluginMenu(ui, name)
    if not entries then
        return false
    end
    local entry = #entries == 1 and entries[1] or nil
    local options = entry
        and (entry.sub_item_table_func and entry.sub_item_table_func() or entry.sub_item_table)
    if options and #options > 0 then
        showMenu(options)
    elseif entry then
        -- KOReader's menu runs a tapped entry with itself at hand, and closes before it is ever
        -- drawn unless the entry keeps it open (touchmenu.lua:856-905).
        showMenu({ entry }):onMenuSelect(entry)
    else
        showMenu(entries)
    end
    return true
end

return PluginMenu
