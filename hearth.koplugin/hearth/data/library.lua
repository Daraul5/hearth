--[[--
Every book in KOReader's home folder and its subfolders, for the library
(hearth/ui/library_screen.lua), and what the library may change about one: its status and
whether it is a favorite. Never opens a document (rule E3).

A book is a plain table (see hearth/core/library_query.lua). Titles and authors are kept per
file and modification time while KOReader runs, so that opening the library again does not
read them all again.
--]]

local BookList = require("ui/widget/booklist")
local DataStorage = require("datastorage")
local DocumentRegistry = require("document/documentregistry")
local FileChooser = require("ui/widget/filechooser")
local ReadCollection = require("readcollection")
local ReadHistory = require("readhistory")
local ffiUtil = require("ffi/util")
local filemanagerutil = require("apps/filemanager/filemanagerutil")
local logger = require("logger")
local time = require("ui/time")
local Books = require("hearth/data/books")
local Compat = require("hearth/core/compat")

local Library = {}

-- "file|mtime" → { title, authors, pages }
local props_cache = {}

-- Folders KOReader's file search never walks (filemanagerfilesearcher.lua:174-179).
local SYSTEM_FOLDERS =
    { ["/dev"] = true, ["/proc"] = true, ["/sys"] = true, ["/mnt/base-us"] = true }

local function realpath(path)
    return ffiUtil.realpath(path) or path
end

-- Hidden names (starting with a dot), unless the file browser shows them
-- (koreader/frontend/ui/widget/filechooser.lua:23).
local function shown(name)
    return FileChooser.show_hidden or name:sub(1, 1) ~= "."
end

--- KOReader's home folder, as a real path (koreader/frontend/apps/filemanager/
--- filemanagerutil.lua:25): collections and the history store real paths. On a Kindle it is
--- /mnt/us unless the reader chose another (koreader/frontend/device/kindle/device.lua:403).
---@return string
function Library.homeFolder()
    return realpath(filemanagerutil.getHomeFolder())
end

