--[[--
Reading now: the cover, then the title, author, progress and a "Continue reading" button, as
much as fits (the demos' rules, in design pixels). Tapping anywhere opens the book where it
was left.
--]]

local Geom = require("ui/geometry")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local OverlapGroup = require("ui/widget/overlapgroup")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local Cover = require("hearth/ui/components/cover")
local PillButton = require("hearth/ui/components/pill_button")
local ProgressBar = require("hearth/ui/components/progress_bar")
local TapArea = require("hearth/ui/components/tap_area")
local Text = require("hearth/ui/components/text")
local Tokens = require("hearth/theme/tokens")
local _ = require("hearth/core/i18n").gettext
local T = require("ffi/util").template

local CurrentBook = {}

local COVER_GAP = 28 -- design px between the cover and the text

-- "7 %" on the left and "page 74 of 1004" on the right of the same line.
local function progressLine(book, w, with_pages)
    local percent = math.floor((book.percent or 0) * 100 + 0.5)
    local left = Text.line { text = T(_("%1 %"), percent), style = "strong" }
    local spec = { dimen = Geom:new { w = w, h = left:getSize().h }, allow_mirroring = false, left }
    if with_pages and book.pages and book.pages > 0 then
        local page = math.max(1, math.floor((book.percent or 0) * book.pages + 0.5))
        local right = Text.line {
            text = T(_("page %1 of %2"), page, book.pages),
            style = "body",
            size = 28,
            color = "muted",
            max_width = w - left:getSize().w - Tokens.px(Tokens.size.small_gap),
        }
        right.overlap_offset = { w - right:getSize().w, 0 }
        spec[#spec + 1] = right
    end
    return OverlapGroup:new(spec)
end

-- The text column: label and title on top, progress and button at the bottom.
local function infoColumn(ctx, book, w, h, ih)
    local iw = Tokens.toDesign(w)
    local gap = Tokens.px(Tokens.size.small_gap)
    local show_title, show_author = iw >= 300, iw >= 300 and ih >= 260
    local bottom = VerticalGroup:new { align = "left" }
    bottom[#bottom + 1] = progressLine(book, w, show_title)
    bottom[#bottom + 1] = VerticalSpan:new { width = gap }
    bottom[#bottom + 1] = ProgressBar.build(w, book.percent)
    if show_title and ih >= 420 then
        bottom[#bottom + 1] = VerticalSpan:new { width = gap * 2 }
        bottom[#bottom + 1] = PillButton.build {
            text = _("Continue reading"),
            filled = true,
            max_width = w,
            on_tap = function()
                ctx.actions.openBook(book.file)
            end,
        }
    end
    -- Groups cache their layout once measured (koreader/frontend/ui/widget/verticalgroup.lua:15),
    -- so sizes are taken from the pieces, and a group is measured only once it is complete.
    local label = Text.line { text = _("Reading now"), style = "label", color = "muted" }
    local top = VerticalGroup:new { align = "left", label }
    local author = show_author
        and book.authors
        and Text.line {
            text = book.authors:gsub("\n", ", "),
            style = "author",
            color = "muted",
            max_width = w,
        }
    if show_title then
        local room = h - label:getSize().h - bottom:getSize().h - gap * 3
        room = room - (author and author:getSize().h + gap or 0)
        top[#top + 1] = VerticalSpan:new { width = gap }
        top[#top + 1] = Text.box {
            text = book.title,
            style = "title",
            size = math.min(60, math.max(30, math.floor(iw / 11))),
            width = w,
            max_height = math.max(1, room),
        }
    end
    if author then
        top[#top + 1] = VerticalSpan:new { width = gap }
        top[#top + 1] = author
    end
    local spacer = math.max(0, h - top:getSize().h - bottom:getSize().h)
    return VerticalGroup:new { align = "left", top, VerticalSpan:new { width = spacer }, bottom }
end

local function emptyState(w)
    return VerticalGroup:new {
        align = "center",
        Text.line { text = _("Reading now"), style = "label", color = "muted" },
        VerticalSpan:new { width = Tokens.px(Tokens.size.small_gap) },
        Text.box {
            text = _("Nothing read yet. Open a book from the library and it will show up here."),
            style = "body",
            alignment = "center",
            width = w,
        },
    }
end

function CurrentBook.build(ctx, w, h, config)
    local book = ctx:currentBook()
    if not book then
        return emptyState(w)
    end
    local iw, ih = Tokens.toDesign(w), Tokens.toDesign(h)
    local cover_w = math.floor(math.min(h / 1.5, w * (iw >= 600 and 0.4 or 0.5)))
    local gap = Tokens.px(COVER_GAP)
    local info_w = w - cover_w - gap
    local row = HorizontalGroup:new {
        align = "center",
        Cover.build(book, cover_w, math.min(h, math.floor(cover_w * 1.5))),
        HorizontalSpan:new { width = gap },
        infoColumn(ctx, book, info_w, h, ih),
    }
    return TapArea.wrap(row, function()
        ctx.actions.openBook(book.file)
    end)
end

return CurrentBook
