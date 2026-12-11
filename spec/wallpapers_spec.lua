-- Milestone M8: the wallpapers there are, their night pictures, which one a view shows and how
-- one covers the screen (hearth/core/wallpapers.lua), and the twelve segments of the front
-- light (hearth/core/light_steps.lua).
local LightSteps = require("hearth/core/light_steps")
local Wallpapers = require("hearth/core/wallpapers")

local function file(name, size)
    return { name = name, path = "/w/" .. name, size = size or 1000 }
end

describe("Wallpapers", function()
    it("lists Hearth's pictures first, then the reader's, each in name order", function()
        local catalog, skipped = Wallpapers.catalog {
            { files = { file("rayas.png"), file("lunares.png") }, builtin = true },
            { files = { file("Zorro.JPG"), file("gato_dormido.jpeg"), file("notes.txt") } },
        }
        local keys = {}
        for i, entry in ipairs(catalog) do
            keys[i] = entry.key
        end
        assert.are.same({ "lunares.png", "rayas.png", "gato_dormido.jpeg", "Zorro.JPG" }, keys)
        assert.is_true(catalog[1].builtin)
        assert.is_false(catalog[3].builtin)
        assert.are.equal("Gato dormido", catalog[3].label)
        assert.are.same({}, skipped)
    end)

    it("pairs a night picture with its day picture, in any folder", function()
        local catalog = Wallpapers.catalog {
            { files = { file("ramitas.png"), file("noche.png") }, builtin = true },
            { files = { file("ramitas-noche.png"), file("mar.png"), file("mar-night.jpg") } },
            { files = { file("luna-noche.png") } },
        }
        local by_key = {}
        for _, entry in ipairs(catalog) do
            by_key[entry.key] = entry
        end
        assert.are.equal("/w/ramitas-noche.png", by_key["ramitas.png"].night)
        assert.are.equal("/w/mar-night.jpg", by_key["mar.png"].night)
        assert.is_nil(by_key["ramitas-noche.png"])
        assert.is_nil(by_key["noche.png"].night)
        -- Without its day picture, a night picture is a wallpaper of its own.
        assert.is_not_nil(by_key["luna-noche.png"])
        assert.are.equal(4, #catalog)
    end)

    it("lets the reader's file replace Hearth's of the same name", function()
        local catalog = Wallpapers.catalog {
            { files = { file("olas.png") }, builtin = true },
            { files = { { name = "olas.png", path = "/mine/olas.png", size = 10 } } },
        }
        assert.are.equal(1, #catalog)
        assert.are.equal("/mine/olas.png", catalog[1].path)
        assert.is_false(catalog[1].builtin)
    end)

    it("skips hidden files and files over 4 MB", function()
        local big = file("huge.jpg", Wallpapers.MAX_BYTES + 1)
        local catalog, skipped = Wallpapers.catalog {
            { files = { file("._ramitas.png"), big, file("ok.png", Wallpapers.MAX_BYTES) } },
        }
        assert.are.equal(1, #catalog)
        assert.are.equal("ok.png", catalog[1].key)
        assert.are.same({ big }, skipped)
    end)

    it("finds a wallpaper by its key, whatever the case", function()
        local catalog = Wallpapers.catalog { { files = { file("Mar.PNG") } } }
        assert.are.equal("Mar.PNG", Wallpapers.find(catalog, "mar.png").key)
        assert.is_nil(Wallpapers.find(catalog, "other.png"))
        assert.is_nil(Wallpapers.find(catalog, nil))
    end)

    it("shows the view's own wallpaper, none, or the global one", function()
        assert.are.equal("a.png", Wallpapers.resolve("a.png", nil))
        assert.are.equal("b.png", Wallpapers.resolve("a.png", "b.png"))
        assert.is_nil(Wallpapers.resolve("a.png", Wallpapers.NONE))
        assert.is_nil(Wallpapers.resolve(nil, nil))
        assert.is_nil(Wallpapers.resolve(Wallpapers.NONE, nil))
    end)

    it("makes one wallpaper every view's", function()
        local data =
            { wallpaper = "a.png", views = { { wallpaper = "none" }, { wallpaper = "b.png" } } }
        Wallpapers.useEverywhere(data, "b.png")
        assert.are.equal("b.png", data.wallpaper)
        assert.is_nil(data.views[1].wallpaper)
        assert.is_nil(data.views[2].wallpaper)
        Wallpapers.useEverywhere(data, nil)
        assert.is_nil(data.wallpaper)
    end)

    it("covers the screen keeping the picture's shape", function()
        assert.are.same({ 1072, 1448 }, { Wallpapers.coverSize(1072, 1448, 1072, 1448) })
        -- A landscape photo: as tall as the screen, its sides cut.
        local w, h = Wallpapers.coverSize(4000, 3000, 1072, 1448)
        assert.are.equal(1448, h)
        assert.is_true(w >= 1072)
        assert.are.equal(1931, w)
        -- A small picture grows to cover it.
        assert.are.same({ 1072, 1448 }, { Wallpapers.coverSize(536, 724, 1072, 1448) })
        -- The thumbnails of the sheet.
        local tw, th = Wallpapers.coverSize(1072, 1448, 102, 140)
        assert.is_true(tw >= 102 and th >= 140)
    end)

    it("counts the pages of the sheet and keeps the page in range", function()
        assert.are.same({ 2, 1 }, { Wallpapers.pages(13, 8, nil) })
        assert.are.same({ 2, 2 }, { Wallpapers.pages(13, 8, 5) })
        assert.are.same({ 1, 1 }, { Wallpapers.pages(0, 8, 1) })
    end)
end)

describe("LightSteps", function()
    it("fills twelve segments over the Kindle's 0 to 24, two by two", function()
        assert.are.equal(0, LightSteps.filled(0, 0, 24))
        assert.are.equal(6, LightSteps.filled(12, 0, 24))
        assert.are.equal(12, LightSteps.filled(24, 0, 24))
        assert.are.equal(14, LightSteps.step(12, 0, 24, 1))
        assert.are.equal(10, LightSteps.step(12, 0, 24, -1))
        assert.are.equal(24, LightSteps.step(24, 0, 24, 1))
        assert.are.equal(0, LightSteps.step(0, 0, 24, -1))
        -- Between two segments it shows the nearest, and a step goes on from there.
        assert.are.equal(7, LightSteps.filled(13, 0, 24))
        assert.are.equal(16, LightSteps.step(13, 0, 24, 1))
        assert.are.equal(12, LightSteps.step(13, 0, 24, -1))
    end)

    it("always changes the light on other ranges, while there is room", function()
        -- KOReader's desktop version goes from 0 to 100.
        assert.are.equal(58, LightSteps.step(50, 0, 100, 1))
        assert.are.equal(42, LightSteps.step(50, 0, 100, -1))
        -- A range finer than the segments: still one step at a time.
        assert.are.equal(6, LightSteps.step(5, 0, 10, 1))
        assert.are.equal(1, LightSteps.step(0, 0, 10, 1))
        assert.are.equal(0, LightSteps.filled(3, 3, 3))
        assert.are.equal(3, LightSteps.step(3, 3, 3, 1))
    end)
end)
