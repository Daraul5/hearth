--[[--
The only place where Hearth leans on KOReader details that are not a public API (rule A6).

Each function says why it is needed and which KOReader version it was checked against.
--]]

local DataStorage = require("datastorage")
local Dispatcher = require("dispatcher")
local Event = require("ui/event")
local FontList = require("fontlist")
local Menu = require("ui/widget/menu")
local PluginLoader = require("pluginloader")
local ffiUtil = require("ffi/util")
local koreader_gettext = require("gettext")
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

--- Path of the Statistics plugin's database, or nil when there is none yet (the plugin is off,
--- or has never run). The plugin keeps it at this fixed place
--- (plugins/statistics.koplugin/main.lua:27).
---@return string|nil
function Compat.statisticsDatabase()
    local path = DataStorage:getSettingsDir() .. "/statistics.sqlite3"
    return lfs.attributes(path, "mode") == "file" and path or nil
end

--- In the reader, has the Statistics plugin write the pages read so far to its database, as it
--- does itself before showing its own views (plugins/statistics.koplugin/main.lua:912,2953).
--- Without a book open, or with the plugin off, does nothing.
---@param ui table the file browser or the reader
function Compat.saveReadingStats(ui)
    local statistics = ui.document and ui.statistics
    if statistics and statistics.insertDB then
        statistics:insertDB()
    end
end

--- In the reader, goes to a highlight as KOReader's list of bookmarks does: the place left
--- goes on the "back" stack first (koreader/frontend/apps/reader/modules/readerbookmark.lua:
--- 781-782,505). `page` and `pos0` are the annotation's (readerannotation.lua:77-78).
---@param ui table the reader
---@param page string|integer xPointer, or page number in a PDF
---@param pos0 string|table|nil
function Compat.goToHighlight(ui, page, pos0)
    if ui.link then
        ui.link:addCurrentLocationToStack()
    end
    ui.bookmark:gotoBookmark(page, pos0)
end

-- The entries of Dispatcher:addSubMenu that choose actions: "Nothing" and its seven sections
-- (koreader/frontend/dispatcher.lua:1054-1101, v2026.07.1). The entries after them arrange
-- the actions and change how they run, which a Hearth button does not need.
local ACTION_MENU_ENTRIES = 8

--- The menu where KOReader's gestures choose their actions, every action of KOReader and of
--- its plugins: it edits `location[key]`, a Dispatcher settings table, as the reader taps
--- (koreader/frontend/dispatcher.lua:1054). KOReader keeps the list of actions to itself
--- (dispatcher.lua:58), so Hearth shows this menu rather than a list of its own.
---@param caller table gets `updated = true` when something changes
---@param location table
---@param key string
---@return table menu items for a TouchMenu tab
function Compat.actionMenu(caller, location, key)
    local menu = {}
    Dispatcher:addSubMenu(caller, menu, location, key)
    for i = #menu, ACTION_MENU_ENTRIES + 1, -1 do
        table.remove(menu, i)
    end
    menu.max_per_page = ACTION_MENU_ENTRIES
    return menu
end

--- What a Dispatcher settings table runs, in words: "Nothing", the name of its only action, or
--- "2 actions" (koreader/frontend/dispatcher.lua:809).
---@param action table|nil
---@return string
function Compat.actionName(action)
    return Dispatcher:menuTextFunc(action or {})
end

-- Hearth's own name, from its folder (koreader/frontend/pluginloader.lua:210).
local OWN_NAME = "hearth"

--- The reader's own plugins: those KOReader lists under "User plugins" in its plugin manager
--- (koreader/frontend/pluginloader.lua:294-363, v2026.07.1), turned on, without Hearth. KOReader
--- keeps its list of built-in plugins to itself (pluginloader.lua:26), so they are told apart by
--- the names that list shows, a plugin's `fullname` (pluginloader.lua:104-115). The second
--- section of the list is "User plugins" (pluginloader.lua:355-361).
---@return table[] plugins, by title as KOReader sorts them (pluginloader.lua:308): name, title,
--- description
function Compat.userPlugins()
    local sections = PluginLoader:genPluginManagerSubItem()
    local listed = {}
    for _, item in ipairs(sections[2] and sections[2].sub_item_table or {}) do
        listed[item.text] = true
    end
    local outdated = " (" .. koreader_gettext("outdated") .. ")"
    local plugins = {}
    for _, plugin in ipairs((PluginLoader:loadPlugins())) do
        local title = plugin.fullname or plugin.name
        if plugin.name ~= OWN_NAME and (listed[title] or listed[title .. outdated]) then
            plugins[#plugins + 1] = {
                name = plugin.name,
                title = title,
                description = type(plugin.description) == "string" and plugin.description or nil,
            }
        end
    end
    table.sort(plugins, function(a, b)
        return a.title < b.title
    end)
    return plugins
end

