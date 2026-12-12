--[[--
Hearth home screen: full-screen views of widgets, changed with a swipe and shown at once.

Layout, from the demos: a header row (hearth/ui/view_header.lua), the view's grid, and the
page dots. Swipe left for the next view and right for the previous one, or tap a dot. No
animation, so e-ink leaves no ghosts. The clock and the battery are brought up to date every
minute, except while the device sleeps. A long press, or the pencil, starts the edit mode
(hearth/ui/edit_mode.lua), whose bar replaces the header.

Milestone M8: the tab at the top, or a swipe down from the top edge, opens the top menu
(hearth/ui/quick_menu.lua). A view may show a wallpaper under everything; then the header and
the dots sit on pills, and in the edit mode a band covers the top (rule C19). The wallpaper is
decoded once and kept until the screen closes (hearth/ui/wallpaper_image.lua).
--]]

local BD = require("ui/bidi")
local CenterContainer = require("ui/widget/container/centercontainer")
local Device = require("device")
local Dispatcher = require("dispatcher")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local InputContainer = require("ui/widget/container/inputcontainer")
local OverlapGroup = require("ui/widget/overlapgroup")
local UIManager = require("ui/uimanager")
local logger = require("logger")
local time = require("ui/time")
local Context = require("hearth/data/context")
local EditBar = require("hearth/ui/edit_bar")
local EditMode = require("hearth/ui/edit_mode")
local Grid = require("hearth/core/grid")
local HomeWallpaper = require("hearth/ui/home_wallpaper")
local LayoutEdit = require("hearth/core/layout_edit")
local MenuHandle = require("hearth/ui/components/menu_handle")
local PageDots = require("hearth/ui/page_dots")
local QuickMenu = require("hearth/ui/quick_menu")
local Refresh = require("hearth/core/refresh")
local Toaster = require("hearth/ui/toaster")
local Tokens = require("hearth/theme/tokens")
local TopCard = require("hearth/ui/components/top_card")
local ViewHeader = require("hearth/ui/view_header")
local ViewPage = require("hearth/ui/view_page")
local WidgetActions = require("hearth/ui/widget_actions")
local _ = require("hearth/core/i18n").gettext

local Screen = Device.screen

local HomeScreen = InputContainer:extend {
    name = "hearth_home",
    -- Nothing under it needs repainting (koreader/frontend/ui/uimanager.lua:248).
    covers_fullscreen = true,
    --- The settings store (hearth/core/store.lua). Required.
    store = nil,
    --- The file browser or the reader that opens Hearth. Required.
    ui = nil,
    --- Function that shows Hearth's library (main.lua). Required.
    open_library = nil,
    --- Optional function called once the screen has closed.
    on_close = nil,
}

function HomeScreen:init()
    self._opened_at = time.now()
    self.dimen = Geom:new { x = 0, y = 0, w = Screen:getWidth(), h = Screen:getHeight() }
    self._rotation = Screen:getRotationMode()
    -- Keys on devices that have them (koreader/frontend/device/input.lua:117-119).
    if Device:hasKeys() then
        self.key_events.Back = { { Device.input.group.Back } }
        self.key_events.NextView = { { Device.input.group.PgFwd } }
        self.key_events.PrevView = { { Device.input.group.PgBack } }
    end
    -- Same pattern as plugins/statistics.koplugin/calendarview.lua:1135-1140.
    if Device:isTouchDevice() then
        self.ges_events.Swipe = { GestureRange:new { ges = "swipe", range = self.dimen } }
    end
    self.ctx = Context.new(self.ui, WidgetActions.new(self))
    self._wallpaper = HomeWallpaper.new()
    self._tick = function()
        self:onMinuteTick()
    end
    -- A toast that goes away by itself refreshes only where it was, and only when in sight.
    self._toaster = Toaster.new(function(rect)
        self:rebuild()
        if rect and UIManager:getTopmostVisibleWidget() == self then
            Refresh.region(self, rect)
        end
    end)
    self[1] = self:buildLayout()
    self:scheduleTick()
    -- Rule E3: under 1 s on the Kindle (koreader/frontend/ui/time.lua:149,164,300).
    logger.dbg("Hearth: home screen built in", time.to_ms(time.since(self._opened_at)), "ms")
end

--- Rule E3 again, up to the end of the first paint: what the reader waits for, before the
--- e-ink refresh itself.
function HomeScreen:paintTo(bb, x, y)
    InputContainer.paintTo(self, bb, x, y)
    if self._opened_at then
        logger.dbg("Hearth: home screen painted in", time.to_ms(time.since(self._opened_at)), "ms")
        self._opened_at = nil
    end
