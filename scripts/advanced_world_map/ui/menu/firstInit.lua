local async = require("openmw.async")
local ui = require("openmw.ui")
local util = require("openmw.util")
local core = require("openmw.core")
local I = require("openmw.interfaces")
local storage = require("openmw.storage")

local customTemplates = require("scripts.advanced_world_map.ui.templates")
local uiUtils = require("scripts.advanced_world_map.ui.utils")

local commonData = require("scripts.advanced_world_map.common")
local config = require("scripts.advanced_world_map.config.configLib")
local realTimer = require("scripts.advanced_world_map.realTimer")
local menuMode = require("scripts.advanced_world_map.ui.menuMode")
local menuHandler = require("scripts.advanced_world_map.menuHandler")
local eventSys = require("scripts.advanced_world_map.eventSys")
local keyModule = require("scripts.advanced_world_map.input.keys")
local hotkeyLayers = require("scripts.advanced_world_map.input.hotkeyLayers")

local tooltip = require("scripts.advanced_world_map.ui.tooltip")
local borders = require("scripts.advanced_world_map.ui.borders")
local button = require("scripts.advanced_world_map.ui.button")
local interval = require("scripts.advanced_world_map.ui.interval")
local checkBox = require("scripts.advanced_world_map.ui.checkBox")

local mapMenu = require("scripts.advanced_world_map.ui.menu.map")


local l10n = core.l10n(commonData.l10nKey)


local this = {}

---@class advancedWorldMap.ui.menu.firstInit.params
---@field size any?
---@field relativePosition any?
---@field fontSize number?
---@field yesCallback fun(menu: advancedWorldMap.ui.menu.firstInit)?


local function getPreviewTooltipContent(imSize, imageIds, labels)
    labels = labels or {"On", "Off"}

    local content = ui.content{
        {
            type = ui.TYPE.Flex,
            props = uiUtils.props{
                horizontal = true,
            },
            content = ui.content{}
        }
    }

    for i, imId in ipairs(imageIds) do
        content[1].content:add{
            type = ui.TYPE.Widget,
            props = uiUtils.props{
                size = imSize
            },
            content = ui.content{
                {
                    type = ui.TYPE.Image,
                    props = uiUtils.props{
                        resource = ui.texture{ path = string.format("%s%dp.png", commonData.previewImagesDir, imId) },
                        size = imSize,
                    }
                },
                {
                    type = ui.TYPE.Text,
                    props = uiUtils.props{
                        text = l10n(labels[i] or ""),
                        textSize = config.data.ui.fontSize * 1.75,
                        textColor = config.data.ui.whiteColor,
                        position = util.vector2(8, imSize.y * 0.05),
                    }
                },
            }
        }
    end

    return content
end


local function HoverToPreviewBlock(imSize, imageIds, labels, cbLayout, size)
    local tooltipContent = getPreviewTooltipContent(imSize, imageIds, labels)
    return {
        type = ui.TYPE.Flex,
        props = uiUtils.props{
            horizontal = true,
            arrange = ui.ALIGNMENT.Center,
        },
        content = ui.content {
            cbLayout,
            {
                type = ui.TYPE.Text,
                props = uiUtils.props{
                    text = l10n("HoverToPreview"),
                    textSize = config.data.ui.fontSize,
                    textColor = config.data.ui.defaultColor,
                    autoSize = false,
                    size = size or util.vector2(100, config.data.ui.fontSize * 2),
                    textAlignV = ui.ALIGNMENT.Center,
                    textAlignH = ui.ALIGNMENT.End,
                    multiline = true,
                    wordWrap = true,
                },
                events = {
                    mouseMove = async:callback(function(e, layout)
                        tooltip.createOrMove(e, layout, tooltipContent)
                    end),

                    focusLoss = async:callback(function(e, layout)
                        tooltip.destroy(layout)
                    end),
                }
            }
        }
    }
end


