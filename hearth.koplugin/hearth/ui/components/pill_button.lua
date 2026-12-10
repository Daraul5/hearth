--[[--
Pill button of style B, 76 px tall (52 for the small ones): filled with ink and card-colored
text (the main action), or card-colored with an ink border. A button that cannot be used now
is drawn in light grays, and its tap still runs, so that it can say why.

Built from a FrameContainer, because KOReader's Button paints its border in its background
color (koreader/frontend/ui/widget/button.lua:221-224).
--]]

local CenterContainer = require("ui/widget/container/centercontainer")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local OverlapGroup = require("ui/widget/overlapgroup")
local Icon = require("hearth/ui/components/icon")
local TapArea = require("hearth/ui/components/tap_area")
local Text = require("hearth/ui/components/text")
local Tokens = require("hearth/theme/tokens")

local PillButton = {}

-- Horizontal padding of the demos: small buttons, the filled pill of a widget, and the
-- buttons of the edit mode.
local function padding(opts)
    local size = Tokens.size
    return Tokens.px(
        opts.pad
            or opts.small and size.button_small_pad
            or opts.filled and size.button_pad
            or size.control_pad
    )
end

-- Icon and label side by side; the icon after the label with `icon_after`.
local function label(opts, text_color, max_text_w)
    local parts = {}
    if opts.text then
        parts[1] = Text.line {
            text = opts.text,
            style = opts.text_style or "button",
            size = opts.text_size,
            color = text_color,
            max_width = max_text_w,
        }
    end
    if opts.icon then
        -- Icons are black on white; inverted, they read on a filled button
        -- (koreader/frontend/ui/widget/imagewidget.lua:567).
        local icon = Icon.build(opts.icon, opts.icon_size or Tokens.size.button_icon)
        icon.invert = opts.filled and opts.enabled ~= false
        table.insert(parts, opts.icon_after and #parts + 1 or 1, icon)
    end
    local group = HorizontalGroup:new { align = "center" }
    for i, part in ipairs(parts) do
        if i > 1 then
            group[#group + 1] = HorizontalSpan:new { width = Tokens.px(Tokens.size.button_gap) }
        end
        group[#group + 1] = part
    end
    return group
end

-- Label on the left and a muted note on the right, spread over `inner_w` × `inner_h`.
local function spread(opts, text_color, inner_w, inner_h)
    local aside = Text.line { text = opts.aside, style = "caption", color = "muted" }
    local aside_w = aside:getSize().w
    local main = label(opts, text_color, inner_w - aside_w - Tokens.px(Tokens.size.button_gap))
    main.overlap_offset = { 0, math.floor((inner_h - main:getSize().h) / 2) }
    aside.overlap_offset = { inner_w - aside_w, math.floor((inner_h - aside:getSize().h) / 2) }
    return OverlapGroup:new {
        dimen = Geom:new { w = inner_w, h = inner_h },
        allow_mirroring = false,
        main,
        aside,
    }
end

--- A pill button.
---@param opts table text, icon (file in assets/icons/, without ".svg"), icon_after, on_tap,
--- icon_size (design px), filled, enabled (default true), small (52 px tall), height (design
--- px), width (screen px: fixed width, label centered), aside (muted text on the right; needs
--- width), text_style, text_size (design px), pad (design px), max_width (screen px)
---@return table widget
function PillButton.build(opts)
    local enabled = opts.enabled ~= false
    local height =
        Tokens.px(opts.height or opts.small and Tokens.size.button_small_h or Tokens.size.button_h)
    local border = Tokens.px(Tokens.size.border)
    local pad = opts.width and not opts.aside and 0 or padding(opts)
    local text_color = not enabled and "off_ink" or opts.filled and "card" or "ink"
    local inner_h = height - 2 * border
    local inner
    if opts.aside then
        inner = spread(opts, text_color, opts.width - 2 * (pad + border), inner_h)
    else
        local max_w = opts.width or opts.max_width
        local content = label(opts, text_color, max_w and (max_w - 2 * (pad + border)) or nil)
        inner = CenterContainer:new {
            dimen = Geom:new {
                w = opts.width and (opts.width - 2 * border) or content:getSize().w,
                h = inner_h,
            },
            content,
        }
    end
    local frame = FrameContainer:new {
        background = not (enabled and opts.filled) and Tokens.color.card
            or opts.icon and Tokens.color.behind_icon
            or Tokens.color.ink,
        color = enabled and Tokens.color.ink or Tokens.color.off_line,
        bordersize = border,
        radius = math.floor(height / 2),
        padding = 0,
        padding_left = pad,
        padding_right = pad,
        inner,
    }
    return TapArea.wrap(frame, opts.on_tap)
end

--- A square-ish − or + button (60 × 76 in the demos).
---@param text string "−" or "+"
---@param enabled boolean
---@param on_tap function
---@return table widget
function PillButton.step(text, enabled, on_tap)
    return PillButton.build {
        text = text,
        text_style = "step",
        width = Tokens.px(Tokens.size.square_button),
        enabled = enabled,
        on_tap = on_tap,
    }
end

--- A round button with only an icon, 76 px across.
---@param icon string file in assets/icons/, without ".svg"
---@param on_tap function
---@return table widget
function PillButton.round(icon, on_tap)
    return PillButton.build {
        icon = icon,
        icon_size = Tokens.size.icon,
        width = Tokens.px(Tokens.size.button_h),
        on_tap = on_tap,
    }
end

return PillButton
