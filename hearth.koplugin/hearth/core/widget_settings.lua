--[[--
The settings a widget type has, kept in its `config` (rule D5): for now a number each, the daily
reading goal and the yearly goal. Pure (rule A3): ranges and defaults only; hearth/ui/prompts.lua
asks for them with KOReader's number picker.
--]]

local WidgetSettings = {}

-- stylua: ignore
local SPECS = {
    --              key     default min max  step hold step
    reading_today = { key = "goal", default = 30, min = 5, max = 600, step = 5, hold_step = 30 },
    yearly_goal   = { key = "goal", default = 30, min = 1, max = 365, step = 1, hold_step = 10 },
}

--- The setting of a widget type, or nil when it has none.
---@param widget_type string
---@return table|nil spec: key, default, min, max, step, hold_step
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
