--[[--
One view of the home screen: its widgets laid out on its grid, each one on its card.

Widgets are built through their module (hearth/widgets/<type>.lua, listed in the registry)
inside pcall: a widget that fails is drawn as a broken card and logged, never taking the
home screen down with it (rule B5). Types without a module yet get a placeholder.
--]]

local Geom = require("ui/geometry")
local OverlapGroup = require("ui/widget/overlapgroup")
local logger = require("logger")
local Card = require("hearth/ui/components/card")
local EditOverlay = require("hearth/ui/edit_overlay")
local Grid = require("hearth/core/grid")
local Names = require("hearth/widgets/names")
local Placeholder = require("hearth/ui/components/placeholder")
local Registry = require("hearth/core/registry")
local Tokens = require("hearth/theme/tokens")

local ViewPage = {}

-- The card of one widget, `w` × `h` pixels.
local function widgetCard(item, w, h, ctx)
    local entry = Registry.get(item.type)
    if not entry or not entry.module then
        return Placeholder.build(w, h, Names.of(item.type), item)
    end
    local inner_w, inner_h = Card.innerSize(w, h)
    local ok, content = pcall(function()
        return require(entry.module).build(ctx, inner_w, inner_h, item.config or {})
    end)
    if not ok then
        logger.warn("Hearth: widget", item.type, item.id, "failed to build:", content)
        return Placeholder.broken(w, h, Names.of(item.type))
    end
    return Card.build(w, h, content, "left")
end

--- Builds a view's grid, `w` × `h` pixels.
---@param view table a view from the settings (hearth/core/schema.lua)
---@param w integer
---@param h integer
---@param ctx table what widgets get (hearth/data/context.lua)
---@param edit table|nil in the edit mode: selected (widget id or nil), moving (boolean), and
--- filled (empty cells filled with the background, over a wallpaper)
---@return table widget
---@return table[] rects screen rectangles, relative to the grid, of widgets that change every
---minute (the clock, the battery), so the home screen can refresh only those
function ViewPage.build(view, w, h, ctx, edit)
    local area = { x = 0, y = 0, w = w, h = h }
    local gap = Tokens.px(Tokens.size.gap)
    local spec = {
        dimen = Geom:new { w = w, h = h },
        -- Mirroring would rewrite overlap_offset in place at every paint
        -- (koreader/frontend/ui/widget/overlapgroup.lua:70): the grid keeps the user's layout.
        allow_mirroring = false,
    }
    local function add(widgets)
        for _, widget in ipairs(widgets) do
            spec[#spec + 1] = widget
        end
    end
    if edit then
        add(EditOverlay.emptyCells(view, area, gap, edit.filled))
    end
    local every_minute = {}
    for _, item in ipairs(view.widgets) do
        local rect = Grid.pixelRect(area, view, item, gap)
        local card = widgetCard(item, rect.w, rect.h, ctx)
        card.overlap_offset = { rect.x, rect.y }
        spec[#spec + 1] = card
        local entry = Registry.get(item.type)
        if entry and entry.every_minute then
            every_minute[#every_minute + 1] = rect
        end
    end
    if edit then
        add(EditOverlay.marks(view, area, gap, edit))
    end
    -- Children go in the constructor: OverlapGroup measures them in init (overlapgroup.lua:42).
    return OverlapGroup:new(spec), every_minute
end

return ViewPage
