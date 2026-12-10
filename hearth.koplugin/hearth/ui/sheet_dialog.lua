--[[--
A bottom sheet of its own, over whatever is on screen (milestone M7): the goal sheet, the
editors of the action button, the shortcuts and the ornament, and the synopsis of a book.

It is a window of its own, so that KOReader's dialogs (the action picker, the keyboard) can
open over it and it stays where it was when they close. It does not cover the screen
(koreader/frontend/ui/uimanager.lua:1229-1238): what is under it stays in sight, and a tap
there closes the sheet, as in the demos. Every gesture is the sheet's while it is open.
--]]

local BD = require("ui/bidi")
local Device = require("device")
local Geom = require("ui/geometry")
local InputContainer = require("ui/widget/container/inputcontainer")
local OverlapGroup = require("ui/widget/overlapgroup")
local UIManager = require("ui/uimanager")
local Refresh = require("hearth/core/refresh")
local Sheet = require("hearth/ui/components/sheet")
local Toaster = require("hearth/ui/toaster")

local Screen = Device.screen

local SheetDialog = InputContainer:extend {
    name = "hearth_sheet",
    --- Builds the content of the sheet: function(dialog, width) returning a widget `width`
    --- wide (Sheet.innerWidth). Called again after each change. Required.
    build = nil,
    --- Optional function called once the sheet has closed.
    on_close = nil,
    --- Optional function(delta) for a sheet with pages: called with 1 for the next page (a
    --- swipe to the left, or the page-forward key) and -1 for the previous one.
    on_page = nil,
}

function SheetDialog:init()
    self.dimen = Geom:new { x = 0, y = 0, w = Screen:getWidth(), h = Screen:getHeight() }
    if Device:hasKeys() then
        self.key_events.Back = { { Device.input.group.Back } }
        self.key_events.NextPage = { { Device.input.group.PgFwd } }
        self.key_events.PrevPage = { { Device.input.group.PgBack } }
    end
    self._toaster = Toaster.new(function(rect)
        self:rebuild()
        if rect and UIManager:getTopmostVisibleWidget() == self then
            Refresh.sheetChanged(rect)
        end
    end)
    self:rebuild()
end

--- Builds the sheet and the toast again, from `build`.
function SheetDialog:rebuild()
    if self[1] then
        self[1]:free()
    end
    local w, h = self.dimen.w, self.dimen.h
    local sheet = Sheet.build(w, self.build(self, Sheet.innerWidth(w)))
    -- A sheet taller than the screen keeps its top in sight.
    sheet.dimen.y = math.max(0, h - sheet.dimen.h)
    sheet.overlap_offset = { 0, sheet.dimen.y }
    self._sheet = sheet
    self[1] = OverlapGroup:new {
        dimen = Geom:new { w = w, h = h },
        allow_mirroring = false,
        sheet,
        self._toaster:build(w, h),
    }
end

--- Where the sheet is on screen, from its top to the bottom of the screen.
---@return table Geom
function SheetDialog:sheetRegion()
    local top = self._sheet.dimen.y
    return Geom:new { x = 0, y = top, w = self.dimen.w, h = self.dimen.h - top }
end

--- Shows the sheet.
function SheetDialog:show()
    Refresh.openSheet(self, self:sheetRegion())
end

--- Builds the sheet again after a change and repaints it, where it was and where it is now.
function SheetDialog:changed()
    local before = self:sheetRegion()
    self:rebuild()
    Refresh.sheetChanged(before:combine(self:sheetRegion()))
end

--- Shows a toast over the sheet, with the next repaint (hearth/ui/toaster.lua).
---@param text string
function SheetDialog:say(text)
    self._toaster:say(text)
end

--- Gestures: a tap or a long press above the sheet closes it; the others go to the sheet.
function SheetDialog:handleEvent(event)
    if event.handler == "onGesture" then
        local ges = event.args[1]
        local top = self._sheet.dimen.y
        if ges.ges == "swipe" and self.on_page then
            -- Mirrored in right-to-left interfaces (koreader/frontend/ui/bidi.lua:162).
            local direction = BD.flipDirectionIfMirroredUILayout(ges.direction)
            if direction == "west" or direction == "east" then
                self.on_page(direction == "west" and 1 or -1)
            end
        elseif ges.pos and ges.pos.y < top then
            if ges.ges == "tap" or ges.ges == "hold" then
                self:onClose()
            end
        else
            self._sheet:handleEvent(event)
        end
        return true
    end
    return InputContainer.handleEvent(self, event)
end

function SheetDialog:onBack()
    return self:onClose()
end

function SheetDialog:onNextPage()
    if self.on_page then
        self.on_page(1)
    end
    return true
end

function SheetDialog:onPrevPage()
    if self.on_page then
        self.on_page(-1)
    end
    return true
end

--- Closes the sheet. Safe to call twice.
function SheetDialog:onClose()
    if self._closed then
        return true
    end
    self._closed = true
    self._toaster:clear()
    Refresh.closeSheet(self, self:sheetRegion())
    if self.on_close then
        self.on_close()
    end
    return true
end

function SheetDialog:onCloseWidget()
    self._toaster:clear()
    if self[1] then
        self[1]:free()
    end
end

--- Shows a sheet whose content `build(dialog, width)` makes.
---@param build function
---@param on_close function|nil
---@param on_page function|nil
---@return table dialog
function SheetDialog.open(build, on_close, on_page)
    local dialog = SheetDialog:new { build = build, on_close = on_close, on_page = on_page }
    dialog:show()
    return dialog
end

return SheetDialog
