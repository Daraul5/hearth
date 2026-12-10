--[[--
Highlight of the day: a passage highlighted in one of the recent books, a different one each
day (hearth/data/highlights.lua), with its book. Tapping it opens the book at that passage.
--]]

local CenterContainer = require("ui/widget/container/centercontainer")
local Geom = require("ui/geometry")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local TapArea = require("hearth/ui/components/tap_area")
local Text = require("hearth/ui/components/text")
local Tokens = require("hearth/theme/tokens")
local _ = require("hearth/core/i18n").gettext
local T = require("ffi/util").template

local DailyHighlight = {}

local GAP = 14 -- design px between the blocks

local function source(highlight)
    if highlight.authors and highlight.authors ~= "" then
        local author = highlight.authors:gsub("\n.*", "") -- the first of several
        return T(_("— %1, %2"), author, highlight.title)
    end
    return T(_("— %1"), highlight.title)
end

local function quoteSize(iw, ih)
    if iw >= 600 then
        return ih >= 400 and 46 or 36
    end
    return ih >= 400 and 34 or 28
end

-- The label, the fleuron, the passage in the space left, and its book.
local function layout(highlight, w, h, iw, ih)
    local gap = Tokens.px(GAP)
    local top = VerticalGroup:new {
        align = "left",
        Text.line { text = _("Highlight of the day"), style = "label", color = "muted" },
    }
    if ih >= 350 then
        top[#top + 1] = VerticalSpan:new { width = gap }
        top[#top + 1] = CenterContainer:new {
            dimen = Geom:new { w = w, h = Tokens.px(34) },
            Text.line { text = "❦", style = "body", size = 34, color = "muted" },
        }
    end
    local bottom
    if ih >= 250 then
        bottom = Text.line {
            text = source(highlight),
            style = "body",
            size = 24,
            color = "muted",
            max_width = w,
        }
    end
    local room = h - top:getSize().h - gap - (bottom and bottom:getSize().h + gap or 0)
    local quote = Text.box {
        text = T(_("“%1”"), highlight.text),
        style = "quote",
        size = quoteSize(iw, ih),
        line_height = 0.35,
        width = w,
        max_height = math.max(1, room),
    }
    local group = VerticalGroup:new {
        align = "left",
        top,
        VerticalSpan:new { width = gap },
        CenterContainer:new {
            dimen = Geom:new { w = w, h = math.max(quote:getSize().h, room) },
            quote,
        },
    }
    if bottom then
        group[#group + 1] = VerticalSpan:new { width = gap }
        group[#group + 1] = bottom
    end
    return group
end

local function empty(w, h)
    local label = Text.line { text = _("Highlight of the day"), style = "label", color = "muted" }
    local gap = Tokens.px(GAP)
    return VerticalGroup:new {
        align = "left",
        label,
        VerticalSpan:new { width = gap },
        Text.box {
            text = _("Highlight passages as you read: one of them will show up here each day."),
            style = "body",
            size = 26,
            color = "muted",
            width = w,
            max_height = math.max(1, h - label:getSize().h - gap),
        },
    }
end

--- Widget contract (docs/ARQUITECTURA.md): content for a card's inner `w` × `h` pixels.
function DailyHighlight.build(ctx, w, h, config)
    local highlight = ctx:dailyHighlight()
    if not highlight then
        return empty(w, h)
    end
    local content = layout(highlight, w, h, Tokens.toDesign(w), Tokens.toDesign(h))
    return TapArea.wrap(content, function()
        ctx.actions.openHighlight(highlight)
    end)
end

return DailyHighlight
