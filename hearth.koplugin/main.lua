--[[--
Hearth: a cozy home screen for KOReader.

Entry point. Registers the main menu entry and the "hearth_show" Dispatcher action, and opens
or closes the home screen.

@module koplugin.Hearth
--]]

local Dispatcher = require("dispatcher")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local logger = require("logger")
local HomeScreen = require("hearth/ui/home_screen")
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
end

function Hearth:addToMainMenu(menu_items)
    menu_items.hearth = {
        text = _("Hearth"),
        sorting_hint = "tools",
        callback = function()
            self:onHearthShow()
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
        on_close = function()
            self._home = nil
        end,
    }
    Refresh.open(self._home)
    return true
end

--- KOReader saves its settings: on close, before sleep and on exit
--- (koreader/frontend/ui/uimanager.lua:1683, device/generic/device.lua:1095).
function Hearth:onFlushSettings()
    Store.flushIfOpen()
end

--- The file browser or the reader is closing: take the home screen with it.
function Hearth:onCloseWidget()
    if self._home then
        self._home:onClose()
    end
end

return Hearth
