--[[--
The books of one page of the library, as in its demo: covers in a 4 × 3 grid, each with its
status line under it and a star badge on favorites; or a list of 6 rows on one card, with a
small cover, the title, the author and the status. When no book is left to show, a card says
why and offers a way out.

A tap on a book opens it (`actions.open`). `build` also returns where each book sits, so that
the library screen can find the book under a long press.
--]]

local CenterContainer = require("ui/widget/container/centercontainer")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local LeftContainer = require("ui/widget/container/leftcontainer")
local LineWidget = require("ui/widget/linewidget")
local OverlapGroup = require("ui/widget/overlapgroup")
local VerticalGroup = require("ui/widget/verticalgroup")
local Cover = require("hearth/ui/components/cover")
local Flow = require("hearth/ui/components/flow")
local Icon = require("hearth/ui/components/icon")
local LibraryQuery = require("hearth/core/library_query")
local PillButton = require("hearth/ui/components/pill_button")
local ProgressBar = require("hearth/ui/components/progress_bar")
local TapArea = require("hearth/ui/components/tap_area")
local Text = require("hearth/ui/components/text")
local Tokens = require("hearth/theme/tokens")
local _ = require("hearth/core/i18n").gettext
local T = require("ffi/util").template

local LibraryShelf = {}

-- Books per page, as in the demo: 4 × 3 covers, or 6 rows.
local COLS, ROWS, LIST_ROWS = 4, 3, 6

---@param mode string "grid" or "list"
---@return integer
function LibraryShelf.perPage(mode)
    return mode == "list" and LIST_ROWS or COLS * ROWS
end

--- Size of a cover in the grid of a shelf `w` × `h`, also to ask CoverBrowser for covers of
--- that size.
---@return integer cover_w, integer cover_h
function LibraryShelf.coverSize(w, h)
    local gap = Tokens.px(Tokens.size.gap)
    local row_h = math.floor((h - (ROWS - 1) * gap) / ROWS)
    local cell_w = math.floor((w - (COLS - 1) * gap) / COLS)
    local cover_h = row_h - Tokens.px(Tokens.size.strip_h) - Tokens.px(Tokens.size.strip_gap)
    local cover_w = math.min(cell_w, math.floor(cover_h / 1.5))
    return cover_w, math.floor(cover_w * 1.5)
end

local function percentOf(book)
    return math.floor((book.percent or 0) * 100 + 0.5)
end

local function icon(name)
    return Icon.build(name, Tokens.size.status_icon)
end

local function hspan(design_px)
    return HorizontalSpan:new { width = Tokens.px(design_px) }
end

