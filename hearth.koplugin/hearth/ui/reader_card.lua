--[[--
The card of the open book in the reader's top menu (milestone M8), as in its demo: the cover,
the title, the author and the chapter; the progress bar with its figure and "Exit book"; the
page with what is left of the chapter, and today's reading.
--]]

local FrameContainer = require("ui/widget/container/framecontainer")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local Cover = require("hearth/ui/components/cover")
local Flow = require("hearth/ui/components/flow")
local PillButton = require("hearth/ui/components/pill_button")
local ProgressBar = require("hearth/ui/components/progress_bar")
local Text = require("hearth/ui/components/text")
local Tokens = require("hearth/theme/tokens")
local N_ = require("hearth/core/i18n").ngettext
local _ = require("hearth/core/i18n").gettext
local T = require("ffi/util").template

local ReaderCard = {}

-- "page 74 of 1004 · 6 pages left in the chapter (≈ 9 min)", or in the book in its last chapter.
local function pagesLine(book)
    local n = book.left
    local text
    if book.left_in_chapter and book.left_time then
        text = N_(
            "page %1 of %2 · %3 page left in the chapter (≈ %4)",
            "page %1 of %2 · %3 pages left in the chapter (≈ %4)",
            n
        )
    elseif book.left_in_chapter then
        text = N_(
            "page %1 of %2 · %3 page left in the chapter",
            "page %1 of %2 · %3 pages left in the chapter",
            n
        )
    elseif book.left_time then
        text = N_(
            "page %1 of %2 · %3 page left in the book (≈ %4)",
            "page %1 of %2 · %3 pages left in the book (≈ %4)",
            n
        )
    else
        text = N_(
            "page %1 of %2 · %3 page left in the book",
            "page %1 of %2 · %3 pages left in the book",
            n
        )
    end
    return T(text, book.page, book.pages, n, book.left_time)
end

-- "Today: 42 min · 12-day streak", or nothing without the Statistics plugin's numbers.
local function todayLine(book)
    if not book.today_minutes then
        return nil
    end
    if (book.streak or 0) < 1 then
        return T(_("Today: %1 min"), book.today_minutes)
    end
    return T(
        N_("Today: %1 min · %2-day streak", "Today: %1 min · %2-day streak", book.streak),
        book.today_minutes,
        book.streak
    )
end

-- The bar, its figure and "Exit book", on one row `width` wide.
local function progressRow(menu, book, width)
    local gap = Tokens.px(Tokens.size.menu_bar_gap)
    local figure = Text.line {
        text = T(_("%1 %"), math.floor(book.percent * 100 + 0.5)),
        style = "strong",
    }
    local exit = PillButton.build {
        text = _("Exit book"),
        icon = "exit",
        icon_size = Tokens.size.battery_icon,
        text_style = "control",
        filled = true,
        height = Tokens.size.exit_h,
        pad = Tokens.size.exit_pad,
        on_tap = function()
            menu:exitBook()
        end,
    }
    local bar_w = width - figure:getSize().w - exit:getSize().w - 2 * gap
    return Flow.row(gap, { ProgressBar.build(math.max(gap, bar_w), book.percent), figure, exit })
end

--- The card, `width` wide.
---@param menu table hearth/ui/quick_menu.lua
---@param book table hearth/data/reading_now.lua, with its cover_bb
---@param width integer
---@return table widget
function ReaderCard.build(menu, book, width)
    local size = Tokens.size
    local border = Tokens.px(size.border)
    local pad = Tokens.px(size.menu_card_pad)
    local cover_w, cover_h = Tokens.px(size.sheet_cover_w), Tokens.px(size.sheet_cover_h)
    local gap = Tokens.px(size.menu_cover_gap)
    local text_w = width - 2 * (border + pad) - cover_w - gap
    local lines = {
        Text.line { text = book.title, style = "menu_book_title", max_width = text_w },
    }
    if book.authors and book.authors ~= "" then
        lines[#lines + 1] = Text.line {
            text = book.authors,
            style = "menu_author",
            color = "muted",
            max_width = text_w,
        }
    end
    if book.chapter then
        lines[#lines + 1] = Text.box {
            text = book.chapter,
            style = "menu_text",
            width = text_w,
            max_height = Tokens.px(size.chapter_max_h),
        }
    end
    lines[#lines + 1] = progressRow(menu, book, text_w)
    lines[#lines + 1] =
        Text.box { text = pagesLine(book), style = "menu_small", color = "muted", width = text_w }
    local today = todayLine(book)
    if today then
        lines[#lines + 1] =
            Text.box { text = today, style = "menu_small", color = "muted", width = text_w }
    end
    return FrameContainer:new {
        background = Tokens.color.card,
        color = Tokens.color.line,
        bordersize = border,
        radius = Tokens.px(size.radius),
        padding = pad,
        HorizontalGroup:new {
            align = "center",
            Cover.build(book, cover_w, cover_h),
            HorizontalSpan:new { width = gap },
            Flow.column(Tokens.px(size.menu_line_gap), lines),
        },
    }
end

return ReaderCard
