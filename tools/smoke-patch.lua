--[[--
Smoke test for desktop KOReader. tools/smoke.sh copies it into a throwaway profile as
patches/2-hearth-smoke.lua ("2" = after UIManager is ready, koreader/frontend/userpatch.lua:13)
and runs KOReader once per phase, with the same profile:

- phase "first": opens Hearth with nothing read yet, then reads two sample books
  (tools/sample-epub.py), marks them as favorites, and opens Hearth the way a gesture would,
  swipes through the views, taps a page dot and closes Hearth, logging the view on screen and
  taking a screenshot at each step;
- phase "restart": opens Hearth again, to check that it remembers the last view, goes back to
  the first view and taps "Continue reading", which must open the last book in the reader;
- phase "gallery": with tools/smoke-gallery.lua as settings, a screenshot of each view, where
  every widget written so far appears at its smallest and largest sizes;
- phases "edit" and "edit-restart": the edit mode, a new view with a 3×4 widget, a restart,
  renaming and deleting the view (tools/smoke-edit.lua);
- phase "library": the library, with more sample books (tools/smoke-library.lua);
- phase "stats": the stats and inspiration widgets against the Statistics plugin, the goal
  sheet of the edit mode, the note, the ornament and the highlight of the day
  (tools/smoke-stats.lua). The first phase leaves a highlight in the last book, and the
  gallery phase writes the sample reading days;
- phase "refine": the editors of milestone M7, the shortcuts, an action button running a
  plugin's action, the ornament's figure and phrases, and the yearly goal's sheet from a tap
  (tools/smoke-refine.lua);
- phase "plugins": the reader's own plugins, from a shortcut and a "Plugin" widget
  (tools/smoke-plugins.lua);
- phase "menu": the top menu of milestone M8, at home and in the reader, and the wallpapers
  (tools/smoke-menu.lua);
- phases "start" and "start-history": Hearth opening by itself at start and after a book
  (milestone M9, tools/smoke-start.lua).

Hearth opens by itself over every new file browser. The other phases expect KOReader's browser
under their steps, so this patch turns that off before KOReader shows it, and the "start" phases
turn it on.

Never shipped.
--]]

local Device = require("device")
local Event = require("ui/event")
local FileManager = require("apps/filemanager/filemanager")
local Geom = require("ui/geometry")
local InputDialog = require("ui/widget/inputdialog")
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

-- The patch runs before KOReader loads its plugins (koreader/reader.lua:190), so Hearth's folder
-- goes into the module path here; the plugin later gets the same, already loaded, store.
do
    package.path = os.getenv("KO_HOME") .. "/plugins/hearth.koplugin/?.lua;" .. package.path
    local store = require("hearth/core/store").open()
    store:setStartAsHome(phase:find("^start") ~= nil)
    store:flush()
end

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

-- A highlight at the place on screen, as KOReader saves one
-- (koreader/frontend/apps/reader/modules/readerhighlight.lua:2245-2248); its text comes from the
-- sample book's first page (tools/sample-epub.py).
local function addHighlight()
    local ui = ReaderUI.instance
    local xp = ui.document:getXPointer()
    local item = {
        page = xp,
        pos0 = xp,
        pos1 = xp,
        drawer = "lighten",
        chapter = "Chapter 1",
        text = "The kettle sang on the stove while the rain kept time against the window.",
    }
    local index = ui.annotation:addItem(item)
    ui:handleEvent(
        Event:new("AnnotationsModified", { item, nb_highlights_added = 1, index_modified = index })
    )
    logger.info("Hearth smoke: highlight added on page", ui.document:getCurrentPage())
end

-- Painted tap area around the `nth` text `label` (default the first), found in the widget tree
-- of `root`: a Hearth TapArea (hearth/ui/components/tap_area.lua) or a KOReader Button
-- (koreader/frontend/ui/widget/button.lua:247). Both learn their position when painted.
local function findTapTarget(root, label, nth)
    local seen = 0
    local function walk(widget, tap_area)
        if type(widget) ~= "table" then
            return nil
        end
        local events = widget.ges_events
        if events and (events.TapArea or events.TapSelectButton) then
            tap_area = widget
        end
        if widget.text == label and tap_area then
            seen = seen + 1
            if seen == (nth or 1) then
                return tap_area.dimen
            end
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

