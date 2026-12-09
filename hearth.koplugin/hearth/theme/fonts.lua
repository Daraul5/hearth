--[[--
Text styles of style B (rule C3). Widgets ask for a style, never for a font file.

For now every style uses fonts that ship with KOReader. Caveat, the handwritten title font
of the demos, will be bundled in assets/fonts/ in milestone M3.
--]]

local Font = require("ui/font")
local Tokens = require("hearth/theme/tokens")

local Fonts = {}

-- Font files are looked up in KOReader's font folders (koreader/frontend/ui/font.lua:306-322).
-- Sizes are design pixels (see hearth/theme/tokens.lua).
local STYLES = {
    title = { file = "NotoSerif-Bold.ttf", size = 80 },
    subtitle = { file = "NotoSerif-Italic.ttf", size = 38 },
    body = { file = "NotoSerif-Regular.ttf", size = 30 },
    caption = { file = "NotoSans-Regular.ttf", size = 24 },
    button = { file = "NotoSans-Bold.ttf", size = 26 },
}

--- Returns the KOReader font face for a text style.
---@param style string one of the keys of STYLES
---@return table face
function Fonts.face(style)
    local spec = assert(STYLES[style], "Hearth: unknown text style")
    return Font:getFace(spec.file, Tokens.fontSize(spec.size))
end

--- Returns the font file and size of a style, for widgets such as Button that take both.
---@param style string
---@return string file, number size
function Fonts.spec(style)
    local spec = assert(STYLES[style], "Hearth: unknown text style")
    return spec.file, Tokens.fontSize(spec.size)
end

return Fonts
