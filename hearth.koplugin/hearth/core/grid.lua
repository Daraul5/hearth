--[[--
Grid math of a Hearth view. Pure: no KOReader modules, so spec/grid_spec.lua tests it (rule A3).

Cells count from 1: `x` is the column and `y` the row. A widget covers `w` × `h` cells
starting at (`x`, `y`).
--]]

local Grid = {}

-- Grid sizes a view may have (docs/ARQUITECTURA.md).
Grid.MIN_COLS, Grid.MAX_COLS = 2, 6
Grid.MIN_ROWS, Grid.MAX_ROWS = 3, 8

--- Whether a cell rectangle lies fully inside a view's grid.
---@param view table with cols and rows
---@param rect table with x, y, w and h, in cells
---@return boolean
function Grid.inBounds(view, rect)
    return rect.x >= 1
        and rect.y >= 1
        and rect.w >= 1
        and rect.h >= 1
        and rect.x + rect.w - 1 <= view.cols
        and rect.y + rect.h - 1 <= view.rows
end

--- Whether two cell rectangles share at least one cell.
---@param a table
---@param b table
---@return boolean
function Grid.overlaps(a, b)
    return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
end

--- Whether a rectangle fits in the view without covering another widget.
---@param view table with cols, rows and widgets
---@param rect table
---@param ignore_id string|nil id of the widget being moved, which may overlap itself
---@return boolean
function Grid.canPlace(view, rect, ignore_id)
    if not Grid.inBounds(view, rect) then
        return false
    end
    for _, widget in ipairs(view.widgets) do
        if widget.id ~= ignore_id and Grid.overlaps(widget, rect) then
            return false
        end
    end
    return true
end

--- First free spot for a `w` × `h` widget, reading row by row from the top left.
---@param view table
---@param w integer
---@param h integer
---@return table|nil rect with x, y, w and h, or nil when it does not fit anywhere
function Grid.findFree(view, w, h)
    for y = 1, view.rows - h + 1 do
        for x = 1, view.cols - w + 1 do
            local rect = { x = x, y = y, w = w, h = h }
            if Grid.canPlace(view, rect) then
                return rect
            end
        end
    end
    return nil
end

-- Pixel position where track `i` starts, when `count` tracks and their gaps fill `length`.
-- Rounding never adds up: the last track always ends exactly at origin + length.
local function trackStart(origin, length, gap, count, i)
    return origin + math.floor((i - 1) * (length + gap) / count)
end

--- Pixel rectangle of a cell rectangle inside the grid area of the screen.
---@param area table with x, y, w and h in pixels
---@param view table with cols and rows
---@param rect table with x, y, w and h in cells
---@param gap integer pixels between cells
---@return table pixels with x, y, w and h
function Grid.pixelRect(area, view, rect, gap)
    local left = trackStart(area.x, area.w, gap, view.cols, rect.x)
    local right = trackStart(area.x, area.w, gap, view.cols, rect.x + rect.w) - gap
    local top = trackStart(area.y, area.h, gap, view.rows, rect.y)
    local bottom = trackStart(area.y, area.h, gap, view.rows, rect.y + rect.h) - gap
    return { x = left, y = top, w = right - left, h = bottom - top }
end

--- The cell under the screen point (px, py), or nil outside the grid. A point on a gap
--- counts for the nearest cell.
---@param area table with x, y, w and h in pixels
---@param view table with cols and rows
---@param gap integer pixels between cells
---@return integer|nil x, integer|nil y the column and the row
function Grid.cellAt(area, view, px, py, gap)
    if px < area.x or py < area.y or px >= area.x + area.w or py >= area.y + area.h then
        return nil
    end
    local function track(origin, length, count, pos)
        local found = 1
        for i = 2, count do
            if trackStart(origin, length, gap, count, i) - gap / 2 <= pos then
                found = i
            end
        end
        return found
    end
    return track(area.x, area.w, view.cols, px), track(area.y, area.h, view.rows, py)
end

return Grid
