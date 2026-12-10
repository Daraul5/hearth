--[[--
KOReader's own dialogs, for what a widget lets you change (rule C8): the number picker for a
goal and the text input for a note. Each calls back with the new value only when it changes.
--]]

local InputDialog = require("ui/widget/inputdialog")
local SpinWidget = require("ui/widget/spinwidget")
local UIManager = require("ui/uimanager")
local WidgetSettings = require("hearth/core/widget_settings")
local _ = require("hearth/core/i18n").gettext
local T = require("ffi/util").template

local Prompts = {}

-- What the number picker says for each widget's setting.
local function wording(widget_type)
    if widget_type == "reading_today" then
        return {
            title = _("Daily reading goal"),
            info = _("Minutes to read each day."),
            unit = _("min"),
        }
    end
    return {
        title = T(_("Reading goal for %1"), os.date("*t").year),
        info = _("Books to finish this year."),
    }
end

--- Asks for the setting of a widget with KOReader's number picker
--- (koreader/frontend/ui/widget/spinwidget.lua:17-50,224-229).
---@param widget_type string a type with a setting (hearth/core/widget_settings.lua)
---@param config table the widget's config, changed in place
---@param on_change function called after a new value is saved
function Prompts.widgetSetting(widget_type, config, on_change)
    local spec = WidgetSettings.get(widget_type)
    if not spec then
        return
    end
    local words = wording(widget_type)
    UIManager:show(SpinWidget:new {
        title_text = words.title,
        info_text = words.info,
        unit = words.unit,
        value = WidgetSettings.value(widget_type, config),
        value_min = spec.min,
        value_max = spec.max,
        value_step = spec.step,
        value_hold_step = spec.hold_step,
        default_value = spec.default,
        ok_text = _("Save"),
        callback = function(spin)
            if WidgetSettings.set(widget_type, config, spin.value) then
                on_change()
            end
        end,
    })
end

--- Asks for a text of several lines, as KOReader edits the note of a highlight
--- (koreader/frontend/apps/reader/modules/readerbookmark.lua:1394-1401; inputdialog.lua:581).
---@param title string
---@param text string|nil the current text
---@param on_save function called with the new text, without spaces around it
function Prompts.text(title, text, on_save)
    local dialog
    dialog = InputDialog:new {
        title = title,
        input = text or "",
        allow_newline = true,
        add_scroll_buttons = true,
        use_available_height = true,
        buttons = {
            {
                {
                    text = _("Cancel"),
                    id = "close",
                    callback = function()
                        UIManager:close(dialog)
                    end,
                },
                {
                    text = _("Save"),
                    is_enter_default = true,
                    callback = function()
                        local new_text = dialog:getInputText():match("^%s*(.-)%s*$")
                        UIManager:close(dialog)
                        if new_text ~= (text or "") then
                            on_save(new_text)
                        end
                    end,
                },
            },
        },
    }
    UIManager:show(dialog)
    dialog:onShowKeyboard()
end

return Prompts