--- The text of a menu entry, as KOReader's menu shows it
--- (koreader/frontend/ui/widget/menu.lua:1578).
---@param entry table
---@return string
function Compat.menuText(entry)
    return Menu.getMenuText(entry) or ""
end

--- The entries a plugin puts in KOReader's main menu, as it gives them to that menu
--- (koreader/frontend/apps/filemanager/filemanagermenu.lua:878-883), sorted by their text. The
--- plugin is the one the file browser or the reader runs now, kept under its name
--- (filemanager.lua:379-384,424, apps/reader/readerui.lua:94-98,474); a plugin that only runs
--- with a book open is not there in the file browser. Nil when the plugin is not running here,
--- has no menu, or fails to give it: KOReader's menu also leaves those out
--- (filemanagermenu.lua:879-882).
---@param ui table the file browser or the reader
---@param name string the plugin's name
---@return table[]|nil entries
function Compat.pluginMenu(ui, name)
    local plugin = ui and rawget(ui, name)
    if type(plugin) ~= "table" or type(plugin.addToMainMenu) ~= "function" then
        return nil
    end
    local items = {}
    local ok, err = pcall(plugin.addToMainMenu, plugin, items)
    if not ok then
        logger.warn("Hearth: the menu of plugin", name, "failed:", err)
        return nil
    end
    local entries = {}
    for _, entry in pairs(items) do
        if type(entry) == "table" then
            entries[#entries + 1] = entry
        end
    end
    table.sort(entries, function(a, b)
        return Compat.menuText(a) < Compat.menuText(b)
    end)
    return #entries > 0 and entries or nil
end

--- Hearth's top menu in place of KOReader's, in the reader (milestone M8, v2026.07.1).
---
--- KOReader opens its own when the top of the page is tapped or swiped down: ReaderMenu's touch
--- zones call these two methods of the reader's menu (koreader/frontend/apps/reader/modules/
--- readermenu.lua:93-171,478-497). Hearth puts its own in their place on that one object, so
--- KOReader's zones stay as they are, with their size and their order against links,
--- highlights and corners (readerlink.lua:93-94, readerhighlight.lua:282-283,
--- plugins/gestures.koplugin/main.lua:1035-1036). New zones overriding them could not keep that
--- order once another module registers its zones again (ui/widget/container/
--- inputcontainer.lua:142-144, depgraph.lua:105). The reader's choice of tap, swipe or both is
--- kept (readermenu.lua:62). KOReader's menu still opens with its key, its gesture and the
--- "KOReader menu" button of Hearth's.
---@param ui table the reader
---@param open function opens Hearth's menu
---@return boolean done
function Compat.takeOverReaderMenu(ui, open)
    local menu = ui and ui.menu
    if
        type(menu) ~= "table"
        or type(menu.onTapShowMenu) ~= "function"
        or type(menu.onSwipeShowMenu) ~= "function"
    then
        logger.warn("Hearth: KOReader's reader menu is not as expected: its own top menu stays")
        return false
    end
    menu.onTapShowMenu = function(this)
        if this.activation_menu ~= "swipe" then
            open()
            return true
        end
    end
    menu.onSwipeShowMenu = function(this, ges)
        if this.activation_menu ~= "tap" and ges.direction == "south" then
            open()
            -- As KOReader does: cancels any scroll a pan started (readermenu.lua:484).
            this.ui:handleEvent(Event:new("HandledAsSwipe"))
            return true
        end
    end
    return true
end

--- KOReader's own top menu again: the reader's menu goes back to its own methods.
---@param ui table the reader
function Compat.giveBackReaderMenu(ui)
    local menu = ui and ui.menu
    if type(menu) == "table" then
        menu.onTapShowMenu = nil
        menu.onSwipeShowMenu = nil
    end
end

--- The house button of the file browser's title bar: a tap goes to KOReader's home folder,
--- calling FileManager:onHome (koreader/frontend/apps/filemanager/filemanager.lua:128-131,
--- 865-870). `open` takes that tap on this browser, or nil gives it back. The button reads its
--- callback when tapped (ui/widget/iconbutton.lua:102-104,137). Only the tap changes: the
--- "Go to HOME folder" entry of the + menu and the Home event still go to the folder
--- (filemanager.lua:701-705), and a long press on the house still opens the folder menu
--- (:131,1350). The browser builds its title bar again when the screen turns (:789-803), so
--- this is called again then. Checked on KOReader v2026.07.1; returns false, and changes
--- nothing, if the button is not as expected.
---@param fm table the file browser
---@param open function|nil
---@return boolean
function Compat.setBrowserHomeButton(fm, open)
    local button = type(fm) == "table"
        and type(fm.title_bar) == "table"
        and fm.title_bar.left_button
    if type(button) ~= "table" or type(button.callback) ~= "function" then
        logger.warn("Hearth: the file browser's house button is not as expected; left as it is")
        return false
    end
    button.callback = open or function()
        fm:onHome()
    end
    return true
end

return Compat
