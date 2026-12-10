--[[--
Pieces shared by the sheets of the edit mode (hearth/ui/widget_picker.lua, view_menu.lua):
the title row with its close button, and the labels of each block.
--]]

local Geom = require("ui/geometry")
local OverlapGroup = require("ui/widget/overlapgroup")
local Flow = require("hearth/ui/components/flow")
local PillButton = require("hearth/ui/components/pill_button")
local Text = require("hearth/ui/components/text")
local Tokens = require("hearth/theme/tokens")

local SheetParts = {}

--- Title on the left, round close button on the right.
---@param title string
---@param width integer
---@param on_close function
---@return table widget
function SheetParts.titleRow(title, width, on_close)
    local close = PillButton.round("close", on_close)
    local close_size = close:getSize()
    local text = Text.line {
        text = title,
        style = "sheet_title",
        max_width = width - close_size.w - Tokens.px(Tokens.size.header_gap),
    }
    local h = math.max(close_size.h, text:getSize().h)
    text.overlap_offset = { 0, math.floor((h - text:getSize().h) / 2) }
    close.overlap_offset = { width - close_size.w, math.floor((h - close_size.h) / 2) }
    return OverlapGroup:new {
        dimen = Geom:new { w = width, h = h },
        allow_mirroring = false,
        text,
        close,
    }
end

--- A block with a label above it.
---@param label string
---@param content table
---@return table widget
function SheetParts.labeled(label, content)
    return Flow.column(Tokens.px(Tokens.size.label_gap), {
        Text.line { text = label, style = "label", color = "muted" },
        content,
    })
end

--- A muted note, `width` wide, on the card of the sheet.
---@param text string
---@param width integer
---@return table widget
function SheetParts.note(text, width)
    return Text.box { text = text, style = "caption", color = "muted", width = width }
end

return SheetParts
