--[[--
Shortcuts: icon buttons for the library, history, search, light and KOReader's menu. As many
as fit (one per 150 design px), as in the demos. Each one runs a KOReader Dispatcher action
(koreader/frontend/dispatcher.lua:61-156), never a copy of it (rule C8).
--]]

local CenterContainer = require("ui/widget/container/centercontainer")
local Geom = require("ui/geometry")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local Icon = require("hearth/ui/components/icon")
local TapArea = require("hearth/ui/components/tap_area")
local Text = require("hearth/ui/components/text")
local Tokens = require("hearth/theme/tokens")
local _ = require("hearth/core/i18n").gettext

local Shortcuts = {}

-- `action` is a Dispatcher action id; the library is Hearth's own (hearth/ui/library_screen.lua).
local function shortcutList()
    return {
        { icon = "library", label = _("Library"), library = true },
        { icon = "history", label = _("History"), action = "history" },
        { icon = "search", label = _("Search"), action = "file_search" },
        { icon = "light", label = _("Light"), action = "show_frontlight_dialog" },
        { icon = "settings", label = _("Settings"), action = "show_menu" },
    }
end

local function button(ctx, shortcut, w, h, icon_size)
    local content = VerticalGroup:new {
        align = "center",
        Icon.build(shortcut.icon, icon_size),
        VerticalSpan:new { width = Tokens.px(8) },
        Text.line { text = shortcut.label, style = "caption", max_width = w },
    }
    return TapArea.wrap(
        CenterContainer:new { dimen = Geom:new { w = w, h = h }, content },
        function()
            if shortcut.library then
                ctx.actions.openLibrary()
            else
                ctx.actions.runAction(shortcut.action)
            end
        end
    )
end

function Shortcuts.build(ctx, w, h, config)
    local iw, ih = Tokens.toDesign(w), Tokens.toDesign(h)
    local count = math.max(1, math.min(5, math.floor(iw / 150)))
    local icon_size = ih >= 200 and 64 or 44
    local list = shortcutList()
    local slot_w = math.floor(w / count)
    local group = HorizontalGroup:new { align = "center" }
    for i = 1, count do
        group[#group + 1] = button(ctx, list[i], slot_w, h, icon_size)
    end
    return group
end

return Shortcuts