-- The last button tapped, to tap the same place again.
local last_target = nil

-- The last text input shown: with its virtual keyboard on top, it is not the topmost widget,
-- and taps go to the keyboard first (koreader/frontend/ui/uimanager.lua:884), so the test
-- holds on to it and presses its buttons directly.
local last_dialog = nil
local showKeyboard = InputDialog.onShowKeyboard
function InputDialog:onShowKeyboard(...)
    last_dialog = self
    return showKeyboard(self, ...)
end

-- Runs the callback of the KOReader Button labeled `label` inside `root`
-- (koreader/frontend/ui/widget/button.lua:450).
local function pressDialogButton(root, label)
    local function walk(widget)
        if type(widget) ~= "table" then
            return nil
        end
        if widget.text == label and widget.callback then
            return widget
        end
        for _, child in ipairs(widget) do
            local found = walk(child)
            if found then
                return found
            end
        end
        return nil
    end
    local button = walk(root)
    logger.info("Hearth smoke: dialog button found: " .. label .. ":", button and "yes" or "no")
    if button then
        button.callback()
    end
end

local function tapAt(target)
    local pos = Geom:new { x = target.x + target.w / 2, y = target.y + target.h / 2, w = 0, h = 0 }
    gesture { ges = "tap", pos = pos }
end

-- Taps the button whose text is `label`, as shown on screen.
local function tapText(label, nth, name)
    local target = findTapTarget(UIManager:getTopmostVisibleWidget(), label, nth)
    logger.info("Hearth smoke: button found: " .. (name or label) .. ":", target and "yes" or "no")
    if target then
        last_target = target:copy()
        tapAt(target)
    end
end

-- Taps the Hearth button labeled `msgid` (in English; translated as the UI shows it); the
-- `nth` one when several share it, like the − and + of the edit mode.
local function tapButton(msgid, nth)
    tapText(require("hearth/core/i18n").gettext(msgid), nth, msgid)
end

-- Hearth's home screen, when it is on top.
local function hearth()
    local top = UIManager:getTopmostVisibleWidget()
    return top and top.name == "hearth_home" and top or nil
end

-- The view on screen.
local function currentView()
    local store = hearth().store
    return store:views()[store:currentIndex()]
end

-- A press of kind "tap" or "hold" on the center of cell (x, y) of the view on screen.
local function pressCell(kind, x, y)
    local Grid = require("hearth/core/grid")
    local Tokens = require("hearth/theme/tokens")
    local cell = { x = x, y = y, w = 1, h = 1 }
    local rect =
        Grid.pixelRect(hearth():gridArea(), currentView(), cell, Tokens.px(Tokens.size.gap))
    gesture { ges = kind, pos = Geom:new { x = rect.x + rect.w / 2, y = rect.y + rect.h / 2 } }
end

-- Logs how many views there are, the widgets of the one on screen ("type x,y wxh") and its
-- name: "4 views: current_book 2,3 3x4 (View 4)".
local function logWidgets(label)
    local view = currentView()
    local parts = {}
    for i, widget in ipairs(view.widgets) do
        parts[i] =
            string.format("%s %d,%d %dx%d", widget.type, widget.x, widget.y, widget.w, widget.h)
    end
    logger.info(
        "Hearth smoke: widgets "
            .. label
            .. ": "
            .. #hearth().store:views()
            .. " views: "
            .. table.concat(parts, "; ")
            .. " ("
            .. view.name
            .. ")"
    )
end

-- Logs the state of the edit mode: chosen widget, moving, open sheet; or "off".
local function logEdit(label)
    local home = hearth()
    local edit = home and home._edit
    local state = edit
            and string.format(
                "%s moving=%s sheet=%s",
                edit.selected or "none",
                tostring(edit.moving),
                edit.sheet or "none"
            )
        or "off"
    local toast = home and home._toaster.text
    logger.info(
        "Hearth smoke: edit " .. label .. ":",
        state,
        "toast=" .. (toast and "shown" or "none")
    )
    if toast then
        logger.info("Hearth smoke: toast:", toast)
    end
end

