local core = require("openmw.core")
local util = require("openmw.util")


local normalColorData = core.getGMST("FontColor_color_normal")
local normalPressedColorData = core.getGMST("FontColor_color_normal_pressed")
local bacgroundColorData = core.getGMST("FontColor_color_background")


local function convertStrToColor(str)
    local r, g, b = str:match("^%s*(%d+)%s*,%s*(%d+)%s*,%s*(%d+)%s*$")
    if not r then return end

    r, g, b = tonumber(r), tonumber(g), tonumber(b)
    if not r or not g or not b then return end

    return util.color.rgb(r / 255, g / 255, b / 255)
end


local normalColor = normalColorData and convertStrToColor(normalColorData) or nil
local normalPressedColor = normalPressedColorData and convertStrToColor(normalPressedColorData) or nil
local bacgroundColor = bacgroundColorData and convertStrToColor(bacgroundColorData) or nil


local this = {}


function this.getNormalColor()
    return normalColor
end

function this.getNormalPressedColor()
    return normalPressedColor
end

function this.getBacgroundColor()
    return bacgroundColor
end


return this