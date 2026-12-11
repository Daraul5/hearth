--[[--
Rows of the top menu (milestone M8), as in the demos: the time with the battery, the button of
KOReader's own menu and the close button, the front light in twelve segments, and the dark mode,
Wi-Fi and rotate buttons. The book card of the reader is hearth/ui/reader_card.lua's.

Each part gets `menu` (hearth/ui/quick_menu.lua), whose methods run the actions, and `state`:
what hearth/data/device.lua reads, plus `night` and, at home, `date`.
--]]

local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local OverlapGroup = require("ui/widget/overlapgroup")
local Widget = require("ui/widget/widget")
local Flow = require("hearth/ui/components/flow")
local Icon = require("hearth/ui/components/icon")
local LightSteps = require("hearth/core/light_steps")
local PillButton = require("hearth/ui/components/pill_button")
local SheetParts = require("hearth/ui/sheet_parts")
local TapArea = require("hearth/ui/components/tap_area")
local Text = require("hearth/ui/components/text")
local Tokens = require("hearth/theme/tokens")
local _ = require("hearth/core/i18n").gettext
local T = require("ffi/util").template

local QuickMenuParts = {}

-- `left` on the left and `right` on the right of a row `width` wide, both centered on it.
local function spread(width, left, right)
    local lh, rh = left:getSize().h, right:getSize().h
    local h = math.max(lh, rh)
    left.overlap_offset = { 0, math.floor((h - lh) / 2) }
    right.overlap_offset = { width - right:getSize().w, math.floor((h - rh) / 2) }
    return OverlapGroup:new {
        dimen = Geom:new { w = width, h = h },
        allow_mirroring = false,
        left,
        right,
    }
end

-- The battery icon and its figure, or nothing on a device without a battery.
local function battery(state)
    if not state.battery then
        return nil
    end
    local text = state.charging and T(_("%1 % · charging"), state.battery)
        or T(_("%1 %"), state.battery)
    return Flow.row(Tokens.px(Tokens.size.battery_gap), {
        Icon.build("battery", Tokens.size.battery_icon),
        Text.line { text = text, style = "caption" },
    })
end

