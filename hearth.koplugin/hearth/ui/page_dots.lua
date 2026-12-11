--[[--
Page dots under the views (● ○ ○): one per view, the current one filled.

Tapping a dot opens its view. As in the demos, each 22 px dot sits in a 56 px touch slot.
In a right-to-left interface HorizontalGroup mirrors the row (horizontalgroup.lua:20), and the
home screen flips swipes to match.
--]]

local CenterContainer = require("ui/widget/container/centercontainer")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local InputContainer = require("ui/widget/container/inputcontainer")
local Widget = require("ui/widget/widget")
local Chip = require("hearth/ui/components/chip")
local Tokens = require("hearth/theme/tokens")

local PageDots = {}

local function buildDot(filled)
    local size = Tokens.px(Tokens.size.dot)
    local border = Tokens.px(Tokens.size.border)
    return FrameContainer:new {
        bordersize = border,
        color = Tokens.color.ink,
        -- No background: an empty dot shows what is under it.
        background = filled and Tokens.color.ink or nil,
        -- paintBorder and paintRoundedRect cap the radius at half the size: a circle
        -- (koreader/base/ffi/blitbuffer.lua:2105,2175).
        radius = math.floor(size / 2),
        padding = 0,
        Widget:new { dimen = Geom:new { w = size - 2 * border, h = size - 2 * border } },
    }
end

local function buildSlot(filled, on_tap)
    local size = Tokens.px(Tokens.size.dot_slot)
    local slot = InputContainer:new {
        -- InputContainer keeps this size and sets x and y when painted
        -- (koreader/frontend/ui/widget/container/inputcontainer.lua:80-82).
        dimen = Geom:new { w = size, h = size },
        CenterContainer:new {
            dimen = Geom:new { w = size, h = size },
            buildDot(filled),
        },
    }
    slot.ges_events.TapDot = {
        -- A function range is read at tap time, once the slot has been painted
        -- (koreader/frontend/ui/gesturerange.lua:32).
        GestureRange:new {
            ges = "tap",
            range = function()
                return slot.dimen
            end,
        },
    }
    function slot.onTapDot()
        on_tap()
        return true
    end
    return slot
end

--- Builds the row of dots.
---@param count integer number of views
---@param current integer view on screen
---@param on_select function called with the index of the tapped dot
---@param chip boolean|nil over a wallpaper: the row on a pill, as in the demos (rule C19)
---@return table widget
function PageDots.build(count, current, on_select, chip)
    local row = HorizontalGroup:new {}
    for i = 1, count do
        if i > 1 then
            row[#row + 1] = HorizontalSpan:new { width = Tokens.px(Tokens.size.dot_gap) }
        end
        row[#row + 1] = buildSlot(i == current, function()
            on_select(i)
        end)
    end
    if chip then
        local pad = Tokens.size.chip_dots_pad
        return Chip.wrap(row, { top = 0, right = pad, bottom = 0, left = pad })
    end
    return row
end

return PageDots
