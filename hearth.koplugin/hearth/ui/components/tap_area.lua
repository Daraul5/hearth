--[[--
Makes any widget tappable: the whole widget is the touch target.

Same pattern as KOReader's own buttons: an InputContainer of the widget's size, whose x and y
are set when painted (koreader/frontend/ui/widget/container/inputcontainer.lua:80-82), and a
range read at tap time (koreader/frontend/ui/gesturerange.lua:32).
--]]

local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local InputContainer = require("ui/widget/container/inputcontainer")

local TapArea = {}

--- Wraps `widget` so that a tap on it calls `on_tap`.
---@param widget table
---@param on_tap function
---@return table widget
function TapArea.wrap(widget, on_tap)
    local size = widget:getSize()
    local area = InputContainer:new {
        dimen = Geom:new { w = size.w, h = size.h },
        widget,
    }
    area.ges_events.TapArea = {
        GestureRange:new {
            ges = "tap",
            range = function()
                return area.dimen
            end,
        },
    }
    function area.onTapArea()
        on_tap()
        return true
    end
    return area
end

return TapArea
