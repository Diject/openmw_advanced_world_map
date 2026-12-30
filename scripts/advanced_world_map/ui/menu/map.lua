local async = require("openmw.async")
local ui = require("openmw.ui")
local util = require("openmw.util")
local core = require("openmw.core")
local playerRef = require("openmw.self")
local input = require("openmw.input")
local auxUi = require("openmw_aux.ui")
local I = require("openmw.interfaces")
local UI = I.UI
local gamepadControls = I.GamepadControls

local commonData = require("scripts.advanced_world_map.common")
local config = require("scripts.advanced_world_map.config.configLib")
local localStorage = require("scripts.advanced_world_map.storage.localStorage")
local getUniqueId = require("scripts.advanced_world_map.utils.uniqueId")

local realTimer = require("scripts.advanced_world_map.realTimer")
local uiUtils = require("scripts.advanced_world_map.ui.utils")
local tableLib = require("scripts.advanced_world_map.utils.table")
local log = require("scripts.advanced_world_map.utils.log")

local dataHandler = require("scripts.advanced_world_map.mapDataHandler")
local mapTextureHandler = require("scripts.advanced_world_map.mapTextureHandler")
local eventSys = require("scripts.advanced_world_map.eventSys")
local menuMode = require("scripts.advanced_world_map.ui.menuMode")
local menuHandler = require("scripts.advanced_world_map.menuHandler")
local keysModule = require("scripts.advanced_world_map.input.keys")
local hotkeyLayers = require("scripts.advanced_world_map.input.hotkeyLayers")
local cellHelper = require("scripts.advanced_world_map.helpers.cell")

local l10n = core.l10n(commonData.l10nKey)

local templates = require("scripts.advanced_world_map.ui.templates")
local interval = require("scripts.advanced_world_map.ui.interval")
local mapWidget = require("scripts.advanced_world_map.ui.mapWidget")
local borders = {require("scripts.advanced_world_map.ui.borders")()}
local thickBorders = {require("scripts.advanced_world_map.ui.bordersThick").borders()}
local headerParts = require("scripts.advanced_world_map.ui.headerParts")
local tooltip = require("scripts.advanced_world_map.ui.tooltip")
local checkBox = require("scripts.advanced_world_map.ui.checkBox")
local button = require("scripts.advanced_world_map.ui.button")
local resizerEvents = require("scripts.advanced_world_map.ui.resizerEvents")
local contextMenu = require("scripts.advanced_world_map.ui.menu.contextMenu")
local quickMenu = require("scripts.advanced_world_map.ui.menu.quickMenu")
local gamepadHotkeyInfoMenu = require("scripts.advanced_world_map.ui.menu.gamepadHotkeyInfo")
local cursors = require("scripts.advanced_world_map.ui.cursors")


local this = {}


this.cachedMapWidgetLayout = {}
this.cachedMapWidgetMetatable = {}

function this.clearMapWidgetCache()
    menuHandler.destroyAllExcept(commonData.firstInitMenuId)
    this.cachedMapWidgetLayout = {}
    for id, m in pairs(this.cachedMapWidgetMetatable) do
        m.invalid = true
        eventSys.triggerEvent(eventSys.EVENT.onMapDestroyed, {mapWidget = m})
        this.cachedMapWidgetMetatable[id] = nil
    end
end


---@param cell any
---@param positionMasks table<string|integer, integer>
function this.updateFog(cell, positionMasks)
    local cellId = not cell.isExterior and cell.id or commonData.exteriorMapId
    local mapWidg = this.cachedMapWidgetMetatable[cellId]
    if mapWidg then
        mapWidg:updateFog(positionMasks)
    end
end


---@type advancedWorldMap.ui.menu.map
this.activeMenuMeta = nil


local function getMeta()
    return this.activeMenuMeta
end

local mapBordersThin = auxUi.deepLayoutCopy(borders)
local mapBordersThick = auxUi.deepLayoutCopy(thickBorders)
local mapBorderLineThin = auxUi.deepLayoutCopy(borders[3])
local mapBorderLineThick = auxUi.deepLayoutCopy(thickBorders[3])

local function setBorderParams(i, userData, cursor)
    mapBordersThick[i].userData = userData
    mapBordersThick[i].props.cursor = cursor
    mapBordersThin[i].userData = userData
    mapBordersThin[i].props.cursor = cursor
end

setBorderParams(1, {getMeta = getMeta, left = true}, cursors.moveHorizontal)
setBorderParams(2, {getMeta = getMeta, right = true}, cursors.moveHorizontal)
setBorderParams(3, {getMeta = getMeta, top = true}, cursors.moveVertical)
setBorderParams(4, {getMeta = getMeta, bottom = true}, cursors.moveVertical)
setBorderParams(5, {getMeta = getMeta, top = true, left = true}, cursors.moveDiagonal45)
setBorderParams(6, {getMeta = getMeta, top = true, right = true}, cursors.moveDiagonal135)
setBorderParams(7, {getMeta = getMeta, bottom = true, left = true}, cursors.moveDiagonal135)
setBorderParams(8, {getMeta = getMeta, bottom = true, right = true}, cursors.moveDiagonal45)

for _, lay in ipairs(mapBordersThin) do
    lay.events = resizerEvents
    lay.name = tostring(getUniqueId())
end
for _, lay in ipairs(mapBordersThick) do
    lay.events = resizerEvents
    lay.name = tostring(getUniqueId())
end
mapBorderLineThin.name = tostring(getUniqueId())
mapBorderLineThick.name = tostring(getUniqueId())


local function getPinnedOption()
    return localStorage.data[commonData.pinnedStateFieldId]
end

local function getOverlayOption()
    return localStorage.data[commonData.overlayStateFieldId]
end


---@class advancedWorldMap.ui.menu.map
local menuMeta = {}
menuMeta.__index = menuMeta

menuMeta.menu = nil


local function openWidget(self, widgetData)
    if not widgetData or not widgetData.params.onOpen then return end
    widgetData.params.onOpen(self, self.widgetWindowLayout.content)
    eventSys.triggerEvent(eventSys.EVENT.onWidgetOpened, {menu = self, widgetId = widgetData.params.id, content = self.widgetWindowLayout.content})
end

local function closeWidget(self, widgetData)
    if not widgetData or not widgetData.params.onClose then return end
    widgetData.params.onClose(self)
    eventSys.triggerEvent(eventSys.EVENT.onWidgetClosed, {menu = self, widgetId = widgetData.params.id})

    -- If Quest Guider doesn't use the new header color, force it to use it
    if widgetData.params.id == "QuestGuider:Widget" then
        local layout = widgetData.layout
        if layout and layout.props and layout.props.color == config.data.ui.defaultColor then
            layout.props.color = config.data.ui.normalColor
        end
    end
end

---@return boolean
function menuMeta:openWidget(id)
    local widget = self.widgets[id]
    if not widget then return false end

    if self.activeWidgetId == id then
        closeWidget(self, widget)
        self.widgetWindowLayout.content = ui.content{}
        self.activeWidgetId = nil
        self:updateMapWidgetWidth()
    else
        if self.activeWidgetId then
            local widgetData = self.widgets[self.activeWidgetId]
            closeWidget(self, widgetData)
            self.widgetWindowLayout.content = ui.content{}
            self.activeWidgetId = nil
            self:updateMapWidgetWidth()
        end

        openWidget(self, widget)
        self.activeWidgetId = id
    end

    self:updateMapWidgetWidth()
    self.mapWidget:updateMarkers()
    return true
end


function menuMeta:closeActiveWidget()
    if not self.activeWidgetId then return end

    local widgetData = self.widgets[self.activeWidgetId]
    closeWidget(self, widgetData)
    self.widgetWindowLayout.content = ui.content{}
    self.activeWidgetId = nil

    self:updateMapWidgetWidth()
end


---@class advancedWorldMap.ui.menu.addHeaderElement.params
---@field id string
---@field layout table
---@field onOpen fun(menu, content)?
---@field onClose fun(menu)?
---@field onClick fun(menu, event)?
---@field priority number?
---@field showWhenMenuInactive boolean?

---@param params advancedWorldMap.ui.menu.addHeaderElement.params
function menuMeta:addWidget(params)
    if not params or not params.id or not params.layout then return end
    params.priority = params.priority or 0

    local origEvents = tableLib.copy(params.layout.events or {})

    params.layout.name = tostring(params.id)
    params.layout.userData = params.layout.userData or {}
    params.layout.userData[commonData.widgetPriorityField] = params.priority

    params.layout.props = params.layout.props or {}
    params.layout.props.anchor = util.vector2(0.5, 0.5)

    local pressed = false

    params.layout.events = params.layout.events or {}

    params.layout.events.focusLoss = async:callback(function(e, layout)
        pressed = false

        self.headerLayout.events.focusLoss(e, self.headerLayout)

        if origEvents.focusLoss then origEvents.focusLoss(e, layout) end
    end)

    params.layout.events.mousePress = async:callback(function(e, layout)
        if e.button == 1 then
            pressed = true
        end

        self.headerLayout.events.mousePress(e, self.headerLayout)

        if origEvents.mousePress then origEvents.mousePress(e, layout) end
    end)

    params.layout.events.mouseRelease = async:callback(function(e, layout)
        if pressed and self.headerMovedDistance <= 20 then
            if params.onClick then
                params.onClick(self, e)
            end
            if (params.onOpen or params.onClose) then
                self:openWidget(params.id)
                self:update()
            end
        end
        if e.button == 1 then
            pressed = false
        end

        self.headerLayout.events.mouseRelease(e, self.headerLayout)

        if origEvents.mouseRelease then origEvents.mouseRelease(e, layout) end
    end)

    params.layout.events.mouseMove = async:callback(function(e, layout)
        self.headerLayout.events.mouseMove(e, self.headerLayout)

        if origEvents.mouseMove then origEvents.mouseMove(e, layout) end
    end)


    -- If Quest Guider doesn't use the new header color, force it to use it
    if params.id == "QuestGuider:Widget" then
        local layout = params.layout
        if layout and layout.props and layout.props.color == config.data.ui.defaultColor then
            layout.props.color = config.data.ui.normalColor
        end
    end


    self.widgets[params.id] = {layout = params.layout, params = params}

    local function addWidget(content)
        uiUtils.removeFromContent(content, params.id)

        local index = #content + 1
        for i, el in ipairs(content) do
            local elPriority = el.userData and el.userData[commonData.widgetPriorityField]
            if elPriority then
                if params.priority > elPriority then
                    index = i - 1
                    break
                end
            end
        end

        content:insert(index, params.layout)
        if index ~= 1 then
            content:insert(index, {
                name = tostring(getUniqueId()),
                props = uiUtils.props{
                    size = util.vector2(self.params.fontSize * 0.45, 0),
                },
                userData = {
                    __parent = params.layout
                }
            })
        end
    end

    local activeHeaderContent = self.useDefaultHeader and self.widgetActiveHeaderLayout.content[1].content or
        self.widgetActiveHeaderLayout.content
    addWidget(activeHeaderContent)

    if params.showWhenMenuInactive then
        addWidget(self.widgetInactiveHeaderLayout.content[1].content)
    end
