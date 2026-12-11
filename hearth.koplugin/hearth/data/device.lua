--[[--
What the device widgets show: time, battery, Wi-Fi and front light, read once per snapshot.

Each value is nil when the device lacks that part (koreader/frontend/device/generic/device.lua:89,
101,109,389; koreader/frontend/device/generic/powerd.lua:126,252,270;
koreader/frontend/ui/network/manager.lua:182).
--]]

local Device = require("device")
local NetworkMgr = require("ui/network/manager")
local datetime = require("datetime")
local Store = require("hearth/core/store")

local DeviceData = {}

--- Reads the device state now.
---@return table now (os.time), time_text, battery (0-100), charging, wifi_on, frontlight, and
--- the light's range: frontlight_min (off) and frontlight_max (koreader/frontend/device/generic/
--- powerd.lua:7-8, kindle/powerd.lua:9)
function DeviceData.snapshot()
    local powerd = Device:getPowerDevice()
    local now = os.time()
    -- KOReader's own format, 24 h or 12 h as the user chose (koreader/frontend/datetime.lua:239).
    local data = { now = now, time_text = datetime.secondsToHour(now, Store.twelveHourClock()) }
    if Device:hasBattery() then
        data.battery = powerd:getCapacity()
        data.charging = powerd:isCharging()
    end
    if Device:hasWifiToggle() then
        data.wifi_on = NetworkMgr:isWifiOn() and true or false
    end
    if Device:hasFrontlight() then
        data.frontlight = powerd:frontlightIntensity()
        data.frontlight_min, data.frontlight_max = powerd.fl_min, powerd.fl_max
    end
    return data
end

return DeviceData