--- The first row: the time (and, at home, the date when it fits whole), then the battery, the
--- button of KOReader's own menu and the close button.
---@param menu table
---@param state table
---@param width integer
---@return table widget
function QuickMenuParts.header(menu, state, width)
    local gap = Tokens.px(Tokens.size.menu_header_gap)
    local right = {}
    right[#right + 1] = battery(state)
    right[#right + 1] = PillButton.build {
        text = _("KOReader menu"),
        icon = "sliders",
        icon_size = Tokens.size.battery_icon,
        text_style = "control",
        on_tap = function()
            menu:koreaderMenu()
        end,
    }
    right[#right + 1] = PillButton.round("close", function()
        menu:onClose()
    end)
    local right_row = Flow.row(gap, right)
    local time = Text.line { text = state.time_text, style = "numeral", tight = true }
    local left = time
    if state.date then
        local date = Text.line { text = state.date, style = "menu_text", color = "muted" }
        local room = width - right_row:getSize().w - time:getSize().w - 2 * gap
        if date:getSize().w <= room then
            left = Text.onBaseline(gap, { time, date })
        end
    end
    return spread(width, left, right_row)
end

-- A segment of the light row: filled up to the light's level. A tap sets the light there.
local function segment(filled, on_tap)
    local size = Tokens.size
    local border = Tokens.px(size.border)
    local w, h = Tokens.px(size.light_segment_w), Tokens.px(size.light_segment_h)
    local box = FrameContainer:new {
        background = filled and Tokens.color.ink or Tokens.color.card,
        color = Tokens.color.ink,
        bordersize = border,
        radius = Tokens.px(size.light_segment_radius),
        padding = 0,
        Widget:new { dimen = Geom:new { w = w - 2 * border, h = h - 2 * border } },
    }
    return TapArea.wrap(box, on_tap)
end

-- One step of the light: − (-1) or + (1), grayed at the end of the range.
local function stepButton(menu, delta, enabled)
    return PillButton.build {
        text = delta < 0 and "−" or "+",
        text_style = "step",
        width = Tokens.px(Tokens.size.button_h),
        enabled = enabled,
        on_tap = function()
            menu:stepLight(delta)
        end,
    }
end

-- Lines up `parts` ({ widget, room, "left"? }) from left to right, `gap` apart, each one
-- centered in its room unless it says "left", all centered in height.
local function lineUp(parts, width, h, gap)
    local row = OverlapGroup:new { dimen = Geom:new { w = width, h = h }, allow_mirroring = false }
    local x = 0
    for _, part in ipairs(parts) do
        local widget, room = part[1], part[2]
        local part_size = widget:getSize()
        local dx = part[3] == "left" and 0 or math.floor((room - part_size.w) / 2)
        widget.overlap_offset = { x + dx, math.floor((h - part_size.h) / 2) }
        row[#row + 1] = widget
        x = x + room + gap
    end
    return row
end

--- The front light: its label, −, twelve segments, its figure and +. Nil on a device without
--- a front light.
---@param menu table
---@param state table
---@param width integer
---@return table|nil widget
function QuickMenuParts.light(menu, state, width)
    if not state.frontlight then
        return nil
    end
    local size = Tokens.size
    local low, high, now = state.frontlight_min, state.frontlight_max, state.frontlight
    local filled = LightSteps.filled(now, low, high)
    local segments = {}
    for i = 1, LightSteps.SEGMENTS do
        segments[i] = segment(i <= filled, function()
            menu:setLight(low + math.floor((high - low) * i / LightSteps.SEGMENTS + 0.5))
        end)
    end
    local label_w, value_w = Tokens.px(size.light_label_w), Tokens.px(size.light_value_w)
    local row_gap = Tokens.px(size.menu_row_gap)
    local minus, plus = stepButton(menu, -1, now > low), stepButton(menu, 1, now < high)
    local bar = Flow.row(Tokens.px(size.light_segment_gap), segments)
    -- The segments sit in the middle of what is left between the label and the figure.
    local used = label_w + value_w + 4 * row_gap
    for _, part in ipairs { minus, bar, plus } do
        used = used + part:getSize().w
    end
    local spare = math.max(0, width - used)
    return lineUp({
        {
            Text.line {
                text = _("Brightness"),
                style = "label",
                color = "muted",
                max_width = label_w,
            },
            label_w,
            "left",
        },
        { minus, minus:getSize().w },
        { bar, bar:getSize().w + spare },
        { Text.line { text = tostring(now), style = "option" }, value_w },
        { plus, plus:getSize().w },
    }, width, minus:getSize().h, row_gap)
end

--- Dark mode and Wi-Fi, filled while they are on, and rotate. Wi-Fi only on a device that can
--- turn it on and off.
---@param menu table
---@param state table
---@param width integer
---@return table widget
function QuickMenuParts.toggles(menu, state, width)
    local specs = {
        {
            text = _("Dark mode"),
            icon = "moon",
            icon_size = Tokens.size.battery_icon,
            text_style = "control",
            filled = state.night,
            on_tap = function()
                menu:toggleNight()
            end,
        },
    }
    if state.wifi_on ~= nil then
        specs[#specs + 1] = {
            text = _("Wi-Fi"),
            icon = "wifi-on",
            icon_size = Tokens.size.battery_icon,
            text_style = "control",
            filled = state.wifi_on,
            on_tap = function()
                menu:toggleWifi()
            end,
        }
    end
    specs[#specs + 1] = {
        text = _("Rotate"),
        icon = "sync",
        icon_size = Tokens.size.battery_icon,
        text_style = "control",
        on_tap = function()
            menu:rotate()
        end,
    }
    return SheetParts.equalRow(width, specs, Tokens.px(Tokens.size.toggle_gap))
end

return QuickMenuParts
