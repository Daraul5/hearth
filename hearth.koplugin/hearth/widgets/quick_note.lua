--[[--
Quick note: a few handwritten lines kept in the widget's config. Tapping it opens KOReader's
text input to write or change them (hearth/ui/prompts.lua).
--]]

local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local TapArea = require("hearth/ui/components/tap_area")
local Text = require("hearth/ui/components/text")
local Tokens = require("hearth/theme/tokens")
local _ = require("hearth/core/i18n").gettext

local QuickNote = {}

local GAP = 10 -- design px between the blocks

--- Widget contract (docs/ARQUITECTURA.md): content for a card's inner `w` × `h` pixels.
function QuickNote.build(ctx, w, h, config)
    local text = type(config.text) == "string" and config.text ~= "" and config.text or nil
    local iw, ih = Tokens.toDesign(w), Tokens.toDesign(h)
    local gap = Tokens.px(GAP)
    local label = Text.line { text = _("Note"), style = "label", color = "muted" }
    local caption
    if ih >= 250 then
        caption = Text.line {
            text = text and _("Tap to edit") or _("Tap to write"),
            style = "caption",
            color = "muted",
            max_width = w,
        }
    end
    local room = h - label:getSize().h - gap - (caption and caption:getSize().h + gap or 0)
    local note = Text.box {
        text = text or _("A few words for later…"),
        style = "hand",
        size = iw >= 600 and 48 or 40,
        line_height = 0.2,
        color = text and "ink" or "muted",
        width = w,
        max_height = math.max(1, room),
    }
    local group =
        VerticalGroup:new { align = "left", label, VerticalSpan:new { width = gap }, note }
    if caption then
        -- The caption sits at the bottom of the card. Groups are measured only once complete
        -- (koreader/frontend/ui/widget/verticalgroup.lua:15).
        local used = label:getSize().h + gap + note:getSize().h + caption:getSize().h
        group[#group + 1] = VerticalSpan:new { width = math.max(gap, h - used) }
        group[#group + 1] = caption
    end
    return TapArea.wrap(group, function()
        ctx.actions.askText(_("Note"), text, function(new_text)
            config.text = new_text ~= "" and new_text or nil
            ctx.actions.configChanged()
        end)
    end)
end

return QuickNote
