--[[--
A card hanging from the top of the screen (milestone M8): card color, a line along its bottom,
and its bottom corners rounded. The top menu, and the band of the edit mode over a wallpaper.

Painted by hand, as the bottom sheet is (hearth/ui/components/sheet.lua): a FrameContainer draws
its border on all four sides (koreader/base/ffi/blitbuffer.lua:2096).
--]]

local Geom = require("ui/geometry")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local Tokens = require("hearth/theme/tokens")

local TopCard = WidgetContainer:extend {
    --- Size, as a Geom. Required.
    dimen = nil,
    --- Radius of the bottom corners, in screen pixels.
    radius = 0,
    --- Where the content goes, from the card's top left corner, in screen pixels.
    pad_left = 0,
    pad_top = 0,
}

-- A shape `h` tall with square top corners and bottom ones rounded by `r`.
local function paintShape(bb, x, y, w, h, r, color)
    if r > 0 then
        bb:paintRect(x, y, w, h - r, color)
        bb:paintRoundedRect(x, y + h - 2 * r, w, 2 * r, color, r)
    else
        bb:paintRect(x, y, w, h, color)
    end
end

function TopCard:paintTo(bb, x, y)
    self.dimen.x, self.dimen.y = x, y
    local w, h, r = self.dimen.w, self.dimen.h, self.radius
    local line = Tokens.px(Tokens.size.border)
    paintShape(bb, x, y, w, h, r, Tokens.color.line)
    paintShape(bb, x, y, w, h - line, math.max(0, r - line), Tokens.color.card)
    if self[1] then
        self[1]:paintTo(bb, x + self.pad_left, y + self.pad_top)
    end
end

--- A card `w` wide around `content` (or an empty band `h` tall), with the given padding in
--- design pixels.
---@param w integer screen pixels
---@param content table|nil
---@param opts table radius, pad_top, pad_side, pad_bottom (design px); h (screen px) without
--- content
---@return table widget
function TopCard.build(w, content, opts)
    local h = opts.h
    if content then
        h = Tokens.px(opts.pad_top or 0) + content:getSize().h + Tokens.px(opts.pad_bottom or 0)
    end
    return TopCard:new {
        dimen = Geom:new { w = w, h = h },
        radius = Tokens.px(opts.radius or 0),
        pad_left = Tokens.px(opts.pad_side or 0),
        pad_top = Tokens.px(opts.pad_top or 0),
        content,
    }
end

return TopCard
