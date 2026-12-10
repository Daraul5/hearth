--[[--
What a book's sheet shows beyond the library's book (milestone M7): its synopsis, series and
language from KOReader's book info without opening it (rule E3; koreader/frontend/apps/
filemanager/filemanagerbookinfo.lua:320, no_open_document); its file size; the reader's time
with it from the Statistics plugin's database, opened read-only (rule E2); and the review, the
same `summary.rating` and `summary.note` KOReader's book status keeps
(koreader/frontend/ui/widget/bookstatuswidget.lua:36-42).
--]]

local BookList = require("ui/widget/booklist")
local SQ3 = require("lua-ljsqlite3/init")
local lfs = require("libs/libkoreader-lfs")
local logger = require("logger")
local time = require("ui/time")
local util = require("util")
local BookFacts = require("hearth/core/book_facts")
local Compat = require("hearth/core/compat")

local BookDetails = {}

-- The book's time, days and last reading, as the plugin's own book view counts them
-- (plugins/statistics.koplugin/main.lua:1682-1716), for every entry the plugin keeps of the
-- book's file: it tells books apart by their partial md5 (main.lua:722-735,2737).
local STATS_SQL = [[
    SELECT sum(duration),
           count(DISTINCT strftime('%Y-%m-%d', start_time, 'unixepoch', 'localtime')),
           (SELECT max(last_open) FROM book WHERE md5 = ?1)
    FROM   page_stat
    WHERE  id_book IN (SELECT id FROM book WHERE md5 = ?1);
]]

-- The open document's settings when `file` is the book in the reader, so that what Hearth
-- writes is not undone when the reader saves them; else the book's own, once it has some.
local function settingsOf(ui, file)
    if ui.document and ui.document.file == file then
        return ui.doc_settings
    end
    if BookList.hasBookBeenOpened(file) then
        return BookList.getDocSettings(file)
    end
    return nil
end

local function trim(text)
    return type(text) == "string" and text:match("^%s*(.-)%s*$") or ""
end

-- Seconds, days and last reading of a book, or nil without any.
local function readingStats(ui, file, settings)
    local md5 = settings and settings:readSetting("partial_md5_checksum")
    local path = Compat.statisticsDatabase()
    if not md5 or not path then
        return nil
    end
    if ui.document and ui.document.file == file then
        Compat.saveReadingStats(ui)
    end
    local conn = SQ3.open(path, "ro")
    local stmt = conn:prepare(STATS_SQL)
    local row = stmt:reset():bind(md5):step()
    stmt:close()
    conn:close()
    local seconds = row and tonumber(row[1]) or 0
    if seconds <= 0 then
        return nil
    end
    return { seconds = seconds, days = tonumber(row[2]) or 0, last_open = tonumber(row[3]) }
end

--- Everything the sheet of a book shows besides the library's book.
---@param ui table the file browser or the reader
---@param file string
---@return table details: synopsis, series, language, size, format, stats (seconds, days,
--- last_open) or nil, rating (0-5), note, can_review
function BookDetails.load(ui, file)
    local start = time.now()
    local props = ui.bookinfo and ui.bookinfo:getDocProps(file, nil, true) or {}
    local synopsis = props.description and trim(util.htmlToPlainTextIfHtml(props.description))
    local series = type(props.series) == "string" and trim(props.series) or ""
    if series ~= "" and props.series_index then
        -- As KOReader writes it (filemanagerbookinfo.lua:1160).
        series = series .. " #" .. tostring(props.series_index)
    end
    local settings = settingsOf(ui, file)
    local summary = settings and settings:readSetting("summary") or {}
    local details = {
        synopsis = synopsis ~= "" and synopsis or nil,
        series = series ~= "" and series or nil,
        language = props.language,
        size = lfs.attributes(file, "size"),
        format = BookFacts.format(file),
        stats = readingStats(ui, file, settings),
        rating = BookFacts.stars(summary.rating),
        note = type(summary.note) == "string" and summary.note or nil,
        can_review = settings ~= nil,
    }
    logger.dbg("Hearth: book details read in", time.to_ms(time.since(start)), "ms")
    return details
end

--- Saves a book's review: its stars (0 for none) and its words (nil or "" for none). Only for a
--- book with settings of its own: KOReader's first opening resets a summary without a status
--- (koreader/frontend/apps/reader/readerui.lua:504-508). The status's date is left alone, so
--- that the yearly goal does not move (hearth/data/library.lua finishedIn).
---@param ui table the file browser or the reader
---@param file string
---@param rating integer
---@param note string|nil
---@return boolean saved
function BookDetails.saveReview(ui, file, rating, note)
    local settings = settingsOf(ui, file)
    if not settings then
        return false
    end
    local summary = settings:readSetting("summary") or {}
    summary.rating = rating > 0 and rating or nil
    summary.note = note ~= "" and note or nil
    settings:saveSetting("summary", summary)
    settings:flush()
    -- What the file browser shows (koreader/frontend/ui/widget/booklist.lua:312).
    BookList.setBookInfoCacheProperty(file, "rating", rating)
    return true
end

return BookDetails
