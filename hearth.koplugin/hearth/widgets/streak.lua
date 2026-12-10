--[[--
Streak: the days in a row with some reading, from the Statistics plugin. Large, with the last
four weeks as a calendar of squares (today ringed); in a row, with a candle and the best streak;
small, just the number. Tapping it opens KOReader's reading calendar (Dispatcher action
"stats_calendar_view", plugins/statistics.koplugin/main.lua:104-105).
--]]

local CenterContainer = require("ui/widget/container/centercontainer")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local OverlapGroup = require("ui/widget/overlapgroup")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local Widget = require("ui/widget/widget")
local Fit = require("hearth/ui/components/fit")
local Icon = require("hearth/ui/components/icon")
local Outline = require("hearth/ui/components/outline")
local ReadingDays = require("hearth/core/reading_days")
local TapArea = require("hearth/ui/components/tap_area")
local Text = require("hearth/ui/components/text")
local Tokens = require("hearth/theme/tokens")
local _ = require("hearth/core/i18n").gettext
local N_ = require("hearth/core/i18n").ngettext
local T = require("ffi/util").template

local Streak = {}

local SQUARE_GAP = 8 -- design px between the squares of the calendar
local RING_OFFSET = 3 -- design px between today's square and its ring
local LINE = 3 -- design px of the squares' border and of the ring

local function number(count, size, max_width)
    return Text.line {
        text = tostring(count),
        style = "numeral",
        size = size,
        tight = true,
        max_width = max_width,
    }
end

-- "Streak" on the left, "12 days in a row" on the right, on one baseline.
local function header(count, w)
    local right = Text.onBaseline(Tokens.px(8), {
        number(count, 48),
        Text.line { text = N_("day in a row", "days in a row", count), style = "body", size = 28 },
    })
    return Text.onBaseline(0, {
        Text.line { text = _("Streak"), style = "label", color = "muted" },
        right,
    }, w)
end

local function square(day, side, radius)
    local border = Tokens.px(LINE)
    return FrameContainer:new {
        background = day.read and Tokens.color.ink or Tokens.color.card,
        color = Tokens.color.ink,
        bordersize = border,
        radius = radius,
        padding = 0,
        Widget:new { dimen = Geom:new { w = side - 2 * border, h = side - 2 * border } },
    }
end

-- Four rows of seven days, oldest first, today ringed.
local function calendar(days, side_design)
    local side, gap = Tokens.px(side_design), Tokens.px(SQUARE_GAP)
    local radius = Tokens.px(math.floor(side_design / 4))
    local group = OverlapGroup:new {
        dimen = Geom:new { w = 7 * side + 6 * gap, h = 4 * side + 3 * gap },
        allow_mirroring = false,
    }
    for i, day in ipairs(days) do
        local x = ((i - 1) % 7) * (side + gap)
        local y = math.floor((i - 1) / 7) * (side + gap)
        local box = square(day, side, radius)
        box.overlap_offset = { x, y }
        group[#group + 1] = box
        if day.today then
            local out = Tokens.px(RING_OFFSET + LINE)
            local ring = Outline.solid(side + 2 * out, side + 2 * out, {
                line = LINE,
                radius = math.floor(side_design / 4) + RING_OFFSET + LINE,
            })
            ring.overlap_offset = { x - out, y - out }
            group[#group + 1] = ring
        end
    end
    return group
end

local function largeLayout(stats, w, h, iw, ih)
    local top = header(stats.current_streak, w)
    local side = math.floor(math.min((iw - 48) / 7, (ih - 72 - 24) / 4))
    return VerticalGroup:new {
        align = "left",
        top,
        CenterContainer:new {
            dimen = Geom:new { w = w, h = math.max(0, h - top:getSize().h) },
            calendar(stats.calendar, math.max(8, side)),
        },
    }
end

local function rowLayout(stats, w, h, size)
    local count = stats.current_streak
    local words = VerticalGroup:new {
        align = "left",
        Text.line { text = N_("day in a row", "days in a row", count), style = "strong" },
        VerticalSpan:new { width = Tokens.px(6) },
        Text.line {
            text = T(_("Best streak: %1"), stats.best_streak),
            style = "body",
            size = 24,
            color = "muted",
        },
    }
    local gap = Tokens.px(16)
    local candle = Icon.build("candle", 56)
    local room = w - candle:getSize().w - words:getSize().w - 2 * gap
    local big = Fit.height(h, size, 40, function(s)
        return number(count, s, room)
    end)
    return HorizontalGroup:new {
        align = "center",
        candle,
        HorizontalSpan:new { width = gap },
        big,
        HorizontalSpan:new { width = gap },
        words,
    }
end

local function smallLayout(stats, w, h, size)
    local count = stats.current_streak
    local words = Text.line {
        text = N_("day", "days", count),
        style = "body",
        size = 24,
        color = "muted",
        max_width = w,
    }
    local gap = Tokens.px(6)
    local big = Fit.height(h - words:getSize().h - gap, size, 40, function(s)
        return number(count, s)
    end)
    return CenterContainer:new {
        dimen = Geom:new { w = w, h = h },
        VerticalGroup:new { align = "center", big, VerticalSpan:new { width = gap }, words },
    }
end

--- Widget contract (docs/ARQUITECTURA.md): content for a card's inner `w` × `h` pixels.
function Streak.build(ctx, w, h, config)
    -- Without the Statistics plugin's database, nothing read yet.
    local stats = ctx:readingStats()
        or { current_streak = 0, best_streak = 0, calendar = ReadingDays.last({}, os.time(), 28) }
    local iw, ih = Tokens.toDesign(w), Tokens.toDesign(h)
    -- The demos' rules, in design pixels.
    local large = iw >= 300 and ih >= 200
    local small = not large and iw < 300
    local content
    if large then
        content = largeLayout(stats, w, h, iw, ih)
    elseif small then
        content =
            smallLayout(stats, w, h, math.max(40, math.floor(math.min(iw / 1.6, (ih - 34) * 0.9))))
    else
        content = rowLayout(stats, w, h, math.max(40, math.floor(math.min(ih * 0.85, 96))))
    end
    return TapArea.wrap(content, function()
        ctx.actions.runAction("stats_calendar_view")
    end)
end

return Streak
