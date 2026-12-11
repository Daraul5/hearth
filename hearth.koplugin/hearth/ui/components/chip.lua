--[[--
A pill of card color with a line around it (milestone M8): what keeps text readable over a
wallpaper (rule C19). Around the view's title, the header's right group and the page dots, as
in the demos.
--]]

local FrameContainer = require("ui/widget/container/framecontainer")
local Tokens = require("hearth/theme/tokens")

local Chip = {}

--- `widget` on a pill, with this padding around it, in design pixels.
---@param widget table
---@param pad table top, right, bottom and left
---@return table widget
function Chip.wrap(widget, pad)
    local border = Tokens.px(Tokens.size.border)
    local top, bottom = Tokens.px(pad.top), Tokens.px(pad.bottom)
    local height = widget:getSize().h + top + bottom + 2 * border
    return FrameContainer:new {
        background = Tokens.color.card,
        color = Tokens.color.line,
        bordersize = border,
        -- KOReader caps the radius at half the height: a pill (blitbuffer.lua:2105,2175).
        radius = math.floor(height / 2),
        padding = 0,
        padding_top = top,
        padding_right = Tokens.px(pad.right),
        padding_bottom = bottom,
        padding_left = Tokens.px(pad.left),
        widget,
    }
end

return Chip
