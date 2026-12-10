--[[--
What the "Ornament with a phrase" widget keeps in its config (milestone M7): its figure and its
own phrases, and which phrase is on screen. Without phrases of the reader's own, the widget shows
its three default ones, in the language of the interface.

Pure (rule A3): the translated default phrases come from the caller.
--]]

local OrnamentConfig = {}

--- Most phrases an ornament keeps, so that its sheet fits on the screen.
OrnamentConfig.MAX_PHRASES = 6

--- Figures, in the order of the demo's sheet.
OrnamentConfig.FIGURES = { "cat", "cup", "candle", "plant", "books" }

-- Drawing of each figure, in assets/icons/ (160 × 100, as the demos).
local FILES = {
    cat = "cat",
    cup = "ornament-cup",
    candle = "ornament-candle",
    plant = "ornament-plant",
    books = "ornament-books",
}

--- The figure of a config: the saved one when Hearth has it, else the cat.
---@param config table|nil
---@return string
function OrnamentConfig.figure(config)
    local figure = type(config) == "table" and config.figure
    return FILES[figure] and figure or "cat"
end

--- The icon file of a figure.
---@param figure string
---@return string
function OrnamentConfig.file(figure)
    return FILES[figure] or FILES.cat
end

--- The phrases to show: the reader's own when the config has them, else `defaults`. A new
--- list each time, which the caller may change.
---@param config table|nil
---@param defaults string[]
---@return string[]
function OrnamentConfig.phrases(config, defaults)
    local saved = type(config) == "table" and config.phrases
    local source = type(saved) == "table" and saved or defaults
    local phrases = {}
    for _, phrase in ipairs(source) do
        if type(phrase) == "string" and phrase ~= "" and #phrases < OrnamentConfig.MAX_PHRASES then
            phrases[#phrases + 1] = phrase
        end
    end
    return phrases
end

--- Which of `count` phrases is on screen: the one chosen by tapping, or the first.
---@param config table|nil
---@param count integer
---@return integer index, 0 when there is none
function OrnamentConfig.index(config, count)
    if count < 1 then
        return 0
    end
    local index = type(config) == "table" and config.phrase
    if type(index) ~= "number" or index ~= math.floor(index) or index < 1 or index > count then
        return 1
    end
    return index
end

--- Shows the next of `count` phrases.
---@param config table
---@param count integer
function OrnamentConfig.next(config, count)
    config.phrase = OrnamentConfig.index(config, count) % math.max(1, count) + 1
end

--- Keeps `phrases` as the reader's own, back on the first one.
---@param config table
---@param phrases string[]
function OrnamentConfig.savePhrases(config, phrases)
    local copy = {}
    for i, phrase in ipairs(phrases) do
        copy[i] = phrase
    end
    config.phrases = copy
    config.phrase = 1
end

return OrnamentConfig
