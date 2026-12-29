local util = require("openmw.util")
local core = require("openmw.core")

local this = {}


this.l10nKey = "advanced_world_map"

this.gridmapModFileName = "Advanced World Map - Gridmap.omwscripts"

this.settingPage = "AdvancedWorldMap:Settings"

this.inputBindingsSection = "AdvWMap:InputBindings"

this.configMainSectionName = "Settings:AdvWMap:Main"
this.configLegendSectionName = "Settings:AdvWMap:Legend"
this.configTilesetSectionName = "Settings:AdvWMap:Tileset"
this.configFastTravelSectionName = "Settings:AdvWMap:FastTravel"
this.configSearchSectionName = "Settings:AdvWMap:Search"
this.configDataSectionName = "Settings:AdvWMap:Data"
this.configInputSectionName = "Settings:AdvWMap:Input"
this.configUISectionName = "Settings:AdvWMap:UI"
this.configNotesSectionName = "Settings:AdvWMap:Notes"
this.configMiscSectionName = "Settings:AdvWMap:Misc"

this.gridmapSettingSectionName = "Settings:advWMap_gridmap"

this.menuKeyId = "AdvWMap:menuKey"
this.menuKeyAltId = "AdvWMap:menuKeyAlt"
this.toggleMapTypeKeyId = "AdvWMap:toggleMapTypeKey"
this.togglePinKeyId = "AdvWMap:togglePinKey"
this.contextMenuKeyId = "AdvWMap:contextMenuKey"
this.moveHistoryBackKeyId = "AdvWMap:moveHistoryBackKey"
this.moveHistoryForwardKeyId = "AdvWMap:moveHistoryForwardKey"
this.toggleTransportKeyId = "AdvWMap:toggleTransportKey"
this.cycleTransportKeyId = "AdvWMap:cycleTransportKey"
this.inMinimapModeKeyId = "AdvWMap:inMinimapModeKey"
this.quickMenuKeyId = "AdvWMap:quickMenuKey"
this.topMarkerKeyId = "AdvWMap:topMarkerKey"
this.rightMarkerKeyId = "AdvWMap:rightMarkerKey"
this.bottomMarkerKeyId = "AdvWMap:bottomMarkerKey"
this.leftMarkerKeyId = "AdvWMap:leftMarkerKey"

this.localDataName = "AdvancedWorldMap:playerData"

this.mapMenuId = "__MAP:MAINMENU__"
this.firstInitMenuId = "__FIRSTINIT__"
this.messageBoxMenuId = "__MESSAGEBOX__"
this.noteEditorMenuId = "__NOTEEDITOR__"

this.mapDataStorageName = "AdvancedWorldMap:mapDataStorage"
this.notesStorageName = "AdvancedWorldMap:notes"
this.doorNotesStorageName = "AdvancedWorldMap:doorNotes"

this.messageLayer = "AdvWMap:Message"
this.HUDLayer = "AdvWMap:HUD"
this.playerMarkerLayer = "AdvWMap:PlMarker"

-- local storage
this.visitedLocsFieldId = "visitedLocationsHashSet"
this.discoveredLocsFieldId = "discoveredLocationsHashSet"
this.pendingDiscoveredLocsFieldId = "pendingDiscoveredLocations"
this.sortByDistanceFieldId = "searchSortByDistance"
this.showUnrevealedFieldId = "searchShowUnrevealed"
this.searchAllLocationsFieldId = "searchSearchInInteriors"
this.searchNearbyFieldId = "searchNearby"
this.searchModeFieldId = "searchMode"
this.disabledDoorsFieldId = "disabledDoors"
this.disabledActorsFieldId = "disabledActors"
this.localMapZoomFieldId = "localMapScale"
this.worldMapZoomFieldId = "worldMapScale"
this.lastCellIdFieldId = "lastCellId"
this.notesFieldId = "notes"
this.fastTravelTimestampFieldId = "fastTravelTimestampFieldId"
this.fastTravelRealTimestampFieldId = "fastTravelRealTimestampFieldId"
this.lastMapPosFieldId = "lastMapPosFieldId"
this.pinnedStateFieldId = "pinnedStateFieldId"
this.overlayStateFieldId = "overlayStateFieldId"
this.hideInInterfaceMenuFieldId = "hideInInterfaceMenuFieldId"
this.transportCaravanersFieldId = "transportCaravaners"
this.transportShipmastersFieldId = "transportShipmasters"
this.transportGuildGuidesFieldId = "transportGuildGuides"
this.transportOtherFieldId = "transportOther"
this.transportLocalFieldId = "transportLocal"
this.disableDialogueMarkersFieldId = "disableDialogueMarkers"
this.globalNonContentCellsFieldId = "nonContentCells"