-- Adds the books of one folder to `books` and its subfolders to `subfolders`, with the rules of
-- KOReader's file search (filemanagerfilesearcher.lua:204-225): no hidden names, none of the
-- file browser's excluded folders (.sdr…) and files (filechooser.lua:81,88), no macOS resource
-- forks, and only files that a document provider opens (documentregistry.lua:63).
local function scanFolder(folder, books, subfolders)
    for _, entry in ipairs(Compat.folderEntries(folder)) do
        local name, path, attr = entry.name, entry.path, entry.attr
        if attr.mode == "directory" then
            if shown(name) and FileChooser:show_dir(name) and not SYSTEM_FOLDERS[path] then
                subfolders[#subfolders + 1] = path
            end
        elseif
            attr.mode == "file"
            and shown(name)
            and name:sub(1, 2) ~= "._"
            and FileChooser:show_file(name)
            and DocumentRegistry:hasProvider(path)
        then
            books[#books + 1] = { file = path, mtime = attr.modification }
        end
    end
end

-- Every book in `home` and its subfolders, level by level as KOReader's file search does
-- (filemanagerfilesearcher.lua:193-230). KOReader's own folder is left out (its guide and
-- caches are not the reader's books; on a Kindle with /mnt/us as home it holds thousands of
-- files), and so is a folder already walked, so that a link back to a parent cannot loop.
local function scan(home)
    local books, walked = {}, { [realpath(DataStorage:getDataDir())] = true }
    local folders = { home }
    while #folders > 0 do
        local subfolders = {}
        for _, folder in ipairs(folders) do
            local real = realpath(folder)
            if not walked[real] then
                walked[real] = true
                scanFolder(folder, books, subfolders)
            end
        end
        folders = subfolders
    end
    return books
end

-- Files of the favorites collection (koreader/frontend/readcollection.lua:17), as a set.
local function favoriteSet()
    local set = {}
    local favorites = ReadCollection.coll
        and ReadCollection.coll[ReadCollection.default_collection_name]
    for file in pairs(favorites or {}) do
        set[file] = true
    end
    return set
end

-- Place of each file in the reading history, 1 for the book read last
-- (koreader/frontend/readhistory.lua:16).
local function historyRanks()
    local ranks, rank = {}, 0
    for _, item in ipairs(ReadHistory.hist) do
        if not item.dim and not ranks[item.file] then
            rank = rank + 1
            ranks[item.file] = rank
        end
    end
    return ranks
end

local function propsOf(ui, entry)
    local key = entry.file .. "|" .. tostring(entry.mtime)
    if not props_cache[key] then
        props_cache[key] = Books.props(ui, entry.file)
    end
    return props_cache[key]
end

--- Every book of the home folder.
---@param ui table the file browser or the reader
---@return table[] books, string home folder
function Library.load(ui)
    local start = time.now()
    local home = Library.homeFolder()
    local favorites, ranks = favoriteSet(), historyRanks()
    local books = {}
    for i, entry in ipairs(scan(home)) do
        local props = propsOf(ui, entry)
        -- Status and progress from KOReader's cached book info (ui/widget/booklist.lua:331).
        local info = BookList.getBookInfo(entry.file)
        books[i] = {
            file = entry.file,
            mtime = entry.mtime,
            title = props.title,
            authors = props.authors,
            status = info.been_opened and info.status or "new",
            percent = info.percent_finished,
            pages = info.pages or props.pages,
            favorite = favorites[entry.file] == true,
            history = ranks[entry.file],
        }
    end
    logger.dbg("Hearth: library of", #books, "books in", time.to_ms(time.since(start)), "ms")
    return books, home
end

--- How many books were marked as finished in `year`: the books of the home folder and of the
--- reading history whose status is "complete" and whose status date is in that year. KOReader
--- dates the summary with each change of status, from the reader, the file browser or the
--- library (koreader/frontend/apps/filemanager/filemanagerutil.lua:106-111,
--- apps/reader/modules/readerstatus.lua:215), so a book finished without being opened again
--- counts too.
---@param year integer
---@return integer
function Library.finishedIn(year)
    local start = time.now()
    local prefix = tostring(year) .. "-"
    local files, seen = {}, {}
    local function add(file)
        if not seen[file] then
            seen[file] = true
            files[#files + 1] = file
        end
    end
    for _, entry in ipairs(scan(Library.homeFolder())) do
        add(entry.file)
    end
    -- Real paths, as the scan's (koreader/frontend/readhistory.lua:16); dim ones are gone.
    for _, item in ipairs(ReadHistory.hist) do
        if not item.dim then
            add(item.file)
        end
    end
    local count = 0
    for _, file in ipairs(files) do
        -- koreader/frontend/ui/widget/booklist.lua:352,360
        if BookList.getBookStatus(file) == "complete" then
            local summary = BookList.getDocSettings(file):readSetting("summary") or {}
            local date = summary.modified
            if type(date) == "string" and date:sub(1, #prefix) == prefix then
                count = count + 1
            end
        end
    end
    logger.dbg(
        "Hearth:",
        count,
        "books finished in",
        year,
        "of",
        #files,
        "in",
        time.to_ms(time.since(start)),
        "ms"
    )
    return count
end

--- Forgets the titles read for these files, once CoverBrowser has read better ones.
---@param files string[]
function Library.forget(files)
    local wanted = {}
    for _, file in ipairs(files) do
        wanted[file] = true
    end
    for key in pairs(props_cache) do
        if wanted[key:match("^(.*)|")] then
            props_cache[key] = nil
        end
    end
end

-- Order of KOReader's status buttons (filemanagerutil.lua:159-163).
local STATUS_BUTTON = { reading = 1, abandoned = 2, complete = 3 }

--- Sets a book's status with KOReader's own status buttons, the ones of the file browser's
--- book dialog (koreader/frontend/apps/filemanager/filemanagerutil.lua:118): same saving,
--- not a copy of it (rule C8). As that dialog does (filemanager.lua:258-263), a book already
--- opened passes its settings, so that the rest of its summary (rating, note) is kept.
---@param file string
---@param status string "reading", "abandoned" or "complete"
function Library.setStatus(file, status)
    local target = BookList.hasBookBeenOpened(file) and BookList.getDocSettings(file) or file
    local button =
        filemanagerutil.genStatusButtonsRow(target, function() end)[STATUS_BUTTON[status]]
    if button and button.enabled then
        button.callback()
    end
end

--- Adds a book to the favorites, or takes it out, and saves the collections
--- (koreader/frontend/readcollection.lua:73,149,188).
---@param file string
---@return boolean favorite now
function Library.toggleFavorite(file)
    local name = ReadCollection.default_collection_name
    if ReadCollection:isFileInCollection(file, name) then
        ReadCollection:removeItem(file, name)
        return false
    end
    ReadCollection:addItem(file, name)
    ReadCollection:write { [name] = true }
    return true
end

--- KOReader's book information screen (koreader/frontend/apps/filemanager/
--- filemanagerbookinfo.lua:71), registered in the file browser and the reader
--- (apps/reader/readerui.lua:446).
---@param ui table
---@param file string
function Library.showInfo(ui, file)
    ui.bookinfo:show(file)
end

return Library
