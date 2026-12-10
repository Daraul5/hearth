--[[--
Text in a Hearth style: one line (cut with "…" when too long) or a wrapped box.

Colors are token names (`ink`, `muted`…), never colors (rule C1).
--]]

local TextBoxWidget = require("ui/widget/textboxwidget")
local TextWidget = require("ui/widget/textwidget")
local Fonts = require("hearth/theme/fonts")
local Tokens = require("hearth/theme/tokens")

local Text = {}

--- One line of text.
---@param opts table text, style, color (token name, default "ink"), max_width, size (design px)
---@return table widget
function Text.line(opts)
    return TextWidget:new {
        text = opts.text,
        face = Fonts.face(opts.style, opts.size),
        bold = Fonts.bold(opts.style),
        fgcolor = Tokens.color[opts.color or "ink"],
        max_width = opts.max_width,
        -- TextWidget pads above and below by default; text blocks set their own spacing.
        padding = 0,
    }
end

--- Wrapped text, `width` wide. With `max_height`, lines that do not fit end in "…"
--- (koreader/frontend/ui/widget/textboxwidget.lua:53-54).
---@param opts table text, style, color, width, alignment, max_height, size, bgcolor (token name)
---@return table widget
function Text.box(opts)
    local spec = {
        text = opts.text,
        face = Fonts.face(opts.style, opts.size),
        bold = Fonts.bold(opts.style),
        fgcolor = Tokens.color[opts.color or "ink"],
        bgcolor = Tokens.color[opts.bgcolor or "card"],
        alignment = opts.alignment or "left",
        width = opts.width,
    }
    local box = TextBoxWidget:new(spec)
    if not opts.max_height or box:getSize().h <= opts.max_height then
        return box
    end
    box:free()
    spec.height = opts.max_height
    spec.height_adjust = true
    spec.height_overflow_show_ellipsis = true
    return TextBoxWidget:new(spec)
end

return Text
