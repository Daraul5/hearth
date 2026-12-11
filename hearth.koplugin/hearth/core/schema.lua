--[[--
Format of Hearth's settings: defaults, migrations and repair of a damaged file (rule E1).

Pure (rule A3): it gets plain tables and returns plain tables, so spec/schema_spec.lua tests it.
The format itself is described in docs/ARQUITECTURA.md.
--]]

local Grid = require("hearth/core/grid")
local LibraryQuery = require("hearth/core/library_query")
local Wallpapers = require("hearth/core/wallpapers")

local Schema = {}

Schema.VERSION = 1
-- How many view changes between two full e-ink refreshes, as in the demos.
Schema.FULL_REFRESH_EVERY = 6
-- Grid of the default views, and of every new view.
Schema.DEFAULT_COLS, Schema.DEFAULT_ROWS = 4, 6
local DEFAULT_COLS, DEFAULT_ROWS = Schema.DEFAULT_COLS, Schema.DEFAULT_ROWS

-- MIGRATIONS[n] turns a version n - 1 table into a version n one, in place.
-- Version 1 is the first format, so there is nothing to migrate yet.
local MIGRATIONS = {}

local function widget(id, widget_type, x, y, w, h)
    return { id = id, type = widget_type, x = x, y = y, w = w, h = h, config = {} }
end

--- How the library was left: covers or list, filter and order (hearth/core/library_query.lua).
---@return table
function Schema.defaultLibrary()
    return {
        mode = LibraryQuery.MODES[1],
        filter = LibraryQuery.FILTERS[1],
        sort = LibraryQuery.SORTS[1],
    }
end

--- Settings of a fresh install: the three views of the demos.
---@param names table translated view names: reading, progress and calm
---@return table
function Schema.defaults(names)
    return {
        schema_version = Schema.VERSION,
        current_view = 1,
        full_refresh_every = Schema.FULL_REFRESH_EVERY,
        library = Schema.defaultLibrary(),
        views = {
            {
                id = "v1",
                name = names.reading,
                cols = DEFAULT_COLS,
                rows = DEFAULT_ROWS,
                widgets = {
                    widget("w1", "clock_date", 1, 1, 4, 1),
                    widget("w2", "current_book", 1, 2, 4, 3),
                    widget("w3", "streak", 1, 5, 2, 1),
                    widget("w4", "reading_today", 3, 5, 2, 1),
                    widget("w5", "shortcuts", 1, 6, 4, 1),
                },
            },
            {
                id = "v2",
                name = names.progress,
                cols = DEFAULT_COLS,
                rows = DEFAULT_ROWS,
                widgets = {
                    widget("w6", "weekly_chart", 1, 1, 4, 2),
                    widget("w7", "yearly_goal", 1, 3, 2, 2),
                    widget("w8", "streak", 3, 3, 2, 2),
                    widget("w9", "recent_books", 1, 5, 4, 2),
                },
            },
            {
                id = "v3",
                name = names.calm,
                cols = DEFAULT_COLS,
                rows = DEFAULT_ROWS,
                widgets = {
                    widget("w10", "daily_highlight", 1, 1, 4, 3),
                    widget("w11", "ornament", 1, 4, 2, 2),
                    widget("w12", "quick_note", 3, 4, 2, 2),
                    widget("w13", "battery_wifi", 1, 6, 4, 1),
                },
            },
        },
    }
end

--- Whether the table was written by a newer Hearth, which this one must not overwrite.
---@param data table
---@return boolean
function Schema.isNewer(data)
    return type(data.schema_version) == "number" and data.schema_version > Schema.VERSION
end

local function isInteger(value)
    return type(value) == "number" and value == math.floor(value)
end

local function clampInteger(value, low, high, fallback)
    if not isInteger(value) then
        return fallback
    end
    return math.max(low, math.min(high, value))
end

