--[[--
The bars of the library, as in its demo: the header (title and round buttons: search, covers
or list, KOReader's folders, back to Hearth's home), the filter row with the sort button on
its right (or the search field while searching), and the footer with the page arrows.
--]]

local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local LeftContainer = require("ui/widget/container/leftcontainer")
local OverlapGroup = require("ui/widget/overlapgroup")
local Flow = require("hearth/ui/components/flow")
local Icon = require("hearth/ui/components/icon")
local PillButton = require("hearth/ui/components/pill_button")
local TapArea = require("hearth/ui/components/tap_area")
local Text = require("hearth/ui/components/text")
local Tokens = require("hearth/theme/tokens")
local _ = require("hearth/core/i18n").gettext
local N_ = require("hearth/core/i18n").ngettext
local T = require("ffi/util").template

local LibraryBar = {}

--- Names of the filters, in LibraryQuery.FILTERS order.
---@return table
function LibraryBar.filterNames()
    return {
        all = _("All"),
        reading = _("Reading"),
        new = _("To read"),
        complete = _("Completed"),
        favorites = _("Favorites"),
    }
end

local function round(icon, on_tap, filled)
    return PillButton.build {
        icon = icon,
        icon_size = Tokens.size.icon,
        width = Tokens.px(Tokens.size.button_h),
        filled = filled,
        on_tap = on_tap,
    }
end

