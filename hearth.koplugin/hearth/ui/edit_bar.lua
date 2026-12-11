--[[--
Bar of the edit mode, in place of the view title, as in the demos. Two rows: a title with
"Done" (or "Cancel" while moving), then the tools for that moment:

* nothing chosen: "Add widget", "View" and a hint;
* a widget chosen: "Move", width − +, height − +, "Other view" and "Remove", and "Settings"
  next to "Done" when the widget has a setting (hearth/core/widget_settings.lua);
* moving it: how to choose the cell.
--]]

local CenterContainer = require("ui/widget/container/centercontainer")
local Geom = require("ui/geometry")
local OverlapGroup = require("ui/widget/overlapgroup")
local Flow = require("hearth/ui/components/flow")
local Names = require("hearth/widgets/names")
local PillButton = require("hearth/ui/components/pill_button")
local Text = require("hearth/ui/components/text")
local Tokens = require("hearth/theme/tokens")
local WidgetSettings = require("hearth/core/widget_settings")
local _ = require("hearth/core/i18n").gettext
local T = require("ffi/util").template

local EditBar = {}

-- A value between its − and + buttons: "Width 3".
local function stepper(text, min_w, can_minus, can_plus, on_minus, on_plus)
    local value = Text.line { text = text, style = "control" }
    return Flow.row(Tokens.px(Tokens.size.control_gap), {
        PillButton.step("−", can_minus, on_minus),
        CenterContainer:new {
            dimen = Geom:new {
                w = math.max(min_w, value:getSize().w + 2 * Tokens.px(Tokens.size.button_gap)),
                h = Tokens.px(Tokens.size.button_h),
            },
            value,
        },
        PillButton.step("+", can_plus, on_plus),
    })
end

-- Tools for the chosen widget; without icons when they do not fit.
local function widgetTools(edit, widget, width, with_icons)
    local function icon(name)
        return with_icons and name or nil
    end
    local value_w = Tokens.px(Tokens.size.value_w)
    local items = {
        PillButton.build {
            text = _("Move"),
            icon = icon("move"),
            text_style = "control",
            on_tap = function()
                edit:startMove()
            end,
        },
        stepper(
            T(_("Width %1"), widget.w),
            value_w,
            edit:canResize(-1, 0),
            edit:canResize(1, 0),
            function()
                edit:resize(-1, 0)
            end,
            function()
                edit:resize(1, 0)
            end
        ),
        stepper(
            T(_("Height %1"), widget.h),
            value_w,
            edit:canResize(0, -1),
            edit:canResize(0, 1),
            function()
                edit:resize(0, -1)
            end,
            function()
                edit:resize(0, 1)
            end
        ),
        PillButton.build {
            text = _("Other view"),
            text_style = "control",
            enabled = #edit:views() > 1,
            on_tap = function()
                edit:toOtherView()
            end,
        },
        PillButton.build {
            text = _("Remove"),
            icon = icon("trash"),
            text_style = "control",
            on_tap = function()
                edit:removeSelected()
            end,
        },
    }
    local row = Flow.row(Tokens.px(Tokens.size.button_gap), items)
    if with_icons and row:getSize().w > width then
        row:free()
        return widgetTools(edit, widget, width, false)
    end
    return row
end

-- "Add widget", "View" and the hint, when no widget is chosen. `ground` is the color under the
-- bar: the hint paints it behind its text.
local function viewTools(edit, width, ground)
    local gap = Tokens.px(Tokens.size.edit_row_gap)
    local buttons = Flow.row(gap, {
        PillButton.build {
            text = _("Add widget"),
            icon = "plus",
            text_style = "control",
            on_tap = function()
                edit:openSheet("add")
            end,
        },
        PillButton.build {
            text = _("View"),
            icon = "view",
            text_style = "control",
            on_tap = function()
                edit:openSheet("view")
            end,
        },
    })
    local room = width - buttons:getSize().w - gap
    return Flow.row(gap, {
        buttons,
        Text.box {
            text = _("Tap a widget to choose it."),
            style = "caption",
            color = "muted",
            bgcolor = ground,
            width = room,
            max_height = Tokens.px(Tokens.size.button_h),
        },
    })
end

-- The first row: what is being edited, and the button that ends it.
local function titleRow(edit, widget, width)
    local done
    local title
    if edit.moving then
        title = T(_("Move “%1”"), Names.of(widget.type) or widget.type)
        done = PillButton.build {
            text = _("Cancel"),
            small = true,
            filled = true,
            on_tap = function()
                edit:cancelMove()
            end,
        }
    else
        if widget then
            title = T("%1 · %2×%3", Names.of(widget.type) or widget.type, widget.w, widget.h)
        else
            title = T(_("Editing “%1”"), edit:view().name)
        end
        done = PillButton.build {
            text = _("Done"),
            small = true,
            filled = true,
            on_tap = function()
                edit:done()
            end,
        }
    end
    if widget and not edit.moving and WidgetSettings.editor(widget.type) then
        done = Flow.row(Tokens.px(Tokens.size.edit_row_gap), {
            PillButton.build {
                text = _("Settings"),
                small = true,
                on_tap = function()
                    edit:openSettings()
                end,
            },
            done,
        })
    end
    local done_size = done:getSize()
    local text = Text.line {
        text = title,
        style = "edit_title",
        max_width = width - done_size.w - Tokens.px(Tokens.size.header_gap),
    }
    text.overlap_offset = { 0, math.floor((done_size.h - text:getSize().h) / 2) }
    done.overlap_offset = { width - done_size.w, 0 }
    return OverlapGroup:new {
        dimen = Geom:new { w = width, h = done_size.h },
        allow_mirroring = false,
        text,
        done,
    }
end

--- The bar, `width` wide. It sits higher than the view title (Tokens.size.edit_bar_top), so
--- that it stays clear of the outline and the size badge of a chosen widget in the first row.
---@param edit table the edit mode (hearth/ui/edit_mode.lua)
---@param width integer
---@param on_card boolean|nil true over the solid band a wallpaper gets in the edit mode
---@return table widget
function EditBar.build(edit, width, on_card)
    local ground = on_card and "card" or "bg"
    local widget = edit:selectedWidget()
    local tools
    if edit.moving and widget then
        tools = Text.box {
            text = _("Tap a cell with + to move it there, or “Swap” to trade places."),
            style = "hint",
            color = "muted",
            bgcolor = ground,
            width = width,
            max_height = Tokens.px(Tokens.size.button_h),
        }
    elseif widget then
        tools = widgetTools(edit, widget, width, true)
    else
        tools = viewTools(edit, width, ground)
    end
    local title = titleRow(edit, widget, width)
    local tools_h = Tokens.px(Tokens.size.button_h)
    local tools_top = title:getSize().h + Tokens.px(Tokens.size.edit_title_gap)
    title.overlap_offset = { 0, 0 }
    tools.overlap_offset = { 0, tools_top + math.floor((tools_h - tools:getSize().h) / 2) }
    return OverlapGroup:new {
        dimen = Geom:new { w = width, h = tools_top + tools_h },
        allow_mirroring = false,
        title,
        tools,
    }
end

return EditBar
