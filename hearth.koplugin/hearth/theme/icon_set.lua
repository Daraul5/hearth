--[[--
Hearth's own icons for the "Action button" and "Plugin" widgets and the shortcuts (milestone M7),
in the order of the demo's icon grid, in pages of 24. Each one is a file in assets/icons/, drawn
like the other icons: a black stroke on the card.

Pure (rule A3): names only. A widget's config keeps the name, so a name never changes (rule D4).
--]]

local IconSet = {}

-- Three pages of 24, as the editor shows them: books and reading; the device and the network;
-- plugins, games and cosy things.
-- stylua: ignore
IconSet.NAMES = {
    "library", "books", "bookmark", "history", "search", "folder", "home", "star-outline",
    "heart", "tag", "list", "calendar", "letter", "feather", "edit", "glasses",
    "chart", "checklist", "hourglass", "alarm", "clock", "stopwatch", "flag", "info",

    "light", "moon", "contrast", "rotate", "wifi-on", "battery", "power", "lock",
    "settings", "gear", "sync", "cloud", "download", "send", "globe", "rss",
    "newspaper", "link", "key", "user", "camera", "image", "keyboard", "trash",

    "plug", "puzzle", "grid", "music", "headphones", "pawn", "dice", "calculator",
    "terminal", "weather", "chat", "lightbulb", "help", "eye", "archive", "bell",
    "cup", "candle", "leaf", "flower", "paw", "cat-face", "mountain", "palette",
}

--- Icons on a page of the editor: three rows of eight.
IconSet.PER_PAGE = 24

--- Icon of an action button that has none yet.
IconSet.DEFAULT = "bolt"

--- Icon of a "Plugin" widget that has none yet.
IconSet.PLUGIN = "plug"

local VALID = { [IconSet.DEFAULT] = true }
local PAGE = {}
for i, name in ipairs(IconSet.NAMES) do
    VALID[name] = true
    PAGE[name] = math.ceil(i / IconSet.PER_PAGE)
end

--- How many pages the editor's icon grid has.
---@return integer
function IconSet.pages()
    return math.ceil(#IconSet.NAMES / IconSet.PER_PAGE)
end

--- The page of the editor's icon grid that has `name`, where it opens; the first for a name
--- that is not on any, such as the default.
---@param name any
---@return integer
function IconSet.page(name)
    return PAGE[name] or 1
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
