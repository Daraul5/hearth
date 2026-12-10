--[[--
Edits of views and widgets for the edit mode: move, resize, add, remove, send to another view,
and add, rename, reorder, resize or delete views. Pure: no KOReader modules, so
spec/layout_edit_spec.lua tests every rule (rule A3).

Each edit changes the tables it is given in place and returns `true, details` when done, or
`false, reason, details` when it is not allowed; the tables are then left untouched. The
reasons are codes that the edit mode turns into translated messages.
--]]

local Grid = require("hearth/core/grid")
local Registry = require("hearth/core/registry")
local Schema = require("hearth/core/schema")

local LayoutEdit = {}

-- Longest view name, in characters (the demos cut it at 24).
LayoutEdit.NAME_MAX = 24

local function findWidget(view, id)
    for i, widget in ipairs(view.widgets) do
        if widget.id == id then
            return widget, i
        end
    end
    return nil
end

-- Size limits of a widget type, in cells. Unknown types (kept from a newer Hearth) may take
-- any size that fits the grid.
local function limits(widget_type, view)
    local entry = Registry.get(widget_type)
    if entry then
        return entry.min, entry.max, entry.default
    end
    return { 1, 1 }, { view.cols, view.rows }, { 1, 1 }
end

-- A new id, unused in every view: "w7" after "w6", "v4" after "v3".
local function newId(views, prefix, field)
    local highest = 0
    for _, view in ipairs(views) do
        local items = field == "views" and { view } or view.widgets
        for _, item in ipairs(items) do
            local n = tonumber(tostring(item.id):match("^" .. prefix .. "(%d+)$"))
            if n and n > highest then
                highest = n
            end
        end
    end
    return prefix .. (highest + 1)
end

--- The widget with this id, or nil.
---@param view table
---@param id string
---@return table|nil
function LayoutEdit.widget(view, id)
    return (findWidget(view, id))
end

--- The widget that covers cell (x, y), or nil.
---@return table|nil
function LayoutEdit.widgetAt(view, x, y)
    for _, widget in ipairs(view.widgets) do
        if
            x >= widget.x
            and x < widget.x + widget.w
            and y >= widget.y
            and y < widget.y + widget.h
        then
            return widget
        end
    end
    return nil
end

--- Whether the widget could grow or shrink by (dw, dh) cells, and why not.
---@return boolean ok, string|nil reason "min_size", "max_size" or "no_room", table|nil limit
function LayoutEdit.checkResize(view, id, dw, dh)
    local widget = findWidget(view, id)
    if not widget then
        return false, "no_widget"
    end
    local min, max = limits(widget.type, view)
    local w, h = widget.w + dw, widget.h + dh
    if w < min[1] or h < min[2] then
        return false, "min_size", min
    end
    if w > max[1] or h > max[2] then
        return false, "max_size", max
    end
    if not Grid.canPlace(view, { x = widget.x, y = widget.y, w = w, h = h }, id) then
        return false, "no_room"
    end
    return true
end

--- Grows or shrinks a widget by (dw, dh) cells, keeping its top left corner.
function LayoutEdit.resize(view, id, dw, dh)
    local ok, reason, limit = LayoutEdit.checkResize(view, id, dw, dh)
    if not ok then
        return false, reason, limit
    end
    local widget = findWidget(view, id)
    widget.w, widget.h = widget.w + dw, widget.h + dh
    return true
end

--- What moving the widget's top left corner to cell (x, y) would do: "free" when it fits
--- there, "swap" when a widget of the same size starts there (they trade places), or nil.
---@return string|nil kind, table|nil other the widget it would swap with
function LayoutEdit.moveTarget(view, widget, x, y)
    if x == widget.x and y == widget.y then
        return nil
    end
    if Grid.canPlace(view, { x = x, y = y, w = widget.w, h = widget.h }, widget.id) then
        return "free"
    end
    for _, other in ipairs(view.widgets) do
        if
            other.id ~= widget.id
            and other.x == x
            and other.y == y
            and other.w == widget.w
            and other.h == widget.h
        then
            return "swap", other
        end
    end
    return nil
end

--- Whether the widget has any cell to move to, free or to swap.
---@return boolean
function LayoutEdit.canMove(view, widget)
    for y = 1, view.rows do
        for x = 1, view.cols do
            if LayoutEdit.moveTarget(view, widget, x, y) then
                return true
            end
        end
    end
    return false
end

--- Moves a widget to cell (x, y), trading places with a widget of the same size there.
---@return boolean ok, string|nil reason, table|nil details { swapped = other widget }
function LayoutEdit.moveTo(view, id, x, y)
    local widget = findWidget(view, id)
    if not widget then
        return false, "no_widget"
    end
    local kind, other = LayoutEdit.moveTarget(view, widget, x, y)
    if not kind then
        return false, "cell_taken"
    end
    if other then
        other.x, other.y = widget.x, widget.y
    end
    widget.x, widget.y = x, y
    return true, { swapped = other }
end

