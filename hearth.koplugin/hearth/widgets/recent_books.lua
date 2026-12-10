--[[--
Recent books: a row of covers, each one opening its book. When the card is too short for
covers, one line of titles that opens KOReader's history (the demos' rules).
--]]

local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local Cover = require("hearth/ui/components/cover")
local TapArea = require("hearth/ui/components/tap_area")
local Text = require("hearth/ui/components/text")
local Tokens = require("hearth/theme/tokens")
local _ = require("hearth/core/i18n").gettext

local RecentBooks = {}

local COVER_GAP = 24 -- design px between covers
local MIN_COVER_H = 150 -- design px: below this, a line of titles instead of covers

local function coverRow(ctx, books, w, avail)
    local gap = Tokens.px(COVER_GAP)
    local cover_h = avail
    local cover_w = cover_h / 1.5
    local count = math.min(4, math.floor((w + gap) / (cover_w + gap)))
    if count < 2 then
        count = 2
        cover_w = (w - gap) / 2
        cover_h = cover_w * 1.5
    end
    local row = HorizontalGroup:new { align = "bottom" }
    for i = 1, math.min(count, #books) do
        local book = books[i]
        if i > 1 then
            row[#row + 1] = HorizontalSpan:new { width = gap }
        end
        row[#row + 1] = TapArea.wrap(
            Cover.build(book, math.floor(cover_w), math.floor(cover_h)),
            function()
                ctx.actions.openBook(book.file)
            end
        )
    end
    return row
end

local function titleLine(ctx, books, w)
    local titles = {}
    for i, book in ipairs(books) do
        titles[i] = book.title
    end
    local line =
        Text.line { text = table.concat(titles, " · "), style = "body", size = 26, max_width = w }
    return TapArea.wrap(line, function()
        ctx.actions.runAction("history")
    end)
end

function RecentBooks.build(ctx, w, h, config)
    local books = ctx:recentBooks()
    local label = Text.line { text = _("Recent books"), style = "label", color = "muted" }
    local gap = Tokens.px(Tokens.size.small_gap)
    local group = VerticalGroup:new { align = "left", label, VerticalSpan:new { width = gap } }
    local avail = h - label:getSize().h - gap
    if #books == 0 then
        group[#group + 1] = Text.line {
            text = _("No other books read yet."),
            style = "body",
            color = "muted",
            max_width = w,
        }
    elseif Tokens.toDesign(avail) >= MIN_COVER_H then
        group[#group + 1] = coverRow(ctx, books, w, avail)
    else
        group[#group + 1] = titleLine(ctx, books, w)
    end
    return group
end

return RecentBooks
