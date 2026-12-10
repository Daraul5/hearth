--[[--
Settings for the "gallery" phase of the smoke test: views that show every written widget at
its smallest and largest sizes, and some in between (rule D3). tools/smoke.sh copies this file
over settings/hearth.lua of the throwaway profile. Never shipped.
--]]

local function widget(id, type, x, y, w, h, config)
    return { id = id, type = type, x = x, y = y, w = w, h = h, config = config or {} }
end

local NOTE = { text = "Finish part two before the holidays and copy out the nice sentences." }

-- The Statistics plugin's calendar, as a downloaded plugin's action would be kept.
local CALENDAR = { name = "Calendario", icon = "chart", action = { stats_calendar_view = true } }

local function view(id, name, widgets)
    return { id = id, name = name, cols = 4, rows = 6, widgets = widgets }
end

return {
    schema_version = 1,
    current_view = 1,
    full_refresh_every = 6,
    views = {
        view("g1", "System", {
            widget("a1", "clock_date", 1, 1, 1, 1),
            widget("a2", "battery_wifi", 2, 1, 1, 1),
            widget("a3", "shortcuts", 3, 1, 1, 1),
            widget("a4", "clock_date", 4, 1, 1, 2),
            widget("a5", "clock_date", 1, 2, 2, 1),
            widget("a6", "shortcuts", 3, 2, 1, 2),
            widget("a7", "clock_date", 1, 3, 2, 2),
            widget("a8", "battery_wifi", 4, 3, 1, 1),
            widget("a9", "battery_wifi", 3, 4, 2, 1),
            widget("a10", "clock_date", 1, 5, 4, 2),
        }),
        view("g2", "Books, small", {
            widget("b1", "current_book", 1, 1, 2, 2),
            widget("b2", "collection_shelf", 3, 1, 2, 2),
            widget("b3", "recent_books", 1, 3, 2, 1),
            widget("b4", "recent_books", 3, 3, 2, 2),
            widget("b5", "current_book", 1, 4, 2, 3),
            widget("b6", "shortcuts", 3, 5, 2, 2),
        }),
        view("g3", "Books, large", {
            widget("c1", "current_book", 1, 1, 4, 6),
        }),
        view("g4", "Shelf", {
            widget("d1", "collection_shelf", 1, 1, 4, 4),
            widget("d2", "battery_wifi", 1, 5, 4, 1),
            widget("d3", "shortcuts", 1, 6, 4, 1),
        }),
        view("g5", "Recent", {
            widget("e1", "recent_books", 1, 1, 4, 3),
            widget("e2", "collection_shelf", 1, 4, 4, 2),
            widget("e3", "shortcuts", 1, 6, 4, 1),
        }),
        view("g6", "Stats, small", {
            widget("f1", "reading_today", 1, 1, 1, 1),
            widget("f2", "streak", 2, 1, 1, 1),
            widget("f3", "reading_today", 3, 1, 2, 1),
            widget("f4", "streak", 1, 2, 2, 1),
            widget("f5", "yearly_goal", 3, 2, 2, 1),
            widget("f6", "reading_today", 1, 3, 2, 2),
            widget("f7", "streak", 3, 3, 2, 2),
            widget("f8", "weekly_chart", 1, 5, 2, 2),
            widget("f9", "yearly_goal", 3, 5, 2, 2),
        }),
        view("g7", "Stats, large", {
            widget("h1", "weekly_chart", 1, 1, 4, 3),
            widget("h2", "streak", 1, 4, 4, 2),
            widget("h3", "yearly_goal", 1, 6, 4, 1),
        }),
        view("g8", "Inspiration", {
            widget("i1", "daily_highlight", 1, 1, 4, 4),
            widget("i2", "quick_note", 1, 5, 2, 1),
            widget("i3", "ornament", 3, 5, 1, 1),
            widget("i4", "ornament", 4, 5, 1, 2),
            widget("i5", "ornament", 1, 6, 3, 1),
        }),
        view("g9", "Inspiration, mixed", {
            widget("j1", "daily_highlight", 1, 1, 2, 2),
            widget("j2", "quick_note", 3, 1, 2, 3, NOTE),
            widget("j3", "ornament", 1, 3, 2, 2, { phrase = 2 }),
            widget("j4", "yearly_goal", 3, 4, 2, 1),
            widget("j5", "ornament", 1, 5, 4, 2),
        }),
        view("g10", "Inspiration, large", {
            widget("k1", "daily_highlight", 1, 1, 4, 3),
            widget("k2", "quick_note", 1, 4, 4, 3, NOTE),
        }),
        -- Milestone M7: the action button at its four sizes (one without an action yet), the
        -- ornament's other figures, and shortcuts of the reader's own.
        view("g11", "Refined", {
            widget("m1", "action", 1, 1, 1, 1, CALENDAR),
            widget("m2", "action", 2, 1, 2, 1, CALENDAR),
            widget("m3", "action", 4, 1, 1, 2, { icon = "moon" }),
            widget("m4", "action", 1, 2, 2, 2, CALENDAR),
            widget("m5", "ornament", 3, 2, 1, 1, { figure = "cup" }),
            widget("m6", "ornament", 4, 3, 1, 1, { figure = "candle" }),
            widget("m7", "ornament", 3, 3, 1, 1, { figure = "plant", phrases = {} }),
            widget(
                "m8",
                "ornament",
                1,
                4,
                4,
                1,
                { figure = "books", phrases = { "Un capítulo más" } }
            ),
            widget("m9", "shortcuts", 1, 5, 4, 2, {
                items = {
                    { name = "Lo leído", icon = "heart", action = { history = true } },
                    {
                        name = "Calendario",
                        icon = "chart",
                        action = { stats_calendar_view = true },
                    },
                    { name = "Sin acción", icon = "leaf" },
                },
            }),
        }),
    },
}
