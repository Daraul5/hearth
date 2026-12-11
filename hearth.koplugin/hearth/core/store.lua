--[[--
Hearth's settings file, settings/hearth.lua: the only module that reads or writes it (rule E1).

The file browser and the reader each create their own Hearth plugin, so one store is shared
by both. Changes stay in memory until `flush()`, which runs on KOReader's FlushSettings event:
when a widget closes (koreader/frontend/ui/uimanager.lua:223) and before the device sleeps
(koreader/frontend/device/generic/device.lua:1095).
--]]

local DataStorage = require("datastorage")
local LuaSettings = require("luasettings")
local logger = require("logger")
local Schema = require("hearth/core/schema")
local Wallpapers = require("hearth/core/wallpapers")
local _ = require("hearth/core/i18n").gettext

local FILE_NAME = "hearth.lua"

local Store = {}
Store.__index = Store

-- The one open store, created on first use.
local shared = nil

local function defaultViewNames()
    return { reading = _("Reading"), progress = _("My progress"), calm = _("Calm") }
end

--- Opens the settings file the first time and returns the shared store.
---@return table store
function Store.open()
    if shared then
        return shared
    end
    -- koreader/datastorage.lua:60 and koreader/frontend/luasettings.lua:21
    local settings = LuaSettings:open(DataStorage:getSettingsDir() .. "/" .. FILE_NAME)
    local stored = settings.data
    local data, problems = Schema.load(stored, defaultViewNames())
    for i = 1, #problems do
        logger.warn("Hearth: settings:", problems[i])
    end
    shared = setmetatable({
        _settings = settings,
        _data = data,
        -- A file from a newer Hearth is shown but never overwritten.
        _read_only = Schema.isNewer(data),
        -- Fresh or repaired settings are written on the next flush.
        _dirty = data ~= stored or #problems > 0,
    }, Store)
    return shared
end

--- Whether KOReader shows a 12-hour clock: its own setting, read here because only this
--- module touches G_reader_settings (rule A4).
---@return boolean
function Store.twelveHourClock()
    return G_reader_settings:isTrue("twelve_hour_clock")
end

--- Whether KOReader's night mode is on: its own setting, as KOReader reads it
--- (koreader/frontend/device/devicelistener.lua:15).
---@return boolean
function Store.nightMode()
    return G_reader_settings:isTrue("night_mode")
end

--- Flushes the store if it was ever opened; does nothing otherwise.
function Store.flushIfOpen()
    if shared then
        shared:flush()
    end
end

---@return table[] views
function Store:views()
    return self._data.views
end

---@return integer index of the view shown last
function Store:currentIndex()
    return self._data.current_view
end

--- Remembers the view on screen.
---@param index integer
function Store:setCurrentIndex(index)
    if index ~= self._data.current_view then
        self._data.current_view = index
        self._dirty = true
    end
end

--- Marks the views as changed by the edit mode, which edits the tables of Store:views() in
--- place; they are written on the next flush.
function Store:markChanged()
    self._dirty = true
end

--- How the library was left: mode, filter and sort (hearth/core/schema.lua).
---@return table
function Store:library()
    return self._data.library
end

--- Remembers a choice of the library.
---@param key string "mode", "filter" or "sort"
---@param value string
function Store:setLibrary(key, value)
    if self._data.library[key] ~= value then
        self._data.library[key] = value
        self._dirty = true
    end
end

--- Whether the settings may be changed: not when they come from a newer Hearth.
---@return boolean
function Store:canEdit()
    return not self._read_only
end

---@return integer view changes between two full e-ink refreshes
function Store:fullRefreshEvery()
    return self._data.full_refresh_every
end

--- The global wallpaper (hearth/core/wallpapers.lua), or nil for none.
---@return string|nil
function Store:wallpaper()
    return self._data.wallpaper
end

--- The wallpaper the view at `index` shows: its own, or the global one. Nil for none.
---@param index integer
---@return string|nil
function Store:viewWallpaper(index)
    local view = self._data.views[index]
    return Wallpapers.resolve(self._data.wallpaper, view and view.wallpaper)
end

--- Chooses the wallpaper of the view at `index`.
---@param index integer
---@param choice string|nil nil for the global one, Wallpapers.NONE, or a wallpaper's key
function Store:setViewWallpaper(index, choice)
    local view = self._data.views[index]
    if view and view.wallpaper ~= choice then
        view.wallpaper = choice
        self._dirty = true
    end
end

--- Makes `key` the wallpaper of every view (nil for none).
---@param key string|nil
function Store:useWallpaperEverywhere(key)
    Wallpapers.useEverywhere(self._data, key)
    self._dirty = true
end

--- Whether Hearth's top menu replaces KOReader's in the reader: yes, unless turned off.
---@return boolean
function Store:readerMenu()
    return self._data.reader_menu ~= false
end

---@param on boolean
function Store:setReaderMenu(on)
    if self:readerMenu() ~= on then
        self._data.reader_menu = on
        self._dirty = true
    end
end

--- Whether Hearth opens by itself when KOReader starts and when a book closes (milestone M9,
--- hearth/core/start_home.lua): yes, unless turned off.
---@return boolean
function Store:startAsHome()
    return self._data.start_as_home ~= false
end

---@param on boolean
function Store:setStartAsHome(on)
    if self:startAsHome() ~= on then
        self._data.start_as_home = on
        self._dirty = true
    end
end

--- Writes pending changes to disk (koreader/frontend/luasettings.lua:102,108,270). A setting
--- that went away (the global wallpaper set to none) is deleted from the file too.
function Store:flush()
    if not self._dirty or self._read_only then
        return
    end
    local gone = {}
    for key in pairs(self._settings.data) do
        if self._data[key] == nil then
            gone[#gone + 1] = key
        end
    end
    for _, key in ipairs(gone) do
        self._settings:delSetting(key)
    end
    for key, value in pairs(self._data) do
        self._settings:saveSetting(key, value)
    end
    self._settings:flush()
    self._dirty = false
    logger.dbg("Hearth: settings saved")
end

return Store
