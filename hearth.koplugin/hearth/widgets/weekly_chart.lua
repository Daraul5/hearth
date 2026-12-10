--[[--
This week: the reading time of each day from Monday, as bars, with the week's total. Today's bar
is filled with ink, the days before with gray, and the days to come are a dashed line. Tapping
it opens KOReader's reading progress (Dispatcher action "reading_progress",
plugins/statistics.koplugin/main.lua:100-101).
--]]

local Geom = require("ui/geometry")
local OverlapGroup = require("ui/widget/overlapgroup")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local Bar = require("hearth/ui/components/bar")
local Outline = require("hearth/ui/components/outline")
local ReadingDays = require("hearth/core/reading_days")
local TapArea = require("hearth/ui/components/tap_area")
local Text = require("hearth/ui/components/text")
local Tokens = require("hearth/theme/tokens")
local _ = require("hearth/core/i18n").gettext
local T = require("ffi/util").template

local WeeklyChart = {}

local BAR_MAX_W = 72 -- design px
local BAR_MIN_H = 8 -- design px: an empty day, and the days to come
local BAR_LINE = 3
local BAR_RADIUS = 10
local LABEL_GAP = 8 -- design px between a bar and its day
local SCALE_MIN = 30 -- minutes: a week of short readings does not fill the chart

-- Monday first, as the days of hearth/core/reading_days.lua.
local function dayLetters()
    return { _("Mo"), _("Tu"), _("We"), _("Th"), _("Fr"), _("Sa"), _("Su") }
end

--- "4 h 35 min", "2 h" or "42 min".
---@param minutes integer
---@return string
function WeeklyChart.duration(minutes)
    local hours, rest = ReadingDays.hoursMinutes(minutes)
    if hours == 0 then
        return T(_("%1 min"), rest)
    end
    return rest == 0 and T(_("%1 h"), hours) or T(_("%1 h %2 min"), hours, rest)
end

-- "This week" on the left, the total on the right, on one baseline.
local function header(total, w)
    return Text.onBaseline(0, {
        Text.line { text = _("This week"), style = "label", color = "muted" },
        Text.line {
            text = WeeklyChart.duration(total),
            style = "numeral",
            size = 40,
            tight = true,
        },
    }, w)
end

local function bar(day, minutes, scale, w, max_h)
    local min_h = Tokens.px(BAR_MIN_H)
    if day.future then
        return Outline.dashed(w, min_h, { line = BAR_LINE, fill = "card" })
    end
    local h = math.max(min_h, math.floor(minutes / scale * max_h + 0.5))
    return Bar.build(w, h, {
        line = BAR_LINE,
        radius = BAR_RADIUS,
        fill = day.today and "ink" or "bar_past",
    })
end

-- One column: the bar standing on the baseline, and the day's letter under it.
local function column(day, letter, scale, col_w, h)
    local label = Text.line {
        text = letter,
        style = day.today and "strong" or "body",
        size = 24,
        color = day.today and "ink" or "muted",
    }
    local label_h = label:getSize().h
    local max_h = math.max(Tokens.px(BAR_MIN_H), h - label_h - Tokens.px(LABEL_GAP))
    local minutes = math.floor(day.seconds / 60)
    local box = bar(day, minutes, scale, math.min(col_w, Tokens.px(BAR_MAX_W)), max_h)
    local box_size = box:getSize()
    box.overlap_offset = { math.floor((col_w - box_size.w) / 2), max_h - box_size.h }
    label.overlap_offset = { math.floor((col_w - label:getSize().w) / 2), h - label_h }
    return OverlapGroup:new {
        dimen = Geom:new { w = col_w, h = h },
        allow_mirroring = false,
        box,
        label,
    }
end

--- Widget contract (docs/ARQUITECTURA.md): content for a card's inner `w` × `h` pixels.
function WeeklyChart.build(ctx, w, h, config)
    local stats = ctx:readingStats()
    local week = stats and stats.week or ReadingDays.week({}, os.time())
    local total, most = 0, SCALE_MIN
    for _, day in ipairs(week) do
        local minutes = math.floor(day.seconds / 60)
        total = total + minutes
        most = math.max(most, minutes)
    end
    local top = header(total, w)
    local gap = Tokens.toDesign(w) >= 600 and Tokens.px(20) or Tokens.px(10)
    local area_h = math.max(Tokens.px(40), h - top:getSize().h - Tokens.px(Tokens.size.small_gap))
    local col_w = math.floor((w - 6 * gap) / 7)
    local chart = OverlapGroup:new {
        dimen = Geom:new { w = w, h = area_h },
        allow_mirroring = false,
    }
    local letters = dayLetters()
    for i, day in ipairs(week) do
        local col = column(day, letters[i], most, col_w, area_h)
        col.overlap_offset = { (i - 1) * (col_w + gap), 0 }
        chart[#chart + 1] = col
    end
    local group = VerticalGroup:new {
        align = "left",
        top,
        VerticalSpan:new { width = Tokens.px(Tokens.size.small_gap) },
        chart,
    }
    return TapArea.wrap(group, function()
        ctx.actions.runAction("reading_progress")
    end)
end

return WeeklyChart
