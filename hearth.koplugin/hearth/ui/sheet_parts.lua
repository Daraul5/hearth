--[[--
Pieces shared by Hearth's bottom sheets (the edit mode's, the library's and the sheets of
milestone M7): the title row with its close button, the labels of each block, rows of buttons
of equal width, the text field that opens KOReader's keyboard, the card of rows of the
shortcuts and phrases editors, and the arrows and dots that turn a sheet's pages.
--]]

local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local LeftContainer = require("ui/widget/container/leftcontainer")
local LineWidget = require("ui/widget/linewidget")
local OverlapGroup = require("ui/widget/overlapgroup")
local VerticalGroup = require("ui/widget/verticalgroup")
local Flow = require("hearth/ui/components/flow")
local PageDots = require("hearth/ui/page_dots")
local PillButton = require("hearth/ui/components/pill_button")
local TapArea = require("hearth/ui/components/tap_area")
local Text = require("hearth/ui/components/text")
local Tokens = require("hearth/theme/tokens")
local _ = require("hearth/core/i18n").gettext
local T = require("ffi/util").template

local SheetParts = {}

--- Title on the left, round close button on the right; a muted subtitle after the title, on its
--- baseline, when given.
---@param title string
---@param width integer
---@param on_close function
---@param subtitle string|nil
---@return table widget
function SheetParts.titleRow(title, width, on_close, subtitle)
    local close = PillButton.round("close", on_close)
    local close_size = close:getSize()
    local room = width - close_size.w - Tokens.px(Tokens.size.header_gap)
    local text = Text.line { text = title, style = "sheet_title", max_width = room }
    if subtitle then
        local gap = Tokens.px(20)
        text = Text.onBaseline(gap, {
            text,
            Text.line {
                text = subtitle,
                style = "caption",
                color = "muted",
                max_width = math.max(1, room - text:getSize().w - gap),
            },
        })
    end
    local h = math.max(close_size.h, text:getSize().h)
    text.overlap_offset = { 0, math.floor((h - text:getSize().h) / 2) }
    close.overlap_offset = { width - close_size.w, math.floor((h - close_size.h) / 2) }
    return OverlapGroup:new {
        dimen = Geom:new { w = width, h = h },
        allow_mirroring = false,
        text,
        close,
    }
end

--- A block with a label above it.
---@param label string
---@param content table
---@return table widget
function SheetParts.labeled(label, content)
    return Flow.column(Tokens.px(Tokens.size.label_gap), {
        Text.line { text = label, style = "label", color = "muted" },
        content,
    })
end

--- A muted note, `width` wide, on the card of the sheet.
---@param text string
---@param width integer
---@return table widget
function SheetParts.note(text, width)
    return Text.box { text = text, style = "caption", color = "muted", width = width }
end

