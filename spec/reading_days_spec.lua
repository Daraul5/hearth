-- hearth/core/reading_days.lua and hearth/core/widget_settings.lua: streaks, weeks and goals.
local ReadingDays = require("hearth/core/reading_days")
local WidgetSettings = require("hearth/core/widget_settings")

-- Wednesday 10 December 2025, at 21:30 local time.
local NOW = os.time { year = 2025, month = 12, day = 10, hour = 21, min = 30 }

local function set(keys)
    local s = {}
    for _, key in ipairs(keys) do
        s[key] = true
    end
    return s
end

describe("ReadingDays", function()
    it("names days around today", function()
        assert.are.equal("2025-12-10", ReadingDays.key(NOW))
        assert.are.equal("2025-12-09", ReadingDays.key(NOW, -1))
        assert.are.equal("2025-11-30", ReadingDays.key(NOW, -10))
        assert.are.equal("2026-01-01", ReadingDays.key(NOW, 22))
    end)

    it("numbers days one after another", function()
        local tomorrow = os.time { year = 2025, month = 12, day = 11, hour = 1 }
        assert.are.equal(ReadingDays.number(NOW) + 1, ReadingDays.number(tomorrow))
        local morning = os.time { year = 2025, month = 12, day = 10, hour = 0, min = 5 }
        assert.are.equal(ReadingDays.number(NOW), ReadingDays.number(morning))
    end)

    it("counts the current streak, up to yesterday while today is not read yet", function()
        local read = set { "2025-12-10", "2025-12-09", "2025-12-08", "2025-12-06" }
        assert.are.equal(3, ReadingDays.current(read, NOW))
        read["2025-12-10"] = nil
        assert.are.equal(2, ReadingDays.current(read, NOW))
        assert.are.equal(0, ReadingDays.current(set { "2025-12-07" }, NOW))
        assert.are.equal(0, ReadingDays.current({}, NOW))
    end)

    it("finds the best streak, across months and in any order", function()
        local keys = { "2025-12-01", "2025-11-29", "2025-11-30", "2025-12-05", "2025-11-28" }
        assert.are.equal(4, ReadingDays.best(keys))
        assert.are.equal(1, ReadingDays.best { "2025-12-01", "2025-12-01" })
        assert.are.equal(0, ReadingDays.best {})
    end)

    it("lays out this week from Monday, with the days to come empty", function()
        local week = ReadingDays.week({ ["2025-12-08"] = 600, ["2025-12-10"] = 120 }, NOW)
        assert.are.equal(7, #week)
        assert.are.equal("2025-12-08", week[1].key)
        assert.are.equal(600, week[1].seconds)
        assert.are.equal(0, week[2].seconds)
        assert.is_true(week[3].today)
        assert.are.equal(120, week[3].seconds)
        assert.is_true(week[4].future)
        assert.are.equal("2025-12-14", week[7].key)
        local sunday = os.time { year = 2025, month = 12, day = 14, hour = 9 }
        assert.are.equal("2025-12-08", ReadingDays.week({}, sunday)[1].key)
        assert.is_true(ReadingDays.week({}, sunday)[7].today)
    end)

    it("lists the last days, today last", function()
        local days = ReadingDays.last(set { "2025-12-10", "2025-11-13" }, NOW, 28)
        assert.are.equal(28, #days)
        assert.are.equal("2025-11-13", days[1].key)
        assert.is_true(days[1].read)
        assert.is_false(days[2].read)
        assert.is_true(days[28].today and days[28].read)
    end)

    it("splits minutes into hours and minutes", function()
        assert.are.same({ 4, 35 }, { ReadingDays.hoursMinutes(275) })
        assert.are.same({ 0, 42 }, { ReadingDays.hoursMinutes(42) })
    end)
end)

describe("WidgetSettings", function()
    it("knows which widgets have a setting", function()
        assert.are.equal("goal", WidgetSettings.get("reading_today").key)
        assert.is_nil(WidgetSettings.get("clock_date"))
    end)

    it("falls back to the default for a missing or broken value", function()
        assert.are.equal(30, WidgetSettings.value("reading_today", {}))
        assert.are.equal(30, WidgetSettings.value("reading_today", { goal = "x" }))
        assert.are.equal(30, WidgetSettings.value("yearly_goal", { goal = 2.5 }))
        assert.are.equal(600, WidgetSettings.value("reading_today", { goal = 9000 }))
        assert.are.equal(12, WidgetSettings.value("yearly_goal", { goal = 12 }))
        assert.is_nil(WidgetSettings.value("ornament", {}))
    end)

    it("saves a value within its range", function()
        local config = {}
        assert.is_true(WidgetSettings.set("yearly_goal", config, 12))
        assert.are.equal(12, config.goal)
        assert.is_false(WidgetSettings.set("yearly_goal", config, 12))
        WidgetSettings.set("yearly_goal", config, 0)
        assert.are.equal(1, config.goal)
        assert.is_false(WidgetSettings.set("shortcuts", config, 3))
    end)

    it("has the quick goals of the goal sheet, within their ranges", function()
        for _, widget_type in ipairs { "reading_today", "yearly_goal" } do
            local spec = WidgetSettings.get(widget_type)
            assert.is_true(#spec.presets >= 4)
            for _, preset in ipairs(spec.presets) do
                assert.is_true(preset >= spec.min and preset <= spec.max)
                assert.are.equal(0, (preset - spec.min) % spec.step)
            end
        end
    end)

    it("names the sheet that edits each widget (milestone M7)", function()
        assert.are.equal("goal", WidgetSettings.editor("reading_today"))
        assert.are.equal("goal", WidgetSettings.editor("yearly_goal"))
        assert.are.equal("action", WidgetSettings.editor("action"))
        assert.are.equal("action", WidgetSettings.editor("plugin"))
        assert.are.equal("shortcuts", WidgetSettings.editor("shortcuts"))
        assert.are.equal("ornament", WidgetSettings.editor("ornament"))
        assert.is_nil(WidgetSettings.editor("clock_date"))
    end)
end)
