--[[--
Hearth plugin metadata for KOReader's plugin manager.

There is no `name` field: the plugin name comes from the folder (`hearth.koplugin`), and
KOReader ignores a `name` here with a warning (koreader/frontend/pluginloader.lua:249,259).

VERSION is the only place the version is written: KOReader copies every field here into the
plugin (pluginloader.lua:254-257), its plugin manager shows the description
(pluginloader.lua:104-114,467), and tools/release.sh and spec/version_spec.lua read it.
--]]

local T = require("ffi/util").template
local _ = require("hearth/core/i18n").gettext

local VERSION = "1.0.0"

return {
    fullname = _("Hearth"),
    description = _([[A cozy home screen with swipeable views and widgets for your books.]])
        .. "\n\n"
        .. T(_("Version %1"), VERSION),
    version = VERSION,
}
