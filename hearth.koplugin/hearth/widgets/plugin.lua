--[[--
Plugin (milestone M7, as in its demo): one button that opens one of the reader's own plugins,
those KOReader lists under "User plugins" (hearth/core/compat.lua userPlugins), with the
reader's own name and icon, set in its editor (hearth/ui/action_editor.lua). A plugin with one
entry in KOReader's menu opens at once; one with options shows them (hearth/ui/plugin_menu.lua).
Drawn as the action button, from 1×1 to 2×2 (hearth/widgets/action.lua).
--]]

local Action = require("hearth/widgets/action")
local ShortcutList = require("hearth/core/shortcut_list")

local Plugin = {}

--- Widget contract (docs/ARQUITECTURA.md): content for a card's inner `w` × `h` pixels.
function Plugin.build(ctx, w, h, config)
    return Action.draw(ctx, w, h, ShortcutList.button(config, "plugin"))
end

return Plugin
