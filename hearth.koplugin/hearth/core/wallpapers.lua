--[[--
Wallpapers (milestone M8): which pictures there are, which one a view shows, and how one covers
the screen. Pure (rule A3): it gets lists of files and returns plain tables, so
spec/wallpapers_spec.lua tests it. Reading the folders is hearth/data/wallpaper_files.lua's.

A wallpaper is known by its file name. "name-noche.png" (or "name-night.png") is the night
picture of "name.png", shown in night mode, and not listed apart. The settings keep the global
wallpaper (nil when there is none) and, in each view, nil to use the global one, NONE for no
wallpaper, or a file name.
--]]

local Wallpapers = {}

-- Files bigger than this are skipped: decoding them would use too much of the Kindle's memory.
Wallpapers.MAX_BYTES = 4 * 1024 * 1024
-- A view that shows no wallpaper, whatever the global one.
Wallpapers.NONE = "none"

local EXTENSIONS = { png = true, jpg = true, jpeg = true }
local NIGHT_SUFFIXES = { "-noche", "-night" }

-- Stem and lowercase extension of a picture's file name, or nil for anything else. Hidden files
-- (such as the "._name.png" a Mac leaves next to each file) are not pictures.
local function split(name)
    if type(name) ~= "string" or name:sub(1, 1) == "." then
        return nil
    end
    local stem, ext = name:match("^(.+)%.([^.]+)$")
    ext = ext and ext:lower()
    if not stem or not EXTENSIONS[ext] then
        return nil
    end
    return stem, ext
end

--- The day picture's stem of a night picture's stem ("ramitas" for "ramitas-noche"), or nil.
---@param stem string
---@return string|nil
function Wallpapers.dayStem(stem)
    local lower = stem:lower()
    for _, suffix in ipairs(NIGHT_SUFFIXES) do
        if #stem > #suffix and lower:sub(-#suffix) == suffix then
            return stem:sub(1, -#suffix - 1)
        end
    end
    return nil
end

--- A name for a picture, from its stem: "mi_gato-dormido" gives "Mi gato dormido".
---@param stem string
---@return string
function Wallpapers.label(stem)
    local words = stem:gsub("[-_]+", " "):gsub("^%s+", ""):gsub("%s+$", "")
    if words == "" then
        return stem
    end
    return words:sub(1, 1):upper() .. words:sub(2)
end

local function byName(a, b)
    return a.name:lower() < b.name:lower()
end

-- The pictures of one folder, as wallpapers and night pictures, in file name order.
local function pictures(folder, skipped)
    local days, nights = {}, {}
    for _, file in ipairs(folder.files or {}) do
        local stem = split(file.name)
        if stem and (file.size or 0) > Wallpapers.MAX_BYTES then
            skipped[#skipped + 1] = file
        elseif stem then
            local entry = {
                key = file.name,
                stem = stem,
                path = file.path,
                label = Wallpapers.label(stem),
                builtin = folder.builtin and true or false,
            }
            local day = Wallpapers.dayStem(stem)
            if day then
                nights[day:lower()] = entry
            end
            days[#days + 1] = entry
        end
    end
    table.sort(days, function(a, b)
        return a.key:lower() < b.key:lower()
    end)
    return days, nights
end

--- Every wallpaper of the folders, the built-in ones first, each in file name order. A file of
--- a later folder replaces one of the same name in an earlier folder. A night picture goes with
--- its day picture (`night` is its path), and is listed apart only when it has none.
---@param folders table[] each with `files` ({ name, path, size }) and `builtin`
---@return table[] wallpapers: key, stem, path, night, label, builtin
---@return table[] skipped files, bigger than MAX_BYTES
function Wallpapers.catalog(folders)
    local skipped = {}
    local list, by_key, nights = {}, {}, {}
    for _, folder in ipairs(folders) do
        local days, folder_nights = pictures(folder, skipped)
        for _, entry in ipairs(days) do
            local key = entry.key:lower()
            if by_key[key] then
                list[by_key[key]] = entry
            else
                list[#list + 1] = entry
                by_key[key] = #list
            end
        end
        for stem, entry in pairs(folder_nights) do
            nights[stem] = entry
        end
    end
    local days_by_stem = {}
    for _, entry in ipairs(list) do
        if not Wallpapers.dayStem(entry.stem) then
            days_by_stem[entry.stem:lower()] = entry
        end
    end
    local kept = {}
    for _, entry in ipairs(list) do
        local day_stem = Wallpapers.dayStem(entry.stem)
        local day = day_stem and days_by_stem[day_stem:lower()]
        if day and nights[day_stem:lower()] == entry then
            day.night = entry.path
        else
            kept[#kept + 1] = entry
        end
    end
    table.sort(skipped, byName)
    return kept, skipped
end

--- The wallpaper with this key, or nil.
---@param catalog table[]
---@param key string|nil
---@return table|nil
function Wallpapers.find(catalog, key)
    if type(key) ~= "string" then
        return nil
    end
    local lower = key:lower()
    for _, entry in ipairs(catalog) do
        if entry.key:lower() == lower then
            return entry
        end
    end
    return nil
end

--- Which wallpaper a view shows: its own, none, or the global one.
---@param global string|nil the global wallpaper
---@param own string|nil the view's choice: nil for the global one, NONE, or a key
---@return string|nil key, nil for none
function Wallpapers.resolve(global, own)
    local key = own
    if key == nil then
        key = global
    end
    if type(key) ~= "string" or key == "" or key == Wallpapers.NONE then
        return nil
    end
    return key
end

--- A view's choice, from what the settings hold: nil, NONE or a key.
---@param value any
---@return string|nil
function Wallpapers.choice(value)
    if type(value) ~= "string" or value == "" then
        return nil
    end
    return value
end

--- Makes `key` the wallpaper of every view: it becomes the global one, and no view keeps a
--- choice of its own.
---@param data table the settings (hearth/core/schema.lua)
---@param key string|nil nil for none
function Wallpapers.useEverywhere(data, key)
    data.wallpaper = Wallpapers.resolve(key, nil)
    for _, view in ipairs(data.views) do
        view.wallpaper = nil
    end
end

--- Size of a `img_w` × `img_h` picture scaled to cover a `w` × `h` area, keeping its shape:
--- as small as possible, with nothing of the area left uncovered. The part that overflows is
--- cut evenly on both sides.
---@return integer scaled_w, integer scaled_h
function Wallpapers.coverSize(img_w, img_h, w, h)
    local scale = math.max(w / img_w, h / img_h)
    return math.max(w, math.floor(img_w * scale + 0.5)),
        math.max(h, math.floor(img_h * scale + 0.5))
end

--- How many pages `count` choices fill, `per_page` to a page, and the page `page` is on.
---@param count integer
---@param per_page integer
---@param page integer|nil
---@return integer pages, integer page within 1..pages
function Wallpapers.pages(count, per_page, page)
    local pages = math.max(1, math.ceil(count / per_page))
    return pages, math.max(1, math.min(pages, page or 1))
end

return Wallpapers
