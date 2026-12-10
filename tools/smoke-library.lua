--[[--
Phase "library" of the smoke test (tools/smoke-patch.lua loads it with the helpers it shares).
With the books of tools/smoke.sh, two of them read and favorites: opens the library from the
"Library" shortcut, turns a page, filters, sorts by title, shows the list, sets a book's status
and makes it a favorite through its sheet, opens KOReader's book information, searches (once
with nothing found, once by an author written without accents) and opens the book found.

Never shipped.
--]]

local BookList = require("ui/widget/booklist")
local Geom = require("ui/geometry")
local ReadCollection = require("readcollection")
local ReaderUI = require("apps/reader/readerui")
local UIManager = require("ui/uimanager")
local logger = require("logger")

-- First by title among the sample books, never read and not a favorite.
local HELD_BOOK = "a-house-of-paper-birds.epub"

return function(h)
    -- Patches load before plugins (koreader/reader.lua:157), so Hearth's modules are required
    -- only once the steps run.
    local function translate(msgid)
        return require("hearth/core/i18n").gettext(msgid)
    end

    local function library()
        local top = UIManager:getTopmostVisibleWidget()
        return top and top.name == "hearth_library" and top or nil
    end

    -- "16 of 16 books, page 1 of 2, grid all recent sheet=none", plus the search if any.
    local function logLibrary(label)
        local lib = library()
        if not lib then
            logger.info("Hearth smoke: library " .. label .. ": not on top")
            return
        end
        local settings = lib.store:library()
        local sheet = lib.sheet and lib.sheet.kind or "none"
        if lib.sheet and lib.sheet.book then
            sheet = sheet .. " " .. lib.sheet.book.file:match("[^/]+$")
        end
        logger.info(
            string.format(
                "Hearth smoke: library %s: %d of %d books, page %d of %d, %s %s %s sheet=%s%s",
                label,
                #lib.list,
                #lib.books,
                lib.page,
                lib.pages,
                settings.mode,
                settings.filter,
                settings.sort,
                sheet,
                lib.search and (" search=" .. lib.search) or ""
            )
        )
    end

    -- Taps the round button whose icon is assets/icons/<name>.svg.
    local function tapIcon(name)
        local function walk(widget, tap_area)
            if type(widget) ~= "table" then
                return nil
            end
            if widget.ges_events and widget.ges_events.TapArea then
                tap_area = widget
            end
            if type(widget.file) == "string" and widget.file:match("/" .. name .. "%.svg$") then
                return tap_area and tap_area.dimen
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
            h.tapAt(target)
        end
    end

    -- Searches the library through its text input.
    local function search(words)
        tapIcon("search")
        UIManager:nextTick(function()
            local dialog = h.lastDialog()
            logger.info("Hearth smoke: text input open:", dialog and "yes" or "no")
            dialog:setInputText(words)
            h.pressDialogButton(dialog, translate("Search"))
        end)
    end

    local function heldFile()
        return h.booksDir() .. "/" .. HELD_BOOK
    end

    return {
        h.open,
        function()
            h.tapButton("Library")
        end,
        function()
            logger.info("Hearth smoke: on top after Library:", h.topName())
            logLibrary("after opening")
            h.shot("l1-covers")
            h.swipe("west")
        end,
        function()
            logLibrary("after swipe west")
            h.shot("l2-page-2")
            h.tapButton("Reading")
        end,
        function()
            logLibrary("after Reading")
            h.shot("l3-reading")
            h.tapButton("All")
        end,
        function()
            h.tapButton("Recent") -- the sort button shows the order chosen
        end,
        function()
            logLibrary("after the sort button")
            h.shot("l4-sort-sheet")
            h.tapButton("Title")
        end,
        function()
            logLibrary("after Title")
            h.shot("l5-by-title")
            tapIcon("list")
        end,
        function()
            logLibrary("after the list button")
            h.shot("l6-list")
            local lib = library()
            local hit, origin = lib._hits[1], lib._shelf_origin
            h.gesture {
                ges = "hold",
                pos = Geom:new {
                    x = origin.x + hit.x + hit.w / 2,
                    y = origin.y + hit.y + hit.h / 2,
                    w = 0,
                    h = 0,
                },
            }
        end,
        function()
            logLibrary("after the long press")
            h.shot("l7-book-sheet")
            h.tapButton("On hold")
        end,
        function()
            -- koreader/frontend/ui/widget/booklist.lua:360
            logger.info(
                "Hearth smoke: status saved by KOReader:",
                BookList.getBookStatus(heldFile())
            )
            h.tapButton("Add to favorites")
        end,
        function()
            -- koreader/frontend/readcollection.lua:108
            local favorite = ReadCollection:isFileInCollection(
                heldFile(),
                ReadCollection.default_collection_name
            )
            logger.info("Hearth smoke: favorite saved:", tostring(favorite))
            h.shot("l8-on-hold-and-favorite")
            h.tapButton("Book information")
        end,
        function()
            local top = UIManager:getTopmostVisibleWidget()
            logger.info("Hearth smoke: book information over the library:", top ~= library())
            h.shot("l9-book-information")
            UIManager:close(top)
        end,
        function()
            logLibrary("after closing the book information")
            search("zzzz")
        end,
        function()
            logLibrary("after searching zzzz")
            h.shot("l10-nothing-found")
            h.tapButton("Clear the search")
        end,
        function()
            logLibrary("after Clear the search")
            search("rios")
        end,
        function()
            logLibrary("after searching rios")
            h.shot("l11-found")
            h.tapText("The Garden of Hours")
        end,
        function()
            logger.info("Hearth smoke: on top after tapping the book:", h.topName())
            local file = ReaderUI.instance
                and ReaderUI.instance.document
                and ReaderUI.instance.document.file
            logger.info(
                "Hearth smoke: book in the reader:",
                file and file:match("[^/]+$") or "none"
            )
            h.leaveReader()
        end,
        function()
            logger.info("Hearth smoke: on top after closing:", h.topName())
        end,
    }
end