this.rightClickMenuId = "__MAP:RIGHTCLICKMENU__"
this.quickMenuId = "__MAP:QUICKMENU__"
this.gamepadInfoMenuId = "__MAP:GAMEPADINFO__"
this.mapWidgetHeaderLayoutId = "__MAP:WIDGETHEADERLAYOUT__"
this.mapWidgetWindowLayoutId = "__MAP:WIDGETWINDOWLAYOUT__"

this.doorMarkerType = "AdvWMap:DoorMarker"
this.doorDescrMarkerType = "AdvWMap:DoorDescrMarker"
this.cityRegionMarkerType = "AdvWMap:CityRegionMarker"
this.noteMarkerType = "AdvWMap:NoteMarker"
this.noteNameMarkerType = "AdvWMap:NoteNameMarker"
this.travelDirectionMarkerType = "AdvWMap:TravelDirectionMarker"
this.travelLineMarkerType = "AdvWMap:TravelLineMarker"

this.widgetPriorityField = "AdvWMap:widgetPriority"

this.headerCloseBtnLayoutName = "closeBtn"
this.headerCloseBtnIntervalLayoutName = "closeBtnInterval"

this.hotkeyLayerMainMenu = "mainMenu"
this.hotkeyLayerFirstInitMenu = "firstInit"
this.hotkeyLayerMarkerSelector = "markerSelector"
this.hotkeyLayerQuickMenu = "quickMenu"
this.hotkeyLayerContextMenu = "contextMenu"
this.hotkeyLayerMessageBox = "messageBox"
this.hotkeyLayerMessageBoxAlt = "messageBoxAlt"
this.hotkeyLayerNoteEditorMenu = "noteEditor"
this.hotkeyLayerNoteEditorMenuAlt = "noteEditorAlt"
this.hotkeyLayerBlank = "blank"
this.hotkeyLayerBlankMain = "blankMain"
this.hotkeyLayerDeactivateMain = "deactivateMain"
this.hotkeyLayerDeactivateDefault = "deactivateDefault"

this.defaultColorData = {202/255, 165/255, 96/255}
this.defaultColor = util.color.rgb(this.defaultColorData[1], this.defaultColorData[2], this.defaultColorData[3])

this.markerDefaultColorData = {202/255, 165/255, 96/255}
this.markerDefaultColor = util.color.rgb(this.markerDefaultColorData[1], this.markerDefaultColorData[2], this.markerDefaultColorData[3])

this.defaultDarkColorData = {141/255, 115/255, 67/255}
this.defaultDarkColor = util.color.rgb(this.defaultDarkColorData[1], this.defaultDarkColorData[2], this.defaultDarkColorData[3])

this.defaultLightColorData = {238/255, 238/255, 204/255}
this.defaultLightColor = util.color.rgb(this.defaultLightColorData[1], this.defaultLightColorData[2], this.defaultLightColorData[3])

this.whiteColorData = {255/255, 255/255, 255/255}
this.whiteColor = util.color.rgb(this.whiteColorData[1], this.whiteColorData[2], this.whiteColorData[3])

this.selectedColorData = {0.3, 1, 0.3}
this.foundMarkerColor = util.color.rgb(this.selectedColorData[1], this.selectedColorData[2], this.selectedColorData[3])

this.selectedLightColorData = {0.6, 0.8, 0.6}
this.foundMarkerLightColor = util.color.rgb(this.selectedLightColorData[1], this.selectedLightColorData[2], this.selectedLightColorData[3])

this.linkColorData = {112 / 255, 126 / 255, 207 / 255}
this.linkColor = util.color.rgb(this.linkColorData[1], this.linkColorData[2], this.linkColorData[3])

this.disabledColorData = {0.5, 0.5, 0.5}
this.disabledColor = util.color.rgb(this.disabledColorData[1], this.disabledColorData[2], this.disabledColorData[3])

this.textShadowColorData = {1, 1, 1}
this.textShadowColor = util.color.rgb(this.textShadowColorData[1], this.textShadowColorData[2], this.textShadowColorData[3])

this.backgroundColorData = {0, 0, 0}
this.backgroundColor = util.color.rgb(this.backgroundColorData[1], this.backgroundColorData[2], this.backgroundColorData[3])

this.missedTextureColorData = {0.15, 0.15, 0.10}
this.defaultTextureColor = util.color.rgb(this.missedTextureColorData[1], this.missedTextureColorData[2], this.missedTextureColorData[3])

this.travelCaravanerColorData = {0.9, 0.9, 0.65}
this.travelCaravanerColor = util.color.rgb(this.travelCaravanerColorData[1], this.travelCaravanerColorData[2], this.travelCaravanerColorData[3])

this.travelShipmasterColorData = {0.3, 0.3, 1}
this.travelShipmasterColor = util.color.rgb(this.travelShipmasterColorData[1], this.travelShipmasterColorData[2], this.travelShipmasterColorData[3])

