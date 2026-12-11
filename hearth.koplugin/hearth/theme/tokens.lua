--[[--
Design tokens of style B (Rincón): the only source of colors, sizes and radii (rule C1).

Sizes are written in pixels of the approved demos, drawn for a Kindle Basic 2024 in portrait
(1072 px wide). `Tokens.px()` turns them into real pixels for the current screen.
--]]

local Blitbuffer = require("ffi/blitbuffer")
local Device = require("device")

local Screen = Device.screen

-- Width of the screen the demos were drawn for.
local DESIGN_WIDTH = 1072
-- Screen:scaleBySize() treats 600 px as its reference width (base/ffi/framebuffer.lua:414).
local SCALE_REFERENCE = 600

local Tokens = {}

-- Colors by role, never by name (rule C6): KOReader's night mode inverts all of them.
-- Only the 16 e-ink grays (base/ffi/blitbuffer.lua:2709).
Tokens.color = {
    bg = Blitbuffer.COLOR_GRAY_E,
    card = Blitbuffer.COLOR_WHITE,
    ink = Blitbuffer.COLOR_GRAY_1,
    muted = Blitbuffer.COLOR_GRAY_5,
    line = Blitbuffer.COLOR_GRAY_2,
    cell = Blitbuffer.COLOR_GRAY,
    bar_past = Blitbuffer.COLOR_GRAY_9,
    cover = Blitbuffer.COLOR_GRAY_2, -- typographic cover, when a book has no cached cover
    cover_ink = Blitbuffer.COLOR_WHITE, -- text and inner frame on a typographic cover
    off_ink = Blitbuffer.COLOR_GRAY_9, -- text of a button that cannot be used now
    off_line = Blitbuffer.COLOR_LIGHT_GRAY, -- border of a button that cannot be used now
    divider = Blitbuffer.COLOR_LIGHT_GRAY, -- line between the rows of the library list
    -- Never on screen: the ground an icon's shape is cut from (hearth/ui/components/icon.lua),
    -- white as KOReader composes its icons.
    icon_ground = Blitbuffer.COLOR_WHITE,
}

