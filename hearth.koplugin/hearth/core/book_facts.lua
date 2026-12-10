--[[--
Small facts of a book's sheet (milestone M7), worked out without KOReader: when it was last read,
the five stars of its review, the language name of its metadata and its file format.

Pure (rule A3): the user interface translates the kinds it gets.
--]]

local BookFacts = {}

local DAY = 86400

local function noon(t)
    return os.time { year = t.year, month = t.month, day = t.day, hour = 12 }
end

--- When a book was last read, by days of the calendar in local time.
---@param last_open integer|nil seconds, from the Statistics plugin
---@param now integer seconds
---@return string|nil kind "today", "yesterday", "days", "weeks", "month" or "year"
---@return integer|nil number: days, weeks, month (1-12) or year
function BookFacts.lastRead(last_open, now)
    if type(last_open) ~= "number" or last_open <= 0 then
        return nil
    end
    local then_t, now_t = os.date("*t", last_open), os.date("*t", now)
    local days = math.floor((noon(now_t) - noon(then_t)) / DAY + 0.5)
    if days <= 0 then
        return "today"
    elseif days == 1 then
        return "yesterday"
    elseif days < 7 then
        return "days", days
    elseif days < 28 then
        return "weeks", math.floor(days / 7)
    elseif then_t.year == now_t.year then
        return "month", then_t.month
    end
    return "year", then_t.year
end

--- The stars of a review, kept between 0 (none) and 5.
---@param rating any
---@return integer
function BookFacts.stars(rating)
    rating = tonumber(rating)
    if not rating then
        return 0
    end
    return math.max(0, math.min(5, math.floor(rating + 0.5)))
end

--- The stars after tapping star `star`: tapping the stars a review has takes them away, as in
--- KOReader's own book status (koreader/frontend/ui/widget/bookstatuswidget.lua:220).
---@param current integer
---@param star integer
---@return integer
function BookFacts.tapStar(current, star)
    return current == star and 0 or star
end

-- Languages Hearth names, by ISO 639-1 code (hearth/ui/book_cards.lua).
local LANGUAGES = {
    ca = true,
    de = true,
    en = true,
    es = true,
    fr = true,
    it = true,
    ja = true,
    nl = true,
    pt = true,
    ru = true,
    zh = true,
}

-- ISO 639-2 codes some books use instead.
local THREE_LETTERS = {
    cat = "ca",
    deu = "de",
    ger = "de",
    eng = "en",
    spa = "es",
    fra = "fr",
    fre = "fr",
    ita = "it",
    jpn = "ja",
    nld = "nl",
    dut = "nl",
    por = "pt",
    rus = "ru",
    zho = "zh",
    chi = "zh",
}

--- The language of a book's metadata ("es", "es-MX", "spa"…): the two-letter code of a
--- language Hearth names, else the code as it is, or nil.
---@param code any
---@return string|nil code, boolean known
function BookFacts.language(code)
    if type(code) ~= "string" or code == "" then
        return nil, false
    end
    local lower = code:lower()
    local short = lower:match("^(%a%a)$")
        or lower:match("^(%a%a)[-_]")
        or THREE_LETTERS[lower:match("^(%a%a%a)$") or ""]
    if short and LANGUAGES[short] then
        return short, true
    end
    return code, false
end

--- The format of a file, as its extension in capitals ("EPUB"), or nil.
---@param file string
---@return string|nil
function BookFacts.format(file)
    local suffix = type(file) == "string" and file:match("%.([%w]+)$")
    return suffix and suffix:upper() or nil
end

return BookFacts
