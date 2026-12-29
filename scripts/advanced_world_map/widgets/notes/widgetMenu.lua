local util = require("openmw.util")
local ui = require("openmw.ui")
local core = require("openmw.core")
local async = require("openmw.async")
local input = require("openmw.input")
local playerRef = require("openmw.self")
local vfs = require("openmw.vfs")
local NPC = require("openmw.types").NPC

local commonData = require("scripts.advanced_world_map.common")
local config = require("scripts.advanced_world_map.config.configLib")
local playerPos = require("scripts.advanced_world_map.playerPosition")

local uiUtils = require("scripts.advanced_world_map.ui.utils")
local stringLib = require("scripts.advanced_world_map.utils.string")
local tableLib = require("scripts.advanced_world_map.utils.table")

local markersModule = require("scripts.advanced_world_map.widgets.markers")
local mapDataHandler = require("scripts.advanced_world_map.mapDataHandler")
local doorTextures = require("scripts.advanced_world_map.ui.doorTextures")

local widgetData = require("scripts.advanced_world_map.widgets.notes.data")
local editorMenu = require("scripts.advanced_world_map.widgets.notes.editorMenu")

local l10n = core.l10n(commonData.l10nKey)

local scrollBox = require("scripts.advanced_world_map.ui.scrollBox")
local borders = require("scripts.advanced_world_map.ui.borders")
local button = require("scripts.advanced_world_map.ui.button")
local interval = require("scripts.advanced_world_map.ui.interval")
local checkBox = require("scripts.advanced_world_map.ui.checkBox")
local selector = require("scripts.advanced_world_map.ui.selector")
local contextMenu = require("scripts.advanced_world_map.ui.contextMenuAlt")

local thinLineTexture = ui.texture{ path = "textures/menu_thin_border_top.dds" }
local defaultMarkerTexture = ui.texture{ path = commonData.noteMarkerPath }


local this = {}

this.lastListed = {}

this.update = function () end


---@param dt advancedWorldMap.widget.notes.data.markerData|advancedWorldMap.widget.notes.data.doorMarkerData
local function removeNote(dt)
    widgetData.removeMarkerDataAlt(dt)
    if dt.dHash then
        markersModule.updateDoorNoteMarker(nil, dt.dHash) ---@diagnostic disable-line: param-type-mismatch
    else
        require("scripts.advanced_world_map.widgets.notes.marker").remove(dt, true) ---@diagnostic disable-line: param-type-mismatch
    end
end

---@param dt advancedWorldMap.widget.notes.data.markerData|advancedWorldMap.widget.notes.data.doorMarkerData
local function addNote(dt)
    if dt.dHash then
        widgetData.addDoorMarkerData(dt) ---@diagnostic disable-line: param-type-mismatch
        markersModule.updateDoorNoteMarker(dt, dt.dHash) ---@diagnostic disable-line: param-type-mismatch
    else
        widgetData.addMarkerData(dt) ---@diagnostic disable-line: param-type-mismatch
        require("scripts.advanced_world_map.widgets.notes.marker").create(dt, nil, true) ---@diagnostic disable-line: param-type-mismatch
    end
end