local function resetGridmapColorSettingsToDefault(gridmapStorage)
    config.data.ui.worldDefaultColor = util.color.rgb(0, 0, 0)
    gridmapStorage:set("worldDefaultColor", config.data.ui.worldDefaultColor)
    config.data.ui.worldDefaultAltColor = util.color.rgb(0.98, 0.98, 0.4)
    gridmapStorage:set("worldDefaultAltColor", config.data.ui.worldDefaultAltColor)
    config.data.ui.worldDefaultDarkColor = util.color.rgb(0.6, 0.6, 0)
    gridmapStorage:set("worldDefaultDarkColor", config.data.ui.worldDefaultDarkColor)
    config.data.ui.worldMarkerShadowLightColor = util.color.rgb(0.760784, 0.631372, 0.494117)
    gridmapStorage:set("worldMarkerShadowLightColor", config.data.ui.worldMarkerShadowLightColor)
    config.data.ui.markerBackgroundAltColor = util.color.rgb(0, 0, 0)
    gridmapStorage:set("markerBackgroundColor", config.data.ui.markerBackgroundAltColor)
    config.data.legend.alpha.backgroundAlt = 70
    gridmapStorage:set("alpha.background", config.data.legend.alpha.backgroundAlt)
    config.data.legend.worldMarkerShadow = true
    gridmapStorage:get("worldMarkerShadow", true)
end


local function setGridmapLightColors(gridmapStorage)
    local isEnabled = gridmapStorage:get("enableOldMapOverlay")
    local alpha = gridmapStorage:get("oldMapOverlayAlpha")
    resetGridmapColorSettingsToDefault(gridmapStorage)
    if isEnabled == false or (alpha or 10) == 0 then
        gridmapStorage:set("enableOldMapOverlay", false)
    elseif alpha >= 90 then
        config.data.ui.worldDefaultColor = commonData.defaultColor
        gridmapStorage:set("worldDefaultColor", config.data.ui.worldDefaultColor)
        config.data.ui.worldDefaultAltColor = config.data.ui.worldDefaultColor
        gridmapStorage:set("worldDefaultAltColor", config.data.ui.worldDefaultAltColor)
        config.data.ui.worldDefaultDarkColor = commonData.defaultDarkColor
        gridmapStorage:set("worldDefaultDarkColor", config.data.ui.worldDefaultDarkColor)
        config.data.ui.worldMarkerShadowLightColor = util.color.rgb(0, 0, 0)
        gridmapStorage:set("worldMarkerShadowLightColor", config.data.ui.worldMarkerShadowLightColor)
        config.data.ui.markerBackgroundAltColor = config.default.ui.markerBackgroundColor
        gridmapStorage:set("markerBackgroundColor", config.data.ui.markerBackgroundAltColor)
        config.data.legend.alpha.backgroundAlt = config.default.legend.alpha.background
        gridmapStorage:set("alpha.background", config.data.legend.alpha.backgroundAlt)
    end

    if config.data.tileset.visitedCellsOnWorldMap then
        config.data.ui.worldDefaultColor = util.color.rgb(0.95, 0.95, 0.95)
        gridmapStorage:set("worldDefaultColor", config.data.ui.worldDefaultColor)
        config.data.ui.worldMarkerShadowLightColor = util.color.rgb(0, 0, 0)
        gridmapStorage:set("worldMarkerShadowLightColor", config.data.ui.worldMarkerShadowLightColor)
        config.data.ui.markerBackgroundAltColor = util.color.rgb(0, 0, 0)
        gridmapStorage:set("markerBackgroundColor", config.data.ui.markerBackgroundAltColor)
        config.data.legend.alpha.backgroundAlt = 70
        gridmapStorage:set("alpha.background", config.data.legend.alpha.backgroundAlt)
    end
end


