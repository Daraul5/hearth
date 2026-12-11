--[[--
State and actions of the edit mode, as in the demos: a widget is chosen with a tap, then moved
(tap a cell), resized (− and +), sent to another view or removed; the sheets add widgets and
change the view. The rules live in hearth/core/layout_edit.lua; this module applies them to
the stored views and says what happened, or why not, in a toast.

The home screen owns one EditMode while editing, draws it (hearth/ui/edit_bar.lua,
edit_overlay.lua, widget_picker.lua, view_menu.lua) and passes it the taps on the grid.
--]]

local InputDialog = require("ui/widget/inputdialog")
local UIManager = require("ui/uimanager")
local LayoutEdit = require("hearth/core/layout_edit")
local Names = require("hearth/widgets/names")
local Sheet = require("hearth/ui/components/sheet")
local ViewMenu = require("hearth/ui/view_menu")
local WallpaperFiles = require("hearth/data/wallpaper_files")
local WallpaperImage = require("hearth/ui/wallpaper_image")
local WallpaperSheet = require("hearth/ui/wallpaper_sheet")
local Wallpapers = require("hearth/core/wallpapers")
local WidgetEditors = require("hearth/ui/widget_editors")
local WidgetPicker = require("hearth/ui/widget_picker")
local _ = require("hearth/core/i18n").gettext
local T = require("ffi/util").template

local EditMode = {}
EditMode.__index = EditMode

--- Starts editing.
---@param screen table the home screen: store, plus cellAt(), changed(), say(), leaveEdit()
---@param selected string|nil id of a widget to choose right away
---@return table
function EditMode.new(screen, selected)
    return setmetatable({
        screen = screen,
        --- Id of the chosen widget, or nil.
        selected = selected,
        --- Waiting for the cell to move the chosen widget to.
        moving = false,
        --- Open sheet: "add", "view", "wallpaper" (milestone M8) or nil.
        sheet = nil,
        --- "Delete view" was tapped once and waits for a second tap.
        confirm_delete = false,
    }, EditMode)
end

-- Name of a widget type, for messages.
local function nameOf(widget_type)
    return Names.of(widget_type) or widget_type
end

---@return table[] views
function EditMode:views()
    return self.screen.store:views()
end

---@return integer index of the view on screen
function EditMode:index()
    return self.screen.store:currentIndex()
end

---@return table view on screen
function EditMode:view()
    return self:views()[self:index()]
end

---@return table|nil the chosen widget
function EditMode:selectedWidget()
    return self.selected and LayoutEdit.widget(self:view(), self.selected)
end

--- What the grid needs to draw the edit marks (hearth/ui/view_page.lua).
---@return table
function EditMode:gridState()
    return { selected = self.selected, moving = self.moving }
end

-- Repaints after a change, with an optional message. `saved` marks the views as changed.
function EditMode:changed(message, saved)
    if saved then
        self.screen.store:markChanged()
    end
    if message then
        self.screen:say(message)
    end
    self.screen:changed()
end

--- Another view came on screen (a swipe, a dot): nothing stays chosen there.
function EditMode:viewShown()
    self.selected, self.moving, self.confirm_delete = nil, false, false
end

--- A gesture on the home screen while editing, before its widgets get it. Taps on the grid
--- choose and place widgets instead of reaching them. An open sheet gets every gesture, and a
--- tap above it closes it: children get events in order (koreader/frontend/ui/widget/
--- container/widgetcontainer.lua:80), so the grid under the sheet would get them first.
---@param ges table KOReader gesture
---@param event table the Gesture event that carries it
---@param sheet table|nil the open sheet, as built by EditMode:buildSheet()
---@return boolean taken
function EditMode:gesture(ges, event, sheet)
    local press = ges.ges == "tap" or ges.ges == "hold"
    if sheet then
        if press and ges.pos.y < sheet.dimen.y then
            self:closeSheet()
        elseif ges.pos.y >= sheet.dimen.y then
            sheet:handleEvent(event)
        end
        return true
    end
    if press then
        local x, y = self.screen:cellAt(ges.pos)
        if x then
            self:tapCell(x, y)
            return true
        end
    end
    return false
end

--- A tap on cell (x, y) of the grid: choose or unchoose a widget, or move the chosen one.
---@param x integer column
---@param y integer row
function EditMode:tapCell(x, y)
    local view = self:view()
    if self.moving then
        local widget = self:selectedWidget()
        if not widget or not LayoutEdit.moveTarget(view, widget, x, y) then
            return -- the demos leave these cells inert
        end
        local details = select(2, LayoutEdit.moveTo(view, widget.id, x, y))
        self.moving = false
        local message = details.swapped
            and T(_("Swapped with “%1”"), nameOf(details.swapped.type))
        self:changed(message, true)
        return
    end
    local widget = LayoutEdit.widgetAt(view, x, y)
    if widget then
        self.selected = self.selected ~= widget.id and widget.id or nil
        self.confirm_delete = false
        self:changed()
    end
end

