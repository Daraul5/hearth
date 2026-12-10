--[[--
The "stats" phase of the smoke test (milestone M6), loaded by tools/smoke-patch.lua with the
helpers it shares. Also gives the gallery phase its sample reading days.

- `seed()` writes sample reading days into the Statistics plugin's database of the throwaway
  profile, through the plugin's own tables (plugins/statistics.koplugin/main.lua:405-420): a
  streak of four days up to today, a gap, and seven days before it;
- `compare()` logs Hearth's numbers next to the ones the plugin computes itself
  (main.lua:1452,2144), which must match;
- `finish()` marks three books of the library as finished without opening them, two this year
  with KOReader's own saving and one last year: the yearly goal must count two;
- the steps tap each stats widget (KOReader's views open), change the yearly goal from the
  edit mode, write a quick note, change the kitten's phrase, and open the highlight of the day,
  which must open its book at the highlight.

Never shipped.
--]]

local BookList = require("ui/widget/booklist")
local DataStorage = require("datastorage")
local DocSettings = require("docsettings")
local FileManager = require("apps/filemanager/filemanager")
local ReaderUI = require("apps/reader/readerui")
local SQ3 = require("lua-ljsqlite3/init")
local UIManager = require("ui/uimanager")
local filemanagerutil = require("apps/filemanager/filemanagerutil")
local logger = require("logger")

-- Days before today with reading, and how many pages of 90 s each (below the plugin's 120 s cap).
local DAYS = {
    { 0, 4 },
    { -1, 6 },
    { -2, 3 },
    { -3, 5 },
    { -5, 2 },
    { -6, 4 },
    { -7, 3 },
    { -8, 5 },
    { -9, 2 },
    { -10, 3 },
    { -11, 4 },
}

local function seed()
    local conn = SQ3.open(DataStorage:getSettingsDir() .. "/statistics.sqlite3")
    conn:exec([[
        INSERT OR IGNORE INTO book (title, authors, notes, last_open, highlights, pages, series,
                                    language, md5, total_read_time, total_read_pages)
        VALUES ('Smoke reading days', 'Hearth', 0, 0, 0, 25, 'N/A', 'en', 'hearth-smoke', 0, 0);
    ]])
    local id = tonumber(conn:rowexec("SELECT id FROM book WHERE md5 = 'hearth-smoke';"))
    local now = os.time()
    local t = os.date("*t", now)
    local today_start = now - (t.hour * 3600 + t.min * 60 + t.sec)
    for _, day in ipairs(DAYS) do
        local base = day[1] == 0 and today_start
            or os.time { year = t.year, month = t.month, day = t.day + day[1], hour = 12 }
        for page = 1, day[2] do
            conn:exec(
                string.format(
                    "INSERT OR IGNORE INTO page_stat_data VALUES (%d, %d, %d, 90, 25);",
                    id,
                    page,
                    base + page * 60
                )
            )
        end
    end
    conn:close()
    logger.info("Hearth smoke: reading days written")
end

local function compare()
    local statistics = FileManager.instance and FileManager.instance.statistics
    local stats = require("hearth/data/stats").load(os.time())
    if not (statistics and stats) then
        logger.info("Hearth smoke: stats match the Statistics plugin: no plugin or no database")
        return
    end
    local duration, pages = statistics:getTodayBookStats()
    logger.info(
        string.format(
            "Hearth smoke: today: Hearth %d s %d pages, Statistics %d s %d pages",
            stats.today_seconds,
            stats.today_pages,
            duration,
            pages
        )
    )
    local same = stats.today_seconds == duration and stats.today_pages == pages
    -- Each entry: pages, seconds, day key (main.lua:2176-2183).
    for _, day in ipairs(statistics:getReadingProgressStats(7) or {}) do
        if day[3] and (stats.seconds[day[3]] or 0) ~= day[2] then
            logger.info("Hearth smoke: differs on", day[3], stats.seconds[day[3]], day[2])
            same = false
        end
    end
    logger.info("Hearth smoke: stats match the Statistics plugin:", same and "yes" or "no")
    logger.info("Hearth smoke: streak " .. stats.current_streak .. ", best " .. stats.best_streak)
end

-- Books of the library phase that were never opened, so they are not in the history.
local function finish()
    local books = os.getenv("HEARTH_SMOKE_BOOKS")
    for _, name in ipairs { "candles-in-the-attic", "ink-and-snowfall" } do
        local file = books .. "/" .. name .. ".epub"
        -- As the file browser's status buttons (koreader/frontend/apps/filemanager/
        -- filemanagerutil.lua:106-111,134-136): the summary gets today's date.
        filemanagerutil.saveSummary(file, { status = "complete" })
        BookList.setBookInfoCacheProperty(file, "status", "complete")
    end
    local old = books .. "/moss-on-the-old-wall.epub"
    local doc_settings = DocSettings:open(old)
    doc_settings:saveSetting("summary", {
        status = "complete",
        modified = string.format("%d-11-20", os.date("*t").year - 1),
    })
    doc_settings:flush()
    BookList.resetBookInfoCache(old)
    local count = require("hearth/data/library").finishedIn(os.date("*t").year)
    logger.info("Hearth smoke: finished this year:", count)
end

-- What is on top, for the views of KOReader that have no name.
local function kind(top)
    if not top then
        return "nothing"
    end
    if top.today_duration ~= nil then
        return "reading progress" -- plugins/statistics.koplugin/readerprogress.lua
    end
    if top.reader_statistics and top.start_day_of_week then
        return "calendar" -- plugins/statistics.koplugin/calendarview.lua:1097
    end
    if top.value_widget then
        return "number picker" -- koreader/frontend/ui/widget/spinwidget.lua:21
    end
    return top.name or "other"
end

return function(h)
    local function logTop(label)
        logger.info(
            "Hearth smoke: on top " .. label .. ":",
            kind(UIManager:getTopmostVisibleWidget())
        )
    end
    local function closeTop()
        UIManager:close(UIManager:getTopmostVisibleWidget())
    end
    local function widgetOf(widget_type)
        for _, widget in ipairs(h.currentView().widgets) do
            if widget.type == widget_type then
                return widget
            end
        end
        return { config = {} }
    end
    local _ = function(msgid)
        return require("hearth/core/i18n").gettext(msgid)
    end

    local steps = {
        function()
            seed()
            compare()
            finish()
            h.open()
        end,
        function()
            h.shot("s1-reading")
            -- Default view 1: "Reading today" at 3,5 and "Streak" at 1,5.
            h.pressCell("tap", 3, 5)
        end,
        function()
            logTop("after Reading today")
            h.shot("s2-reading-progress")
            closeTop()
        end,
        function()
            h.pressCell("tap", 1, 5)
        end,
        function()
            logTop("after Streak")
            h.shot("s3-calendar")
            closeTop()
        end,
        function()
            logTop("after closing the calendar")
            h.swipe("west")
        end,
        function()
            h.shot("s4-my-progress")
            -- Default view 2: "Yearly goal" at 1,3.
            h.pressCell("hold", 1, 3)
        end,
        function()
            h.shot("s5-goal-chosen")
            h.tapButton("Settings")
        end,
        function()
            local top = UIManager:getTopmostVisibleWidget()
            logTop("after Settings")
            if top and top.value_widget then
                top.value_widget.value = 12
                h.pressDialogButton(top, _("Save"))
            end
        end,
        function()
            logger.info("Hearth smoke: yearly goal:", widgetOf("yearly_goal").config.goal)
            h.shot("s6-goal-12")
            h.tapButton("Done")
        end,
        function()
            h.swipe("west")
        end,
        function()
            h.shot("s7-calm")
            -- Default view 3: the highlight at 1,1, the kitten at 1,4, the note at 3,4.
            h.pressCell("tap", 3, 4)
        end,
        function()
            local dialog = h.lastDialog()
            logger.info("Hearth smoke: note input open:", dialog and "yes" or "no")
            if dialog then
                dialog:setInputText("Buy jasmine tea")
                h.pressDialogButton(dialog, _("Save"))
            end
        end,
        function()
            logger.info("Hearth smoke: note:", widgetOf("quick_note").config.text)
            h.pressCell("tap", 1, 4)
        end,
        function()
            logger.info("Hearth smoke: phrase:", widgetOf("ornament").config.phrase)
            h.shot("s8-note-and-phrase")
            h.pressCell("tap", 1, 1)
        end,
        function()
            logger.info("Hearth smoke: on top after the highlight:", h.topName())
            local document = ReaderUI.instance and ReaderUI.instance.document
            local file = document and document.file
            logger.info(
                "Hearth smoke: book in the reader:",
                file and file:match("[^/]+$") or "none"
            )
            if document then
                local annotation = ReaderUI.instance.annotation.annotations[1]
                local target = annotation and document:getPageFromXPointer(annotation.page)
                logger.info(
                    "Hearth smoke: at the highlight:",
                    target == document:getCurrentPage() and "yes" or "no",
                    target,
                    document:getCurrentPage()
                )
            end
            h.shot("s9-at-the-highlight")
            h.leaveReader()
        end,
        function()
            logger.info("Hearth smoke: on top after closing:", h.topName())
        end,
    }
    return { seed = seed, steps = steps }
end
