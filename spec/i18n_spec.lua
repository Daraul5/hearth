-- Rule F2: every string passed to _() has its Spanish translation, and nothing is left over.
local Helpers = require("helpers")

local function sourceStrings()
    local found = {}
    for _, path in ipairs(Helpers.pluginFiles()) do
        if not path:find("/locale/", 1, true) then
            local text = Helpers.read(path)
            for msgid in text:gmatch('[^%w_]_%(%s*"(.-)"%s*%)') do
                found[msgid] = path
            end
            for msgid in text:gmatch("[^%w_]_%(%s*%[%[(.-)%]%]%s*%)") do
                found[msgid] = path
            end
        end
    end
    return found
end

describe("Spanish catalog", function()
    local catalog = dofile(Helpers.PLUGIN_DIR .. "/hearth/locale/es.lua")
    local strings = sourceStrings()

    it("translates every string used in the code", function()
        for msgid, path in pairs(strings) do
            assert(catalog[msgid], 'missing in es.lua: "' .. msgid .. '" (' .. path .. ")")
        end
    end)

    it("has no translations for strings the code no longer uses", function()
        for msgid in pairs(catalog) do
            assert(strings[msgid], 'unused in es.lua: "' .. msgid .. '"')
        end
    end)
end)
