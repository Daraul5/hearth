-- Milestone M7: what the action button, the plugin, the shortcuts and the ornament keep in their
-- config (hearth/core/shortcut_list.lua, ornament_config.lua), the facts of a book's sheet
-- (hearth/core/book_facts.lua) and Hearth's icon set (hearth/theme/icon_set.lua).
local BookFacts = require("hearth/core/book_facts")
local Helpers = require("helpers")
local IconSet = require("hearth/theme/icon_set")
local OrnamentConfig = require("hearth/core/ornament_config")
local ShortcutList = require("hearth/core/shortcut_list")

describe("ShortcutList", function()
    it("shows the five default buttons until the reader edits them", function()
        local items = ShortcutList.items {}
        assert.are.equal(5, #items)
        assert.are.equal("library", items[1].preset)
        assert.are.same({ hearth_library = true }, items[1].action)
        -- Copies: changing them leaves the defaults alone.
        items[1].icon = "heart"
        assert.are.equal("library", ShortcutList.items({})[1].icon)
    end)

    it("keeps the reader's own list, checked, up to six", function()
        local config = {}
        local saved = {}
        for i = 1, 8 do
            saved[i] = { name = "B" .. i, icon = "heart", action = { history = true } }
        end
        ShortcutList.save(config, saved)
        local items = ShortcutList.items(config)
        assert.are.equal(ShortcutList.MAX, #items)
        config.items = { { name = "x", icon = "no-such-icon" }, "broken", {} }
        items = ShortcutList.items(config)
        assert.are.equal(2, #items)
        assert.are.equal(IconSet.DEFAULT, items[1].icon)
        assert.is_nil(items[1].action)
        config.items = {}
        assert.are.equal(0, #ShortcutList.items(config))
    end)

    it("tells actions from the settings of how to run them", function()
        assert.is_true(ShortcutList.hasAction { history = true })
        assert.is_true(
            ShortcutList.hasAction { a = true, b = true, settings = { order = { "a", "b" } } }
        )
        assert.is_false(ShortcutList.hasAction { settings = { name = "x" } })
        assert.is_false(ShortcutList.hasAction {})
        assert.is_false(ShortcutList.hasAction(nil))
    end)

    it("moves buttons within the list only", function()
        local items = { { name = "a" }, { name = "b" }, { name = "c" } }
        assert.is_true(ShortcutList.move(items, 1, 1))
        assert.are.same({ "b", "a", "c" }, { items[1].name, items[2].name, items[3].name })
        assert.is_false(ShortcutList.move(items, 1, -1))
        assert.is_false(ShortcutList.move(items, 3, 1))
    end)

    it("keeps an action button's name, icon and actions", function()
        local button = ShortcutList.button {}
        assert.are.equal(IconSet.DEFAULT, button.icon)
        assert.is_nil(button.action)
        local config = {}
        ShortcutList.saveButton(config, { name = "Timer", icon = "hourglass", action = { t = 1 } })
        button = ShortcutList.button(config)
        assert.are.same({ "Timer", "hourglass" }, { button.name, button.icon })
        button.action.t = 2
        assert.are.equal(1, config.action.t)
    end)

    it("keeps a plugin button's plugin and drops what it does not open", function()
        local button = ShortcutList.button({}, "plugin")
        assert.are.same({ "plugin", IconSet.PLUGIN }, { button.kind, button.icon })
        assert.is_false(ShortcutList.ready(button))
        local config = {}
        ShortcutList.saveButton(config, {
            kind = "plugin",
            name = "Sudoku",
            icon = "grid",
            plugin = "sudoku",
            action = { history = true },
        })
        assert.is_nil(config.action)
        button = ShortcutList.button(config, "plugin")
        assert.are.same({ "Sudoku", "grid", "sudoku" }, { button.name, button.icon, button.plugin })
        assert.is_true(ShortcutList.ready(button))
        -- Back to an action: the plugin goes.
        local tidy =
            ShortcutList.tidy { kind = "action", plugin = "sudoku", action = { history = true } }
        assert.are.same({ history = true }, tidy.action)
        assert.is_nil(tidy.plugin)
        assert.is_nil(tidy.kind)
        assert.is_true(ShortcutList.ready(tidy))
        -- A shortcut that opens a plugin keeps it when the list is read again.
        config = {}
        ShortcutList.save(config, { { kind = "plugin", name = "Music", plugin = "music" } })
        local items = ShortcutList.items(config)
        assert.are.same({ "plugin", "music" }, { items[1].kind, items[1].plugin })
        assert.are.equal(IconSet.PLUGIN, items[1].icon)
    end)
end)

describe("OrnamentConfig", function()
    local defaults = { "one", "two", "three" }

    it("falls back to the cat and the default phrases", function()
        assert.are.equal("cat", OrnamentConfig.figure {})
        assert.are.equal("cat", OrnamentConfig.figure { figure = "dragon" })
        assert.are.equal("candle", OrnamentConfig.figure { figure = "candle" })
        assert.are.same(defaults, OrnamentConfig.phrases({}, defaults))
        assert.are.same({}, OrnamentConfig.phrases({ phrases = {} }, defaults))
    end)

    it("cycles through the phrases and keeps the reader's own", function()
        local config = {}
        assert.are.equal(1, OrnamentConfig.index(config, 3))
        OrnamentConfig.next(config, 3)
        OrnamentConfig.next(config, 3)
        assert.are.equal(3, OrnamentConfig.index(config, 3))
        OrnamentConfig.next(config, 3)
        assert.are.equal(1, OrnamentConfig.index(config, 3))
        assert.are.equal(0, OrnamentConfig.index(config, 0))
        config.phrase = 5
        assert.are.equal(1, OrnamentConfig.index(config, 2))
        OrnamentConfig.savePhrases(config, { "mine", "" })
        assert.are.same({ "mine" }, OrnamentConfig.phrases(config, defaults))
        assert.are.equal(1, config.phrase)
    end)

    it("draws each figure from a file Hearth has", function()
        for _, figure in ipairs(OrnamentConfig.FIGURES) do
            local path = Helpers.PLUGIN_DIR
                .. "/assets/icons/"
                .. OrnamentConfig.file(figure)
                .. ".svg"
            assert.is_true(Helpers.exists(path), path)
        end
    end)
end)

describe("IconSet", function()
    it("has the 72 icons of the demo, each with its file, in full pages", function()
        assert.are.equal(72, #IconSet.NAMES)
        assert.are.equal(0, #IconSet.NAMES % IconSet.PER_PAGE)
        local seen = {}
        for _, name in ipairs(IconSet.NAMES) do
            assert.is_nil(seen[name])
            seen[name] = true
            local path = Helpers.PLUGIN_DIR .. "/assets/icons/" .. name .. ".svg"
            assert.is_true(Helpers.exists(path), path)
        end
        assert.is_true(Helpers.exists(Helpers.PLUGIN_DIR .. "/assets/icons/bolt.svg"))
        -- The page where the editor opens: the icon's, or the first for one on none.
        assert.are.equal(3, IconSet.pages())
        assert.are.same({ 1, 1, 2, 3, 3, 1, 1 }, {
            IconSet.page("library"),
            IconSet.page("info"),
            IconSet.page("light"),
            IconSet.page("plug"),
            IconSet.page("palette"),
            IconSet.page(IconSet.DEFAULT),
            IconSet.page(nil),
        })
        assert.are.equal("heart", IconSet.valid("heart"))
        assert.are.equal(IconSet.DEFAULT, IconSet.valid("../../etc/passwd"))
    end)
end)

describe("BookFacts", function()
    local function at(year, month, day, hour)
        return os.time { year = year, month = month, day = day, hour = hour or 12 }
    end

    it("says when a book was last read, by days of the calendar", function()
        local now = at(2026, 12, 10, 9)
        assert.are.equal("today", (BookFacts.lastRead(at(2026, 12, 10, 1), now)))
        assert.are.equal("yesterday", (BookFacts.lastRead(at(2026, 12, 9, 23), now)))
        assert.are.same({ "days", 3 }, { BookFacts.lastRead(at(2026, 12, 7), now) })
        assert.are.same({ "weeks", 2 }, { BookFacts.lastRead(at(2026, 11, 24), now) })
        assert.are.same({ "month", 10 }, { BookFacts.lastRead(at(2026, 10, 2), now) })
        assert.are.same({ "year", 2025 }, { BookFacts.lastRead(at(2025, 12, 1), now) })
        assert.is_nil(BookFacts.lastRead(nil, now))
        assert.is_nil(BookFacts.lastRead(0, now))
    end)

    it("keeps stars between none and five, and a tap on the same star clears them", function()
        assert.are.equal(0, BookFacts.stars(nil))
        assert.are.equal(4, BookFacts.stars(4))
        assert.are.equal(5, BookFacts.stars(9))
        assert.are.equal(0, BookFacts.stars("x"))
        assert.are.equal(3, BookFacts.tapStar(5, 3))
        assert.are.equal(0, BookFacts.tapStar(3, 3))
    end)

    it("reads the language and the format of a book", function()
        assert.are.same({ "es", true }, { BookFacts.language("es") })
        assert.are.same({ "es", true }, { BookFacts.language("es-MX") })
        assert.are.same({ "en", true }, { BookFacts.language("eng") })
        assert.are.same({ "eo", false }, { BookFacts.language("eo") })
        assert.is_nil(BookFacts.language(""))
        assert.are.equal("EPUB", BookFacts.format("/books/a.b/c.epub"))
        assert.is_nil(BookFacts.format("/books/README"))
    end)
end)
