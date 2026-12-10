--[[--
The sheet that edits "Shortcuts" (milestone M7, as in its demo): its buttons in order, each
with its icon, name and what it opens (an action or a plugin), moved up or down, edited
(hearth/ui/action_editor.lua) or removed, and "Add button" up to six
(hearth/core/shortcut_list.lua). Each change is kept in
the widget's config at once; the home screen shows it when the sheet closes.
--]]

local Compat = require("hearth/core/compat")
local ActionEditor = require("hearth/ui/action_editor")
local Flow = require("hearth/ui/components/flow")
local Icon = require("hearth/ui/components/icon")
local SheetDialog = require("hearth/ui/sheet_dialog")
local SheetParts = require("hearth/ui/sheet_parts")
local ShortcutList = require("hearth/core/shortcut_list")
local Shortcuts = require("hearth/widgets/shortcuts")
local Text = require("hearth/ui/components/text")
local Tokens = require("hearth/theme/tokens")
local _ = require("hearth/core/i18n").gettext
local T = require("ffi/util").template

local ShortcutsEditor = {}

-- What a button opens, in words.
local function opens(item, plugins)
    if item.kind == "plugin" then
        return item.plugin and T(_("Plugin: %1"), ActionEditor.pluginTitle(plugins, item.plugin))
            or _("No plugin yet")
    end
    return ShortcutList.hasAction(item.action) and Compat.actionName(item.action)
        or _("No action yet")
end

-- Icon, name and what a button opens, then its four round buttons.
local function row(width, item, index, count, actions, plugins)
    local size = Tokens.size
    local buttons = {
        SheetParts.rowButton("arrow-up", index > 1, function()
            actions.move(index, -1)
        end),
        SheetParts.rowButton("arrow-down", index < count, function()
            actions.move(index, 1)
        end),
        SheetParts.rowButton("edit", true, function()
            actions.edit(index)
        end),
        SheetParts.rowButton("trash", true, function()
            actions.remove(index)
        end),
    }
    local gap = Tokens.px(size.row_gap)
    local buttons_w = #buttons * Tokens.px(size.row_button) + (#buttons - 1) * gap
    local text_w = SheetParts.rowWidth(width) - Tokens.px(size.icon_glyph) - buttons_w - 2 * gap
    return {
        left = {
            Icon.build(item.icon, size.icon_glyph),
            Flow.column(Tokens.px(4), {
                Text.line { text = Shortcuts.label(item), style = "option", max_width = text_w },
                Text.line {
                    text = opens(item, plugins),
                    style = "status",
                    color = "muted",
                    max_width = text_w,
                },
            }),
        },
        right = buttons,
    }
end

--- Shows the sheet of a "Shortcuts" widget.
---@param config table the widget's config, changed in place
---@param on_change function called once the sheet closes, if something changed
---@param ui table the file browser or the reader, where plugins run
function ShortcutsEditor.open(config, on_change, ui)
    local items = ShortcutList.items(config)
    local plugins = Compat.userPlugins()
    local changed = false
    local dialog
    local function keep(message)
        ShortcutList.save(config, items)
        changed = true
        if message then
            dialog:say(message)
        end
        dialog:changed()
    end
    local function editButton(index)
        local item = items[index]
        local button = ShortcutList.copy(item or { icon = "star-outline" })
        button.name = item and Shortcuts.label(item) or nil
        ActionEditor.open {
            ui = ui,
            choose_kind = true,
            title = T(_("Button %1"), index),
            subtitle = _("Of “Shortcuts”"),
            button = button,
            on_save = function(saved)
                saved.preset = nil
                items[index] = saved
                keep(T(_("“%1” saved"), saved.name))
            end,
        }
    end
    local actions = {
        move = function(index, delta)
            if ShortcutList.move(items, index, delta) then
                keep()
            else
                dialog:say(
                    delta < 0 and _("It is already the first") or _("It is already the last")
                )
                dialog:changed()
            end
        end,
        edit = editButton,
        remove = function(index)
            local name = Shortcuts.label(items[index])
            table.remove(items, index)
            keep(T(_("“%1” removed"), name))
        end,
    }
    local function add()
        if #items >= ShortcutList.MAX then
            dialog:say(T(_("Up to %1 buttons fit"), ShortcutList.MAX))
            return dialog:changed()
        end
        editButton(#items + 1)
    end
    local hint = _(
        "Up to 6 buttons, in this order. When the widget is narrow, the first ones that fit show."
    )
    dialog = SheetDialog.open(function(self, width)
        local rows = {}
        for i, item in ipairs(items) do
            rows[i] = row(width, item, i, #items, actions, plugins)
        end
        return Flow.column(Tokens.px(Tokens.size.sheet_gap), {
            SheetParts.titleRow(_("Shortcuts"), width, function()
                self:onClose()
            end),
            SheetParts.note(hint, width),
            SheetParts.rows(width, rows, _("No buttons: add the first one.")),
            SheetParts.equalRow(width, {
                {
                    text = _("Add button"),
                    icon = "plus",
                    enabled = #items < ShortcutList.MAX,
                    on_tap = add,
                },
                {
                    text = _("Done"),
                    filled = true,
                    on_tap = function()
                        self:onClose()
                    end,
                },
            }),
        })
    end, function()
        if changed then
            on_change()
        end
    end)
end

return ShortcutsEditor
