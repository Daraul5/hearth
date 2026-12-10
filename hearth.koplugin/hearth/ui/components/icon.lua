--[[--
Icons of the demos, bundled as SVG in assets/icons/ and drawn black on the card.

KOReader's IconWidget draws a given file as an ImageWidget (iconwidget.lua init).
--]]

local IconWidget = require("ui/widget/iconwidget")
local Compat = require("hearth/core/compat")
local Tokens = require("hearth/theme/tokens")

local Icon = {}

--- A square icon.
---@param name string file name in assets/icons/, without ".svg"
---@param design_size number side in design pixels
---@return table widget
function Icon.build(name, design_size)
    local side = Tokens.px(design_size)
    return IconWidget:new {
        file = Compat.assetPath("icons/" .. name .. ".svg"),
        width = side,
        height = side,
    }
end

return Icon
