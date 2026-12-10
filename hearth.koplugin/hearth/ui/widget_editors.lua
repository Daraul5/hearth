--[[--
Opens the sheet that edits a widget (milestone M7), from the edit mode's "Settings" or from a
tap on the widget: the goal sheet, the editor of an action button or a plugin, the shortcuts' or
the ornament's (hearth/core/widget_settings.lua editor).
--]]

local ActionEditor = require("hearth/ui/action_editor")
local GoalSheet = require("hearth/ui/goal_sheet")
local OrnamentEditor = require("hearth/ui/ornament_editor")
local ShortcutList = require("hearth/core/shortcut_list")
local ShortcutsEditor = require("hearth/ui/shortcuts_editor")
local WidgetSettings = require("hearth/core/widget_settings")
local _ = require("hearth/core/i18n").gettext
local T = require("ffi/util").template

local WidgetEditors = {}

-- How far the reader is towards a goal, from the home screen's data.
local function progress(ctx, widget_type)
    if widget_type == "yearly_goal" then
        return ctx:finishedThisYear()
    end
    local stats = ctx:readingStats()
    return stats and math.floor((stats.today_seconds or 0) / 60) or nil
end

--- Whether a widget type has a sheet of its own.
---@param widget_type string
---@return boolean
function WidgetEditors.has(widget_type)
    return WidgetSettings.editor(widget_type) ~= nil
end

--- Opens the sheet of a widget.
---@param ctx table the home screen's context (hearth/data/context.lua)
---@param widget table a widget of the stored views: type and config
---@param on_change function called once something was saved, with a message or nil
function WidgetEditors.open(ctx, widget, on_change)
    local editor = WidgetSettings.editor(widget.type)
    local config = widget.config
    if editor == "goal" then
        GoalSheet.open(widget.type, config, progress(ctx, widget.type), on_change)
    elseif editor == "action" then
        local plugin = widget.type == "plugin"
        ActionEditor.open {
            ui = ctx.ui,
            title = plugin and _("Plugin") or _("Action button"),
            subtitle = plugin and _("A button for one of your plugins")
                or _("A button for an action"),
            button = ShortcutList.button(config, plugin and "plugin" or nil),
            on_save = function(button)
                ShortcutList.saveButton(config, button)
                on_change(T(_("“%1” saved"), button.name))
            end,
        }
    elseif editor == "shortcuts" then
        ShortcutsEditor.open(config, on_change, ctx.ui)
    elseif editor == "ornament" then
        OrnamentEditor.open(config, on_change)
    end
end

return WidgetEditors