---@param params advancedWorldMap.ui.menu.firstInit.params
---@return advancedWorldMap.ui.menu.firstInit
function this.new(params)
    params = params or {}

    local screenSize = uiUtils.getScaledScreenSize()
    local isGridmapPresent = core.contentFiles.has(commonData.gridmapModFileName)

    params.fontSize = params.fontSize or config.data.ui.fontSize

    local heightInFontSizes = commonData.isSaveBloatFixed() and 19 or 24 -- deprecated
    heightInFontSizes = isGridmapPresent and heightInFontSizes + 2 or heightInFontSizes
    params.size = params.size or util.vector2(800, params.fontSize * heightInFontSizes)
    params.relativePosition = util.vector2(0.5, 0.5)

    local previewImageSize = math.floor(screenSize.x / 4 / 32) * 32
    previewImageSize = util.vector2(previewImageSize, previewImageSize)
    local previewAltImageSize = math.floor(screenSize.x / 6 / 32) * 32
    previewAltImageSize = util.vector2(previewAltImageSize, previewAltImageSize)
    local previewHorImageSize = util.vector2(previewImageSize.x, math.floor(previewImageSize.x / 8))

    local mainSize = util.vector2(params.size.x, params.size.y)

    local checkboxSize = util.vector2(params.fontSize * 0.5 - 2, params.fontSize * 0.5 - 2)
    local previewLabelSize = util.vector2(mainSize.x - params.fontSize * 2 - 85, params.fontSize * 2)


    ---@class advancedWorldMap.ui.menu.firstInit
    local meta = setmetatable({}, {})

    meta.params = params
    meta.update = function ()
        meta.menu:update()
    end

    meta.settings = {}
    meta.settings.overrideDefault = config.data.main.overrideDefault

    function meta:close()
        if not self.menu then return end
        if params.yesCallback then params.yesCallback(meta) end
        self.menu:destroy()
        menuHandler.unregister(commonData.firstInitMenuId)
        hotkeyLayers.unregister(commonData.hotkeyLayerFirstInitMenu)
    end


    local longHorizontalLineThin = {
        props = uiUtils.props{
            size = util.vector2(mainSize.x, 9)
        },
        content = ui.content{
            {
                type = ui.TYPE.Image,
                props = uiUtils.props{
                    resource = ui.texture{ path = "textures/menu_thin_border_top.dds" },
                    tileH = true,
                    tileV = false,
                    size = util.vector2(0, 1),
                    relativeSize = util.vector2(1, 0),
                    anchor = util.vector2(0, 0.5),
                    relativePosition = util.vector2(0, 0.5),
                },
            }
        }
    }


    local ftCurrencyLayout = {
        type = ui.TYPE.Flex,
        props = uiUtils.props{
            horizontal = true,
            align = ui.ALIGNMENT.Center,
        },
        content = ui.content {
            {
                type = ui.TYPE.Text,
                props = uiUtils.props{
                    text = l10n("FirstInitFastTravelCurrency"),
                    textSize = params.fontSize,
                    textColor = config.data.ui.defaultColor,
                    autoSize = true,
                },
            },
            interval(10, params.fontSize * 1.5),
            button{
                updateFunc = meta.update,
                textSize = params.fontSize,
                text = l10n(config.data.fastTravel.currency),
                event = function (layout)
                    local currentIndex = 1
                    for i, currency in ipairs(commonData.fastTravelCurrencyTypes) do
                        if currency == config.data.fastTravel.currency then
                            currentIndex = i
                            break
                        end
                    end

                    local nextIndex = currentIndex + 1
                    if nextIndex > #commonData.fastTravelCurrencyTypes then
                        nextIndex = 1
                    end

                    local nextCurrency = commonData.fastTravelCurrencyTypes[nextIndex]
                    if nextCurrency == "FTCurrencyMagicka" then
                        config.setValue("fastTravel.passTime", false)
                    else
                        config.setValue("fastTravel.passTime", true)
                    end

                    config.setValue("fastTravel.currency", nextCurrency)

                    layout.content[1].content[1].props.text = l10n(nextCurrency)
                    meta:update()
                end
            },
        }
    }


    local showMoreBtn
    local showLessBtn
    local showMoreFunc
    local showLessFunc
    local shownMore = false
    showMoreBtn = button{
        updateFunc = meta.update,
        textSize = params.fontSize,
        text = keyModule.isGamepad and l10n("MoreX") or l10n("More"),
        anchor = util.vector2(0.5, 0.5),
        relativePosition = util.vector2(0.75, 0.5),
        event = function (layout)
            showMoreFunc()
        end
    }
    showLessBtn = button{
        updateFunc = meta.update,
        textSize = params.fontSize,
        text = keyModule.isGamepad and l10n("MoreX") or l10n("More"),
        visible = false,
        anchor = util.vector2(0.5, 0.5),
        relativePosition = util.vector2(0.25, 0.5),
        event = function (layout)
            showLessFunc()
        end
    }


    local bottomButtonBlock = {
        props = uiUtils.props{
            size = util.vector2(mainSize.x, params.fontSize * 2),
        },
        content = ui.content {
            button{
                updateFunc = meta.update,
                textSize = params.fontSize,
                text = keyModule.isGamepad and l10n("YesY") or core.getGMST("sYes"),
                anchor = util.vector2(0.5, 0.5),
                relativePosition = util.vector2(0.5, 0.5),
                event = function (layout)
                    meta:close()
                end
            },
            showLessBtn,
            showMoreBtn,
        }
    }


    local mainLayout
    mainLayout = {
        template = customTemplates.boxSolidThick,
        type = ui.TYPE.Container,
        props = uiUtils.props{

        },
        userData = {

        },
        content = ui.content {
            {
                type = ui.TYPE.Flex,
                props = uiUtils.props{
                    horizontal = false,
                },
                userData = {},
                content = ui.content{
                    {
                        type = ui.TYPE.Text,
                        props = uiUtils.props{
                            text = l10n("firstInitMenuMessage"),
                            textSize = params.fontSize,
                            autoSize = false,
                            size = util.vector2(mainSize.x, math.floor(params.fontSize * 1.5)),
                            textColor = config.data.ui.defaultColor,
                            multiline = true,
                            wordWrap = true,
                            textAlignH = ui.ALIGNMENT.Center,
                            textAlignV = ui.ALIGNMENT.Center,
                        },
                    },
                    longHorizontalLineThin,
                    checkBox{
                        updateFunc = meta.update,
                        text = l10n("firstInitOverrideDefaultMap"),
                        textSize = params.fontSize,
                        boxSize = checkboxSize,
                        textElementSize = util.vector2(mainSize.x - params.fontSize * 2, params.fontSize * 2),
                        textAlignV = ui.ALIGNMENT.Center,
                        checked = meta.settings.overrideDefault,
                        event = function (checked, layout)
                            meta.settings.overrideDefault = checked
                        end
                    },
                    longHorizontalLineThin,
                    HoverToPreviewBlock(previewImageSize, {5, 6}, nil, checkBox{
                        updateFunc = meta.update,
                        text = l10n("SettingUseTilemapDescriptionInMenu"),
                        textSize = params.fontSize,
                        boxSize = checkboxSize,
                        textElementSize = previewLabelSize,
                        textAlignV = ui.ALIGNMENT.Center,
                        anchor = util.vector2(0, 0.5),
                        checked = config.data.data.useTilemap,
                        event = function (checked, layout)
                            config.setValue("data.useTilemap", checked)
                            local dummyFunc = function (e) e.gridmap_suppressMessage = true end
                            if core.contentFiles.has(commonData.gridmapModFileName) then
                                eventSys.registerHandler(eventSys.EVENT.onConfigChanged, dummyFunc, -122)
                            end
                            if checked then
                                config.setValue("legend.worldMarkerShadow", true)
                                config.setValue("legend.alpha.city", 80)
                            else
                                config.setValue("legend.worldMarkerShadow", false)
                                config.setValue("legend.alpha.city", 70)
                            end
                            if core.contentFiles.has(commonData.gridmapModFileName) then
                                eventSys.unregisterHandler(eventSys.EVENT.onConfigChanged, dummyFunc)
                            end
                        end
                    }),
                    longHorizontalLineThin,
                    HoverToPreviewBlock(previewImageSize, {1, 2}, nil, checkBox{
                        updateFunc = meta.update,
                        text = l10n("firstInitFogOfWar"),
                        textSize = params.fontSize,
                        boxSize = checkboxSize,
                        textElementSize = util.vector2(mainSize.x - params.fontSize * 2 - 145, params.fontSize * 1),
                        textAlignV = ui.ALIGNMENT.Center,
                        anchor = util.vector2(0, 0.5),
                        checked = config.data.tileset.onlyDiscovered,
                        event = function (checked, layout)
                            config.setValue("tileset.onlyDiscovered", checked)
                            config.setValue("legend.onlyDiscovered", checked)
                        end
                    }, util.vector2(160, params.fontSize)),
                    longHorizontalLineThin,
                    HoverToPreviewBlock(previewImageSize, {11, 12}, nil, checkBox{
                        updateFunc = meta.update,
                        text = l10n("SettingLegendVisitedCellsOnWorldMap"),
                        textSize = params.fontSize,
                        boxSize = checkboxSize,
                        textElementSize = util.vector2(mainSize.x - params.fontSize * 2 - 145, params.fontSize * 1),
                        textAlignV = ui.ALIGNMENT.Center,
                        checked = config.data.tileset.visitedCellsOnWorldMap,
                        event = function (checked, layout)
                            config.setValue("tileset.visitedCellsOnWorldMap", checked)
                            if isGridmapPresent then
                                local gridmapStorage = storage.playerSection(commonData.gridmapSettingSectionName)
                                setGridmapLightColors(gridmapStorage)
                            end
                        end
                    }, util.vector2(160, params.fontSize)),
                    longHorizontalLineThin,
                    checkBox{
                        updateFunc = meta.update,
                        text = l10n("SettingFastTravelEnabledDescriptionInMenu"),
                        textSize = params.fontSize,
                        boxSize = checkboxSize,
                        textElementSize = util.vector2(mainSize.x - params.fontSize * 2, params.fontSize * 2),
                        textAlignV = ui.ALIGNMENT.Center,
                        checked = config.data.fastTravel.enabled,
                        event = function (checked, layout)
                            config.setValue("fastTravel.enabled", checked)
                        end
                    },
                    interval(0, params.fontSize / 2),
                    ftCurrencyLayout,
                    longHorizontalLineThin,
                    bottomButtonBlock,
                },
            },
        },
    }

    local altLayout = {
        template = customTemplates.boxSolidThick,
        type = ui.TYPE.Container,
        props = uiUtils.props{},
        userData = {},
        content = ui.content {
            {
                type = ui.TYPE.Flex,
                props = uiUtils.props{
                    horizontal = false,
                },
                userData = {},
                content = ui.content{
                    HoverToPreviewBlock(previewImageSize, {15, 16}, nil, checkBox{
                        updateFunc = meta.update,
                        text = l10n("SettingLegendDetailedIcons"),
                        textSize = params.fontSize,
                        boxSize = checkboxSize,
                        textElementSize = util.vector2(mainSize.x - params.fontSize * 2 - 145, params.fontSize * 1),
                        textAlignV = ui.ALIGNMENT.Center,
                        checked = config.data.legend.detailedIcons,
                        event = function (checked, layout)
                            config.setValue("legend.detailedIcons", checked)
                        end
                    }, util.vector2(160, params.fontSize)),
                    longHorizontalLineThin,

                    HoverToPreviewBlock(previewImageSize, {17, 18}, nil, checkBox{
                        updateFunc = meta.update,
                        text = l10n("SettingLegendHideGroupedMarkers"),
                        textSize = params.fontSize,
                        boxSize = checkboxSize,
                        textElementSize = util.vector2(mainSize.x - params.fontSize * 2 - 145, params.fontSize * 1),
                        textAlignV = ui.ALIGNMENT.Center,
                        checked = config.data.legend.hideGroupedMarkers,
                        event = function (checked, layout)
                            config.setValue("legend.hideGroupedMarkers", checked)
                        end
                    }, util.vector2(160, params.fontSize)),
                    longHorizontalLineThin,

                    HoverToPreviewBlock(previewHorImageSize, {13, 14}, nil, checkBox{
                        updateFunc = meta.update,
                        text = l10n("SettingUICoverHeader"),
                        textSize = params.fontSize,
                        boxSize = checkboxSize,
                        textElementSize = util.vector2(mainSize.x - params.fontSize * 2 - 145, params.fontSize * 1),
                        textAlignV = ui.ALIGNMENT.Center,
                        checked = config.data.ui.coverHeader,
                        event = function (checked, layout)
                            config.setValue("ui.coverHeader", checked)
                        end
                    }, util.vector2(160, params.fontSize)),
                    longHorizontalLineThin,

                    HoverToPreviewBlock(previewImageSize, {3, 4}, nil, checkBox{
                        updateFunc = meta.update,
                        text = l10n("SettingLegendLocalMarkerBackgroundDescriptionInMenuShort"),
                        textSize = params.fontSize,
                        boxSize = checkboxSize,
                        textElementSize = util.vector2(mainSize.x - params.fontSize * 2 - 145, params.fontSize * 1),
                        textAlignV = ui.ALIGNMENT.Center,
                        checked = config.data.legend.localMarkerBackground,
                        event = function (checked, layout)
                            config.setValue("legend.localMarkerBackground", checked)
                        end
                    }, util.vector2(160, params.fontSize)),
                    longHorizontalLineThin,

                    HoverToPreviewBlock(previewImageSize, {12, 19}, nil, checkBox{
                        updateFunc = meta.update,
                        text = l10n("firstInitForceWorldDiscoveryDescription"),
                        textSize = params.fontSize,
                        boxSize = checkboxSize,
                        textElementSize = util.vector2(mainSize.x - params.fontSize * 2 - 145, params.fontSize * 1),
                        textAlignV = ui.ALIGNMENT.Center,
                        checked = config.data.legend.forceWorldDiscovery,
                        event = function (checked, layout)
                            config.setValue("legend.forceWorldDiscovery", checked)
                        end
                    }, util.vector2(160, params.fontSize)),
                    longHorizontalLineThin,
                    bottomButtonBlock,
                }
            }
        }
    }

    if isGridmapPresent then
        local gridmapStorage = storage.playerSection(commonData.gridmapSettingSectionName)
        local function getCurrentType()
            local isEnabled = gridmapStorage:get("enableOldMapOverlay")
            local alpha = gridmapStorage:get("oldMapOverlayAlpha")
            if isEnabled == false or (alpha or 10) == 0 then
                return "FirstInitGridmapPresetOff"
            elseif alpha < 90 then
                return "FirstInitGridmapPresetTransparent"
            else
                return "FirstInitGridmapPresetOpaque"
            end
        end

        local function setNextType()
            local dummyFunc = function (e) e.gridmap_suppressMessage = true end
            if core.contentFiles.has(commonData.gridmapModFileName) then
                eventSys.registerHandler(eventSys.EVENT.onConfigChanged, dummyFunc, -122)
            end

            mapMenu.clearMapWidgetCache()
            local isEnabled = gridmapStorage:get("enableOldMapOverlay")
            local alpha = gridmapStorage:get("oldMapOverlayAlpha")
            if isEnabled == false or (alpha or 10) == 0 then
                gridmapStorage:set("enableOldMapOverlay", true)
                gridmapStorage:set("oldMapOverlayAlpha", 10)
            elseif alpha < 90 then
                gridmapStorage:set("enableOldMapOverlay", true)
                gridmapStorage:set("oldMapOverlayAlpha", 100)
            else
                gridmapStorage:set("enableOldMapOverlay", false)
            end
            setGridmapLightColors(gridmapStorage)

            if core.contentFiles.has(commonData.gridmapModFileName) then
                eventSys.unregisterHandler(eventSys.EVENT.onConfigChanged, dummyFunc)
            end
        end

        mainLayout.content[1].content:insert(5, HoverToPreviewBlock(
            previewAltImageSize,
            {8, 10},
            {"FirstInitGridmapOn", "FirstInitGridmapOff"},
            {
                type = ui.TYPE.Widget,
                props = uiUtils.props{
                    size = util.vector2(mainSize.x - 160, params.fontSize * 1),
                },
                content = ui.content{
                    {
                        type = ui.TYPE.Text,
                        props = uiUtils.props{
                            text = l10n("FirstInitGridmapMessageNew"),
                            textSize = params.fontSize,
                            textColor = config.data.ui.defaultColor,
                            autoSize = false,
                            size = util.vector2(mainSize.x - params.fontSize * 2 - 145, params.fontSize * 1),
                            multiline = true,
                            wordWrap = true,
                            textAlignH = ui.ALIGNMENT.Start,
                            textAlignV = ui.ALIGNMENT.Center,
                        }
                    },
                }
            },
            util.vector2(160, params.fontSize)
        ))
        mainLayout.content[1].content:insert(6, longHorizontalLineThin)

        mainLayout.content[1].content:insert(8, HoverToPreviewBlock(
            previewAltImageSize,
            {7, 8, 9},
            {"FirstInitGridmapPresetOff", "FirstInitGridmapPresetTransparent", "FirstInitGridmapPresetOpaque"},
            {
                type = ui.TYPE.Widget,
                props = uiUtils.props{
                    size = util.vector2(mainSize.x - params.fontSize * 2 - 65, params.fontSize * 2),
                },
                content = ui.content{
                    {
                        type = ui.TYPE.Text,
                        props = uiUtils.props{
                            text = l10n("FirstInitGridmapOverlayMessage"),
                            textSize = params.fontSize,
                            textColor = config.data.ui.defaultColor,
                            autoSize = false,
                            size = util.vector2(mainSize.x - params.fontSize * 2 - 160, params.fontSize * 2),
                            multiline = true,
                            wordWrap = true,
                            textAlignH = ui.ALIGNMENT.Start,
                            textAlignV = ui.ALIGNMENT.Center,
                        }
                    },
                    button{
                        updateFunc = meta.update,
                        textSize = params.fontSize * 0.8,
                        anchor = util.vector2(1, 0.5),
                        relativePosition = util.vector2(1, 0.5),
                        text = l10n(getCurrentType()),
                        event = function (layout)
                            setNextType()

                            layout.content[1].content[1].props.text = l10n(getCurrentType())
                            meta:update()
                        end
                    },
                }
            }
        ))
    end

    if not commonData.isSaveBloatFixed() then
        mainLayout.content[1].content:insert(3, checkBox{
            updateFunc = meta.update,
            text = l10n("SettingSafeInitDescription"),
            textSize = params.fontSize,
            boxSize = checkboxSize,
            textElementSize = util.vector2(mainSize.x - params.fontSize * 2, params.fontSize * 5),
            textAlignV = ui.ALIGNMENT.Center,
            checked = config.data.data.safeInit,
            event = function (checked, layout)
                config.setValue("data.safeInit", checked)
            end
        })
        mainLayout.content[1].content:insert(4, longHorizontalLineThin)
    end


    local layout = {
        type = ui.TYPE.Container,
        layer = commonData.messageLayer,
        props = uiUtils.props{
            -- size = params.size,
            anchor = util.vector2(0.5, 0.5),
            relativePosition = params.relativePosition,
        },
        userData = {
            meta = meta,
        },
        events = {
            mousePress = async:callback(function(coord, layout)
                layout.userData.lastMousePos = util.vector2(coord.position.x / screenSize.x, coord.position.y / screenSize.y)
            end),

            mouseRelease = async:callback(function(_, layout)
                layout.userData.lastMousePos = nil
            end),

            mouseMove = async:callback(function(coord, layout)
                if not layout.userData.lastMousePos then return end

                local props = meta.menu.layout.props
                local relativePos = util.vector2(coord.position.x / screenSize.x, coord.position.y / screenSize.y)

                props.relativePosition = props.relativePosition - (layout.userData.lastMousePos - relativePos)
                meta:update()

                layout.userData.lastMousePos = relativePos
            end),
        },
        content = ui.content {
            mainLayout,
        }
    }


    showMoreFunc = function ()
        showMoreBtn.props.visible = false
        showLessBtn.props.visible = true

        layout.content[1] = altLayout
        shownMore = true
        meta:update()
    end

    showLessFunc = function ()
        showMoreBtn.props.visible = true
        showLessBtn.props.visible = false

        layout.content[1] = mainLayout
        shownMore = false
        meta:update()
    end


    meta.controllerBCallback = function ()
        meta:close()
    end

    meta.controllerXCallback = function ()
        if shownMore then
            showLessFunc()
        else
            showMoreFunc()
        end
    end

    local function registerHotkeys()
        I.DijectKeyBindings.keybind.register("C_Y", meta.controllerBCallback, -100)
        I.DijectKeyBindings.keybind.register("Y", meta.controllerBCallback, -100)
        I.DijectKeyBindings.keybind.register("C_X", meta.controllerXCallback, -100)
        I.DijectKeyBindings.keybind.register("X", meta.controllerXCallback, -100)
    end

    local function unregisterHotkeys()
        I.DijectKeyBindings.keybind.unregister("C_Y", meta.controllerBCallback, -100)
        I.DijectKeyBindings.keybind.unregister("Y", meta.controllerBCallback, -100)
        I.DijectKeyBindings.keybind.unregister("C_X", meta.controllerXCallback, -100)
        I.DijectKeyBindings.keybind.unregister("X", meta.controllerXCallback, -100)
    end

    hotkeyLayers.register{
        id = commonData.hotkeyLayerFirstInitMenu,
        group = "main",
        priority = 500,
        activateFun = registerHotkeys,
        deactivateFun = unregisterHotkeys
    }

    meta.menu = ui.create(layout)

    local function timerCallback()
        if not meta.menu.layout then return end
        if not menuMode.isMenuInteractive() then
            meta:close()
        else
            realTimer.newTimer(0.25, timerCallback)
        end
    end
    realTimer.newTimer(0.25, timerCallback)

    return meta
