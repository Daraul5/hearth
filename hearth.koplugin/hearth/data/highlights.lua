--[[--
The highlight of the day: one of the passages highlighted in the recent books, a different one
each day and the same all day long. Read from the books' settings without opening them (rule
E3), as KOReader saves annotations there (koreader/frontend/apps/reader/modules/
readerannotation.lua:66-82,249-253). Also remembers which highlight to go to once a book opens.
--]]

local BookList = require("ui/widget/booklist")
local ReadHistory = require("readhistory")
local util = require("util")
local Books = require("hearth/data/books")
local ReadingDays = require("hearth/core/reading_days")

local Highlights = {}

-- Books of the history looked at, newest first: enough variety, and a bounded cost.
local RECENT_BOOKS = 30

-- The highlight to go to when its book has opened (see Highlights.takePending).
local pending = nil

-- Recent books that have annotations, as KOReader's book info keeps it
-- (koreader/frontend/ui/widget/booklist.lua:302-307, apps/reader/readerui.lua:981-983).
local function candidates()
    local files = {}
    for _, item in ipairs(ReadHistory.hist) do
        if #files >= RECENT_BOOKS then
            break
        end
        if not item.dim and BookList.getBookInfo(item.file).has_annotations then
            files[#files + 1] = item.file
        end
    end
    return files
end

-- Highlights of a book with some text: bookmarks have no drawer (readerannotation.lua:69).
local function highlightsOf(file)
    local list = {}
    for _, item in ipairs(BookList.getDocSettings(file):readSetting("annotations") or {}) do
        if item.drawer and type(item.text) == "string" then
            local text = util.cleanupSelectedText(item.text):gsub("\n", " ")
            if text ~= "" then
                list[#list + 1] = {
                    text = text,
                    chapter = item.chapter,
                    page = item.page,
                    pos0 = item.pos0,
                }
            end
        end
    end
    return list
end

--- Today's highlight, or nil when no recent book has one.
---@param ui table the file browser or the reader
---@param now integer seconds
---@return table|nil highlight: file, title, authors, text, chapter, page, pos0
function Highlights.ofTheDay(ui, now)
    local files = candidates()
    local day = ReadingDays.number(now)
    for i = 0, #files - 1 do
        local file = files[(day + i) % #files + 1]
        local list = highlightsOf(file)
        if #list > 0 then
            local chosen = list[math.floor(day / #files) % #list + 1]
            local props = Books.props(ui, file)
            chosen.file, chosen.title, chosen.authors = file, props.title, props.authors
            return chosen
        end
    end
    return nil
end

--- Remembers a highlight to go to once its book has opened in the reader.
---@param highlight table
function Highlights.goToWhenOpen(highlight)
    pending = highlight
end

--- The highlight to go to in the book just opened, if any; it is then forgotten.
---@param file string
---@return table|nil
function Highlights.takePending(file)
    local highlight = pending
    pending = nil
    if highlight and highlight.file == file then
        return highlight
    end
    return nil
end

return Highlights
