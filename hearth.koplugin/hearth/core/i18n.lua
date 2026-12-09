--[[--
Hearth translations: a gettext-like `_()` backed by Hearth's own Lua catalogs.

Looks a string up in hearth/locale/<lang>.lua first, then in KOReader's own catalog, and
falls back to the English source string. Catalogs are plain tables, so they need no tools
on the device and a spec can check that every string in the code is translated.
--]]

local GetText = require("gettext")

local I18n = {}

-- Languages with a catalog in hearth/locale/. English is the source language.
local AVAILABLE = { es = true }

local catalog = {}
local catalog_lang = nil

--- Picks the catalog for a KOReader language code such as "es", "es_ES" or "C".
---@param lang string
---@return table
local function catalogFor(lang)
    if AVAILABLE[lang] then
        return require("hearth/locale/" .. lang)
    end
    local base = lang:match("^(%a+)_")
    if base and AVAILABLE[base] then
        return require("hearth/locale/" .. base)
    end
    return {}
end

--- The catalog for the current UI language (koreader/frontend/gettext.lua:34,182).
---@return table
local function currentCatalog()
    local lang = GetText.current_lang or "C"
    if lang ~= catalog_lang then
        catalog = catalogFor(lang)
        catalog_lang = lang
    end
    return catalog
end

--- Translates a string.
---@param msgid string English source text
---@return string
function I18n.gettext(msgid)
    local msgstr = currentCatalog()[msgid]
    if type(msgstr) == "string" then
        return msgstr
    end
    return GetText(msgid)
end

--- Translates a string with a plural form. Catalog entries are `{ one = ..., other = ... }`.
---@param msgid string singular English text
---@param msgid_plural string plural English text
---@param n number
---@return string
function I18n.ngettext(msgid, msgid_plural, n)
    local forms = currentCatalog()[msgid]
    if type(forms) == "table" then
        return n == 1 and forms.one or forms.other
    end
    return GetText.ngettext(msgid, msgid_plural, n)
end

return I18n
