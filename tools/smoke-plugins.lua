--[[--
Phase "plugins" of the smoke test (milestone M7; tools/smoke-patch.lua loads it with the helpers
it shares), from fresh settings, with three user plugins of tools/smoke-plugins/ installed: a
game whose only menu entry opens it, a music player with options, and one with no menu; and
three more that tools/smoke.sh makes, so that "Your plugins" has two pages.

- "Shortcuts": a sixth button that opens a plugin, chosen in "Your plugins"
  (hearth/ui/plugin_picker.lua), whose arrows turn its pages; the plugin with no menu cannot
  be chosen; its icon is on the third page of icons;
- a new "Plugin" widget opens its editor at once, gets the game, its name and an icon, and a tap
  on it opens the game;
- a tap on the new shortcut shows the music player's options in KOReader's menu, and one runs;
- a tap on the "Shelf" opens Hearth's library on its "Favorites" filter.

Never shipped.
--]]

local UIManager = require("ui/uimanager")
local logger = require("logger")

return function(h)
    -- Hearth's home screen, kept from the first step: the sheets cover it.
    local home

    local function widgetOf(widget_type)
        local store = home.store
        for _, widget in ipairs(store:views()[store:currentIndex()].widgets) do
            if widget.type == widget_type then
                return widget
            end
        end
        return { config = {} }
    end

    local function logTop(label)
        logger.info("Hearth smoke: on top " .. label .. ":", h.topName())
    end

    -- The KOReader menu on top (hearth/ui/plugin_menu.lua), or nil.
    local function topMenu()
        local top = UIManager:getTopmostVisibleWidget()
        local menu = top and top[1]
        return menu and menu.tab_item_table and menu or nil
    end

    return {
        h.open,
        function()
            home = h.hearth()
            -- Default view 1: "Shortcuts" along row 6.
            h.pressCell("hold", 1, 6)
        end,
        function()
            h.tapButton("Settings")
        end,
        function()
            h.tapButton("Add button")
        end,
        function()
            logTop("after Add button")
            h.tapButton("Plugin")
        end,
        function()
            h.shot("p1-opens-plugin")
            h.tapButton("Choose")
        end,
        function()
            logTop("after Choose")
            local Compat = require("hearth/core/compat")
            local parts = {}
            for i, plugin in ipairs(Compat.userPlugins()) do
                local menu = Compat.pluginMenu(home.ui, plugin.name)
                parts[i] = plugin.name .. ":" .. (menu and "menu" or "none")
            end
            logger.info("Hearth smoke: user plugins:", table.concat(parts, " "))
            h.shot("p2-your-plugins")
            h.tapIcon("chevron-right")
        end,
        function()
            h.shot("p2b-second-page")
            h.tapText("Smoke quiet")
        end,
        function()
            logTop("after the plugin with no menu")
            h.tapIcon("chevron-left")
        end,
        function()
            h.tapText("Smoke music")
        end,
        function()
            logTop("after choosing a plugin")
            h.shot("p3-plugin-chosen")
            h.tapIcon("chevron-right")
        end,
        function()
            h.tapIcon("chevron-right")
        end,
        function()
            h.shot("p3b-third-icon-page")
            h.tapIcon("headphones")
        end,
        function()
            h.tapButton("Save")
        end,
        function()
            local ShortcutList = require("hearth/core/shortcut_list")
            local items = ShortcutList.items(widgetOf("shortcuts").config)
            local last = items[#items]
            logger.info(
                "Hearth smoke: shortcuts after adding:",
                #items,
                last.kind,
                last.plugin,
                last.name,
                last.icon
            )
            h.shot("p4-shortcuts-with-plugin")
            h.tapButton("Done")
        end,
        function()
            -- A tap on the chosen widget leaves it, and "Add widget" shows.
            h.pressCell("tap", 1, 6)
        end,
        function()
            h.tapButton("Add widget")
        end,
        function()
            h.tapButton("Plugin")
        end,
        function()
            logTop("after adding the plugin")
            h.shot("p5-plugin-editor")
            h.tapButton("Choose")
        end,
        function()
            h.tapText("Smoke game")
        end,
        function()
            h.tapIcon("puzzle")
        end,
        function()
            h.tapButton("Save")
        end,
        function()
            local config = widgetOf("plugin").config
            logger.info(
                "Hearth smoke: plugin widget:",
                config.kind,
                config.plugin,
                config.name,
                config.icon
            )
            h.tapButton("Done")
        end,
        function()
            h.shot("p6-plugin-widget")
            local widget = widgetOf("plugin")
            h.pressCell("tap", widget.x or 1, widget.y or 1)
        end,
        function()
            logTop("after the plugin widget")
            h.swipe("east")
        end,
        function()
            h.logView("after swipe east")
            h.tapText("Smoke music", 1, "music shortcut")
        end,
        function()
            local menu = topMenu()
            local texts = {}
            for i, item in ipairs(menu and menu.tab_item_table[1] or {}) do
                texts[i] = item.text
            end
            logger.info("Hearth smoke: plugin menu:", table.concat(texts, " "))
            h.shot("p7-plugin-menu")
            if menu then
                -- A tap on "Play" (koreader/frontend/ui/widget/touchmenu.lua:856).
                menu:onMenuSelect(menu.tab_item_table[1][1])
            end
        end,
        function()
            logTop("after Play")
            h.tapIcon("edit")
        end,
        function()
            h.tapButton("Add widget")
        end,
        function()
            h.tapButton("Shelf")
        end,
        function()
            h.tapButton("Done")
        end,
        function()
            local widget = widgetOf("collection_shelf")
            h.logView("with the shelf")
            h.pressCell("tap", widget.x or 1, widget.y or 1)
        end,
        function()
            local top = UIManager:getTopmostVisibleWidget()
            logger.info(
                "Hearth smoke: library from the shelf:",
                h.topName(),
                top and top.store and top.store:library().filter or "none"
            )
            h.shot("p8-library-favorites")
            h.close()
        end,
        function()
            logTop("after the library")
            h.close()
        end,
        function()
            logTop("after closing")
        end,
    }
end
