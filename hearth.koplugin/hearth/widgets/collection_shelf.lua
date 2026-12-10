--[[--
Shelf: the favorites collection as book spines standing on a shelf, with its count. Tapping it
opens Hearth's library with its "Favorites" filter (hearth/ui/library_screen.lua), not
KOReader's collection.
--]]

local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local LineWidget = require("ui/widget/linewidget")
local OverlapGroup = require("ui/widget/overlapgroup")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local Widget = require("ui/widget/widget")
local TapArea = require("hearth/ui/components/tap_area")
local Text = require("hearth/ui/components/text")
local Tokens = require("hearth/theme/tokens")
local _ = require("hearth/core/i18n").gettext
local N_ = require("hearth/core/i18n").ngettext
local T = require("ffi/util").template

local CollectionShelf = {}

local SHELF_LINE = 8 -- design px of the shelf board
local SPINE_GAP = 4 -- design px between spines

local function header(count, w)
    local left = Text.line { text = _("Favorites"), style = "label", color = "muted" }
    local right = Text.line {
        text = T(N_("%1 book", "%1 books", count), count),
        style = "caption",
        color = "muted",
    }
    local h = math.max(left:getSize().h, right:getSize().h)
    left.overlap_offset = { 0, h - left:getSize().h }
    right.overlap_offset = { w - right:getSize().w, h - right:getSize().h }
    return OverlapGroup:new {
        dimen = Geom:new { w = w, h = h },
        allow_mirroring = false,
        left,
        right,
    }
end

local function spine(index, avail)
    local shape = Tokens.spines[(index - 1) % #Tokens.spines + 1]
    local border = Tokens.px(Tokens.size.border)
    local w, h = Tokens.px(shape.w), math.floor(avail * shape.h) - Tokens.px(8)
    return FrameContainer:new {
        background = shape.color,
        color = Tokens.color.line,
        bordersize = border,
        padding = 0,
        Widget:new { dimen = Geom:new { w = w - 2 * border, h = math.max(1, h - 2 * border) } },
    }
end

local function spines(count, w, avail)
    local row = HorizontalGroup:new { align = "bottom" }
    local used, gap = 0, Tokens.px(SPINE_GAP)
    for i = 1, count do
        local book = spine(i, avail)
        local book_w = book:getSize().w
        if used + book_w + gap > w then
            break
        end
        row[#row + 1] = book
        row[#row + 1] = HorizontalSpan:new { width = gap }
        used = used + book_w + gap
    end
    return row
end

function CollectionShelf.build(ctx, w, h, config)
    local count = #ctx:favoriteBooks()
    local top = header(count, w)
    local avail = h - top:getSize().h - Tokens.px(Tokens.size.small_gap) - Tokens.px(SHELF_LINE)
    local shelf = VerticalGroup:new { align = "left" }
    if count > 0 then
        shelf[#shelf + 1] = spines(count, w, avail)
    else
        shelf[#shelf + 1] = Text.box {
            text = _("Mark books as favorites to fill this shelf."),
            style = "caption",
            color = "muted",
            width = w,
            max_height = math.max(1, avail),
        }
    end
    shelf[#shelf + 1] = LineWidget:new {
        background = Tokens.color.ink,
        dimen = Geom:new { w = w, h = Tokens.px(SHELF_LINE) },
    }
    -- The shelf stands on the bottom of the card. Groups are measured only once complete
    -- (koreader/frontend/ui/widget/verticalgroup.lua:15).
    local spacer = math.max(0, h - top:getSize().h - shelf:getSize().h)
    local group =
        VerticalGroup:new { align = "left", top, VerticalSpan:new { width = spacer }, shelf }
    return TapArea.wrap(group, function()
        ctx.actions.openLibrary("favorites")
    end)
end

return CollectionShelf
