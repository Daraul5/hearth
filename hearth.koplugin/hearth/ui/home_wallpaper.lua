--[[--
The home screen's wallpaper (milestone M8): which picture the view on screen shows, decoded once
and kept until the screen closes (hearth/ui/wallpaper_image.lua), and its night picture in
night mode. The files are looked at again after the wallpaper sheet.
--]]

local Store = require("hearth/core/store")
local WallpaperFiles = require("hearth/data/wallpaper_files")
local WallpaperImage = require("hearth/ui/wallpaper_image")
local Wallpapers = require("hearth/core/wallpapers")

local HomeWallpaper = {}
HomeWallpaper.__index = HomeWallpaper

---@return table
function HomeWallpaper.new()
    return setmetatable({ _cache = WallpaperImage.cache() }, HomeWallpaper)
end

-- The wallpapers there are, read on first use (hearth/data/wallpaper_files.lua).
function HomeWallpaper:catalog()
    if not self._catalog then
        self._catalog = WallpaperFiles.catalog()
    end
    return self._catalog
end

--- The wallpaper of the view at `index` over a `w` × `h` screen, or nil: none chosen, or its
--- file is gone or cannot be read.
---@param store table
---@param index integer
---@param w integer
---@param h integer
---@return table|nil widget
function HomeWallpaper:layer(store, index, w, h)
    local key = store:viewWallpaper(index)
    local entry = key and Wallpapers.find(self:catalog(), key)
    if not entry then
        return nil
    end
    local night = Store.nightMode() and entry.night ~= nil
    local bb = self._cache.get(night and entry.night or entry.path, w, h)
    return bb and WallpaperImage.widget(bb, w, h, night) or nil
end

--- The files may have changed: look at them again on the next layer().
function HomeWallpaper:filesChanged()
    self._catalog = nil
end

--- Frees the decoded pictures (the screen closes, or turned to another size).
function HomeWallpaper:free()
    self._cache.free()
end

return HomeWallpaper
