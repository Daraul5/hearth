--[[--
Icons of the demos, bundled as SVG in assets/icons/ and drawn black on the card.

KOReader's IconWidget draws a given file as an ImageWidget (iconwidget.lua init).
--]]

local IconWidget = require("ui/widget/iconwidget")
local Compat = require("hearth/core/compat")
local Tokens = require("hearth/theme/tokens")

local Icon = {}

--- An icon, square unless `design_h` is given.
---@param name string file name in assets/icons/, without ".svg"
---@param design_size number side (or width) in design pixels
---@param design_h number|nil height in design pixels
---@return table widget
function Icon.build(name, design_size, design_h)
    return IconWidget:new {
        file = Compat.assetPath("icons/" .. name .. ".svg"),
        width = Tokens.px(design_size),
        height = Tokens.px(design_h or design_size),
    }
end

return Icon
