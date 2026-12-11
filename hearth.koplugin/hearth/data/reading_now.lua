--[[--
The book open in the reader, for the top menu (milestone M8): title, author, chapter, page,
what is left of the chapter and its reading time, today's reading and the streak. Read each
time the menu opens. The document is already open: nothing else is opened (rule E3).
--]]

local Books = require("hearth/data/books")
local Compat = require("hearth/core/compat")
local Stats = require("hearth/data/stats")

local ReadingNow = {}

--- What the menu shows about the open book, or nil without one (rule E4).
---@param ui table the reader
---@return table|nil book: file, title, authors, chapter, page, pages, percent, left,
--- left_in_chapter, left_time, today_minutes, streak
function ReadingNow.read(ui)
    local doc = ui.document
    if not doc then
        return nil
    end
    local props = ui.doc_props or {}
    -- koreader/frontend/apps/reader/readerui.lua:495,1000
    local page = ui:getCurrentPage()
    local pages = doc:getPageCount()
    -- As KOReader's status bar counts them: to the next chapter, or to the end of the book in
    -- the last one (koreader/frontend/apps/reader/modules/readerfooter.lua:332,
    -- readertoc.lua:445,714, document/document.lua:234).
    local toc = ui.toc
    local chapter = toc and toc:getTocTitleByPage(page) or ""
    local in_chapter = toc and toc:getChapterPagesLeft(page, true)
    local left = in_chapter or doc:getTotalPagesLeft(page)
    -- Nil while the Statistics plugin has no average yet, or is off
    -- (plugins/statistics.koplugin/main.lua:3025).
    local statistics = ui.statistics
    local left_time = statistics and statistics.getTimeForPages and statistics:getTimeForPages(left)
    Compat.saveReadingStats(ui)
    local stats = Stats.load(os.time())
    return {
        file = doc.file,
        title = props.display_title or Books.props(ui, doc.file).title,
        authors = props.authors,
        chapter = chapter ~= "" and chapter or nil,
        page = page,
        pages = pages,
        percent = pages > 0 and page / pages or 0,
        left = left,
        left_in_chapter = in_chapter ~= nil,
        left_time = left_time,
        today_minutes = stats and math.floor(stats.today_seconds / 60) or nil,
        streak = stats and stats.current_streak or nil,
    }
end

--- The open book's cover: CoverBrowser's cached one, or else the document's own
--- (koreader/frontend/apps/filemanager/filemanagerbookinfo.lua:461). Nil without one. The
--- caller frees it.
---@param ui table the reader
---@return table|nil blitbuffer
function ReadingNow.cover(ui)
    local doc = ui.document
    if not doc then
        return nil
    end
    return Books.cover(doc.file) or ui.bookinfo and ui.bookinfo:getCoverImage(doc) or nil
end

return ReadingNow
