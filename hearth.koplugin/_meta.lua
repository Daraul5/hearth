--[[--
Hearth plugin metadata for KOReader's plugin manager.

There is no `name` field: the plugin name comes from the folder (`hearth.koplugin`), and
KOReader ignores a `name` here with a warning (koreader/frontend/pluginloader.lua:249,259).
--]]

local _ = require("hearth/core/i18n").gettext

return {
    fullname = _("Hearth"),
    description = _([[A cozy home screen with swipeable views and widgets for your books.]]),
}