--- Waits for the cell to move the chosen widget to; says so when there is none.
function EditMode:startMove()
    local widget = self:selectedWidget()
    if not widget then
        return
    end
    if not LayoutEdit.canMove(self:view(), widget) then
        return self:changed(
            _("There is no room of its size in this view: shrink it or remove a widget")
        )
    end
    self.moving = true
    self:changed()
end

function EditMode:cancelMove()
    self.moving = false
    self:changed()
end

--- Whether the chosen widget can grow or shrink by (dw, dh).
function EditMode:canResize(dw, dh)
    return self.selected ~= nil and (LayoutEdit.checkResize(self:view(), self.selected, dw, dh))
end

function EditMode:resize(dw, dh)
    local widget = self:selectedWidget()
    if not widget then
        return
    end
    local ok, reason, limit = LayoutEdit.resize(self:view(), widget.id, dw, dh)
    if ok then
        return self:changed(nil, true)
    end
    local name = nameOf(widget.type)
    local messages = {
        min_size = limit and T(_("Smallest size of “%1”: %2×%3"), name, limit[1], limit[2]),
        max_size = limit and T(_("Largest size of “%1”: %2×%3"), name, limit[1], limit[2]),
        no_room = _("It does not fit: it would cover another widget or cross the edge"),
    }
    self:changed(messages[reason])
end

function EditMode:toOtherView()
    local widget = self:selectedWidget()
    if not widget then
        return
    end
    local views = self:views()
    local ok, reason, details = LayoutEdit.toNextView(views, self:index(), widget.id)
    if not ok then
        if reason == "one_view" then
            return self:changed(_("There is only one view: make another from “View”"))
        end
        return self:changed(T(_("No room in “%1”"), views[details.index].name))
    end
    self.moving = false
    self.screen.store:setCurrentIndex(details.index)
    self:changed(T(_("Moved to “%1”"), views[details.index].name), true)
end

function EditMode:removeSelected()
    local widget = self:selectedWidget()
    if not widget then
        return
    end
    LayoutEdit.remove(self:view(), widget.id)
    self.selected, self.moving = nil, false
    self:changed(T(_("“%1” removed"), nameOf(widget.type)), true)
end