end

--- Runs a Dispatcher action as if Hearth were not on top. Dispatcher sends its event to the
--- topmost widget only (koreader/frontend/dispatcher.lua:1519, ui/uimanager.lua:884), that is
--- Hearth, so while it runs Hearth passes on the events it does not use to the file browser or
--- the reader. Dialogs the action opens (history, front light, menu) appear over Hearth.
---@param action string|table an action id, or a Dispatcher settings table
function HomeScreen:runAction(action)
    if type(action) == "string" then
        action = { [action] = true }
    end
    self._forward_events = true
    Dispatcher:execute(action)
    self._forward_events = false
end

function HomeScreen:handleEvent(event)
    -- Gestures reach Hearth before its widgets do, so the edit mode can take them first.
    if event.handler == "onGesture" and self:interceptGesture(event.args[1], event) then
        return true
    end
    if InputContainer.handleEvent(self, event) then
        return true
    end
    if self._forward_events then
        return self.ui:handleEvent(event)
    end
    return false
end

-- The header: the edit bar in the edit mode, the view's title row otherwise.
function HomeScreen:buildHeader(width, chips)
    local margin = Tokens.px(Tokens.size.margin)
    if self._edit then
        local bar = EditBar.build(self._edit, width, chips)
        bar.overlap_offset = { margin, Tokens.px(Tokens.size.edit_bar_top) }
        return bar
    end
    local views, index = self.store:views(), self.store:currentIndex()
    local header = ViewHeader.build(views[index].name, index, #views, width, {
        on_library = function()
            self.open_library()
        end,
        on_edit = function()
            self:enterEdit()
        end,
    }, chips)
    header.overlap_offset = { margin, Tokens.px(Tokens.size.header_top) }
    return header
end

-- The view's grid, and the screen area of its widgets that change every minute, for the tick.
function HomeScreen:buildPage(w, h, chips)
    local margin = Tokens.px(Tokens.size.margin)
    local top = Tokens.px(Tokens.size.top)
    local grid_state = self._edit and self._edit:gridState()
    if grid_state then
        grid_state.filled = chips
    end
    local view = self.store:views()[self.store:currentIndex()]
    local page, every_minute = ViewPage.build(
        view,
        w - 2 * margin,
        h - top - Tokens.px(Tokens.size.bottom),
        self.ctx,
        grid_state
    )
    page.overlap_offset = { margin, top }
    self._minute_region = nil
    for _, rect in ipairs(every_minute) do
        local screen_rect =
            Geom:new { x = rect.x + margin, y = rect.y + top, w = rect.w, h = rect.h }
        self._minute_region = self._minute_region and self._minute_region:combine(screen_rect)
            or screen_rect
    end
    return page
end

-- The page dots, at the bottom.
function HomeScreen:buildDots(w, h, chips)
    local bottom = Tokens.px(Tokens.size.bottom)
    local dots = CenterContainer:new {
        dimen = Geom:new { w = w, h = bottom },
        PageDots.build(#self.store:views(), self.store:currentIndex(), function(i)
            self:showView(i)
        end, chips),
    }
    dots.overlap_offset = { 0, h - bottom }
    return dots
end

