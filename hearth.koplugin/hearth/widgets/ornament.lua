--[[--
Kitten with a phrase: the sleeping cat of the demos and, when there is room, a handwritten
phrase. Tapping it shows the next phrase; the one on screen is kept in the widget's config.
--]]

local CenterContainer = require("ui/widget/container/centercontainer")
local Geom = require("ui/geometry")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local Icon = require("hearth/ui/components/icon")
local TapArea = require("hearth/ui/components/tap_area")
local Text = require("hearth/ui/components/text")
local Tokens = require("hearth/theme/tokens")
local _ = require("hearth/core/i18n").gettext

local Ornament = {}

local GAP = 16 -- design px between the cat and the phrase

local function phrases()
    return {
        _("One more chapter and off to bed."),
        _("Today calls for reading with tea."),
        _("Pages don't read themselves."),
    }
end

--- The phrase shown with a config: the first one, or the one chosen by tapping.
---@param config table
---@return integer index
function Ornament.phraseIndex(config)
    local index = config.phrase
    local count = #phrases()
    if type(index) ~= "number" or index < 1 or index > count or index ~= math.floor(index) then
        return 1
    end
    return index
end

--- Widget contract (docs/ARQUITECTURA.md): content for a card's inner `w` × `h` pixels.
function Ornament.build(ctx, w, h, config)
    local iw, ih = Tokens.toDesign(w), Tokens.toDesign(h)
    -- The demos' rules, in design pixels.
    local row = iw >= 400 and ih < 200
    local with_phrase = ih >= 220 or row
    local cat_w
    if row then
        cat_w = math.min(ih * 1.4, iw * 0.4)
    else
        cat_w = math.min(iw * 0.85, (ih - (with_phrase and 110 or 0)) * 1.55)
    end
    cat_w = math.max(16, math.floor(cat_w))
    local cat = Icon.build("cat", cat_w, math.floor(cat_w * 100 / 160))
    local content = cat
    if with_phrase then
        local gap = Tokens.px(GAP)
        local text_w = row and w - cat:getSize().w - gap or w
        local text_h = row and h or h - cat:getSize().h - gap
        local phrase = Text.box {
            text = phrases()[Ornament.phraseIndex(config)],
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
        config.phrase = Ornament.phraseIndex(config) % #phrases() + 1
        ctx.actions.configChanged()
    end)
end

return Ornament
