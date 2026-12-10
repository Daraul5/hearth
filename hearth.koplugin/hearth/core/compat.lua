--[[--
The only place where Hearth leans on KOReader details that are not a public API (rule A6).

Each function says why it is needed and which KOReader version it was checked against.
--]]

local FontList = require("fontlist")
local ffiUtil = require("ffi/util")
local lfs = require("libs/libkoreader-lfs")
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

--- What a folder holds: `{ name, path, attr }` for each entry but "." and "..", with
--- `lfs.attributes` (which follows links). A folder that cannot be read (no permission) holds
--- nothing: `lfs.dir` raises an error for it, and KOReader's file browser and file search read
--- that the same way (koreader/frontend/ui/widget/filechooser.lua:114-116,
--- apps/filemanager/filemanagerfilesearcher.lua:200-201). An expected answer, not an error to
--- hide (rule B5).
---@param folder string
---@return table[]
function Compat.folderEntries(folder)
    local entries = {}
    local ok, iter, dir_obj = pcall(lfs.dir, folder)
    if not ok then
        return entries
    end
    for name in iter, dir_obj do
        if name ~= "." and name ~= ".." then
            local path = folder == "/" and "/" .. name or folder .. "/" .. name
            entries[#entries + 1] = { name = name, path = path, attr = lfs.attributes(path) or {} }
        end
    end
    return entries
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

--- Whether CoverBrowser has never looked at a book: no row for it in its cache yet
--- (plugins/coverbrowser.koplugin/bookinfomanager.lua:358). False when CoverBrowser is off.
---@param file string
---@return boolean
function Compat.bookInfoMissing(file)
    local cache = Compat.coverCache()
    return cache and cache:getBookInfo(file, false) == nil or false
end

--- Asks CoverBrowser to read the covers and titles of `files` in a background process, as its
--- mosaic view does for the books on screen (plugins/coverbrowser.koplugin/covermenu.lua:110-
--- 121, bookinfomanager.lua:689). Covers are kept at most `max_w` × `max_h`.
---@param files string[]
---@param max_w integer
---@param max_h integer
---@return boolean started
function Compat.extractBookInfo(files, max_w, max_h)
    local cache = Compat.coverCache()
    if not cache or #files == 0 then
        return false
    end
    local jobs = {}
    for i, file in ipairs(files) do
        jobs[i] = { filepath = file, cover_specs = { max_cover_w = max_w, max_cover_h = max_h } }
    end
    return cache:extractInBackground(jobs) == true
end

--- Whether CoverBrowser's background process is still running (bookinfomanager.lua:685).
---@return boolean
function Compat.extractingBookInfo()
    local cache = Compat.coverCache()
    return cache and cache:isExtractingInBackground() or false
end

return Compat
