--[[--
The toast of the home screen: one short message at a time, which goes away by itself after a
while (koreader/frontend/ui/uimanager.lua:335,440), as in the demos.
--]]

local Geom = require("ui/geometry")
local UIManager = require("ui/uimanager")
local Toast = require("hearth/ui/components/toast")
local Tokens = require("hearth/theme/tokens")

local Toaster = {}
Toaster.__index = Toaster

-- How long a toast stays, in seconds, as in the demos.
local TOAST_SECONDS = 2.6

--- A toaster that calls `on_expire(rect)` when its toast goes away by itself, with the screen
--- rectangle the toast took, so that only that part is refreshed.
---@param on_expire function
---@return table
function Toaster.new(on_expire)
    local toaster = setmetatable({ text = nil, rect = nil }, Toaster)
    toaster._expire = function()
        local rect = toaster.rect
        toaster.text, toaster.rect = nil, nil
        on_expire(rect)
    end
    return toaster
end

--- Shows `text` with the next repaint, in place of any toast on screen.
---@param text string
function Toaster:say(text)
    self.text = text
    UIManager:unschedule(self._expire)
    UIManager:scheduleIn(TOAST_SECONDS, self._expire)
end

--- Takes the toast away at once, without calling back.
function Toaster:clear()
    UIManager:unschedule(self._expire)
    self.text, self.rect = nil, nil
end

--- The toast, centered above the page dots of a `screen_w` × `screen_h` screen, or nil.
---@return table|nil widget with its overlap_offset set
function Toaster:build(screen_w, screen_h)
    if not self.text then
        return nil
    end
    local toast = Toast.build(self.text, screen_w)
    local size = toast:getSize()
    self.rect = Geom:new {
        x = math.floor((screen_w - size.w) / 2),
        y = screen_h - Tokens.px(Tokens.size.toast_bottom) - size.h,
        w = size.w,
        h = size.h,
    }
    toast.overlap_offset = { self.rect.x, self.rect.y }
    return toast
end

return Toaster
