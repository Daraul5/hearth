--[[--
Book cover, `w` × `h` at most: the cached cover when there is one, or a typographic cover
(dark card, inner frame, author, title and a fleuron), as in the demos. A small typographic
cover, like those of the library list, keeps only the fleuron: its title is beside it.

The cached cover's blitbuffer belongs to the context (hearth/data/context.lua), so the
ImageWidget must not free it (koreader/frontend/ui/widget/imagewidget.lua:62,130).
--]]

local CenterContainer = require("ui/widget/container/centercontainer")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local ImageWidget = require("ui/widget/imagewidget")
local OverlapGroup = require("ui/widget/overlapgroup")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local Widget = require("ui/widget/widget")
local Text = require("hearth/ui/components/text")
local Tokens = require("hearth/theme/tokens")

local Cover = {}

local function cachedCover(bb, w, h)
    local border = Tokens.px(Tokens.size.border)
    local scale = math.min((w - 2 * border) / bb:getWidth(), (h - 2 * border) / bb:getHeight())
    return FrameContainer:new {
        bordersize = border,
        color = Tokens.color.line,
        padding = 0,
        ImageWidget:new { image = bb, image_disposable = false, scale_factor = scale },
    }
end

local function typographicText(book, inner_w, inner_h)
    -- Font sizes follow the cover width, as in the demos.
    local cover_w = Tokens.toDesign(inner_w)
    local small = math.max(16, math.floor(cover_w / 13))
    local spacing = Tokens.px(Tokens.size.small_gap)
    local author = book.authors
        and Text.line {
            text = book.authors:gsub("\n.*", ""),
            style = "caption",
            size = small,
            color = "cover_ink",
            max_width = inner_w,
        }
    local fleuron = Text.line { text = "❦", style = "caption", size = small, color = "cover_ink" }
    local used = fleuron:getSize().h + spacing * 2 + (author and author:getSize().h or 0)
    local group = VerticalGroup:new { align = "center" }
    if author then
        group[#group + 1] = author
        group[#group + 1] = VerticalSpan:new { width = spacing }
    end
    group[#group + 1] = Text.box {
        text = book.title,
        style = "book_title",
        size = math.max(18, math.floor(cover_w / 7.5)),
        color = "cover_ink",
        bgcolor = "cover",
        alignment = "center",
        width = inner_w,
        max_height = math.max(1, inner_h - used),
    }
    group[#group + 1] = VerticalSpan:new { width = spacing }
    group[#group + 1] = fleuron
    return group
end

local function typographicCover(book, w, h)
    local border = Tokens.px(Tokens.size.border)
    local inset = Tokens.px(Tokens.size.cover_inset) - border
    local frame_line = Tokens.px(Tokens.size.cover_frame)
    local inner_w, inner_h = w - 2 * border, h - 2 * border
    local pad = math.floor(inner_w * 0.12)
    local frame = FrameContainer:new {
        bordersize = frame_line,
        color = Tokens.color.cover_ink,
        padding = 0,
        Widget:new {
            dimen = Geom:new {
                w = inner_w - 2 * inset - 2 * frame_line,
                h = inner_h - 2 * inset - 2 * frame_line,
            },
        },
    }
    frame.overlap_offset = { inset, inset }
    local text_w, text_h = inner_w - 2 * pad, inner_h - 2 * pad
    local text = Tokens.toDesign(w) < Tokens.size.cover_plain_w
            and Text.line {
                text = "❦",
                style = "caption",
                size = Tokens.size.cover_plain_fleuron,
                color = "cover_ink",
            }
        or typographicText(book, text_w, text_h)
    return FrameContainer:new {
        background = Tokens.color.cover,
        color = Tokens.color.line,
        bordersize = border,
        radius = Tokens.px(Tokens.size.cover_radius),
        padding = 0,
        OverlapGroup:new {
            dimen = Geom:new { w = inner_w, h = inner_h },
            allow_mirroring = false,
            frame,
            CenterContainer:new {
                dimen = Geom:new { w = inner_w, h = inner_h },
                text,
            },
        },
    }
end

--- A book cover that fits in `w` × `h`, centered there.
---@param book table from hearth/data/books.lua
---@param w integer
---@param h integer
---@return table widget exactly w × h
function Cover.build(book, w, h)
    local cover = book.cover_bb and cachedCover(book.cover_bb, w, h) or typographicCover(book, w, h)
    return CenterContainer:new { dimen = Geom:new { w = w, h = h }, cover }
end

return Cover