end


---@return boolean
function menuMeta:removeWidget(id)
    local widgetData = self.widgets[id]
    if not widgetData or not widgetData.layout then return false end

    local function removeFromContent(content)
        local found = true
        while found do
            found = false
            for i, lay in ipairs(content) do
                if lay == widgetData.layout or lay.userData and lay.userData.__parent == widgetData.layout then
                    if lay.name then
                        uiUtils.removeFromContent(content, lay.name)
                    end
                    found = true
                    break
                end
            end
        end
    end

    local activeHeaderContent = self.useDefaultHeader and self.widgetActiveHeaderLayout.content[1].content or
        self.widgetActiveHeaderLayout.content

    removeFromContent(activeHeaderContent)
    removeFromContent(self.widgetInactiveHeaderLayout.content[1].content)
    self.widgets[id] = nil

    return true
end


function menuMeta:isWidgetActive(id)
    return self.activeWidgetId == id
end


function menuMeta:hasActiveWidget()
    return self.activeWidgetId ~= nil
end


function menuMeta:createQuickMenu()
    quickMenu.create(self)
end

function menuMeta:closeQuickMenu()
    quickMenu.destroy()
end

function menuMeta:isQuickMenuExists()
    return quickMenu.isExists()
end


local function toggleQuickMenu()
    if not menuMode.isMenuInteractive() or not this.activeMenuMeta or not this.activeMenuMeta:isVisible() then return end

    if not quickMenu.isExists() then
        quickMenu.create(this.activeMenuMeta)
    else
        quickMenu.destroy()
    end
end


local function setupMapwidgetMousePos(widget)
    local getCursorPos = ui.getCursorPosition
    if getCursorPos then
        local pos = getCursorPos()
        local size = widget:getSize()
        local scrPos = widget.screenPosition
        local inFocus = pos.x >= scrPos.x and pos.x <= scrPos.x + size.x and
            pos.y >= scrPos.y and pos.y <= scrPos.y + size.y
        widget.layout.userData.inFocus = inFocus
        if inFocus then
            widget.layout.userData.mousePos = pos
            widget.layout.userData.mainMouseOffset = util.vector2(math.floor(pos.x - scrPos.x), math.floor(pos.y - scrPos.y))
        end
    end
end


---@param cellId string?
---@return table? layout
---@return advancedWorldMap.ui.mapWidgetMeta? meta
---@return boolean? isNew
function menuMeta:getMapWidgetForCell(cellId)
    local cellKeyId = cellId or commonData.exteriorMapId

    local isNew = false
    if not this.cachedMapWidgetLayout[cellKeyId] then
        this.cachedMapWidgetLayout[cellKeyId], this.cachedMapWidgetMetatable[cellKeyId] = mapWidget.new{
            updateFunc = self.update,
            size = util.vector2(self.mainSize.x - self.borderSize * 2, self.mainSize.y - self.borderSize * 2),
            position = localStorage.data[commonData.lastMapPosFieldId] or util.vector2(0, 0),
            cellId = cellId,
            screenPosition = self.screenPosition + util.vector2(self:getWidgetWindowWidth() + self.borderSize,
                self.headerFullHeight + self.borderSize),
            zoom = cellId and (localStorage.data[commonData.localMapZoomFieldId] or 8) or (localStorage.data[commonData.worldMapZoomFieldId] or 1),
        }
        isNew = true
    end

    local meta = this.cachedMapWidgetMetatable[cellKeyId]
    if meta then
        meta.screenPosition = self.screenPosition + util.vector2(self:getWidgetWindowWidth(), self.headerFullHeight)
    end

    setupMapwidgetMousePos(meta)

    return this.cachedMapWidgetLayout[cellKeyId], meta, isNew
end


---@return advancedWorldMap.ui.mapWidgetMeta?
function menuMeta:getCachedMapWidget(cellId)
    local cellKeyId = cellId or commonData.exteriorMapId
    return this.cachedMapWidgetMetatable[cellKeyId]
end


function menuMeta:iterateCachedMapWidgets(func)
    for cellId, meta in pairs(this.cachedMapWidgetMetatable) do
        func(cellId ~= commonData.exteriorMapId and cellId or nil, meta)
    end
end


function menuMeta:saveMinimapModeParams()
    if not self.menu or not self.menu.layout then return false end

    local screenSize = uiUtils.getScaledScreenSize()
    local size = self.mainSize
    local relPos = self.menu.layout.props.relativePosition
    config.setValue("main.minimap.relativeSize.x", size.x / screenSize.x)
    config.setValue("main.minimap.relativeSize.y", size.y / screenSize.y)
    config.setValue("main.minimap.relativePosition.x", relPos.x)
    config.setValue("main.minimap.relativePosition.y", relPos.y)

    return true
end


function menuMeta:setMinimapModeParams(relPos, relSize)
    if config.data.main.minimap.enabled or config.data.main.overrideDefault then
        relPos = relPos or config.data.main.minimap.relativePosition
        relSize = relSize or config.data.main.minimap.relativeSize

        local screenSize = uiUtils.getScaledScreenSize()
        local minimapModeSize = util.vector2(relSize.x, relSize.y):emul(screenSize)
        self:setMapWidgetSize(minimapModeSize - util.vector2(self.borderSize * 2, self.borderSize * 2))

        self.layout.props.relativePosition = util.vector2(relPos.x, relPos.y)

        self.isInMinimapMode = true
    end
end


function menuMeta:setOverlayModeParams(relPos, relSize)
    relPos = relPos or config.data.main.overlay.relativePosition
    relSize = relSize or config.data.main.overlay.relativeSize

    local screenSize = uiUtils.getScaledScreenSize()
    local overlayModeSize = util.vector2(relSize.x, relSize.y):emul(screenSize)
    self:setMapWidgetSize(overlayModeSize - util.vector2(self.borderSize * 2, self.borderSize * 2))

    self.layout.props.relativePosition = util.vector2(relPos.x, relPos.y)

    self.isInMinimapMode = true
end


function menuMeta:saveOverlayModeParams()
    if not self.menu or not self.menu.layout then return false end

    local screenSize = uiUtils.getScaledScreenSize()
    local size = self.mainSize
    local relPos = self.menu.layout.props.relativePosition
    config.setValue("main.overlay.relativeSize.x", size.x / screenSize.x)
    config.setValue("main.overlay.relativeSize.y", size.y / screenSize.y)
    config.setValue("main.overlay.relativePosition.x", relPos.x)
    config.setValue("main.overlay.relativePosition.y", relPos.y)

    return true
end


local function controllerYCallback()
    local self = this.activeMenuMeta
    if not self or not self.menu or not self.menu.layout or not self.mapWidget then return end
    if not menuMode.isMenuInteractive() or not self.mapWidget:isInFocus() or not self:isVisible() then return end

    if self.mapWidget:hasRightMouseMenu() then
        self.mapWidget:closeRightMouseMenu()
    else
        self.mapWidget:openRightMouseMenu()
    end
end

local function historyBackCallback()
    if not this.activeMenuMeta or not menuMode.isMenuInteractive() or not this.activeMenuMeta:isVisible() then return end
    this.activeMenuMeta:moveHistory(-1)
end

local function hostoryForvardCallback()
    if not this.activeMenuMeta or not menuMode.isMenuInteractive() or not this.activeMenuMeta:isVisible() then return end
    this.activeMenuMeta:moveHistory(1)
end

local function registerHotkeys()
    I.DijectKeyBindings.action.register(commonData.contextMenuKeyId, controllerYCallback)
    if I.DijectKeyBindings.getActionKey(commonData.contextMenuKeyId) == config.default.input.contextMenuHotkey then
        if config.data.main.overrideDefault then
            I.DijectKeyBindings.keybind.register("MMB", controllerYCallback, 100)
        end
        I.DijectKeyBindings.keybind.register("RMB", controllerYCallback, 100)
    end
    I.DijectKeyBindings.action.register(commonData.quickMenuKeyId, toggleQuickMenu)
    I.DijectKeyBindings.action.register(commonData.moveHistoryBackKeyId, historyBackCallback)
    I.DijectKeyBindings.action.register(commonData.moveHistoryForwardKeyId, hostoryForvardCallback)
end

local function unregisterHotkeys()
    I.DijectKeyBindings.action.unregister(commonData.contextMenuKeyId, controllerYCallback)
    I.DijectKeyBindings.keybind.unregister("RMB", controllerYCallback)
    I.DijectKeyBindings.keybind.unregister("MMB", controllerYCallback)
    I.DijectKeyBindings.action.unregister(commonData.quickMenuKeyId, toggleQuickMenu)
    I.DijectKeyBindings.action.unregister(commonData.moveHistoryBackKeyId, historyBackCallback)
    I.DijectKeyBindings.action.unregister(commonData.moveHistoryForwardKeyId, hostoryForvardCallback)
end


---@param self advancedWorldMap.ui.menu.map
local function initOverlay(self)
    if getOverlayOption() then
        self.layout.props.visible = menuMode.isMenuInteractive()
        self:update()
        if self.centerOnPlayer then
            self.mapWidget:updatePlayerMarker(true, true)
        end
    end
end