-- Taps the `nth` tap area (default the first) around the icon assets/icons/<name>.svg of the
-- top widget: a round button, a row's button, a cell of the icon grid.
local function tapIcon(name, nth)
    -- Compared as plain text: a "-" in a Lua pattern repeats the letter before it.
    local suffix = "/" .. name .. ".svg"
    local seen = 0
    local function walk(widget, tap_area)
        if type(widget) ~= "table" then
            return nil
        end
        if widget.ges_events and widget.ges_events.TapArea then
            tap_area = widget
        end
        if type(widget.file) == "string" and widget.file:sub(-#suffix) == suffix then
            seen = seen + 1
            if seen == (nth or 1) then
                return tap_area and tap_area.dimen
            end
        end
        for _, child in ipairs(widget) do
            local found = walk(child, tap_area)
            if found then
                return found
            end
        end
        return nil
    end
    local target = walk(UIManager:getTopmostVisibleWidget(), nil)
    logger.info("Hearth smoke: icon found: " .. name .. ":", target and "yes" or "no")
    if target then
        tapAt(target)
    end
end

-- What every phase in its own file gets.
local helpers = {
    booksDir = function()
        return books_dir
    end,
    close = close,
    currentView = currentView,
    gesture = gesture,
    hearth = hearth,
    lastDialog = function()
        return last_dialog
    end,
    lastTarget = function()
        return last_target
    end,
    leaveReader = leaveReader,
    logEdit = logEdit,
    logView = logView,
    logWidgets = logWidgets,
    open = open,
    pressCell = pressCell,
    pressDialogButton = pressDialogButton,
    shot = shot,
    swipe = swipe,
    tapAt = tapAt,
    tapButton = tapButton,
    tapIcon = tapIcon,
    tapText = tapText,
    topName = topName,
}

-- The stats phase, and the reading days of the gallery, live in their own file.
local tools_dir = assert(os.getenv("HEARTH_SMOKE_TOOLS"), "HEARTH_SMOKE_TOOLS is not set")
local StatsSmoke = dofile(tools_dir .. "/smoke-stats.lua")(helpers)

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
            addHighlight()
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
        function()
            -- tools/smoke-stats.lua, loaded below: the stats widgets get some reading days.
            StatsSmoke.seed()
            open()
        end,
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
            swipe("west")
        end,
        function()
            shot("g6-stats-small")
            swipe("west")
        end,
        function()
            shot("g7-stats-large")
            swipe("west")
        end,
        function()
            shot("g8-inspiration")
            swipe("west")
        end,
        function()
            shot("g9-inspiration-mixed")
            swipe("west")
        end,
        function()
            shot("g10-inspiration-large")
            swipe("west")
        end,
        function()
            shot("g11-refined")
            close()
        end,
        function()
            logger.info("Hearth smoke: on top after closing:", topName())
        end,
    },
}

STEPS.stats = StatsSmoke.steps

-- The other phases live in their own files, given the helpers they share.
if phase:find("^edit") then
    STEPS[phase] = dofile(tools_dir .. "/smoke-edit.lua")(helpers)[phase]
elseif phase == "library" then
    STEPS.library = dofile(tools_dir .. "/smoke-library.lua")(helpers)
elseif phase == "refine" or phase == "plugins" or phase == "menu" then
    STEPS[phase] = dofile(tools_dir .. "/smoke-" .. phase .. ".lua")(helpers)
elseif phase:find("^start") then
    STEPS[phase] = dofile(tools_dir .. "/smoke-start.lua")(helpers)[phase]
end
if phase == "start-history" then
    -- What KOReader does when it starts with its history (koreader/reader.lua:294-295), which a
    -- folder given at start, as tools/smoke.sh gives, skips (reader.lua:248-251).
    local showFiles = FileManager.showFiles
    FileManager.showFiles = function(...)
        showFiles(...)
        FileManager.showFiles = showFiles
        FileManager.instance.history:onShowHist()
    end
end

local steps = assert(STEPS[phase], "unknown HEARTH_SMOKE_PHASE")

local function run(i)
    if i > #steps then
        logger.info("Hearth smoke: done")
        UIManager:quit()
        return
    end
    -- Opening a book takes longer than a swipe: one pace per phase, unless the step asks for
    -- more time.
    local wait = steps[i]()
    local quick = phase:find("^edit") or phase == "refine" or phase == "plugins" or phase == "menu"
    UIManager:scheduleIn(wait or (quick and 1.5 or 2.5), function()
        run(i + 1)
    end)
end

UIManager:scheduleIn(3, function()
    run(1)
end)
