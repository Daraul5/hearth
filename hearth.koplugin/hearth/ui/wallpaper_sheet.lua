--[[--
"Wallpaper" sheet of the edit mode (milestone M8), opened from the view sheet: the choices of
the demos as thumbnails, a page at a time (General, None, Hearth's wallpapers, then the
reader's), the arrows and dots that turn the pages, "Use on every view", and where to copy
pictures on the Kindle. The files are read again each time the sheet opens, so a picture
copied there shows up without restarting.
--]]

local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local Widget = require("ui/widget/widget")
local Flow = require("hearth/ui/components/flow")
local PillButton = require("hearth/ui/components/pill_button")
local SheetParts = require("hearth/ui/sheet_parts")
local TapArea = require("hearth/ui/components/tap_area")
local Text = require("hearth/ui/components/text")
local Tokens = require("hearth/theme/tokens")
local WallpaperImage = require("hearth/ui/wallpaper_image")
local Wallpapers = require("hearth/core/wallpapers")
local _ = require("hearth/core/i18n").gettext
local T = require("ffi/util").template

local WallpaperSheet = {}

-- At most this many thumbnails on a page, as many as fit in one row of the demos.
local MOST_PER_PAGE = 8

--- How many thumbnails fit in a row `width` wide.
---@param width integer
---@return integer
function WallpaperSheet.perPage(width)
    local size = Tokens.size
    local each = Tokens.px(size.wall_thumb_w) + Tokens.px(size.wall_thumb_gap)
    local fit = math.floor((width + Tokens.px(size.wall_thumb_gap)) / each)
    return math.max(1, math.min(MOST_PER_PAGE, fit))
end

--- The choices, in order: General (the global wallpaper), None, then every wallpaper.
---@param catalog table[] hearth/core/wallpapers.lua catalog
---@param global string|nil the global wallpaper
---@return table[] choices: choice (what the view keeps), label, path (of its picture)
function WallpaperSheet.choices(catalog, global)
    local general = Wallpapers.find(catalog, global)
    local list = {
        { choice = nil, label = _("General"), path = general and general.path },
        { choice = Wallpapers.NONE, label = _("None") },
    }
    for _, entry in ipairs(catalog) do
        list[#list + 1] = { choice = entry.key, label = entry.label, path = entry.path }
    end
    return list
end

-- Whether `item` is what the view keeps now.
local function isChosen(item, own)
    if item.choice == nil or own == nil then
        return item.choice == own
    end
    return item.choice:lower() == own:lower()
end

-- A thumbnail and its name: a thick ink line around the chosen one.
local function thumbnail(edit, item, chosen)
    local size = Tokens.size
    local w, h = Tokens.px(size.wall_thumb_w), Tokens.px(size.wall_thumb_h)
    local line = Tokens.px(chosen and size.selected_line or size.border)
    local inner_w, inner_h = w - 2 * line, h - 2 * line
    local bb = item.path and edit:thumbnail(item.path, inner_w, inner_h)
    local picture = bb and WallpaperImage.widget(bb, inner_w, inner_h, false)
        or Widget:new { dimen = Geom:new { w = inner_w, h = inner_h } }
    local box = FrameContainer:new {
        background = Tokens.color.bg,
        color = chosen and Tokens.color.ink or Tokens.color.line,
        bordersize = line,
        radius = Tokens.px(size.wall_thumb_radius),
        padding = 0,
        picture,
    }
    local name = Text.line {
        text = item.label,
        style = chosen and "control" or "caption",
        max_width = w,
    }
    local column = Flow.column(Tokens.px(size.wall_label_gap), { box, name }, "center")
    return TapArea.wrap(column, function()
        edit:pickWallpaper(item.choice)
    end)
end

-- One page of thumbnails, and the arrows and dots under them when there are more pages.
local function thumbnails(edit, width)
    local items = edit:wallpaperChoices()
    local per_page = WallpaperSheet.perPage(width)
    local pages, page = Wallpapers.pages(#items, per_page, edit.wallpaper_page)
    edit.wallpaper_page = page
    local own = edit:view().wallpaper
    local row = {}
    for i = (page - 1) * per_page + 1, math.min(#items, page * per_page) do
        row[#row + 1] = thumbnail(edit, items[i], isChosen(items[i], own))
    end
    local blocks = { Flow.row(Tokens.px(Tokens.size.wall_thumb_gap), row) }
    if pages > 1 then
        blocks[2] = SheetParts.pager(width, page, pages, function(next_page)
            edit:turnWallpapers(next_page)
        end)
    end
    return Flow.column(Tokens.px(Tokens.size.sheet_gap), blocks)
end

--- The page of the choices where the view's own one is.
---@param items table[] from choices()
---@param own string|nil the view's choice
---@param width integer
---@return integer
function WallpaperSheet.pageOf(items, own, width)
    local per_page = WallpaperSheet.perPage(width)
    for i, item in ipairs(items) do
        if isChosen(item, own) then
            return math.floor((i - 1) / per_page) + 1
        end
    end
    return 1
end

-- Where to copy pictures on the Kindle, as in the demos.
local function hint()
    return T(
        _("On the Kindle: copy PNG or JPG pictures to %1 and they show up here by themselves."),
        "koreader/settings/hearth/wallpapers/"
    ) .. " " .. T(_("If you add “%1”, it is used in night mode."), _("name-night.png"))
end

--- Content of the sheet, `width` wide.
---@param edit table the edit mode
---@param width integer
---@return table widget
function WallpaperSheet.build(edit, width)
    return Flow.column(Tokens.px(Tokens.size.sheet_gap), {
        SheetParts.titleRow(_("Wallpaper"), width, function()
            edit:openSheet("view")
        end, T(_("View %1"), edit:index())),
        thumbnails(edit, width),
        PillButton.build {
            text = _("Use on every view"),
            text_style = "control",
            on_tap = function()
                edit:wallpaperEverywhere()
            end,
        },
        SheetParts.note(hint(), width),
    })
end

return WallpaperSheet