---@param cellId string?
---@return boolean changed
function menuMeta:updateMapWidgetCell(cellId, skipHistory)
    if cellId == commonData.exteriorMapId or cellId and cellId:find(commonData.exteriorCellLabel) then cellId = nil end
    if self.mapWidget and self.mapWidget.cellId == cellId then return false end

    local lay, meta, isNew = self:getMapWidgetForCell(cellId)
    if not lay or not meta then return false end

    tooltip.destroyLast()

    if self.mapWidget then
        eventSys.triggerEvent(eventSys.EVENT.onMapClosed, {menu = self, mapWidget = self.mapWidget, cellId = self.mapWidget.cellId})
        self.mapWidget:closeRightMouseMenu()
    end
    self:closeQuickMenu()

    lay.props.position = util.vector2(self.borderSize + self:getWidgetWindowWidth(), self.borderSize)
    self.mainLayout.content[1].content["mapWidget"] = lay
    meta:setLayoutPosition(util.vector2(self:getWidgetWindowWidth() + self.borderSize, self.borderSize))

    self.mapWidget = meta

    self.mapWidget:setUpdateFunction(self.update)
    self:updateMapWidgetWidth()

    initOverlay(self)
    self.mapWidget:setInActiveMode(menuMode.isMenuInteractive(), getOverlayOption())

    self.mapWidget:updatePlayerMarker(not skipHistory and self.centerOnPlayer, true)

    if not isNew then
        if cellId then
            meta:setZoom(localStorage.data[commonData.localMapZoomFieldId] or 8, nil, true, true)
        else
            meta:setZoom(localStorage.data[commonData.worldMapZoomFieldId] or 1, nil , true, true)
        end
    else
        self.mapWidget:updateMarkers()
    end

    if keysModule.isGamepad then
        self.mapWidget:centerMousePos()
        self.mapWidget:focusOn()
    end

    local currentHistoryCellId = self.history.list[self.history.index]
    if not skipHistory and (not currentHistoryCellId or currentHistoryCellId ~= (cellId or commonData.exteriorMapId)) then
        self.history.index = self.history.index + 1
        self.history.list[self.history.index] = cellId or commonData.exteriorMapId
        for i = #self.history.list, self.history.index + 1, -1 do
            self.history.list[i] = nil
        end
    end

    if isNew then
        eventSys.triggerEvent(eventSys.EVENT.onMapInitialized, {menu = self, mapWidget = meta, cellId = cellId})
    end

    eventSys.triggerEvent(eventSys.EVENT.onMapShown, {menu = self, mapWidget = meta, cellId = cellId, isNew = isNew and true or false})

    return true
end


function menuMeta:setMapWidgetSize(newSize)
    self.mapWidget:setSize(newSize)
    local yOffset = self.useDefaultHeader and not self.isInActiveMode and not self.isInMinimapMode and
        (config.data.ui.thickBorders and 4 or 2) or 0
    self.mainLayout.props.size = util.vector2(self:getWidgetWindowWidth() + newSize.x + self.borderSize * 2,
        newSize.y + self.borderSize * 2 - yOffset)
    self.mainSize = self.mainLayout.props.size

    self.headerLayout.props.size = util.vector2(self.mainLayout.props.size.x, self.headerFullHeight)

    local size = util.vector2(self.mainSize.x, self.mainSize.y + self.headerFullHeight)
    self.layout.props.size = size
    self.size = size

    if self.useDefaultHeader then
        self.headerLayout.content[1].props.size = util.vector2(self.size.x - self.borderSize * 2,
            self.headerFullHeight - self.borderSize)
    end

    self.mainLayout.content[1].props.size = self.mainSize
    self.mapWidget:setLayoutPosition(util.vector2(self:getWidgetWindowWidth() + self.borderSize, self.borderSize))

    return size
end


function menuMeta:setBorders(thick, coverHeader)
    local content = self.mainLayout.content
    local contentCount = #content
    for i = contentCount, contentCount - 7, -1 do
        local el = uiUtils.getFromContent(content, i)
        if el and el.name then
            uiUtils.removeFromContent(content, el.name)
        end
    end

    self.borderSize = thick and 4 or 2
    local headerOffset = coverHeader and self.borderSize or 0
    local headerFullHeight = self.headerHeight + 2 + headerOffset
    self.mainSize = util.vector2(self.size.x, self.size.y - headerFullHeight)

    if self.useDefaultHeader then
        local height = headerFullHeight - self.borderSize
        local headerSize = self.headerLayout.props.size
        self.headerLayout.content[1].props.size = util.vector2(headerSize.x - self.borderSize * 2, height)
        self.headerRightPart.props.size = util.vector2(2, height)
        self.headerLeftPart.props.size = util.vector2(2, height)
    end

    local xOffset = self.useDefaultHeader and self.params.fontSize / 2 or 2

    self.headerRightBtnBlock.props.position = util.vector2(-self.closeBtnXOffset, self.headerOffset * 0.5)
    self.widgetActiveHeaderLayout.props.position = util.vector2(self.borderSize + xOffset, self.headerOffset * 0.5)
    self.mainLayout.props.position = util.vector2(0, headerFullHeight)

    local headerContent = self.headerLayout.content
    local headerContentCount = #headerContent
    if headerContentCount == 8 then
        for i = headerContentCount, headerContentCount - 4, -1 do
            local el = uiUtils.getFromContent(headerContent, i)
            if el and el.name then
                uiUtils.removeFromContent(headerContent, el.name)
            end
        end
    end

    local mapBorders = thick and mapBordersThick or mapBordersThin

    if coverHeader then
        for i = 1, 3 do
            self.headerLayout.content:add(mapBorders[i])
        end
        self.headerLayout.content:add(mapBorders[5])
        self.headerLayout.content:add(mapBorders[6])
    end

    self:updateMapWidgetWidth()

    for i, b in ipairs(mapBorders) do
        if i == 3 and self.useDefaultHeader then
            content:add(thick and mapBorderLineThick or mapBorderLineThin)
        else
            content:add(b)
        end
    end
end


function menuMeta:updateHeaderPosition(isBottom)
    if isBottom then
        self.mainLayout.props.position = util.vector2(0, 0)
        self.headerLayout.props.position = util.vector2(0, self.mainLayout.props.size.y - (self.useDefaultHeader and self.borderSize or 0))
    else
        self.mainLayout.props.position = util.vector2(0, self.headerFullHeight)
        self.headerLayout.props.position = util.vector2(0, 0)
    end
end


---@param visible boolean? nil - auto
function menuMeta:updateCloseBtnState(visible)
    uiUtils.removeFromContent(self.headerRightBtnBlock.content, commonData.headerCloseBtnLayoutName)
    uiUtils.removeFromContent(self.headerRightBtnBlock.content, commonData.headerCloseBtnIntervalLayoutName)

    if config.data.main.overrideDefault and config.data.main.preserveCloseBtn then
        visible = true
    elseif visible == nil then
        visible = not self.isInCharacterMenuMode
    end

    if visible then
        self.headerRightBtnBlock.content:add{
            name = commonData.headerCloseBtnIntervalLayoutName,
            props = uiUtils.props{
                size = util.vector2(self.params.fontSize * 0.5, self.headerHeight)
            }
        }
        self.headerRightBtnBlock.content:add(self.closeBtnLayout)
    end
end


---@param params {visible : boolean?, fullMode : boolean?, skipStateUpdate : boolean?, init : boolean?}?
---@return boolean
function menuMeta:updateInteractiveElements(params)
    tooltip.destroyLast()
    params = params or {}
    local shouldUpdate = false
    local layout = self.layout
    if (not self.menu or not self.menu.layout) and not params.init then return shouldUpdate end

    if params.visible == nil then
        self:externalDeactivate()
    end

    if self.minimapSetupMode or self.overlaySetupMode then
        menuHandler.destroyMenu(commonData.mapMenuId)
        return false
    end

    local isMenuMode = menuMode.isMenuInteractive()
    local lastUIMode = UI.getMode()

    if not isMenuMode and self.isCreatedExternally then
        menuHandler.destroyMenu(commonData.mapMenuId)
        return false
    end

    if not params.skipStateUpdate then
        if self.lastMenuMode == isMenuMode and self.lastUiMode == lastUIMode then
            return shouldUpdate
        else
            self.lastMenuMode = isMenuMode
            self.lastUiMode = lastUIMode
        end
    end

    local function updatePlayerMarkerLayer()
        if mapWidget.playerMarkerMenu and mapWidget.playerMarkerMenu.layout then
            mapWidget.playerMarkerMenu.layout.props.visible = layout.props.visible
            mapWidget.playerMarkerMenu:update()
        end
        if mapWidget.overlayMenu and mapWidget.overlayMenu.layout then
            mapWidget.overlayMenu.layout.props.visible = layout.props.visible
            mapWidget.overlayMenu:update()
        end
    end

    if params.visible == nil then
        if isMenuMode and (lastUIMode ~= "Journal" and lastUIMode ~= "Interface" or (lastUIMode == "Journal" and not menuMode.isActivated()) or
                (config.data.main.minimap.enabled and not config.data.main.overrideDefault and not menuMode.isActivated())) then
            shouldUpdate = layout.props.visible ~= false or shouldUpdate
            layout.props.visible = false
            updatePlayerMarkerLayer()
            return shouldUpdate
        else
            layout.props.visible = true
        end
    else
        layout.props.visible = params.visible
    end
    self._isVisibilityInitialized = true
    updatePlayerMarkerLayer()

    local header = self.headerLayout
    local shouldUpdateMarkers = false

    if params.fullMode == true or isMenuMode and params.fullMode == nil then
        self._becameActiveTimestamp = core.getRealTime()

        self.isInMinimapMode = false
        self.isInActiveMode = true

        header.props.visible = true
        header.content[1].props.alpha = config.data.ui.headerBackgroundAlpha / 100
        header.content[2] = self.widgetActiveHeaderLayout
        self.mainBackground.props.size = nil
        self.mainLayout.content[2].props.visible = true
        self:setBorders(config.data.ui.thickBorders, self.useDefaultHeader)
        self:updateHeaderPosition()
        setupMapwidgetMousePos(self.mapWidget)

        self.isInCharacterMenuMode = config.data.main.overrideDefault and I.UI.getMode() == "Interface"
        self.layout.layer = "Windows"

        self:updateCloseBtnState()
        hotkeyLayers.unregister(commonData.hotkeyLayerBlank)
        hotkeyLayers.unregister(commonData.hotkeyLayerBlankMain)
        gamepadHotkeyInfoMenu.create()

        local defaultMainSize = self.isInCharacterMenuMode and self.characterMenuMainSize or self.defaultMainSize

        if self.mainSize.x ~= defaultMainSize.x or self.mainSize.y ~= defaultMainSize.y then
            local mapCenter = self.mapWidget:getWorldPositionOfVisibleCenter()
            self:setMapWidgetSize(defaultMainSize - util.vector2(self.borderSize * 2, self.borderSize * 2))
            local pos = self.isInCharacterMenuMode and config.data.main.charMenu.relativePosition or config.data.main.relativePosition
            self.menu.layout.props.relativePosition = self.isInCharacterMenuMode and util.vector2(pos.x, pos.y) or util.vector2(pos.x / 100, pos.y / 100)
            self.mapWidget:focusOnWorldPosition(mapCenter)
            self.mapWidget:updateMarkers(true)
        end

        localStorage.data[commonData.inMinimapModeKeyId] = false
    else
        if not getPinnedOption() then
            menuHandler.destroyMenu(commonData.mapMenuId)
            return shouldUpdate
        end

        self.isInCharacterMenuMode = false
        self.isInActiveMode = false

        header.content[1].props.alpha = 0
        header.content[2] = self.widgetInactiveHeaderLayout
        self.mainBackground.props.size = util.vector2(0, -self.headerFullHeight)
        self.mainLayout.content[2].props.visible = false
        self:setBorders(false, false)

        if not params.init and #self.widgetInactiveHeaderLayout.content[1].content == 0 then
            header.props.visible = false
        end
        if self.mapWidget then
            self.mapWidget:closeRightMouseMenu()
        end
        self:closeQuickMenu()
        self:closeActiveWidget()
        gamepadHotkeyInfoMenu.destroy()
        hotkeyLayers.register{id = commonData.hotkeyLayerBlank, priority = 10000}
        hotkeyLayers.register{id = commonData.hotkeyLayerBlankMain, group = "main", priority = 10000}

        self.layout.layer = commonData.HUDLayer

        if config.data.main.minimap.enabled or config.data.main.overrideDefault then
            local relSize, relPos
            if not config.data.main.minimap.enabled then
                local cfg = config.data.main.charMenu
                local screenSize = uiUtils.getScaledScreenSize()
                relPos = cfg.relativePosition
                relSize = {
                    x = cfg.relativeSize.x,
                    y = cfg.relativeSize.y - self.headerFullHeight / screenSize.y
                }
            end
            local mapCenter = self.mapWidget:getWorldPositionOfVisibleCenter()
            self:setMinimapModeParams(relPos, relSize)
            if self.centerOnPlayer and not (not self.mapWidget.cellId and playerRef.cell.isExterior or
                    self.mapWidget.cellId == playerRef.cell.id) then
                self:updateMapWidgetCell(playerRef.cell.id)
                self.mapWidget:focusOnWorldPosition(playerRef.position)
            else
                self.mapWidget:focusOnWorldPosition(mapCenter)
            end

            shouldUpdateMarkers = true

            localStorage.data[commonData.inMinimapModeKeyId] = true
        end

        self:updateHeaderPosition(config.data.main.minimap.bottomHeader)
    end
    self:updateMapWidgetWidth()
    header.content[3].props.visible = isMenuMode

    initOverlay(self)
    self.mapWidget:setInActiveMode(isMenuMode, getOverlayOption())
    self.mapWidget:updatePlayerMarker(self.centerOnPlayer)

    if shouldUpdateMarkers then
        self.mapWidget:updateMarkers(true)
    end

    return true
