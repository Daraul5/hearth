--[[--
Phase "menu" of the smoke test (milestone M8; tools/smoke-patch.lua loads it with the helpers
it shares), from fresh settings, with two pictures of the reader's in
settings/hearth/wallpapers/ (tools/smoke.sh copies them there): "prueba.png" and its night
picture "prueba-noche.png", and a hidden file that must not show.

- at home, the tab opens the top menu: brightness up, Wi-Fi, dark mode on and off, the close
  button; a swipe down from the top edge opens it again, and a swipe up closes it; its "KOReader
  menu" opens the file browser's menu over Hearth. KOReader on
  the desktop has no front light and no Wi-Fi switch, so for these steps the test lends it a
  Kindle's (0 to 24) and takes the events the menu sends, as KOReader's would;
- the wallpaper sheet, from the view sheet of the edit mode: a built-in wallpaper, the second
  page, the reader's picture, "Use on every view"; the home screen over it, with its pills, and
  its night picture in dark mode; the band of the edit mode; "Rotate", twice;
- in the reader, a tap at the top opens Hearth's menu with the book's card; "KOReader menu"
  opens KOReader's; a swipe down opens Hearth's again, and "Exit book" goes back to Hearth;
- turned off, the tap at the top opens KOReader's menu again.

Never shipped.
--]]

local Device = require("device")
local Event = require("ui/event")
local FileManager = require("apps/filemanager/filemanager")
local Geom = require("ui/geometry")
local NetworkMgr = require("ui/network/manager")
local ReaderUI = require("apps/reader/readerui")
local UIManager = require("ui/uimanager")
local logger = require("logger")
local T = require("ffi/util").template