--- Removes a widget from its view.
function LayoutEdit.remove(view, id)
    local _, index = findWidget(view, id)
    if not index then
        return false, "no_widget"
    end
    table.remove(view.widgets, index)
    return true
end

--- Sends a widget to the next view (the first one after the last), into its first free spot;
--- at its smallest size when its own does not fit.
---@return boolean ok, string|nil reason, table details { index = target view }
function LayoutEdit.toNextView(views, index, id)
    if #views < 2 then
        return false, "one_view"
    end
    local view = views[index]
    local widget = findWidget(view, id)
    if not widget then
        return false, "no_widget"
    end
    local target_index = index % #views + 1
    local target = views[target_index]
    local min = limits(widget.type, target)
    local spot = Grid.findFree(target, widget.w, widget.h) or Grid.findFree(target, min[1], min[2])
    if not spot then
        return false, "no_room_in_view", { index = target_index }
    end
    LayoutEdit.remove(view, id)
    widget.x, widget.y, widget.w, widget.h = spot.x, spot.y, spot.w, spot.h
    target.widgets[#target.widgets + 1] = widget
    return true, { index = target_index }
end

--- Adds a new view right after view `index`, empty.
---@param name string the new view's name
---@return boolean ok, nil, table details { index = new view }
function LayoutEdit.newView(views, index, name)
    local view = {
        id = newId(views, "v", "views"),
        name = name,
        cols = Schema.DEFAULT_COLS,
        rows = Schema.DEFAULT_ROWS,
        widgets = {},
    }
    table.insert(views, index + 1, view)
    return true, { index = index + 1 }
end

--- Adds a widget of a type to view `index`: in its first free spot at its default size, or at
--- its smallest size; when neither fits, in a new view right after it.
---@param new_view_name string name for that new view, if one is needed
---@return boolean ok, nil, table details { index = its view, id = its id, new_view = boolean }
function LayoutEdit.add(views, index, widget_type, new_view_name)
    local view = views[index]
    local min, _, default = limits(widget_type, view)
    local id = newId(views, "w", "widgets")
    local spot = Grid.findFree(view, default[1], default[2]) or Grid.findFree(view, min[1], min[2])
    local new_view = false
    if not spot then
        local _, details = LayoutEdit.newView(views, index, new_view_name)
        index, view, new_view = details.index, views[details.index], true
        spot = Grid.findFree(view, default[1], default[2])
            or { x = 1, y = 1, w = min[1], h = min[2] }
    end
    view.widgets[#view.widgets + 1] = {
        id = id,
        type = widget_type,
        x = spot.x,
        y = spot.y,
        w = spot.w,
        h = spot.h,
        config = {},
    }
    return true, { index = index, id = id, new_view = new_view }
end

--- Moves view `index` one place to the left (dir -1) or right (dir 1).
---@return boolean ok, string|nil reason "first" or "last", table details { index = its new index }
function LayoutEdit.moveView(views, index, dir)
    local target = index + dir
    if target < 1 then
        return false, "first"
    end
    if target > #views then
        return false, "last"
    end
    views[index], views[target] = views[target], views[index]
    return true, { index = target }
end

--- Whether the grid could gain or lose columns and rows, and why not.
---@return boolean ok, string|nil reason "cols_range", "rows_range" or "widgets_outside"
function LayoutEdit.checkGrid(view, dcols, drows)
    local cols, rows = view.cols + dcols, view.rows + drows
    if cols < Grid.MIN_COLS or cols > Grid.MAX_COLS then
        return false, "cols_range"
    end
    if rows < Grid.MIN_ROWS or rows > Grid.MAX_ROWS then
        return false, "rows_range"
    end
    for _, widget in ipairs(view.widgets) do
        if widget.x + widget.w - 1 > cols or widget.y + widget.h - 1 > rows then
            return false, "widgets_outside"
        end
    end
    return true
end

--- Changes the grid of a view by (dcols, drows), never leaving a widget outside.
function LayoutEdit.resizeGrid(view, dcols, drows)
    local ok, reason = LayoutEdit.checkGrid(view, dcols, drows)
    if not ok then
        return false, reason
    end
    view.cols, view.rows = view.cols + dcols, view.rows + drows
    return true
end

--- Deletes view `index` with its widgets; the only view cannot go.
---@return boolean ok, string|nil reason "only_view", table details { index = view to show }
function LayoutEdit.deleteView(views, index)
    if #views < 2 then
        return false, "only_view"
    end
    table.remove(views, index)
    return true, { index = math.max(1, index - 1) }
end

--- Renames a view: spaces trimmed, cut at NAME_MAX characters (UTF-8 aware).
---@return boolean ok, string|nil reason "empty_name"
function LayoutEdit.rename(view, name)
    name = tostring(name or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if name == "" then
        return false, "empty_name"
    end
    local chars = {}
    for char in name:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
        if #chars == LayoutEdit.NAME_MAX then
            break
        end
        chars[#chars + 1] = char
    end
    view.name = table.concat(chars)
    return true
end

return LayoutEdit
