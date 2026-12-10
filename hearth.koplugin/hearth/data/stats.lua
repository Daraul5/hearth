--[[--
Reading time from the database of KOReader's Statistics plugin, opened read-only and closed at
once (rule E2). The queries are the plugin's own, so the numbers are the ones it shows: time and
pages of each day (plugins/statistics.koplugin/main.lua:2144-2186) through its `page_stat` view,
which spreads each saved page over the book's current pages (main.lua:422-452), and today's from
the start of the day (main.lua:1452-1480).
--]]

local SQ3 = require("lua-ljsqlite3/init")
local logger = require("logger")
local time = require("ui/time")
local Compat = require("hearth/core/compat")
local ReadingDays = require("hearth/core/reading_days")

local Stats = {}

-- Days of the streak calendar; this week always falls within them.
local CALENDAR_DAYS = 28

-- Seconds and pages of each day since `since`, by day key in local time.
local DAYS_SQL = [[
    SELECT dates,
           count(*)          AS pages,
           sum(sum_duration) AS durations
    FROM   (
                SELECT strftime('%Y-%m-%d', start_time, 'unixepoch', 'localtime') AS dates,
                       sum(duration)                                              AS sum_duration
                FROM   page_stat
                WHERE  start_time >= {since}
                GROUP  BY id_book, page, dates
           )
    GROUP  BY dates;
]]

-- Every day with some reading, for the best streak. The table itself, as the view adds nothing
-- to the dates.
local ALL_DAYS_SQL = [[
    SELECT DISTINCT strftime('%Y-%m-%d', start_time, 'unixepoch', 'localtime')
    FROM   page_stat_data;
]]

-- The start of the day `days_ago` days before today, as the plugin counts it (main.lua:2146-2150).
local function dayStart(now, days_ago)
    local t = os.date("*t", now)
    return now - (t.hour * 3600 + t.min * 60 + t.sec) - days_ago * 86400
end

local function column(result, index)
    return result and result[index] or {}
end

--- What the stats widgets show, or nil without a Statistics database.
---@param now integer seconds
---@return table|nil stats: today_seconds, today_pages, seconds (by day key), read (set of day
--- keys), current_streak, best_streak, week (hearth/core/reading_days.lua), calendar
function Stats.load(now)
    local path = Compat.statisticsDatabase()
    if not path then
        return nil
    end
    local start = time.now()
    local conn = SQ3.open(path, "ro")
    local sql = DAYS_SQL:gsub("{since}", tostring(dayStart(now, CALENDAR_DAYS - 1)))
    local recent = conn:exec(sql)
    local all = conn:exec(ALL_DAYS_SQL)
    conn:close()

    local seconds, pages, read = {}, {}, {}
    local keys, day_pages, durations = column(recent, 1), column(recent, 2), column(recent, 3)
    for i, key in ipairs(keys) do
        seconds[key] = tonumber(durations[i]) or 0
        pages[key] = tonumber(day_pages[i]) or 0
    end
    local all_keys = {}
    for i, key in ipairs(column(all, 1)) do
        all_keys[i] = key
        read[key] = true
    end
    local today = ReadingDays.key(now)
    logger.dbg("Hearth: reading stats read in", time.to_ms(time.since(start)), "ms")
    return {
        today_seconds = seconds[today] or 0,
        today_pages = pages[today] or 0,
        seconds = seconds,
        read = read,
        current_streak = ReadingDays.current(read, now),
        best_streak = ReadingDays.best(all_keys),
        week = ReadingDays.week(seconds, now),
        calendar = ReadingDays.last(read, now, CALENDAR_DAYS),
    }
end

return Stats