-- Status line under a cover, `w` wide: the progress bar and the percentage, "To read", or
-- "Finished".
local function strip(book, w)
    local h = Tokens.px(Tokens.size.strip_h)
    local group = HorizontalGroup:new { align = "center" }
    if LibraryQuery.started(book) then
        local percent = Text.line { text = T(_("%1 %"), percentOf(book)), style = "status_strong" }
        local room = w - percent:getSize().w - Tokens.px(10)
        if book.status == "abandoned" then
            group[#group + 1] = icon("pause")
            group[#group + 1] = hspan(10)
            room = room - Tokens.px(Tokens.size.status_icon + 10)
        end
        group[#group + 1] = ProgressBar.build(math.max(Tokens.px(20), room), book.percent)
        group[#group + 1] = hspan(10)
        group[#group + 1] = percent
    elseif book.status == "new" then
        group[1] =
            Text.line { text = _("To read"), style = "status", color = "muted", max_width = w }
    else
        group[1] = icon("check")
        group[2] = hspan(10)
        group[3] = Text.line { text = _("Finished"), style = "status", max_width = w }
    end
    return LeftContainer:new { dimen = Geom:new { w = w, h = h }, group }
end

local function favoriteBadge()
    local side = Tokens.px(Tokens.size.fav_badge)
    local border = Tokens.px(Tokens.size.border)
    return FrameContainer:new {
        background = Tokens.color.card,
        color = Tokens.color.ink,
        bordersize = border,
        radius = math.floor(side / 2),
        padding = 0,
        CenterContainer:new {
            dimen = Geom:new { w = side - 2 * border, h = side - 2 * border },
            Icon.build("star", Tokens.size.fav_icon),
        },
    }
end

local function gridCell(book, cell_w, row_h, cover_w, cover_h, actions)
    local cover_x = math.floor((cell_w - cover_w) / 2)
    local cover = TapArea.wrap(Cover.build(book, cover_w, cover_h), function()
        actions.open(book)
    end)
    cover.overlap_offset = { cover_x, 0 }
    local line = strip(book, cover_w)
    line.overlap_offset = { cover_x, cover_h + Tokens.px(Tokens.size.strip_gap) }
    local cell = OverlapGroup:new {
        dimen = Geom:new { w = cell_w, h = row_h },
        allow_mirroring = false,
        cover,
        line,
    }
    if book.favorite then
        local badge = favoriteBadge()
        local lift = Tokens.px(Tokens.size.fav_lift)
        badge.overlap_offset =
            { cover_x + cover_w - Tokens.px(Tokens.size.fav_badge) + lift, -lift }
        cell[#cell + 1] = badge
    end
    return cell
end

local function grid(books, w, h, actions)
    local gap = Tokens.px(Tokens.size.gap)
    local row_h = math.floor((h - (ROWS - 1) * gap) / ROWS)
    local cell_w = math.floor((w - (COLS - 1) * gap) / COLS)
    local cover_w, cover_h = LibraryShelf.coverSize(w, h)
    local group = OverlapGroup:new { dimen = Geom:new { w = w, h = h }, allow_mirroring = false }
    local hits = {}
    for i, book in ipairs(books) do
        local col, row = (i - 1) % COLS, math.floor((i - 1) / COLS)
        local x, y = col * (cell_w + gap), row * (row_h + gap)
        local cell = gridCell(book, cell_w, row_h, cover_w, cover_h, actions)
        cell.overlap_offset = { x, y }
        group[#group + 1] = cell
        hits[i] = { x = x, y = y, w = cell_w, h = row_h, book = book }
    end
    return group, hits
end

-- What a list row says under the author.
local function listStatus(book)
    local percent = percentOf(book)
    if book.status == "reading" then
        if book.pages then
            local page = math.max(1, math.floor((book.percent or 0) * book.pages + 0.5))
            return T(_("%1 % · page %2 of %3"), percent, page, book.pages)
        end
        return T(_("%1 %"), percent)
    elseif book.status == "abandoned" then
        return T(_("On hold · %1 %"), percent)
    end
    return book.status == "new" and _("To read") or _("Finished")
end

local function listText(book, text_w)
    local title = Text.line {
        text = book.title,
        style = "book_title",
        max_width = text_w - (book.favorite and Tokens.px(38) or 0),
    }
    local title_row = book.favorite
            and Flow.row(Tokens.px(10), { title, Icon.build("star", Tokens.size.fav_icon + 2) })
        or title
    -- Groups keep the size they measure first, so the room left is added up by hand.
    local status = HorizontalGroup:new { align = "center" }
    local used = 0
    if LibraryQuery.started(book) then
        status[#status + 1] = ProgressBar.build(Tokens.px(Tokens.size.list_bar_w), book.percent)
        status[#status + 1] = hspan(14)
        used = Tokens.px(Tokens.size.list_bar_w) + Tokens.px(14)
    elseif book.status == "complete" then
        status[#status + 1] = icon("check")
        status[#status + 1] = hspan(10)
        used = Tokens.px(Tokens.size.status_icon) + Tokens.px(10)
    end
    status[#status + 1] = Text.line {
        text = listStatus(book),
        style = "status",
        color = book.status == "new" and "muted" or "ink",
        max_width = text_w - used,
    }
    return Flow.column(Tokens.px(Tokens.size.list_text_gap), {
        title_row,
        Text.line {
            text = book.authors and book.authors:gsub("\n", ", ") or "",
            style = "author",
            size = 26,
            color = "muted",
            max_width = text_w,
        },
        status,
    })
end

local function listRow(book, w, row_h, last, actions)
    local pad = Tokens.px(Tokens.size.pad)
    local cover_w, cover_h =
        Tokens.px(Tokens.size.list_cover_w), Tokens.px(Tokens.size.list_cover_h)
    local text_x = pad + cover_w + Tokens.px(Tokens.size.list_gap)
    local cover = Cover.build(book, cover_w, cover_h)
    cover.overlap_offset = { pad, math.floor((row_h - cover_h) / 2) }
    local text = listText(book, w - text_x - pad)
    text.overlap_offset = { text_x, math.floor((row_h - text:getSize().h) / 2) }
    local row = OverlapGroup:new {
        dimen = Geom:new { w = w, h = row_h },
        allow_mirroring = false,
        cover,
        text,
    }
    if not last then
        local line_h = Tokens.px(Tokens.size.list_line)
        local line = LineWidget:new {
            dimen = Geom:new { w = w, h = line_h },
            background = Tokens.color.divider,
        }
        line.overlap_offset = { 0, row_h - line_h }
        row[#row + 1] = line
    end
    return TapArea.wrap(row, function()
        actions.open(book)
    end)
end

local function list(books, w, h, actions)
    local border = Tokens.px(Tokens.size.border)
    local inner_w = w - 2 * border
    local row_h = math.floor((h - 2 * border) / LIST_ROWS)
    local rows = VerticalGroup:new { align = "left" }
    local hits = {}
    for i, book in ipairs(books) do
        rows[i] = listRow(book, inner_w, row_h, i == #books, actions)
        hits[i] = { x = border, y = border + (i - 1) * row_h, w = inner_w, h = row_h, book = book }
    end
    local card = FrameContainer:new {
        background = Tokens.color.card,
        color = Tokens.color.line,
        bordersize = border,
        radius = Tokens.px(Tokens.size.radius),
        padding = 0,
        rows,
    }
    return card, hits
end

local function emptyCard(empty, w, h)
    local card_w = Tokens.px(Tokens.size.empty_w)
    local inner_w = card_w - 2 * Tokens.px(Tokens.size.empty_pad_h)
    local content = Flow.column(Tokens.px(Tokens.size.empty_gap), {
        Icon.build("cat", Tokens.size.empty_art_w, Tokens.size.empty_art_h),
        Text.line { text = empty.title, style = "sheet_title", max_width = inner_w },
        Text.box {
            text = empty.text,
            style = "body",
            size = 28,
            color = "muted",
            alignment = "center",
            width = inner_w,
        },
        PillButton.build { text = empty.action, filled = true, on_tap = empty.on_action },
    }, "center")
    local card = FrameContainer:new {
        background = Tokens.color.card,
        color = Tokens.color.line,
        bordersize = Tokens.px(Tokens.size.border),
        radius = Tokens.px(Tokens.size.radius),
        padding = 0,
        padding_top = Tokens.px(Tokens.size.empty_pad_v),
        padding_bottom = Tokens.px(Tokens.size.empty_pad_v),
        padding_left = Tokens.px(Tokens.size.empty_pad_h),
        padding_right = Tokens.px(Tokens.size.empty_pad_h),
        CenterContainer:new { dimen = Geom:new { w = inner_w, h = content:getSize().h }, content },
    }
    return CenterContainer:new { dimen = Geom:new { w = w, h = h }, card }
end

--- The shelf, `w` × `h`.
---@param books table[] the books of the page, each with `cover_bb` when it has a cover
---@param mode string "grid" or "list"
---@param w integer
---@param h integer
---@param actions table open(book)
---@param empty table|nil when `books` is empty: title, text, action and on_action
---@return table widget, table[] hits: x, y, w, h (from the shelf's corner) and book
function LibraryShelf.build(books, mode, w, h, actions, empty)
    if #books == 0 then
        return emptyCard(empty, w, h), {}
    end
    if mode == "list" then
        return list(books, w, h, actions)
    end
    return grid(books, w, h, actions)
end

return LibraryShelf
