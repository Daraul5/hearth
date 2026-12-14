--[[--
Hearth's top menu (milestone M8): a card hanging from the top of the screen, over the home
screen or over the book. It holds few things, as decided in the demos: the time and the battery,
a button for KOReader's own menu, where everything else stays, the front light, dark mode, Wi-Fi
and rotation. In the reader it also shows the book's card with "Exit book".

Every button sends one of KOReader's own events to the file browser or the reader, which pass it
to their DeviceListener and NetworkListener (koreader/frontend/apps/filemanager/
filemanager.lua:414-415, apps/reader/readerui.lua:452,457): Hearth does none of it itself (rule
C20). It is a window of its own, like the bottom sheets (hearth/ui/sheet_dialog.lua): what is
under it stays in sight, and a tap there, or a swipe up, closes it.
--]]

local Device = require("device")
local Event = require("ui/event")
local Geom = require("ui/geometry")
local InputContainer = require("ui/widget/container/inputcontainer")
local OverlapGroup = require("ui/widget/overlapgroup")
local UIManager = require("ui/uimanager")
local logger = require("logger")
local time = require("ui/time")
local ClockDate = require("hearth/widgets/clock_date")
local DeviceData = require("hearth/data/device")
local Flow = require("hearth/ui/components/flow")
local LightSteps = require("hearth/core/light_steps")
local QuickMenuParts = require("hearth/ui/quick_menu_parts")
local ReaderCard = require("hearth/ui/reader_card")
local Refresh = require("hearth/core/refresh")
local Store = require("hearth/core/store")
local Tokens = require("hearth/theme/tokens")
local TopCard = require("hearth/ui/components/top_card")

local Input = Device.input
local Screen = Device.screen

local QuickMenu = InputContainer:extend {
    name = "hearth_quick_menu",
    --- The file browser or the reader under the menu. Required.
    ui = nil,
    --- In the reader, the open book (hearth/data/reading_now.lua) with its cover_bb, which the
    --- menu does not free; nil at home.
    book = nil,
    --- In the reader, a function that leaves the book for Hearth's home screen.
    on_exit_book = nil,
    --- Optional function called after dark mode changes.
    on_night = nil,
    --- Optional function called once the menu has closed.
    on_close = nil,
}

function QuickMenu:init()
    self.dimen = Geom:new { x = 0, y = 0, w = Screen:getWidth(), h = Screen:getHeight() }
    self.reader = self.book ~= nil
    if Device:hasKeys() then
        self.key_events.Back = { { Device.input.group.Back } }
    end
    self:rebuild()
end

-- What the rows show, read now.
function QuickMenu:state()
    local state = DeviceData.snapshot()
    state.night = Store.nightMode()
    if not self.reader then
        state.date = ClockDate.longDate(os.date("*t", state.now))
    end
    return state
end

