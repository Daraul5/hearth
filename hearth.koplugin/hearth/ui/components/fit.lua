--[[--
Big numbers that must fit their widget. The demos size them from the widget's space with
CSS line-height 1, but a KOReader text line is as tall as its font's full height, so a size
taken from the demos can come out a little too tall: then it is built again, smaller.
--]]

local Tokens = require("hearth/theme/tokens")

local Fit = {}

--- Calls `build(size)` and, while what it returns is taller than `max_h`, again with a smaller
--- size, never below `min_size`.
---@param max_h integer screen px
---@param size integer design px
---@param min_size integer design px
---@param build function returns a widget for a size
---@return table widget
function Fit.height(max_h, size, min_size, build)
    local widget = build(size)
    for _ = 1, 4 do
        local over = widget:getSize().h - max_h
        if over <= 0 or size <= min_size then
            break
        end
        widget:free()
        size = math.max(min_size, size - math.max(1, math.ceil(Tokens.toDesign(over))))
        widget = build(size)
    end
    return widget
end

return Fit
