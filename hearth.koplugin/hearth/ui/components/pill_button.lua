--[[--
Pill button of style B, 76 px tall: filled with ink and card-colored text (the main action),
or card-colored with an ink border.

Built from a FrameContainer, because KOReader's Button paints its border in its background
color (koreader/frontend/ui/widget/button.lua:221-224).
--]]

local CenterContainer = require("ui/widget/container/centercontainer")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local TapArea = require("hearth/ui/components/tap_area")
local Text = require("hearth/ui/components/text")
local Tokens = require("hearth/theme/tokens")

local PillButton = {}

--- A pill button.
---@param opts table text, on_tap, filled (boolean), max_width (pixels)
---@return table widget
function PillButton.build(opts)
    local height = Tokens.px(Tokens.size.button_h)
    local border = Tokens.px(Tokens.size.border)
    local pad = Tokens.px(Tokens.size.button_pad)
    local label = Text.line {
        text = opts.text,
        style = "button",
        color = opts.filled and "card" or "ink",
        max_width = opts.max_width and (opts.max_width - 2 * (pad + border)) or nil,
    }
    local inner_h = height - 2 * border
    local frame = FrameContainer:new {
        background = opts.filled and Tokens.color.ink or Tokens.color.card,
        color = Tokens.color.ink,
        bordersize = border,
        radius = math.floor(height / 2),
        padding = 0,
        padding_left = pad,
        padding_right = pad,
        CenterContainer:new {
            dimen = Geom:new { w = label:getSize().w, h = inner_h },
            label,
        },
    }
    return TapArea.wrap(frame, opts.on_tap)
end

return PillButton
