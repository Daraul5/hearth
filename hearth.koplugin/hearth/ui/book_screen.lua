--[[--
The sheet of one book, a screen of its own over the library (milestone M7, as in its demo): its
cover, progress and status; "Your reading" from the Statistics plugin; its synopsis, with "Read
all" for the whole text in a sheet that turns pages; the reader's review, five stars and a few
words; and its file, KOReader's own book information ("All details") and the open button.

Status and favorite are saved as the library saves them (hearth/data/library.lua), the review as
KOReader's book status does (hearth/data/book_details.lua). The library shows the changes once
the sheet closes.
--]]

local Device = require("device")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local InputContainer = require("ui/widget/container/inputcontainer")
local OverlapGroup = require("ui/widget/overlapgroup")
local UIManager = require("ui/uimanager")
local BookCards = require("hearth/ui/book_cards")
local BookDetails = require("hearth/data/book_details")
local BookFacts = require("hearth/core/book_facts")
local Books = require("hearth/data/books")
local Flow = require("hearth/ui/components/flow")
local Library = require("hearth/data/library")
local PillButton = require("hearth/ui/components/pill_button")
local Prompts = require("hearth/ui/prompts")
local Refresh = require("hearth/core/refresh")
local SheetDialog = require("hearth/ui/sheet_dialog")
local SheetParts = require("hearth/ui/sheet_parts")
local Text = require("hearth/ui/components/text")
local Toaster = require("hearth/ui/toaster")
local Tokens = require("hearth/theme/tokens")
local _ = require("hearth/core/i18n").gettext
local N_ = require("hearth/core/i18n").ngettext
local T = require("ffi/util").template

local Screen = Device.screen

local BookScreen = InputContainer:extend {
    name = "hearth_book",
    covers_fullscreen = true,
    --- The file browser or the reader. Required.
    ui = nil,
    --- The book, from hearth/data/library.lua: its status and favorite change in place.
    --- Required.
    book = nil,
    --- Opens the book, once the sheet has closed: function(book). Required.
    open_book = nil,
    --- Optional function called once the sheet has closed.
    on_close = nil,
}

function BookScreen:init()
    self.dimen = Geom:new { x = 0, y = 0, w = Screen:getWidth(), h = Screen:getHeight() }
    if Device:hasKeys() then
        self.key_events.Back = { { Device.input.group.Back } }
    end
    -- A cover of its own: the library frees its covers when CoverBrowser reads new ones.
    self._cover_bb = Books.cover(self.book.file)
    self._shown = setmetatable({ cover_bb = self._cover_bb }, { __index = self.book })
    self.details = BookDetails.load(self.ui, self.book.file)
    self._toaster = Toaster.new(function(rect)
        self:rebuild()
        if rect and UIManager:getTopmostVisibleWidget() == self then
            Refresh.region(self, rect)
        end
    end)
    self[1] = self:buildLayout()
end

--- Builds the whole screen.
---@return table widget
function BookScreen:buildLayout()
    local size = Tokens.size
    local w, h = self.dimen.w, self.dimen.h
    local margin = Tokens.px(size.margin)
    local inner_w = w - 2 * margin
    local gap = Tokens.px(size.book_card_gap)
    local book, details = self._shown, self.details
    local header = BookCards.header(inner_w, self.book.favorite, {
        back = function()
            self:onClose()
        end,
        toggleFavorite = function()
            self:toggleFavorite()
        end,
    })
    local main = BookCards.main(inner_w, book, details, function(status)
        self:setStatus(status)
    end)
    local reading = BookCards.reading(inner_w, book, details.stats)
    local footer = BookCards.footer(inner_w, book, details, {
        details = function()
            Library.showInfo(self.ui, self.book.file)
        end,
        open = function()
            self:closeAnd(self.open_book)
        end,
    })
    -- From the top down to "Your reading", and from the bottom up to the review; the synopsis
    -- takes what is left, as on the Kindle Basic's screen of the demo.
    local main_y = Tokens.px(size.book_top)
    local reading_y = main_y + main:getSize().h + gap
    local footer_y = h - Tokens.px(size.bottom) + Tokens.px(12)
    local review = BookCards.review(inner_w, details, {
        tapStar = function(star)
            self:tapStar(star)
        end,
        write = function()
            self:writeReview()
        end,
    })
    local review_y = footer_y - gap - review:getSize().h
    local synopsis_y = reading_y + reading:getSize().h + gap
    local synopsis = BookCards.synopsis(
        inner_w,
        math.max(Tokens.px(120), review_y - gap - synopsis_y),
        details.synopsis,
        function()
            self:showSynopsis()
        end
    )
    header.overlap_offset = { margin, Tokens.px(size.header_top) }
    main.overlap_offset = { margin, main_y }
    reading.overlap_offset = { margin, reading_y }
    synopsis.overlap_offset = { margin, synopsis_y }
    review.overlap_offset = { margin, review_y }
    footer.overlap_offset = { margin, footer_y }
    return FrameContainer:new {
        background = Tokens.color.bg,
        bordersize = 0,
        padding = 0,
        OverlapGroup:new {
            dimen = Geom:new { w = w, h = h },
            allow_mirroring = false,
            header,
            main,
            reading,
            synopsis,
            review,
            footer,
            self._toaster:build(w, h),
        },
    }
