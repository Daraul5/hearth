--[[--
Card of style B: card fill, 3 px border, rounded corners and inner padding.

A card is exactly as big as the rectangle it is given, whatever its content, so it fills its
grid cells. FrameContainer measures itself from its content (framecontainer.lua:54-66), hence
the CenterContainer of the inner size.
--]]

local CenterContainer = require("ui/widget/container/centercontainer")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local LeftContainer = require("ui/widget/container/leftcontainer")
local Tokens = require("hearth/theme/tokens")

local Card = {}

--- Space left for the content of a `w` × `h` card, once its border and padding are taken.
---@param w integer
---@param h integer
---@return integer inner_w, integer inner_h
function Card.innerSize(w, h)
    local edge = Tokens.px(Tokens.size.border) + Tokens.px(Tokens.size.pad)
    return w - 2 * edge, h - 2 * edge
end

--- Builds a `w` × `h` card with `content` in it: centered, or on the left and centered
--- vertically (koreader/frontend/ui/widget/container/leftcontainer.lua).
---@param w integer
---@param h integer
---@param content table KOReader widget no bigger than Card.innerSize(w, h)
---@param align string|nil "center" (default) or "left"
---@return table widget
function Card.build(w, h, content, align)
    local inner_w, inner_h = Card.innerSize(w, h)
    local Container = align == "left" and LeftContainer or CenterContainer
    return FrameContainer:new {
        background = Tokens.color.card,
        color = Tokens.color.line,
        bordersize = Tokens.px(Tokens.size.border),
        radius = Tokens.px(Tokens.size.radius),
        padding = Tokens.px(Tokens.size.pad),
        Container:new {
            dimen = Geom:new { w = inner_w, h = inner_h },
            -- The grid keeps the user's layout in right-to-left interfaces too.
            allow_mirroring = false,
            content,
        },
    }
end

return Card
