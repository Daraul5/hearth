--[[--
Hearth home screen: full-screen views of widgets, changed with a swipe and shown at once.

Layout, from the demos: a header row (view title on the left; "1 / 3" and a round button on
the right), the view's grid, and the page dots at the bottom. Swipe left for the next view and
right for the previous one, or tap a dot. There is no animation, so e-ink leaves no ghosts.
--]]

local BD = require("ui/bidi")
local CenterContainer = require("ui/widget/container/centercontainer")
local Device = require("device")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local IconButton = require("ui/widget/iconbutton")
local InputContainer = require("ui/widget/container/inputcontainer")
local OverlapGroup = require("ui/widget/overlapgroup")
local TextWidget = require("ui/widget/textwidget")
local logger = require("logger")
local time = require("ui/time")
local Fonts = require("hearth/theme/fonts")
local PageDots = require("hearth/ui/page_dots")
local Refresh = require("hearth/core/refresh")
local Tokens = require("hearth/theme/tokens")
local ViewPage = require("hearth/ui/view_page")
local T = require("ffi/util").template

local Screen = Device.screen

local HomeScreen = InputContainer:extend {
    name = "hearth_home",
    -- Nothing under it needs repainting (koreader/frontend/ui/uimanager.lua:248).
    covers_fullscreen = true,
    --- The settings store (hearth/core/store.lua). Required.
    store = nil,
    --- Optional function called once the screen has closed.
    on_close = nil,
}

function HomeScreen:init()
    local start = time.now()
    self.dimen = Geom:new { x = 0, y = 0, w = Screen:getWidth(), h = Screen:getHeight() }
    -- Keys on devices that have them (koreader/frontend/device/input.lua:117-119).
    if Device:hasKeys() then
        self.key_events.Close = { { Device.input.group.Back } }
        self.key_events.NextView = { { Device.input.group.PgFwd } }
        self.key_events.PrevView = { { Device.input.group.PgBack } }
    end
    -- Same pattern as plugins/statistics.koplugin/calendarview.lua:1135-1140.
    if Device:isTouchDevice() then
        self.ges_events.Swipe = { GestureRange:new { ges = "swipe", range = self.dimen } }
    end
    self[1] = self:buildLayout()
    -- Rule E3: under 1 s on the Kindle (koreader/frontend/ui/time.lua:149,164,300).
    logger.dbg("Hearth: home screen built in", time.to_ms(time.since(start)), "ms")
end

--- Builds the whole screen for the current view.
---@return table widget
function HomeScreen:buildLayout()
    local w, h = self.dimen.w, self.dimen.h
    local margin = Tokens.px(Tokens.size.margin)
    local top = Tokens.px(Tokens.size.top)
    local bottom = Tokens.px(Tokens.size.bottom)
    local views = self.store:views()
    local index = self.store:currentIndex()

    local header = self:buildHeader(views[index].name, index, #views, w - 2 * margin)
    header.overlap_offset = { margin, Tokens.px(Tokens.size.header_top) }
    local page = ViewPage.build(views[index], w - 2 * margin, h - top - bottom)
    page.overlap_offset = { margin, top }
    local dots = CenterContainer:new {
        dimen = Geom:new { w = w, h = bottom },
        PageDots.build(#views, index, function(i)
            self:showView(i)
        end),
    }
    dots.overlap_offset = { 0, h - bottom }

    return FrameContainer:new {
        background = Tokens.color.bg,
        bordersize = 0,
        padding = 0,
        OverlapGroup:new {
            dimen = Geom:new { w = w, h = h },
            allow_mirroring = false,
            header,
            page,
            dots,
        },
    }
end

--- Header row: the view title on the left; "index / count" and the round button on the right.
--- Both sit on the bottom edge of the row, as in the demos.
---@return table widget
function HomeScreen:buildHeader(title, index, count, width)
    local height = Tokens.px(Tokens.size.header_h)
    local right = HorizontalGroup:new {
        align = "center",
        TextWidget:new {
            text = T("%1 / %2", index, count),
            face = Fonts.face("caption"),
            fgcolor = Tokens.color.muted,
        },
        HorizontalSpan:new { width = Tokens.px(Tokens.size.header_gap) },
        self:buildLibraryButton(),
    }
    local right_size = right:getSize()
    local left = TextWidget:new {
        text = title,
        face = Fonts.face("title"),
        fgcolor = Tokens.color.ink,
        max_width = width - right_size.w - Tokens.px(Tokens.size.gap),
    }
    left.overlap_offset = { 0, height - left:getSize().h }
    right.overlap_offset = { width - right_size.w, height - right_size.h }
    return OverlapGroup:new {
        dimen = Geom:new { w = width, h = height },
        allow_mirroring = false,
        left,
        right,
    }
end

--- Round button that leaves Hearth for KOReader's file browser.
--- Provisional: in the demos this slot holds the edit pencil (milestone M4), and the library
--- moves to the shortcuts widget (M3).
---@return table widget
function HomeScreen:buildLibraryButton()
    local size = Tokens.px(Tokens.size.button_h)
    local border = Tokens.px(Tokens.size.border)
    local icon = Tokens.px(Tokens.size.icon)
    return FrameContainer:new {
        background = Tokens.color.card,
        color = Tokens.color.line,
        bordersize = border,
        radius = math.floor(size / 2),
        padding = 0,
        -- The padding widens the tap area to the whole button (iconbutton.lua:62-74).
        IconButton:new {
            icon = "appbar.filebrowser",
            width = icon,
            height = icon,
            padding = math.floor((size - 2 * border - icon) / 2),
            callback = function()
                self:onClose()
            end,
        },
    }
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
    self[1]:free()
    self[1] = self:buildLayout()
    Refresh.viewChanged(self, store:fullRefreshEvery())
    logger.dbg("Hearth: showing view", index)
    return true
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

--- Closes the home screen and goes back to what was under it.
function HomeScreen:onClose()
    Refresh.close(self)
    if self.on_close then
        self.on_close()
    end
    return true
end

return HomeScreen