---@param menu AdvancedWorldMap.Menu.Map
---@param sb advancedWorldMap.ui.scrollBox
---@param filter string
local function fill(menu, sb, filter, targetName)
    sb:clearContent()

    targetName = targetName or NPC.record(playerRef.recordId).name or ""

    local sbSize = sb:getSize()
    sbSize = util.vector2(sbSize.x - 4, sbSize.y)

    ---@type Content
    local content = sb:getContent()
    ---@type advancedWorldMap.widget.notes.data.markerData[]
    local listedNotes = {}


    ---@param dt advancedWorldMap.widget.notes.data.markerData|advancedWorldMap.widget.notes.data.doorMarkerData
    ---@param filterTags string?
    local function add(dt, filterTags)

        local text = widgetData.getDataText(dt, false, nil, true)

        if filter and filter ~= "" then
            local textLower = (filterTags or "")..stringLib.utf8_lower(text)
            if not textLower:find(filter, 1, true) then return end
        end

        table.insert(listedNotes, dt)

        local entranceData
        if dt.dHash and mapDataHandler.isInitialized() then
            local cellEntrances = mapDataHandler.entrances[dt.dCellId or ""]
            if cellEntrances then
                for _, eDt in pairs(cellEntrances) do
                    if eDt.dHash == dt.dHash then
                        entranceData = eDt
                        break
                    end
                end
            end
        end

        local function createEditor()
            editorMenu.create{
                data = dt,
                entranceData = entranceData,
                yesCallback = function (dt)
                    if dt.pos then
                        addNote(dt)
                        if dt.dHash then
                            menu.mapWidget:update()
                        else
                            menu.mapWidget:updateMarkers()
                        end
                        fill(menu, sb, filter)
                    end
                end,
                removeCallback = function (dt)
                    removeNote(dt)
                    if dt.dHash then
                        menu.mapWidget:update()
                    else
                        menu.mapWidget:updateMarkers()
                    end
                    fill(menu, sb, filter)
                end
            }
        end

        local textHeight = uiUtils.getTextHeight(text, config.data.ui.fontSize, sbSize.x, config.data.ui.textHeightMul, 1)

        local textLay
        textLay = {
            type = ui.TYPE.Text,
            props = uiUtils.props{
                text = text,
                textSize = config.data.ui.fontSize,
                textColor = config.data.ui.defaultColor,
                autoSize = false,
                size = util.vector2(sbSize.x, textHeight),
                position = util.vector2(0, 2),
                multiline = true,
                wordWrap = true,
                textShadow = false,
                textAlignV = ui.ALIGNMENT.Center,
                textAlignH = ui.ALIGNMENT.Center,
            },
        }

        local posText = widgetData.getPosText(dt)
        if dt.plName ~= targetName then
            posText = ""..dt.plName..", "..posText
        end
        local posTextHeight = uiUtils.getTextHeight(posText, config.data.ui.fontSize * 0.9, sbSize.x - config.data.ui.fontSize,
            config.data.ui.textHeightMul, 0)
        local posLay = {
            type = ui.TYPE.Flex,
            props = uiUtils.props{
                horizontal = true,
            },
            content = ui.content{
                {
                    type = ui.TYPE.Image,
                    props = uiUtils.props{
                        resource = dt.dHash and doorTextures.detailedDoorTexture or
                            dt.icon and vfs.fileExists(dt.icon) and ui.texture{ path = dt.icon } or defaultMarkerTexture,
                        size = util.vector2(config.data.ui.fontSize, config.data.ui.fontSize),
                        anchor = util.vector2(0, 0.5),
                        position = util.vector2(config.data.ui.fontSize / 2, 0),
                        color = dt and dt.colorId and widgetData.colors[dt.colorId] or config.data.ui.defaultColor
                    },
                    userData = {},
                    events = {
                        mousePress = async:callback(function(e, layout)
                            sb:mousePress(e)
                        end),

                        focusLoss = async:callback(function(e, layout)
                            sb:focusLoss(e)
                        end),

                        mouseMove = async:callback(function(e, layout)
                            sb:mouseMove(e)
                        end),

                        mouseRelease = async:callback(function(e, layout)
                            sb:mouseRelease(e)

                            if e.button ~= 1 then return end

                            if sb.lastMovedDistance < 20 then
                                createEditor()
                            end
                        end),
                    },
                },
                {
                    type = ui.TYPE.Text,
                    props = uiUtils.props{
                        text = " "..posText,
                        textSize = config.data.ui.fontSize * 0.9,
                        size = util.vector2(sbSize.x - config.data.ui.fontSize, posTextHeight),
                        autoSize = false,
                        textColor = config.data.ui.defaultColor,
                        textShadow = false,
                        multiline = true,
                        wordWrap = true,

                    },
                }
            }
        }

        local height = textHeight + 2

        local layout = {
            type = ui.TYPE.Widget,
            props = uiUtils.props{
                size = util.vector2(sbSize.x, height + posTextHeight + 6),
            },
            content = ui.content{
                {
                    type = ui.TYPE.Image,
                    props = uiUtils.props{
                        resource = thinLineTexture,
                        tileH = true,
                        tileV = false,
                        size = util.vector2(0, 2),
                        relativeSize = util.vector2(1, 0),
                        anchor = util.vector2(0, 0),
                        relativePosition = util.vector2(0, 0),
                    },
                },
                {
                    type = ui.TYPE.Flex,
                    props = uiUtils.props{
                        horizontal = false,
                        position = util.vector2(0, 4),
                        size = util.vector2(sbSize.x, height),
                    },
                    userData = {},
                    events = {
                        mousePress = async:callback(function(e, layout)
                            sb:mousePress(e)
                        end),

                        focusLoss = async:callback(function(e, layout)
                            sb:focusLoss(e)

                            if textLay.props.textShadowColor then
                                textLay.props.textShadow = nil
                                textLay.props.textShadowColor = nil
                                posLay.content[2].props.textShadow = nil
                                posLay.content[2].props.textShadowColor = nil
                                menu:update()
                            end
                        end),

                        mouseMove = async:callback(function(e, layout)
                            sb:mouseMove(e)

                            if textLay.props.textShadowColor ~= config.data.ui.textShadowColor then
                                textLay.props.textShadow = true
                                textLay.props.textShadowColor = config.data.ui.textShadowColor
                                posLay.content[2].props.textShadow = true
                                posLay.content[2].props.textShadowColor = config.data.ui.textShadowColor
                                menu:update()
                            end
                        end),

                        mouseRelease = async:callback(function(e, layout)
                            sb:mouseRelease(e)

                            if e.button ~= 1 and e.button ~= 3 then return end

                            if sb.lastMovedDistance < 20 then

                                if e.button == 1 then
                                    if menu.mapWidget.cellId ~= dt.cellId then
                                        menu:updateMapWidgetCell(dt.cellId)
                                    end

                                    if menu.mapWidget:isInZoomInMode() and dt.onWorldMap then
                                        menu.mapWidget:setZoom(menu.mapWidget:getZoomModeThreshold() * 0.9)
                                    elseif not menu.mapWidget:isInZoomInMode() and not dt.onWorldMap then
                                        menu.mapWidget:setZoom(menu.mapWidget:getZoomModeThreshold() * 3)
                                    end

                                    menu.mapWidget:focusOnWorldPosition(dt.pos)
                                    menu.mapWidget:updateMarkers()

                                elseif e.button == 3 then
                                    createEditor()
                                end

                                menu:update()
                            end
                        end),
                    },
                    content = ui.content{
                        posLay,
                        textLay,
                    }
                }
            }
        }

        content:add(layout)
    end

    local widgetCellId = menu.mapWidget.cellId or commonData.exteriorMapId
    local playerExPos = playerPos.gexExteriorPos()

    local noteData = {}

    for cellId, _, dt in widgetData.getIterator() do
        local valid =  config.data.notes.listForAllCharacters or (dt.plName and dt.plName == targetName)

        if valid then
            local tags = ""
            local isEx = false

            if cellId == widgetCellId then
                tags = tags..":here:"
            end
            if cellId == commonData.exteriorMapId then
                tags = tags..":world:"
                isEx = true
            else
                tags = tags..":local:"
            end
            if dt.dHash then
                tags = tags..":door:"
            end

            table.insert(noteData, {dt, tags, isEx, commonData.distance2D(isEx and playerExPos or playerRef.position, dt.pos)})
        end
    end

    -- Sort first by location type (exterior/interior), then by distance to the player
    table.sort(noteData, function (a, b)
        if a[3] ~= b[3] then
            return a[3]
        end
        return a[4] > b[4]
    end)

    for _, data in ipairs(noteData) do
        add(data[1], data[2])
    end

    sb:calcContentHeight()
    sb:updateContent()

    this.lastListed = listedNotes
