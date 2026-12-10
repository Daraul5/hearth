--[[--
"View" sheet of the edit mode, as in the demos: the view's name (a tap opens KOReader's text
input), a new view, moving the view left or right, the size of its grid, and deleting it with
a second tap. The wallpaper block of the demos comes with milestone M7.
--]]

local CenterContainer = require("ui/widget/container/centercontainer")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local LeftContainer = require("ui/widget/container/leftcontainer")
local Flow = require("hearth/ui/components/flow")
local PillButton = require("hearth/ui/components/pill_button")
local SheetParts = require("hearth/ui/sheet_parts")
local TapArea = require("hearth/ui/components/tap_area")
local Text = require("hearth/ui/components/text")
local Tokens = require("hearth/theme/tokens")
local N_ = require("hearth/core/i18n").ngettext
local _ = require("hearth/core/i18n").gettext
local T = require("ffi/util").template

local ViewMenu = {}

-- The name, in a field that opens the text input.
local function nameField(edit, width)
    local border = Tokens.px(Tokens.size.border)
    local pad = Tokens.px(Tokens.size.field_pad)
    local h = Tokens.px(Tokens.size.field_h)
    local inner_w = width - 2 * (border + pad)
    local field = FrameContainer:new {
        background = Tokens.color.card,
        color = Tokens.color.ink,
        bordersize = border,
        radius = math.floor(h / 2),
        padding = 0,
        padding_left = pad,
        padding_right = pad,
        LeftContainer:new {
            dimen = Geom:new { w = inner_w, h = h - 2 * border },
            allow_mirroring = false,
            Text.line { text = edit:view().name, style = "field", max_width = inner_w },
        },
    }
    return TapArea.wrap(field, function()
        edit:askName()
    end)
end

-- "New view", "Move left", "Move right".
local function viewButtons(edit, width)
    local index, count = edit:index(), #edit:views()
    return Flow.build(width, Tokens.px(Tokens.size.edit_row_gap), {
        PillButton.build {
            text = _("New view"),
            icon = "plus",
            text_style = "control",
            on_tap = function()
                edit:newView()
            end,
        },
        PillButton.build {
            text = _("Move left"),
            icon = "arrow-left",
            text_style = "control",
            enabled = index > 1,
            on_tap = function()
                edit:moveView(-1)
            end,
        },
        PillButton.build {
            text = _("Move right"),
            icon = "arrow-right",
            icon_after = true,
            text_style = "control",
            enabled = index < count,
            on_tap = function()
                edit:moveView(1)
            end,
        },
    })
end

-- − value +, for the columns or the rows.
local function gridStepper(edit, text, dcols, drows)
    local value = Text.line { text = text, style = "button" }
    return Flow.row(Tokens.px(Tokens.size.button_gap), {
        PillButton.step("−", edit:canResizeGrid(-dcols, -drows), function()
            edit:resizeGrid(-dcols, -drows)
        end),
        CenterContainer:new {
            dimen = Geom:new {
                w = math.max(Tokens.px(Tokens.size.grid_value_w), value:getSize().w),
                h = Tokens.px(Tokens.size.button_h),
            },
            value,
        },
        PillButton.step("+", edit:canResizeGrid(dcols, drows), function()
            edit:resizeGrid(dcols, drows)
        end),
    })
end

local function gridBlock(edit, width)
    local view = edit:view()
    return Flow.column(Tokens.px(Tokens.size.label_gap), {
        Flow.build(width, Tokens.px(Tokens.size.grid_controls_gap), {
            gridStepper(edit, T(N_("%1 column", "%1 columns", view.cols), view.cols), 1, 0),
            gridStepper(edit, T(N_("%1 row", "%1 rows", view.rows), view.rows), 0, 1),
        }),
        SheetParts.note(
            _("2 to 6 columns and 3 to 8 rows. It never shrinks past a widget."),
            width
        ),
    })
end

-- "Delete view", then its confirmation; off when it is the only view.
local function deleteButton(edit, width)
    local views = edit:views()
    local view = edit:view()
    local text
    if #views < 2 then
        text = _("The only view cannot be deleted")
    elseif edit.confirm_delete then
        local count = #view.widgets
        text = T(
            N_(
                "Tap again to delete “%1” and its %2 widget",
                "Tap again to delete “%1” and its %2 widgets",
                count
            ),
            view.name,
            count
        )
    else
        text = _("Delete view")
    end
    return PillButton.build {
        text = text,
        icon = "trash",
        text_style = "control",
        filled = edit.confirm_delete,
        enabled = #views > 1,
        max_width = width,
        on_tap = function()
            edit:deleteView()
        end,
    }
end

--- Content of the sheet, `width` wide.
---@param edit table the edit mode
---@param width integer
---@return table widget
function ViewMenu.build(edit, width)
    return Flow.column(Tokens.px(Tokens.size.sheet_gap), {
        SheetParts.titleRow(T(_("View %1 of %2"), edit:index(), #edit:views()), width, function()
            edit:closeSheet()
        end),
        SheetParts.labeled(_("Name"), nameField(edit, width)),
        viewButtons(edit, width),
        SheetParts.labeled(_("Grid"), gridBlock(edit, width)),
        deleteButton(edit, width),
    })
end

return ViewMenu
