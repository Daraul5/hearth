--[[--
The goal sheet of milestone M7, in place of KOReader's number picker: the goal in big
handwritten figures between round − and + buttons, quick goals, how far the reader is, and
"Cancel" and "Save". For the daily reading goal and the yearly goal
(hearth/core/widget_settings.lua).
--]]

local CenterContainer = require("ui/widget/container/centercontainer")
local Geom = require("ui/geometry")
local Flow = require("hearth/ui/components/flow")
local PillButton = require("hearth/ui/components/pill_button")
local SheetDialog = require("hearth/ui/sheet_dialog")
local SheetParts = require("hearth/ui/sheet_parts")
local Text = require("hearth/ui/components/text")
local Tokens = require("hearth/theme/tokens")
local WidgetSettings = require("hearth/core/widget_settings")
local _ = require("hearth/core/i18n").gettext
local N_ = require("hearth/core/i18n").ngettext
local T = require("ffi/util").template

local GoalSheet = {}

local function isYearly(widget_type)
    return widget_type == "yearly_goal"
end

-- Title, help line and unit under the number.
local function wording(widget_type, value)
    if isYearly(widget_type) then
        return {
            title = _("Yearly goal"),
            hint = _(
                "How many books you want to finish this year. The ones you mark as finished count."
            ),
            unit = T(N_("book in %1", "books in %1", value), os.date("*t").year),
        }
    end
    return {
        title = _("Daily goal"),
        hint = _(
            "How long you want to read each day. The time the Statistics plugin keeps counts."
        ),
        unit = N_("minute a day", "minutes a day", value),
    }
end

--- How far the reader is towards a goal: books finished this year, or minutes read today.
---@param widget_type string
---@param goal integer
---@param progress integer|nil
---@return string|nil
function GoalSheet.progressText(widget_type, goal, progress)
    if not progress then
        return nil
    end
    if isYearly(widget_type) then
        if progress >= goal then
            return T(
                N_(
                    "%1 book finished this year: goal reached!",
                    "%1 books finished this year: goal reached!",
                    progress
                ),
                progress
            )
        end
        return T(
            N_("%1 of %2 book finished so far.", "%1 of %2 books finished so far.", goal),
            progress,
            goal
        )
    end
    if progress >= goal then
        return T(_("%1 min read today: goal reached!"), progress)
    end
    return T(_("%1 of %2 min read today."), progress, goal)
end

--- What the home screen says once a goal is saved.
---@param widget_type string
---@param goal integer
---@return string
function GoalSheet.savedText(widget_type, goal)
    if isYearly(widget_type) then
        return T(N_("Yearly goal: %1 book", "Yearly goal: %1 books", goal), goal)
    end
    return T(_("Daily goal: %1 min a day"), goal)
end

-- The − button, the number with its unit, and the + button, centered on the sheet.
local function stepper(width, value, words, spec, step)
    local size = Tokens.size
    local function button(text, enabled, dir)
        return PillButton.build {
            text = text,
            text_style = "goal_step",
            width = Tokens.px(size.goal_step),
            height = size.goal_step,
            enabled = enabled,
            on_tap = function()
                step(dir)
            end,
        }
    end
    local number = Flow.column(Tokens.px(size.goal_unit_gap), {
        Text.line { text = tostring(value), style = "numeral", size = 160, tight = true },
        Text.line { text = words.unit, style = "option", size = 30 },
    }, "center")
    local number_w = math.max(Tokens.px(size.goal_value_w), number:getSize().w)
    local row = Flow.row(Tokens.px(size.goal_gap), {
        button("−", value > spec.min, -1),
        CenterContainer:new {
            dimen = Geom:new { w = number_w, h = number:getSize().h },
            number,
        },
        button("+", value < spec.max, 1),
    })
    return CenterContainer:new {
        dimen = Geom:new {
            w = width,
            h = row:getSize().h + 2 * Tokens.px(size.goal_row_pad),
        },
        row,
    }
end

local function presets(width, widget_type, value, spec, pick)
    local specs = {}
    for i, preset in ipairs(spec.presets) do
        specs[i] = {
            text = isYearly(widget_type) and tostring(preset) or T(_("%1 min"), preset),
            filled = preset == value,
            height = Tokens.size.preset_h,
            on_tap = function()
                pick(preset)
            end,
        }
    end
    return SheetParts.labeled(_("Quick goals"), SheetParts.equalRow(width, specs))
end

--- Shows the goal sheet of a widget.
---@param widget_type string "reading_today" or "yearly_goal"
---@param config table the widget's config, changed in place when saved
---@param progress integer|nil books finished this year, or minutes read today; nil if unknown
---@param on_change function called with a message after a new goal is saved
function GoalSheet.open(widget_type, config, progress, on_change)
    local spec = WidgetSettings.get(widget_type)
    if not spec then
        return
    end
    local draft = WidgetSettings.value(widget_type, config)
    local dialog
    local function set(value)
        value = math.max(spec.min, math.min(spec.max, value))
        if value ~= draft then
            draft = value
            dialog:changed()
        end
    end
    dialog = SheetDialog.open(function(self, width)
        local words = wording(widget_type, draft)
        local items = {
            SheetParts.titleRow(words.title, width, function()
                self:onClose()
            end),
            SheetParts.note(words.hint, width),
            stepper(width, draft, words, spec, function(dir)
                set(draft + dir * spec.step)
            end),
            presets(width, widget_type, draft, spec, set),
        }
        local note = GoalSheet.progressText(widget_type, draft, progress)
        if note then
            items[#items + 1] = Text.box { text = note, style = "body", size = 26, width = width }
        end
        items[#items + 1] = SheetParts.cancelSave(width, function()
            self:onClose()
        end, function()
            self:onClose()
            if WidgetSettings.set(widget_type, config, draft) then
                on_change(GoalSheet.savedText(widget_type, draft))
            end
        end)
        return Flow.column(Tokens.px(Tokens.size.sheet_gap), items)
    end)
end

return GoalSheet
