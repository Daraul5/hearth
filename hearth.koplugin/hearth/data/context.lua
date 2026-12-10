--[[--
What widgets get in `ctx` (rule D2): data loaded once per opening of the home screen, on first
use, plus the actions a widget may ask for.

Covers are blitbuffers that only the context frees, when the home screen closes.
--]]

local Books = require("hearth/data/books")
local Compat = require("hearth/core/compat")
local DeviceData = require("hearth/data/device")
local Highlights = require("hearth/data/highlights")
local Library = require("hearth/data/library")
local Stats = require("hearth/data/stats")

local Context = {}
Context.__index = Context

--- A new context.
---@param ui table the file browser or the reader that opened Hearth
---@param actions table functions widgets may call (hearth/ui/home_screen.lua widgetActions)
---@return table
function Context.new(ui, actions)
    return setmetatable({ ui = ui, actions = actions, _cache = {}, _covers = {} }, Context)
end

local function remember(self, key, load)
    if self._cache[key] == nil then
        self._cache[key] = load()
    end
    return self._cache[key]
end

local function keepCovers(self, books)
    for _, book in ipairs(books) do
        if book.cover_bb then
            self._covers[#self._covers + 1] = book.cover_bb
        end
    end
    return books
end

--- Device state. Refreshed by `refreshDevice()`, every minute while Hearth is on screen.
---@return table see hearth/data/device.lua
function Context:device()
    return remember(self, "device", DeviceData.snapshot)
end

function Context:refreshDevice()
    self._cache.device = nil
end

--- The current book, or false when nothing has been read yet.
---@return table|false
function Context:currentBook()
    return remember(self, "current_book", function()
        local file = Books.currentFile(self.ui)
        return file and keepCovers(self, { Books.describe(self.ui, file, true) })[1] or false
    end)
end

--- Up to four recent books, without the current one.
---@return table[]
function Context:recentBooks()
    return remember(self, "recent_books", function()
        local current = self:currentBook()
        return keepCovers(self, Books.recent(self.ui, 4, current and current.file))
    end)
end

--- Favorite books, without covers (the shelf draws spines).
---@return table[]
function Context:favoriteBooks()
    return remember(self, "favorites", function()
        local books = {}
        for i, file in ipairs(Books.favoriteFiles()) do
            books[i] = Books.describe(self.ui, file, false)
        end
        return books
    end)
end

--- Reading time, days and streaks from the Statistics plugin (hearth/data/stats.lua), or false
--- without its database. In the reader, the plugin first saves the pages read so far.
---@return table|false
function Context:readingStats()
    return remember(self, "stats", function()
        Compat.saveReadingStats(self.ui)
        return Stats.load(os.time()) or false
    end)
end

--- How many books were marked as finished this year (hearth/data/library.lua).
---@return integer
function Context:finishedThisYear()
    return remember(self, "finished", function()
        return Library.finishedIn(os.date("*t").year)
    end)
end

--- Today's highlight (hearth/data/highlights.lua), or false when there is none.
---@return table|false
function Context:dailyHighlight()
    return remember(self, "highlight", function()
        return Highlights.ofTheDay(self.ui, os.time()) or false
    end)
end

--- Frees the covers. The context must not be used afterwards.
function Context:free()
    for _, bb in ipairs(self._covers) do
        bb:free()
    end
    self._covers = {}
    self._cache = {}
end

return Context
