--[[--
Wallpaper pictures on screen (milestone M8): decoded once, scaled to cover their place, and
shown by KOReader's ImageWidget, which shows the middle of a bigger picture
(koreader/frontend/ui/widget/imagewidget.lua:347-366).

A decoded picture belongs to whoever asked for it (the home screen, the wallpaper sheet), which
frees it with `free()`. The ImageWidgets made from it never free it (image_disposable,
imagewidget.lua:62,127-131), so a screen can be built again without decoding it again.
--]]

local ImageWidget = require("ui/widget/imagewidget")
local RenderImage = require("ui/renderimage")
local logger = require("logger")
local Wallpapers = require("hearth/core/wallpapers")

local WallpaperImage = {}

--- Decodes the picture at `path` and scales it to cover `w` × `h`
--- (koreader/frontend/ui/renderimage.lua:28,303), or nil when it cannot be read: a damaged
--- file shows no wallpaper. The caller frees the result.
---@param path string
---@param w integer
---@param h integer
---@return table|nil blitbuffer
function WallpaperImage.decode(path, w, h)
    local bb = RenderImage:renderImageFile(path, false)
    if not bb then
        logger.warn("Hearth: cannot read wallpaper", path)
        return nil
    end
    local scaled_w, scaled_h = Wallpapers.coverSize(bb:getWidth(), bb:getHeight(), w, h)
    return RenderImage:scaleBlitBuffer(bb, scaled_w, scaled_h)
end

--- The middle `w` × `h` of a decoded picture. In night mode a night picture shows as it is
--- drawn, and any other one is inverted with the rest of the screen (imagewidget.lua:591).
---@param bb table blitbuffer from decode()
---@param w integer
---@param h integer
---@param night boolean whether it is a night picture
---@return table widget
function WallpaperImage.widget(bb, w, h, night)
    return ImageWidget:new {
        image = bb,
        image_disposable = false,
        width = w,
        height = h,
        scale_factor = 1,
        original_in_nightmode = night and true or false,
    }
end

--- Decoded pictures kept by path and size, until `free()`: the home screen's wallpaper, or the
--- thumbnails of the wallpaper sheet.
---@return table cache with get(path, w, h) and free()
function WallpaperImage.cache()
    local kept = {}
    local cache = {}
    function cache.get(path, w, h)
        local key = table.concat({ path, w, h }, "|")
        if kept[key] == nil then
            kept[key] = WallpaperImage.decode(path, w, h) or false
        end
        return kept[key] or nil
    end
    function cache.free()
        for _, bb in pairs(kept) do
            if bb then
                bb:free()
            end
        end
        kept = {}
    end
    return cache
end

return WallpaperImage
