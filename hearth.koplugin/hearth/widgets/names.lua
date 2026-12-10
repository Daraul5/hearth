--[[--
Display names of the widget types in hearth/core/registry.lua.

Kept apart from the widget files so that a list of widgets (the picker of milestone M4, the
placeholders of M2) does not have to load every widget to show its name.
--]]

local _ = require("hearth/core/i18n").gettext

local Names = {}

local function names()
    return {
        current_book = _("Reading now"),
        recent_books = _("Recent books"),
        collection_shelf = _("Shelf"),
        reading_today = _("Reading today"),
        streak = _("Streak"),
        weekly_chart = _("This week"),
        yearly_goal = _("Yearly goal"),
        clock_date = _("Clock and date"),
        battery_wifi = _("Battery and Wi-Fi"),
        shortcuts = _("Shortcuts"),
        action = _("Action button"),
        plugin = _("Plugin"),
        daily_highlight = _("Highlight of the day"),
        quick_note = _("Quick note"),
        ornament = _("Ornament with a phrase"),
    }
end

--- Translated name of a widget type, or nil for a type Hearth does not know.
---@param widget_type string
---@return string|nil
function Names.of(widget_type)
    return names()[widget_type]
end

return Names