end


---@return boolean
function menuMeta:isVisible()
    return self.menu and self.menu.layout and self.menu.layout.props.visible or false
end


---@return boolean
function menuMeta:isActiveMode()
    return self.isInActiveMode
end


function menuMeta:externalActivate()
    if self.isActivatedExternally then return end

    local layout = self.menu.layout
    if not layout then return end

    self.isActivatedExternally = true
    self.internal = {
        visibility = layout.props.visible,
        isInMinimapMode = self.isInMinimapMode,
        wasMenuModeActive = menuMode.isActivated(),
        mapWidgetCellId = self.mapWidget and self.mapWidget.cellId,
    }

    self:updateInteractiveElements{
        fullMode = true,
        skipStateUpdate = true,
        visible = true,
    }
    self:update()
end


function menuMeta:externalDeactivate()
    if not self.isActivatedExternally or not self.internal then return end

    self.isActivatedExternally = false
    local visible = self.internal.visibility
    local isInMinimapMode = self.internal.isInMinimapMode
    local wasMenuModeActive = self.internal.wasMenuModeActive
    local mapWidgetCellId = self.internal.mapWidgetCellId
    self.internal = nil

    self:updateInteractiveElements{
        visible = visible,
        fullMode = not isInMinimapMode,
        skipStateUpdate = true,
    }

    self:closeActiveWidget()

    if self.mapWidget and self.mapWidget.cellId ~= mapWidgetCellId then
        self:updateMapWidgetCell(mapWidgetCellId, true)
    end

    if isInMinimapMode and wasMenuModeActive and menuMode.isActivated() then
        menuMode.deactivate()
    end

    self:update()

    return isInMinimapMode
end


function menuMeta:requestUpdate()
    self._requestedUpdate = true
end


function menuMeta:getHeaderHeight()
    return self.headerHeight
end


function menuMeta:close()
    tooltip.destroyLast()
    mapWidget.destroyPlayerMarkerMenu()
    menuHandler.destroyMenu(commonData.messageBoxMenuId)
    menuHandler.destroyMenu(commonData.noteEditorMenuId)
    if not self.menu then return end

    if self.isActivatedExternally then
        self:externalDeactivate()
        initOverlay(self)
        self.mapWidget:setInActiveMode(menuMode.isMenuInteractive(), getOverlayOption())
        return true
    end

    if self.params.onClose then self.params.onClose() end

    self:closeActiveWidget()

    if self.mapWidget then
        self.mapWidget:closeRightMouseMenu()
        eventSys.triggerEvent(eventSys.EVENT.onMapClosed, {menu = self, mapWidget = self.mapWidget, cellId = self.mapWidget.cellId})
    end
    self:closeQuickMenu()
    gamepadHotkeyInfoMenu.destroy()
    hotkeyLayers.unregister(commonData.hotkeyLayerMainMenu)
    hotkeyLayers.unregister(commonData.hotkeyLayerBlank)
    hotkeyLayers.unregister(commonData.hotkeyLayerBlankMain)

    if config.data.main.clearCacheOnClose then
        for id, _ in pairs(this.cachedMapWidgetLayout) do
            if id ~= commonData.exteriorMapId then
                this.cachedMapWidgetLayout[id] = nil
            end
        end
        for id, m in pairs(this.cachedMapWidgetMetatable) do
            if id ~= commonData.exteriorMapId then
                m.invalid = true
                eventSys.triggerEvent(eventSys.EVENT.onMapDestroyed, {mapWidget = m})
                this.cachedMapWidgetMetatable[id] = nil
            end
        end
    end
    mapTextureHandler.clearInteriorTextureCache()
    mapTextureHandler.clearWorldMapTextureCache()

    if self.minimapSetupMode then
        self.minimapSetupMode = false
        self:saveMinimapModeParams()
    elseif self.overlaySetupMode then
        self.overlaySetupMode = false
        self:saveOverlayModeParams()
    end

    eventSys.triggerEvent(eventSys.EVENT.onMenuClosed, {menu = self})
    this.activeMenuMeta = nil

    local co = coroutine.create(function ()
        self.menu:destroy()
    end)
    coroutine.resume(co)
end


---@class advencedWorldMap.ui.menu.map.create.params
---@field relativePosition any?
---@field relativeSize any?
---@field fontSize number?
---@field isCreatedExternally boolean?
---@field hideCloseBtn boolean?
---@field inCharacterMenu boolean?
---@field onClose function?


