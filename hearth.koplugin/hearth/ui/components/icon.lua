--[[--
Icons of the demos, bundled as SVG in assets/icons/ and drawn black on the card.

KOReader's IconWidget draws a given file as an ImageWidget (iconwidget.lua init). An icon in
another color, as on a filled button, is drawn the way KOReader draws text: its shape is a mask
that paints the color over whatever is under it (koreader/frontend/ui/widget/textwidget.lua:369,
base/ffi/blitbuffer.lua:1405). Inverting the icon's square instead only blends in when the
button is exactly the color behind the icon, which it was not on the Kindle.
--]]

local Blitbuffer = require("ffi/blitbuffer")
local Geom = require("ui/geometry")
local IconWidget = require("ui/widget/iconwidget")
local RenderImage = require("ui/renderimage")
local Widget = require("ui/widget/widget")
local logger = require("logger")
local Compat = require("hearth/core/compat")
local Tokens = require("hearth/theme/tokens")

local Icon = {}

-- Masks already made, by file and size: a few small 8-bit images for the whole session.
local masks = {}

-- The icon's shape as an 8-bit mask, 255 where it is drawn and 0 around it: the SVG composed
-- on white, as IconWidget does (imagewidget.lua:202-232), then inverted. Nil if it cannot be
-- read.
local function mask(file, w, h)
    local key = file .. "|" .. w .. "|" .. h
    if masks[key] then
        return masks[key]
    end
    -- koreader/frontend/ui/renderimage.lua:338; NanoSVG gives straight alpha (:393).
    local bb, straight_alpha = RenderImage:renderSVGImageFile(file, w, h)
    if not bb then
        logger.warn("Hearth: icon could not be drawn:", file)
        return nil
    end
    local shape = Blitbuffer.new(bb:getWidth(), bb:getHeight(), Blitbuffer.TYPE_BB8)
    shape:fill(Tokens.color.icon_ground)
    if straight_alpha then
        shape:alphablitFrom(bb, 0, 0, 0, 0, bb:getWidth(), bb:getHeight())
    else
        shape:pmulalphablitFrom(bb, 0, 0, 0, 0, bb:getWidth(), bb:getHeight())
    end
    bb:free()
    shape:invertRect(0, 0, shape:getWidth(), shape:getHeight())
    masks[key] = shape
    return shape
end

-- An icon painted in one color of the tokens.
local TintedIcon = Widget:extend {
    file = nil,
    color = nil,
}

function TintedIcon:paintTo(bb, x, y)
    self.dimen.x, self.dimen.y = x, y
    local shape = mask(self.file, self.dimen.w, self.dimen.h)
    if shape then
        bb:colorblitFrom(shape, x, y, 0, 0, shape:getWidth(), shape:getHeight(), self.color)
    end
end

--- An icon, square unless `design_h` is given; black, or in `color` (a name of Tokens.color).
---@param name string file name in assets/icons/, without ".svg"
---@param design_size number side (or width) in design pixels
---@param design_h number|nil height in design pixels
---@param color string|nil a name of Tokens.color, such as "card" on a filled button
---@return table widget
function Icon.build(name, design_size, design_h, color)
    local file = Compat.assetPath("icons/" .. name .. ".svg")
    local w, h = Tokens.px(design_size), Tokens.px(design_h or design_size)
    if color then
        return TintedIcon:new {
            file = file,
            color = Tokens.color[color],
            dimen = Geom:new { w = w, h = h },
        }
    end
    return IconWidget:new { file = file, width = w, height = h }
end

return Icon
