-- hearth/core/store.lua, with KOReader's settings modules replaced by fakes.
local FAKE_MODULES = { "datastorage", "luasettings", "logger", "hearth/core/i18n" }

-- Fake LuaSettings: `files` maps a path to what it holds, and `writes` counts flushes.
local files, writes
local FakeLuaSettings = {}
FakeLuaSettings.__index = FakeLuaSettings

function FakeLuaSettings:open(path)
    return setmetatable({ file = path, data = files[path] or {} }, FakeLuaSettings)
end

function FakeLuaSettings:saveSetting(key, value)
    self.data[key] = value
end

function FakeLuaSettings:delSetting(key)
    self.data[key] = nil
end

function FakeLuaSettings:flush()
    files[self.file] = self.data
    writes = writes + 1
end

local PATH = "/data/settings/hearth.lua"

local function loadStore()
    package.loaded["hearth/core/store"] = nil
    return require("hearth/core/store")
end

describe("Store", function()
    setup(function()
        package.loaded["datastorage"] = {
            getSettingsDir = function()
                return "/data/settings"
            end,
        }
        package.loaded["luasettings"] = FakeLuaSettings
        package.loaded["logger"] = { dbg = function() end, warn = function() end }
        package.loaded["hearth/core/i18n"] = {
            gettext = function(text)
                return text
            end,
        }
    end)

    teardown(function()
        for _, name in ipairs(FAKE_MODULES) do
            package.loaded[name] = nil
        end
        package.loaded["hearth/core/store"] = nil
    end)

    before_each(function()
        files, writes = {}, 0
    end)

    it("writes the default views on the first flush of a fresh install", function()
        local store = loadStore().open()
        assert.are.equal(3, #store:views())
        assert.are.equal(1, store:currentIndex())
        store:flush()
        assert.are.equal(1, writes)
        assert.are.equal("Reading", files[PATH].views[1].name)
    end)

    it("shares one store between the file browser and the reader", function()
        local Store = loadStore()
        assert.are.equal(Store.open(), Store.open())
    end)

    it("only writes when something changed", function()
        local store = loadStore().open()
        store:flush()
        store:flush()
        store:setCurrentIndex(1)
        store:flush()
        assert.are.equal(1, writes)
        store:setCurrentIndex(2)
        store:flush()
        assert.are.equal(2, writes)
    end)

    it("remembers the current view across a restart", function()
        local store = loadStore().open()
        store:setCurrentIndex(3)
        store:flush()
        local after_restart = loadStore().open()
        assert.are.equal(3, after_restart:currentIndex())
    end)

    it("never overwrites settings from a newer Hearth", function()
        files[PATH] = { schema_version = 99, current_view = 1, views = { { widgets = {} } } }
        local store = loadStore().open()
        store:setCurrentIndex(2)
        store:flush()
        assert.are.equal(0, writes)
    end)

    it("keeps the wallpapers of the views, and deletes the global one when set to none", function()
        local store = loadStore().open()
        assert.is_nil(store:viewWallpaper(1))
        store:useWallpaperEverywhere("ramitas.png")
        store:setViewWallpaper(2, "none")
        store:setViewWallpaper(3, "mine.jpg")
        assert.are.equal("ramitas.png", store:viewWallpaper(1))
        assert.is_nil(store:viewWallpaper(2))
        assert.are.equal("mine.jpg", store:viewWallpaper(3))
        store:flush()
        assert.are.equal("ramitas.png", files[PATH].wallpaper)

        store:useWallpaperEverywhere(nil)
        store:flush()
        assert.is_nil(files[PATH].wallpaper)
        local after_restart = loadStore().open()
        assert.is_nil(after_restart:viewWallpaper(2))
        assert.is_nil(after_restart:views()[3].wallpaper)
    end)

    it("turns Hearth's top menu in the reader on and off", function()
        local store = loadStore().open()
        assert.is_true(store:readerMenu())
        store:setReaderMenu(false)
        store:flush()
        assert.is_false(loadStore().open():readerMenu())
    end)

    it("turns opening Hearth by itself on and off", function()
        local store = loadStore().open()
        assert.is_true(store:startAsHome())
        store:setStartAsHome(false)
        store:flush()
        assert.is_false(loadStore().open():startAsHome())
    end)

    it("does nothing on flushIfOpen before anyone opened it", function()
        loadStore().flushIfOpen()
        assert.are.equal(0, writes)
    end)
end)