end

function BookScreen:rebuild()
    self[1]:free()
    self[1] = self:buildLayout()
end

function BookScreen:changed()
    self:rebuild()
    Refresh.changed(self)
end

function BookScreen:say(text)
    self._toaster:say(text)
end

function BookScreen:setStatus(status)
    if self.book.status == status then
        return
    end
    local names = { reading = _("Reading"), abandoned = _("On hold"), complete = _("Finished") }
    Library.setStatus(self.book.file, status)
    self.book.status = status
    self.changed_library = true
    -- A book that had no settings of its own has them now: it can be reviewed.
    self.details = BookDetails.load(self.ui, self.book.file)
    self:say(T(_("Marked as “%1”"), names[status]))
    self:changed()
end

function BookScreen:toggleFavorite()
    self.book.favorite = Library.toggleFavorite(self.book.file)
    self.changed_library = true
    self:say(self.book.favorite and _("Added to favorites") or _("Removed from favorites"))
    self:changed()
end

-- Saves the review; says why not when the book has no settings of its own yet.
function BookScreen:saveReview(rating, note)
    if not BookDetails.saveReview(self.ui, self.book.file, rating, note) then
        self:say(_("To review it, start it or mark it with a status."))
        return false
    end
    self.details.rating, self.details.note = rating, note ~= "" and note or nil
    return true
end

function BookScreen:tapStar(star)
    local rating = BookFacts.tapStar(self.details.rating, star)
    if self:saveReview(rating, self.details.note) then
        self:say(
            rating > 0 and T(N_("Your review: %1 star", "Your review: %1 stars", rating), rating)
                or _("No stars")
        )
    end
    self:changed()
end

function BookScreen:writeReview()
    if not self.details.can_review then
        self:say(_("To review it, start it or mark it with a status."))
        return self:changed()
    end
    Prompts.text(_("Your review"), self.details.note, function(note)
        if self:saveReview(self.details.rating, note) then
            self:say(note ~= "" and _("Review saved") or _("Review removed"))
        end
        self:changed()
    end)
end

--- The whole synopsis in a sheet, a page at a time.
function BookScreen:showSynopsis()
    local synopsis = self.details.synopsis
    if not synopsis then
        return
    end
    local book, page = self.book, 1
    local dialog
    local size = Tokens.size
    dialog = SheetDialog.open(
        function(sheet, width)
            local authors = book.authors and book.authors:gsub("\n", ", ")
            local subtitle = authors and T("%1 · %2", book.title, authors) or book.title
            local head = Flow.column(Tokens.px(8), {
                SheetParts.titleRow(_("Synopsis"), width, function()
                    sheet:onClose()
                end),
                Text.line {
                    text = subtitle,
                    style = "author",
                    size = 26,
                    color = "muted",
                    max_width = width,
                },
            })
            local back = PillButton.build {
                text = _("Back to the sheet"),
                filled = true,
                width = width,
                on_tap = function()
                    sheet:onClose()
                end,
            }
            local gap = Tokens.px(size.sheet_gap)
            local note_h = Tokens.px(60)
            -- The sheet may rise to the header's height; the text takes what is left.
            local room = self.dimen.h
                - Tokens.px(size.top)
                - Tokens.px(size.sheet_pad_top + size.margin)
                - head:getSize().h
                - back:getSize().h
                - note_h
                - 3 * gap
            local text, shown, pages = Text.pages {
                text = synopsis,
                style = "body",
                size = 28,
                line_height = 0.5,
                width = width,
                height = room,
                page = page,
            }
            page = shown
            local items = { head, text }
            if pages > 1 then
                items[#items + 1] = SheetParts.note(
                    T(_("Page %1 of %2. Swipe or use the arrows to turn the page."), page, pages),
                    width
                )
            end
            items[#items + 1] = back
            return Flow.column(gap, items)
        end,
        nil,
        function(delta)
            page = page + delta
            dialog:changed()
        end
    )
end

function BookScreen:onBack()
    return self:onClose()
end

--- Closes the sheet, then runs `after` with the book.
function BookScreen:closeAnd(after)
    self:onClose()
    after(self.book)
end

--- Closes the sheet. Safe to call twice.
function BookScreen:onClose()
    if self._closed then
        return true
    end
    self._closed = true
    Refresh.close(self)
    if self.on_close then
        self.on_close(self.changed_library)
    end
    return true
end

function BookScreen:onCloseWidget()
    self._toaster:clear()
    self[1]:free()
    if self._cover_bb then
        self._cover_bb:free()
        self._cover_bb = nil
    end
end

return BookScreen
