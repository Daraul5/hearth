--[[--
Covers of the library: reads from CoverBrowser's cache the covers of the page on screen (and of
the book whose sheet is open) and frees them when they leave. For the books of the page that
CoverBrowser has never seen, it asks it to read them in the background, as its own mosaic view
does, and says when it is done.
--]]

local UIManager = require("ui/uimanager")
local logger = require("logger")
local Books = require("hearth/data/books")
local Compat = require("hearth/core/compat")

local LibraryCovers = {}
LibraryCovers.__index = LibraryCovers

-- How often to look whether CoverBrowser has finished, and for how long at most (seconds).
local POLL_SECONDS, MAX_POLLS = 2, 60

--- Covers for one library screen.
---@param on_read function called with the files CoverBrowser has just read
---@return table
function LibraryCovers.new(on_read)
    local covers =
        setmetatable({ _covered = {}, _asked = {}, _waiting = nil, _polls = 0 }, LibraryCovers)
    covers._poll = function()
        covers:poll(on_read)
    end
    return covers
end

--- Frees every cover read, and forgets which page they were for.
function LibraryCovers:free()
    for _, book in ipairs(self._covered) do
        if book.cover_bb then
            book.cover_bb:free()
            book.cover_bb = nil
        end
    end
    self._covered, self._key = {}, nil
end

--- Sets `cover_bb` on the books of a page, unless they already have the covers read last time.
---@param items table[] books of the page
function LibraryCovers:load(items)
    local files = {}
    for i, book in ipairs(items) do
        files[i] = book.file
    end
    local key = table.concat(files, "\n")
    if key == self._key then
        return
    end
    self:free()
    self._key = key
    for _, book in ipairs(items) do
        self:loadOne(book)
    end
end

--- Sets `cover_bb` on one book, if it has none yet.
function LibraryCovers:loadOne(book)
    if not book.cover_bb then
        book.cover_bb = Books.cover(book.file)
        self._covered[#self._covered + 1] = book
    end
end

--- Asks CoverBrowser for the books of this page it has never seen, once per book. A new job
--- ends the one running (koreader/plugins/coverbrowser.koplugin/bookinfomanager.lua:695), so
--- it takes over the books still waiting.
---@param items table[] books of the page
---@param cover_w integer size of the covers to keep
---@param cover_h integer
function LibraryCovers:ask(items, cover_w, cover_h)
    local files, asked_now = {}, false
    for _, file in ipairs(self._waiting or {}) do
        if Compat.bookInfoMissing(file) then
            files[#files + 1] = file
        end
    end
    for _, book in ipairs(items) do
        if not self._asked[book.file] and Compat.bookInfoMissing(book.file) then
            self._asked[book.file] = true
            files[#files + 1] = book.file
            asked_now = true
        end
    end
    if not asked_now then
        return
    end
    -- On the next tick, so that the page shows first (as covermenu.lua:119 does).
    UIManager:nextTick(function()
        if not self._stopped and Compat.extractBookInfo(files, cover_w, cover_h) then
            self._waiting, self._polls = files, 0
            UIManager:unschedule(self._poll)
            UIManager:scheduleIn(POLL_SECONDS, self._poll)
        end
    end)
end

--- Looks whether CoverBrowser is done (or has taken too long), then calls `on_read`.
function LibraryCovers:poll(on_read)
    self._polls = self._polls + 1
    if Compat.extractingBookInfo() and self._polls < MAX_POLLS then
        UIManager:scheduleIn(POLL_SECONDS, self._poll)
        return
    end
    local files = self._waiting or {}
    self._waiting = nil
    logger.dbg("Hearth: CoverBrowser read", #files, "books for the library")
    on_read(files)
end

--- Stops waiting for CoverBrowser and frees the covers. The job itself goes on: CoverBrowser
--- keeps what it reads for next time.
function LibraryCovers:stop()
    self._stopped = true
    UIManager:unschedule(self._poll)
    self:free()
end

return LibraryCovers
