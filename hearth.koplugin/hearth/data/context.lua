--[[--
What widgets get in `ctx` (rule D2): data loaded once per opening of the home screen, on first
use, plus the actions a widget may ask for.

Covers are blitbuffers that only the context frees, when the home screen closes.
--]]

local Books = require("hearth/data/books")
local DeviceData = require("hearth/data/device")

local Context = {}
Context.__index = Context

--- A new context.
---@param ui table the file browser or the reader that opened Hearth
---@param actions table functions widgets may call: openBook(file), runAction(id), close()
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

--- Frees the covers. The context must not be used afterwards.
function Context:free()
    for _, bb in ipairs(self._covers) do
        bb:free()
    end
    self._covers = {}
    self._cache = {}
end

return Context
