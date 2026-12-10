--[[--
The settings a widget type has, kept in its `config` (rule D5): a number for the daily reading
goal and the yearly goal, asked for with Hearth's goal sheet (hearth/ui/goal_sheet.lua), and the
sheet that edits the others (milestone M7). Pure (rule A3): ranges, defaults and quick choices.
--]]

local WidgetSettings = {}

-- Quick choices of the goal sheet, as in the demo.
-- stylua: ignore
local SPECS = {
    reading_today = { key = "goal", default = 30, min = 5, max = 600, step = 5,
                      presets = { 15, 30, 45, 60, 90 } },
    yearly_goal   = { key = "goal", default = 30, min = 1, max = 365, step = 1,
                      presets = { 12, 24, 30, 52 } },
}

-- The sheet the edit mode's "Settings" opens for each widget type (hearth/ui/widget_editors.lua).
local EDITORS = {
    reading_today = "goal",
    yearly_goal = "goal",
    action = "action",
    plugin = "action",
    shortcuts = "shortcuts",
    ornament = "ornament",
}

--- The sheet that edits a widget type: "goal", "action", "shortcuts", "ornament" or nil.
---@param widget_type string
---@return string|nil
function WidgetSettings.editor(widget_type)
    return EDITORS[widget_type]
end

--- The setting of a widget type, or nil when it has none.
---@param widget_type string
---@return table|nil spec: key, default, min, max, step, presets
function WidgetSettings.get(widget_type)
    return SPECS[widget_type]
end

--- The value of a widget's setting: the saved one if valid, else the default.
---@param widget_type string
---@param config table|nil
---@return number|nil
function WidgetSettings.value(widget_type, config)
    local spec = SPECS[widget_type]
    if not spec then
        return nil
    end
    local value = type(config) == "table" and config[spec.key]
    if type(value) ~= "number" or value ~= math.floor(value) then
        return spec.default
    end
    return math.max(spec.min, math.min(spec.max, value))
end

--- Saves a value in a widget's config, kept within its range.
---@param widget_type string
---@param config table
---@param value number
---@return boolean changed
function WidgetSettings.set(widget_type, config, value)
    local spec = SPECS[widget_type]
    if not spec or type(value) ~= "number" then
        return false
    end
    value = math.max(spec.min, math.min(spec.max, math.floor(value)))
    if config[spec.key] == value then
        return false
    end
    config[spec.key] = value
    return true
end

return WidgetSettings