this.travelGuildGuideColorData = {0.83, 0.2, 0.83}
this.travelGuildGuideColor = util.color.rgb(this.travelGuildGuideColorData[1], this.travelGuildGuideColorData[2], this.travelGuildGuideColorData[3])

this.travelOtherColorData = {0.4, 0.4, 0.8}
this.travelOtherColor = util.color.rgb(this.travelOtherColorData[1], this.travelOtherColorData[2], this.travelOtherColorData[3])

this.mapWaterColor = util.color.rgb(36 / 255, 53 / 255, 48 / 255)
this.mapInteriorBackgroundColor = util.color.rgb(0, 0, 0)

this.whiteTexture = nil
pcall(function ()
    local constants = require('scripts.omw.mwui.constants')
    this.whiteTexture = constants.whiteTexture
end)

this.fogCellPath = "textures/icons/advanced_world_map/fogCell.dds"
this.fogPartPath = "textures/icons/advanced_world_map/fogPart.dds"
this.mapMarkerPath = "textures/icons/advanced_world_map/squareMarker.dds"
this.mapMarkerForExPath = "textures/icons/advanced_world_map/squareMarker45.dds"
this.playerMapMarkerPath = "textures/icons/advanced_world_map/playerMapMarker.dds"
this.playerMarkerDir = "textures/icons/advanced_world_map/playerMarker/"
this.pinIconPath = "textures/icons/advanced_world_map/pinIco.png"

this.doorIconsDir = "textures/icons/advanced_world_map/entrance/"

this.searchWidgetIcon = "textures/icons/advanced_world_map/widget/searchIco.dds"
this.searchWorldMarkerPath = "textures/icons/advanced_world_map/mapMarker1.png"
this.noteMarkerPath = "textures/icons/advanced_world_map/featherIco.png"
this.noteMarkerDisabledPath = "textures/icons/advanced_world_map/featherIcoCr.png"

this.widgetIconsDir = "textures/icons/advanced_world_map/widget/"

this.previewImagesDir = "textures/icons/advanced_world_map/preview/"

this.customMapDir = "textures/advanced_world_map/custom/"
this.defaultTRMapDir = "textures/advanced_world_map/default/TRmap/"
this.defaultBaseMapDir = "textures/advanced_world_map/default/basemap/"
this.questDataMapDir = "questData/"
this.tilemapSubDir = "tilemap/"

this.TotSPFixMapDir = "textures/advanced_world_map/default/TotSP/"

this.exteriorMapId = "__Esm3ExteriorMap__"
this.exteriorCellLabel = "Esm3ExteriorCell:"
this.exteriorCellIdFormat = "Esm3ExteriorCell:%d:%d"
this.localMapTexturesDir = "textures/advanced_world_map/local/"

this.dataInitializerTypes = {
    "Auto",
    "Your custom",
    "Quest Guider's Quest Data",
    "Tamriel Rebuilt+",
    "Base game",
    "None",
}

this.TotSPFileName = "solstheim tomb of the snow prince.esm"

this.fastTravelCurrencyTypes = {
    "FTCurrencyMagicka",
    "FTCurrencyGold",
    "FTCurrencyHealth",
    "FTCurrencyFree",
}


this.doorTypeId = {
    dwemer = 1,
    daedra = 2,
    cave = 3,
    vault = 4,
    velothi = 5, -- not used
    faction = 6,
    pub = 7,
    shop = 8,
    tomb = 9,
    ashlander = 10,
    ship = 11,
    fort = 12,
    mine = 13,
    alchemyShop = 14,
    lockpickShop = 15,
    mageShop = 16,
    trainerShop = 17,
    bookShop = 18,
    ingredientShop = 19,
    armorShop = 20,
    clothingShop = 21,
    weaponShop = 22,
    repairShop = 23,
    telvanniHouse = 24,
    redoranHouse = 25,
    indorilHouse = 26,
    dresHouse = 27,
    hlaaluHouse = 28,
    dagothHouse = 29,
    regularDoor = 30,
    exitDoor = 31,
}


function this.colorToArray(color)
    return {color.r, color.g, color.b, color.a}
end

function this.copyVector3(vector)
    return util.vector3(vector.x, vector.y, vector.z)
end

function this.distance2D(vector1, vector2)
    return math.sqrt((vector1.x - vector2.x)^2 + (vector1.y - vector2.y)^2)
end


---@return string
function this.doorHash(doorRef, destCellId)
    local doorPos = doorRef.position
    local destCellIdHash = destCellId:sub(-10)
    local cellIdHash = doorRef.cell.id:sub(-10)
    return string.format("%s_%d_%d_%s", cellIdHash, math.floor(doorPos.x / 256), math.floor(doorPos.y / 256), destCellIdHash)
end


function this.isSaveBloatFixed()
    return core.API_REVISION > 130
end


function this.isCursorAPIavailable()
    return core.API_REVISION >= 163
end


return this