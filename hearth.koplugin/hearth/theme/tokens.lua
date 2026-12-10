--[[--
Design tokens of style B (Rincón): the only source of colors, sizes and radii (rule C1).

Sizes are written in pixels of the approved demos, drawn for a Kindle Basic 2024 in portrait
(1072 px wide). `Tokens.px()` turns them into real pixels for the current screen.
--]]

local Blitbuffer = require("ffi/blitbuffer")
local Device = require("device")

local Screen = Device.screen

-- Width of the screen the demos were drawn for.
local DESIGN_WIDTH = 1072
-- Screen:scaleBySize() treats 600 px as its reference width (base/ffi/framebuffer.lua:414).
local SCALE_REFERENCE = 600

local Tokens = {}

-- Colors by role, never by name (rule C6): KOReader's night mode inverts all of them.
-- Only the 16 e-ink grays (base/ffi/blitbuffer.lua:2709).
Tokens.color = {
    bg = Blitbuffer.COLOR_GRAY_E,
    card = Blitbuffer.COLOR_WHITE,
    ink = Blitbuffer.COLOR_GRAY_1,
    muted = Blitbuffer.COLOR_GRAY_5,
    line = Blitbuffer.COLOR_GRAY_2,
    cell = Blitbuffer.COLOR_GRAY,
    bar_past = Blitbuffer.COLOR_GRAY_9,
    cover = Blitbuffer.COLOR_GRAY_2, -- typographic cover, when a book has no cached cover
    cover_ink = Blitbuffer.COLOR_WHITE, -- text and inner frame on a typographic cover
}

-- Sizes in design pixels (demos at 1072 px wide). Use them through Tokens.px().
Tokens.size = {
    margin = 48, -- screen side margin
    top = 176, -- top band with the view title
    bottom = 112, -- bottom band with the page dots
    gap = 24, -- space between grid cells
    border = 3, -- card and button border
    radius = 28, -- card corners
    pad = 26, -- card inner padding
    button_h = 76, -- minimum touch target (about 6.5 mm at 300 ppi)
    button_pad = 32, -- horizontal padding inside a pill button
    space = 24, -- default vertical space between blocks
    header_top = 16, -- top of the header row (view title, "1 / 3", round button)
    header_h = 152, -- header row height; its items sit on its bottom edge
    header_gap = 16, -- space between the items of the header's right group
    icon = 30, -- icon inside a round button
    dot = 22, -- page dot diameter
    dot_slot = 56, -- touch slot around each page dot
    dot_gap = 4, -- space between dot slots
    cover_radius = 12, -- book cover corners
    cover_frame = 2, -- inner frame line of a typographic cover
    cover_inset = 14, -- distance from a typographic cover's edge to its inner frame
    bar_h = 20, -- progress bar height
    small_gap = 12, -- space between lines inside a widget
}

-- Book spines of the shelf widget, repeated in this order: width (design px), height (share of
-- the shelf) and fill, as in the demos.
Tokens.spines = {
    { w = 44, h = 0.92, color = Blitbuffer.COLOR_GRAY_2 },
    { w = 36, h = 0.78, color = Blitbuffer.COLOR_GRAY_6 },
    { w = 54, h = 1, color = Blitbuffer.COLOR_GRAY_D },
    { w = 40, h = 0.86, color = Blitbuffer.COLOR_GRAY_4 },
    { w = 30, h = 0.7, color = Blitbuffer.COLOR_GRAY_9 },
    { w = 48, h = 0.95, color = Blitbuffer.COLOR_GRAY_1 },
    { w = 38, h = 0.82, color = Blitbuffer.COLOR_GRAY_B },
    { w = 44, h = 0.9, color = Blitbuffer.COLOR_GRAY_5 },
    { w = 34, h = 0.75, color = Blitbuffer.COLOR_GRAY_7 },
}

--- Converts design pixels into screen pixels.
---@param design_px number
---@return integer
function Tokens.px(design_px)
    return Screen:scaleBySize(design_px * SCALE_REFERENCE / DESIGN_WIDTH)
end

--- Converts screen pixels back into design pixels, to compare a widget's room with the
--- breakpoints of the demos.
---@param screen_px number
---@return number
function Tokens.toDesign(screen_px)
    -- Through Tokens.px() itself, so a user's DPI override is taken into account too.
    return screen_px * DESIGN_WIDTH / Tokens.px(DESIGN_WIDTH)
end

--- Converts a design font size into the size Font:getFace() expects, which scales it again
--- itself (koreader/frontend/ui/font.lua:276).
---@param design_px number
---@return number
function Tokens.fontSize(design_px)
    return design_px * SCALE_REFERENCE / DESIGN_WIDTH
end

return Tokens
