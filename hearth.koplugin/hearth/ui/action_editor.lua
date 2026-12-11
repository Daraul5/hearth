--[[--
The editor of a button (milestone M7, as in its demo), for the "Action button" and "Plugin"
widgets and for each button of "Shortcuts", which may open either: the action it runs, chosen
with KOReader's action menu (hearth/ui/action_picker.lua), or the plugin it opens, chosen among
the reader's own (hearth/ui/plugin_picker.lua); its name, written with KOReader's keyboard; and
its icon, from Hearth's set (hearth/theme/icon_set.lua), in pages of 24 turned with arrows and
dots or a swipe, opening on the page of the icon it has. "Save" asks for what it opens and a name
first.
--]]

local CenterContainer = require("ui/widget/container/centercontainer")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local OverlapGroup = require("ui/widget/overlapgroup")
local Utf8Proc = require("ffi/utf8proc")
local util = require("util")
local ActionPicker = require("hearth/ui/action_picker")
local Compat = require("hearth/core/compat")
local Flow = require("hearth/ui/components/flow")
local Icon = require("hearth/ui/components/icon")
local IconSet = require("hearth/theme/icon_set")
local PillButton = require("hearth/ui/components/pill_button")
local PluginPicker = require("hearth/ui/plugin_picker")
local Prompts = require("hearth/ui/prompts")
local SheetDialog = require("hearth/ui/sheet_dialog")
local SheetParts = require("hearth/ui/sheet_parts")
local ShortcutList = require("hearth/core/shortcut_list")
local TapArea = require("hearth/ui/components/tap_area")
local Text = require("hearth/ui/components/text")
local Tokens = require("hearth/theme/tokens")
local _ = require("hearth/core/i18n").gettext

local ActionEditor = {}

-- Longest name, in characters, as the demo's field.
local NAME_MAX = 20
-- Columns of the icon grid, three rows to a page (IconSet.PER_PAGE).
local ICON_COLUMNS = 8
local ICON_PAGES = IconSet.pages()

--- A name cut to NAME_MAX characters, counting accented letters as one
--- (koreader/frontend/util.lua:469).
---@param name string
---@return string
function ActionEditor.shortName(name)
    local chars = util.splitToChars(name)
    if #chars <= NAME_MAX then
        return name
    end
    return table.concat(chars, "", 1, NAME_MAX)
end

