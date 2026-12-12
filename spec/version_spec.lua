-- The version: written once, as VERSION in _meta.lua, with its own section in CHANGELOG.md
-- (tools/release.sh refuses to build the zip without it).
local Helpers = require("helpers")

describe("version", function()
    local version = Helpers.read(Helpers.PLUGIN_DIR .. "/_meta.lua")
        :match('\nlocal VERSION = "(.-)"\n')

    it("is major.minor.patch", function()
        assert.is_truthy(version and version:match("^%d+%.%d+%.%d+$"), tostring(version))
    end)

    it("has its section in CHANGELOG.md", function()
        local heading = "\n## " .. version .. " ("
        assert.is_truthy(Helpers.read("CHANGELOG.md"):find(heading, 1, true), heading)
    end)
end)
