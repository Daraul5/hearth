-- hearth/core/grid.lua: bounds, overlaps, free spots and pixel rectangles.
local Grid = require("hearth/core/grid")

local function view(cols, rows, widgets)
    return { cols = cols, rows = rows, widgets = widgets or {} }
end

describe("Grid", function()
    it("knows what lies inside the grid", function()
        local v = view(4, 6)
        assert.is_true(Grid.inBounds(v, { x = 1, y = 1, w = 4, h = 6 }))
        assert.is_true(Grid.inBounds(v, { x = 3, y = 5, w = 2, h = 2 }))
        assert.is_false(Grid.inBounds(v, { x = 4, y = 1, w = 2, h = 1 }))
        assert.is_false(Grid.inBounds(v, { x = 1, y = 6, w = 1, h = 2 }))
        assert.is_false(Grid.inBounds(v, { x = 0, y = 1, w = 1, h = 1 }))
        assert.is_false(Grid.inBounds(v, { x = 1, y = 1, w = 0, h = 1 }))
    end)

    it("detects overlaps, and side by side is not one", function()
        local a = { x = 1, y = 1, w = 2, h = 2 }
        assert.is_true(Grid.overlaps(a, { x = 2, y = 2, w = 2, h = 2 }))
        assert.is_false(Grid.overlaps(a, { x = 3, y = 1, w = 2, h = 2 }))
        assert.is_false(Grid.overlaps(a, { x = 1, y = 3, w = 4, h = 1 }))
    end)

    it("places a widget only where it fits, except on top of itself", function()
        local v = view(4, 6, { { id = "a", x = 1, y = 1, w = 4, h = 2 } })
        assert.is_false(Grid.canPlace(v, { x = 1, y = 2, w = 2, h = 2 }))
        assert.is_true(Grid.canPlace(v, { x = 1, y = 3, w = 2, h = 2 }))
        assert.is_true(Grid.canPlace(v, { x = 1, y = 2, w = 4, h = 2 }, "a"))
    end)

    it("finds the first free spot row by row", function()
        local v = view(4, 6, {
            { id = "a", x = 1, y = 1, w = 4, h = 1 },
            { id = "b", x = 1, y = 2, w = 2, h = 2 },
        })
        assert.are.same({ x = 3, y = 2, w = 2, h = 1 }, Grid.findFree(v, 2, 1))
        assert.are.same({ x = 1, y = 4, w = 4, h = 3 }, Grid.findFree(v, 4, 3))
        assert.is_nil(Grid.findFree(v, 4, 4))
    end)

    it("turns cells into pixels that tile the area exactly", function()
        local area = { x = 48, y = 176, w = 976, h = 1160 }
        local v = view(4, 6)
        local gap = 24
        local first = Grid.pixelRect(area, v, { x = 1, y = 1, w = 1, h = 1 }, gap)
        local last = Grid.pixelRect(area, v, { x = 4, y = 6, w = 1, h = 1 }, gap)
        local whole = Grid.pixelRect(area, v, { x = 1, y = 1, w = 4, h = 6 }, gap)
        assert.are.same({ x = 48, y = 176 }, { x = first.x, y = first.y })
        assert.are.equal(area.x + area.w, last.x + last.w)
        assert.are.equal(area.y + area.h, last.y + last.h)
        assert.are.same(area, whole)
        for col = 1, 3 do
            local left = Grid.pixelRect(area, v, { x = col, y = 1, w = 1, h = 1 }, gap)
            local right = Grid.pixelRect(area, v, { x = col + 1, y = 1, w = 1, h = 1 }, gap)
            assert.are.equal(gap, right.x - (left.x + left.w))
        end
    end)

    it("gives a 2x1 widget two cells and the gap between them", function()
        local area = { x = 0, y = 0, w = 976, h = 1160 }
        local v = view(4, 6)
        local one = Grid.pixelRect(area, v, { x = 1, y = 1, w = 1, h = 1 }, 24)
        local two = Grid.pixelRect(area, v, { x = 1, y = 1, w = 2, h = 1 }, 24)
        assert.are.equal(2 * one.w + 24, two.w)
    end)

    it("finds the cell under a point, gaps going to the nearest cell", function()
        local area = { x = 48, y = 176, w = 976, h = 1160 }
        local v = view(4, 6)
        local first = Grid.pixelRect(area, v, { x = 1, y = 1, w = 1, h = 1 }, 24)
        assert.are.same({ 1, 1 }, { Grid.cellAt(area, v, first.x, first.y, 24) })
        -- Just past the first cell, in the first half of the gap, then in the second half.
        assert.are.same({ 1, 1 }, { Grid.cellAt(area, v, first.x + first.w + 5, first.y, 24) })
        assert.are.same({ 2, 1 }, { Grid.cellAt(area, v, first.x + first.w + 20, first.y, 24) })
        assert.are.same({ 4, 6 }, { Grid.cellAt(area, v, 48 + 975, 176 + 1159, 24) })
        assert.is_nil(Grid.cellAt(area, v, 47, 300, 24))
        assert.is_nil(Grid.cellAt(area, v, 500, 176 + 1160, 24))
    end)
end)
