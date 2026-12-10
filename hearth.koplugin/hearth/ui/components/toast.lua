--[[--
Short message of the edit mode ("«Clock» removed"): an ink pill with card-colored text,
centered near the bottom of the screen, as in the demos.
--]]

local FrameContainer = require("ui/widget/container/framecontainer")
local Text = require("hearth/ui/components/text")
local Tokens = require("hearth/theme/tokens")

local Toast = {}

--- A toast with `text`, never wider than the screen allows.
---@param text string
---@param screen_w integer
---@return table widget
function Toast.build(text, screen_w)
    local pad_h = Tokens.px(Tokens.size.toast_pad_h)
    local max_text_w = math.min(
        Tokens.px(Tokens.size.toast_max_w),
        screen_w - 2 * Tokens.px(Tokens.size.margin)
    ) - 2 * pad_h
    local line = Text.line { text = text, style = "button", color = "card" }
    local content = line
    if line:getSize().w > max_text_w then
        line:free()
        content = Text.box {
            text = text,
            style = "button",
            color = "card",
            bgcolor = "ink",
            alignment = "center",
            width = max_text_w,
        }
    end
    local pad_v = Tokens.px(Tokens.size.toast_pad_v)
    local h = content:getSize().h + 2 * pad_v
    return FrameContainer:new {
        background = Tokens.color.ink,
        bordersize = 0,
        radius = math.floor(h / 2),
        padding = 0,
        padding_top = pad_v,
        padding_bottom = pad_v,
        padding_left = pad_h,
        padding_right = pad_h,
        content,
    }
end

return Toast
