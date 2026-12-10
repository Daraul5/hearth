--[[--
Settings for the "gallery" phase of the smoke test: views that show every written widget at
its smallest and largest sizes, and some in between (rule D3). tools/smoke.sh copies this file
over settings/hearth.lua of the throwaway profile. Never shipped.
--]]

local function widget(id, type, x, y, w, h)
    return { id = id, type = type, x = x, y = y, w = w, h = h, config = {} }
end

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
    },
}