--- Builds the whole screen for the current view: the wallpaper, then (over a wallpaper, in
--- the edit mode) the band of the demos under the edit bar, the header, the grid, the dots,
--- the tab of the top menu, the sheet of the edit mode and the toast.
---@return table widget
function HomeScreen:buildLayout()
    local w, h = self.dimen.w, self.dimen.h
    local wallpaper = self._wallpaper:layer(self.store, self.store:currentIndex(), w, h)
    -- Over a wallpaper, no text sits on the picture (rule C19).
    local chips = wallpaper ~= nil
    local layers = { dimen = Geom:new { w = w, h = h }, allow_mirroring = false }
    layers[#layers + 1] = wallpaper
    if self._edit and chips then
        layers[#layers + 1] = TopCard.build(w, nil, { h = Tokens.px(Tokens.size.top) })
    end
    layers[#layers + 1] = self:buildHeader(w - 2 * Tokens.px(Tokens.size.margin), chips)
    layers[#layers + 1] = self:buildPage(w, h, chips)
    layers[#layers + 1] = self:buildDots(w, h, chips)
    if not self._edit then
        local handle = MenuHandle.build(function()
            self:openMenu()
        end)
        handle.overlap_offset = { math.floor((w - handle:getSize().w) / 2), 0 }
        layers[#layers + 1] = handle
    end
    -- Kept to pass it gestures (HomeScreen:interceptGesture).
    self._sheet = self._edit and self._edit:buildSheet(w, h)
    layers[#layers + 1] = self._sheet
    layers[#layers + 1] = self._toaster:build(w, h)
    return FrameContainer:new {
        background = Tokens.color.bg,
        bordersize = 0,
        padding = 0,
        OverlapGroup:new(layers),
    }
end

--- The wallpapers there are (hearth/ui/home_wallpaper.lua), looked at again with `reload`:
--- the wallpaper sheet opens.
---@param reload boolean|nil
---@return table[]
function HomeScreen:wallpaperCatalog(reload)
    if reload then
        self._wallpaper:filesChanged()
    end
    return self._wallpaper:catalog()
end

--- Opens the top menu, outside the edit mode.
function HomeScreen:openMenu()
    if self._menu or self._edit then
        return
    end
    self._menu = QuickMenu.open {
        ui = self.ui,
        -- The wallpaper may have a night picture; KOReader repaints everything itself.
        on_night = function()
            self:rebuild()
        end,
        on_close = function()
            self._menu = nil
        end,
    }
    logger.dbg("Hearth: top menu open")
end

--- The screen turned (KOReader's SetDimensions, passed on by main.lua): everything is laid out
--- again for the new size. The file browser also sends SetDimensions each time it is laid out
--- again (koreader/frontend/apps/filemanager/filemanager.lua:433,789-803), which other plugins
--- may ask for right after it shows, with nothing turned (rotation mode, base/ffi/
--- framebuffer.lua:428): then nothing is done, to spare a rebuild and a second full flash.
function HomeScreen:resize()
    local w, h, rotation = Screen:getWidth(), Screen:getHeight(), Screen:getRotationMode()
    if w == self.dimen.w and h == self.dimen.h and rotation == self._rotation then
        return
    end
    self._rotation = rotation
    self.dimen = Geom:new { x = 0, y = 0, w = w, h = h }
    if Device:isTouchDevice() then
        self.ges_events.Swipe = { GestureRange:new { ges = "swipe", range = self.dimen } }
    end
    self._wallpaper:free()
    self:rebuild()
    Refresh.full(self)
end

--- Screen rectangle of the grid.
---@return table with x, y, w and h
function HomeScreen:gridArea()
    local margin = Tokens.px(Tokens.size.margin)
    local top = Tokens.px(Tokens.size.top)
    return {
        x = margin,
        y = top,
        w = self.dimen.w - 2 * margin,
        h = self.dimen.h - top - Tokens.px(Tokens.size.bottom),
    }
end

--- Gestures taken before the widgets get them: a long press starts the edit mode, and while
--- it is on, the edit mode looks at every gesture first (EditMode:gesture).
---@param ges table KOReader gesture (koreader/frontend/device/gesturedetector.lua)
---@param event table the Gesture event that carries it
---@return boolean taken
function HomeScreen:interceptGesture(ges, event)
    if self._edit then
        return self._edit:gesture(ges, event, self._sheet)
    end
    if ges.ges == "hold" then
        self:enterEdit(ges.pos)
        return true
    end
    -- A swipe down from the top edge opens the top menu; the swipe's position is where it
    -- started (koreader/frontend/device/gesturedetector.lua:930).
    if
        ges.ges == "swipe"
        and ges.direction == "south"
        and ges.pos.y < Tokens.px(Tokens.size.menu_swipe_from)
    then
        self:openMenu()
        return true
    end
    return false
end

--- Cell of the view on screen under a screen point, or nil.
---@param pos table with x and y
---@return integer|nil x, integer|nil y
function HomeScreen:cellAt(pos)
    local view = self.store:views()[self.store:currentIndex()]
    return Grid.cellAt(self:gridArea(), view, pos.x, pos.y, Tokens.px(Tokens.size.gap))
end

--- Starts the edit mode, choosing the widget under `pos` if there is one.
---@param pos table|nil screen point of a long press
function HomeScreen:enterEdit(pos)
    if not self.store:canEdit() then
        self:say(_("These settings come from a newer Hearth: they cannot be edited here"))
        return self:changed()
    end
    local selected
    if pos then
        local x, y = self:cellAt(pos)
        local widget = x
            and LayoutEdit.widgetAt(self.store:views()[self.store:currentIndex()], x, y)
        selected = widget and widget.id
    end
    self._edit = EditMode.new(self, selected)
    if not selected then
        self:say(_("Edit mode: tap a widget to choose it"))
    end
    self:changed()
    logger.dbg("Hearth: edit mode on")
end

--- Ends the edit mode: saves the views and clears the screen with a full refresh.
function HomeScreen:leaveEdit()
    self._edit:free()
    self._edit = nil
    self._toaster:clear()
    self.store:flush()
    self:rebuild()
    Refresh.full(self)
    logger.dbg("Hearth: edit mode off")
end

--- Rebuilds and repaints after a change of the edit mode.
--- Reads the books and the statistics again, as when the library closes over Hearth: a status
--- or a favorite may have changed there. The old context is freed after the new screen is
--- built, since the old one still holds its covers.
function HomeScreen:booksChanged()
    local old = self.ctx
    self.ctx = Context.new(self.ui, WidgetActions.new(self))
    self:rebuild()
    old:free()
end

function HomeScreen:changed()
    self:rebuild()
    Refresh.changed(self)
end

--- Shows a toast with the next repaint (hearth/ui/toaster.lua).
---@param text string
function HomeScreen:say(text)
    self._toaster:say(text)
end

--- Shows another view. Indexes out of range, and the view already on screen, do nothing.
---@param index integer
---@return boolean shown
function HomeScreen:showView(index)
    local store = self.store
    if index < 1 or index > #store:views() or index == store:currentIndex() then
        return false
    end
    store:setCurrentIndex(index)
    if self._edit then
        self._edit:viewShown()
    end
    self:rebuild()
    Refresh.viewChanged(self, store:fullRefreshEvery())
    logger.dbg("Hearth: showing view", index)
    return true
end

--- Builds the screen again, with the data the context holds.
function HomeScreen:rebuild()
    self[1]:free()
    self[1] = self:buildLayout()
end

--- Schedules the next minute tick, on the next minute change of the clock
--- (koreader/frontend/ui/uimanager.lua:335,440).
function HomeScreen:scheduleTick()
    UIManager:unschedule(self._tick)
    UIManager:scheduleIn(60 - os.time() % 60, self._tick)
end

--- Brings the clock and the battery up to date. Only their part of the screen is refreshed,
--- and only when Hearth is in sight; under a dialog (or the sleep screen), the new time shows
--- when UIManager repaints Hearth as the dialog closes.
function HomeScreen:onMinuteTick()
    self.ctx:refreshDevice()
    if self._minute_region then
        self:rebuild()
        if UIManager:getTopmostVisibleWidget() == self then
            Refresh.region(self, self._minute_region)
        end
    end
    self:scheduleTick()
end

--- The device goes to sleep (broadcast, koreader/frontend/device/generic/device.lua:1096):
--- no ticks until it wakes up. Not consumed, so the event keeps going.
function HomeScreen:onSuspend()
    UIManager:unschedule(self._tick)
end

--- The device wakes up (device.lua:1119): the clock is behind, bring it up to date now.
function HomeScreen:onResume()
    self:onMinuteTick()
end

--- Swipe left for the next view, right for the previous one; mirrored in right-to-left
--- interfaces (koreader/frontend/ui/bidi.lua:162), like the page dots.
function HomeScreen:onSwipe(arg, ges)
    local direction = BD.flipDirectionIfMirroredUILayout(ges.direction)
    if direction == "west" then
        self:showView(self.store:currentIndex() + 1)
        return true
    elseif direction == "east" then
        self:showView(self.store:currentIndex() - 1)
        return true
    end
    return false
end

function HomeScreen:onNextView()
    self:showView(self.store:currentIndex() + 1)
    return true
end

function HomeScreen:onPrevView()
    self:showView(self.store:currentIndex() - 1)
    return true
end

--- UIManager sends FlushSettings to a widget it closes (uimanager.lua:223). Not consumed,
--- so the event keeps going.
function HomeScreen:onFlushSettings()
    self.store:flush()
end

--- The Back key, on devices that have one: closes a sheet, ends the edit mode, or closes Hearth.
function HomeScreen:onBack()
    if self._edit and self._edit.sheet then
        self._edit:closeSheet()
    elseif self._edit then
        self:leaveEdit()
    else
        self:onClose()
    end
    return true
end

--- Closes the home screen and goes back to what was under it. Safe to call twice.
function HomeScreen:onClose()
    if self._closed then
        return true
    end
    self._closed = true
    Refresh.close(self)
    if self.on_close then
        self.on_close()
    end
    return true
end

--- UIManager sends CloseWidget once the screen is off the stack (uimanager.lua:215): stop the
--- tick and free the screen, the covers and the wallpapers, which UIManager does not free.
function HomeScreen:onCloseWidget()
    UIManager:unschedule(self._tick)
    self._toaster:clear()
    self[1]:free()
    self.ctx:free()
    self._wallpaper:free()
    if self._edit then
        self._edit:free()
    end
end

return HomeScreen
