--[[--
The parts of a book's sheet (milestone M7, as in its demo), each built for its place on the
screen (hearth/ui/book_screen.lua): the header, the card with the cover, progress and status,
"Your reading", the synopsis, the review, and the footer with the file and the buttons.
--]]

local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local LineWidget = require("ui/widget/linewidget")
local OverlapGroup = require("ui/widget/overlapgroup")
local util = require("util")
local BookFacts = require("hearth/core/book_facts")
local ClockDate = require("hearth/widgets/clock_date")
local Cover = require("hearth/ui/components/cover")
local Flow = require("hearth/ui/components/flow")
local Icon = require("hearth/ui/components/icon")
local LibraryQuery = require("hearth/core/library_query")
local PillButton = require("hearth/ui/components/pill_button")
local ProgressBar = require("hearth/ui/components/progress_bar")
local ReadingDays = require("hearth/core/reading_days")
local SheetParts = require("hearth/ui/sheet_parts")
local TapArea = require("hearth/ui/components/tap_area")
local Text = require("hearth/ui/components/text")
local Tokens = require("hearth/theme/tokens")
local _ = require("hearth/core/i18n").gettext
local N_ = require("hearth/core/i18n").ngettext
local T = require("ffi/util").template

local BookCards = {}

-- A card of the sheet, `w` × `h`, with its own padding; `content` laid out from the top left of
-- the inner area by the caller (offsets on its children).
local function card(w, h, pads, children)
    local border = Tokens.px(Tokens.size.border)
    local inner = OverlapGroup:new {
        dimen = Geom:new {
            w = w - 2 * border - pads.left - pads.right,
            h = h - 2 * border - pads.top - pads.bottom,
        },
        allow_mirroring = false,
    }
    for i, child in ipairs(children) do
        inner[i] = child
    end
    return FrameContainer:new {
        background = Tokens.color.card,
        color = Tokens.color.line,
        bordersize = border,
        radius = Tokens.px(Tokens.size.radius),
        padding = 0,
        padding_top = pads.top,
        padding_bottom = pads.bottom,
        padding_left = pads.left,
        padding_right = pads.right,
        inner,
    }
end

local function pads(top, right, bottom, left)
    return {
        top = Tokens.px(top),
        right = Tokens.px(right),
        bottom = Tokens.px(bottom),
        left = Tokens.px(left),
    }
end

local function place(widget, x, y)
    widget.overlap_offset = { x, y }
    return widget
end

--- The header: back on the left with the title, the favorite star on the right (filled for a
--- favorite).
---@param width integer
---@param favorite boolean
---@param actions table back, toggleFavorite
---@return table widget
function BookCards.header(width, favorite, actions)
    local height = Tokens.px(Tokens.size.header_h)
    local back = PillButton.round("arrow-left", actions.back)
    local star = PillButton.build {
        icon = favorite and "star" or "star-outline",
        icon_size = 34,
        width = Tokens.px(Tokens.size.button_h),
        on_tap = actions.toggleFavorite,
    }
    local gap = Tokens.px(Tokens.size.gap)
    local title = Text.line {
        text = _("Book sheet"),
        style = "title",
        max_width = width - back:getSize().w - star:getSize().w - 2 * gap,
    }
    return OverlapGroup:new {
        dimen = Geom:new { w = width, h = height },
        allow_mirroring = false,
        place(back, 0, height - back:getSize().h),
        place(title, back:getSize().w + gap, height - title:getSize().h),
        place(star, width - star:getSize().w, height - star:getSize().h),
    }
end

-- The line under the progress: where the reader is, or what the status means.
local function detail(book)
    local page = book.pages and math.max(1, math.floor((book.percent or 0) * book.pages + 0.5))
    if book.status == "reading" then
        return page and T(_("page %1 of %2"), page, book.pages) or _("Started")
    elseif book.status == "abandoned" then
        return page and T(_("page %1 of %2 · on hold"), page, book.pages) or _("On hold")
    elseif book.status == "new" then
        return book.pages and T(_("Not started yet · %1 pages"), book.pages)
            or _("Not started yet")
    end
    return _("You finished it")
end

