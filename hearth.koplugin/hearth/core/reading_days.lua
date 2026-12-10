--[[--
Days with reading, from the minutes of each day: the current and the best streak, the days of
this week (Monday first, as in the demos) and the last days for the streak calendar.
Pure (rule A3): days are "YYYY-MM-DD" keys in local time, as the Statistics plugin groups them
(plugins/statistics.koplugin/main.lua:2157).
--]]

local ReadingDays = {}

local DAY = 86400

-- Noon of a day, so that stepping by days never trips over a change of daylight saving time.
local function noon(t)
    return os.time { year = t.year, month = t.month, day = t.day, hour = 12 }
end

--- Key of the day `offset` days after the day of `now` (before it, when negative).
---@param now integer seconds
---@param offset integer|nil
---@return string key "YYYY-MM-DD"
function ReadingDays.key(now, offset)
    local t = os.date("*t", now)
    return os.date("%Y-%m-%d", noon(t) + (offset or 0) * DAY)
end

--- A number for the day of `now` that grows by one each day, to choose something new each day.
---@param now integer seconds
---@return integer
function ReadingDays.number(now)
    return math.floor(noon(os.date("*t", now)) / DAY)
end

local function keyTime(key)
    local year, month, day = key:match("^(%d+)-(%d+)-(%d+)$")
    if not year then
        return nil
    end
    return noon { year = tonumber(year), month = tonumber(month), day = tonumber(day) }
end

--- Days in a row with reading up to today. A day not read yet does not break it: then it counts
--- up to yesterday.
---@param read table set of day keys with reading
---@param now integer seconds
---@return integer
function ReadingDays.current(read, now)
    local offset = read[ReadingDays.key(now)] and 0 or -1
    local count = 0
    while read[ReadingDays.key(now, offset - count)] do
        count = count + 1
    end
    return count
end

--- The longest run of days in a row with reading.
---@param keys string[] day keys, in any order
---@return integer
function ReadingDays.best(keys)
    local times = {}
    for _, key in ipairs(keys) do
        times[#times + 1] = keyTime(key)
    end
    table.sort(times)
    local best, run, last = 0, 0, nil
    for _, t in ipairs(times) do
        local step = last and math.floor((t - last) / DAY + 0.5)
        if step ~= 0 then -- 0: the same day twice
            run = step == 1 and run + 1 or 1
            best = math.max(best, run)
        end
        last = t
    end
    return best
end

--- The seven days of this week, Monday first.
---@param seconds table seconds read, by day key
---@param now integer
---@return table[] days: key, seconds, today, future
function ReadingDays.week(seconds, now)
    local wday = os.date("*t", now).wday -- 1 is Sunday
    local monday = -((wday + 5) % 7)
    local days = {}
    for i = 0, 6 do
        local offset = monday + i
        local key = ReadingDays.key(now, offset)
        days[#days + 1] = {
            key = key,
            seconds = offset <= 0 and (seconds[key] or 0) or 0,
            today = offset == 0,
            future = offset > 0,
        }
    end
    return days
end

--- The last `count` days, today last.
---@param read table set of day keys with reading
---@param now integer
---@param count integer
---@return table[] days: key, read, today
function ReadingDays.last(read, now, count)
    local days = {}
    for offset = 1 - count, 0 do
        local key = ReadingDays.key(now, offset)
        days[#days + 1] = { key = key, read = read[key] == true, today = offset == 0 }
    end
    return days
end

--- Hours and minutes of a number of minutes.
---@param minutes integer
---@return integer hours, integer minutes
function ReadingDays.hoursMinutes(minutes)
    return math.floor(minutes / 60), minutes % 60
end

return ReadingDays
