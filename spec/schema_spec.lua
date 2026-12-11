-- hearth/core/schema.lua and hearth/core/registry.lua: defaults, repairs and migrations.
local Grid = require("hearth/core/grid")
local Registry = require("hearth/core/registry")
local Schema = require("hearth/core/schema")

local NAMES = { reading = "Reading", progress = "My progress", calm = "Calm" }

local function deepCopy(value)
    if type(value) ~= "table" then
        return value
    end
    local copy = {}
    for k, v in pairs(value) do
        copy[k] = deepCopy(v)
    end
    return copy
end

describe("Schema", function()
    it("starts a fresh install with the three views of the demos", function()
        local data = Schema.load(nil, NAMES)
        assert.are.equal(Schema.VERSION, data.schema_version)
        assert.are.equal(1, data.current_view)
        assert.are.same({ "Reading", "My progress", "Calm" }, {
            data.views[1].name,
            data.views[2].name,
            data.views[3].name,
        })
        assert.are.same(Schema.defaults(NAMES), Schema.load({}, NAMES))
    end)

    it("ships default views that are valid for the grid and the catalog", function()
        local seen = {}
        for _, view in ipairs(Schema.defaults(NAMES).views) do
            local placed = { cols = view.cols, rows = view.rows, widgets = {} }
            for _, widget in ipairs(view.widgets) do
                assert.is_nil(seen[widget.id], "repeated widget id " .. widget.id)
                seen[widget.id] = true
                assert.is_true(Registry.allowsSize(widget.type, widget.w, widget.h), widget.id)
                assert.is_true(Grid.canPlace(placed, widget), widget.id)
                placed.widgets[#placed.widgets + 1] = widget
            end
        end
    end)

    it("keeps valid settings as they are", function()
        local stored = Schema.defaults(NAMES)
        stored.current_view = 3
        local expected = deepCopy(stored)
        local data, problems = Schema.load(stored, NAMES)
        assert.are.same(expected, data)
        assert.are.same({}, problems)
    end)

    it("repairs what it can and reports what it drops", function()
        local stored = Schema.defaults(NAMES)
        stored.current_view = 9
        stored.full_refresh_every = "often"
        stored.views[1].cols = 99
        stored.views[2].widgets[1].x = 4 -- 4 wide from column 4: outside the grid
        stored.views[3].widgets[2] = { type = "ornament", x = 1, y = 1, w = 1, h = 1 } -- overlap
        stored.views[4] = "not a view"
        local data, problems = Schema.load(stored, NAMES)
        assert.are.equal(3, data.current_view) -- the closest view that exists
        assert.are.equal(Schema.FULL_REFRESH_EVERY, data.full_refresh_every)
        assert.are.equal(Grid.MAX_COLS, data.views[1].cols)
        assert.are.equal(3, #data.views[2].widgets)
        assert.are.equal(3, #data.views[3].widgets)
        assert.are.equal(3, #data.views)
        assert.are.equal(3, #problems)
    end)

    it("gives the library its defaults, and keeps valid choices", function()
        local stored = Schema.defaults(NAMES)
        stored.library = nil
        local data, problems = Schema.load(stored, NAMES)
        assert.are.same({ mode = "grid", filter = "all", sort = "recent" }, data.library)
        assert.are.same({}, problems)

        stored = Schema.defaults(NAMES)
        stored.library = { mode = "list", filter = "deleted", sort = "author" }
        data = Schema.load(stored, NAMES)
        assert.are.same({ mode = "list", filter = "all", sort = "author" }, data.library)
    end)

    it("keeps the wallpapers and the menu and start choices, and drops damaged ones", function()
        local stored = Schema.defaults(NAMES)
        stored.wallpaper = "ramitas.png"
        stored.reader_menu = false
        stored.start_as_home = false
        stored.views[1].wallpaper = "none"
        stored.views[2].wallpaper = "mine.jpg"
        local data, problems = Schema.load(stored, NAMES)
        assert.are.equal("ramitas.png", data.wallpaper)
        assert.is_false(data.reader_menu)
        assert.is_false(data.start_as_home)
        assert.are.equal("none", data.views[1].wallpaper)
        assert.are.equal("mine.jpg", data.views[2].wallpaper)
        assert.are.same({}, problems)

        stored = Schema.defaults(NAMES)
        stored.wallpaper, stored.reader_menu, stored.start_as_home = 42, "yes", 1
        stored.views[1].wallpaper = ""
        stored.views[2].wallpaper = { "x" }
        data = Schema.load(stored, NAMES)
        assert.is_nil(data.wallpaper)
        assert.is_nil(data.reader_menu)
        assert.is_nil(data.start_as_home)
        assert.is_nil(data.views[1].wallpaper)
        assert.is_nil(data.views[2].wallpaper)
        -- "none" as the global wallpaper is no wallpaper.
        stored = Schema.defaults(NAMES)
        stored.wallpaper = "none"
        assert.is_nil(Schema.load(stored, NAMES).wallpaper)
    end)

    it("keeps widgets of unknown types, so a newer catalog loses nothing", function()
        local stored = Schema.defaults(NAMES)
        stored.views[1].widgets[1].type = "from_the_future"
        local data = Schema.load(stored, NAMES)
        assert.are.equal("from_the_future", data.views[1].widgets[1].type)
    end)

    it("leaves settings from a newer Hearth untouched", function()
        local stored = { schema_version = Schema.VERSION + 1, views = { "anything" } }
        local data, problems = Schema.load(stored, NAMES)
        assert.are.equal(stored, data)
        assert.is_true(Schema.isNewer(data))
        assert.are.equal(1, #problems)
    end)

    it("runs migrations in order up to the current version", function()
        local real_version = Schema.VERSION
        Schema.VERSION = 3
        local order = {}
        local migrations = {
            [2] = function(data)
                order[#order + 1] = 2
                data.two = true
            end,
            [3] = function(data)
                order[#order + 1] = 3
                data.three = data.two
            end,
        }
        local stored = Schema.defaults(NAMES)
        stored.schema_version = 1
        local data = Schema.load(stored, NAMES, migrations)
        Schema.VERSION = real_version
        assert.are.same({ 2, 3 }, order)
        assert.is_true(data.three)
        assert.are.equal(3, data.schema_version)
    end)
end)

describe("Registry", function()
    it("lists the fourteen widgets of the catalog, each one once", function()
        local types = Registry.types()
        assert.are.equal(15, #types)
        local seen = {}
        for _, widget_type in ipairs(types) do
            assert.is_nil(seen[widget_type])
            seen[widget_type] = true
            local entry = Registry.get(widget_type)
            assert.is_true(Registry.allowsSize(widget_type, entry.default[1], entry.default[2]))
        end
    end)

    it("enforces each type's size range", function()
        assert.is_true(Registry.allowsSize("battery_wifi", 4, 1))
        assert.is_false(Registry.allowsSize("battery_wifi", 4, 2))
        assert.is_false(Registry.allowsSize("current_book", 1, 1))
        assert.is_false(Registry.allowsSize("no_such_widget", 1, 1))
        -- The action button of milestone M7: from 1×1 to 2×2.
        assert.is_true(Registry.allowsSize("action", 1, 1))
        assert.is_true(Registry.allowsSize("action", 2, 2))
        assert.is_false(Registry.allowsSize("action", 3, 1))
        assert.is_true(Registry.allowsSize("plugin", 1, 1))
        assert.is_true(Registry.allowsSize("plugin", 2, 2))
        assert.is_false(Registry.allowsSize("plugin", 1, 3))
    end)
end)
