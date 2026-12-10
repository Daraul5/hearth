--[[--
What widgets may ask the home screen for, through `ctx.actions` (hearth/data/context.lua): open
a book or a highlight, run KOReader actions, open one of the reader's plugins, show the library
or a message, and change a widget's config with Hearth's sheets (hearth/ui/widget_editors.lua)
or KOReader's text input (hearth/ui/prompts.lua).
--]]

local filemanagerutil = require("apps/filemanager/filemanagerutil")
local Compat = require("hearth/core/compat")
local Highlights = require("hearth/data/highlights")
local PluginMenu = require("hearth/ui/plugin_menu")
local Prompts = require("hearth/ui/prompts")
local WidgetEditors = require("hearth/ui/widget_editors")
local _ = require("hearth/core/i18n").gettext

local WidgetActions = {}

--- The actions of a home screen.
---@param screen table the home screen (hearth/ui/home_screen.lua)
---@return table actions
function WidgetActions.new(screen)
    local actions = {}

    --- Opens a book where it was left; in the reader, the open book just shows again
    --- (koreader/frontend/apps/filemanager/filemanagerutil.lua:442).
    function actions.openBook(file)
        screen:onClose()
        filemanagerutil.openFile(screen.ui, file)
    end

    --- Opens a book at a highlight (hearth/data/highlights.lua). Another book is opened where it
    --- was left, and main.lua goes to the highlight once it is ready.
    function actions.openHighlight(highlight)
        local ui = screen.ui
        screen:onClose()
        if ui.document and ui.document.file == highlight.file then
            Compat.goToHighlight(ui, highlight.page, highlight.pos0)
        else
            Highlights.goToWhenOpen(highlight)
            filemanagerutil.openFile(ui, highlight.file)
        end
    end

    --- Runs KOReader Dispatcher actions: an action id such as "history", or a settings table
    --- of a Hearth button (koreader/frontend/dispatcher.lua:1486).
    function actions.runAction(action)
        screen:runAction(action)
    end

    --- Opens one of the reader's plugins by its name (hearth/ui/plugin_menu.lua), or says why
    --- it cannot: it is turned off, gone, or only runs with a book open.
    function actions.openPlugin(name)
        if not PluginMenu.open(screen.ui, name) then
            actions.say(
                _(
                    "This plugin can't be opened here: check that it is on, in “Plugin management”"
                )
            )
        end
    end

    --- Shows a short message over the home screen.
    function actions.say(text)
        screen:say(text)
        screen:changed()
    end

    --- Shows Hearth's library over the home screen (hearth/ui/library_screen.lua), with one of
    --- its filters ("favorites"…) when given.
    ---@param filter string|nil
    function actions.openLibrary(filter)
        screen.open_library(filter)
    end

    --- Saves a change a widget made to its config, and draws it again.
    function actions.configChanged()
        screen.store:markChanged()
        screen:changed()
    end

    --- Opens the sheet of a widget, such as its goal (hearth/ui/widget_editors.lua).
    function actions.askSetting(widget_type, config)
        WidgetEditors.open(screen.ctx, { type = widget_type, config = config }, function(message)
            if message then
                screen:say(message)
            end
            actions.configChanged()
        end)
    end

    --- Asks for a text of several lines; `on_save` gets the new one.
    function actions.askText(title, text, on_save)
        Prompts.text(title, text, on_save)
    end

    return actions
end

return WidgetActions
