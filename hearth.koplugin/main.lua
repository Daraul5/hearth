--[[--
Hearth: a cozy home screen for KOReader.

Entry point. Registers the main menu entries and the "hearth_show", "hearth_library" and
"hearth_favorites" Dispatcher actions, and opens or closes the home screen and the library. In
the reader (milestone M8), Hearth's top menu takes the place of KOReader's, unless turned off.

@module koplugin.Hearth
--]]

local Dispatcher = require("dispatcher")
local Event = require("ui/event")
local UIManager = require("ui/uimanager")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local filemanagerutil = require("apps/filemanager/filemanagerutil")
local logger = require("logger")
local Compat = require("hearth/core/compat")
local Highlights = require("hearth/data/highlights")
local HomeScreen = require("hearth/ui/home_screen")
local LibraryScreen = require("hearth/ui/library_screen")
local QuickMenu = require("hearth/ui/quick_menu")
local ReadingNow = require("hearth/data/reading_now")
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
        sub_item_table = {
            {
                text = _("Open Hearth"),
                callback = function()
                    self:onHearthShow()
                end,
            },
            {
                text = _("Hearth library"),
                callback = function()
                    self:onHearthLibrary()
                end,
            },
            {
                text = _("Hearth top menu in books"),
                help_text = _("A tap or a swipe down at the top of a book opens Hearth's menu.")
                    .. " "
                    .. _(
                        "Its “KOReader menu” button opens KOReader's own, as it does when off."
                    ),
                checked_func = function()
                    return Store.open():readerMenu()
                end,
                callback = function()
                    local store = Store.open()
                    store:setReaderMenu(not store:readerMenu())
                    self:applyReaderMenu()
                end,
            },
        },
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
    self:applyReaderMenu()
end

--- In the reader: Hearth's top menu in place of KOReader's, or KOReader's again when turned off
--- (hearth/core/compat.lua takeOverReaderMenu). Nothing in the file browser.
function Hearth:applyReaderMenu()
    if not self.ui.document then
        return
    end
    if Store.open():readerMenu() then
        Compat.takeOverReaderMenu(self.ui, function()
            self:showReaderMenu()
        end)
    else
        Compat.giveBackReaderMenu(self.ui)
    end
end

--- Hearth's top menu over the book (hearth/ui/quick_menu.lua). The cover is read the first
--- time and kept while the book is open.
function Hearth:showReaderMenu()
    local book = not self._menu and ReadingNow.read(self.ui)
    if not book then
        return
    end
    if self._cover == nil then
        self._cover = ReadingNow.cover(self.ui) or false
    end
    book.cover_bb = self._cover or nil
    self._menu = QuickMenu.open {
        ui = self.ui,
        book = book,
        on_exit_book = function()
            self:exitBook()
        end,
        on_close = function()
            self._menu = nil
        end,
    }
    logger.dbg("Hearth: top menu open in the reader")
end

--- "Exit book": KOReader closes the book and shows its file browser
--- (koreader/frontend/apps/reader/readerui.lua:929-934), over which Hearth opens on the next
--- tick, as its "Open Hearth" action does (the event reaches the window on top,
--- uimanager.lua:884).
function Hearth:exitBook()
    self.ui:handleEvent(Event:new("Home"))
    UIManager:nextTick(function()
        UIManager:sendEvent(Event:new("HearthShow"))
    end)
end

--- The screen turned or changed size (koreader/frontend/apps/filemanager/filemanager.lua:803,
--- apps/reader/modules/readerview.lua:915): the home screen is laid out again. Not consumed.
function Hearth:onSetDimensions()
    if self._home then
        self._home:resize()
    end
end

--- KOReader saves its settings: on close, before sleep and on exit
--- (koreader/frontend/ui/uimanager.lua:1683, device/generic/device.lua:1095).
function Hearth:onFlushSettings()
    Store.flushIfOpen()
end

--- The file browser or the reader is closing: take the home screen with it, and free the
--- book's cover.
function Hearth:onCloseWidget()
    if self._menu then
        self._menu:onClose()
    end
    if self._cover then
        self._cover:free()
        self._cover = nil
    end
    if self._library then
        self._library:onClose()
    end
    if self._home then
        self._home:onClose()
    end
end

return Hearth
