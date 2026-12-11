--[[--
The tab at the top of the home screen that opens the top menu (milestone M8), as in the demos:
a card hanging from the top edge, its line on three sides, with a short bar inside.
--]]

local Geom = require("ui/geometry")
local Widget = require("ui/widget/widget")
local TapArea = require("hearth/ui/components/tap_area")
local Tokens = require("hearth/theme/tokens")

local MenuHandle = Widget:extend {
    dimen = nil,
}

function MenuHandle:paintTo(bb, x, y)
    self.dimen.x, self.dimen.y = x, y
    local size = Tokens.size
    local w, h = self.dimen.w, self.dimen.h
    local r = Tokens.px(size.handle_radius)
    local line = Tokens.px(size.border)
    -- Its line on the sides and the bottom: the card is painted inside it, flush with the top.
    bb:paintRect(x, y, w, h - r, Tokens.color.line)
    bb:paintRoundedRect(x, y + h - 2 * r, w, 2 * r, Tokens.color.line, r)
    local inner_r = math.max(0, r - line)
    bb:paintRect(x + line, y, w - 2 * line, h - line - inner_r, Tokens.color.card)
    bb:paintRoundedRect(
        x + line,
        y + h - line - 2 * inner_r,
        w - 2 * line,
        2 * inner_r,
        Tokens.color.card,
        inner_r
    )
    local bar_w, bar_h = Tokens.px(size.handle_bar_w), Tokens.px(size.handle_bar_h)
    bb:paintRoundedRect(
        x + math.floor((w - bar_w) / 2),
        y + math.floor((h - bar_h) / 2),
        bar_w,
        bar_h,
        Tokens.color.ink,
        math.floor(bar_h / 2)
    )
end

--- The tab, which calls `on_tap` when tapped.
---@param on_tap function
---@return table widget
function MenuHandle.build(on_tap)
    local size = Tokens.size
    local handle = MenuHandle:new {
        dimen = Geom:new { w = Tokens.px(size.handle_w), h = Tokens.px(size.handle_h) },
    }
    return TapArea.wrap(handle, on_tap)
end

return MenuHandle
