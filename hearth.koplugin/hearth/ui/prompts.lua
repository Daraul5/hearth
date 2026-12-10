--[[--
KOReader's own text input, for what Hearth lets you write (rule C8): a note, a review, the
name of a button, a phrase. Each calls back with the new text only when it changes.
--]]

local InputDialog = require("ui/widget/inputdialog")
local UIManager = require("ui/uimanager")
local _ = require("hearth/core/i18n").gettext

local Prompts = {}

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

--- Asks for one line of text, such as a name (koreader/frontend/ui/widget/inputdialog.lua:581).
---@param title string
---@param text string|nil the current text
---@param hint string|nil shown while the field is empty
---@param on_save function called with the new text, without spaces around it
function Prompts.line(title, text, hint, on_save)
    local dialog
    dialog = InputDialog:new {
        title = title,
        input = text or "",
        input_hint = hint,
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
