--[[--
Phases "start" and "start-history" of the smoke test (tools/smoke-patch.lua): Hearth opening by
itself (milestone M9).

- "start": at start, and each time a book goes back to the file browser: with Home, with the
  file browser button of KOReader's own menu (koreader/frontend/apps/reader/modules/
  readermenu.lua:43-50), already on top as the browser shows, so it never flashes by, and kept
  as it is when the browser is laid out again; but not when the library asks for KOReader's
  folders, from which the browser's house button goes back to Hearth; nor with the setting
  off, when the house goes to the home folder again;
- "start-history": KOReader starts with its history over the browser, as with its "Start with"
  setting (koreader/reader.lua:294-295; tools/smoke-patch.lua does it), which must stay in
  sight.

Never shipped.
--]]

local Device = require("device")
local Event = require("ui/event")
local FileManager = require("apps/filemanager/filemanager")
local ReaderUI = require("apps/reader/readerui")
local UIManager = require("ui/uimanager")
local logger = require("logger")

local Screen = Device.screen

return function(h)
    local book = h.booksDir() .. "/the-garden-of-hours.epub"

    local function logTop(label)
        logger.info("Hearth smoke: on top " .. label .. ":", h.topName())
    end

    -- Hearth's modules load with the plugin, after this file.
    local function setStartAsHome(on)
        local store = require("hearth/core/store").open()
        store:setStartAsHome(on)
        store:flush()
    end

    -- Opening a book closes the file browser, and Hearth with it
    -- (koreader/frontend/apps/reader/readerui.lua:787-788).
    local function openBook()
        ReaderUI:showReader(book)
    end

    -- A tap on the house button of the file browser's title bar
    -- (koreader/frontend/apps/filemanager/filemanager.lua:128-131).
    local function tapHouse()
        h.tapAt(FileManager.instance.title_bar.left_button.dimen)
    end

    local start = {
        function()
            logTop("at start")
            -- The version of _meta.lua, copied into the plugin and shown by KOReader's plugin
            -- manager in the description (koreader/frontend/pluginloader.lua:254-257,467).
            local plugin = FileManager.instance.hearth
            logger.info(
                "Hearth smoke: version:",
                plugin.version,
                "in the description:",
                plugin.description:find(plugin.version, 1, true) and "yes" or "no"
            )
            h.shot("s1-start")
            openBook()
        end,
        function()
            logTop("in the book")
            UIManager:sendEvent(Event:new("Home"))
        end,
        function()
            logTop("after Home")
            openBook()
        end,
        function()
            -- What the file browser button of KOReader's menu does (readermenu.lua:47-50).
            local ui = ReaderUI.instance
            local file = ui.document.file
            ui:onClose()
            ui:showFileManager(file)
            -- Before anything is painted: the browser never shows on its own.
            logTop("right after the menu's file browser")
        end,
        function()
            logTop("after the menu's file browser")
            -- The browser laid out again with nothing turned, as its reinit does (koreader/
            -- frontend/apps/filemanager/filemanager.lua:789-803) and as other plugins ask for
            -- right after it shows: Hearth keeps its screen, without a second full flash.
            local home = h.hearth()
            local layout = home[1]
            FileManager.instance:handleEvent(Event:new("SetDimensions", Screen:getSize()))
            logger.info(
                "Hearth smoke: home screen after the browser laid out again:",
                home[1] == layout and "kept" or "rebuilt"
            )
            openBook()
        end,
        function()
            UIManager:sendEvent(Event:new("HearthLibrary"))
        end,
        function()
            logTop("after Library in the book")
            h.tapIcon("folder")
        end,
        function()
            logTop("after the library's folders")
            tapHouse()
        end,
        function()
            logTop("after the browser's house")
            setStartAsHome(false)
            openBook()
        end,
        function()
            UIManager:sendEvent(Event:new("Home"))
        end,
        function()
            logTop("after Home with it off")
            tapHouse()
        end,
        function()
            logTop("after the house with it off")
            setStartAsHome(true)
        end,
    }

    local start_history = {
        function()
            logTop("at start with the history")
            h.shot("s2-start-history")
        end,
    }

    return { start = start, ["start-history"] = start_history }
end
