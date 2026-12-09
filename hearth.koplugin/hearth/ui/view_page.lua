--[[--
One view of the home screen: its widgets laid out on its grid.

In milestone M2 no widget file exists yet, so every widget is drawn as a placeholder card with
its name and size. From M3 on, each widget file takes the place of its placeholder.
--]]

local Geom = require("ui/geometry")
local OverlapGroup = require("ui/widget/overlapgroup")
local Grid = require("hearth/core/grid")
local Names = require("hearth/widgets/names")
local Placeholder = require("hearth/ui/components/placeholder")
local Tokens = require("hearth/theme/tokens")

local ViewPage = {}

--- Builds a view's grid, `w` × `h` pixels.
---@param view table a view from the settings (hearth/core/schema.lua)
---@param w integer
---@param h integer
---@return table widget
function ViewPage.build(view, w, h)
    local area = { x = 0, y = 0, w = w, h = h }
    local gap = Tokens.px(Tokens.size.gap)
    local spec = {
        dimen = Geom:new { w = w, h = h },
        -- Mirroring would rewrite overlap_offset in place at every paint
        -- (koreader/frontend/ui/widget/overlapgroup.lua:70): the grid keeps the user's layout.
        allow_mirroring = false,
    }
    for _, item in ipairs(view.widgets) do
        local rect = Grid.pixelRect(area, view, item, gap)
        local card = Placeholder.build(rect.w, rect.h, Names.of(item.type), item)
        card.overlap_offset = { rect.x, rect.y }
        spec[#spec + 1] = card
    end
    -- Children go in the constructor: OverlapGroup measures them in init (overlapgroup.lua:42).
    return OverlapGroup:new(spec)
end

return ViewPage
