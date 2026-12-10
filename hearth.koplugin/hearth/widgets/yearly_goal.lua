--[[--
Yearly goal: the books marked as finished this year against the goal (the widget's setting).
Tall, one spine per book of the goal, filled as they are read; short, a line and a bar. Tapping
it asks for the goal with KOReader's number picker (hearth/ui/prompts.lua).
--]]

local CenterContainer = require("ui/widget/container/centercontainer")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local OverlapGroup = require("ui/widget/overlapgroup")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local Widget = require("ui/widget/widget")
local ProgressBar = require("hearth/ui/components/progress_bar")
local TapArea = require("hearth/ui/components/tap_area")
local Text = require("hearth/ui/components/text")
local Tokens = require("hearth/theme/tokens")
local WidgetSettings = require("hearth/core/widget_settings")
local _ = require("hearth/core/i18n").gettext
local N_ = require("hearth/core/i18n").ngettext
local T = require("ffi/util").template

local YearlyGoal = {}

local PER_ROW = 10 -- spines on each row, as in the demos
local SPINE_GAP = 6 -- design px
local SPINE_LINE = 3
local SPINE_RADIUS = 4
local MIN_SPINE_W = 6 -- design px: narrower than this, the short layout is used

-- Spine size in design px for `rows` rows within `iw` × `avail_h`, or nil when too small.
local function spineSize(iw, avail_h, rows)
    local sw = math.floor((iw - (PER_ROW - 1) * SPINE_GAP) / PER_ROW)
    local sh = math.floor(sw * 1.7)
    if rows * sh + (rows - 1) * SPINE_GAP > avail_h then
        sh = math.floor((avail_h - (rows - 1) * SPINE_GAP) / rows)
        sw = math.min(sw, math.floor(sh / 1.4))
    end
    if sw < MIN_SPINE_W or sh < SPINE_LINE * 3 then
        return nil
    end
    return sw, sh
end

local function spine(filled, w, h)
    local border = Tokens.px(SPINE_LINE)
    return FrameContainer:new {
        background = filled and Tokens.color.ink or Tokens.color.card,
        color = Tokens.color.ink,
        bordersize = border,
        radius = Tokens.px(SPINE_RADIUS),
        padding = 0,
        Widget:new { dimen = Geom:new { w = w - 2 * border, h = h - 2 * border } },
    }
end

local function spines(done, goal, sw, sh)
    local w, h, gap = Tokens.px(sw), Tokens.px(sh), Tokens.px(SPINE_GAP)
    local rows = math.ceil(goal / PER_ROW)
    local group = OverlapGroup:new {
        dimen = Geom:new {
            w = PER_ROW * w + (PER_ROW - 1) * gap,
            h = rows * h + (rows - 1) * gap,
        },
        allow_mirroring = false,
    }
    for i = 1, goal do
        local box = spine(i <= done, w, h)
        box.overlap_offset = {
            ((i - 1) % PER_ROW) * (w + gap),
            math.floor((i - 1) / PER_ROW) * (h + gap),
        }
        group[#group + 1] = box
    end
    return group
end

-- The label, the count and the spines, or nil when the spines would be too small.
local function tallLayout(done, goal, w, h)
    local count = Text.onBaseline(Tokens.px(12), {
        Text.line { text = tostring(done), style = "numeral", size = 60, tight = true },
        Text.line {
            text = T(N_("of %1 book", "of %1 books", goal), goal),
            style = "body",
            size = 28,
            color = "muted",
        },
    })
    local gap = Tokens.px(12)
    local label = Text.line {
        text = T(_("Goal %1"), os.date("*t").year),
        style = "label",
        color = "muted",
    }
    local room = h - label:getSize().h - count:getSize().h - 2 * gap
    local sw, sh = spineSize(Tokens.toDesign(w), Tokens.toDesign(room), math.ceil(goal / PER_ROW))
    if not sw then
        count:free()
        label:free()
        return nil
    end
    local shelf = spines(done, goal, sw, sh)
    local spacer = math.max(0, room - shelf:getSize().h)
    return VerticalGroup:new {
        align = "left",
        label,
        VerticalSpan:new { width = gap },
        count,
        VerticalSpan:new { width = gap + spacer },
        CenterContainer:new { dimen = Geom:new { w = w, h = shelf:getSize().h }, shelf },
    }
end

local function shortLayout(done, goal, w)
    local gap = Tokens.px(8)
    return VerticalGroup:new {
        align = "left",
        Text.line {
            text = T(_("Goal %1"), os.date("*t").year),
            style = "label",
            color = "muted",
        },
        VerticalSpan:new { width = gap },
        Text.line {
            text = T(N_("%1 of %2 book", "%1 of %2 books", goal), done, goal),
            style = "strong",
            max_width = w,
        },
        VerticalSpan:new { width = gap },
        ProgressBar.build(w, done / goal),
    }
end

--- Widget contract (docs/ARQUITECTURA.md): content for a card's inner `w` × `h` pixels.
function YearlyGoal.build(ctx, w, h, config)
    local done = ctx:finishedThisYear()
    local goal = WidgetSettings.value("yearly_goal", config)
    -- The demos' rule, in design pixels: spines from 200 px tall.
    local content = Tokens.toDesign(h) >= 200 and tallLayout(done, goal, w, h)
        or shortLayout(done, goal, w)
    return TapArea.wrap(content, function()
        ctx.actions.askSetting("yearly_goal", config)
    end)
end

return YearlyGoal
