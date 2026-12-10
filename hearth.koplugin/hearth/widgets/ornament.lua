--[[--
Ornament with a phrase: one of five drawings (the sleeping cat of the demos, a cup, a candle, a
plant or books) and, when there is room, a handwritten phrase: the reader's own (written in the
edit mode's "Settings", hearth/ui/ornament_editor.lua) or three default ones. Tapping it shows
the next phrase; the one on screen is kept in the widget's config (hearth/core/ornament_config.lua).
--]]

local CenterContainer = require("ui/widget/container/centercontainer")
local Geom = require("ui/geometry")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local Icon = require("hearth/ui/components/icon")
local OrnamentConfig = require("hearth/core/ornament_config")
local TapArea = require("hearth/ui/components/tap_area")
local Text = require("hearth/ui/components/text")
local Tokens = require("hearth/theme/tokens")
local _ = require("hearth/core/i18n").gettext

local Ornament = {}

local GAP = 16 -- design px between the cat and the phrase

--- The default phrases, in the language of the interface.
---@return string[]
function Ornament.defaultPhrases()
    return {
        _("One more chapter and off to bed."),
        _("Today calls for reading with tea."),
        _("Pages don't read themselves."),
    }
end

--- The phrases a config shows (hearth/core/ornament_config.lua).
---@param config table|nil
---@return string[]
function Ornament.phrases(config)
    return OrnamentConfig.phrases(config, Ornament.defaultPhrases())
end

--- Widget contract (docs/ARQUITECTURA.md): content for a card's inner `w` × `h` pixels.
function Ornament.build(ctx, w, h, config)
    local iw, ih = Tokens.toDesign(w), Tokens.toDesign(h)
    -- The demos' rules, in design pixels.
    local phrases = Ornament.phrases(config)
    local row = iw >= 400 and ih < 200
    local with_phrase = (ih >= 220 or row) and #phrases > 0
    local cat_w
    if row then
        cat_w = math.min(ih * 1.4, iw * 0.4)
    else
        cat_w = math.min(iw * 0.85, (ih - (with_phrase and 110 or 0)) * 1.55)
    end
    cat_w = math.max(16, math.floor(cat_w))
    local file = OrnamentConfig.file(OrnamentConfig.figure(config))
    local cat = Icon.build(file, cat_w, math.floor(cat_w * 100 / 160))
    local content = cat
    if with_phrase then
        local gap = Tokens.px(GAP)
        local text_w = row and w - cat:getSize().w - gap or w
        local text_h = row and h or h - cat:getSize().h - gap
        local phrase = Text.box {
            text = phrases[OrnamentConfig.index(config, #phrases)],
            style = "hand",
            size = iw >= 600 and 46 or 38,
            line_height = 0.15,
            alignment = "center",
            width = text_w,
            max_height = math.max(1, text_h),
        }
        if row then
            content = HorizontalGroup:new {
                align = "center",
                cat,
                HorizontalSpan:new { width = gap },
                phrase,
            }
        else
            content = VerticalGroup:new {
                align = "center",
                cat,
                VerticalSpan:new { width = gap },
                phrase,
            }
        end
    end
    content = CenterContainer:new { dimen = Geom:new { w = w, h = h }, content }
    return TapArea.wrap(content, function()
        if #phrases > 1 then
            OrnamentConfig.next(config, #phrases)
            ctx.actions.configChanged()
        else
            ctx.actions.say(
                #phrases == 1 and _("There is only one phrase")
                    or _("No phrases: add them in “Settings”")
            )
        end
    end)
end

return Ornament
