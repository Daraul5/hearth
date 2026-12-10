--[[--
Smoke test for desktop KOReader. tools/smoke.sh copies it into a throwaway profile as
patches/2-hearth-smoke.lua ("2" = after UIManager is ready, koreader/frontend/userpatch.lua:13)
and runs KOReader three times with the same profile:

- phase "first": opens Hearth with nothing read yet, then reads two sample books
  (tools/sample-epub.py), marks them as favorites, and opens Hearth the way a gesture would,
  swipes through the views, taps a page dot and closes Hearth, logging the view on screen and
  taking a screenshot at each step;
- phase "restart": opens Hearth again, to check that it remembers the last view, goes back to
  the first view and taps "Continue reading", which must open the last book in the reader;
- phase "gallery": with tools/smoke-gallery.lua as settings, a screenshot of each view, where
  every widget written so far appears at its smallest and largest sizes.

Never shipped.
--]]

local Device = require("device")
local Event = require("ui/event")
local FileManager = require("apps/filemanager/filemanager")
local Geom = require("ui/geometry")
local ReadCollection = require("readcollection")
local ReaderUI = require("apps/reader/readerui")
local UIManager = require("ui/uimanager")
local logger = require("logger")
local time = require("ui/time")

local shots_dir = assert(os.getenv("HEARTH_SMOKE_SHOTS"), "HEARTH_SMOKE_SHOTS is not set")
local phase = os.getenv("HEARTH_SMOKE_PHASE") or "first"
local books_dir = assert(os.getenv("HEARTH_SMOKE_BOOKS"), "HEARTH_SMOKE_BOOKS is not set")
-- Read first, so it ends up second in the history; the other one is the current book.
local OLDER_BOOK = books_dir .. "/letters-from-the-lighthouse.epub"
local LAST_BOOK = books_dir .. "/the-garden-of-hours.epub"
local Screen = Device.screen

local function shot(name)
    -- koreader/base/ffi/framebuffer.lua:566
    Device.screen:shot(shots_dir .. "/" .. name .. ".png")
    logger.info("Hearth smoke: screenshot", name)
end

-- koreader/frontend/ui/uimanager.lua:780
local function topName()
    local top = UIManager:getTopmostVisibleWidget()
    if top and top == FileManager.instance then
        return "filemanager"
    end
    if top and top == ReaderUI.instance then
        return "reader"
    end
    return top and (top.name or tostring(top)) or "nothing"
end

local function logView(label)
    local top = UIManager:getTopmostVisibleWidget()
    local view = top and top.store and top.store:currentIndex() or "none"
    logger.info("Hearth smoke: view " .. label .. ":", view)
end

-- A fresh profile shows one-time notices; an action goes to the top widget, so close them first.
local function closeNotices()
    for _ = 1, 5 do
        local top = UIManager:getTopmostVisibleWidget()
        if not top or top == FileManager.instance then
            return
        end
        logger.info("Hearth smoke: closing notice", top.name or tostring(top))
        UIManager:close(top)
    end
end

-- A gesture as the input layer delivers it (koreader/frontend/ui/uimanager.lua:53, then
-- InputContainer:onGesture, koreader/frontend/ui/widget/container/inputcontainer.lua:259).
local function gesture(ges)
    ges.time = time.now()
    UIManager:sendEvent(Event:new("Gesture", ges))
end

local function swipe(direction)
    local center = Geom:new { x = Screen:getWidth() / 2, y = Screen:getHeight() / 2, w = 0, h = 0 }
    gesture { ges = "swipe", direction = direction, distance = Screen:getWidth() / 3, pos = center }
end

-- The middle page dot sits at the center of the bottom band (hearth/ui/home_screen.lua).
local function tapMiddleDot()
    local Tokens = require("hearth/theme/tokens")
    local y = Screen:getHeight() - math.floor(Tokens.px(Tokens.size.bottom) / 2)
    gesture { ges = "tap", pos = Geom:new { x = Screen:getWidth() / 2, y = y, w = 0, h = 0 } }
end

local function open()
    closeNotices()
    -- Same delivery as a gesture bound to the action (koreader/frontend/dispatcher.lua:1523).
    UIManager:sendEvent(Event:new("HearthShow"))
end

local function close()
    -- Back key path: the top widget should be Hearth's home screen.
    UIManager:sendEvent(Event:new("Close"))
end

-- koreader/frontend/apps/reader/readerui.lua:616
local function readBook(file)
    closeNotices()
    ReaderUI:showReader(file)
end

-- Leaves the reader for the file browser (readerui.lua:929), after turning a few pages so that
-- the book has some progress (apps/reader/modules/readerrolling.lua:756).
local function leaveReader(page)
    if page then
        UIManager:sendEvent(Event:new("GotoPage", page))
    end
    UIManager:sendEvent(Event:new("Home"))
