--[[--
Shortcuts: icon buttons, each running KOReader actions (koreader/frontend/dispatcher.lua:1486),
never a copy of them (rule C8), or opening one of the reader's plugins
(hearth/ui/plugin_menu.lua). The five buttons of the demos (library, history, search, light and
KOReader's menu) until the reader edits them from the edit mode's "Settings"
(hearth/ui/shortcuts_editor.lua): up to six, each with its action or plugin, name and icon
(hearth/core/shortcut_list.lua). As many as fit are shown, one per 150 design px.
--]]

local CenterContainer = require("ui/widget/container/centercontainer")
local Geom = require("ui/geometry")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local Compat = require("hearth/core/compat")
local Icon = require("hearth/ui/components/icon")
local ShortcutList = require("hearth/core/shortcut_list")
local TapArea = require("hearth/ui/components/tap_area")
local Text = require("hearth/ui/components/text")
local Tokens = require("hearth/theme/tokens")
local _ = require("hearth/core/i18n").gettext

local Shortcuts = {}

--- The name of a button: its own, the name of a default one, or what it opens.
---@param item table from hearth/core/shortcut_list.lua
---@return string
function Shortcuts.label(item)
    if item.name and item.name ~= "" then
        return item.name
    elseif item.kind == "plugin" then
        return item.plugin or _("Plugin")
    end
    local presets = {
        library = _("Library"),
        history = _("History"),
        search = _("Search"),
        light = _("Light"),
        settings = _("Settings"),
    }
    return presets[item.preset] or Compat.actionName(item.action)
end

--- Opens what a button opens, its plugin or its actions, or says how to give it something.
---@param ctx table
---@param item table from hearth/core/shortcut_list.lua
function Shortcuts.run(ctx, item)
    if item.kind == "plugin" then
        if ShortcutList.ready(item) then
            ctx.actions.openPlugin(item.plugin)
        else
            ctx.actions.say(_("No plugin yet: long-press and tap “Settings”"))
        end
    elseif ShortcutList.hasAction(item.action) then
        ctx.actions.runAction(item.action)
    else
        ctx.actions.say(_("No action yet: long-press and tap “Settings”"))
    end
end

local function button(ctx, item, w, h, icon_size)
    local content = VerticalGroup:new {
        align = "center",
        Icon.build(item.icon, icon_size),
        VerticalSpan:new { width = Tokens.px(8) },
        Text.line { text = Shortcuts.label(item), style = "caption", max_width = w },
    }
    return TapArea.wrap(
        CenterContainer:new { dimen = Geom:new { w = w, h = h }, content },
        function()
            Shortcuts.run(ctx, item)
        end
    )
end

function Shortcuts.build(ctx, w, h, config)
    local items = ShortcutList.items(config)
    if #items == 0 then
        return CenterContainer:new {
            dimen = Geom:new { w = w, h = h },
            Text.box {
                text = _("No buttons: long-press and tap “Settings”"),
                style = "caption",
                color = "muted",
                alignment = "center",
                width = w,
                max_height = h,
            },
        }
    end
    local iw, ih = Tokens.toDesign(w), Tokens.toDesign(h)
    local count = math.max(1, math.min(#items, math.floor(iw / 150)))
    local icon_size = ih >= 200 and 64 or 44
    local slot_w = math.floor(w / count)
    local group = HorizontalGroup:new { align = "center" }
    for i = 1, count do
        group[#group + 1] = button(ctx, items[i], slot_w, h, icon_size)
    end
    return group
end

return Shortcuts