--- Pill buttons of equal width side by side, `width` in all (hearth/ui/components/
--- pill_button.lua). Each spec is a PillButton.build spec; its width is set here.
---@param width integer
---@param specs table[]
---@param gap integer|nil screen px between buttons (default the edit bar's)
---@return table widget
function SheetParts.equalRow(width, specs, gap)
    gap = gap or Tokens.px(Tokens.size.edit_row_gap)
    local each = math.floor((width - (#specs - 1) * gap) / #specs)
    local buttons = {}
    for i, spec in ipairs(specs) do
        spec.width = each
        buttons[i] = PillButton.build(spec)
    end
    return Flow.row(gap, buttons)
end

--- "Cancel" and a filled "Save" (or `save_text`), as at the foot of the demos' sheets.
---@param width integer
---@param on_cancel function
---@param on_save function
---@param save_text string|nil
---@return table widget
function SheetParts.cancelSave(width, on_cancel, on_save, save_text)
    return SheetParts.equalRow(width, {
        { text = _("Cancel"), on_tap = on_cancel },
        { text = save_text or _("Save"), filled = true, on_tap = on_save },
    })
end

--- A text field, `width` wide, showing `text` (or a muted `hint` without it); a tap on it opens
--- KOReader's keyboard through `on_tap`.
---@param text string|nil
---@param width integer
---@param on_tap function
---@param hint string|nil
---@return table widget
function SheetParts.field(text, width, on_tap, hint)
    local border = Tokens.px(Tokens.size.border)
    local pad = Tokens.px(Tokens.size.field_pad)
    local h = Tokens.px(Tokens.size.field_h)
    local inner_w = width - 2 * (border + pad)
    local empty = not text or text == ""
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
            Text.line {
                text = empty and (hint or "") or text,
                style = "field",
                color = empty and "muted" or "ink",
                max_width = inner_w,
            },
        },
    }
    return TapArea.wrap(field, on_tap)
end

--- A round button of a row, 64 px across, with an icon (up, down, edit, remove).
---@param icon string file in assets/icons/, without ".svg"
---@param enabled boolean
---@param on_tap function
---@return table widget
function SheetParts.rowButton(icon, enabled, on_tap)
    return PillButton.build {
        icon = icon,
        icon_size = Tokens.size.row_button_icon,
        width = Tokens.px(Tokens.size.row_button),
        height = Tokens.size.row_button,
        enabled = enabled,
        on_tap = on_tap,
    }
end

-- Most pages shown as dots; more pages show "3 / 12" instead, as the view header does.
local MOST_DOTS = 9

--- The pages of a sheet, `width` wide: the library's round arrows on each side (previous and
--- next page, grey at the ends) and a dot for each page between them, the current one filled
--- (hearth/ui/page_dots.lua). `go(page)` gets the page tapped: an arrow's or a dot's.
---@param width integer
---@param page integer
---@param pages integer
---@param go function
---@return table widget
function SheetParts.pager(width, page, pages, go)
    local function arrow(icon, enabled, target)
        return PillButton.build {
            icon = icon,
            icon_size = Tokens.size.icon,
            width = Tokens.px(Tokens.size.button_h),
            enabled = enabled,
            on_tap = function()
                if enabled then
                    go(target)
                end
            end,
        }
    end
    local previous = arrow("chevron-left", page > 1, page - 1)
    local next = arrow("chevron-right", page < pages, page + 1)
    local middle = pages <= MOST_DOTS and PageDots.build(pages, page, go)
        or Text.line { text = T("%1 / %2", page, pages), style = "caption", color = "muted" }
    local h = math.max(previous:getSize().h, middle:getSize().h)
    local function place(widget, x)
        widget.overlap_offset = { x, math.floor((h - widget:getSize().h) / 2) }
    end
    place(previous, 0)
    place(middle, math.floor((width - middle:getSize().w) / 2))
    place(next, width - next:getSize().w)
    return OverlapGroup:new {
        dimen = Geom:new { w = width, h = h },
        allow_mirroring = false,
        previous,
        middle,
        next,
    }
end

--- The inner width of a row of SheetParts.rows(), on a card `width` wide.
---@param width integer
---@return integer
function SheetParts.rowWidth(width)
    local size = Tokens.size
    return width - 2 * Tokens.px(size.border) - Tokens.px(size.row_pad_left + size.row_pad_right)
end

--- A card of rows split by thin lines, `width` wide. Each row is a list of widgets, side by
--- side and centered on the row's height: the first ones on the left, `right` of them on the
--- right edge (the buttons). A row with `on_tap` is tapped as a whole. `empty` is shown when
--- there are no rows.
---@param width integer
---@param rows table[] each { left = widgets, right = widgets, on_tap = function|nil }
---@param empty string
---@return table widget
function SheetParts.rows(width, rows, empty)
    local size = Tokens.size
    local border = Tokens.px(size.border)
    local inner_w = width - 2 * border
    local row_w = SheetParts.rowWidth(width)
    local gap = Tokens.px(size.row_gap)
    local group = VerticalGroup:new { align = "left" }
    for i, row in ipairs(rows) do
        local left = Flow.row(gap, row.left)
        local right = Flow.row(gap, row.right)
        local h = math.max(
            Tokens.px(size.row_min_h),
            math.max(left:getSize().h, right:getSize().h) + 2 * Tokens.px(size.row_pad_v)
        )
        left.overlap_offset = { 0, math.floor((h - left:getSize().h) / 2) }
        right.overlap_offset =
            { row_w - right:getSize().w, math.floor((h - right:getSize().h) / 2) }
        local line = FrameContainer:new {
            bordersize = 0,
            padding = 0,
            padding_left = Tokens.px(size.row_pad_left),
            padding_right = Tokens.px(size.row_pad_right),
            OverlapGroup:new {
                dimen = Geom:new { w = row_w, h = h },
                allow_mirroring = false,
                left,
                right,
            },
        }
        group[#group + 1] = row.on_tap and TapArea.wrap(line, row.on_tap) or line
        if i < #rows then
            group[#group + 1] = LineWidget:new {
                background = Tokens.color.divider,
                dimen = Geom:new { w = inner_w, h = Tokens.px(size.list_line) },
            }
        end
    end
    if #rows == 0 then
        group[1] = FrameContainer:new {
            bordersize = 0,
            padding = Tokens.px(28),
            Text.box {
                text = empty,
                style = "hint",
                color = "muted",
                width = inner_w - 2 * Tokens.px(28),
            },
        }
    end
    return FrameContainer:new {
        background = Tokens.color.card,
        color = Tokens.color.line,
        bordersize = border,
        radius = Tokens.px(size.list_radius),
        padding = 0,
        group,
    }
end

return SheetParts
