--[[--
Catalog of widget types: the fixed list of rule D1, with what the grid needs to know.

Pure (rule A3): sizes live here and not in each widget file, so the settings can be checked
without loading any user interface. Display names are in hearth/widgets/names.lua.
`module` stays nil until the widget is written; until then the view draws a placeholder.
--]]

local Registry = {}

-- Sizes in cells: { w, h }. The same as in the approved demos.
local function catalogEntry(widget_type, category, min, max, default)
    return { type = widget_type, category = category, min = min, max = max, default = default }
end

-- stylua: ignore
local CATALOG = {
    --            type                 category        min       max       default
    catalogEntry("current_book",     "books",       { 2, 2 }, { 4, 6 }, { 4, 3 }),
    catalogEntry("recent_books",     "books",       { 2, 1 }, { 4, 3 }, { 4, 2 }),
    catalogEntry("collection_shelf", "books",       { 2, 2 }, { 4, 4 }, { 4, 2 }),
    catalogEntry("reading_today",    "stats",       { 1, 1 }, { 2, 2 }, { 2, 1 }),
    catalogEntry("streak",           "stats",       { 1, 1 }, { 4, 2 }, { 2, 1 }),
    catalogEntry("weekly_chart",     "stats",       { 2, 2 }, { 4, 3 }, { 4, 2 }),
    catalogEntry("yearly_goal",      "stats",       { 2, 1 }, { 4, 2 }, { 2, 2 }),
    catalogEntry("clock_date",       "system",      { 1, 1 }, { 4, 2 }, { 4, 1 }),
    catalogEntry("battery_wifi",     "system",      { 1, 1 }, { 4, 1 }, { 2, 1 }),
    catalogEntry("shortcuts",        "system",      { 1, 1 }, { 4, 2 }, { 4, 1 }),
    catalogEntry("action",           "system",      { 1, 1 }, { 2, 2 }, { 1, 1 }),
    catalogEntry("plugin",           "system",      { 1, 1 }, { 2, 2 }, { 1, 1 }),
    catalogEntry("daily_highlight",  "inspiration", { 2, 2 }, { 4, 4 }, { 4, 3 }),
    catalogEntry("quick_note",       "inspiration", { 2, 1 }, { 4, 3 }, { 2, 2 }),
    catalogEntry("ornament",         "inspiration", { 1, 1 }, { 4, 4 }, { 2, 2 }),
}

-- The file of each widget type. A type left out would be drawn as a placeholder.
local MODULES = {
    clock_date = "hearth/widgets/clock_date",
    battery_wifi = "hearth/widgets/battery_wifi",
    shortcuts = "hearth/widgets/shortcuts",
    action = "hearth/widgets/action",
    plugin = "hearth/widgets/plugin",
    current_book = "hearth/widgets/current_book",
    recent_books = "hearth/widgets/recent_books",
    collection_shelf = "hearth/widgets/collection_shelf",
    reading_today = "hearth/widgets/reading_today",
    streak = "hearth/widgets/streak",
    weekly_chart = "hearth/widgets/weekly_chart",
    yearly_goal = "hearth/widgets/yearly_goal",
    daily_highlight = "hearth/widgets/daily_highlight",
    quick_note = "hearth/widgets/quick_note",
    ornament = "hearth/widgets/ornament",
}

-- Widgets that change on their own and are redrawn every minute while Hearth is on screen.
local EVERY_MINUTE = { clock_date = true, battery_wifi = true }

local BY_TYPE = {}
for _, entry in ipairs(CATALOG) do
    entry.module = MODULES[entry.type]
    entry.every_minute = EVERY_MINUTE[entry.type] or false
    BY_TYPE[entry.type] = entry
end

--- Catalog entry of a widget type.
---@param widget_type string
---@return table|nil entry with type, category, min, max, default, module and every_minute
function Registry.get(widget_type)
    return BY_TYPE[widget_type]
end

--- Every widget type, in catalog order.
---@return string[]
function Registry.types()
    local types = {}
    for i, entry in ipairs(CATALOG) do
        types[i] = entry.type
    end
    return types
end

--- Whether a widget type may have this size.
---@param widget_type string
---@param w integer
---@param h integer
---@return boolean
function Registry.allowsSize(widget_type, w, h)
    local entry = BY_TYPE[widget_type]
    return entry ~= nil
        and w >= entry.min[1]
        and h >= entry.min[2]
        and w <= entry.max[1]
        and h <= entry.max[2]
end

return Registry
