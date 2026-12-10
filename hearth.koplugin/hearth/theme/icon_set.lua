--[[--
Hearth's own icons for the "Action button" and "Plugin" widgets and the shortcuts (milestone M7),
in the order of the demo's icon grid. Each one is a file in assets/icons/, drawn like the other
icons: a black stroke on the card.

Pure (rule A3): names only. A widget's config keeps the name, so a name never changes (rule D4).
--]]

local IconSet = {}

-- stylua: ignore
IconSet.NAMES = {
    "library", "books", "history", "search", "folder", "home", "light",
    "moon", "wifi-on", "settings", "alarm", "hourglass", "sync", "cloud",
    "download", "globe", "letter", "edit", "bookmark", "star-outline", "heart",
    "chart", "checklist", "cup", "candle", "leaf", "cat-face", "terminal",
    "plug", "puzzle", "grid", "music",
}

--- Icon of an action button that has none yet.
IconSet.DEFAULT = "bolt"

--- Icon of a "Plugin" widget that has none yet.
IconSet.PLUGIN = "plug"

local VALID = { [IconSet.DEFAULT] = true }
for _, name in ipairs(IconSet.NAMES) do
    VALID[name] = true
end

--- The icon to draw for a saved name: the name itself when Hearth has it, else `fallback` or
--- the default.
---@param name any
---@param fallback string|nil
---@return string
function IconSet.valid(name, fallback)
    return VALID[name] and name or fallback or IconSet.DEFAULT
end

return IconSet