--- A button's name from its action's title: "Reading statistics: show calendar view" gives
--- "Show calendar view", the part after the plugin's name, with a capital (KOReader's own
--- uppercase, koreader/base/ffi/utf8proc.lua:46); whole words, as many as fit.
---@param title string
---@return string
function ActionEditor.suggestName(title)
    local name = title:match(":%s*(.-)%s*$") or title
    if name == "" then
        name = title
    end
    local chars = util.splitToChars(name)
    chars[1] = chars[1] and Utf8Proc.uppercase_dumb(chars[1])
    local words, count, cut = {}, 0, false
    for word in table.concat(chars):gmatch("%S+") do
        local length = #util.splitToChars(word) + (#words > 0 and 1 or 0)
        if count + length > NAME_MAX then
            cut = true
            break
        end
        words[#words + 1], count = word, count + length
    end
    -- A cut name does not end on a short joining word ("Music player for" gives "Music player").
    if cut and #words > 1 and #util.splitToChars(words[#words]) <= 3 then
        words[#words] = nil
    end
    return #words > 0 and table.concat(words, " ") or ActionEditor.shortName(table.concat(chars))
end

--- The title of a plugin, from the reader's plugins, or its name when it is not there any more.
---@param plugins table[] from hearth/core/compat.lua userPlugins
---@param name string
---@return string
function ActionEditor.pluginTitle(plugins, name)
    for _, plugin in ipairs(plugins) do
        if plugin.name == name then
            return plugin.title
        end
    end
    return name
end

-- The box with what the button opens, a line on where it comes from, and "Choose" or "Change".
local function chosenBox(width, draft, plugins, on_change)
    local size = Tokens.size
    local border = Tokens.px(size.border)
    local pad = Tokens.px(size.action_box_pad)
    local pad_left = Tokens.px(size.action_box_pad_left)
    local gap = Tokens.px(20)
    local plugin = draft.kind == "plugin"
    local has = ShortcutList.ready(draft)
    local button = PillButton.build {
        text = has and _("Change") or _("Choose"),
        pad = 24,
        on_tap = on_change,
    }
    local icon = Icon.build(plugin and IconSet.PLUGIN or "bolt", size.action_icon)
    local inner_w = width - 2 * border - pad - pad_left
    local text_w = inner_w - icon:getSize().w - button:getSize().w - 2 * gap
    local chosen
    if not has then
        chosen = _("None yet")
    elseif plugin then
        chosen = ActionEditor.pluginTitle(plugins, draft.plugin)
    else
        chosen = Compat.actionName(draft.action)
    end
    local text = Flow.column(Tokens.px(6), {
        Text.line {
            text = chosen,
            style = "option",
            max_width = text_w,
        },
        Text.box {
            text = plugin and _("From KOReader's “User plugins”: the ones you installed.")
                or _("From KOReader's list of actions, the one gestures use."),
            style = "status",
            color = "muted",
            width = text_w,
        },
    })
    local h = math.max(button:getSize().h, text:getSize().h)
    local parts = { icon, text, button }
    local x = 0
    for _, part in ipairs(parts) do
        part.overlap_offset = { x, math.floor((h - part:getSize().h) / 2) }
        x = x + part:getSize().w + gap
    end
    button.overlap_offset[1] = inner_w - button:getSize().w
    return FrameContainer:new {
        background = Tokens.color.card,
        color = Tokens.color.ink,
        bordersize = border,
        radius = Tokens.px(size.list_radius),
        padding = pad,
        padding_left = pad_left,
        OverlapGroup:new {
            dimen = Geom:new { w = inner_w, h = h },
            allow_mirroring = false,
            icon,
            text,
            button,
        },
    }
end

-- One cell of the icon grid: inverted when chosen, as in the demo.
local function iconCell(name, cell_w, chosen, on_tap)
    local size = Tokens.size
    local border = Tokens.px(size.border)
    local icon = Icon.build(name, size.icon_glyph)
    icon.invert = chosen
    return TapArea.wrap(
        FrameContainer:new {
            background = chosen and Tokens.color.behind_icon or Tokens.color.card,
            color = chosen and Tokens.color.ink or Tokens.color.off_line,
            bordersize = border,
            radius = Tokens.px(size.icon_cell_radius),
            padding = 0,
            CenterContainer:new {
                dimen = Geom:new {
                    w = cell_w - 2 * border,
                    h = Tokens.px(size.icon_cell_h) - 2 * border,
                },
                icon,
            },
        },
        on_tap
    )
end

-- A page of the icon grid, and below it the arrows and dots of its pages (hearth/ui/sheet_parts).
local function iconGrid(width, chosen, pick, page, turn)
    local gap = Tokens.px(Tokens.size.icon_cell_gap)
    local cell_w = math.floor((width - (ICON_COLUMNS - 1) * gap) / ICON_COLUMNS)
    local rows, row = {}, {}
    local first = (page - 1) * IconSet.PER_PAGE + 1
    for i = first, math.min(#IconSet.NAMES, first + IconSet.PER_PAGE - 1) do
        local name = IconSet.NAMES[i]
        row[#row + 1] = iconCell(name, cell_w, name == chosen, function()
            pick(name)
        end)
        if #row == ICON_COLUMNS then
            rows[#rows + 1] = Flow.row(gap, row)
            row = {}
        end
    end
    if #row > 0 then
        rows[#rows + 1] = Flow.row(gap, row)
    end
    if ICON_PAGES > 1 then
        rows[#rows + 1] = SheetParts.pager(width, page, ICON_PAGES, turn)
    end
    return Flow.column(gap, rows)
end

-- "Opens": a KOReader action or a plugin, for a button of "Shortcuts".
local function kindRow(width, draft, pick)
    local plugin = draft.kind == "plugin"
    return SheetParts.equalRow(width, {
        {
            text = _("KOReader action"),
            filled = not plugin,
            on_tap = function()
                pick(nil)
            end,
        },
        {
            text = _("Plugin"),
            filled = plugin,
            on_tap = function()
                pick("plugin")
            end,
        },
    })
end

--- Shows the editor of a button.
---@param opts table ui (where plugins run), title, subtitle, button (name, icon, kind, action,
--- plugin: a copy the editor may change), choose_kind (a button of "Shortcuts" opens either),
--- on_save(button) once saved, on_close (optional, after it closes either way)
function ActionEditor.open(opts)
    local draft = opts.button
    draft.icon = IconSet.valid(draft.icon, draft.kind == "plugin" and IconSet.PLUGIN or nil)
    local plugins = Compat.userPlugins()
    local icon_page = IconSet.page(draft.icon)
    local suggested
    local dialog
    local function turnIcons(page)
        if page >= 1 and page <= ICON_PAGES and page ~= icon_page then
            icon_page = page
            dialog:changed()
        end
    end
    -- The name follows what the button opens while the reader has not written one.
    local function suggest(name)
        if not draft.name or draft.name == "" or draft.name == suggested then
            draft.name = name
            suggested = name
        end
    end
    local function chooseAction()
        ActionPicker.pick(draft.action, function(action)
            draft.action = ShortcutList.hasAction(action) and action or nil
            if draft.action then
                suggest(ActionEditor.suggestName(Compat.actionName(draft.action)))
            end
            dialog:changed()
        end)
    end
    local function choosePlugin()
        PluginPicker.pick(opts.ui, plugins, draft.plugin, function(name)
            draft.plugin = name
            suggest(ActionEditor.suggestName(ActionEditor.pluginTitle(plugins, name)))
            dialog:changed()
        end)
    end
    local function askName()
        Prompts.line(_("Button name"), draft.name, _("Name"), function(name)
            draft.name = ActionEditor.shortName(name)
            dialog:changed()
        end)
    end
    local function save()
        if not ShortcutList.ready(draft) then
            dialog:say(
                draft.kind == "plugin" and _("Choose a plugin first") or _("Choose an action first")
            )
            return dialog:changed()
        elseif not draft.name or draft.name == "" then
            dialog:say(_("Give it a name"))
            return dialog:changed()
        end
        dialog:onClose()
        opts.on_save(ShortcutList.tidy(draft))
    end
    dialog = SheetDialog.open(
        function(self, width)
            local gap = Tokens.px(Tokens.size.sheet_gap)
            local plugin = draft.kind == "plugin"
            local parts = {
                SheetParts.titleRow(opts.title, width, function()
                    self:onClose()
                end, opts.subtitle),
            }
            if opts.choose_kind then
                parts[#parts + 1] = SheetParts.labeled(
                    _("Opens"),
                    kindRow(width, draft, function(kind)
                        draft.kind = kind
                        self:changed()
                    end)
                )
            end
            local box = chosenBox(width, draft, plugins, plugin and choosePlugin or chooseAction)
            parts[#parts + 1] = SheetParts.labeled(plugin and _("Plugin") or _("Action"), box)
            for _, part in ipairs {
                SheetParts.labeled(
                    _("Name"),
                    SheetParts.field(draft.name, width, askName, _("Button name"))
                ),
                SheetParts.labeled(
                    _("Icon"),
                    iconGrid(width, draft.icon, function(name)
                        draft.icon = name
                        self:changed()
                    end, icon_page, turnIcons)
                ),
                SheetParts.cancelSave(width, function()
                    self:onClose()
                end, save),
            } do
                parts[#parts + 1] = part
            end
            return Flow.column(gap, parts)
        end,
        opts.on_close,
        function(delta)
            turnIcons(icon_page + delta)
        end
    )
    return dialog
end

return ActionEditor