local function statusRow(width, book, set_status)
    local specs = {}
    for i, entry in ipairs {
        { "reading", _("Reading") },
        { "abandoned", _("On hold") },
        { "complete", _("Finished") },
    } do
        specs[i] = {
            text = entry[2],
            filled = book.status == entry[1],
            height = Tokens.size.book_status_h,
            pad = 10,
            on_tap = function()
                set_status(entry[1])
            end,
        }
    end
    return SheetParts.equalRow(width, specs, Tokens.px(10))
end

--- The first card: cover, title, author, series, progress and status.
---@param w integer
---@param book table from hearth/data/library.lua, with `cover_bb` when it has a cover
---@param details table from hearth/data/book_details.lua
---@param set_status function(status)
---@return table widget
function BookCards.main(w, book, details, set_status)
    local size = Tokens.size
    local p = pads(size.book_main_pad, size.book_main_pad, size.book_main_pad, size.book_main_pad)
    local inner_h = Tokens.px(size.book_main_h) - 2 * Tokens.px(size.border) - p.top - p.bottom
    local cover_w, cover_h = Tokens.px(size.book_cover_w), Tokens.px(size.book_cover_h)
    local x = cover_w + Tokens.px(size.book_cover_gap)
    local col_w = w - 2 * Tokens.px(size.border) - p.left - p.right - x
    local items = {
        Text.box {
            text = book.title,
            style = "sheet_title",
            size = 58,
            width = col_w,
            max_height = Tokens.px(124),
        },
        Text.line {
            text = book.authors and book.authors:gsub("\n", ", ") or "",
            style = "author",
            size = 28,
            color = "muted",
            max_width = col_w,
        },
    }
    if details.series then
        items[#items + 1] = Text.line {
            text = T(_("Series: %1"), details.series),
            style = "status",
            color = "muted",
            max_width = col_w,
        }
    end
    if LibraryQuery.started(book) then
        local percent = Text.line {
            text = T(_("%1 %"), math.floor((book.percent or 0) * 100 + 0.5)),
            style = "strong",
            size = 26,
        }
        local bar_w = col_w - percent:getSize().w - Tokens.px(14)
        items[#items + 1] =
            Flow.row(Tokens.px(14), { ProgressBar.build(bar_w, book.percent), percent })
    end
    items[#items + 1] = Text.line {
        text = detail(book),
        style = "body",
        size = 26,
        color = "muted",
        max_width = col_w,
    }
    local status = statusRow(col_w, book, set_status)
    return card(w, Tokens.px(size.book_main_h), p, {
        place(Cover.build(book, cover_w, cover_h), 0, math.floor((inner_h - cover_h) / 2)),
        place(Flow.column(Tokens.px(size.book_block_gap), items), x, 0),
        place(status, x, inner_h - status:getSize().h),
    })
end

--- "6 h 40 min", "2 h" or "45 min".
---@param seconds number
---@return string
function BookCards.duration(seconds)
    local hours, rest = ReadingDays.hoursMinutes(math.floor(seconds / 60))
    if hours == 0 then
        return T(_("%1 min"), rest)
    end
    return rest == 0 and T(_("%1 h"), hours) or T(_("%1 h %2 min"), hours, rest)
end

--- When the book was last read, in words.
---@param last_open integer|nil
---@param now integer
---@return string
function BookCards.lastRead(last_open, now)
    local kind, n = BookFacts.lastRead(last_open, now)
    if kind == "today" then
        return _("Today")
    elseif kind == "yesterday" then
        return _("Yesterday")
    elseif kind == "days" then
        return T(N_("%1 day ago", "%1 days ago", n), n)
    elseif kind == "weeks" then
        return T(N_("%1 week ago", "%1 weeks ago", n), n)
    elseif kind == "month" then
        return T(_("In %1"), ClockDate.monthName(n))
    elseif kind == "year" then
        return T(_("In %1"), n)
    end
    return "—"
end

--- "Your reading": time, days and last time, from the Statistics plugin.
---@param w integer
---@param book table
---@param stats table|nil seconds, days, last_open
---@return table widget
function BookCards.reading(w, book, stats)
    local size = Tokens.size
    local h = Tokens.px(size.book_stats_h)
    local p = pads(0, size.book_stats_pad, 0, size.book_stats_pad)
    local inner_w = w - 2 * Tokens.px(size.border) - p.left - p.right
    local inner_h = h - 2 * Tokens.px(size.border)
    if not stats then
        local heading = Text.line { text = _("Your reading"), style = "label", size = 44 }
        local gap = Tokens.px(24)
        local text = Text.box {
            text = book.status == "new"
                    and _(
                        "You have not started it yet. Here you will see how much time you give it."
                    )
                or _("The Statistics plugin has no reading time of this book yet."),
            style = "hint",
            size = 24,
            color = "muted",
            width = inner_w - heading:getSize().w - gap - Tokens.px(16),
        }
        return card(w, h, p, {
            place(heading, Tokens.px(8), math.floor((inner_h - heading:getSize().h) / 2)),
            place(
                text,
                Tokens.px(8) + heading:getSize().w + gap,
                math.floor((inner_h - text:getSize().h) / 2)
            ),
        })
    end
    local columns = {
        { BookCards.duration(stats.seconds), _("read in all") },
        { tostring(stats.days), N_("day of reading", "days of reading", stats.days) },
        { BookCards.lastRead(stats.last_open, os.time()), _("last time") },
    }
    local col_w = math.floor(inner_w / #columns)
    local children = {}
    for i, column in ipairs(columns) do
        local block = Flow.column(Tokens.px(8), {
            Text.line { text = column[1], style = "numeral", size = 56, max_width = col_w },
            Text.line { text = column[2], style = "status", color = "muted", max_width = col_w },
        }, "center")
        local bw, bh = block:getSize().w, block:getSize().h
        children[#children + 1] = place(
            block,
            (i - 1) * col_w + math.floor((col_w - bw) / 2),
            math.floor((inner_h - bh) / 2)
        )
        if i > 1 then
            children[#children + 1] = place(
                LineWidget:new {
                    background = Tokens.color.divider,
                    dimen = Geom:new { w = Tokens.px(size.list_line), h = inner_h },
                },
                (i - 1) * col_w,
                0
            )
        end
    end
    return card(w, h, p, children)
end

-- A heading of a card with something on its right, on a row `height` tall.
local function headingRow(width, height, text, right)
    local heading = Text.line { text = text, style = "label", size = 46 }
    local children = { place(heading, 0, math.floor((height - heading:getSize().h) / 2)) }
    if right then
        children[2] =
            place(right, width - right:getSize().w, math.floor((height - right:getSize().h) / 2))
    end
    local row = OverlapGroup:new {
        dimen = Geom:new { w = width, h = height },
        allow_mirroring = false,
    }
    for i, child in ipairs(children) do
        row[i] = child
    end
    return row
end

--- The synopsis, cut to the lines that fit; "Read all" when it does not fit.
---@param w integer
---@param h integer
---@param synopsis string|nil
---@param read_all function
---@return table widget
function BookCards.synopsis(w, h, synopsis, read_all)
    local size = Tokens.size
    local p = pads(
        size.book_synopsis_pad_top,
        size.book_synopsis_pad_h,
        size.book_synopsis_pad_bottom,
        size.book_synopsis_pad_h
    )
    local border = Tokens.px(size.border)
    local inner_w = w - 2 * border - p.left - p.right
    local inner_h = h - 2 * border - p.top - p.bottom
    local head_h = Tokens.px(52)
    local text_y = head_h + Tokens.px(size.book_block_gap)
    local room = math.max(1, inner_h - text_y)
    local none =
        _("This book has no synopsis in its data. If you add one with Calibre, it will show here.")
    local text, more
    if synopsis then
        text = Text.box {
            text = synopsis,
            style = "body",
            size = 25,
            line_height = 0.45,
            width = inner_w,
        }
        if text:getSize().h > room then
            text:free()
            more = true
            text = Text.box {
                text = synopsis,
                style = "body",
                size = 25,
                line_height = 0.45,
                width = inner_w,
                max_height = room,
            }
        end
    else
        text = Text.box {
            text = none,
            style = "quote",
            size = 25,
            line_height = 0.45,
            color = "muted",
            width = inner_w,
            max_height = room,
        }
    end
    local button = more
        and PillButton.build { text = _("Read all"), small = true, on_tap = read_all }
    return card(w, h, p, {
        place(headingRow(inner_w, head_h, _("Synopsis"), button), 0, 0),
        place(text, 0, text_y),
    })
end

-- The five stars, each a tap target 60 px across.
local function stars(rating, tap_star)
    local size = Tokens.size
    local side = Tokens.px(size.star_button)
    local items = {}
    for star = 1, 5 do
        local icon = Icon.build(star <= rating and "star" or "star-outline", size.star_icon)
        items[star] = TapArea.wrap(
            OverlapGroup:new {
                dimen = Geom:new { w = side, h = side },
                allow_mirroring = false,
                place(
                    icon,
                    math.floor((side - icon:getSize().w) / 2),
                    math.floor((side - icon:getSize().h) / 2)
                ),
            },
            function()
                tap_star(star)
            end
        )
    end
    return Flow.row(Tokens.px(size.star_gap), items)
end

--- The review: its stars and its words, which a tap lets the reader write.
---@param w integer
---@param details table rating, note, can_review
---@param actions table tapStar(star), write()
---@return table widget
function BookCards.review(w, details, actions)
    local size = Tokens.size
    local h = Tokens.px(size.book_review_h)
    local p = pads(
        size.book_review_pad_top,
        size.book_synopsis_pad_h,
        size.book_review_pad_bottom,
        size.book_synopsis_pad_h
    )
    local border = Tokens.px(size.border)
    local inner_w = w - 2 * border - p.left - p.right
    local inner_h = h - 2 * border - p.top - p.bottom
    local head_h = Tokens.px(size.star_button)
    local text_y = head_h + Tokens.px(size.book_block_gap)
    local words
    if not details.can_review then
        words = _("To review it, start it or mark it with a status.")
    end
    local note = Text.box {
        text = words or details.note or _("Tap to write a few words about the book…"),
        style = "quote",
        size = 25,
        line_height = 0.45,
        color = details.note and not words and "ink" or "muted",
        width = inner_w,
        max_height = math.max(1, inner_h - text_y),
    }
    return card(w, h, p, {
        place(
            headingRow(inner_w, head_h, _("Your review"), stars(details.rating, actions.tapStar)),
            0,
            0
        ),
        place(TapArea.wrap(note, actions.write), 0, text_y),
    })
end

local function languageNames()
    return {
        ca = _("Catalan"),
        de = _("German"),
        en = _("English"),
        es = _("Spanish"),
        fr = _("French"),
        it = _("Italian"),
        ja = _("Japanese"),
        nl = _("Dutch"),
        pt = _("Portuguese"),
        ru = _("Russian"),
        zh = _("Chinese"),
    }
end

--- "EPUB · 1.2 MB · Spanish", from what is known.
---@param details table format, size, language
---@return string
function BookCards.fileLine(details)
    local parts = {}
    if details.format then
        parts[#parts + 1] = details.format
    end
    if details.size then
        -- KOReader's own wording of sizes (koreader/frontend/util.lua:1074).
        parts[#parts + 1] = util.getFriendlySize(details.size)
    end
    local language, known = BookFacts.language(details.language)
    if language then
        parts[#parts + 1] = known and languageNames()[language] or language
    end
    return table.concat(parts, " · ")
end

--- The footer: the file on the left, "All details" and the open button on the right.
---@param width integer
---@param book table
---@param details table
---@param actions table details(), open()
---@return table widget
function BookCards.footer(width, book, details, actions)
    local open_text = LibraryQuery.started(book) and _("Continue reading")
        or book.status == "new" and _("Start reading")
        or _("Open")
    local buttons = Flow.row(Tokens.px(Tokens.size.edit_row_gap), {
        PillButton.build { text = _("All details"), pad = 24, on_tap = actions.details },
        PillButton.build { text = open_text, filled = true, pad = 28, on_tap = actions.open },
    })
    local bw, bh = buttons:getSize().w, buttons:getSize().h
    local file = Text.line {
        text = BookCards.fileLine(details),
        style = "status",
        color = "muted",
        max_width = math.max(1, width - bw - Tokens.px(16)),
    }
    return OverlapGroup:new {
        dimen = Geom:new { w = width, h = bh },
        allow_mirroring = false,
        place(file, 0, math.floor((bh - file:getSize().h) / 2)),
        place(buttons, width - bw, 0),
    }
end

return BookCards
