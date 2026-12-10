--[[--
What widgets may ask the home screen for, through `ctx.actions` (hearth/data/context.lua): open
a book or a highlight, run a KOReader action, show the library, and change a widget's config
with KOReader's dialogs (hearth/ui/prompts.lua).
--]]

local filemanagerutil = require("apps/filemanager/filemanagerutil")
local Compat = require("hearth/core/compat")
local Highlights = require("hearth/data/highlights")
local Prompts = require("hearth/ui/prompts")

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

    --- Runs a KOReader Dispatcher action, such as "history" (koreader/frontend/dispatcher.lua).
    function actions.runAction(action_id)
        screen:runAction(action_id)
    end

    --- Shows Hearth's library over the home screen (hearth/ui/library_screen.lua).
    function actions.openLibrary()
        screen.open_library()
    end

    --- Saves a change a widget made to its config, and draws it again.
    function actions.configChanged()
        screen.store:markChanged()
        screen:changed()
    end

    --- Asks for the setting of a widget, such as a goal (hearth/core/widget_settings.lua).
    function actions.askSetting(widget_type, config)
        Prompts.widgetSetting(widget_type, config, actions.configChanged)
    end

    --- Asks for a text of several lines; `on_save` gets the new one.
    function actions.askText(title, text, on_save)
        Prompts.text(title, text, on_save)
    end

    return actions
end

return WidgetActions
