--[[--
Hearth's library: every book of KOReader's home folder on full-screen pages, as covers or as a
list, with filters, four orders and a search by title or author (milestone M5, as in its demo).

A tap on a book opens it where it was left; a long press shows its sheet (status, favorites,
the book's own sheet of milestone M7). Swipe left or right, or use the arrows, to change page:
no scrolling, so e-ink leaves no ghosts. CoverBrowser, when it is on, reads in the background
the covers of the page on screen that it has never seen, as its own mosaic view does.
--]]

local BD = require("ui/bidi")
local Device = require("device")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local InputContainer = require("ui/widget/container/inputcontainer")
local OverlapGroup = require("ui/widget/overlapgroup")
local UIManager = require("ui/uimanager")
local logger = require("logger")
local time = require("ui/time")
local BookScreen = require("hearth/ui/book_screen")
local Library = require("hearth/data/library")
local LibraryBar = require("hearth/ui/library_bar")
local LibraryCovers = require("hearth/ui/library_covers")
local LibraryQuery = require("hearth/core/library_query")
local LibraryShelf = require("hearth/ui/library_shelf")
local LibrarySheets = require("hearth/ui/library_sheets")
local Refresh = require("hearth/core/refresh")
local Sheet = require("hearth/ui/components/sheet")
local Toaster = require("hearth/ui/toaster")
local Tokens = require("hearth/theme/tokens")
local _ = require("hearth/core/i18n").gettext
local T = require("ffi/util").template

local Screen = Device.screen

local LibraryScreen = InputContainer:extend {
    name = "hearth_library",
    covers_fullscreen = true,
    --- The settings store (hearth/core/store.lua). Required.
    store = nil,
    --- The file browser or the reader that opens Hearth. Required.
    ui = nil,
    --- What the library cannot do by itself, each called after it has closed: openBook(file),
    --- folders() (KOReader's file browser) and home() (Hearth's home screen). Required.
    actions = nil,
    --- Optional function called once the library has closed.
    on_close = nil,
}

function LibraryScreen:init()
    self._opened_at = time.now()
    self.dimen = Geom:new { x = 0, y = 0, w = Screen:getWidth(), h = Screen:getHeight() }
    if Device:hasKeys() then
        self.key_events.Back = { { Device.input.group.Back } }
        self.key_events.NextPage = { { Device.input.group.PgFwd } }
        self.key_events.PrevPage = { { Device.input.group.PgBack } }
    end
    if Device:isTouchDevice() then
        self.ges_events.Swipe = { GestureRange:new { ges = "swipe", range = self.dimen } }
    end
    self.books = Library.load(self.ui)
    self.page = 1
    self.search = nil
    self._covers = LibraryCovers.new(function(files)
        self:coversRead(files)
    end)
    self._toaster = Toaster.new(function(rect)
        self:rebuild()
        if rect and UIManager:getTopmostVisibleWidget() == self then
            Refresh.region(self, rect)
        end
    end)
    self:query()
    self[1] = self:buildLayout()
end

--- Rule E3: under 1 s on the Kindle, from the start of the opening to the end of the first
--- paint, before the e-ink refresh itself (koreader/frontend/ui/time.lua:149,164,300).
function LibraryScreen:paintTo(bb, x, y)
    InputContainer.paintTo(self, bb, x, y)
    if self._opened_at then
        logger.dbg("Hearth: library painted in", time.to_ms(time.since(self._opened_at)), "ms")
        self._opened_at = nil
    end
end

--- The books to show, from the store's filter and order, or the search.
function LibraryScreen:query()
    local settings = self.store:library()
    self.list = LibraryQuery.run(self.books, {
        filter = settings.filter,
        sort = settings.sort,
        search = self.search,
    })
end

local function shelfArea(w, h)
    local margin = Tokens.px(Tokens.size.margin)
    local top = Tokens.px(Tokens.size.library_top)
    return margin, top, w - 2 * margin, h - top - Tokens.px(Tokens.size.bottom)
end

--- What the shelf says when no book is left to show.
---@return table title, text, action and on_action
function LibraryScreen:emptyText()
    local text = {
        reading = _("You are not reading any book right now."),
        new = _("You have started all your books."),
        complete = _("You have not finished any book yet."),
        favorites = _("No favorites yet: long-press a book to add it."),
    }
    if #self.books == 0 then
        return {
            title = _("Your library is empty"),
            text = _(
                "Copy books to KOReader's home folder (“documents” on Kindle) to see them."
            ),
            action = _("Open folders"),
            on_action = function()
                self:closeAnd(self.actions.folders)
            end,
        }
    elseif self.search then
        return {
            title = _("Nothing here"),
            text = T(_("No title or author matches “%1”."), self.search),
            action = _("Clear the search"),
            on_action = function()
                self:setSearch(nil)
            end,
        }
    end
    return {
        title = _("Nothing here"),
        text = text[self.store:library().filter] or "",
        action = _("Show all"),
        on_action = function()
            self:setChoice("filter", "all")
        end,
    }
end

--- Builds the whole screen.
---@return table widget
function LibraryScreen:buildLayout()
    local w, h = self.dimen.w, self.dimen.h
    local margin = Tokens.px(Tokens.size.margin)
    local settings = self.store:library()
    local x, y, shelf_w, shelf_h = shelfArea(w, h)
    local items, page, pages =
        LibraryQuery.page(self.list, self.page, LibraryShelf.perPage(settings.mode))
    self.page, self.pages = page, pages
    self._covers:load(items)

    local header = LibraryBar.header(w - 2 * margin, {
        searching = self.search ~= nil,
        mode = settings.mode,
    }, self:barActions())
    header.overlap_offset = { margin, Tokens.px(Tokens.size.header_top) }
    local toolbar = LibraryBar.toolbar(w - 2 * margin, {
        filter = settings.filter,
        sort_name = LibrarySheets.sortNames()[settings.sort][1],
        search = self.search,
    }, self:barActions(), LibraryQuery.FILTERS)
    toolbar.overlap_offset = { margin, Tokens.px(Tokens.size.library_bar_top) }
    local shelf, hits = LibraryShelf.build(items, settings.mode, shelf_w, shelf_h, {
        open = function(book)
            self:openBook(book)
        end,
    }, #items == 0 and self:emptyText() or nil)
    shelf.overlap_offset = { x, y }
    self._hits, self._shelf_origin = hits, { x = x, y = y }

    local layers =
        { dimen = Geom:new { w = w, h = h }, allow_mirroring = false, header, toolbar, shelf }
    if #items > 0 then
        local bottom = Tokens.px(Tokens.size.bottom)
        local count = LibraryBar.countText(#self.list, #self.books, self.search, settings.filter)
        local footer = LibraryBar.footer(w - 2 * margin, bottom, page, pages, count, {
            previous = function()
                self:showPage(self.page - 1)
            end,
            next = function()
                self:showPage(self.page + 1)
            end,
        })
        footer.overlap_offset = { margin, h - bottom }
        layers[#layers + 1] = footer
    end
    self._sheet = self:buildSheet(w, h)
    layers[#layers + 1] = self._sheet
    layers[#layers + 1] = self._toaster:build(w, h)
    self._covers:ask(items, LibraryShelf.coverSize(shelf_w, shelf_h))
    return FrameContainer:new {
        background = Tokens.color.bg,
        bordersize = 0,
        padding = 0,
        OverlapGroup:new(layers),
    }
end

function LibraryScreen:barActions()
    return {
        search = function()
            LibrarySheets.askSearch(self.search, function(words)
                self:setSearch(words)
            end)
        end,
        endSearch = function()
            self:setSearch(nil)
        end,
        toggleMode = function()
            local mode = self.store:library().mode == "grid" and "list" or "grid"
            self:setChoice("mode", mode)
        end,
        folders = function()
            self:closeAnd(self.actions.folders)
        end,
        home = function()
            self:closeAnd(self.actions.home)
        end,
        filter = function(key)
            self:setChoice("filter", key)
        end,
        sort = function()
            self:openSheet { kind = "sort" }
        end,
    }
end

--- The open sheet, placed at the bottom of a `w` × `h` screen, or nil.
function LibraryScreen:buildSheet(w, h)
    local sheet = self.sheet
    if not sheet then
        return nil
    end
    local inner_w = Sheet.innerWidth(w)
    local content
    if sheet.kind == "sort" then
        content = LibrarySheets.sort(inner_w, self.store:library().sort, LibraryQuery.SORTS, {
            close = function()
                self:closeSheet()
            end,
            setSort = function(key)
                self.sheet = nil
                self:setChoice("sort", key)
            end,
        })
    else
        self._covers:loadOne(sheet.book)
        content = LibrarySheets.book(inner_w, sheet.book, self:bookActions())
    end
    local widget = Sheet.build(w, content)
    widget.dimen.y = h - widget.dimen.h
    widget.overlap_offset = { 0, widget.dimen.y }
    return widget
end

function LibraryScreen:bookActions()
    local names = { reading = _("Reading"), abandoned = _("On hold"), complete = _("Finished") }
    return {
        close = function()
            self:closeSheet()
        end,
        setStatus = function(book, status)
            if book.status == status then
                return
            end
            Library.setStatus(book.file, status)
            book.status = status
            self:query()
            self:say(T(_("Marked as “%1”"), names[status]))
            self:changed()
        end,
        toggleFavorite = function(book)
            book.favorite = Library.toggleFavorite(book.file)
            self:query()
            self:say(book.favorite and _("Added to favorites") or _("Removed from favorites"))
            self:changed()
        end,
        info = function(book)
            self.sheet = nil
            self:rebuild()
            self:showBook(book)
        end,
        open = function(book)
            self:openBook(book)
        end,
    }
end

--- Shows a book's own sheet over the library (hearth/ui/book_screen.lua). The library shows
--- what changed there once it closes.
function LibraryScreen:showBook(book)
    Refresh.open(BookScreen:new {
        ui = self.ui,
        book = book,
        open_book = function()
            self:openBook(book)
        end,
        on_close = function(changed)
            if changed and not self._closed then
                self:query()
                self:rebuild()
            end
        end,
    })
end

--- Gestures reach the library before its books do: with a sheet open, they belong to the
--- sheet (a press above it closes it); a long press on a book opens its sheet.
function LibraryScreen:handleEvent(event)
    if event.handler == "onGesture" then
        local ges = event.args[1]
        local sheet = self._sheet
        if sheet then
            if (ges.ges == "tap" or ges.ges == "hold") and ges.pos.y < sheet.dimen.y then
                self:closeSheet()
            elseif ges.pos.y >= sheet.dimen.y then
                sheet:handleEvent(event)
            end
            return true
        end
        if ges.ges == "hold" then
            local book = self:bookAt(ges.pos)
            if book then
                self:openSheet { kind = "book", book = book }
                return true
            end
        end
    end
    return InputContainer.handleEvent(self, event)
end

--- The book shown under a screen point, or nil.
function LibraryScreen:bookAt(pos)
    local origin = self._shelf_origin
    for _, hit in ipairs(self._hits or {}) do
        local x, y = pos.x - origin.x - hit.x, pos.y - origin.y - hit.y
        if x >= 0 and y >= 0 and x < hit.w and y < hit.h then
            return hit.book
        end
    end
    return nil
end

function LibraryScreen:openSheet(sheet)
    self.sheet = sheet
    self:changed()
end

function LibraryScreen:closeSheet()
    self.sheet = nil
    self:changed()
end

--- Remembers a choice (mode, filter or sort), back on the first page.
function LibraryScreen:setChoice(key, value)
    self.store:setLibrary(key, value)
    self.page = 1
    self:query()
    if key == "sort" then
        self:say(T(_("Order: %1"), LibrarySheets.sortNames()[value][1]))
    end
    self:changed()
end

function LibraryScreen:setSearch(words)
    words = words and words:match("^%s*(.-)%s*$")
    self.search = words ~= "" and words or nil
    self.page = 1
    self:query()
    self:changed()
end

--- Shows another page; out of range, says so.
function LibraryScreen:showPage(index)
    if index < 1 then
        self:say(_("This is the first page"))
        return self:changed()
    elseif index > self.pages then
        self:say(_("This is the last page"))
        return self:changed()
    end
    self.page = index
    self:rebuild()
    Refresh.viewChanged(self, self.store:fullRefreshEvery())
    logger.dbg("Hearth: library page", index, "of", self.pages)
end

function LibraryScreen:openBook(book)
    self:closeAnd(function()
        self.actions.openBook(book.file)
    end)
end

--- CoverBrowser has read `files` (or gave up): read their new titles and covers, and show
--- them.
function LibraryScreen:coversRead(files)
    Library.forget(files)
    self._covers:free()
    self.books = Library.load(self.ui)
    -- A book's sheet stays open, on the same book read again.
    if self.sheet and self.sheet.book then
        local file = self.sheet.book.file
        self.sheet = nil
        for _, book in ipairs(self.books) do
            if book.file == file then
                self.sheet = { kind = "book", book = book }
            end
        end
    end
    self:query()
    self:changed()
end

function LibraryScreen:say(text)
    self._toaster:say(text)
end

function LibraryScreen:changed()
    self:rebuild()
    Refresh.changed(self)
end

function LibraryScreen:rebuild()
    self[1]:free()
    self[1] = self:buildLayout()
end

--- Swipe left for the next page, right for the previous one; mirrored in right-to-left
--- interfaces (koreader/frontend/ui/bidi.lua:162).
function LibraryScreen:onSwipe(arg, ges)
    local direction = BD.flipDirectionIfMirroredUILayout(ges.direction)
    if direction == "west" then
        self:showPage(self.page + 1)
        return true
    elseif direction == "east" then
        self:showPage(self.page - 1)
        return true
    end
    return false
end

function LibraryScreen:onNextPage()
    self:showPage(self.page + 1)
    return true
end

function LibraryScreen:onPrevPage()
    self:showPage(self.page - 1)
    return true
end

function LibraryScreen:onFlushSettings()
    self.store:flush()
end

--- The Back key: closes the sheet, ends the search, or goes back to Hearth's home.
function LibraryScreen:onBack()
    if self.sheet then
        self:closeSheet()
    elseif self.search then
        self:setSearch(nil)
    else
        self:closeAnd(self.actions.home)
    end
    return true
end

--- Closes the library, then runs `after`.
---@param after function|nil
function LibraryScreen:closeAnd(after)
    self:onClose()
    if after then
        after()
    end
end

--- Closes the library. Safe to call twice.
function LibraryScreen:onClose()
    if self._closed then
        return true
    end
    self._closed = true
    Refresh.close(self)
    if self.on_close then
        self.on_close()
    end
    return true
end

--- Off the stack (uimanager.lua:215): stop waiting for CoverBrowser and free the covers.
function LibraryScreen:onCloseWidget()
    self._covers:stop()
    self._toaster:clear()
    self[1]:free()
end

return LibraryScreen
