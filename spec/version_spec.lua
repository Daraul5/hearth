-- The version: written once, as the `version = "…"` line of _meta.lua, with its own section in
-- CHANGELOG.md (tools/release.sh refuses to build the zip without it).
local Helpers = require("helpers")

describe("version", function()
    local meta = Helpers.read(Helpers.PLUGIN_DIR .. "/_meta.lua")
    local version = meta:match('\n    version = "(.-)",\n')

    it("is major.minor.patch", function()
        assert.is_truthy(version and version:match("^%d+%.%d+%.%d+$"), tostring(version))
    end)

    it("has its section in CHANGELOG.md", function()
        local heading = "\n## " .. version .. " ("
        assert.is_truthy(Helpers.read("CHANGELOG.md"):find(heading, 1, true), heading)
    end)

    it("is the first quoted version in _meta.lua, as the Storefront catalog reads it", function()
        -- ultimatejimmy/storefront.koplugin, tools/build_catalog.py, fetch_plugin_meta_version:
        -- the first match of version\s*=\s*["']([^"']+)["'].
        assert.are.equal(version, meta:match("version%s*=%s*[\"']([^\"']+)[\"']"))
    end)
end)
