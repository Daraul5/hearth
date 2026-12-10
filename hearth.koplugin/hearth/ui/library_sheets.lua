--[[--
Bottom sheets of the library, as in its demo: "Sort by" (four choices, each with a line that
explains it) and the sheet of one book, shown with a long press on it (its cover, title,
author and progress; its status; favorites; KOReader's book information; open it). And the
search, asked with KOReader's own text input.
--]]

local CenterContainer = require("ui/widget/container/centercontainer")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local InputDialog = require("ui/widget/inputdialog")
local LeftContainer = require("ui/widget/container/leftcontainer")
local OverlapGroup = require("ui/widget/overlapgroup")
local UIManager = require("ui/uimanager")
local Widget = require("ui/widget/widget")
local Cover = require("hearth/ui/components/cover")
local Flow = require("hearth/ui/components/flow")
local LibraryQuery = require("hearth/core/library_query")
local PillButton = require("hearth/ui/components/pill_button")
local ProgressBar = require("hearth/ui/components/progress_bar")
local SheetParts = require("hearth/ui/sheet_parts")
local TapArea = require("hearth/ui/components/tap_area")
local Text = require("hearth/ui/components/text")
local Tokens = require("hearth/theme/tokens")
local _ = require("hearth/core/i18n").gettext
local T = require("ffi/util").template

local LibrarySheets = {}

--- Names and explanations of the orders, by LibraryQuery.SORTS key.
---@return table
function LibrarySheets.sortNames()
    return {
        recent = { _("Recent"), _("The one you opened last first; then the newest") },
        title = { _("Title"), _("A to Z") },
        author = { _("Author"), _("A to Z, by surname") },
        progress = { _("Progress"), _("Furthest along first; finished ones last") },
    }
end

local function radio(chosen)
    local side = Tokens.px(Tokens.size.radio)
    local border = Tokens.px(Tokens.size.border)
    local dot = Tokens.px(Tokens.size.radio_dot)
    local inner = Widget:new { dimen = Geom:new { w = dot, h = dot } }
    return FrameContainer:new {
        background = chosen and Tokens.color.ink or Tokens.color.card,
        color = Tokens.color.ink,
        bordersize = border,
        radius = math.floor(side / 2),
        padding = 0,
        CenterContainer:new {
            dimen = Geom:new { w = side - 2 * border, h = side - 2 * border },
            chosen and FrameContainer:new {
                background = Tokens.color.card,
                bordersize = 0,
                radius = math.floor(dot / 2),
                padding = 0,
                inner,
            } or inner,
        },
    }
end

local function sortOption(width, names, chosen, on_tap)
    local border = Tokens.px(Tokens.size.border)
    local pad = Tokens.px(Tokens.size.option_pad)
    local inner_w = width - 2 * (border + pad)
    local text_w = inner_w - Tokens.px(Tokens.size.radio + Tokens.size.option_gap)
    local text = Flow.column(Tokens.px(4), {
        Text.line { text = names[1], style = "option", max_width = text_w },
        Text.box { text = names[2], style = "caption", color = "muted", width = text_w },
    })
    local h = math.max(Tokens.px(Tokens.size.option_h) - 2 * border, text:getSize().h + 2 * pad)
    return TapArea.wrap(
        FrameContainer:new {
            background = Tokens.color.card,
            color = chosen and Tokens.color.ink or Tokens.color.off_line,
            bordersize = border,
            radius = Tokens.px(Tokens.size.radius),
            padding = 0,
            padding_left = pad,
            padding_right = pad,
            LeftContainer:new {
                dimen = Geom:new { w = inner_w, h = h },
                HorizontalGroup:new {
                    align = "center",
                    radio(chosen),
                    HorizontalSpan:new { width = Tokens.px(Tokens.size.option_gap) },
                    text,
                },
            },
        },
        on_tap
    )
end

--- Content of the "Sort by" sheet, `width` wide.
---@param sort string the current order
---@param sorts string[] LibraryQuery.SORTS
---@param actions table close, setSort(key)
---@return table widget
function LibrarySheets.sort(width, sort, sorts, actions)
    local names = LibrarySheets.sortNames()
    local options = {}
    for i, key in ipairs(sorts) do
        options[i] = sortOption(width, names[key], key == sort, function()
            actions.setSort(key)
        end)
    end
    return Flow.column(Tokens.px(Tokens.size.sheet_gap), {
        SheetParts.titleRow(_("Sort by"), width, actions.close),
        Flow.column(Tokens.px(Tokens.size.edit_row_gap), options),
        SheetParts.note(_("Hearth remembers the order and the filter for next time."), width),
    })
end

-- The line under the progress: where the reader is, or what the status means.
local function detail(book)
    local page = book.pages and math.max(1, math.floor((book.percent or 0) * book.pages + 0.5))
    if book.status == "reading" then
        return page and T(_("page %1 of %2"), page, book.pages) or ""
    elseif book.status == "abandoned" then
        return page and T(_("On hold · page %1 of %2"), page, book.pages) or _("On hold")
    end
    return book.status == "new" and _("Not started yet") or _("You finished it")
end

local function bookInfo(book, width)
    local items = {
        Text.box {
            text = book.title,
            style = "sheet_title",
            size = 56,
            width = width,
            max_height = Tokens.px(124),
        },
        Text.line {
            text = book.authors and book.authors:gsub("\n", ", ") or "",
            style = "author",
            size = 28,
            color = "muted",
            max_width = width,
        },
    }
    if LibraryQuery.started(book) then
        local percent = Text.line {
            text = T(_("%1 %"), math.floor((book.percent or 0) * 100 + 0.5)),
            style = "strong",
        }
        local bar_w = width - percent:getSize().w - Tokens.px(14)
        items[#items + 1] =
            Flow.row(Tokens.px(14), { ProgressBar.build(bar_w, book.percent), percent })
    end
    items[#items + 1] = Text.line {
        text = detail(book),
        style = "body",
        size = 26,
        color = "muted",
        max_width = width,
    }
    return Flow.column(Tokens.px(10), items)
end

local function topRow(book, width, actions)
    local cover_w, cover_h =
        Tokens.px(Tokens.size.sheet_cover_w), Tokens.px(Tokens.size.sheet_cover_h)
    local gap = Tokens.px(Tokens.size.sheet_cover_gap)
    local close = PillButton.round("close", actions.close)
    local close_w = close:getSize().w
    local info = bookInfo(book, width - cover_w - close_w - 2 * gap)
    info.overlap_offset = { cover_w + gap, Tokens.px(4) }
    close.overlap_offset = { width - close_w, 0 }
    return OverlapGroup:new {
        dimen = Geom:new { w = width, h = math.max(cover_h, info:getSize().h + Tokens.px(4)) },
        allow_mirroring = false,
        Cover.build(book, cover_w, cover_h),
        info,
        close,
    }
end

-- Buttons of equal width side by side, `width` in all.
local function equalRow(width, specs)
    local gap = Tokens.px(Tokens.size.edit_row_gap)
    local each = math.floor((width - (#specs - 1) * gap) / #specs)
    local buttons = {}
    for i, spec in ipairs(specs) do
        spec.width = each
        buttons[i] = PillButton.build(spec)
    end
    return Flow.row(gap, buttons)
end

--- Content of a book's sheet, `width` wide.
---@param book table from hearth/data/library.lua, with `cover_bb` when it has a cover
---@param actions table close, setStatus(book, status), toggleFavorite(book), info(book),
--- open(book)
---@return table widget
function LibrarySheets.book(width, book, actions)
    local statuses = {}
    for i, entry in ipairs {
        { "reading", _("Reading") },
        { "abandoned", _("On hold") },
        { "complete", _("Finished") },
    } do
        statuses[i] = {
            text = entry[2],
            filled = book.status == entry[1],
            on_tap = function()
                actions.setStatus(book, entry[1])
            end,
        }
    end
    local open_text = LibraryQuery.started(book) and _("Continue reading")
        or book.status == "new" and _("Start reading")
        or _("Open")
    return Flow.column(Tokens.px(Tokens.size.sheet_gap), {
        topRow(book, width, actions),
        SheetParts.labeled(_("Status"), equalRow(width, statuses)),
        equalRow(width, {
            {
                text = book.favorite and _("Remove from favorites") or _("Add to favorites"),
                icon = book.favorite and "star" or "star-outline",
                on_tap = function()
                    actions.toggleFavorite(book)
                end,
            },
            {
                text = _("Book information"),
                icon = "info",
                on_tap = function()
                    actions.info(book)
                end,
            },
        }),
        PillButton.build {
            text = open_text,
            filled = true,
            width = width,
            on_tap = function()
                actions.open(book)
            end,
        },
    })
end

--- Asks for the words to search, with KOReader's own text input
--- (koreader/frontend/ui/widget/inputdialog.lua:581,638).
---@param current string|nil the words searched now
---@param on_search function called with the words typed
function LibrarySheets.askSearch(current, on_search)
    local dialog
    dialog = InputDialog:new {
        title = _("Search the library"),
        input = current or "",
        input_hint = _("Title or author"),
        buttons = {
            {
                {
                    text = _("Cancel"),
                    id = "close",
                    callback = function()
                        UIManager:close(dialog)
                    end,
                },
                {
                    text = _("Search"),
                    is_enter_default = true,
                    callback = function()
                        local words = dialog:getInputText()
                        UIManager:close(dialog)
                        on_search(words)
                    end,
                },
            },
        },
    }
    UIManager:show(dialog)
    dialog:onShowKeyboard()
end

return LibrarySheets
