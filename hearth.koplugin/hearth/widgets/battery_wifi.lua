--[[--
Battery and Wi-Fi, plus the front light when there is room: up to three items spread across
the card, as in the demos. Items the device lacks are left out.
--]]

local CenterContainer = require("ui/widget/container/centercontainer")
local Geom = require("ui/geometry")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local OverlapGroup = require("ui/widget/overlapgroup")
local Icon = require("hearth/ui/components/icon")
local Text = require("hearth/ui/components/text")
local Tokens = require("hearth/theme/tokens")
local _ = require("hearth/core/i18n").gettext
local T = require("ffi/util").template

local BatteryWifi = {}

local function item(icon, icon_size, text, style)
    return HorizontalGroup:new {
        align = "center",
        Icon.build(icon, icon_size),
        HorizontalSpan:new { width = Tokens.px(Tokens.size.small_gap) },
        Text.line { text = text, style = style, size = 28 },
    }
end

local function items(device, count)
    local list = {}
    if device.battery then
        local text = T(_("%1 %"), device.battery)
        if device.charging then
            text = T(_("%1 % · charging"), device.battery)
        end
        list[#list + 1] = item("battery", 52, text, "strong")
    end
    if device.wifi_on ~= nil and count >= 2 then
        local text
        if count >= 3 then
            text = device.wifi_on and _("Wi-Fi on") or _("Wi-Fi off")
        else
            text = device.wifi_on and _("Wi-Fi") or _("No Wi-Fi")
        end
        list[#list + 1] = item(device.wifi_on and "wifi-on" or "wifi-off", 48, text, "body")
    end
    if device.frontlight and count >= 3 then
        list[#list + 1] = item("light", 48, T(_("Light %1"), device.frontlight), "body")
    end
    return list
end

-- Spreads the items over the width with equal space around each one (CSS space-around).
local function row(list, w, h)
    local spec = { dimen = Geom:new { w = w, h = h }, allow_mirroring = false }
    local used = 0
    for _, widget in ipairs(list) do
        used = used + widget:getSize().w
    end
    local space = math.max(0, (w - used) / #list)
    local x = space / 2
    for _, widget in ipairs(list) do
        local size = widget:getSize()
        widget.overlap_offset = { math.floor(x), math.floor((h - size.h) / 2) }
        spec[#spec + 1] = widget
        x = x + size.w + space
    end
    return OverlapGroup:new(spec)
end

function BatteryWifi.build(ctx, w, h, config)
    local iw = Tokens.toDesign(w)
    local count = iw >= 640 and 3 or iw >= 330 and 2 or 1
    local list = items(ctx:device(), count)
    if #list == 0 then
        local text = Text.line {
            text = _("No battery or Wi-Fi to show"),
            style = "caption",
            color = "muted",
            max_width = w,
        }
        return CenterContainer:new { dimen = Geom:new { w = w, h = h }, text }
    end
    return row(list, w, h)
end

return BatteryWifi