---@param params advencedWorldMap.ui.menu.map.create.params
---@return advancedWorldMap.ui.menu.map
function this.create(params)
    if not params then params = {} end

    if getPinnedOption() == nil then
        localStorage.data[commonData.pinnedStateFieldId] = not config.data.main.fastClose
        localStorage.data[commonData.overlayStateFieldId] = false
    end

    if config.data.main.minimap.enabled and config.data.message.minimapFeatureInfoShown < 2 then
        config.setValue("message.minimapFeatureInfoShown", 2)
    end

    ---@class advancedWorldMap.ui.menu.map
    local meta = setmetatable({}, menuMeta)

    meta.params = params

    meta.userData = {}

    meta._becameActiveTimestamp = core.getRealTime()

    meta.isActivatedExternally = false
    meta.isCreatedExternally = params.isCreatedExternally or false

    meta.isInMinimapMode = false
    meta.isInActiveMode = true

    if not params.fontSize then params.fontSize = config.data.ui.fontSize end
    if not params.relativeSize then
        params.relativeSize = util.vector2(config.data.main.relativeSize.x / 100, config.data.main.relativeSize.y / 100)
    end
    if not params.relativePosition then
        params.relativePosition = util.vector2(config.data.main.relativePosition.x / 100, config.data.main.relativePosition.y / 100)
    end

    local screenSize = uiUtils.getScaledScreenSize()
    meta.screenSize = screenSize
    meta.size = screenSize:emul(params.relativeSize)

    meta.screenPosition = params.relativePosition:emul(screenSize)

    meta.useDefaultHeader = config.data.ui.coverHeader

    local headerHeight = config.data.ui.headerSize
    meta.headerHeight = headerHeight
    meta.borderSize = config.data.ui.thickBorders and 4 or 2
    meta.headerOffset = meta.useDefaultHeader and meta.borderSize or 0
    meta.headerFullHeight = headerHeight + 2 + meta.headerOffset
    meta.closeBtnXOffset = meta.useDefaultHeader and meta.borderSize + 1 or 4
    local headerSize = util.vector2(meta.size.x, meta.headerFullHeight)

    local mainSize = util.vector2(meta.size.x, meta.size.y - meta.headerFullHeight)
    meta.mainSize = mainSize
    meta.defaultMainSize = mainSize
    meta.characterMenuMainSize = util.vector2(
        config.data.main.charMenu.relativeSize.x * screenSize.x,
        config.data.main.charMenu.relativeSize.y * screenSize.y - meta.headerFullHeight
    )

    meta.centerOnPlayer = config.data.main.centerOnPlayer

    meta.minimapSetupMode = false
    meta.overlaySetupMode = false
    meta.isInCharacterMenuMode = params.inCharacterMenu or false

    meta.history = {index = 0, list = {}}

    ---@type table<string, {layout : table, params : advancedWorldMap.ui.menu.addHeaderElement.params}>
    menuMeta.widgets = {}
    ---@type string?
    menuMeta.activeWidgetId = nil

    if meta.useDefaultHeader then
        meta.headerRightPart = {
            props = uiUtils.props{
                size = util.vector2(2, meta.headerFullHeight - meta.borderSize),
            },
            userData = {
                [commonData.widgetPriorityField] = math.huge,
            },
            content = ui.content(headerParts.right)
        }
        meta.headerLeftPart = {
            props = uiUtils.props{
                size = util.vector2(2, meta.headerFullHeight - meta.borderSize),
            },
            userData = {
                [commonData.widgetPriorityField] = -math.huge,
            },
            content = ui.content(headerParts.left)
        }

        meta.widgetActiveHeaderLayout = {
            template = {
                type = ui.TYPE.Container,
                content = ui.content{
                    {
                        type = ui.TYPE.Image,
                        props = uiUtils.props{
                            resource = uiUtils.whiteTexture,
                            color = config.data.ui.normalBackgroundColor,
                            relativeSize = util.vector2(1, 1),
                        }
                    },
                }
            },
            props = uiUtils.props{
                anchor = util.vector2(0, 0.5),
                relativePosition = util.vector2(0, 0.5),
                position = util.vector2(meta.borderSize + params.fontSize / 2, meta.headerOffset * 0.5)
            },
            content = ui.content {
                {
                    type = ui.TYPE.Flex,
                    props = uiUtils.props{
                        horizontal = true,
                        arrange = ui.ALIGNMENT.Center,
                    },
                    userData = {

                    },
                    content = ui.content {
                        meta.headerRightPart,
                        interval(0, 0),

                        interval(meta.params.fontSize * 0.45, 0),
                        meta.headerLeftPart,
                    }
                }
            },
        }
    else
        meta.widgetActiveHeaderLayout = {
            type = ui.TYPE.Flex,
            props = uiUtils.props{
                horizontal = true,
                anchor = util.vector2(0, 0.5),
                relativePosition = util.vector2(0, 0.5),
                arrange = ui.ALIGNMENT.Center,
                position = util.vector2(meta.borderSize + 2, meta.headerOffset * 0.5)
            },
            userData = {},
            content = ui.content {}
        }
    end

    meta.widgetInactiveHeaderLayout = {
        template = templates.roundedBackground,
        type = ui.TYPE.Container,
        props = uiUtils.props{
            relativeSize = util.vector2(1, 1),
            anchor = util.vector2(0.5, 0.5),
            relativePosition = util.vector2(0.5, 0.5),
            position = util.vector2(0, -1),
        },
        userData = {},
        content = ui.content{
            {
                type = ui.TYPE.Flex,
                props = uiUtils.props{
                    horizontal = true,
                    autoSize = true,
                    arrange = ui.ALIGNMENT.Center,
                    align = ui.ALIGNMENT.Center,
                },
                content = ui.content {}
            }
        }
    }

    meta.widgetWindowLayout = {
        type = ui.TYPE.Flex,
        props = uiUtils.props{
            horizontal = true,
            position = util.vector2(meta.borderSize, meta.borderSize),
            align = ui.ALIGNMENT.Center,
            arrange = ui.ALIGNMENT.Center,
        },
        userData = {

        },
        content = ui.content {

        }
    }

    local updateCDTimer
    local doUpdate = false
    local blockMainMenuUpdate = false
    meta.update = function ()
        if not meta.menu then return end
        if not updateCDTimer then
            eventSys.triggerEvent(eventSys.EVENT.onUpdate, {menu = meta})
            local co = coroutine.create(function ()
                if not mapWidget.overlayMenu or not blockMainMenuUpdate then
                    meta.menu:update()
                end
                if mapWidget.overlayMenu then
                    mapWidget.overlayMenu:update()
                    blockMainMenuUpdate = true
                else
                    blockMainMenuUpdate = false
                end
                if mapWidget.playerMarkerMenu then
                    mapWidget.playerMarkerMenu:update()
                end
                contextMenu.update()
            end)
            coroutine.resume(co)
            updateCDTimer = realTimer.newTimer(0, function ()
                updateCDTimer = nil
                if doUpdate then
                    doUpdate = false
                    meta.update()
                end
            end)
        else
            doUpdate = true
        end
    end


    local pinBtnTooltipContent = ui.content{
        {
            type = ui.TYPE.Text,
            props = uiUtils.props{
                text = l10n("PinUnpin"),
                textSize = params.fontSize,
                autoSize = true,
                textColor = config.data.ui.defaultColor,
                anchor = util.vector2(0.5, 0),
                -- size = util.vector2(uiUtils.getScaledScreenSize().x / 5, 0),
                -- multiline = true,
                -- wordWrap = true,
                textAlignH = ui.ALIGNMENT.Center,
                textAlignV = ui.ALIGNMENT.Center,
                -- readOnly = true,
            },
        }
    }
    meta.pinBtnTooltipContent = pinBtnTooltipContent

    local pinnedBtnLayout
    local unpinnedBtnLayout
    local halfPinnedBtnLayout
    if meta.useDefaultHeader then
        pinnedBtnLayout = headerParts.pinnedBtn
        unpinnedBtnLayout = headerParts.unpinnedBtn
        halfPinnedBtnLayout = headerParts.halfPinnedBtn
    else
        pinnedBtnLayout = {
            {
                type = ui.TYPE.Image,
                props = uiUtils.props{
                    resource = ui.texture{ path = commonData.pinIconPath },
                    alpha = getPinnedOption() and (getOverlayOption() and 0.7 or 1) or 0.4,
                    size = util.vector2(meta.headerHeight, meta.headerHeight) * 0.5,
                    color = getPinnedOption() and config.data.ui.whiteColor or
                        config.data.ui.normalColor,
                    anchor = util.vector2(0.5, 0.5),
                    position = util.vector2(meta.headerHeight / 2, meta.headerHeight / 2),
                },
            },
            {
                type = ui.TYPE.Image,
                props = uiUtils.props{
                    resource = uiUtils.whiteTexture,
                    alpha = 0,
                    size = util.vector2(meta.headerHeight, meta.headerHeight),
                },
            },
        }
        unpinnedBtnLayout = pinnedBtnLayout
        halfPinnedBtnLayout = pinnedBtnLayout
    end

    local pinBtnLayout = {
        type = ui.TYPE.Widget,
        props = uiUtils.props{
            size = util.vector2(meta.headerFullHeight - meta.borderSize, meta.headerFullHeight - meta.borderSize),
            anchor = util.vector2(0.5, 0.5),
        },
        userData = {},
        events = {
            mousePress = async:callback(function(e, layout)
                meta.headerLayout.events.mousePress(e, meta.headerLayout)
                if e.button ~= 1 then return end
                layout.userData.pressed = true

                if config.data.message.minimapFeatureInfoShown == 0 then
                    pinBtnTooltipContent[1].type = ui.TYPE.TextEdit
                    pinBtnTooltipContent[1].props.size = util.vector2(uiUtils.getScaledScreenSize().x / 5, 0)
                    pinBtnTooltipContent[1].props.readOnly = true
                    pinBtnTooltipContent[1].props.text = l10n("MinimapFeatureInfo")
                    pinBtnTooltipContent[1].props.multiline = true
                    pinBtnTooltipContent[1].props.wordWrap = true

                    config.setValue("message.minimapFeatureInfoShown", 1)
                end
            end),

            mouseRelease = async:callback(function(e, layout)
                if layout.userData.pressed and meta.headerMovedDistance <= 20 then
                    meta:togglePin()
                    meta:update()
                end
                meta.headerLayout.events.mouseRelease(e, meta.headerLayout)
            end),

            mouseMove = async:callback(function(e, layout)
                meta.headerLayout.events.mouseMove(e, meta.headerLayout)
                tooltip.createOrMove(e, layout, pinBtnTooltipContent, 0.5)
            end),

            focusLoss = async:callback(function(e, layout)
                meta.headerLayout.events.focusLoss(e, meta.headerLayout)
                tooltip.destroy(layout)
            end),
        },
        content = ui.content(getPinnedOption() and (getOverlayOption() and halfPinnedBtnLayout or pinnedBtnLayout) or unpinnedBtnLayout)
    }

    local isTogglePinFirstCall = not getOverlayOption()
    meta.togglePin = function (self, skipStateToggle)
        local overlayState = getOverlayOption()
        local pinnedState = getPinnedOption()

        if not skipStateToggle then
            if config.data.main.overlay.enabled and not isTogglePinFirstCall then
                overlayState = getOverlayOption() or false
                if not pinnedState then
                    pinnedState = true
                    overlayState = false
                elseif overlayState then
                    pinnedState = false
                    overlayState = false
                else
                    pinnedState = true
                    overlayState = true
                end
            else
                overlayState = false
                pinnedState = not pinnedState
            end
        end

        localStorage.data[commonData.pinnedStateFieldId] = pinnedState
        localStorage.data[commonData.overlayStateFieldId] = overlayState
        if meta.useDefaultHeader then
            pinBtnLayout.content = ui.content(pinnedState and (overlayState and halfPinnedBtnLayout or pinnedBtnLayout) or unpinnedBtnLayout)
        else
            pinBtnLayout.content[1].props.alpha = pinnedState and (overlayState and 0.7 or 1) or 0.5
            pinBtnLayout.content[1].props.color = pinnedState and config.data.ui.whiteColor or config.data.ui.normalColor
        end

        isTogglePinFirstCall = false
    end


    local closeBtnLayout
    local closeBtnPressedLayout

    local function setCloseBtnState(layout, isDown)
        if meta.useDefaultHeader then
                meta.headerRightBtnBlock.content[3] = isDown and closeBtnPressedLayout or closeBtnLayout
            else
                layout.props.textShadow = not isDown
            end
        meta:update()
    end

    local closeBtnEvents = {
        mousePress = async:callback(function(e, layout)
            meta.headerLayout.events.mousePress(e, meta.headerLayout)
            if e.button ~= 1 then return end
            layout.userData.pressed = true
            setCloseBtnState(layout, true)
        end),
        mouseRelease = async:callback(function(e, layout)
            local movedDist = meta.headerMovedDistance
            meta.headerLayout.events.mouseRelease(e, meta.headerLayout)
            setCloseBtnState(layout, false)
            if layout.userData.pressed and movedDist <= 25 then
                menuHandler.destroyMenu(commonData.mapMenuId)
                menuMode.deactivate()
            end
            layout.userData.pressed = false
        end),
        mouseMove = async:callback(function(e, layout)
            meta.headerLayout.events.mouseMove(e, meta.headerLayout)
        end),
        focusLoss = async:callback(function(e, layout)
            meta.headerLayout.events.focusLoss(e, meta.headerLayout)
            setCloseBtnState(layout, false)
            layout.userData.pressed = false
        end)
    }

    if meta.useDefaultHeader then
        closeBtnLayout = {
            name = commonData.headerCloseBtnLayoutName,
            props = uiUtils.props{
                size = util.vector2(meta.headerFullHeight - meta.borderSize, meta.headerFullHeight - meta.borderSize),
                anchor = util.vector2(1, 0.5),
                relativePosition = util.vector2(1, 0.5),
            },
            userData = {},
            events = closeBtnEvents,
        }
        closeBtnPressedLayout = tableLib.copy(closeBtnLayout)
        closeBtnLayout.content = ui.content(headerParts.unpinnedBtn)
        closeBtnPressedLayout.content = ui.content(headerParts.pinnedBtn)
        local closeTextLayout = {
            type = ui.TYPE.Text,
            props = uiUtils.props{
                text = l10n("X"),
                textSize = meta.headerHeight - 2,
                anchor = util.vector2(0.5, 0.5),
                autoSize = true,
                position = util.vector2((meta.headerFullHeight - meta.borderSize) / 2, (meta.headerFullHeight - meta.borderSize) / 2),
                textColor = config.data.ui.normalBackgroundColor,
            },
        }
        closeBtnLayout.content:add(closeTextLayout)
        closeBtnPressedLayout.content:add(closeTextLayout)
    else
        closeBtnLayout = {
            type = ui.TYPE.Text,
            name = commonData.headerCloseBtnLayoutName,
            props = uiUtils.props{
                text = l10n("Close"),
                textSize = meta.headerHeight,
                autoSize = true,
                anchor = util.vector2(1, 0.5),
                relativePosition = util.vector2(1, 0.5),
                textColor = config.data.ui.defaultColor,
                textShadow = true,
                textShadowColor = config.data.ui.textShadowColor,
                propagateEvents = false,
            },
            userData = {},
            events = closeBtnEvents,
            }
    end

    meta.closeBtnLayout = closeBtnLayout

    local headerBackground
    if meta.useDefaultHeader then
        headerBackground = {
            type = ui.TYPE.Widget,
            props = uiUtils.props{
                size = util.vector2(meta.size.x - meta.borderSize * 2, meta.headerFullHeight - meta.borderSize),
                position = util.vector2(meta.borderSize, meta.borderSize),
            },
            content = ui.content(headerParts.full)
        }
    else
        headerBackground = {
            type = ui.TYPE.Image,
            props = uiUtils.props{
                resource = commonData.whiteTexture,
                relativeSize = util.vector2(1, 1),
                color = config.data.ui.normalBackgroundColor,
            }
        }
    end


    meta.headerRightBtnBlock = {
        type = ui.TYPE.Flex,
        props = uiUtils.props{
            horizontal = true,
            arrange = ui.ALIGNMENT.Center,
            relativePosition = util.vector2(1, 0.5),
            anchor = util.vector2(1, 0.5),
            position = util.vector2(-meta.closeBtnXOffset, (meta.headerOffset * 0.5))
        },
        userData = {},
        content = ui.content{
            pinBtnLayout,
        },
    }

    meta:updateCloseBtnState(not params.hideCloseBtn)

    local headerLayout = {
        type = ui.TYPE.Widget,
        props = uiUtils.props{
            size = headerSize,
        },
        userData = {

        },
        events = {
            mousePress = async:callback(function(e, layout)
                if e.button ~= 1 then return end

                layout.userData.lastMousePos = e.position
            end),

            mouseRelease = async:callback(function(e, layout)
                local relativePos = meta.menu.layout.props.relativePosition
                if not meta.minimapSetupMode and not meta.overlaySetupMode then
                    if meta.isInCharacterMenuMode then
                        config.setValue("main.charMenu.relativePosition.x", relativePos.x)
                        config.setValue("main.charMenu.relativePosition.y", relativePos.y)
                    else
                        config.setValue("main.relativePosition.x", relativePos.x * 100)
                        config.setValue("main.relativePosition.y", relativePos.y * 100)
                    end
                end
                layout.userData.lastMousePos = nil
                meta.headerMovedDistance = 0

                meta:update()
            end),

            mouseMove = async:callback(function(e, layout)
                if not layout.userData.lastMousePos then return end

                local props = meta.menu.layout.props

                meta.headerMovedDistance = meta.headerMovedDistance +
                    (e.position - layout.userData.lastMousePos):length()

                if meta.headerMovedDistance > 20 then
                    props.relativePosition = props.relativePosition - (layout.userData.lastMousePos - e.position):ediv(screenSize)
                    meta.screenPosition = props.relativePosition:emul(screenSize)
                    meta.mapWidget.screenPosition = meta.screenPosition + util.vector2(meta:getWidgetWindowWidth(), meta.headerFullHeight) +
                        util.vector2(meta.borderSize, meta.borderSize)
                    meta.mapWidget:closeRightMouseMenu()
                    meta:closeQuickMenu()
                    meta:update()
                end

                layout.userData.lastMousePos = e.position
            end),

            focusLoss = async:callback(function(_, layout)
                layout.userData.lastMousePos = nil
                meta.headerMovedDistance = 0
            end),
        },
        content = ui.content {
            headerBackground,
            menuMode.isMenuInteractive() and meta.widgetActiveHeaderLayout or meta.widgetInactiveHeaderLayout,
            meta.headerRightBtnBlock,
        }
    }

    if meta.useDefaultHeader then
        local headerBorders = config.data.ui.thickBorders and mapBordersThick or mapBordersThin
        for i = 1, 3 do
            headerLayout.content:add(headerBorders[i])
        end
        headerLayout.content:add(headerBorders[5])
        headerLayout.content:add(headerBorders[6])
    end

    meta.headerLayout = headerLayout
    meta.headerMovedDistance = 0

    meta.getWidgetWindowWidth = function (self)
        local widgetWindowWidth = 0
        for _, el in pairs(meta.widgetWindowLayout.content) do
            if el.props and el.props.size then
                widgetWindowWidth = widgetWindowWidth + el.props.size.x
            end
        end
        return widgetWindowWidth
    end

    meta.updateMapWidgetWidth = function (self)
        local widgetWindowWidth = meta:getWidgetWindowWidth()
        local yOffset = self.useDefaultHeader and not self.isInActiveMode and not self.isInMinimapMode and
            (config.data.ui.thickBorders and 4 or 2) or 0
        local mapWidgetSize = util.vector2(math.max(1, meta.mainSize.x - widgetWindowWidth - meta.borderSize * 2),
            meta.mainSize.y - meta.borderSize * 2 - yOffset)
        meta.mapWidget:setSize(mapWidgetSize)
        meta.mapWidget:setLayoutPosition(util.vector2(meta:getWidgetWindowWidth() + meta.borderSize, meta.borderSize))

        meta.mainLayout.content[1].props.size = meta.mainSize

        local screenPosition = meta.layout.props.relativePosition:emul(meta.screenSize)

        meta.mapWidget.screenPosition = screenPosition + util.vector2(widgetWindowWidth, meta.mainLayout.props.position.y) +
            util.vector2(meta.borderSize, meta.borderSize)
    end

    meta.mainBackground = {
        type = ui.TYPE.Image,
        props = uiUtils.props{
            resource = uiUtils.whiteTexture,
            relativeSize = util.vector2(1, 1),
            color = config.data.ui.normalBackgroundColor
        }
    }

    local mainLayout
    mainLayout = {
        type = ui.TYPE.Widget,
        props = uiUtils.props{
            size = mainSize,
            position = util.vector2(0, meta.headerFullHeight),
        },
        userData = {

        },
        content = ui.content {
            {
                type = ui.TYPE.Widget,
                props = uiUtils.props{
                    size = mainSize,
                },
                userData = {

                },
                content = ui.content {
                    meta.widgetWindowLayout,
                    {
                        type = ui.TYPE.Widget,
                        name = "mapWidget",
                    },
                }
            },
            {
                type = ui.TYPE.Image,
                props = uiUtils.props{
                    resource = uiUtils.whiteTexture,
                    alpha = 0.3,
                    size = util.vector2(config.data.ui.resizerSize, config.data.ui.resizerSize),
                    anchor = util.vector2(1, 1),
                    relativePosition = util.vector2(1, 1),
                    cursor = cursors.moveDiagonal45,
                },
                userData = {
                    getMeta = function ()
                        return meta
                    end,
                    left = false,
                    right = true,
                    bottom = true,
                },
                events = resizerEvents,
            },
            table.unpack(config.data.ui.thickBorders and mapBordersThick or mapBordersThin),
        },
    }

    meta.mainLayout = mainLayout

    local layout = {
        type = ui.TYPE.Widget,
        name = commonData.mapMenuId,
        layer = "Windows",
        props = uiUtils.props{
            size = meta.size,
            relativePosition = params.relativePosition,
            visible = false,
            -- alpha = config.data.ui.alpha * 0.01,
        },
        userData = {
            meta = meta,
        },
        content = ui.content {
            meta.mainBackground,
            headerLayout,
            mainLayout,
        }
    }
    meta._isVisibilityInitialized = false

    realTimer.newTimer(0.1, function ()
        if not meta._isVisibilityInitialized then
            layout.props.visible = true
            meta._isVisibilityInitialized = true
            meta:update()
        end
    end)

    meta.layout = layout

    if meta.centerOnPlayer then
        meta:updateMapWidgetCell(not playerRef.cell.isExterior and playerRef.cell.id or nil)
    else
        meta:updateMapWidgetCell(localStorage.data[commonData.lastCellIdFieldId])
        meta.mapWidget:focusOnWorldPosition(localStorage.data[commonData.lastMapPosFieldId] or util.vector2(0, 0))
        meta.mapWidget:updateMarkers()
    end

    localStorage.data[commonData.inMinimapModeKeyId] = false
    if config.data.main.minimap.enabled and not menuMode.isMenuInteractive() then
        meta:updateInteractiveElements{
            fullMode = false,
            init = true,
        }
    end

    meta.menu = ui.create(layout)
    this.activeMenuMeta = meta

    local function onMouseWheelCallback(content, value)
        for _, dt in pairs(content) do
            if type(dt) == "table" then
                if dt.userData and dt.userData.onMouseWheel then
                    dt.userData.onMouseWheel(value, dt)
                end

                if dt.content and dt.name ~= "mapWidget" then
                    onMouseWheelCallback(dt.content, value)
                end
            end
        end
    end

    meta.onMouseWheel = function (self, vertical)
        local layout = meta.menu.layout
        if not layout or not menuMode.isMenuInteractive() then return end
        onMouseWheelCallback(layout.content, vertical)
    end

    meta.onControllerScroll = function (self, vertical)
        if not config.data.input.gamepadControls or
                (meta:hasActiveWidget() and not meta.mapWidget:isInFocus()) then
            meta.onMouseWheel(self, vertical)
        end
    end


    meta.moveHistory = function (self, direction)
        local newIndex = self.history.index + direction
        if newIndex < 1 or newIndex > #self.history.list then return end

        self.history.index = newIndex
        local cellId = self.history.list[self.history.index]
        self:updateMapWidgetCell(cellId, true)
        self:update()
    end


    if config.data.input.gamepadControls then
        local rsTick = 0
        local lsTick = 0

        local function updateRealTimerCallback()
            if not meta.menu.layout then return end

            local hasAxisInput = false
            local hasTriggerInput = false

            local function process()
                if not menuMode.isMenuInteractive() or not meta:isVisible() or
                        (meta:hasActiveWidget() and not meta.mapWidget:isInFocus()) then
                    return
                end

                do
                    local rAxisX = input.getAxisValue(input.CONTROLLER_AXIS.RightX)
                    local rAxisY = input.getAxisValue(input.CONTROLLER_AXIS.RightY)
                    if config.data.input.leftStickMode then
                        if not gamepadControls or not gamepadControls.isGamepadCursorActive() then
                            rAxisX = input.getAxisValue(input.CONTROLLER_AXIS.LeftX)
                            rAxisY = input.getAxisValue(input.CONTROLLER_AXIS.LeftY)
                        else
                            rAxisX = 0
                            rAxisY = 0
                        end
                    else
                        rAxisX = input.getAxisValue(input.CONTROLLER_AXIS.RightX)
                        rAxisY = input.getAxisValue(input.CONTROLLER_AXIS.RightY)
                    end
                    local lTrigger = 0
                    local rTrigger = 0
                    hasAxisInput = false
                    hasTriggerInput = false
                    if config.data.input.leftStickMode then
                        local val = input.getAxisValue(input.CONTROLLER_AXIS.RightY)
                        lTrigger = val > 0 and val or 0
                        rTrigger = val < 0 and -val or 0
                    elseif config.data.input.gamepadControlsBumperMode then
                        if input.isControllerButtonPressed(input.CONTROLLER_BUTTON.LeftShoulder) then
                            hasTriggerInput = true
                            lsTick = lsTick + 1
                            if lsTick > 2 then
                                lTrigger = input.isControllerButtonPressed(input.CONTROLLER_BUTTON.LeftShoulder) and
                                    core.getRealTime() - meta._becameActiveTimestamp > 1 and 0.75 or 0
                            end
                        else
                            lsTick = 0
                        end

                        if input.isControllerButtonPressed(input.CONTROLLER_BUTTON.RightShoulder) then
                            hasTriggerInput = true
                            rsTick = rsTick + 1
                            if rsTick > 2 then
                                rTrigger = input.isControllerButtonPressed(input.CONTROLLER_BUTTON.RightShoulder) and
                                    core.getRealTime() - meta._becameActiveTimestamp > 1 and 0.75 or 0
                            end
                        else
                            rsTick = 0
                        end
                    else
                        lTrigger = input.getAxisValue(input.CONTROLLER_AXIS.TriggerLeft)
                        rTrigger = input.getAxisValue(input.CONTROLLER_AXIS.TriggerRight)
                    end

                    hasAxisInput = hasAxisInput or math.abs(rAxisX) > 0.25 or math.abs(rAxisY) > 0.25
                    hasTriggerInput = hasTriggerInput or lTrigger > 0.25 or rTrigger >= 0.25

                    if not hasAxisInput and not hasTriggerInput then
                        return
                    end

                    local zoom = meta.mapWidget.zoom

                    local isCursorActive = config.data.input.leftStickMode and
                        (not gamepadControls or gamepadControls.isGamepadCursorActive()) and
                        meta.mapWidget:isInFocus()

                    if hasAxisInput then
                        local centerPos = meta.mapWidget:getWorldPositionOfVisibleCenter()
                        local moveVector = util.vector2(
                            rAxisX * 8192 / zoom * core.getRealFrameDuration() * 20,
                            -rAxisY * 8192 / zoom * core.getRealFrameDuration() * 20
                        )

                        if meta.mapWidget.northDirectionAngle and meta.mapWidget.northDirectionAngle ~= 0 then
                            moveVector = moveVector:rotate(-meta.mapWidget.northDirectionAngle)
                        end
                        centerPos = util.vector2(centerPos.x + moveVector.x, centerPos.y + moveVector.y)

                        meta.mapWidget:focusOnWorldPosition(centerPos)

                        meta.mapWidget:centerMousePos()
                        meta.mapWidget:focusOn()
                    end

                    if hasTriggerInput then
                        if lTrigger > 0.25 then
                            zoom = zoom / (1 + (config.data.main.zoomingMul - 1) * lTrigger * core.getRealFrameDuration() * 10)
                        elseif rTrigger > 0.25 then
                            zoom = zoom * (1 + (config.data.main.zoomingMul - 1) * rTrigger * core.getRealFrameDuration() * 10)
                        end
                        if isCursorActive then
                            meta.mapWidget:_setZoom(zoom)
                        else
                            meta.mapWidget:setZoom(zoom)
                        end
                        meta.mapWidget._gamepadZoom = true
                    end

                    if hasAxisInput or hasTriggerInput then
                        meta.mapWidget:closeRightMouseMenu()
                        meta:closeQuickMenu()
                        tooltip.destroyLast()
                        meta.mapWidget:refreshVisibleArea()
                        meta.update()
                    end
                end
            end

            if config.data.input.gamepadControls then
                process()
            end

            realTimer.newTimer((hasAxisInput or hasTriggerInput) and core.getRealFrameDuration() or 0.1, updateRealTimerCallback)
        end
        updateRealTimerCallback()
    end

    local func
    func = function ()
        if meta.menu.layout then
            if meta.mapWidget:updatePlayerMarker(meta.centerOnPlayer) or meta._requestedUpdate then
                meta._requestedUpdate = false
                meta:update()
            end
            async:newUnsavableSimulationTimer(1 / config.data.main.updateFrequency, func)
        end
    end
    async:newUnsavableSimulationTimer(1 / config.data.main.updateFrequency, func)

    hotkeyLayers.unregister(commonData.hotkeyLayerBlank)
    hotkeyLayers.unregister(commonData.hotkeyLayerBlankMain)
    hotkeyLayers.register{
        id = commonData.hotkeyLayerMainMenu,
        priority = 0,
        group = "main",
        activateFun = registerHotkeys,
        deactivateFun = unregisterHotkeys,
    }

    meta._becameActiveTimestamp = core.getRealTime()
    eventSys.triggerEvent(eventSys.EVENT["onMenuOpened"], {menu = meta})

    return meta
