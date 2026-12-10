--[[--
What the "Shortcuts", "Action button" and "Plugin" widgets open (milestone M7). A button has an
icon (hearth/theme/icon_set.lua), a name, and either the KOReader actions it runs, a Dispatcher
settings table, the same kind gestures keep (koreader/frontend/dispatcher.lua:1486), or, with
`kind = "plugin"`, the name of one of the reader's own plugins (hearth/ui/plugin_menu.lua).

"Shortcuts" shows the five buttons of the demos until the reader edits them; then its config
keeps the reader's own list (rule D5). The five default buttons name a `preset`, which the
widget translates.

Pure (rule A3).
--]]

local IconSet = require("hearth/theme/icon_set")

local ShortcutList = {}

--- Most buttons a "Shortcuts" widget keeps.
ShortcutList.MAX = 6

-- stylua: ignore
local PRESETS = {
    { preset = "library",  icon = "library",  action = { hearth_library = true } },
    { preset = "history",  icon = "history",  action = { history = true } },
    { preset = "search",   icon = "search",   action = { file_search = true } },
    { preset = "light",    icon = "light",    action = { show_frontlight_dialog = true } },
    { preset = "settings", icon = "settings", action = { show_menu = true } },
}

local function copy(value)
    if type(value) ~= "table" then
        return value
    end
    local result = {}
    for k, v in pairs(value) do
        result[k] = copy(v)
    end
    return result
end

--- Whether a Dispatcher settings table runs anything: some key besides "settings", which only
--- holds how to run them (dispatcher.lua:702-711).
---@param action any
---@return boolean
function ShortcutList.hasAction(action)
    if type(action) ~= "table" then
        return false
    end
    for key in pairs(action) do
        if key ~= "settings" then
            return true
        end
    end
    return false
end

-- A saved button, checked: nil when it is not a table. A button keeps what it opens only: its
-- actions or its plugin.
local function clean(item)
    if type(item) ~= "table" then
        return nil
    end
    local plugin = item.kind == "plugin"
    return {
        preset = type(item.preset) == "string" and item.preset or nil,
        name = type(item.name) == "string" and item.name or nil,
        kind = plugin and "plugin" or nil,
        icon = IconSet.valid(item.icon, plugin and IconSet.PLUGIN or nil),
        action = not plugin and ShortcutList.hasAction(item.action) and copy(item.action) or nil,
        plugin = plugin and type(item.plugin) == "string" and item.plugin ~= "" and item.plugin
            or nil,
    }
end

--- Whether a button opens something: its plugin, or some action.
---@param item table
---@return boolean
function ShortcutList.ready(item)
    if item.kind == "plugin" then
        return type(item.plugin) == "string" and item.plugin ~= ""
    end
    return ShortcutList.hasAction(item.action)
end

--- A button as it is kept: what it opens only, without the other choice its editor remembered.
---@param item table
---@return table
function ShortcutList.tidy(item)
    return clean(item) or {}
end

--- The buttons of a "Shortcuts" widget, as copies the caller may change: the saved list, or
--- the five default ones.
---@param config table|nil
---@return table[] items: preset, name, icon, action
function ShortcutList.items(config)
    local saved = type(config) == "table" and config.items
    if type(saved) ~= "table" then
        return copy(PRESETS)
    end
    local items = {}
    for _, item in ipairs(saved) do
        local checked = clean(item)
        if checked and #items < ShortcutList.MAX then
            items[#items + 1] = checked
        end
    end
    return items
end

--- Keeps `items` as the widget's own list.
---@param config table
---@param items table[]
function ShortcutList.save(config, items)
    config.items = copy(items)
end

--- Moves a button one place up (`delta` -1) or down (1).
---@param items table[]
---@param index integer
---@param delta integer
---@return boolean moved
function ShortcutList.move(items, index, delta)
    local other = index + delta
    if not items[index] or not items[other] then
        return false
    end
    items[index], items[other] = items[other], items[index]
    return true
end

--- A copy of a button, to edit it without touching the list.
---@param item table
---@return table
function ShortcutList.copy(item)
    return copy(item)
end

--- The config of an "Action button" or a "Plugin" widget: its name, icon and what it opens, as
--- copies. A "Plugin" widget gives `kind = "plugin"`, which it always is.
---@param config table|nil
---@param kind string|nil
---@return table button: name, icon, kind, action, plugin
function ShortcutList.button(config, kind)
    local item = {}
    for key, value in pairs(type(config) == "table" and config or {}) do
        item[key] = value
    end
    item.kind = kind or item.kind
    local checked = clean(item)
    checked.preset = nil
    return checked
end

--- Saves a button in the config of an "Action button" or a "Plugin" widget.
---@param config table
---@param button table name, icon, kind, action, plugin
function ShortcutList.saveButton(config, button)
    local kept = clean(button)
    config.name = kept.name
    config.icon = kept.icon
    config.kind = kept.kind
    config.action = kept.action
    config.plugin = kept.plugin
end

return ShortcutList
