--[[--
What the book widgets show: the current book, recent books and favorites.

Never opens a document (rule E3): titles come from KOReader's book info without opening
(koreader/frontend/apps/filemanager/filemanagerbookinfo.lua:320, no_open_document), progress
from its cached book info (koreader/frontend/ui/widget/booklist.lua:331), and covers only from
CoverBrowser's cache. A book without a cached cover gets a typographic one.
--]]

local BookList = require("ui/widget/booklist")
local ReadCollection = require("readcollection")
local ReadHistory = require("readhistory")
local Compat = require("hearth/core/compat")

local Books = {}

local function fileName(file)
    return (file:match("([^/]+)$") or file):gsub("%.[^.]+$", "")
end

--- Cached cover of a book, or nil. The blitbuffer is new for each call
--- (plugins/coverbrowser.koplugin/bookinfomanager.lua:325): the caller frees it.
---@param file string
---@return table|nil blitbuffer
function Books.cover(file)
    local cache = Compat.coverCache()
    if not cache then
        return nil
    end
    local info = cache:getBookInfo(file, true)
    if info and info.has_cover and not info.ignore_cover and info.cover_bb then
        return info.cover_bb
    end
    if info and info.cover_bb then
        info.cover_bb:free()
    end
    return nil
end

--- Title, authors and pages of a book, without opening it.
---@param ui table the file browser or the reader
---@param file string
---@return table props: title, authors, pages
function Books.props(ui, file)
    local props = ui.bookinfo and ui.bookinfo:getDocProps(file, nil, true) or {}
    return {
        title = props.display_title or fileName(file),
        authors = props.authors,
        pages = props.pages,
    }
end

--- Everything a widget shows about one book.
---@param ui table the file browser or the reader
---@param file string
---@param with_cover boolean
---@return table book: file, title, authors, percent (0-1 or nil), pages, status, cover_bb
function Books.describe(ui, file, with_cover)
    local props = Books.props(ui, file)
    local info = BookList.getBookInfo(file) or {}
    return {
        file = file,
        title = props.title,
        authors = props.authors,
        percent = info.percent_finished,
        pages = info.pages or props.pages,
        status = info.status,
        cover_bb = with_cover and Books.cover(file) or nil,
    }
end

-- Files of the reading history that still exist, newest first
-- (koreader/frontend/readhistory.lua:16).
local function historyFiles()
    local files = {}
    for _, item in ipairs(ReadHistory.hist) do
        if not item.dim then
            files[#files + 1] = item.file
        end
    end
    return files
end

--- The book open in the reader, or else the last one read; nil when there is none.
---@param ui table
---@return string|nil file
function Books.currentFile(ui)
    if ui.document and ui.document.file then
        return ui.document.file
    end
    return historyFiles()[1]
end

--- Recently read books, newest first, leaving out `skip_file`.
---@param ui table
---@param count integer
---@param skip_file string|nil
---@return table[] books
function Books.recent(ui, count, skip_file)
    local books = {}
    for _, file in ipairs(historyFiles()) do
        if #books >= count then
            break
        end
        if file ~= skip_file then
            books[#books + 1] = Books.describe(ui, file, true)
        end
    end
    return books
end

--- Files of the favorites collection, in the user's order
--- (koreader/frontend/readcollection.lua:17).
---@return string[]
function Books.favoriteFiles()
    local items = {}
    local favorites = ReadCollection.coll
        and ReadCollection.coll[ReadCollection.default_collection_name]
    for _, item in pairs(favorites or {}) do
        items[#items + 1] = item
    end
    table.sort(items, function(a, b)
        return (a.order or 0) < (b.order or 0)
    end)
    local files = {}
    for i, item in ipairs(items) do
        files[i] = item.file
    end
    return files
end

return Books