return function(h)
    -- Hearth's modules load with the plugin, after this file: they are required when used.
    local function _(msgid)
        return require("hearth/core/i18n").gettext(msgid)
    end
    local function store()
        return require("hearth/core/store")
    end
    local Screen = Device.screen
    local home

    local function logTop(label)
        logger.info("Hearth smoke: on top " .. label .. ":", h.topName())
    end

    local function at(x, y)
        return Geom:new { x = x, y = y, w = 0, h = 0 }
    end

    -- The tab at the top center of the home screen (hearth/ui/components/menu_handle.lua).
    local function tapTab()
        h.gesture { ges = "tap", pos = at(Screen:getWidth() / 2, 20) }
    end

    local function swipeFromTop(direction)
        local y = direction == "south" and 60 or 400
        h.gesture {
            ges = "swipe",
            direction = direction,
            distance = 300,
            pos = at(Screen:getWidth() / 2, y),
        }
    end

    -- A Kindle's front light and Wi-Fi switch for the desktop (koreader/frontend/device/sdl/
    -- device.lua: only its "Emulator" model has them), and handlers for the events the menu sends
    -- to the file browser, as DeviceListener and NetworkListener would take them
    -- (koreader/frontend/device/devicelistener.lua:116, ui/network/networklistener.lua:54).
    local lent = {}
    local function lendLightAndWifi()
        local powerd = Device:getPowerDevice()
        local level, wifi = 12, false
        lent.hasFrontlight, lent.hasWifiToggle = Device.hasFrontlight, Device.hasWifiToggle
        lent.fl_min, lent.fl_max = powerd.fl_min, powerd.fl_max
        lent.intensity, lent.isWifiOn = powerd.frontlightIntensity, NetworkMgr.isWifiOn
        Device.hasFrontlight = function()
            return true
        end
        Device.hasWifiToggle = Device.hasFrontlight
        powerd.fl_min, powerd.fl_max = 0, 24
        powerd.frontlightIntensity = function()
            return level
        end
        NetworkMgr.isWifiOn = function()
            return wifi
        end
        local fm = FileManager.instance
        fm.onSetFlIntensity = function(_, value)
            level = value
            logger.info("Hearth smoke: light set to", value)
            return true
        end
        fm.onToggleWifi = function()
            wifi = not wifi
            logger.info("Hearth smoke: Wi-Fi toggled to", tostring(wifi))
            return true
        end
    end

    local function giveBackLightAndWifi()
        local powerd = Device:getPowerDevice()
        Device.hasFrontlight, Device.hasWifiToggle = lent.hasFrontlight, lent.hasWifiToggle
        powerd.fl_min, powerd.fl_max = lent.fl_min, lent.fl_max
        powerd.frontlightIntensity, NetworkMgr.isWifiOn = lent.intensity, lent.isWifiOn
        FileManager.instance.onSetFlIntensity, FileManager.instance.onToggleWifi = nil, nil
    end

    local function logLight(label)
        local powerd = Device:getPowerDevice()
        logger.info("Hearth smoke: light " .. label .. ":", powerd:frontlightIntensity())
    end

    local function logNight(label)
        logger.info("Hearth smoke: night mode " .. label .. ":", tostring(store().nightMode()))
    end

    local function logWallpapers(label)
        local settings = home.store
        local views = {}
        for i = 1, #settings:views() do
            views[i] = tostring(settings:views()[i].wallpaper)
        end
        logger.info(
            "Hearth smoke: wallpapers " .. label .. ":",
            tostring(settings:wallpaper()),
            table.concat(views, " "),
            "shows",
            tostring(settings:viewWallpaper(settings:currentIndex()))
        )
    end

    local function logSize(label)
        logger.info(
            "Hearth smoke: size " .. label .. ":",
            Screen:getWidth() .. "x" .. Screen:getHeight(),
            "home " .. home.dimen.w .. "x" .. home.dimen.h
        )
    end

    -- Closes KOReader's own menu, as its close button does (readermenu.lua:439).
    local function closeKOReaderMenu()
        ReaderUI.instance:handleEvent(Event:new("CloseReaderMenu"))
    end

    -- The book in Hearth's menu over the reader.
    local function logBook()
        local top = UIManager:getTopmostVisibleWidget()
        local book = top and top.book
        logger.info(
            "Hearth smoke: menu book:",
            book and book.title or "none",
            book and ("page " .. book.page .. " of " .. book.pages) or "",
            book and book.cover_bb and "cover" or "no cover"
        )
    end

    return {
        h.open,
        function()
            home = h.hearth()
            h.shot("m1-home-tab")
            lendLightAndWifi()
            tapTab()
        end,
        function()
            logTop("after the tab")
            h.shot("m2-home-menu")
            logLight("before +")
            h.tapText("+")
        end,
        function()
            logLight("after +")
            h.tapButton("Wi-Fi")
        end,
        function()
            logger.info("Hearth smoke: Wi-Fi after the button:", tostring(NetworkMgr:isWifiOn()))
            h.shot("m2b-menu-light-wifi")
            logNight("before")
            h.tapButton("Dark mode")
        end,
        function()
            logNight("after Dark mode")
            h.shot("m3-menu-dark")
            h.tapButton("Dark mode")
        end,
        function()
            logNight("after Dark mode again")
            h.tapIcon("close")
        end,
        function()
            logTop("after closing the menu")
            giveBackLightAndWifi()
            swipeFromTop("south")
        end,
        function()
            logTop("after a swipe down")
            swipeFromTop("north")
        end,
        function()
            logTop("after a swipe up")
            tapTab()
        end,
        function()
            h.tapButton("KOReader menu")
        end,
        function()
            -- The file browser's menu module (koreader/frontend/apps/filemanager/
            -- filemanager.lua:404) keeps its open menu (filemanagermenu.lua:1028-1069).
            local open = FileManager.instance.menu.menu_container ~= nil
            logger.info("Hearth smoke: KOReader's menu at home:", open and "open" or "closed")
            h.shot("m3b-koreader-menu-home")
            FileManager.instance:handleEvent(Event:new("CloseFileManagerMenu"))
        end,
        function()
            logTop("after closing KOReader's menu at home")
            h.tapIcon("edit")
        end,
        function()
            h.tapButton("View")
        end,
        function()
            h.shot("m4-view-sheet")
            h.tapText(T(_("General: %1"), _("none")), nil, "wallpaper button")
        end,
        function()
            h.logEdit("after the wallpaper button")
            h.shot("m5-wallpaper-sheet")
            h.tapButton("Leaves")
        end,
        function()
            logWallpapers("after Leaves")
            h.shot("m6-leaves")
            h.tapIcon("chevron-right")
        end,
        function()
            h.shot("m7-wallpaper-page-2")
            h.tapText("Prueba")
        end,
        function()
            logWallpapers("after Prueba")
            h.tapButton("Use on every view")
        end,
        function()
            logWallpapers("after Use on every view")
            h.tapIcon("close")
        end,
        function()
            h.logEdit("after closing the wallpaper sheet")
            h.tapIcon("close")
        end,
        function()
            h.tapButton("Done")
        end,
        function()
            h.logEdit("after Done")
            h.shot("m8-home-wallpaper")
            tapTab()
        end,
        function()
            h.tapButton("Dark mode")
        end,
        function()
            logNight("with the wallpaper")
            h.tapIcon("close")
        end,
        function()
            h.shot("m9-night-wallpaper")
            tapTab()
        end,
        function()
            h.tapButton("Dark mode")
        end,
        function()
            logNight("back to day")
            h.tapIcon("close")
        end,
        function()
            h.swipe("west")
        end,
        function()
            h.logView("after swipe west")
            h.tapIcon("edit")
        end,
        function()
            h.shot("m10-edit-band")
            h.tapButton("Done")
        end,
        function()
            tapTab()
        end,
        function()
            h.tapButton("Rotate")
        end,
        function()
            logSize("after Rotate")
            h.shot("m11-rotated")
            tapTab()
        end,
        function()
            h.tapButton("Rotate")
        end,
        function()
            logSize("after Rotate again")
            h.close()
        end,
        function()
            logTop("after closing")
            ReaderUI:showReader(h.booksDir() .. "/the-garden-of-hours.epub")
            return 3
        end,
        function()
            logTop("while reading")
            h.gesture { ges = "tap", pos = at(Screen:getWidth() / 2, 40) }
        end,
        function()
            logTop("after a tap at the top of the book")
            logBook()
            h.shot("m12-reader-menu")
            h.tapButton("KOReader menu")
        end,
        function()
            logTop("after KOReader menu")
            -- The reader's menu module keeps its open menu (koreader/frontend/apps/reader/
            -- modules/readermenu.lua:432,444).
            local open = ReaderUI.instance.menu.menu_container ~= nil
            logger.info("Hearth smoke: KOReader's menu in the book:", open and "open" or "closed")
            h.shot("m13-koreader-menu")
            closeKOReaderMenu()
        end,
        function()
            logTop("after closing KOReader's menu")
            swipeFromTop("south")
        end,
        function()
            logTop("after a swipe down in the book")
            h.tapButton("Exit book")
            return 3
        end,
        function()
            logTop("after Exit book")
            h.shot("m14-after-exit-book")
            store().open():setReaderMenu(false)
            h.close()
        end,
        function()
            ReaderUI:showReader(h.booksDir() .. "/the-garden-of-hours.epub")
            return 3
        end,
        function()
            h.gesture { ges = "tap", pos = at(Screen:getWidth() / 2, 40) }
        end,
        function()
            logTop("with Hearth's menu off")
            closeKOReaderMenu()
            -- KOReader's tap also opens its bottom menu (readermenu.lua:489-493).
            ReaderUI.instance:handleEvent(Event:new("CloseConfigMenu"))
            store().open():setReaderMenu(true)
            h.leaveReader()
            return 3
        end,
        function()
            logTop("after closing")
        end,
    }
end