end


eventSys.registerHandler(eventSys.EVENT.onLegendWidgetCreate, function (e)
    local content = e.content
    local menu = e.menu

    local function recreateCellNameWidget()
        local widget = menu.widgets["AdvancedWorldMap:CellName"]
        if not widget then return end

        local params = widget.params
        params.showWhenMenuInactive = config.data.main.minimap.cellLabel
        menu:removeWidget("AdvancedWorldMap:CellName")
        menu:addWidget(params)
    end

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

    local minimapLabel = {
        type = ui.TYPE.Text,
        props = uiUtils.props{
            text = l10n("MinimapModeLabel"),
            textSize = config.data.ui.fontSize,
            textColor = config.data.ui.defaultColor,
            autoSize = true,
            anchor = util.vector2(0, 0.5),
            position = util.vector2(4, config.data.ui.fontSize * 0.75),
        },
    }

    local minimapModeCB = checkBox{
        updateFunc = menu.update,
        text = l10n("MinimapModeCB"),
        textSize = config.data.ui.fontSize,
        anchor = util.vector2(0, 0.5),
        position = util.vector2(config.data.ui.fontSize, config.data.ui.fontSize * 0.75),
        checked = config.data.main.minimap.enabled,
        getScrollBoxMeta = function ()
            return e.scrollBox
        end,
        tooltipContent = ui.content{
            {
                type = ui.TYPE.TextEdit,
                props = uiUtils.props{
                    text = l10n("MinimapModeCBTooltip"),
                    textColor = config.data.ui.defaultColor,
                    textSize = config.data.ui.fontSize,
                    anchor = util.vector2(0.5, 0),
                    size = util.vector2(uiUtils.getScaledScreenSize().x / 5, 0),
                    multiline = true,
                    wordWrap = true,
                    textAlignH = ui.ALIGNMENT.Center,
                    textAlignV = ui.ALIGNMENT.Center,
                    readOnly = true,
                    autoSize = true,
                },
            }
        },
        event = function (checked, layout)
            config.setValue("main.minimap.enabled", checked)
        end
    }

    local setupBtn = button{
        updateFunc = menu.update,
        textSize = config.data.ui.fontSize * 0.9,
        text = l10n("MinimapModeSetupBtn"),
        parentScrollBoxUserData = e.scrollBox:getLayout().userData,
        tooltipContent = ui.content{
            {
                type = ui.TYPE.TextEdit,
                props = uiUtils.props{
                    text = l10n("MinimapModeSetupBtnTooltip"),
                    textColor = config.data.ui.defaultColor,
                    textSize = config.data.ui.fontSize,
                    anchor = util.vector2(0.5, 0),
                    size = util.vector2(uiUtils.getScaledScreenSize().x / 5, 0),
                    multiline = true,
                    wordWrap = true,
                    textAlignH = ui.ALIGNMENT.Center,
                    textAlignV = ui.ALIGNMENT.Center,
                    readOnly = true,
                    autoSize = true,
                },
            }
        },
        event = function (layout)
            menu.minimapSetupMode = true
            menu:closeActiveWidget()
            menu:setMinimapModeParams()
            tooltip.destroyLast()
            ui.showMessage(l10n("MinimapModeSetupMessage"))
        end
    }

    local overlayLabel = {
        type = ui.TYPE.Text,
        props = uiUtils.props{
            text = l10n("OverlayModeLabel"),
            textSize = config.data.ui.fontSize,
            textColor = config.data.ui.defaultColor,
            autoSize = true,
            anchor = util.vector2(0, 0.5),
            position = util.vector2(4, config.data.ui.fontSize * 0.75),
        },
    }

    local overlaySetupBtn = button{
        updateFunc = menu.update,
        textSize = config.data.ui.fontSize * 0.9,
        text = l10n("OverlayModeSetupBtn"),
        parentScrollBoxUserData = e.scrollBox:getLayout().userData,
        tooltipContent = ui.content{
            {
                type = ui.TYPE.TextEdit,
                props = uiUtils.props{
                    text = l10n("OverlayModeSetupBtnTooltip"),
                    textColor = config.data.ui.defaultColor,
                    textSize = config.data.ui.fontSize,
                    anchor = util.vector2(0.5, 0),
                    size = util.vector2(uiUtils.getScaledScreenSize().x / 5, 0),
                    multiline = true,
                    wordWrap = true,
                    textAlignH = ui.ALIGNMENT.Center,
                    textAlignV = ui.ALIGNMENT.Center,
                    readOnly = true,
                    autoSize = true,
                },
            }
        },
        event = function (layout)
            menu.overlaySetupMode = true
            menu:closeActiveWidget()
            menu:setOverlayModeParams()
            tooltip.destroyLast()
            ui.showMessage(l10n("OverlayModeSetupMessage"))
        end
    }

    local cellLabelCB = checkBox{
        updateFunc = menu.update,
        text = l10n("CellLabelVisibilityCB"),
        textSize = config.data.ui.fontSize,
        anchor = util.vector2(0, 0.5),
        position = util.vector2(config.data.ui.fontSize, config.data.ui.fontSize * 0.75),
        checked = config.data.main.minimap.cellLabel,
        getScrollBoxMeta = function ()
            return e.scrollBox
        end,
        event = function (checked, layout)
            config.setValue("main.minimap.cellLabel", checked)
            recreateCellNameWidget()
        end
    }

    local bottomCellLabelCB = checkBox{
        updateFunc = menu.update,
        text = l10n("BottomCellLabelCB"),
        textSize = config.data.ui.fontSize,
        anchor = util.vector2(0, 0.5),
        position = util.vector2(config.data.ui.fontSize, config.data.ui.fontSize * 0.75),
        checked = config.data.main.minimap.bottomHeader,
        getScrollBoxMeta = function ()
            return e.scrollBox
        end,
        tooltipContent = ui.content{
            {
                type = ui.TYPE.Text,
                props = uiUtils.props{
                    text = l10n("RequiresReopen"),
                    textSize = config.data.ui.fontSize,
                    textColor = config.data.ui.defaultColor,
                }
            }
        },
        event = function (checked, layout)
            config.setValue("main.minimap.bottomHeader", checked)
        end
    }


    content:add{
        type = ui.TYPE.Flex,
        props = uiUtils.props{
            horizontal = false,
        },
        content = ui.content{
            addVPadding(minimapLabel),
            addVPadding(minimapModeCB),
            interval(0, config.data.ui.fontSize / 3),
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
            addVPadding(cellLabelCB),
            addVPadding(bottomCellLabelCB),
            interval(0, config.data.ui.fontSize / 3),
            addVPadding(overlayLabel),
            {
                type = ui.TYPE.Flex,
                props = uiUtils.props{
                    horizontal = true,
                },
                content = ui.content{
                    interval(config.data.ui.fontSize, 0),
                    overlaySetupBtn,
                }
            },
        }
    }
end, -10)