end


eventSys.registerHandler(eventSys.EVENT.onLegendWidgetCreate, function (e)
    local content = e.content
    local menu = e.menu

    local function addVPadding(elem, padding)
        return {
            type = ui.TYPE.Widget,
            props = uiUtils.props{
                size = util.vector2(
                    e.size.x,
                    (elem.props.textSize or elem.props.size and elem.props.size.y or config.data.ui.fontSize) * (padding or 1.5)
                ),
            },
            content = ui.content{
                elem
            }
        }
    end

    local setupLabel = {
        type = ui.TYPE.Text,
        props = uiUtils.props{
            text = l10n("firstInitLegendLabel"),
            textSize = config.data.ui.fontSize,
            textColor = config.data.ui.defaultColor,
            autoSize = true,
            anchor = util.vector2(0, 0.5),
            position = util.vector2(4, config.data.ui.fontSize * 0.75),
        },
    }

    local setupBtn = button{
        updateFunc = menu.update,
        textSize = config.data.ui.fontSize * 0.9,
        text = l10n("firstInitLegendBtn"),
        parentScrollBoxUserData = e.scrollBox:getLayout().userData,
        event = function (layout)
            menuHandler.destroyAllMenus()
            config.setValue("main.firstInitMenu", true)
            I.AdvancedWorldMap.toggleMapMenu()
        end
    }


    content:add{
        type = ui.TYPE.Flex,
        props = uiUtils.props{
            horizontal = false,
        },
        content = ui.content{
            interval(0, config.data.ui.fontSize),
            addVPadding(setupLabel),
            {
                type = ui.TYPE.Flex,
                props = uiUtils.props{
                    horizontal = true,
                },
                content = ui.content{
                    interval(config.data.ui.fontSize, 0),
                    setupBtn,
                }
            },
            interval(0, config.data.ui.fontSize / 3),
        }
    }
end, -10001)


return this