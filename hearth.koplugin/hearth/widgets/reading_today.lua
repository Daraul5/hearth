--[[--
Reading today: the minutes read today, as the Statistics plugin counts them, and the daily goal
with its bar (the goal is the widget's setting). Tapping it opens KOReader's reading progress
(Dispatcher action "reading_progress", plugins/statistics.koplugin/main.lua:100-101).
--]]

local CenterContainer = require("ui/widget/container/centercontainer")
local Geom = require("ui/geometry")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local Fit = require("hearth/ui/components/fit")
local ProgressBar = require("hearth/ui/components/progress_bar")
local TapArea = require("hearth/ui/components/tap_area")
local Text = require("hearth/ui/components/text")
local Tokens = require("hearth/theme/tokens")
local WidgetSettings = require("hearth/core/widget_settings")
local _ = require("hearth/core/i18n").gettext
local T = require("ffi/util").template

local ReadingToday = {}

-- The label, then the goal and its bar, `width` wide.
local function info(label, minutes, goal, width, with_goal)
    local group = VerticalGroup:new {
        align = "left",
        Text.line { text = label, style = "strong", max_width = width },
    }
    if with_goal then
        local text = minutes >= goal and T(_("Goal %1 min ✓"), goal) or T(_("Goal %1 min"), goal)
        group[#group + 1] = VerticalSpan:new { width = Tokens.px(8) }
        group[#group + 1] =
            Text.line { text = text, style = "body", size = 24, color = "muted", max_width = width }
        group[#group + 1] = VerticalSpan:new { width = Tokens.px(8) }
        group[#group + 1] = ProgressBar.build(width, minutes / goal)
    end
    return group
end

local function number(minutes, size)
    return Text.line { text = tostring(minutes), style = "numeral", size = size, tight = true }
end

--- Widget contract (docs/ARQUITECTURA.md): content for a card's inner `w` × `h` pixels.
function ReadingToday.build(ctx, w, h, config)
    local stats = ctx:readingStats()
    local minutes = stats and math.floor(stats.today_seconds / 60) or 0
    local goal = WidgetSettings.value("reading_today", config)
    local iw, ih = Tokens.toDesign(w), Tokens.toDesign(h)
    -- The demos' rules, in design pixels.
    local small = iw < 300
    local row = not small and ih < 200
    local label = small and _("min today") or _("min read today")
    local content
    if row then
        local size = math.max(40, math.floor(math.min(ih * 0.9, 110)))
        local big = Fit.height(h, size, 40, function(s)
            return number(minutes, s)
        end)
        local gap = Tokens.px(20)
        content = HorizontalGroup:new {
            align = "center",
            big,
            HorizontalSpan:new { width = gap },
            info(label, minutes, goal, w - big:getSize().w - gap, true),
        }
    else
        local size = small and math.min((ih - 34) * 0.9, iw / 1.6)
            or math.min((ih - 110) * 0.85, 150)
        local below = info(label, minutes, goal, w, not small)
        local room = h - below:getSize().h - Tokens.px(10)
        local big = Fit.height(room, math.max(40, math.floor(size)), 40, function(s)
            return number(minutes, s)
        end)
        content = VerticalGroup:new {
            align = small and "center" or "left",
            big,
            VerticalSpan:new { width = Tokens.px(10) },
            below,
        }
        if small then
            content = CenterContainer:new { dimen = Geom:new { w = w, h = h }, content }
        end
    end
    return TapArea.wrap(content, function()
        ctx.actions.runAction("reading_progress")
    end)
end

return ReadingToday
