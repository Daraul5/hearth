--[[--
Progress bar of style B: a pill with a 3 px border, filled with ink up to the percentage.

Built on KOReader's ProgressWidget (koreader/frontend/ui/widget/progresswidget.lua).
--]]

local ProgressWidget = require("ui/widget/progresswidget")
local Tokens = require("hearth/theme/tokens")

local ProgressBar = {}

--- A progress bar `width` pixels wide.
---@param width integer
---@param fraction number from 0 to 1
---@return table widget
function ProgressBar.build(width, fraction)
    local height = Tokens.px(Tokens.size.bar_h)
    return ProgressWidget:new {
        width = width,
        height = height,
        percentage = math.max(0, math.min(1, fraction or 0)),
        radius = math.floor(height / 2),
        bordersize = Tokens.px(Tokens.size.border),
        bordercolor = Tokens.color.ink,
        bgcolor = Tokens.color.card,
        fillcolor = Tokens.color.ink,
        margin_h = 0,
        margin_v = 0,
    }
end

return ProgressBar
