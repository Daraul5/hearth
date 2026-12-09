--[[--
Smoke test for desktop KOReader. tools/smoke.sh copies it into a throwaway profile as
patches/2-hearth-smoke.lua ("2" = after UIManager is ready, koreader/frontend/userpatch.lua:13).
It opens Hearth the way a gesture would, checks what is on top, takes screenshots and quits.
Never shipped.
--]]

local Device = require("device")
local Event = require("ui/event")
local FileManager = require("apps/filemanager/filemanager")
local UIManager = require("ui/uimanager")
local logger = require("logger")

local shots_dir = assert(os.getenv("HEARTH_SMOKE_SHOTS"), "HEARTH_SMOKE_SHOTS is not set")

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

UIManager:scheduleIn(3, function()
    closeNotices()
    shot("0-file-browser")
    -- Same delivery as a gesture bound to the action (koreader/frontend/dispatcher.lua:1523).
    UIManager:sendEvent(Event:new("HearthShow"))
    UIManager:scheduleIn(2, function()
        logger.info("Hearth smoke: on top after the action:", topName())
        shot("1-hearth")
        -- Back key path: the top widget should be Hearth's home screen.
        UIManager:sendEvent(Event:new("Close"))
        UIManager:scheduleIn(2, function()
            logger.info("Hearth smoke: on top after closing:", topName())
            shot("2-after-close")
            logger.info("Hearth smoke: done")
            UIManager:quit()
        end)
    end)
end)
