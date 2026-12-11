--[[--
The front light row of the top menu (milestone M8): twelve segments over the light's whole range,
as in the demos, where the Kindle's 0 to 24 goes up and down by two. Pure (rule A3), tested in
spec/light_steps_spec.lua; the light itself is KOReader's (hearth/ui/quick_menu.lua).
--]]

local LightSteps = {}

LightSteps.SEGMENTS = 12

local function round(x)
    return math.floor(x + 0.5)
end

--- How many segments a light at `intensity` fills, between `low` and `high`.
---@param intensity number
---@param low number the light's lowest value (off)
---@param high number its highest value
---@return integer 0 to SEGMENTS
function LightSteps.filled(intensity, low, high)
    if high <= low then
        return 0
    end
    local share = (intensity - low) / (high - low)
    return math.max(0, math.min(LightSteps.SEGMENTS, round(share * LightSteps.SEGMENTS)))
end

--- The light one segment up (`delta` 1) or down (-1) from `intensity`: always a different
--- value while there is room, even on a range finer or coarser than the segments.
---@param intensity number
---@param low number
---@param high number
---@param delta integer 1 or -1
---@return integer
function LightSteps.step(intensity, low, high, delta)
    if high <= low then
        return low
    end
    local target = LightSteps.filled(intensity, low, high) + delta
    target = math.max(0, math.min(LightSteps.SEGMENTS, target))
    local value = low + round(target * (high - low) / LightSteps.SEGMENTS)
    if value == intensity then
        value = intensity + delta
    end
    return math.max(low, math.min(high, value))
end

return LightSteps
