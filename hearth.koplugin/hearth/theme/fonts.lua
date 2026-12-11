--[[--
Text styles of style B (rule C3). Widgets ask for a style, never for a font file.

Titles, labels and numbers use Caveat, bundled in assets/fonts/ (SIL Open Font License). Only
its regular weight is bundled, so the bold styles are emboldened by KOReader (TextWidget `bold`,
koreader/frontend/ui/widget/textwidget.lua:30). If Caveat cannot be found, Noto Serif, which
ships with KOReader, takes its place.
--]]

local Font = require("ui/font")
local Compat = require("hearth/core/compat")
local Tokens = require("hearth/theme/tokens")

local Fonts = {}

local CAVEAT_FILE = "Caveat-Regular.ttf"
local CAVEAT_FALLBACK = "NotoSerif-Bold.ttf"

-- Sizes are design pixels (see hearth/theme/tokens.lua), from the demos.
local STYLES = {
    title = { caveat = true, size = 80, bold = true }, -- view title
    sheet_title = { caveat = true, size = 64, bold = true }, -- title of a bottom sheet
    label = { caveat = true, size = 38, bold = true }, -- small heading inside a widget
    numeral = { caveat = true, size = 60, bold = true }, -- big numbers: the clock, minutes read
    hand = { caveat = true, size = 40 }, -- handwritten notes and phrases
    subtitle = { file = "NotoSerif-Italic.ttf", size = 38 },
    author = { file = "NotoSerif-Italic.ttf", size = 30 },
    quote = { file = "NotoSerif-Italic.ttf", size = 34 }, -- the highlight of the day
    book_title = { file = "NotoSerif-Bold.ttf", size = 30 }, -- title on a typographic cover
    body = { file = "NotoSerif-Regular.ttf", size = 30 },
    strong = { file = "NotoSerif-Bold.ttf", size = 28 }, -- figures such as "84 %"
    caption = { file = "NotoSans-Regular.ttf", size = 24 },
    button = { file = "NotoSans-Bold.ttf", size = 26 },
    edit_title = { file = "NotoSans-Bold.ttf", size = 30 }, -- first line of the edit bar
    step = { file = "NotoSans-Bold.ttf", size = 34 }, -- − and + of the edit mode
    goal_step = { file = "NotoSans-Regular.ttf", size = 64 }, -- − and + of the goal sheet
    control = { file = "NotoSans-Bold.ttf", size = 24 }, -- edit mode buttons, values, badge
    hint = { file = "NotoSans-Regular.ttf", size = 26 }, -- longer help line of the edit bar
    field = { file = "NotoSans-Regular.ttf", size = 30 }, -- text of an input field
    status = { file = "NotoSans-Regular.ttf", size = 22 }, -- status line of a book
    status_strong = { file = "NotoSans-Bold.ttf", size = 22 }, -- its percentage
    option = { file = "NotoSans-Bold.ttf", size = 28 }, -- a choice of the sort sheet
    -- The top menu (milestone M8):
    menu_book_title = { caveat = true, size = 56, bold = true }, -- the book open in the reader
    menu_author = { file = "NotoSerif-Italic.ttf", size = 28 }, -- its author
    menu_text = { file = "NotoSerif-Regular.ttf", size = 26 }, -- the date, the chapter
    menu_small = { file = "NotoSerif-Regular.ttf", size = 24 }, -- pages left, today's reading
}

local caveat_name = nil

-- Font name for Font:getFace(): Caveat's is resolved once, the others are file names.
local function fontName(spec)
    if not spec.caveat then
        return spec.file
    end
    if caveat_name == nil then
        caveat_name = Compat.assetFontName(CAVEAT_FILE) or false
    end
    return caveat_name or CAVEAT_FALLBACK
end

local function styleSpec(style)
    return assert(STYLES[style], "Hearth: unknown text style")
end

--- KOReader font face of a text style.
---@param style string one of the keys of STYLES
---@param design_size number|nil overrides the style's size, in design pixels
---@return table face
function Fonts.face(style, design_size)
    local spec = styleSpec(style)
    local size = Tokens.fontSize(design_size or spec.size)
    return Font:getFace(fontName(spec), size) or Font:getFace(CAVEAT_FALLBACK, size)
end

--- Whether text in this style must be emboldened (pass it as TextWidget's `bold`).
---@param style string
---@return boolean
function Fonts.bold(style)
    return styleSpec(style).bold == true
end

--- Font file and size of a style, for widgets such as Button that take both.
---@param style string
---@return string file, number size
function Fonts.spec(style)
    local spec = styleSpec(style)
    return fontName(spec), Tokens.fontSize(spec.size)
end

return Fonts
