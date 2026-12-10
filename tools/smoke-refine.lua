--[[--
Phase "refine" of the smoke test (milestone M7; tools/smoke-patch.lua loads it with the helpers
it shares), from fresh settings:

- "Shortcuts": its sheet moves the first button down, then renames the new first one and gives
  it another icon (hearth/ui/shortcuts_editor.lua, hearth/ui/action_editor.lua);
- a new action button opens its editor at once; its action is one of the Statistics plugin's,
  ticked in KOReader's own action menu, as a downloaded plugin's would be; it gets the action's
  name and an icon, and a tap on it runs the action;
- a tap on the yearly goal opens its sheet, where a quick goal is saved;
- "Ornament with a phrase": another figure, a phrase written with KOReader's keyboard, one
  removed, and a tap that shows the next one.

Never shipped.
--]]

local UIManager = require("ui/uimanager")
local logger = require("logger")

return function(h)
    local function translate(msgid)
        return require("hearth/core/i18n").gettext(msgid)
    end

    -- Hearth's home screen, kept from the first step: the sheets cover it.
    local home

    local function viewIndex()
        return home.store:currentIndex()
    end

    local function widgetOf(widget_type)
        for _, widget in ipairs(home.store:views()[viewIndex()].widgets) do
            if widget.type == widget_type then
                return widget
            end
        end
        return { config = {} }
    end

    -- The first action of a Dispatcher settings table (its "settings" key is how to run them).
    local function actionKey(action)
        for key in pairs(action or {}) do
            if key ~= "settings" then
                return key
            end
        end
        return "none"
    end

    local function logTop(label)
        logger.info("Hearth smoke: on top " .. label .. ":", h.topName())
    end

    -- "history:History:history library:-:library …": action, own name and icon of each button.
    local function logShortcuts(label)
        local ShortcutList = require("hearth/core/shortcut_list")
        local parts = {}
        for i, item in ipairs(ShortcutList.items(widgetOf("shortcuts").config)) do
            parts[i] =
                string.format("%s:%s:%s", actionKey(item.action), item.name or "-", item.icon)
        end
        logger.info("Hearth smoke: shortcuts " .. label .. ":", table.concat(parts, " "))
    end

    local function logOrnament(label)
        local config = widgetOf("ornament").config
        local Ornament = require("hearth/widgets/ornament")
        local phrases = Ornament.phrases(config)
        logger.info(
            "Hearth smoke: ornament " .. label .. ":",
            config.figure or "cat",
            #phrases,
            "phrases, last",
            phrases[#phrases] or "none",
            "showing",
            config.phrase or 1
        )
    end

    -- Ticks the action titled `title` in KOReader's action menu (hearth/ui/action_picker.lua),
    -- as a tap on it does (koreader/frontend/dispatcher.lua:871-895), then closes the menu as a
    -- tap outside it would (koreader/frontend/ui/widget/touchmenu.lua:949).
    local function chooseAction(title)
        local top = UIManager:getTopmostVisibleWidget()
        local menu = top and top[1]
        local function find(items)
            for _, item in ipairs(items or {}) do
                if item.text == title then
                    return item
                end
                local found = find(item.sub_item_table)
                if found then
                    return found
                end
            end
            return nil
        end
        local item = menu and menu.tab_item_table and find(menu.tab_item_table[1])
        logger.info("Hearth smoke: action found in KOReader's menu:", item and "yes" or "no")
        if item then
            item.callback(menu)
            menu:closeMenu()
        end
    end

    return {
        h.open,
        function()
            home = h.hearth()
            h.logView("after opening")
            h.shot("r1-reading")
            -- Default view 1: "Shortcuts" along row 6.
            h.pressCell("hold", 1, 6)
        end,
        function()
            h.tapButton("Settings")
        end,
        function()
            logTop("after Settings")
            logShortcuts("at first")
            h.shot("r2-shortcuts-sheet")
            h.tapIcon("arrow-down")
        end,
        function()
            logShortcuts("after moving down")
            h.tapIcon("edit")
        end,
        function()
            logTop("after edit")
            h.shot("r3-button-editor")
            h.tapText(translate("History"), 1, "name field")
        end,
        function()
            local dialog = h.lastDialog()
            logger.info("Hearth smoke: name input open:", dialog and "yes" or "no")
            dialog:setInputText("Lo leído")
            h.pressDialogButton(dialog, translate("Save"))
        end,
        function()
            h.tapIcon("heart")
        end,
        function()
            h.shot("r4-button-edited")
            h.tapButton("Save")
        end,
        function()
            logShortcuts("after saving")
            h.shot("r5-shortcuts-saved")
            h.tapButton("Done")
        end,
        function()
            logTop("after Done")
            h.logEdit("after the shortcuts")
            -- A tap on the chosen widget leaves it, and "Add widget" shows.
            h.pressCell("tap", 1, 6)
        end,
        function()
            h.logEdit("after leaving it")
            h.tapButton("Add widget")
        end,
        function()
            h.tapButton("Action button")
        end,
        function()
            logTop("after adding the action button")
            logger.info("Hearth smoke: view after adding the action button:", viewIndex())
            h.shot("r6-new-action-button")
            h.tapButton("Choose")
        end,
        function()
            h.shot("r7-action-menu")
            -- KOReader's own translation of the plugin's title
            -- (plugins/statistics.koplugin/main.lua:104).
            chooseAction(require("gettext")("Reading statistics: show calendar view"))
        end,
        function()
            h.shot("r8-action-chosen")
            h.tapIcon("chart")
        end,
        function()
            h.tapButton("Save")
        end,
        function()
            local config = widgetOf("action").config
            logger.info(
                "Hearth smoke: action button:",
                actionKey(config.action),
                config.icon,
                config.name and "named" or "no name"
            )
            h.shot("r9-action-saved")
            h.tapButton("Done")
        end,
        function()
            local widget = widgetOf("action")
            h.pressCell("tap", widget.x or 1, widget.y or 1)
        end,
        function()
            local top = UIManager:getTopmostVisibleWidget()
            -- plugins/statistics.koplugin/calendarview.lua:1097
            local calendar = top and top.reader_statistics and top.start_day_of_week
            logger.info(
                "Hearth smoke: on top after the action button:",
                calendar and "calendar" or h.topName()
            )
            h.shot("r10-calendar")
            UIManager:close(top)
        end,
        function()
            -- The new view went right after the first one: the yearly goal's view is next.
            h.swipe("west")
        end,
        function()
            h.logView("after swipe west")
            -- Default view 2, now third: the yearly goal at 1,3.
            h.pressCell("tap", 1, 3)
        end,
        function()
            logTop("after the yearly goal")
            h.shot("r11-goal-sheet")
            h.tapText("24", 1, "quick goal 24")
        end,
        function()
            h.tapButton("Save")
        end,
        function()
            logger.info("Hearth smoke: yearly goal:", widgetOf("yearly_goal").config.goal)
            h.shot("r12-goal-24")
            h.swipe("west")
        end,
        function()
            h.logView("after swipe west")
            -- Default view 3, now fourth: the ornament at 1,4.
            h.pressCell("hold", 1, 4)
        end,
        function()
            h.tapButton("Settings")
        end,
        function()
            logTop("after the ornament's Settings")
            h.shot("r13-ornament-sheet")
            h.tapButton("Cup")
        end,
        function()
            h.tapButton("Add phrase")
        end,
        function()
            local dialog = h.lastDialog()
            logger.info("Hearth smoke: phrase input open:", dialog and "yes" or "no")
            dialog:setInputText("Té y un buen libro")
            h.pressDialogButton(dialog, translate("Save"))
        end,
        function()
            h.tapIcon("trash")
        end,
        function()
            logOrnament("after editing")
            h.shot("r14-ornament-edited")
            h.tapButton("Done")
        end,
        function()
            h.tapButton("Done")
        end,
        function()
            h.logEdit("after Done")
            h.pressCell("tap", 1, 4)
        end,
        function()
            logOrnament("after a tap")
            h.shot("r15-ornament")
            h.close()
        end,
        function()
            logTop("after closing")
        end,
    }
end
