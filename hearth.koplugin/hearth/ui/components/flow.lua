--[[--
Widgets in rows that wrap: as many per row as fit in `width`, then the next row. Groups are
built complete, because they measure themselves once (koreader/frontend/ui/widget/
verticalgroup.lua:15).
--]]

local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")

local Flow = {}

--- Items side by side on one row, with `gap` between them.
---@param gap integer screen px
---@param items table[] widgets
---@return table widget
function Flow.row(gap, items)
    local line = { align = "center" }
    for i, item in ipairs(items) do
        if i > 1 then
            line[#line + 1] = HorizontalSpan:new { width = gap }
        end
        line[#line + 1] = item
    end
    return HorizontalGroup:new(line)
end

--- Items one under the other, with `gap` between them.
---@param gap integer screen px
---@param items table[] widgets
---@param align string|nil "left" (default), "center" or "right"
---@return table widget
function Flow.column(gap, items, align)
    local column = { align = align or "left" }
    for i, item in ipairs(items) do
        if i > 1 then
            column[#column + 1] = VerticalSpan:new { width = gap }
        end
        column[#column + 1] = item
    end
    return VerticalGroup:new(column)
end

--- Lays out `items` left to right, wrapping into rows.
---@param width integer screen px
---@param gap integer screen px between items and between rows
---@param items table[] widgets
---@return table widget
function Flow.build(width, gap, items)
    local rows, row, used = {}, {}, 0
    for _, item in ipairs(items) do
        local w = item:getSize().w
        if #row > 0 and used + gap + w > width then
            rows[#rows + 1] = Flow.row(gap, row)
            row, used = {}, 0
        end
        used = used + (#row > 0 and gap or 0) + w
        row[#row + 1] = item
    end
    if #row > 0 then
        rows[#rows + 1] = Flow.row(gap, row)
    end
    return Flow.column(gap, rows)
end

return Flow
