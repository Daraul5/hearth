--[[--
Header of the home screen outside the edit mode, as in the demos: the view title on the left;
"index / count" and the round buttons on the right, all on the bottom edge of the row.
--]]

local Geom = require("ui/geometry")
local OverlapGroup = require("ui/widget/overlapgroup")
local Chip = require("hearth/ui/components/chip")
local Flow = require("hearth/ui/components/flow")
local PillButton = require("hearth/ui/components/pill_button")
local Text = require("hearth/ui/components/text")
local Tokens = require("hearth/theme/tokens")
local T = require("ffi/util").template

local ViewHeader = {}

--- The header row, `width` wide.
---@param title string the view's name
---@param index integer
---@param count integer
---@param width integer
---@param actions table on_library and on_edit
---@param chips boolean|nil over a wallpaper: the title and the right group on pills (rule C19)
---@return table widget
function ViewHeader.build(title, index, count, width, actions, chips)
    local size = Tokens.size
    local height = Tokens.px(size.header_h)
    local gap = Tokens.px(size.header_gap)
    local right = Flow.row(gap, {
        Text.line { text = T("%1 / %2", index, count), style = "caption", color = "muted" },
        -- Not in the demos, where the library is a shortcut: kept so that Hearth can always be
        -- left, even with no shortcuts widget on any view.
        PillButton.round("library", actions.on_library),
        PillButton.round("edit", actions.on_edit),
    })
    if chips then
        right = Chip.wrap(right, {
            top = size.chip_group_pad,
            right = size.chip_group_pad,
            bottom = size.chip_group_pad,
            left = size.chip_group_pad_left,
        })
    end
    local right_size = right:getSize()
    local room = width - right_size.w - Tokens.px(size.gap)
    if chips then
        room = room - Tokens.px(2 * (size.chip_title_pad_h + size.border))
    end
    local left = Text.line { text = title, style = "title", max_width = room }
    if chips then
        left = Chip.wrap(left, {
            top = size.chip_title_pad_top,
            right = size.chip_title_pad_h,
            bottom = size.chip_title_pad_bottom,
            left = size.chip_title_pad_h,
        })
    end
    left.overlap_offset = { 0, height - left:getSize().h }
    right.overlap_offset = { width - right_size.w, height - right_size.h }
    return OverlapGroup:new {
        dimen = Geom:new { w = width, h = height },
        allow_mirroring = false,
        left,
        right,
    }
end

return ViewHeader
