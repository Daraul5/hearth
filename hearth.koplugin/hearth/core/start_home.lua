--[[--
When Hearth opens by itself (milestone M9): over every new file browser, that is, when KOReader
starts on its file browser and when a book closes, unless turned off. Two moments change that:
"Exit book" of Hearth's top menu always comes back to Hearth, and Hearth's library asking for
KOReader's folders leaves them in sight. Pure: only remembers which of those is happening now.
--]]

local StartHome = {}

-- nil, "always" or "never".
local during = nil

--- A new file browser was just created: whether Hearth opens over it.
---@param enabled boolean Hearth's own setting (Store:startAsHome)
---@return boolean
function StartHome.onNewBrowser(enabled)
    if during then
        return during == "always"
    end
    return enabled
end

-- Runs `fn` with new file browsers getting Hearth `always` or `never`.
local function runDuring(mode, fn)
    during = mode
    fn()
    during = nil
end

--- Runs `fn`, during which a new file browser gets Hearth even with the setting off: "Exit book".
---@param fn function
function StartHome.always(fn)
    runDuring("always", fn)
end

--- Runs `fn`, during which a new file browser stays in sight: Hearth's library asks for
--- KOReader's folders.
---@param fn function
function StartHome.without(fn)
    runDuring("never", fn)
end

return StartHome
