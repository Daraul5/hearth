--[[--
Text in a Hearth style: one line (cut with "…" when too long) or a wrapped box.

Colors are token names (`ink`, `muted`…), never colors (rule C1).
--]]

local Geom = require("ui/geometry")
local Math = require("optmath")
local OverlapGroup = require("ui/widget/overlapgroup")
local TextBoxWidget = require("ui/widget/textboxwidget")
local TextWidget = require("ui/widget/textwidget")
local Fonts = require("hearth/theme/fonts")
local Tokens = require("hearth/theme/tokens")

local Text = {}

--- One line of text.
---@param opts table text, style, color (token name, default "ink"), max_width, size (design px),
--- tight (a box one em tall, as CSS line-height 1 in the demos: for big numbers, whose font
--- leaves much room above and below)
---@return table widget
function Text.line(opts)
    local face = Fonts.face(opts.style, opts.size)
    local line = TextWidget:new {
        text = opts.text,
        face = face,
        bold = Fonts.bold(opts.style),
        fgcolor = Tokens.color[opts.color or "ink"],
        max_width = opts.max_width,
        -- TextWidget pads above and below by default; text blocks set their own spacing.
        padding = 0,
    }
    if opts.tight then
        -- The font's height is centered on the em box, as CSS does with the half-leading
        -- (koreader/frontend/ui/widget/textwidget.lua:40-44,113-114,298,362).
        local height, ascender = face.ftsize:getHeightAndAscender()
        line.forced_height = math.ceil(face.size)
        line.forced_baseline = Math.round(ascender - (height - face.size) / 2)
    end
    return line
end

--- Where the baseline of a line of text is, from its top.
---@param line table a Text.line, or a row from Text.onBaseline
---@return integer
function Text.baseline(line)
    if line.hearth_baseline then
        return line.hearth_baseline
    end
    return line.forced_baseline or line:getBaseline()
end

--- Lines of text side by side, sharing their baseline (CSS align-items: baseline). With
--- `width`, the first line is at the left edge and the last one at the right edge.
---@param gap integer screen px between lines, when there is no `width`
---@param lines table[] Text.line widgets, or rows from this function
---@param width integer|nil
---@return table widget
function Text.onBaseline(gap, lines, width)
    local above, below, x = 0, 0, 0
    for i, line in ipairs(lines) do
        local base, size = Text.baseline(line), line:getSize()
        above = math.max(above, base)
        below = math.max(below, size.h - base)
        if width and i == #lines and i > 1 then
            x = width - size.w
        end
        line.overlap_offset = { x, 0 }
        x = x + size.w + gap
    end
    -- An OverlapGroup takes its size when made
    -- (koreader/frontend/ui/widget/overlapgroup.lua:42-55).
    local row = OverlapGroup:new {
        dimen = Geom:new { w = width or math.max(0, x - gap), h = above + below },
        allow_mirroring = false,
    }
    for _, line in ipairs(lines) do
        line.overlap_offset[2] = above - Text.baseline(line)
        row[#row + 1] = line
    end
    row.hearth_baseline = above
    return row
end

--- Wrapped text, `width` wide. With `max_height`, lines that do not fit end in "…"
--- (koreader/frontend/ui/widget/textboxwidget.lua:53-54).
---@param opts table text, style, color, width, alignment, max_height, size, bgcolor (token name),
--- line_height (the space between lines, in em: 0.35 for a CSS line-height of 1.35)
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
        line_height = opts.line_height,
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
