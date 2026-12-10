-- hearth/core/layout_edit.lua: every edit of the edit mode, and the edits it refuses.
local LayoutEdit = require("hearth/core/layout_edit")

local function widget(id, widget_type, x, y, w, h)
    return { id = id, type = widget_type, x = x, y = y, w = w, h = h, config = {} }
end

-- Position and size of a widget, to compare in one assert.
local function box(w)
    return { w.x, w.y, w.w, w.h }
end

local function view(id, widgets, cols, rows)
    return { id = id, name = id, cols = cols or 4, rows = rows or 6, widgets = widgets or {} }
end

describe("LayoutEdit", function()
    it("resizes within the type's limits and the free cells", function()
        local v = view("v1", {
            widget("w1", "current_book", 1, 1, 4, 3), -- 2×2 → 4×6
            widget("w2", "streak", 1, 5, 2, 1),
        })
        assert.is_true(LayoutEdit.resize(v, "w1", -1, 0))
        assert.are.same({ 3, 3 }, { v.widgets[1].w, v.widgets[1].h })
        assert.is_true(LayoutEdit.resize(v, "w1", 0, 1))
        assert.are.same({ 3, 4 }, { v.widgets[1].w, v.widgets[1].h })

        local ok, reason = LayoutEdit.resize(v, "w1", 0, 1) -- would cover w2
        assert.is_false(ok)
        assert.are.equal("no_room", reason)
        assert.is_true(LayoutEdit.resize(v, "w2", -1, 0)) -- a streak may be 1×1
        ok, reason = LayoutEdit.resize(v, "w2", -1, 0)
        assert.is_false(ok)
        assert.are.equal("min_size", reason)
        ok, reason = LayoutEdit.resize(v, "w1", 2, 0)
        assert.is_false(ok)
        assert.are.equal("max_size", reason)
    end)

    it("moves to free cells and swaps with a widget of the same size", function()
        local v = view("v1", {
            widget("w1", "streak", 1, 1, 2, 1),
            widget("w2", "reading_today", 3, 1, 2, 1),
            widget("w3", "clock_date", 1, 2, 4, 1),
        })
        local w1 = v.widgets[1]
        assert.are.equal("free", LayoutEdit.moveTarget(v, w1, 1, 4))
        assert.are.equal("swap", (LayoutEdit.moveTarget(v, w1, 3, 1)))
        assert.is_nil(LayoutEdit.moveTarget(v, w1, 1, 2)) -- the clock is another size
        assert.is_nil(LayoutEdit.moveTarget(v, w1, 1, 1)) -- where it already is
        assert.is_true(LayoutEdit.canMove(v, w1))
        local full = view("v2", { widget("w4", "current_book", 1, 1, 4, 6) })
        assert.is_false(LayoutEdit.canMove(full, full.widgets[1]))

        local ok, details = LayoutEdit.moveTo(v, "w1", 3, 1)
        assert.is_true(ok)
        assert.are.equal("w2", details.swapped.id)
        assert.are.same({ 3, 1 }, { w1.x, w1.y })
        assert.are.same({ 1, 1 }, { v.widgets[2].x, v.widgets[2].y })

        local reason
        ok, reason = LayoutEdit.moveTo(v, "w1", 1, 2)
        assert.is_false(ok)
        assert.are.equal("cell_taken", reason)
    end)

    it("adds at the default size, then the smallest, then in a new view", function()
        local views = { view("v1", { widget("w1", "current_book", 1, 1, 4, 5) }) }
        local ok, details = LayoutEdit.add(views, 1, "clock_date", "New")
        assert.is_true(ok)
        assert.are.same({ index = 1, id = "w2", new_view = false }, details)
        assert.are.same({ 1, 6, 4, 1 }, box(views[1].widgets[2]))

        ok, details = LayoutEdit.add(views, 1, "current_book", "New")
        assert.is_true(ok)
        assert.is_true(details.new_view)
        assert.are.equal(2, details.index)
        assert.are.equal("New", views[2].name)
        assert.are.equal("v2", views[2].id)
        assert.are.same({ 1, 1, 4, 3 }, box(views[2].widgets[1]))
        assert.are.equal("w3", views[2].widgets[1].id)
    end)

    it("removes a widget and sends one to the next view", function()
        local views = {
            view(
                "v1",
                { widget("w1", "streak", 1, 1, 2, 1), widget("w2", "shortcuts", 1, 2, 4, 1) }
            ),
            view("v2", { widget("w3", "current_book", 1, 1, 4, 6) }),
        }
        local ok, reason = LayoutEdit.toNextView(views, 1, "w1")
        assert.is_false(ok) -- the next view is full
        assert.are.equal("no_room_in_view", reason)
        assert.are.equal(2, #views[1].widgets)

        assert.is_true(LayoutEdit.remove(views[2], "w3"))
        local details
        ok, details = LayoutEdit.toNextView(views, 1, "w1")
        assert.is_true(ok)
        assert.are.equal(2, details.index)
        assert.are.equal("w1", views[2].widgets[1].id)
        assert.are.equal(1, #views[1].widgets)

        ok, details = LayoutEdit.toNextView(views, 2, "w1") -- from the last view to the first
        assert.is_true(ok)
        assert.are.equal(1, details.index)
        assert.is_false((LayoutEdit.toNextView({ views[1] }, 1, "w1")))
    end)

    it("adds, reorders, regrids and deletes views", function()
        local views = { view("v1"), view("v2", { widget("w1", "streak", 3, 5, 2, 1) }) }
        local ok, details = LayoutEdit.newView(views, 1, "Third")
        assert.is_true(ok)
        assert.are.equal(2, details.index)
        assert.are.same({ "v1", "v3", "v2" }, { views[1].id, views[2].id, views[3].id })

        local reason
        ok, reason = LayoutEdit.moveView(views, 1, -1)
        assert.is_false(ok)
        assert.are.equal("first", reason)
        ok, details = LayoutEdit.moveView(views, 2, 1)
        assert.is_true(ok)
        assert.are.equal(3, details.index)
        assert.are.equal("v3", views[3].id)

        local v2 = views[2]
        ok, reason = LayoutEdit.resizeGrid(v2, -1, 0) -- the streak reaches column 4
        assert.is_false(ok)
        assert.are.equal("widgets_outside", reason)
        assert.is_true(LayoutEdit.resizeGrid(v2, 1, 2))
        assert.are.same({ 5, 8 }, { v2.cols, v2.rows })
        ok, reason = LayoutEdit.resizeGrid(v2, 0, 1)
        assert.is_false(ok)
        assert.are.equal("rows_range", reason)
        ok, reason = LayoutEdit.resizeGrid(views[1], -3, 0)
        assert.is_false(ok)
        assert.are.equal("cols_range", reason)

        ok, details = LayoutEdit.deleteView(views, 1)
        assert.is_true(ok)
        assert.are.equal(1, details.index)
        assert.is_true(LayoutEdit.deleteView(views, 2))
        ok, reason = LayoutEdit.deleteView(views, 1)
        assert.is_false(ok)
        assert.are.equal("only_view", reason)
    end)

    it("finds the widget that covers a cell", function()
        local v = view("v1", { widget("w1", "current_book", 2, 2, 2, 3) })
        assert.are.equal("w1", LayoutEdit.widgetAt(v, 3, 4).id)
        assert.is_nil(LayoutEdit.widgetAt(v, 1, 2))
        assert.is_nil(LayoutEdit.widgetAt(v, 2, 5))
    end)

    it("renames trimming spaces and cutting long names by characters", function()
        local v = view("v1")
        assert.is_true(LayoutEdit.rename(v, "  Por la noche  "))
        assert.are.equal("Por la noche", v.name)
        assert.is_true(LayoutEdit.rename(v, string.rep("ñ", 30)))
        assert.are.equal(string.rep("ñ", LayoutEdit.NAME_MAX), v.name)
        local ok, reason = LayoutEdit.rename(v, "   ")
        assert.is_false(ok)
        assert.are.equal("empty_name", reason)
    end)
end)
