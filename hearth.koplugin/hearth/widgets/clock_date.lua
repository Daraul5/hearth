--[[--
Clock and date. Wide (4 cells): the time on the left, the weekday and date on the right.
Narrow: the time over a short date ("Wed, Dec 9"). Sizes follow the demos' rules, in design
pixels.
--]]

local Geom = require("ui/geometry")
local OverlapGroup = require("ui/widget/overlapgroup")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local util = require("util")
local Text = require("hearth/ui/components/text")
local Tokens = require("hearth/theme/tokens")
local _ = require("hearth/core/i18n").gettext
local T = require("ffi/util").template

local ClockDate = {}

-- Own day and month names: KOReader's Spanish ones are capitalized ("Martes", "Diciembre").
local function dayName(wday)
    local names = {
        _("Sunday"),
        _("Monday"),
        _("Tuesday"),
        _("Wednesday"),
        _("Thursday"),
        _("Friday"),
        _("Saturday"),
    }
    return names[wday]
end

--- Name of a month (1-12), in lower case as Spanish writes it.
---@param month integer
---@return string
function ClockDate.monthName(month)
    local names = {
        _("January"),
        _("February"),
        _("March"),
        _("April"),
        _("May"),
        _("June"),
        _("July"),
        _("August"),
        _("September"),
        _("October"),
        _("November"),
        _("December"),
    }
    return names[month]
end

local function capitalize(text)
    return (text:gsub("^%l", string.upper))
end

--- The weekday and the date, as the top menu shows them: "Thursday, December 10".
---@param date table from os.date("*t")
---@return string
function ClockDate.longDate(date)
    local day = T(_("%1 %2"), ClockDate.monthName(date.month), date.day)
    return capitalize(T(_("%1, %2"), dayName(date.wday), day))
end

-- First three letters of a name, counting accented letters as one
-- (koreader/frontend/util.lua:469).
local function abbreviate(name)
    return table.concat(util.splitToChars(name), "", 1, math.min(3, #util.splitToChars(name)))
end

local function shortDate(date)
    return T(
        _("%1, %2 %3"),
        abbreviate(dayName(date.wday)),
        abbreviate(ClockDate.monthName(date.month)),
        date.day
    )
end

local function wideLayout(device, date, w, h, time_size)
    local time = Text.line { text = device.time_text, style = "numeral", size = time_size }
    local right = VerticalGroup:new {
        align = "right",
        Text.line { text = capitalize(dayName(date.wday)), style = "title", size = 52 },
        VerticalSpan:new { width = Tokens.px(6) },
        Text.line {
            text = T(_("%1 %2"), ClockDate.monthName(date.month), date.day),
            style = "body",
            size = 28,
            color = "muted",
        },
    }
    local time_size_px, right_size = time:getSize(), right:getSize()
    time.overlap_offset = { 0, math.floor((h - time_size_px.h) / 2) }
    right.overlap_offset = { w - right_size.w, math.floor((h - right_size.h) / 2) }
    return OverlapGroup:new {
        dimen = Geom:new { w = w, h = h },
        allow_mirroring = false,
        time,
        right,
    }
end

local function narrowLayout(device, date, w, show_date, time_size)
    local group = VerticalGroup:new {
        align = "left",
        Text.line { text = device.time_text, style = "numeral", size = time_size, max_width = w },
    }
    if show_date then
        group[#group + 1] = VerticalSpan:new { width = Tokens.px(6) }
        group[#group + 1] = Text.line {
            text = shortDate(date),
            style = "body",
            size = 26,
            color = "muted",
            max_width = w,
        }
    end
    return group
end

--- Widget contract (docs/ARQUITECTURA.md): content for a card's inner `w` × `h` pixels.
function ClockDate.build(ctx, w, h, config)
    local device = ctx:device()
    local date = os.date("*t", device.now)
    local iw, ih = Tokens.toDesign(w), Tokens.toDesign(h)
    local wide = iw >= 560
    local show_date = not (iw < 200 and ih < 160)
    local time_size
    if wide then
        time_size = math.min(ih * 0.86, (iw - 330) / 2.6)
    else
        time_size = math.min((ih - (show_date and 44 or 0)) * 0.88, iw / 2.7)
    end
    time_size = math.max(40, math.floor(time_size))
    if wide then
        return wideLayout(device, date, w, h, time_size)
    end
    return narrowLayout(device, date, w, show_date, time_size)
end

return ClockDate
