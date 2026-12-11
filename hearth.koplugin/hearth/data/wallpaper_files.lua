--[[--
The wallpapers there are (milestone M8): Hearth's own in assets/wallpapers/, and the reader's in
koreader/settings/hearth/wallpapers/, read again each time they are needed, so that a picture
copied there shows up without restarting. The rules are hearth/core/wallpapers.lua's.
--]]

local DataStorage = require("datastorage")
local logger = require("logger")
local util = require("util")
local Compat = require("hearth/core/compat")
local Wallpapers = require("hearth/core/wallpapers")
local _ = require("hearth/core/i18n").gettext

local WallpaperFiles = {}

-- Names of the built-in wallpapers, by file stem (tools/wallpapers/*.svg).
local function builtinNames()
    return {
        cuadros = _("Gingham"),
        estantes = _("Shelves"),
        gatitos = _("Kittens"),
        hojas = _("Leaves"),
        lunares = _("Polka dots"),
        noche = _("Night"),
        olas = _("Waves"),
        papel = _("Paper"),
        ramitas = _("Twigs"),
        rayas = _("Stripes"),
        tazas = _("Cups"),
    }
end

--- The reader's own wallpaper folder (koreader/datastorage.lua:60).
---@return string
function WallpaperFiles.userFolder()
    return DataStorage:getSettingsDir() .. "/hearth/wallpapers"
end

--- Creates the reader's folder if it is not there yet, so that it can be found over USB
--- (koreader/frontend/util.lua:855). Outside the plugin's folder (rule E5).
function WallpaperFiles.makeUserFolder()
    util.makePath(WallpaperFiles.userFolder())
end

-- The files of a folder (hearth/core/compat.lua folderEntries): name, path and size.
local function files(folder)
    local list = {}
    for _, entry in ipairs(Compat.folderEntries(folder)) do
        if entry.attr.mode == "file" then
            list[#list + 1] = { name = entry.name, path = entry.path, size = entry.attr.size }
        end
    end
    return list
end

--- Every wallpaper, Hearth's first (hearth/core/wallpapers.lua catalog), with its name. Files
--- too big to show are left out, with a warning in the log.
---@return table[]
function WallpaperFiles.catalog()
    local catalog, skipped = Wallpapers.catalog {
        { files = files(Compat.assetPath("wallpapers")), builtin = true },
        { files = files(WallpaperFiles.userFolder()) },
    }
    for _, file in ipairs(skipped) do
        logger.warn("Hearth: wallpaper over 4 MB, left out:", file.path, file.size)
    end
    local names = builtinNames()
    for _, entry in ipairs(catalog) do
        if entry.builtin and names[entry.stem] then
            entry.label = names[entry.stem]
        end
    end
    return catalog
end

return WallpaperFiles
