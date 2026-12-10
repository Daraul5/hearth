--[[--
Bottom sheet of the edit mode ("Add widget", the view options): a card across the screen with
an ink line on top and rounded top corners, its content inside.

Painted by hand: a FrameContainer draws its border on all four sides
(koreader/base/ffi/blitbuffer.lua:2096), and the sheet only has the top one.
--]]

local Geom = require("ui/geometry")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local Tokens = require("hearth/theme/tokens")

local Sheet = WidgetContainer:extend {
    --- Size, as a Geom. Required.
    dimen = nil,
}

-- A shape with rounded top corners and square bottom ones, `h` tall.
local function paintShape(bb, x, y, w, h, r, color)
    bb:paintRoundedRect(x, y, w, 2 * r, color, r)
    bb:paintRect(x, y + r, w, h - r, color)
end

function Sheet:paintTo(bb, x, y)
    self.dimen.x, self.dimen.y = x, y
    local w, h = self.dimen.w, self.dimen.h
    local r = Tokens.px(Tokens.size.sheet_radius)
    local line = Tokens.px(Tokens.size.sheet_line)
    paintShape(bb, x, y, w, h, r, Tokens.color.ink)
    paintShape(bb, x, y + line, w, h - line, r, Tokens.color.card)
    self[1]:paintTo(bb, x + Tokens.px(Tokens.size.margin), y + Tokens.px(Tokens.size.sheet_pad_top))
end

--- Space for the content of a sheet as wide as `screen_w`.
---@param screen_w integer
---@return integer
function Sheet.innerWidth(screen_w)
    return screen_w - 2 * Tokens.px(Tokens.size.margin)
end

--- A sheet as wide as `screen_w` around `content`, which is Sheet.innerWidth() wide.
---@param screen_w integer
---@param content table
---@return table widget
function Sheet.build(screen_w, content)
    local h = Tokens.px(Tokens.size.sheet_pad_top)
        + content:getSize().h
        + Tokens.px(Tokens.size.margin)
    return Sheet:new {
        dimen = Geom:new { w = screen_w, h = h },
        content,
    }
end

return Sheet