--- Builds the card again, with the device as it is now.
function QuickMenu:rebuild()
    if self[1] then
        self[1]:free()
    end
    local w = self.dimen.w
    local inner = w - 2 * Tokens.px(Tokens.size.margin)
    local state = self:state()
    local rows = { QuickMenuParts.header(self, state, inner) }
    if self.book then
        rows[#rows + 1] = ReaderCard.build(self, self.book, inner)
    end
    rows[#rows + 1] = QuickMenuParts.light(self, state, inner)
    rows[#rows + 1] = QuickMenuParts.toggles(self, state, inner)
    local size = Tokens.size
    self._card = TopCard.build(w, Flow.column(Tokens.px(size.menu_gap), rows), {
        radius = size.menu_radius,
        pad_top = size.menu_pad_top,
        pad_side = size.margin,
        pad_bottom = size.menu_pad_bottom,
    })
    self[1] = OverlapGroup:new {
        dimen = Geom:new { w = w, h = self.dimen.h },
        allow_mirroring = false,
        self._card,
    }
end

--- Where the card is on screen.
---@return table Geom
function QuickMenu:region()
    return Geom:new { x = 0, y = 0, w = self.dimen.w, h = self._card.dimen.h }
end

function QuickMenu:show()
    Refresh.openSheet(self, self:region())
end

--- Builds the card again after a change and repaints where it was and where it is now.
function QuickMenu:changed()
    local before = self:region()
    self:rebuild()
    Refresh.sheetChanged(before:combine(self:region()))
end

--- Gestures: a swipe up, or a tap or long press below the card, closes the menu; the others
--- go to the card. Every gesture is the menu's while it is open.
function QuickMenu:handleEvent(event)
    if event.handler == "onGesture" then
        local ges = event.args[1]
        if ges.ges == "swipe" then
            if ges.direction == "north" then
                self:onClose()
            end
        elseif ges.pos and ges.pos.y >= self._card.dimen.h then
            if ges.ges == "tap" or ges.ges == "hold" then
                self:onClose()
            end
        else
            self._card:handleEvent(event)
        end
        return true
    end
    return InputContainer.handleEvent(self, event)
end

-- Sends one of KOReader's events to the file browser or the reader.
function QuickMenu:send(name, ...)
    self.ui:handleEvent(Event:new(name, ...))
end

--- Sets the front light; the lowest value turns it off, as KOReader does
--- (koreader/frontend/device/devicelistener.lua:116).
---@param value integer
function QuickMenu:setLight(value)
    self:send("SetFlIntensity", value)
    self:changed()
end

--- One segment brighter (1) or dimmer (-1).
---@param delta integer
function QuickMenu:stepLight(delta)
    local state = DeviceData.snapshot()
    if state.frontlight then
        local low, high = state.frontlight_min, state.frontlight_max
        self:setLight(LightSteps.step(state.frontlight, low, high, delta))
    end
end

--- KOReader's night mode, which repaints the whole screen with a full refresh itself
--- (devicelistener.lua:14-27): the card is built again for that repaint.
function QuickMenu:toggleNight()
    self:send("ToggleNightMode")
    if self.on_night then
        self.on_night()
    end
    self:rebuild()
end

--- KOReader's Wi-Fi switch (koreader/frontend/ui/network/networklistener.lua:54). Turning it
--- on takes a while: the button follows when KOReader says it is connected (below).
function QuickMenu:toggleWifi()
    self:send("ToggleWifi")
    self:changed()
end

--- Portrait or landscape, as KOReader's "rotate" swaps them (devicelistener.lua:276). The menu
--- closes first: the screen under it is laid out again.
function QuickMenu:rotate()
    self:onClose()
    self:send("SwapRotation")
end

--- KOReader's own menu, with all its options: the reader's (koreader/frontend/apps/reader/
--- modules/readermenu.lua:390) or, at home, the file browser's, which opens over Hearth
--- (apps/filemanager/filemanagermenu.lua:1028).
---
--- KOReader builds that menu the first time it opens it, asking every plugin for its entries
--- (readermenu.lua:392-394): with many plugins, and after a long sleep, it took 3 s on the
--- Kindle. So Hearth's menu goes away first, before KOReader starts on its own (uimanager.lua:
--- 369, a tick after the next repaint), and the taps made while it was being built are
--- dropped, as KOReader drops them after a slow dictionary lookup (apps/reader/modules/
--- readerdictionary.lua:1560, device/input.lua:1803). Otherwise they land on its tabs, where
--- the folder one closes the book.
function QuickMenu:koreaderMenu()
    self:onClose()
    UIManager:tickAfterNext(function()
        local start = time.now()
        self:send("ShowMenu")
        Input:inhibitInputUntil(true)
        logger.dbg("Hearth: KOReader's menu opened in", time.to_ms(time.since(start)), "ms")
    end)
end

function QuickMenu:exitBook()
    self:onClose()
    if self.on_exit_book then
        self.on_exit_book()
    end
end

--- KOReader tells every window when the network comes and goes
--- (koreader/frontend/ui/network/manager.lua:109,408). Not consumed.
function QuickMenu:onNetworkConnected()
    if not self._closed then
        self:changed()
    end
end

QuickMenu.onNetworkDisconnected = QuickMenu.onNetworkConnected

function QuickMenu:onBack()
    return self:onClose()
end

--- Closes the menu. Safe to call twice.
function QuickMenu:onClose()
    if self._closed then
        return true
    end
    self._closed = true
    Refresh.closeSheet(self, self:region())
    if self.on_close then
        self.on_close()
    end
    return true
end

function QuickMenu:onCloseWidget()
    if self[1] then
        self[1]:free()
    end
end

--- Shows the menu.
---@param opts table ui, and book, on_exit_book, on_night, on_close (see above)
---@return table menu
function QuickMenu.open(opts)
    local menu = QuickMenu:new(opts)
    menu:show()
    return menu
end

return QuickMenu