local togglePinActionFunc

eventSys.registerHandler(eventSys.EVENT.onMenuOpened, function (e)
    togglePinActionFunc = function ()
        if not menuMode.isMenuInteractive() then return end

        e.menu:togglePin()
        if not getPinnedOption() and not menuMode.isMenuInteractive() then
            menuHandler.destroyMenu(commonData.mapMenuId)
            return true
        end
        e.menu:update()
    end

    I.DijectKeyBindings.action.register(commonData.togglePinKeyId, togglePinActionFunc)
end, 10000)


---@param mWidget advancedWorldMap.ui.mapWidgetMeta
local function saveZoom(mWidget)
    if mWidget.cellId then
        localStorage.data[commonData.localMapZoomFieldId] = mWidget.zoom * mWidget.eScale
    else
        localStorage.data[commonData.worldMapZoomFieldId] = mWidget.zoom * mWidget.eScale
    end
end

local function blockZoomingFunc()
    return nil, true
end

eventSys.registerHandler(eventSys.EVENT.onZoomed, function (e)
    if not this.activeMenuMeta then return end
    if not config.data.main.centerOnPlayer then return end

    local menu = this.activeMenuMeta
    local mWidget = e.mapWidget
    local cellId = mWidget.cellId
    local zoom = e.zoom

    if menu.userData.saveZoomTimer then
        menu.userData.saveZoomTimer()
        menu.userData.saveZoomTimer = nil
    end

    local blockZooming = false
    if cellId and zoom == mWidget.minZoom then
        local exitPoss = cellHelper.findExitPoss(menu.mapWidget.cellId, dataHandler.entrances)
        menu:updateMapWidgetCell()
        if exitPoss and next(exitPoss) then
            menu.mapWidget:focusOnWorldPosition(exitPoss[1])
            menu.mapWidget:updateMarkers()
        end
        blockZooming = true
    elseif not cellId and zoom == mWidget.maxZoom and not playerRef.cell.isExterior then
        this.activeMenuMeta:updateMapWidgetCell(playerRef.cell.id)
        blockZooming = true
    end

    if blockZooming then
        if menu.userData.blockZoomingTimer then
            menu.userData.blockZoomingTimer()
            menu.userData.blockZoomingTimer = nil
        end
        eventSys.registerHandler(eventSys.EVENT.onZoom, blockZoomingFunc)

        menu.userData.blockZoomingTimer = realTimer.newTimer(1, function ()
            menu.userData.blockZoomingTimer = nil
            if menu.userData.saveZoomTimer then
                menu.userData.saveZoomTimer()
                menu.userData.saveZoomTimer = nil
            end
            eventSys.unregisterHandler(eventSys.EVENT.onZoom, blockZoomingFunc)
        end)
    else
        menu.userData.saveZoomTimer = realTimer.newTimer(2, function ()
            saveZoom(mWidget)
            menu.userData.saveZoomTimer = nil
        end)
    end
end, 10000)


