-- Rule A7: Hearth is an alternative to other home-screen plugins, so it never names them.
local Helpers = require("helpers")

local FORBIDDEN = { "simpleui", "simple_ui", "bookshelf", "kindle%-cozy", "kindlecozy" }

describe("independence", function()
    it("never mentions other home-screen plugins", function()
        for _, path in ipairs(Helpers.pluginFiles()) do
            local text = Helpers.read(path):lower()
            for _, word in ipairs(FORBIDDEN) do
                assert(not text:find(word), path .. " mentions " .. word)
            end
        end
    end)
end)
