--[[--
The sheet that edits "Ornament with a phrase" (milestone M7, as in its demo): its figure, of
five, and its phrases, removed one by one or added with KOReader's keyboard
(hearth/core/ornament_config.lua). Each change is kept in the widget's config at once; the home
screen shows it when the sheet closes.
--]]

local CenterContainer = require("ui/widget/container/centercontainer")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local Flow = require("hearth/ui/components/flow")
local Icon = require("hearth/ui/components/icon")
local Ornament = require("hearth/widgets/ornament")
local OrnamentConfig = require("hearth/core/ornament_config")
local Prompts = require("hearth/ui/prompts")
local SheetDialog = require("hearth/ui/sheet_dialog")
local SheetParts = require("hearth/ui/sheet_parts")
local TapArea = require("hearth/ui/components/tap_area")
local Text = require("hearth/ui/components/text")
local Tokens = require("hearth/theme/tokens")
local _ = require("hearth/core/i18n").gettext
local T = require("ffi/util").template

local OrnamentEditor = {}

local function figureNames()
    return {
        cat = _("Cat"),
        cup = _("Cup"),
        candle = _("Candle"),
        plant = _("Plant"),
        books = _("Books"),
    }
end

-- A figure with its name under it; a thicker border when it is the chosen one.
local function figureCell(figure, cell_w, chosen, on_tap)
    local size = Tokens.size
    local border = Tokens.px(chosen and size.selected_line or size.border)
    local content = Flow.column(Tokens.px(8), {
        Icon.build(OrnamentConfig.file(figure), size.figure_w, size.figure_h),
        Text.line {
            text = figureNames()[figure],
            style = chosen and "control" or "caption",
            max_width = cell_w - 2 * border,
        },
    }, "center")
    local inner_h = Tokens.px(size.figure_pad_top + size.figure_pad_bottom) + content:getSize().h
    return TapArea.wrap(
        FrameContainer:new {
            background = Tokens.color.card,
            color = chosen and Tokens.color.ink or Tokens.color.off_line,
            bordersize = border,
            radius = Tokens.px(size.icon_cell_radius),
            padding = 0,
            CenterContainer:new {
                dimen = Geom:new { w = cell_w - 2 * border, h = inner_h },
                content,
            },
        },
        on_tap
    )
end

local function figureRow(width, chosen, pick)
    local gap = Tokens.px(Tokens.size.figure_gap)
    local count = #OrnamentConfig.FIGURES
    local cell_w = math.floor((width - (count - 1) * gap) / count)
    local cells = {}
    for i, figure in ipairs(OrnamentConfig.FIGURES) do
        cells[i] = figureCell(figure, cell_w, figure == chosen, function()
            pick(figure)
        end)
    end
    return Flow.row(gap, cells)
end

--- Shows the sheet of an "Ornament with a phrase" widget.
---@param config table the widget's config, changed in place
---@param on_change function called once the sheet closes, if something changed
function OrnamentEditor.open(config, on_change)
    local phrases = Ornament.phrases(config)
    local changed = false
    local dialog
    local function keepPhrases(message)
        OrnamentConfig.savePhrases(config, phrases)
        changed = true
        dialog:say(message)
        dialog:changed()
    end
    local function add()
        if #phrases >= OrnamentConfig.MAX_PHRASES then
            dialog:say(T(_("Up to %1 phrases fit"), OrnamentConfig.MAX_PHRASES))
            return dialog:changed()
        end
        Prompts.line(_("New phrase"), "", _("A short phrase"), function(phrase)
            if phrase ~= "" then
                phrases[#phrases + 1] = phrase
                keepPhrases(_("Phrase added"))
            end
        end)
    end
    local hint = _(
        "Tapping the ornament shows the next phrase. Phrases are written with KOReader's keyboard."
    )
    dialog = SheetDialog.open(function(self, width)
        local size = Tokens.size
        local text_w = SheetParts.rowWidth(width) - Tokens.px(size.row_button + size.row_gap)
        local rows = {}
        for i, phrase in ipairs(phrases) do
            rows[i] = {
                left = {
                    Text.box {
                        text = phrase,
                        style = "hand",
                        size = 38,
                        line_height = 0.15,
                        width = text_w,
                    },
                },
                right = {
                    SheetParts.rowButton("trash", true, function()
                        table.remove(phrases, i)
                        keepPhrases(_("Phrase removed"))
                    end),
                },
            }
        end
        return Flow.column(Tokens.px(size.sheet_gap), {
            SheetParts.titleRow(_("Ornament with a phrase"), width, function()
                self:onClose()
            end),
            SheetParts.labeled(
                _("Figure"),
                figureRow(width, OrnamentConfig.figure(config), function(figure)
                    if figure ~= OrnamentConfig.figure(config) then
                        config.figure = figure
                        changed = true
                        self:changed()
                    end
                end)
            ),
            SheetParts.labeled(
                _("Phrases"),
                Flow.column(Tokens.px(size.label_gap), {
                    SheetParts.rows(width, rows, _("No phrases: only the figure shows.")),
                    SheetParts.note(hint, width),
                })
            ),
            SheetParts.equalRow(width, {
                {
                    text = _("Add phrase"),
                    icon = "plus",
                    enabled = #phrases < OrnamentConfig.MAX_PHRASES,
                    on_tap = add,
                },
                {
                    text = _("Done"),
                    filled = true,
                    on_tap = function()
                        self:onClose()
                    end,
                },
            }),
        })
    end, function()
        if changed then
            on_change()
        end
    end)
end

return OrnamentEditor
