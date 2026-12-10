--[[--
"Add widget" sheet of the edit mode: every widget type by category, two per row, each with
its range of sizes. A tap adds it to the view on screen (hearth/ui/edit_mode.lua).
--]]

local Flow = require("hearth/ui/components/flow")
local Names = require("hearth/widgets/names")
local PillButton = require("hearth/ui/components/pill_button")
local Registry = require("hearth/core/registry")
local SheetParts = require("hearth/ui/sheet_parts")
local Tokens = require("hearth/theme/tokens")
local _ = require("hearth/core/i18n").gettext
local T = require("ffi/util").template

local WidgetPicker = {}

local CATEGORIES = { "books", "stats", "system", "inspiration" }

local function categoryName(category)
    local names = {
        books = _("Books"),
        stats = _("Statistics"),
        system = _("System"),
        inspiration = _("Inspiration"),
    }
    return names[category]
end

-- The buttons of one category, two per row.
local function categoryGrid(edit, category, width)
    local gap = Tokens.px(Tokens.size.edit_row_gap)
    local button_w = math.floor((width - gap) / 2)
    local buttons = {}
    for _, widget_type in ipairs(Registry.types()) do
        local entry = Registry.get(widget_type)
        if entry.category == category then
            buttons[#buttons + 1] = PillButton.build {
                text = Names.of(widget_type),
                text_style = "control",
                aside = T(
                    "%1×%2 → %3×%4",
                    entry.min[1],
                    entry.min[2],
                    entry.max[1],
                    entry.max[2]
                ),
                width = button_w,
                height = Tokens.size.catalog_button_h,
                pad = Tokens.size.catalog_pad,
                on_tap = function()
                    edit:add(widget_type)
                end,
            }
        end
    end
    return Flow.build(width, gap, buttons)
end

--- Content of the sheet, `width` wide.
---@param edit table the edit mode
---@param width integer
---@return table widget
function WidgetPicker.build(edit, width)
    local blocks = {
        SheetParts.titleRow(_("Add widget"), width, function()
            edit:closeSheet()
        end),
        SheetParts.note(
            T(
                _("Goes to the first free spot of “%1”, or to a new view if it does not fit."),
                edit:view().name
            ),
            width
        ),
    }
    for _, category in ipairs(CATEGORIES) do
        blocks[#blocks + 1] =
            SheetParts.labeled(categoryName(category), categoryGrid(edit, category, width))
    end
    return Flow.column(Tokens.px(Tokens.size.sheet_gap), blocks)
end

return WidgetPicker