-- bring zoom closer to the map-type threshold
eventSys.registerHandler(eventSys.EVENT.onZoom, function (e)
    if e.gamepad then return end

    local mWidget = e.mapWidget
    if mWidget.cellId then return end

    local oldZoom = mWidget.zoom
    local newZoom = e.zoom
    if oldZoom == newZoom then return end

    local zoomMul = config.data.main.zoomingMul;
    local thr = mWidget:getZoomModeThreshold()
    local thrMin = thr / zoomMul
    local thrMax = thr * zoomMul
    thrMin = thr - (thr - thrMin) / 2
    thrMax = thr + (thrMax - thr) / 2

    if oldZoom > newZoom then
        if oldZoom >= thr and newZoom < thr and newZoom > thrMin and newZoom < thrMax then
            e.zoom = thr * 1.02
        end
    else
        if oldZoom < thr and newZoom >= thr and newZoom > thrMin and newZoom < thrMax then
            e.zoom = thr * 1.02
        end
    end
end, 10000)


eventSys.registerHandler(eventSys.EVENT.onMarkerClick, function (e)
    if not this.activeMenuMeta then return end
    local marker = e.marker
    local mWidget = marker._parent

    if mWidget then
        saveZoom(mWidget)
        if this.activeMenuMeta.userData.saveZoomTimer then
            this.activeMenuMeta.userData.saveZoomTimer()
        end
    end
end)


eventSys.registerHandler(eventSys.EVENT.onQuickMenu, function (e)
    local overlayEnabled = config.data.main.overlay.enabled

    table.insert(e.items, {
        text = getPinnedOption() and (not overlayEnabled or not getOverlayOption()) and l10n("QuickMenuUnpinMap") or
            l10n("QuickMenuPinMapToMinimap"),
        onClick = function ()
            if keysModule.isGamepad and not getPinnedOption() and
                    not config.data.main.minimap.enabled then
                config.setValue("main.minimap.enabled", true)
            end
            local pinned = getPinnedOption() and (not overlayEnabled or not getOverlayOption())
            localStorage.data[commonData.pinnedStateFieldId] = not pinned
            localStorage.data[commonData.overlayStateFieldId] = false
            e.menu:togglePin(true)
            e.menu:update()
        end
    })
    if overlayEnabled then
        table.insert(e.items, {
            text = getPinnedOption() and getOverlayOption() and l10n("QuickMenuUnpinMap") or l10n("QuickMenuPinMapToOverlay"),
            onClick = function ()
                local newPinned = not (getPinnedOption() and getOverlayOption())

                localStorage.data[commonData.pinnedStateFieldId] = newPinned
                localStorage.data[commonData.overlayStateFieldId] = newPinned
                e.menu:togglePin(true)
                e.menu:update()
            end
        })
    end
end, 10020)

eventSys.registerHandler(eventSys.EVENT.onQuickMenu, function (e)
    if (e.menu.history.index or 0) <= 1 then return end

    table.insert(e.items, {
        text = l10n("QuickMenuPrevious"),
        onClick = function ()
            e.menu:moveHistory(-1)
        end
    })
end, 10025)

eventSys.registerHandler(eventSys.EVENT.onQuickMenu, function (e)
    table.insert(e.items, {
        text = l10n("QuickMenuCenterOnPlayer"),
        onClick = function ()
            local playerCell = not playerRef.cell.isExterior and playerRef.cell.id or nil
            if e.menu.mapWidget.cellId ~= playerCell then
                e.menu:updateMapWidgetCell(playerCell)
            end
            if not playerCell then
                e.menu.mapWidget:updatePlayerMarker(true, true)
                e.menu.mapWidget:updateMarkers()
            end
            e.menu:update()
        end
    })
end, 10023)


eventSys.registerHandler(eventSys.EVENT.onMenuClosed, function (e)
    I.DijectKeyBindings.action.unregister(commonData.togglePinKeyId, togglePinActionFunc)
    localStorage.data[commonData.inMinimapModeKeyId] = nil
    saveZoom(e.menu.mapWidget)
    if e.menu.userData.saveZoomTimer then
        e.menu.userData.saveZoomTimer()
        e.menu.userData.saveZoomTimer = nil
    end
end, 10000)

eventSys.registerHandler(eventSys.EVENT.onMapClosed, function (e)
    localStorage.data[commonData.lastCellIdFieldId] = e.mapWidget.cellId
    localStorage.data[commonData.lastMapPosFieldId] = e.mapWidget:getWorldPositionOfVisibleCenter()
end, 10000)




return this