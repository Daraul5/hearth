--[[--
A bar of the weekly chart: a box with a border whose top corners are rounded and whose bottom
stands flat on the baseline, as in the demos. KOReader rounds all four corners or none
(base/ffi/blitbuffer.lua:2096), so the bottom corners are squared off with plain rectangles
(blitbuffer.lua:1704).
--]]

local Geom = require("ui/geometry")
local Widget = require("ui/widget/widget")
local Tokens = require("hearth/theme/tokens")

local Bar = Widget:extend {
    --- Size, as a Geom. Required.
    dimen = nil,
    --- Border thickness and top corner radius, in screen pixels.
    line = 1,
    radius = 0,
    --- Border and fill colors.
    color = nil,
    fill = nil,
}

function Bar:paintTo(bb, x, y)
    self.dimen.x, self.dimen.y = x, y
    local w, h, b = self.dimen.w, self.dimen.h, self.line
    local r = math.min(self.radius, math.floor(math.min(w, h) / 2))
    bb:paintRoundedRect(x, y, w, h, self.color, r)
    bb:paintRect(x, y + h - r, w, r, self.color)
    if self.fill == self.color or w <= 2 * b or h <= 2 * b then
        return
    end
    local inner_r = math.max(0, r - b)
    bb:paintRoundedRect(x + b, y + b, w - 2 * b, h - 2 * b, self.fill, inner_r)
    bb:paintRect(x + b, y + h - b - inner_r, w - 2 * b, inner_r, self.fill)
end

--- A bar `w` × `h` screen pixels.
---@param w integer
---@param h integer
---@param opts table line and radius (design px), color and fill (token names)
---@return table widget
function Bar.build(w, h, opts)
    return Bar:new {
        dimen = Geom:new { w = w, h = h },
        line = Tokens.px(opts.line),
        radius = Tokens.px(opts.radius or 0),
        color = Tokens.color[opts.color or "ink"],
        fill = Tokens.color[opts.fill or "card"],
    }
end

return Bar
