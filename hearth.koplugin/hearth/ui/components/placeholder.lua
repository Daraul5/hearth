--[[--
Stand-in cards: for a widget that is not written yet or whose type Hearth does not know (its
name and its size in cells), and for a widget that failed to draw.
--]]

local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local Card = require("hearth/ui/components/card")
local Text = require("hearth/ui/components/text")
local Tokens = require("hearth/theme/tokens")
local _ = require("hearth/core/i18n").gettext
local T = require("ffi/util").template

local Placeholder = {}

-- A card with a title over a caption; the title ends in "…" when it does not fit.
local function noticeCard(w, h, title, caption_text)
    local inner_w, inner_h = Card.innerSize(w, h)
    local caption =
        Text.line { text = caption_text, style = "caption", color = "muted", max_width = inner_w }
    local space = math.floor(Tokens.px(Tokens.size.space) / 2)
    return Card.build(
        w,
        h,
        VerticalGroup:new {
            align = "center",
            Text.box {
                text = title,
                style = "body",
                alignment = "center",
                width = inner_w,
                max_height = math.max(1, inner_h - caption:getSize().h - space),
            },
            VerticalSpan:new { width = space },
            caption,
        }
    )
end

--- Card for a widget that is not written yet, `w` × `h` pixels.
---@param w integer pixels
---@param h integer pixels
---@param title string|nil widget name; nil for an unknown widget type
---@param cells table the widget's size in cells, with w and h
---@return table widget
function Placeholder.build(w, h, title, cells)
    return noticeCard(
        w,
        h,
        title or _("Unknown widget"),
        T(_("%1 × %2 · coming soon"), cells.w, cells.h)
    )
end

--- Card for a widget whose build failed (rule B5): the details go to the log.
---@param w integer pixels
---@param h integer pixels
---@param title string widget name
---@return table widget
function Placeholder.broken(w, h, title)
    return noticeCard(w, h, title, _("This widget could not be drawn"))
end

return Placeholder
