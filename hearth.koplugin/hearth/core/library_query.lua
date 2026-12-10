--[[--
What the library shows: the books that pass the filter or match the search, in the chosen
order, one page at a time (hearth/ui/library_screen.lua).

Pure (rule A3): it gets plain book tables (hearth/data/library.lua) and returns plain tables,
so spec/library_query_spec.lua tests it. A book has: file, title, authors, status ("new",
"reading", "abandoned" or "complete", as KOReader names them), percent (0 to 1, or nil),
favorite, history (1 for the book read last; nil if never opened) and mtime.
--]]

local LibraryQuery = {}

-- Choices, in the order the screen shows them; the first one is the default.
LibraryQuery.MODES = { "grid", "list" }
LibraryQuery.FILTERS = { "all", "reading", "new", "complete", "favorites" }
LibraryQuery.SORTS = { "recent", "title", "author", "progress" }

-- Accented Latin letters (UTF-8, two bytes starting with 195) and what they fold to, so that
-- "galdos" finds "Galdós" and "Ávila" sorts with the other a's.
local FOLD = {}
local function fold_range(first, last, to)
    for byte = first, last do
        FOLD[string.char(195, byte)] = to
        FOLD[string.char(195, byte + 32)] = to
    end
end
fold_range(128, 133, "a")
fold_range(134, 134, "ae")
fold_range(135, 135, "c")
fold_range(136, 139, "e")
fold_range(140, 143, "i")
fold_range(144, 144, "d")
fold_range(145, 145, "n")
fold_range(146, 150, "o")
fold_range(152, 152, "o")
fold_range(153, 156, "u")
fold_range(157, 157, "y")
FOLD[string.char(195, 159)] = "ss"
FOLD[string.char(195, 191)] = "y"

--- Lower case and without accents, to compare and search.
---@param text string|nil
---@return string
function LibraryQuery.fold(text)
    local folded = (text or ""):gsub("\195[\128-\191]", FOLD)
    return folded:lower()
end

--- Last word of the first author: the surname, most of the time ("Benito Pérez Galdós" sorts
--- under Galdós). KOReader separates authors with new lines.
---@param authors string|nil
---@return string
function LibraryQuery.surname(authors)
    local first = (authors or ""):match("^[^\n]*")
    return first:match("(%S+)%s*$") or ""
end

--- Whether `value` is one of the choices of `list` (LibraryQuery.MODES, FILTERS or SORTS).
---@param list string[]
---@param value any
---@return boolean
function LibraryQuery.isChoice(list, value)
    for _, choice in ipairs(list) do
        if choice == value then
            return true
        end
    end
    return false
end

local function started(book)
    return book.status == "reading" or book.status == "abandoned"
end

LibraryQuery.started = started

local PASSES = {
    all = function()
        return true
    end,
    reading = started,
    new = function(book)
        return book.status == "new"
    end,
    complete = function(book)
        return book.status == "complete"
    end,
    favorites = function(book)
        return book.favorite == true
    end,
}

-- Folded keys of a book, worked out once and kept on it.
local function keys(book)
    if not book._keys then
        book._keys = {
            title = LibraryQuery.fold(book.title),
            surname = LibraryQuery.fold(LibraryQuery.surname(book.authors)),
            search = LibraryQuery.fold((book.title or "") .. " " .. (book.authors or "")),
        }
    end
    return book._keys
end

local function byTitle(a, b)
    local ka, kb = keys(a).title, keys(b).title
    if ka ~= kb then
        return ka < kb
    end
    return a.file < b.file
end

-- Started books first, the furthest along first; then new ones; finished ones last.
local function progressRank(book)
    if started(book) then
        return 1 - (book.percent or 0)
    end
    return book.status == "new" and 2 or 3
end

local BEFORE = {
    -- The book read last first, as in KOReader's history; then the others, newest file first.
    recent = function(a, b)
        if a.history or b.history then
            if a.history and b.history then
                return a.history < b.history
            end
            return a.history ~= nil
        end
        if (a.mtime or 0) ~= (b.mtime or 0) then
            return (a.mtime or 0) > (b.mtime or 0)
        end
        return byTitle(a, b)
    end,
    title = byTitle,
    author = function(a, b)
        local ka, kb = keys(a).surname, keys(b).surname
        if ka ~= kb then
            return ka < kb
        end
        return byTitle(a, b)
    end,
    progress = function(a, b)
        local ra, rb = progressRank(a), progressRank(b)
        if ra ~= rb then
            return ra < rb
        end
        return byTitle(a, b)
    end,
}

--- The books to show, in order. A search, when there is one, looks in every book's title and
--- authors and leaves the filter aside.
---@param books table[]
---@param opts table filter, sort (from LibraryQuery.FILTERS and SORTS) and search (or nil)
---@return table[] a new list
function LibraryQuery.run(books, opts)
    local needle = LibraryQuery.fold((opts.search or ""):match("^%s*(.-)%s*$"))
    local passes = PASSES[opts.filter] or PASSES.all
    local list = {}
    for _, book in ipairs(books) do
        local keep
        if needle ~= "" then
            keep = keys(book).search:find(needle, 1, true) ~= nil
        else
            keep = passes(book)
        end
        if keep then
            list[#list + 1] = book
        end
    end
    table.sort(list, BEFORE[opts.sort] or BEFORE.recent)
    return list
end

--- One page of `list`.
---@param list table[]
---@param index integer wanted page, from 1; brought within range
---@param per_page integer
---@return table[] items, integer index, integer count of pages (at least 1)
function LibraryQuery.page(list, index, per_page)
    local count = math.max(1, math.ceil(#list / per_page))
    index = math.max(1, math.min(count, index))
    local items = {}
    for i = (index - 1) * per_page + 1, math.min(#list, index * per_page) do
        items[#items + 1] = list[i]
    end
    return items, index, count
end

return LibraryQuery