end

-- Center of the painted tap area around the text `label`, found in the widget tree of `root`.
-- TapArea (hearth/ui/components/tap_area.lua) learns its position when painted.
local function findTapTarget(root, label)
    local function walk(widget, tap_area)
        if type(widget) ~= "table" then
            return nil
        end
        if widget.ges_events and widget.ges_events.TapArea then
            tap_area = widget
        end
        if widget.text == label and tap_area then
            return tap_area.dimen
        end
        for _, child in ipairs(widget) do
            local found = walk(child, tap_area)
            if found then
                return found
            end
        end
        return nil
    end
    return walk(root, nil)
end

-- Taps the Hearth button labeled `msgid` (in English; translated as the UI shows it).
local function tapButton(msgid)
    local label = require("hearth/core/i18n").gettext(msgid)
    local target = findTapTarget(UIManager:getTopmostVisibleWidget(), label)
    logger.info("Hearth smoke: button found: " .. msgid .. ":", target and "yes" or "no")
    if target then
        local pos =
            Geom:new { x = target.x + target.w / 2, y = target.y + target.h / 2, w = 0, h = 0 }
        gesture { ges = "tap", pos = pos }
    end
end

local STEPS = {
    first = {
        function()
            closeNotices()
            shot("0-file-browser")
            open()
        end,
        function()
            shot("0-nothing-read-yet")
            close()
        end,
        function()
            readBook(OLDER_BOOK)
        end,
        function()
            leaveReader(2)
        end,
        function()
            readBook(LAST_BOOK)
        end,
        function()
            logger.info("Hearth smoke: on top while reading:", topName())
            leaveReader(4)
        end,
        function()
            -- koreader/frontend/readcollection.lua:149
            ReadCollection:addItem(OLDER_BOOK, ReadCollection.default_collection_name)
            ReadCollection:addItem(LAST_BOOK, ReadCollection.default_collection_name)
            ReadCollection:write() -- for the gallery phase, a new KOReader (readcollection.lua:73)
            open()
        end,
        function()
            logger.info("Hearth smoke: on top after the action:", topName())
            logView("after opening")
            shot("1-view-1")
            swipe("west")
        end,
        function()
            logView("after swipe west")
            shot("2-view-2")
            swipe("west")
        end,
        function()
            logView("after swipe west")
            shot("3-view-3")
            swipe("west")
        end,
        function()
            logView("after swipe west at the end")
            tapMiddleDot()
        end,
        function()
            logView("after tapping the middle dot")
            shot("4-view-2-by-dot")
            close()
        end,
        function()
            logger.info("Hearth smoke: on top after closing:", topName())
            shot("5-after-close")
        end,
    },
    restart = {
        open,
        function()
            logView("after opening")
            shot("6-after-restart")
            swipe("east")
        end,
        function()
            logView("after swipe east")
            shot("7-view-1-again")
            -- A shortcut runs its Dispatcher action over Hearth (hearth/ui/home_screen.lua).
            tapButton("History")
        end,
        function()
            logger.info("Hearth smoke: on top after history:", topName())
            shot("7-history-over-hearth")
            UIManager:close(UIManager:getTopmostVisibleWidget())
        end,
        function()
            logger.info("Hearth smoke: on top after closing history:", topName())
            tapButton("Continue reading")
        end,
        function()
            logger.info("Hearth smoke: on top after continue:", topName())
            local file = ReaderUI.instance
                and ReaderUI.instance.document
                and ReaderUI.instance.document.file
            logger.info(
                "Hearth smoke: book in the reader:",
                file and file:match("[^/]+$") or "none"
            )
            shot("8-continue-opens-the-book")
            leaveReader()
        end,
        function()
            logger.info("Hearth smoke: on top after closing:", topName())
        end,
    },
    gallery = {
        open,
        function()
            shot("g1-system")
            swipe("west")
        end,
        function()
            shot("g2-books-small")
            swipe("west")
        end,
        function()
            shot("g3-books-large")
            swipe("west")
        end,
        function()
            shot("g4-shelf")
            swipe("west")
        end,
        function()
            shot("g5-recent")
            close()
        end,
        function()
            logger.info("Hearth smoke: on top after closing:", topName())
        end,
    },
}

local steps = assert(STEPS[phase], "unknown HEARTH_SMOKE_PHASE")

local function run(i)
    if i > #steps then
        logger.info("Hearth smoke: done")
        UIManager:quit()
        return
    end
    steps[i]()
    -- Opening a book takes longer than a swipe; one pace for every step keeps it simple.
    UIManager:scheduleIn(2.5, function()
        run(i + 1)
    end)
end

UIManager:scheduleIn(3, function()
    run(1)
end)
