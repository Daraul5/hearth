--[[--
The only place where Hearth leans on KOReader details that are not a public API (rule A6).

Each function says why it is needed and which KOReader version it was checked against.
--]]

local FontList = require("fontlist")
local ffiUtil = require("ffi/util")
local logger = require("logger")

local Compat = {}

--- Absolute path of the plugin folder (hearth.koplugin), from where this file lives.
---@return string
function Compat.pluginDir()
    local source = debug.getinfo(1, "S").source:gsub("^@", "")
    local dir = source:gsub("/hearth/core/compat%.lua$", "")
    return ffiUtil.realpath(dir) or dir
end

--- Absolute path of a file in the plugin's assets folder.
---@param relative string such as "icons/battery.svg"
---@return string
function Compat.assetPath(relative)
    return Compat.pluginDir() .. "/assets/" .. relative
end

--- Name to give Font:getFace() for a font bundled in assets/fonts/, or nil if it is missing.
---
--- KOReader v2026.07.1 only opens fonts as FontList.fontdir .. "/" .. name, or by searching its
--- own font folders (koreader/frontend/ui/font.lua getFace; koreader/frontend/fontlist.lua:11).
--- A name that climbs from fontdir up to the root and back down reaches any absolute path.
---@param file string such as "Caveat-Regular.ttf"
---@return string|nil
function Compat.assetFontName(file)
    local font = ffiUtil.realpath(Compat.assetPath("fonts/" .. file))
    local fontdir = ffiUtil.realpath(FontList.fontdir)
    if not font or not fontdir then
        logger.warn("Hearth: cannot locate font", file)
        return nil
    end
    local _, depth = fontdir:gsub("/[^/]+", "")
    return string.rep("../", depth) .. font:sub(2)
end

local cover_cache = nil

--- CoverBrowser's cover cache (plugins/coverbrowser.koplugin/bookinfomanager.lua), or false when
--- that official plugin is disabled. Its folder joins package.path only once plugins have loaded
--- (koreader/frontend/pluginloader.lua:283-286), so it is looked up on first use, not at load.
---@return table|false
function Compat.coverCache()
    if cover_cache == nil then
        -- An optional dependency (rule A7), not an error to hide: without it, typographic covers.
        local ok, module = pcall(require, "bookinfomanager")
        cover_cache = ok and module or false
    end
    return cover_cache
end

return Compat
