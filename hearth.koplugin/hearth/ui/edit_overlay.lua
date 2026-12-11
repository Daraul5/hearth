--[[--
What the edit mode draws on a view's grid, as in the demos:

* under the widgets, a dashed frame on every free cell;
* over them, a dashed outline around each widget, a thick solid one and a "w×h" badge around
  the selected one, and, while moving it, the cells it can go to: "+" where it fits, arrows
  where it would trade places with a widget of its size.

Only drawing: the home screen handles the taps (hearth/ui/edit_mode.lua).
--]]

local CenterContainer = require("ui/widget/container/centercontainer")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local OverlapGroup = require("ui/widget/overlapgroup")
local Flow = require("hearth/ui/components/flow")
local Grid = require("hearth/core/grid")
local Icon = require("hearth/ui/components/icon")
local LayoutEdit = require("hearth/core/layout_edit")
local Outline = require("hearth/ui/components/outline")
local Text = require("hearth/ui/components/text")
local Tokens = require("hearth/theme/tokens")
local _ = require("hearth/core/i18n").gettext
local T = require("ffi/util").template

local EditOverlay = {}

local function place(widget, x, y)
    widget.overlap_offset = { x, y }
    return widget
end

--- Dashed frames of the cells no widget covers; filled with the background over a wallpaper,
--- as in the demos.
---@param view table
---@param area table the grid, in pixels relative to the page
---@param gap integer
---@param filled boolean|nil
---@return table[] widgets with their overlap_offset set
function EditOverlay.emptyCells(view, area, gap, filled)
    local cells = {}
    for y = 1, view.rows do
        for x = 1, view.cols do
            if not LayoutEdit.widgetAt(view, x, y) then
                local rect = Grid.pixelRect(area, view, { x = x, y = y, w = 1, h = 1 }, gap)
                local frame = Outline.dashed(rect.w, rect.h, {
                    line = Tokens.size.edit_line,
                    radius = Tokens.size.cell_radius,
                    color = "cell",
                    fill = filled and "bg" or nil,
                })
                cells[#cells + 1] = place(frame, rect.x, rect.y)
            end
        end
    end
    return cells
end

-- Outline around a widget's card, `offset` + `line` outside it, its corners following the card.
local function outlineAround(rect, selected)
    local size = Tokens.size
    local line = selected and size.selected_line or size.edit_line
    local grow = Tokens.px(size.edit_offset) + Tokens.px(line)
    local w, h = rect.w + 2 * grow, rect.h + 2 * grow
    local opts = { line = line, radius = size.radius + size.edit_offset + line }
    local outline
    if selected then
        opts.color = "ink"
        outline = Outline.solid(w, h, opts)
    else
        opts.color = "muted"
        outline = Outline.dashed(w, h, opts)
    end
    return place(outline, rect.x - grow, rect.y - grow)
end

-- The "3×4" badge above the selected widget's top right corner.
local function badge(rect, widget)
    local text =
        Text.line { text = T("%1×%2", widget.w, widget.h), style = "control", color = "card" }
    local pad_v, pad_h = Tokens.px(Tokens.size.badge_pad_v), Tokens.px(Tokens.size.badge_pad_h)
    local size = text:getSize()
    local pill = FrameContainer:new {
        background = Tokens.color.ink,
        bordersize = 0,
        radius = math.floor(size.h / 2 + pad_v),
        padding = 0,
        padding_top = pad_v,
        padding_bottom = pad_v,
        padding_left = pad_h,
        padding_right = pad_h,
        text,
    }
    local right = rect.x + rect.w - Tokens.px(Tokens.size.badge_inset)
    return place(pill, right - size.w - 2 * pad_h, rect.y - Tokens.px(Tokens.size.badge_lift))
end

-- A cell the selected widget can move to: "+" if it fits there, arrows if it would swap.
local function moveCell(rect, kind)
    local mark
    if kind == "free" then
        mark = Icon.build("plus", Tokens.size.move_icon)
    else
        mark = Flow.column(Tokens.px(Tokens.size.swap_gap), {
            Icon.build("swap", Tokens.size.swap_icon),
            Text.line {
                text = _("Swap"),
                style = "control",
                max_width = rect.w - 2 * Tokens.px(Tokens.size.move_line),
            },
        }, "center")
    end
    return place(
        OverlapGroup:new {
            dimen = Geom:new { w = rect.w, h = rect.h },
            allow_mirroring = false,
            Outline.dashed(rect.w, rect.h, {
                line = Tokens.size.move_line,
                radius = Tokens.size.cell_radius,
                color = "ink",
                fill = "card",
            }),
            CenterContainer:new { dimen = Geom:new { w = rect.w, h = rect.h }, mark },
        },
        rect.x,
        rect.y
    )
end

--- Outlines, the badge and, while moving, the cells the selected widget can go to.
---@param view table
---@param area table the grid, in pixels relative to the page
---@param gap integer
---@param edit table selected (widget id or nil) and moving (boolean)
---@return table[] widgets with their overlap_offset set
function EditOverlay.marks(view, area, gap, edit)
    local marks = {}
    local selected = edit.selected and LayoutEdit.widget(view, edit.selected)
    for _, widget in ipairs(view.widgets) do
        local rect = Grid.pixelRect(area, view, widget, gap)
        marks[#marks + 1] = outlineAround(rect, widget == selected)
    end
    if selected then
        marks[#marks + 1] = badge(Grid.pixelRect(area, view, selected, gap), selected)
    end
    if selected and edit.moving then
        for y = 1, view.rows do
            for x = 1, view.cols do
                local kind = LayoutEdit.moveTarget(view, selected, x, y)
                if kind then
                    local rect = Grid.pixelRect(area, view, { x = x, y = y, w = 1, h = 1 }, gap)
                    marks[#marks + 1] = moveCell(rect, kind)
                end
            end
        end
    end
    return marks
end

return EditOverlay
