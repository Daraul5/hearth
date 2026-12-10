--[[--
Phases "edit" and "edit-restart" of the smoke test (tools/smoke-patch.lua loads them with the
helpers they share). From fresh settings, a long press chooses a widget, then the edit mode
makes a new view, adds "Reading now", makes it 3×4 and moves it (the milestone M4 check); after
a restart the new view is still there, and it is renamed through KOReader's text input and
deleted with its confirmation.

Never shipped.
--]]

local Device = require("device")
local logger = require("logger")
local time = require("ui/time")

return function(h)
    local phases = {}

    phases.edit = {
        h.open,
        function()
            h.logView("after opening")
            -- Default view 1: "Reading now" covers rows 2 to 4.
            h.pressCell("hold", 2, 3)
        end,
        function()
            h.shot("e1-hold-chooses")
            h.logEdit("after the long press")
            h.tapButton("Move")
        end,
        function()
            -- View 1 is full: there is no cell to move it to, and a toast says so.
            h.shot("e2-no-room-to-move")
            h.logEdit("after Move")
            h.pressCell("tap", 2, 3)
        end,
        function()
            h.shot("e3-nothing-chosen")
            h.logEdit("after tapping it again")
            h.tapButton("View")
        end,
        function()
            h.shot("e4-view-sheet")
            h.logEdit("after View")
            h.tapButton("New view")
        end,
        function()
            h.shot("e5-new-view")
            h.logView("after New view")
            h.tapButton("Add widget")
        end,
        function()
            h.shot("e6-add-sheet")
            h.tapButton("Reading now")
        end,
        function()
            h.shot("e7-added")
            h.logWidgets("after adding")
            h.tapButton("−", 1) -- narrower
        end,
        function()
            h.tapButton("+", 2) -- taller
        end,
        function()
            h.shot("e8-three-by-four")
            h.logWidgets("after resizing")
            h.tapButton("Move")
        end,
        function()
            h.shot("e9-moving")
            h.logEdit("after Move")
            -- The busiest edit screen: dashed cells, outlines, badge and move targets.
            local start = time.now()
            h.hearth():paintTo(Device.screen.bb, 0, 0)
            logger.info("Hearth smoke: edit screen painted in", time.to_ms(time.since(start)), "ms")
            h.pressCell("tap", 2, 3)
        end,
        function()
            h.shot("e10-moved")
            h.logWidgets("after moving")
            h.tapButton("Done")
        end,
        function()
            h.shot("e11-done")
            h.logEdit("after Done")
            h.close()
        end,
        function()
            logger.info("Hearth smoke: on top after closing:", h.topName())
        end,
    }

    phases["edit-restart"] = {
        h.open,
        function()
            h.logView("after opening")
            h.logWidgets("after the restart")
            h.shot("e12-after-restart")
            h.pressCell("hold", 1, 1) -- a free cell: nothing chosen
        end,
        function()
            h.logEdit("after the long press")
            h.tapButton("View")
        end,
        function()
            h.tapText(h.currentView().name, 1, "view name")
        end,
        function()
            h.shot("e13-rename-dialog")
            logger.info("Hearth smoke: text input open:", h.lastDialog() and "yes" or "no")
            -- koreader/frontend/ui/widget/inputdialog.lua:594
            h.lastDialog():setInputText("Por la noche")
            h.pressDialogButton(h.lastDialog(), require("hearth/core/i18n").gettext("Save"))
        end,
        function()
            h.shot("e14-renamed")
            h.logWidgets("after renaming")
            h.tapButton("Delete view")
        end,
        function()
            h.shot("e15-confirm-delete")
            h.tapAt(h.lastTarget())
        end,
        function()
            h.shot("e16-deleted")
            h.logView("after deleting")
            h.logWidgets("after deleting")
            h.tapButton("Done")
        end,
        function()
            h.close()
        end,
        function()
            logger.info("Hearth smoke: on top after closing:", h.topName())
        end,
    }

    return phases
end