end


---@param menu AdvancedWorldMap.Menu.Map
---@param content Content
function  this.create(menu, content)
    -- Get the size of the map widget to set our window size
    local mapWidgetSize = menu.mapWidget:getSize()

    -- Don't show the notes menu if the map is too small
    if mapWidgetSize.y < config.data.ui.fontSize * 5 then return end

    local size = util.vector2(
        math.max(mapWidgetSize.x / 3, 250),
        mapWidgetSize.y
    )
    local searchBarFontSize = config.data.ui.fontSize * 1.25

    local scrollBoxContent = ui.content{}

    local scrollBoxSize = util.vector2(size.x, size.y - (searchBarFontSize + config.data.ui.fontSize * 4 + 8))

    local scrollBoxLayout = scrollBox{
        updateFunc = menu.update,
        contentHeight = 0,
        leftOffset = 4,
        size = scrollBoxSize,
        scrollAmount = config.data.ui.fontSize * 2,
        content = scrollBoxContent,
        autoOptimize = true,
        hideScrollBtns = true,
    }

    ---@type advancedWorldMap.ui.scrollBox
    local scrollBoxMeta = scrollBoxLayout.userData.scrollBoxMeta ---@diagnostic disable-line: need-check-nil

    local textFilter = ":here:"
    local inputText = ":here:"

    ---@type advancedWorldMap.ui.horizontalSelector
    local selectorMeta
    local playerName = NPC.record(playerRef.recordId).name or ""
    ---@type string?
    local targetName = not config.data.notes.listForAllCharacters and playerName or playerName

    fill(menu, scrollBoxMeta, textFilter, targetName)

    ---@type questGuider.ui.contextMenu.create.params.element[]
    local contextMenuBtns = {
        {type = 2, text = l10n("ListAllCharactersNotes"), callback = function (data, layout)
            config.setValue("notes.listForAllCharacters", true)
            selectorMeta:setText(1, l10n("ListAllCharactersNotes"))
            contextMenu.destroy()
            targetName = nil
            fill(menu, scrollBoxMeta, textFilter, targetName)
        end},
        {type = 0},
        {type = 2, text = l10n("YourNotes"), callback = function (data, layout)
            config.setValue("notes.listForAllCharacters", false)
            selectorMeta:setText(1, l10n("YourNotes"))
            contextMenu.destroy()
            targetName = nil
            fill(menu, scrollBoxMeta, textFilter, targetName)
        end},
    }

    ---@param tb questGuider.ui.contextMenu.create.params.element[]
    local function fillContextMenuBtns(tb)
        local separatorAdded = false
        local names = widgetData.getCharacterNames()
        table.sort(names)
        for _, name in ipairs(names) do
            if name ~= playerName then
                if not separatorAdded then
                    table.insert(tb, {type = 0})
                    separatorAdded = true
                end
                table.insert(tb, {type = 2, text = name, callback = function (data, layout)
                    config.setValue("notes.listForAllCharacters", false)
                    selectorMeta:setText(1, name)
                    contextMenu.destroy()
                    targetName = name
                    fill(menu, scrollBoxMeta, textFilter, targetName)
                end})
            end
        end
    end

    local characterSelectorButtons = {
        {
            text = config.data.notes.listForAllCharacters and l10n("ListAllCharactersNotes") or l10n("YourNotes"),
            checked = true,
            onClick = function (layout, e)
                local btns = tableLib.copy(contextMenuBtns)
                fillContextMenuBtns(btns)
                contextMenu.create{
                    position = e.position,
                    fontSize = config.data.ui.fontSize,
                    elements = btns,
                }
            end
        },
    }


    local characterSelector = selector{
        size = util.vector2(size.x, config.data.ui.fontSize * 2),
        update = menu.update,
        buttons = characterSelectorButtons,
    }
    selectorMeta = characterSelector.userData.meta

    local searchBarLayout
    searchBarLayout = {
        type = ui.TYPE.Widget,
        props = uiUtils.props{
            size = util.vector2(size.x, searchBarFontSize + 6),
        },
        content = ui.content {
            {
                type = ui.TYPE.TextEdit,
                props = uiUtils.props{
                    text = inputText,
                    anchor = util.vector2(0, 0.5),
                    size = util.vector2(size.x - 114, searchBarFontSize),
                    textAlignV = ui.ALIGNMENT.Center,
                    textSize = searchBarFontSize,
                    position = util.vector2(2, searchBarFontSize / 2 + 3),
                    textColor = config.data.ui.defaultColor,
                },
                events = {
                    textChanged = async:callback(function(text, layout)
                        inputText = text
                        textFilter = stringLib.utf8_lower(text)
                        layout.props.text = text
                    end),
                    keyRelease = async:callback(function(e, layout)
                        if e.code == input.KEY.Enter then
                            layout.props.text = inputText
                            fill(menu, scrollBoxMeta, textFilter)
                            menu:update()
                        end
                    end),
                    focusLoss = async:callback(function(_, layout)
                        layout.props.text = inputText
                    end),
                }
            },
            button{
                updateFunc = menu.update,
                text = l10n("Search"),
                size = util.vector2(100, config.data.ui.fontSize * 0.9),
                textSize = config.data.ui.fontSize * 0.9,
                anchor = util.vector2(1, 0.5),
                position = util.vector2(size.x - 2, searchBarFontSize / 2 + 3),
                event = function (layout)
                    fill(menu, scrollBoxMeta, textFilter, targetName)
                    menu:update()
                end
            },
            borders()
        }
    }

    local bottomLayout = {
        type = ui.TYPE.Widget,
        props = uiUtils.props{
            size = util.vector2(size.x, config.data.ui.fontSize * 2),
        },
        content = ui.content{
            {
                type = ui.TYPE.Image,
                props = uiUtils.props{
                    resource = thinLineTexture,
                    tileH = true,
                    tileV = false,
                    size = util.vector2(0, 2),
                    relativeSize = util.vector2(1, 0),
                    anchor = util.vector2(0, 0),
                    relativePosition = util.vector2(0, 0),
                },
            },
            button{
                updateFunc = menu.update,
                text = l10n("NotesRemoveListed"),
                textSize = config.data.ui.fontSize * 0.9,
                anchor = util.vector2(0.5, 0.5),
                relativePosition = util.vector2(0.5, 0.5),
                position = util.vector2(0, 2),
                event = function (layout)
                    for _, dt in pairs(this.lastListed or {}) do
                        removeNote(dt)
                        menu.mapWidget:updateMarkers()
                    end
                    widgetData.saveData()
                    widgetData.saveDoorData()
                    fill(menu, scrollBoxMeta, textFilter, targetName)
                    menu.mapWidget:updateMarkers()
                    menu:update()
                end
            },
        }
    }

    local windowLayout = {
        type = ui.TYPE.Widget,
        props = uiUtils.props{
            size = size,
        },
        userData = {

        },
        content = ui.content {
            {
                type = ui.TYPE.Image,
                props = uiUtils.props{
                    relativeSize = util.vector2(1, 1),
                    color = config.data.ui.backgroundColor,
                    resource = uiUtils.whiteTexture,
                },
            },
            {
                type = ui.TYPE.Flex,
                props = uiUtils.props{
                    horizontal = false,
                    size = size,
                },
                content = ui.content{
                    searchBarLayout,
                    {
                        type = ui.TYPE.Widget,
                        props = uiUtils.props{
                            size = util.vector2(size.x, config.data.ui.fontSize * 2),
                        },
                        content = ui.content{
                            characterSelector,
                        }
                    },
                    scrollBoxLayout,
                    bottomLayout,
                }
            },
            borders()
        }
    }

    this.update = function ()
        if menu:isWidgetActive("AdvancedWorldMap:Notes") then
            fill(menu, scrollBoxMeta, textFilter, targetName)
        end
    end


    content:add(windowLayout)
    return true
end


return this