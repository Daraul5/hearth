--[[--
Hearth home screen: the full-screen view that will hold the swipeable widget views.

Milestone M1 draws a welcome card only. Views, page dots and swipes arrive in M2.
--]]

local Button = require("ui/widget/button")
local CenterContainer = require("ui/widget/container/centercontainer")
local Device = require("device")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local InputContainer = require("ui/widget/container/inputcontainer")
local TextBoxWidget = require("ui/widget/textboxwidget")
local TextWidget = require("ui/widget/textwidget")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local Fonts = require("hearth/theme/fonts")
local Refresh = require("hearth/core/refresh")
local Tokens = require("hearth/theme/tokens")
local _ = require("hearth/core/i18n").gettext

local Screen = Device.screen

local HomeScreen = InputContainer:extend {
    name = "hearth_home",
    -- Nothing under it needs repainting (koreader/frontend/ui/uimanager.lua:248).
    covers_fullscreen = true,
    --- Optional function called once the screen has closed.
    on_close = nil,
}

function HomeScreen:init()
    self.dimen = Geom:new { x = 0, y = 0, w = Screen:getWidth(), h = Screen:getHeight() }
    -- Back key on devices that have one (koreader/frontend/device/input.lua:119).
    if Device:hasKeys() then
        self.key_events.Close = { { Device.input.group.Back } }
    end
    self[1] = self:buildLayout()
end

--- Builds the whole screen: a background with the welcome card centered on it.
---@return table widget
function HomeScreen:buildLayout()
    return FrameContainer:new {
        background = Tokens.color.bg,
        bordersize = 0,
        padding = 0,
        width = self.dimen.w,
        height = self.dimen.h,
        CenterContainer:new {
            dimen = Geom:new { w = self.dimen.w, h = self.dimen.h },
            self:buildWelcomeCard(),
        },
    }
end

--- The welcome card of milestone M1.
---@return table widget
function HomeScreen:buildWelcomeCard()
    local card_w = self.dimen.w - 2 * Tokens.px(Tokens.size.margin)
    local inner_w = card_w - 2 * (Tokens.px(Tokens.size.pad) + Tokens.px(Tokens.size.border))
    local button_font, button_size = Fonts.spec("button")
    return FrameContainer:new {
        background = Tokens.color.card,
        color = Tokens.color.line,
        bordersize = Tokens.px(Tokens.size.border),
        radius = Tokens.px(Tokens.size.radius),
        padding = Tokens.px(Tokens.size.pad),
        width = card_w,
        VerticalGroup:new {
            align = "center",
            TextWidget:new {
                text = _("Hearth"),
                face = Fonts.face("title"),
                fgcolor = Tokens.color.ink,
                max_width = inner_w,
            },
            TextWidget:new {
                text = _("Your reading nook"),
                face = Fonts.face("subtitle"),
                fgcolor = Tokens.color.muted,
                max_width = inner_w,
            },
            VerticalSpan:new { width = Tokens.px(Tokens.size.space) },
            TextBoxWidget:new {
                text = _("Views and widgets arrive in the next step."),
                face = Fonts.face("body"),
                fgcolor = Tokens.color.ink,
                bgcolor = Tokens.color.card,
                alignment = "center",
                width = inner_w,
            },
            VerticalSpan:new { width = Tokens.px(Tokens.size.space) },
            Button:new {
                text = _("Go to the library"),
                text_font_face = button_font,
                text_font_size = button_size,
                -- No `background`: Button paints its border in that color, hiding it
                -- (koreader/frontend/ui/widget/button.lua:221-224). The default is white.
                bordersize = Tokens.px(Tokens.size.border),
                radius = math.floor(Tokens.px(Tokens.size.button_h) / 2),
                padding_h = Tokens.px(Tokens.size.button_pad),
                height = Tokens.px(Tokens.size.button_h),
                callback = function()
                    self:onClose()
                end,
            },
        },
    }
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
