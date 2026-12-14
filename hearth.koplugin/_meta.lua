--[[--
Hearth plugin metadata for KOReader's plugin manager.

There is no `name` field: the plugin name comes from the folder (`hearth.koplugin`), and
KOReader ignores a `name` here with a warning (koreader/frontend/pluginloader.lua:249,259).

The `version` line is the only place the version is written, as plain text on a line of its
own: KOReader copies every field here into the plugin (pluginloader.lua:254-257), its plugin
manager shows the description (pluginloader.lua:104-114,467), tools/release.sh and
spec/version_spec.lua read it, and so does the catalog of the Storefront plugin store, which
takes the first quoted version it finds in this file: no other one may come before it.
--]]

local T = require("ffi/util").template
local _ = require("hearth/core/i18n").gettext

local meta = {
    version = "1.0.1",
}

meta.fullname = _("Hearth")
meta.description = _([[A cozy home screen with swipeable views and widgets for your books.]])
    .. "\n\n"
    .. T(_("Version %1"), meta.version)

return meta
