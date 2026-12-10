--[[--
Outlines of the edit mode: dashed rounded rectangles (empty cells, widget outlines, cells a
widget can move to) and the solid one around the selected widget.

KOReader draws only solid borders (base/ffi/blitbuffer.lua:2096), so the dashes are painted
here from small rectangles (blitbuffer.lua:1704), corners included.
--]]

local Geom = require("ui/geometry")
local Widget = require("ui/widget/widget")
local Tokens = require("hearth/theme/tokens")

local Outline = Widget:extend {
    --- Size, as a Geom. Required.
    dimen = nil,
    --- Line thickness, in screen pixels.
    line = 1,
    --- Outer corner radius, in screen pixels.
    radius = 0,
    --- Line color.
    color = nil,
    --- Fill color, or nil for none.
    fill = nil,
    --- Solid line instead of dashes.
    solid = false,
}

-- Dash and period (dash plus gap) in screen pixels.
local function dashPeriod()
    return Tokens.px(Tokens.size.dash), Tokens.px(Tokens.size.dash + Tokens.size.dash_gap)
end

-- Dashes along the straight sides, which stop where the corners begin: one rectangle per dash.
local function paintSides(bb, x, y, w, h, line, r, color)
    local dash, period = dashPeriod()
    for pos = 0, w - 2 * r - 1, period do
        local len = math.min(dash, w - 2 * r - pos)
        bb:paintRect(x + r + pos, y, len, line, color)
        bb:paintRect(x + r + pos, y + h - line, len, line, color)
    end
    for pos = 0, h - 2 * r - 1, period do
        local len = math.min(dash, h - 2 * r - pos)
        bb:paintRect(x, y + r + pos, line, len, color)
        bb:paintRect(x + w - line, y + r + pos, line, len, color)
    end
end

-- Dashes along the four rounded corners: small squares on the middle of the line.
local function paintCorners(bb, x, y, w, h, line, r, color)
    if r <= 0 then
        return
    end
    local mid = r - line / 2
    local half = math.floor(line / 2)
    local corners = {
        { x + r, y + r, -1, -1 },
        { x + w - r, y + r, 1, -1 },
        { x + w - r, y + h - r, 1, 1 },
        { x + r, y + h - r, -1, 1 },
    }
    local dash, period = dashPeriod()
    -- One small square per pixel of arc that falls on a dash.
    for pos = 0, math.floor(mid * math.pi / 2) - 1 do
        if pos % period < dash then
            local angle = pos / mid
            for _, corner in ipairs(corners) do
                local px = math.floor(corner[1] + corner[3] * mid * math.sin(angle) - half + 0.5)
                local py = math.floor(corner[2] + corner[4] * mid * math.cos(angle) - half + 0.5)
                bb:paintRect(px, py, line, line, color)
            end
        end
    end
end

function Outline:paintTo(bb, x, y)
    self.dimen.x, self.dimen.y = x, y
    local w, h = self.dimen.w, self.dimen.h
    local r = math.min(self.radius, math.floor(math.min(w, h) / 2))
    if self.fill then
        bb:paintRoundedRect(x, y, w, h, self.fill, r)
    end
    if self.solid then
        bb:paintBorder(x, y, w, h, self.line, self.color, r)
        return
    end
    paintSides(bb, x, y, w, h, self.line, r, self.color)
    paintCorners(bb, x, y, w, h, self.line, r, self.color)
end

local function build(w, h, opts, solid)
    return Outline:new {
        dimen = Geom:new { w = w, h = h },
        line = Tokens.px(opts.line),
        radius = Tokens.px(opts.radius or 0),
        color = Tokens.color[opts.color or "ink"],
        fill = opts.fill and Tokens.color[opts.fill] or nil,
        solid = solid,
    }
end

--- A dashed rounded rectangle, `w` × `h` screen pixels.
---@param opts table line and radius (design px), color and fill (token names)
---@return table widget
function Outline.dashed(w, h, opts)
    return build(w, h, opts, false)
end

--- A solid rounded rectangle line, `w` × `h` screen pixels.
---@param opts table line and radius (design px), color (token name)
---@return table widget
function Outline.solid(w, h, opts)
    return build(w, h, opts, true)
end

return Outline