-- Sizes in design pixels (demos at 1072 px wide). Use them through Tokens.px().
Tokens.size = {
    margin = 48, -- screen side margin
    top = 176, -- top band with the view title
    bottom = 112, -- bottom band with the page dots
    gap = 24, -- space between grid cells
    border = 3, -- card and button border
    radius = 28, -- card corners
    pad = 26, -- card inner padding
    button_h = 76, -- minimum touch target (about 6.5 mm at 300 ppi)
    button_pad = 32, -- horizontal padding inside a pill button
    space = 24, -- default vertical space between blocks
    header_top = 16, -- top of the header row (view title, "1 / 3", round button)
    header_h = 152, -- header row height; its items sit on its bottom edge
    header_gap = 16, -- space between the items of the header's right group
    icon = 30, -- icon inside a round button
    dot = 22, -- page dot diameter
    dot_slot = 56, -- touch slot around each page dot
    dot_gap = 4, -- space between dot slots
    cover_radius = 12, -- book cover corners
    cover_frame = 2, -- inner frame line of a typographic cover
    cover_inset = 14, -- distance from a typographic cover's edge to its inner frame
    cover_plain_w = 120, -- a typographic cover narrower than this shows only its fleuron
    cover_plain_fleuron = 22, -- that fleuron
    bar_h = 20, -- progress bar height
    small_gap = 12, -- space between lines inside a widget
    button_small_h = 52, -- "Done" and "Cancel" in the edit bar
    square_button = 60, -- the − and + buttons
    button_icon = 26, -- icon inside a pill button
    button_gap = 8, -- between the icon and the text of a button, and between buttons
    edit_line = 3, -- dashed lines of the edit mode: empty cells and widget outlines
    edit_offset = 8, -- distance from a widget to its outline in the edit mode
    selected_line = 6, -- solid outline of the selected widget
    cell_radius = 16, -- corners of the dashed cells
    move_line = 4, -- dashed border of a cell a widget can move to
    dash = 10, -- length of a dash
    dash_gap = 8, -- space between dashes
    badge_lift = 26, -- the size badge sits this much above the selected widget
    badge_inset = 18, -- and this much in from its right edge
    sheet_line = 4, -- top border of a bottom sheet
    sheet_radius = 40, -- top corners of a bottom sheet
    sheet_pad_top = 36, -- space above a sheet's title
    sheet_gap = 24, -- between the blocks of a sheet
    button_small_pad = 22, -- horizontal padding of a small button
    control_pad = 14, -- horizontal padding of the edit mode buttons
    edit_row_gap = 12, -- between the buttons of the edit bar
    -- Top of the edit bar: higher than the view title, so that its buttons stay clear of the
    -- outline (offset 8 + line 6) and the size badge (26 up) of a chosen widget in the first
    -- row. Moved up after trying it on the Kindle (2026-12-09).
    edit_bar_top = 8,
    edit_title_gap = 8, -- between the two rows of the edit bar
    control_gap = 4, -- between a − or + button and its value
    value_w = 92, -- room for a value such as "Width 3" between − and +
    grid_value_w = 160, -- room for "4 columns" in the view sheet
    grid_controls_gap = 32, -- between the columns and the rows controls
    label_gap = 10, -- between a label of a sheet and what it names
    catalog_button_h = 80, -- buttons of the "Add widget" sheet
    catalog_pad = 20, -- their horizontal padding
    field_h = 80, -- name field of the view sheet
    field_pad = 20, -- its horizontal padding
    toast_max_w = 880, -- widest toast
    toast_pad_v = 18, -- toast padding above and below
    toast_pad_h = 32, -- and on the sides
    toast_bottom = 124, -- from the bottom of the screen to the toast
    badge_pad_v = 6, -- size badge padding above and below
    badge_pad_h = 14, -- and on the sides
    move_icon = 44, -- "+" of a cell a widget can move to
    swap_icon = 48, -- arrows of a cell where it would trade places
    swap_gap = 6, -- between those arrows and "Swap"
    -- Library (milestone M5), as in its demo.
    library_bar_top = 192, -- top of the filter row (or the search field)
    chip_h = 60, -- filter chips, the sort button, the search field and its close button
    chip_pad = 16, -- their horizontal padding
    library_top = 276, -- top of the covers or the list
    strip_h = 36, -- status line under a cover: progress, "To read" or "Finished"
    strip_gap = 12, -- between a cover and its status line
    status_icon = 24, -- pause and check marks of a status line
    fav_badge = 50, -- star badge on a favorite's cover
    fav_lift = 14, -- the badge sits this much out of the cover's top right corner
    fav_icon = 26, -- star inside the badge
    list_cover_w = 96, -- cover of a list row
    list_cover_h = 144,
    list_gap = 28, -- between a row's cover and its text
    list_line = 2, -- line between two rows
    list_text_gap = 8, -- between the lines of a row
    list_bar_w = 220, -- progress bar of a row
    empty_w = 760, -- card shown when no book is left to show
    empty_pad_v = 48,
    empty_pad_h = 56,
    empty_art_w = 208, -- the sleeping cat on it
    empty_art_h = 130,
    empty_gap = 22,
    sheet_cover_w = 150, -- cover on the book sheet
    sheet_cover_h = 225,
    sheet_cover_gap = 28,
    option_h = 100, -- a choice of the sort sheet
    option_pad = 26,
    option_gap = 22, -- between its radio and its text
    radio = 36, -- the radio circle
    radio_dot = 14, -- the dot inside the chosen one
    -- Milestone M7, as in its demo. The goal sheet:
    goal_step = 120, -- its round − and + buttons
    goal_gap = 48, -- between them and the number
    goal_value_w = 320, -- least room for the number and its unit
    goal_unit_gap = 6, -- between the number and its unit
    goal_row_pad = 8, -- above and below that row
    preset_h = 68, -- a quick goal
    -- The editors of the action button, the shortcuts and the ornament:
    action_box_pad = 16, -- the box with the chosen action (24 on its left)
    action_box_pad_left = 24,
    action_icon = 40, -- the bolt in that box
    icon_cell_h = 100, -- a cell of the icon grid
    icon_cell_gap = 14, -- between the cells
    icon_cell_radius = 24,
    icon_glyph = 52, -- the icon in a cell, and in a row of a list
    row_min_h = 100, -- a row of the shortcuts or of the phrases
    row_pad_v = 10,
    row_pad_left = 24,
    row_pad_right = 16,
    row_gap = 14, -- between the parts of a row
    row_button = 64, -- the square buttons of a row (up, down, edit, remove)
    row_button_icon = 28,
    list_radius = 28, -- the card around the rows
    figure_w = 144, -- a figure of the ornament sheet
    figure_h = 90,
    figure_pad_top = 14,
    figure_pad_bottom = 12,
    figure_gap = 12, -- between the figures, and between a figure and its name
    -- The book sheet (a screen of its own):
    book_top = 184, -- top of its first card
    book_card_gap = 24, -- between its cards
    book_main_h = 400, -- the card with the cover
    book_main_pad = 28,
    book_cover_w = 220,
    book_cover_h = 330,
    book_cover_gap = 32,
    book_stats_h = 144, -- "Your reading"
    book_stats_pad = 20,
    book_synopsis_h = 324,
    book_synopsis_pad_top = 24,
    book_synopsis_pad_h = 32,
    book_synopsis_pad_bottom = 28,
    book_review_h = 200,
    book_review_pad_top = 20,
    book_review_pad_bottom = 22,
    book_block_gap = 12, -- between the heading of a card and its text
    book_status_h = 60, -- the status buttons
    book_footer_top = 1348,
    star_button = 60, -- a star of the review
    star_icon = 44,
    star_gap = 4,
    -- Milestone M8, as in its demos. The top menu:
    menu_pad_top = 28, -- space above its first row (48 on the sides: `margin`)
    menu_pad_bottom = 36, -- and below its last one
    menu_gap = 22, -- between its rows
    menu_radius = 40, -- its bottom corners
    menu_swipe_from = 240, -- a swipe down that starts above this opens it
    menu_header_gap = 16, -- between the time and the date, and between the header's buttons
    battery_icon = 30,
    battery_gap = 8, -- between the battery icon and its figure
    light_label_w = 120, -- room for "Brightness"
    light_segment_w = 30, -- a segment of the brightness row
    light_segment_h = 36,
    light_segment_radius = 8,
    light_segment_gap = 6,
    light_value_w = 56, -- room for the brightness figure
    menu_row_gap = 16, -- between the parts of the brightness row
    toggle_gap = 12, -- between the dark mode, Wi-Fi and rotate buttons
    handle_w = 200, -- the tab that opens the menu, at the top of the home screen
    handle_h = 52,
    handle_radius = 26,
    handle_bar_w = 96, -- the bar inside it
    handle_bar_h = 8,
    -- The book card of the menu in the reader (its cover: sheet_cover_w × sheet_cover_h):
    menu_card_pad = 24,
    menu_cover_gap = 28, -- between the cover and the text
    menu_line_gap = 8, -- between the lines of text
    chapter_max_h = 72, -- two lines of the chapter's title at most
    menu_bar_gap = 14, -- between the progress bar, its figure and "Exit book"
    exit_h = 64, -- the "Exit book" button
    exit_pad = 20,
    -- Wallpapers: the pills that keep the header and the dots readable over a picture
    chip_title_pad_top = 8,
    chip_title_pad_bottom = 12,
    chip_title_pad_h = 28,
    chip_group_pad = 8, -- around the right group of the header (24 on its left)
    chip_group_pad_left = 24,
    chip_dots_pad = 12, -- on the sides of the page dots
    -- and the wallpaper sheet
    wall_thumb_w = 108,
    wall_thumb_h = 146,
    wall_thumb_gap = 12,
    wall_thumb_radius = 16,
    wall_label_gap = 8, -- between a thumbnail and its name
}

