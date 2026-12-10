--[[--
Hearth: a cozy home screen for KOReader.

Entry point. Registers the main menu entries and the "hearth_show", "hearth_library" and
"hearth_favorites" Dispatcher actions, and opens or closes the home screen and the library.

@module koplugin.Hearth
--]]

local Dispatcher = require("dispatcher")
local UIManager = require("ui/uimanager")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local filemanagerutil = require("apps/filemanager/filemanagerutil")
local logger = require("logger")
local Compat = require("hearth/core/compat")
local Highlights = require("hearth/data/highlights")
local HomeScreen = require("hearth/ui/home_screen")
local LibraryScreen = require("hearth/ui/library_screen")
local Refresh = require("hearth/core/refresh")
local Store = require("hearth/core/store")
local _ = require("hearth/core/i18n").gettext

local Hearth = WidgetContainer:extend {
    -- Overwritten by PluginLoader with the folder name (koreader/frontend/pluginloader.lua:249).
    name = "hearth",
    -- Load in the file browser too, not only with a document open (filemanager.lua:419).
    is_doc_only = false,
}

function Hearth:init()
    self:onDispatcherRegisterActions()
    self.ui.menu:registerToMainMenu(self)
end

function Hearth:onDispatcherRegisterActions()
    Dispatcher:registerAction("hearth_show", {
        category = "none",
        event = "HearthShow",
        title = _("Open Hearth"),
        general = true,
    })
    Dispatcher:registerAction("hearth_library", {
        category = "none",
        event = "HearthLibrary",
        title = _("Hearth library"),
        general = true,
    })
    Dispatcher:registerAction("hearth_favorites", {
        category = "none",
        event = "HearthFavorites",
        title = _("Hearth favorites"),
        general = true,
    })
end

function Hearth:addToMainMenu(menu_items)
    menu_items.hearth = {
        text = _("Hearth"),
        sorting_hint = "tools",
        callback = function()
            self:onHearthShow()
        end,
    }
    menu_items.hearth_library = {
        text = _("Hearth library"),
        sorting_hint = "tools",
        callback = function()
            self:onHearthLibrary()
        end,
    }
end

--- Shows the home screen, unless it is already open.
function Hearth:onHearthShow()
    if self._home then
        return true
    end
    logger.dbg("Hearth: opening the home screen")
    self._home = HomeScreen:new {
        store = Store.open(),
        ui = self.ui,
        open_library = function(filter)
            self:showLibrary(filter)
        end,
        on_close = function()
            self._home = nil
        end,
    }
    Refresh.open(self._home)
    return true
end

function Hearth:onHearthLibrary()
    return self:showLibrary()
end

--- Hearth's library with the "Favorites" filter, instead of KOReader's collection.
function Hearth:onHearthFavorites()
    return self:showLibrary("favorites")
end

--- Shows the library, over the home screen when it is open, unless it is already open. With a
--- filter, the library opens with it, and remembers it as when the reader chooses it.
---@param filter string|nil one of hearth/core/library_query.lua FILTERS
---@return boolean
function Hearth:showLibrary(filter)
    if self._library then
        return true
    end
    logger.dbg("Hearth: opening the library", filter or "")
    local store = Store.open()
    if filter then
        store:setLibrary("filter", filter)
    end
    self._library = LibraryScreen:new {
        store = store,
        ui = self.ui,
        actions = self:libraryActions(),
        on_close = function()
            self._library = nil
            -- The library repaints what is under it as it closes (hearth/core/refresh.lua).
            if self._home then
                self._home:booksChanged()
            end
        end,
    }
    Refresh.open(self._library)
    return true
end

--- What the library asks for, once it has closed.
---@return table
function Hearth:libraryActions()
    local function closeHome()
        if self._home then
            self._home:onClose()
        end
    end
    return {
        --- Opens a book where it was left; in the reader, the open book shows again
        --- (koreader/frontend/apps/filemanager/filemanagerutil.lua:442).
        openBook = function(file)
            closeHome()
            filemanagerutil.openFile(self.ui, file)
        end,
        --- KOReader's file browser, closing the book if one is open.
        folders = function()
            closeHome()
            if self.ui.document then
                Dispatcher:execute { filemanager = true }
            end
        end,
        --- Back to Hearth's home screen: under the library, or opened now.
        home = function()
            self:onHearthShow()
        end,
    }
end

--- A book opened from the highlight of the day (hearth/ui/widget_actions.lua): once the reader is
--- ready, go to the highlight. On the next tick, after the reader has restored the place where
--- the book was left (koreader/frontend/apps/reader/readerui.lua:517).
function Hearth:onReaderReady()
    local document = self.ui.document
    local highlight = document and Highlights.takePending(document.file)
    if highlight then
        UIManager:nextTick(function()
            Compat.goToHighlight(self.ui, highlight.page, highlight.pos0)
        end)
    end
end

--- KOReader saves its settings: on close, before sleep and on exit
--- (koreader/frontend/ui/uimanager.lua:1683, device/generic/device.lua:1095).
function Hearth:onFlushSettings()
    Store.flushIfOpen()
end

--- The file browser or the reader is closing: take the home screen with it.
function Hearth:onCloseWidget()
    if self._library then
        self._library:onClose()
    end
    if self._home then
        self._home:onClose()
    end
end

return Hearth
