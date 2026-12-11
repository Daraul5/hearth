-- hearth/core/start_home.lua: when Hearth opens by itself (milestone M9).
local StartHome = require("hearth/core/start_home")

describe("StartHome", function()
    it("opens over every new file browser, unless turned off", function()
        assert.is_true(StartHome.onNewBrowser(true))
        assert.is_true(StartHome.onNewBrowser(true))
        assert.is_false(StartHome.onNewBrowser(false))
    end)

    it("always opens after Exit book, even when turned off", function()
        local off, on
        StartHome.always(function()
            off = StartHome.onNewBrowser(false)
            on = StartHome.onNewBrowser(true)
        end)
        assert.is_true(off)
        assert.is_true(on)
        assert.is_false(StartHome.onNewBrowser(false))
    end)

    it("stays away while the library asks for KOReader's folders", function()
        local inside
        StartHome.without(function()
            inside = StartHome.onNewBrowser(true)
        end)
        assert.is_false(inside)
        assert.is_true(StartHome.onNewBrowser(true))
    end)
end)