-- Keeps the widgets that are well formed, inside the grid and not on top of another one.
local function repairWidgets(view, problems)
    local kept = {}
    local candidate = { cols = view.cols, rows = view.rows, widgets = kept }
    local widgets = type(view.widgets) == "table" and view.widgets or {}
    for i, item in ipairs(widgets) do
        local well_formed = type(item) == "table"
            and type(item.type) == "string"
            and isInteger(item.x)
            and isInteger(item.y)
            and isInteger(item.w)
            and isInteger(item.h)
        if well_formed and Grid.canPlace(candidate, item) then
            if type(item.id) ~= "string" then
                item.id = view.id .. "_w" .. i
            end
            if type(item.config) ~= "table" then
                item.config = {}
            end
            kept[#kept + 1] = item
        else
            problems[#problems + 1] = "dropped widget " .. i .. " of view " .. view.id
        end
    end
    view.widgets = kept
end

-- Settings from before the library (or damaged ones) get its defaults; no problem to report.
local function repairLibrary(library)
    local defaults = Schema.defaultLibrary()
    if type(library) ~= "table" then
        return defaults
    end
    local choices =
        { mode = LibraryQuery.MODES, filter = LibraryQuery.FILTERS, sort = LibraryQuery.SORTS }
    for key, list in pairs(choices) do
        if not LibraryQuery.isChoice(list, library[key]) then
            library[key] = defaults[key]
        end
    end
    return library
end

local function repairView(view, index, problems)
    if type(view.id) ~= "string" then
        view.id = "v" .. index
    end
    if type(view.name) ~= "string" then
        view.name = ""
    end
    view.cols = clampInteger(view.cols, Grid.MIN_COLS, Grid.MAX_COLS, DEFAULT_COLS)
    view.rows = clampInteger(view.rows, Grid.MIN_ROWS, Grid.MAX_ROWS, DEFAULT_ROWS)
    -- Milestone M8, optional: nil uses the global wallpaper.
    view.wallpaper = Wallpapers.choice(view.wallpaper)
    repairWidgets(view, problems)
end

--- Brings stored settings up to date: defaults when empty, migrations, then repairs.
--- Repairs drop what cannot be shown (a widget outside its grid, for instance) and report it.
---@param data table|nil what the settings file holds
---@param names table translated view names, used when the file is empty
---@param migrations table|nil only for tests; defaults to the real migrations
---@return table data, string[] problems
function Schema.load(data, names, migrations)
    migrations = migrations or MIGRATIONS
    if type(data) ~= "table" or type(data.views) ~= "table" or #data.views == 0 then
        return Schema.defaults(names), {}
    end
    local problems = {}
    if Schema.isNewer(data) then
        return data, { "settings come from a newer Hearth: left as they are" }
    end
    local version = isInteger(data.schema_version) and data.schema_version or Schema.VERSION
    for target = version + 1, Schema.VERSION do
        migrations[target](data)
    end
    data.schema_version = Schema.VERSION

    local views = {}
    for i, view in ipairs(data.views) do
        if type(view) == "table" then
            views[#views + 1] = view
            repairView(view, i, problems)
        else
            problems[#problems + 1] = "dropped view " .. i
        end
    end
    if #views == 0 then
        return Schema.defaults(names), problems
    end
    data.views = views
    data.current_view = clampInteger(data.current_view, 1, #views, 1)
    data.full_refresh_every =
        clampInteger(data.full_refresh_every, 1, 100, Schema.FULL_REFRESH_EVERY)
    data.library = repairLibrary(data.library)
    -- Milestone M8, optional: the global wallpaper (nil for none), and whether Hearth's top
    -- menu replaces KOReader's in the reader (nil means yes).
    data.wallpaper = Wallpapers.resolve(data.wallpaper, nil)
    if type(data.reader_menu) ~= "boolean" then
        data.reader_menu = nil
    end
    -- Milestone M9, optional: whether Hearth opens by itself when KOReader starts and when a
    -- book closes (nil means yes).
    if type(data.start_as_home) ~= "boolean" then
        data.start_as_home = nil
    end
    return data, problems
end

return Schema