--- Adds a widget of a type (from the "Add widget" sheet) and chooses it.
---@param widget_type string
function EditMode:add(widget_type)
    local views = self:views()
    local new_name = T(_("View %1"), #views + 1)
    local details = select(2, LayoutEdit.add(views, self:index(), widget_type, new_name))
    self.screen.store:setCurrentIndex(details.index)
    self.selected, self.moving, self.sheet = details.id, false, nil
    local name = nameOf(widget_type)
    local message = details.new_view
            and T(_("It did not fit here: “%1” goes in a new view, “%2”"), name, new_name)
        or T(_("“%1” added"), name)
    self:changed(message, true)
    -- A new action button or plugin opens nothing yet: its editor opens at once, as in the demo.
    if widget_type == "action" or widget_type == "plugin" then
        self:openEditor(LayoutEdit.widget(views[details.index], details.id))
    end
end

--- Opens a sheet: "add", "view" or "wallpaper". The wallpaper sheet reads the files again,
--- and opens on the page of the view's choice.
---@param which string
function EditMode:openSheet(which)
    if which == "wallpaper" then
        WallpaperFiles.makeUserFolder()
        self._wallpapers = self.screen:wallpaperCatalog(true)
        self._thumbnails = self._thumbnails or WallpaperImage.cache()
        local width = Sheet.innerWidth(self.screen.dimen.w)
        self.wallpaper_page =
            WallpaperSheet.pageOf(self:wallpaperChoices(), self:view().wallpaper, width)
    else
        self:free()
    end
    self.sheet, self.moving, self.confirm_delete = which, false, false
    self:changed()
end

function EditMode:closeSheet()
    self:free()
    self.sheet, self.confirm_delete = nil, false
    self:changed()
end

--- Frees the thumbnails of the wallpaper sheet.
function EditMode:free()
    if self._thumbnails then
        self._thumbnails.free()
        self._thumbnails = nil
    end
end

--- The choices of the wallpaper sheet (hearth/ui/wallpaper_sheet.lua).
---@return table[]
function EditMode:wallpaperChoices()
    return WallpaperSheet.choices(self._wallpapers or {}, self.screen.store:wallpaper())
end

--- A picture of the wallpaper sheet, decoded once while the sheet is open.
---@return table|nil blitbuffer
function EditMode:thumbnail(path, w, h)
    return self._thumbnails and self._thumbnails.get(path, w, h)
end

--- What the view shows, for the view sheet: "General: Twigs", "None", "Twigs".
---@return string
function EditMode:wallpaperName()
    local store = self.screen.store
    local own = self:view().wallpaper
    local catalog = self.screen:wallpaperCatalog()
    local function name(key)
        local entry = Wallpapers.find(catalog, key)
        return entry and entry.label or key
    end
    if own == nil then
        local global = store:wallpaper()
        return T(_("General: %1"), global and name(global) or _("none"))
    end
    return own == Wallpapers.NONE and _("None") or name(own)
end

--- Chooses the view's wallpaper: nil for the general one, Wallpapers.NONE, or a key.
---@param choice string|nil
function EditMode:pickWallpaper(choice)
    self.screen.store:setViewWallpaper(self:index(), choice)
    self:changed()
end

function EditMode:turnWallpapers(page)
    self.wallpaper_page = page
    self:changed()
end

--- What the view shows becomes the wallpaper of every view.
function EditMode:wallpaperEverywhere()
    local store = self.screen.store
    local key = store:viewWallpaper(self:index())
    store:useWallpaperEverywhere(key)
    local entry = Wallpapers.find(self._wallpapers or {}, key)
    self:changed(
        entry and T(_("Wallpaper “%1” on every view"), entry.label)
            or _("No wallpaper on any view")
    )
end

--- Opens the sheet of the chosen widget (hearth/ui/widget_editors.lua): its goal, its action,
--- its buttons or its phrases.
function EditMode:openSettings()
    local widget = self:selectedWidget()
    if widget then
        self:openEditor(widget)
    end
end

function EditMode:openEditor(widget)
    WidgetEditors.open(self.screen.ctx, widget, function(message)
        self:changed(message, true)
    end)
end

--- Asks for a new name for the view on screen, with KOReader's text input.
function EditMode:askName()
    local view = self:view()
    local dialog
    dialog = InputDialog:new {
        title = _("View name"),
        input = view.name,
        buttons = {
            {
                {
                    text = _("Cancel"),
                    id = "close",
                    callback = function()
                        UIManager:close(dialog)
                    end,
                },
                {
                    text = _("Save"),
                    is_enter_default = true,
                    callback = function()
                        local name = dialog:getInputText()
                        UIManager:close(dialog)
                        if LayoutEdit.rename(view, name) then
                            self:changed(nil, true)
                        else
                            self:changed(_("The name cannot be empty"))
                        end
                    end,
                },
            },
        },
    }
    -- koreader/frontend/ui/widget/inputdialog.lua:581,638; the same steps as
    -- apps/filemanager/filemanagercollection.lua:1400-1401.
    UIManager:show(dialog)
    dialog:onShowKeyboard()
end

function EditMode:newView()
    local views = self:views()
    local details = select(2, LayoutEdit.newView(views, self:index(), T(_("View %1"), #views + 1)))
    self.screen.store:setCurrentIndex(details.index)
    self.selected, self.moving, self.sheet, self.confirm_delete = nil, false, nil, false
    self:changed(_("New view: add widgets with “Add widget”"), true)
end

--- Moves the view on screen one place to the left (-1) or right (1).
function EditMode:moveView(dir)
    local ok, reason, details = LayoutEdit.moveView(self:views(), self:index(), dir)
    self.confirm_delete = false
    if not ok then
        return self:changed(
            reason == "first" and _("It is already the first view")
                or _("It is already the last view")
        )
    end
    self.screen.store:setCurrentIndex(details.index)
    self:changed(nil, true)
end

--- Whether the grid can gain or lose columns or rows.
function EditMode:canResizeGrid(dcols, drows)
    return (LayoutEdit.checkGrid(self:view(), dcols, drows))
end

function EditMode:resizeGrid(dcols, drows)
    local ok, reason = LayoutEdit.resizeGrid(self:view(), dcols, drows)
    self.confirm_delete = false
    if ok then
        return self:changed(nil, true)
    end
    local messages = {
        cols_range = _("Columns: from 2 to 6"),
        rows_range = _("Rows: from 3 to 8"),
        widgets_outside = _("Some widgets would be left outside: move or shrink them first"),
    }
    self:changed(messages[reason])
end

--- Deletes the view on screen on the second tap.
function EditMode:deleteView()
    local views = self:views()
    if #views < 2 then
        return self:changed(_("The only view cannot be deleted"))
    end
    if not self.confirm_delete then
        self.confirm_delete = true
        return self:changed()
    end
    local name = self:view().name
    local details = select(2, LayoutEdit.deleteView(views, self:index()))
    self.screen.store:setCurrentIndex(details.index)
    self.selected, self.moving, self.sheet, self.confirm_delete = nil, false, nil, false
    self:changed(T(_("View “%1” deleted"), name), true)
end

--- The open sheet, at the bottom of a `screen_w` × `screen_h` screen, or nil. Its position
--- is set now, before the first paint, so that taps can be checked against it.
---@return table|nil widget with its overlap_offset set
function EditMode:buildSheet(screen_w, screen_h)
    if not self.sheet then
        return nil
    end
    local inner_w = Sheet.innerWidth(screen_w)
    local content
    if self.sheet == "add" then
        content = WidgetPicker.build(self, inner_w)
    elseif self.sheet == "wallpaper" then
        content = WallpaperSheet.build(self, inner_w)
    else
        content = ViewMenu.build(self, inner_w)
    end
    local sheet = Sheet.build(screen_w, content)
    sheet.dimen.y = screen_h - sheet.dimen.h
    sheet.overlap_offset = { 0, sheet.dimen.y }
    return sheet
end

--- Leaves the edit mode.
function EditMode:done()
    self.screen:leaveEdit()
end

return EditMode
