--[[--
Smoke test for desktop KOReader. tools/smoke.sh copies it into a throwaway profile as
patches/2-hearth-smoke.lua ("2" = after UIManager is ready, koreader/frontend/userpatch.lua:13)
and runs KOReader twice with the same profile:

- phase "first": opens Hearth the way a gesture would, swipes through the views, taps a page
  dot and closes Hearth, logging the view on screen and taking a screenshot at each step;
- phase "restart": opens Hearth again, to check that it remembers the last view.

Never shipped.
--]]

local Device = require("device")
local Event = require("ui/event")
local FileManager = require("apps/filemanager/filemanager")
local Geom = require("ui/geometry")
local UIManager = require("ui/uimanager")
local logger = require("logger")
local time = require("ui/time")

local shots_dir = assert(os.getenv("HEARTH_SMOKE_SHOTS"), "HEARTH_SMOKE_SHOTS is not set")
local phase = os.getenv("HEARTH_SMOKE_PHASE") or "first"
local Screen = Device.screen

local function shot(name)
    -- koreader/base/ffi/framebuffer.lua:566
    Device.screen:shot(shots_dir .. "/" .. name .. ".png")
    logger.info("Hearth smoke: screenshot", name)
end

-- koreader/frontend/ui/uimanager.lua:780
local function topName()
    local top = UIManager:getTopmostVisibleWidget()
    if top and top == FileManager.instance then
        return "filemanager"
    end
    return top and (top.name or tostring(top)) or "nothing"
end

local function logView(label)
    local top = UIManager:getTopmostVisibleWidget()
    local view = top and top.store and top.store:currentIndex() or "none"
    logger.info("Hearth smoke: view " .. label .. ":", view)
end

-- A fresh profile shows one-time notices; an action goes to the top widget, so close them first.
local function closeNotices()
    for _ = 1, 5 do
        local top = UIManager:getTopmostVisibleWidget()
        if not top or top == FileManager.instance then
            return
        end
        logger.info("Hearth smoke: closing notice", top.name or tostring(top))
        UIManager:close(top)
    end
end

-- A gesture as the input layer delivers it (koreader/frontend/ui/uimanager.lua:53, then
-- InputContainer:onGesture, koreader/frontend/ui/widget/container/inputcontainer.lua:259).
local function gesture(ges)
    ges.time = time.now()
    UIManager:sendEvent(Event:new("Gesture", ges))
end

local function swipe(direction)
    local center = Geom:new { x = Screen:getWidth() / 2, y = Screen:getHeight() / 2, w = 0, h = 0 }
    gesture { ges = "swipe", direction = direction, distance = Screen:getWidth() / 3, pos = center }
end

-- The middle page dot sits at the center of the bottom band (hearth/ui/home_screen.lua).
local function tapMiddleDot()
    local Tokens = require("hearth/theme/tokens")
    local y = Screen:getHeight() - math.floor(Tokens.px(Tokens.size.bottom) / 2)
    gesture { ges = "tap", pos = Geom:new { x = Screen:getWidth() / 2, y = y, w = 0, h = 0 } }
end

local function open()
    closeNotices()
    -- Same delivery as a gesture bound to the action (koreader/frontend/dispatcher.lua:1523).
    UIManager:sendEvent(Event:new("HearthShow"))
end

local function close()
    -- Back key path: the top widget should be Hearth's home screen.
    UIManager:sendEvent(Event:new("Close"))
end

local STEPS = {
    first = {
        function()
            closeNotices()
            shot("0-file-browser")
            open()
        end,
        function()
            logger.info("Hearth smoke: on top after the action:", topName())
            logView("after opening")
            shot("1-view-1")
            swipe("west")
        end,
        function()
            logView("after swipe west")
            shot("2-view-2")
            swipe("west")
        end,
        function()
            logView("after swipe west")
            shot("3-view-3")
            swipe("west")
        end,
        function()
            logView("after swipe west at the end")
            tapMiddleDot()
        end,
        function()
            logView("after tapping the middle dot")
            shot("4-view-2-by-dot")
            close()
        end,
        function()
            logger.info("Hearth smoke: on top after closing:", topName())
            shot("5-after-close")
        end,
    },
    restart = {
        open,
        function()
            logView("after opening")
            shot("6-after-restart")
            close()
        end,
        function()
            logger.info("Hearth smoke: on top after closing:", topName())
        end,
    },
}

local steps = assert(STEPS[phase], "unknown HEARTH_SMOKE_PHASE")

local function run(i)
    if i > #steps then
        logger.info("Hearth smoke: done")
        UIManager:quit()
        return
    end
    steps[i]()
    UIManager:scheduleIn(1.5, function()
        run(i + 1)
    end)
end

UIManager:scheduleIn(3, function()
    run(1)
end)
