--[[--
Action button (milestone M7): one button that runs any action of KOReader or of a plugin, with
the reader's own name and one of Hearth's icons (hearth/theme/icon_set.lua), set in its editor
(hearth/ui/action_editor.lua). From 1×1 to 2×2, as in the demo: the icon above its name, or
beside it when the button is wide and short. The "Plugin" widget is drawn the same way
(hearth/widgets/plugin.lua).
--]]

local CenterContainer = require("ui/widget/container/centercontainer")
local Geom = require("ui/geometry")
local Compat = require("hearth/core/compat")
local Flow = require("hearth/ui/components/flow")
local Icon = require("hearth/ui/components/icon")
local ShortcutList = require("hearth/core/shortcut_list")
local Shortcuts = require("hearth/widgets/shortcuts")
local TapArea = require("hearth/ui/components/tap_area")
local Text = require("hearth/ui/components/text")
local Tokens = require("hearth/theme/tokens")
local _ = require("hearth/core/i18n").gettext

local Action = {}

--- The name a button shows: its own, else what it opens, else "Action button" or "Plugin".
---@param button table from ShortcutList.button
---@return string
function Action.name(button)
    if button.name and button.name ~= "" then
        return button.name
    elseif button.kind == "plugin" then
        return button.plugin or _("Plugin")
    elseif ShortcutList.hasAction(button.action) then
        return Compat.actionName(button.action)
    end
    return _("Action button")
end

local function nameOpts(text, size, width, alignment)
    return {
        text = text,
        style = "option",
        size = size,
        alignment = alignment,
        line_height = 0.15,
        width = math.max(1, width),
    }
end

-- How tall the name is, up to two lines, `width` wide.
local function nameHeight(text, size, width)
    local box = Text.box(nameOpts(text, size, width, "center"))
    local height = math.min(box:getSize().h, 2 * box.line_height_px)
    box:free()
    return height
end

-- Two lines of the name at most, as the demo's line clamp, and no taller than `room`.
local function nameBox(text, size, width, alignment, room)
    local opts = nameOpts(text, size, width, alignment)
    -- Lines measured with the box's own line height
    -- (koreader/frontend/ui/widget/textboxwidget.lua:151).
    local box = Text.box(opts)
    local most = math.max(1, math.min(2 * box.line_height_px, room))
    if box:getSize().h <= most then
        return box
    end
    box:free()
    opts.max_height = most
    return Text.box(opts)
end

--- A button `w` × `h` pixels: its icon and name, opening what it opens when tapped.
---@param ctx table
---@param w integer
---@param h integer
---@param button table from ShortcutList.button
---@return table widget
function Action.draw(ctx, w, h, button)
    local name = Action.name(button)
    local iw, ih = Tokens.toDesign(w), Tokens.toDesign(h)
    -- The demo's rules, in design pixels: a 2×1 button lies on its side.
    local row = iw >= 2 * ih
    local big = iw >= 300 and ih >= 250
    local gap = Tokens.px(row and 20 or big and 16 or 8)
    local text_size = big and 34 or row and 30 or 24
    local content
    if row then
        local icon = Icon.build(button.icon, math.max(16, math.floor(math.min(ih * 0.8, 96))))
        local text = nameBox(name, text_size, w - icon:getSize().w - gap, "left", h)
        content = Flow.row(gap, { icon, text })
    else
        local side = math.min(iw * 0.6, (ih - (big and 52 or 40)) * 0.85, big and 160 or 84)
        -- A name on two lines takes room from the icon, down to two thirds of it.
        local fit = Tokens.toDesign(h - gap - nameHeight(name, text_size, w)) - 1
        side = math.max(16, math.floor(math.max(side * 2 / 3, math.min(side, fit))))
        local icon = Icon.build(button.icon, side)
        local text = nameBox(name, text_size, w, "center", h - icon:getSize().h - gap)
        content = Flow.column(gap, { icon, text }, "center")
    end
    content = CenterContainer:new { dimen = Geom:new { w = w, h = h }, content }
    return TapArea.wrap(content, function()
        Shortcuts.run(ctx, button)
    end)
end

--- Widget contract (docs/ARQUITECTURA.md): content for a card's inner `w` × `h` pixels.
function Action.build(ctx, w, h, config)
    return Action.draw(ctx, w, h, ShortcutList.button(config))
end

return Action
