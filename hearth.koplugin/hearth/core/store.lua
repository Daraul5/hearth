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

--- Writes pending changes to disk (koreader/frontend/luasettings.lua:270).
function Store:flush()
    if not self._dirty or self._read_only then
        return
    end
    for key, value in pairs(self._data) do
        self._settings:saveSetting(key, value)
    end
    self._settings:flush()
    self._dirty = false
    logger.dbg("Hearth: settings saved")
end

return Store