-- Places `left` and `right` on a row `width` × `height`, each centered on its height.
local function spread(width, height, left, right)
    local row = OverlapGroup:new {
        dimen = Geom:new { w = width, h = height },
        allow_mirroring = false,
    }
    if left then
        left.overlap_offset = { 0, math.floor((height - left:getSize().h) / 2) }
        row[#row + 1] = left
    end
    if right then
        local size = right:getSize()
        right.overlap_offset = { width - size.w, math.floor((height - size.h) / 2) }
        row[#row + 1] = right
    end
    return row
end

--- The header row, `width` wide; its items sit on its bottom edge, as in the home screen.
---@param state table searching, mode
---@param actions table search, toggleMode, folders, home
---@return table widget
function LibraryBar.header(width, state, actions)
    local height = Tokens.px(Tokens.size.header_h)
    local right = Flow.row(Tokens.px(Tokens.size.header_gap), {
        round("search", actions.search, state.searching),
        round(state.mode == "grid" and "list" or "view", actions.toggleMode),
        round("folder", actions.folders),
        round("home", actions.home),
    })
    local right_size = right:getSize()
    local title = Text.line {
        text = _("Library"),
        style = "title",
        max_width = width - right_size.w - Tokens.px(Tokens.size.gap),
    }
    title.overlap_offset = { 0, height - title:getSize().h }
    right.overlap_offset = { width - right_size.w, height - right_size.h }
    return OverlapGroup:new {
        dimen = Geom:new { w = width, h = height },
        allow_mirroring = false,
        title,
        right,
    }
end

local function chip(text, filled, on_tap)
    return PillButton.build {
        text = text,
        text_style = "control",
        height = Tokens.size.chip_h,
        pad = Tokens.size.chip_pad,
        filled = filled,
        on_tap = on_tap,
    }
end

local function filterRow(width, state, actions, filters)
    local names = LibraryBar.filterNames()
    local chips = {}
    for i, key in ipairs(filters) do
        chips[i] = chip(names[key], key == state.filter, function()
            actions.filter(key)
        end)
    end
    local row = Flow.row(Tokens.px(Tokens.size.button_gap), chips)
    local sort = PillButton.build {
        text = state.sort_name,
        text_style = "control",
        icon = "sort",
        height = Tokens.size.chip_h,
        pad = Tokens.size.chip_pad,
        on_tap = actions.sort,
    }
    -- Too narrow for the sort button's label (a larger font, a longer translation): its icon.
    if row:getSize().w + Tokens.px(Tokens.size.header_gap) + sort:getSize().w > width then
        sort = PillButton.build {
            icon = "sort",
            width = Tokens.px(Tokens.size.chip_h),
            height = Tokens.size.chip_h,
            on_tap = actions.sort,
        }
    end
    return spread(width, Tokens.px(Tokens.size.chip_h), row, sort)
end

-- The search on screen: a field with the words searched, which edits them when tapped, and a
-- button that ends the search.
local function searchRow(width, state, actions)
    local h = Tokens.px(Tokens.size.chip_h)
    local close = PillButton.build {
        icon = "close",
        width = h,
        height = Tokens.size.chip_h,
        on_tap = actions.endSearch,
    }
    local field_w = width - close:getSize().w - Tokens.px(Tokens.size.header_gap)
    local border = Tokens.px(Tokens.size.border)
    local pad = Tokens.px(Tokens.size.field_pad)
    local icon = Icon.build("search", Tokens.size.icon)
    local words = Text.line {
        text = state.search,
        style = "hint",
        max_width = field_w - 2 * (border + pad) - icon:getSize().w - Tokens.px(12),
    }
    local field = FrameContainer:new {
        background = Tokens.color.card,
        color = Tokens.color.ink,
        bordersize = border,
        radius = math.floor(h / 2),
        padding = 0,
        padding_left = pad,
        padding_right = pad,
        LeftContainer:new {
            dimen = Geom:new { w = field_w - 2 * (border + pad), h = h - 2 * border },
            HorizontalGroup:new {
                align = "center",
                icon,
                HorizontalSpan:new { width = Tokens.px(12) },
                words,
            },
        },
    }
    return spread(width, h, TapArea.wrap(field, actions.search), close)
end

--- The row under the header, `width` wide: filters and sort, or the search.
---@param state table filter, sort_name, search (nil when not searching)
---@param actions table filter(key), sort, search, endSearch
---@param filters string[] LibraryQuery.FILTERS
---@return table widget
function LibraryBar.toolbar(width, state, actions, filters)
    if state.search then
        return searchRow(width, state, actions)
    end
    return filterRow(width, state, actions, filters)
end

--- What the footer says after the page: "32 books", "4 of 32 books" or "3 results".
---@param shown integer books listed
---@param total integer books in the library
---@param search string|nil the words searched, if any
---@param filter string the filter chosen
---@return string
function LibraryBar.countText(shown, total, search, filter)
    if search then
        return T(N_("%1 result", "%1 results", shown), shown)
    elseif filter == "all" then
        return T(N_("%1 book", "%1 books", shown), shown)
    end
    return T(N_("%1 of %2 book", "%1 of %2 books", total), shown, total)
end

--- The footer, `width` × `height`: previous page, "Page 1 of 3 · 32 books", next page.
---@param page integer
---@param pages integer
---@param count_text string
---@param actions table previous, next
---@return table widget
function LibraryBar.footer(width, height, page, pages, count_text, actions)
    local function arrow(icon, enabled, on_tap)
        return PillButton.build {
            icon = icon,
            icon_size = Tokens.size.icon,
            width = Tokens.px(Tokens.size.button_h),
            enabled = enabled,
            on_tap = on_tap,
        }
    end
    local previous = arrow("chevron-left", page > 1, actions.previous)
    local next = arrow("chevron-right", page < pages, actions.next)
    local text_w = width - 2 * (previous:getSize().w + Tokens.px(Tokens.size.gap))
    local page_text = Text.line {
        text = T(_("Page %1 of %2"), page, pages),
        style = "control",
        max_width = text_w,
    }
    local middle = Flow.row(0, {
        page_text,
        Text.line {
            text = " · " .. count_text,
            style = "caption",
            color = "muted",
            max_width = text_w - page_text:getSize().w,
        },
    })
    local row = spread(width, height, previous, next)
    local size = middle:getSize()
    middle.overlap_offset = { math.floor((width - size.w) / 2), math.floor((height - size.h) / 2) }
    row[#row + 1] = middle
    return row
end

return LibraryBar
