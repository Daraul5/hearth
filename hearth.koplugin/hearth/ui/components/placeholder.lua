--[[--
Stand-in card for a widget that is not written yet, or whose type Hearth does not know:
its name and its size in cells. It lets views be laid out and tried before their widgets exist.
--]]

local TextBoxWidget = require("ui/widget/textboxwidget")
local TextWidget = require("ui/widget/textwidget")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local Card = require("hearth/ui/components/card")
local Fonts = require("hearth/theme/fonts")
local Tokens = require("hearth/theme/tokens")
local _ = require("hearth/core/i18n").gettext
local T = require("ffi/util").template

local Placeholder = {}

-- The title, cut with an ellipsis when it would not fit in `max_h`.
local function buildTitle(title, inner_w, max_h)
    local spec = {
        text = title,
        face = Fonts.face("body"),
        fgcolor = Tokens.color.ink,
        bgcolor = Tokens.color.card,
        alignment = "center",
        width = inner_w,
    }
    local box = TextBoxWidget:new(spec)
    if box:getSize().h <= max_h then
        return box
    end
    box:free()
    -- koreader/frontend/ui/widget/textboxwidget.lua:16-18
    spec.height = max_h
    spec.height_adjust = true
    spec.height_overflow_show_ellipsis = true
    return TextBoxWidget:new(spec)
end

--- Builds a placeholder card of `w` × `h` pixels.
---@param w integer pixels
---@param h integer pixels
---@param title string|nil widget name; nil for an unknown widget type
---@param cells table the widget's size in cells, with w and h
---@return table widget
function Placeholder.build(w, h, title, cells)
    local inner_w, inner_h = Card.innerSize(w, h)
    local caption = TextWidget:new {
        text = T(_("%1 × %2 · coming soon"), cells.w, cells.h),
        face = Fonts.face("caption"),
        fgcolor = Tokens.color.muted,
        max_width = inner_w,
    }
    local space = math.floor(Tokens.px(Tokens.size.space) / 2)
    local max_title_h = math.max(1, inner_h - caption:getSize().h - space)
    return Card.build(
        w,
        h,
        VerticalGroup:new {
            align = "center",
            buildTitle(title or _("Unknown widget"), inner_w, max_title_h),
            VerticalSpan:new { width = space },
            caption,
        }
    )
end

return Placeholder
