--[[--
Card of style B: card fill, 3 px border, rounded corners and inner padding.

A card is exactly as big as the rectangle it is given, whatever its content, so it fills its
grid cells. FrameContainer measures itself from its content (framecontainer.lua:54-66), hence
the CenterContainer of the inner size.
--]]

local CenterContainer = require("ui/widget/container/centercontainer")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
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

--- Builds a `w` × `h` card with `content` centered in it.
---@param w integer
---@param h integer
---@param content table KOReader widget no bigger than Card.innerSize(w, h)
---@return table widget
function Card.build(w, h, content)
    local inner_w, inner_h = Card.innerSize(w, h)
    return FrameContainer:new {
        background = Tokens.color.card,
        color = Tokens.color.line,
        bordersize = Tokens.px(Tokens.size.border),
        radius = Tokens.px(Tokens.size.radius),
        padding = Tokens.px(Tokens.size.pad),
        CenterContainer:new {
            dimen = Geom:new { w = inner_w, h = inner_h },
            content,
        },
    }
end

return Card