-- Book spines of the shelf widget, repeated in this order: width (design px), height (share of
-- the shelf) and fill, as in the demos.
Tokens.spines = {
    { w = 44, h = 0.92, color = Blitbuffer.COLOR_GRAY_2 },
    { w = 36, h = 0.78, color = Blitbuffer.COLOR_GRAY_6 },
    { w = 54, h = 1, color = Blitbuffer.COLOR_GRAY_D },
    { w = 40, h = 0.86, color = Blitbuffer.COLOR_GRAY_4 },
    { w = 30, h = 0.7, color = Blitbuffer.COLOR_GRAY_9 },
    { w = 48, h = 0.95, color = Blitbuffer.COLOR_GRAY_1 },
    { w = 38, h = 0.82, color = Blitbuffer.COLOR_GRAY_B },
    { w = 44, h = 0.9, color = Blitbuffer.COLOR_GRAY_5 },
    { w = 34, h = 0.75, color = Blitbuffer.COLOR_GRAY_7 },
}

--- Converts design pixels into screen pixels.
---@param design_px number
---@return integer
function Tokens.px(design_px)
    return Screen:scaleBySize(design_px * SCALE_REFERENCE / DESIGN_WIDTH)
end

--- Converts screen pixels back into design pixels, to compare a widget's room with the
--- breakpoints of the demos.
---@param screen_px number
---@return number
function Tokens.toDesign(screen_px)
    -- Through Tokens.px() itself, so a user's DPI override is taken into account too.
    return screen_px * DESIGN_WIDTH / Tokens.px(DESIGN_WIDTH)
end

--- Converts a design font size into the size Font:getFace() expects, which scales it again
--- itself (koreader/frontend/ui/font.lua:276).
---@param design_px number
---@return number
function Tokens.fontSize(design_px)
    return design_px * SCALE_REFERENCE / DESIGN_WIDTH
end

return Tokens
