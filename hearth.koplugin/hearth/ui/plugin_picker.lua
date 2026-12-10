--[[--
"Your plugins" (milestone M7, as in its demo): the sheet that chooses the plugin of a "Plugin"
widget or of a shortcut, among the ones KOReader lists under "User plugins"
(hearth/core/compat.lua userPlugins). A plugin with no entry in KOReader's menu has nothing to
open, so it shows greyed and cannot be chosen. Five to a page: when there are more, arrows and a
dot for each page show it, and a line says how to turn them (a tap on an arrow or a dot, a
swipe, or the page keys).
--]]

local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local Widget = require("ui/widget/widget")
local Compat = require("hearth/core/compat")
local Flow = require("hearth/ui/components/flow")
local Icon = require("hearth/ui/components/icon")
local SheetDialog = require("hearth/ui/sheet_dialog")
local SheetParts = require("hearth/ui/sheet_parts")
local Text = require("hearth/ui/components/text")
local Tokens = require("hearth/theme/tokens")
local _ = require("hearth/core/i18n").gettext
local T = require("ffi/util").template

local PluginPicker = {}

-- Rows on a page.
local PER_PAGE = 5

-- An empty circle, filled when chosen; light grey when the plugin cannot be chosen. A circle,
-- as the page dots (hearth/ui/page_dots.lua).
local function radio(chosen, enabled)
    local size = Tokens.px(Tokens.size.radio)
    local border = Tokens.px(Tokens.size.border)
    return FrameContainer:new {
        bordersize = border,
        color = enabled and Tokens.color.ink or Tokens.color.off_line,
        background = chosen and Tokens.color.ink or Tokens.color.card,
        radius = math.floor(size / 2),
        padding = 0,
        Widget:new { dimen = Geom:new { w = size - 2 * border, h = size - 2 * border } },
    }
end

-- The plug, the plugin's title and its description (or why it cannot be chosen), and the mark.
local function row(width, plugin, chosen, on_tap)
    local size = Tokens.size
    local dot = radio(chosen, plugin.has_menu)
    local text_w = SheetParts.rowWidth(width)
        - Tokens.px(size.icon_glyph)
        - dot:getSize().w
        - 2 * Tokens.px(size.row_gap)
    local lines = {
        Text.line {
            text = plugin.title,
            style = "option",
            color = plugin.has_menu and "ink" or "muted",
            max_width = text_w,
        },
    }
    local note = plugin.has_menu and plugin.description or _("It has no menu to open.")
    if note and note ~= "" then
        lines[2] = Text.line {
            text = note:gsub("%s+", " "),
            style = "status",
            color = "muted",
            max_width = text_w,
        }
    end
    return {
        left = { Icon.build("plug", size.icon_glyph), Flow.column(Tokens.px(4), lines) },
        right = { dot },
        on_tap = on_tap,
    }
end

--- Shows the sheet. `on_pick(name)` gets the plugin chosen, once the sheet has closed.
---@param ui table the file browser or the reader, where the plugins run
---@param plugins table[] from Compat.userPlugins
---@param chosen string|nil the plugin chosen so far
---@param on_pick function
function PluginPicker.pick(ui, plugins, chosen, on_pick)
    for _, plugin in ipairs(plugins) do
        plugin.has_menu = Compat.pluginMenu(ui, plugin.name) ~= nil
    end
    local pages = math.max(1, math.ceil(#plugins / PER_PAGE))
    local page = 1
    for i, plugin in ipairs(plugins) do
        if plugin.name == chosen then
            page = math.ceil(i / PER_PAGE)
        end
    end
    local dialog
    local function turn(next_page)
        if next_page >= 1 and next_page <= pages and next_page ~= page then
            page = next_page
            dialog:changed()
        end
    end
    local function choose(plugin)
        if not plugin.has_menu then
            dialog:say(T(_("“%1” has no menu to open"), plugin.title))
            return dialog:changed()
        end
        dialog:onClose()
        on_pick(plugin.name)
    end
    local hint = _(
        "KOReader's “User plugins”: the ones you installed. Built-in ones go in “Action button”."
    )
    dialog = SheetDialog.open(
        function(self, width)
            local rows = {}
            for i = (page - 1) * PER_PAGE + 1, math.min(#plugins, page * PER_PAGE) do
                local plugin = plugins[i]
                rows[#rows + 1] = row(width, plugin, plugin.name == chosen, function()
                    choose(plugin)
                end)
            end
            local parts = {
                SheetParts.titleRow(_("Your plugins"), width, function()
                    self:onClose()
                end),
                SheetParts.note(hint, width),
                SheetParts.rows(
                    width,
                    rows,
                    _(
                        "You have no plugins of your own: KOReader lists them under “User plugins”."
                    )
                ),
            }
            if pages > 1 then
                parts[#parts + 1] = SheetParts.pager(width, page, pages, turn)
                parts[#parts + 1] = SheetParts.note(
                    T(_("Page %1 of %2: tap the arrows or swipe to see more."), page, pages),
                    width
                )
            end
            parts[#parts + 1] = SheetParts.equalRow(width, {
                {
                    text = _("Back"),
                    on_tap = function()
                        self:onClose()
                    end,
                },
            })
            return Flow.column(Tokens.px(Tokens.size.sheet_gap), parts)
        end,
        nil,
        function(delta)
            turn(page + delta)
        end
    )
end

return PluginPicker
