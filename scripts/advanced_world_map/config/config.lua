local util = require('openmw.util')

local commonData = require("scripts.advanced_world_map.common")
local tableLib = require("scripts.advanced_world_map.utils.table")
local openmwColors = require("scripts.advanced_world_map.ui.defaultColors")


local this = {}

---@class questGuider.config
this.default = {
    version = 32,
    main = {
        menuKey = "M",
        menuKeyAlt = "C_RightShoulder + C_Back",
        relativeSize = {
            x = 70,
            y = 70,
        },
        relativePosition = {
            x = 15,
            y = 15,
        },
        minimap = {
            enabled = false,
            cellLabel = true,
            bottomHeader = true,
            relativeSize = {
                x = 0.2,
                y = 0.2,
            },
            relativePosition = {
                x = 0.8,
                y = 0,
            },
        },
        overlay = {
            enabled = true,
            relativeSize = {
                x = 0.35,
                y = 0.5,
            },
            relativePosition = {
                x = 0.65,
                y = 0.25,
            },
        },
        charMenu = {
            relativeSize = {
                x = 0.3,
                y = 0.3,
            },
            relativePosition = {
                x = 0.7,
                y = 0,
            },
        },
        centerOnPlayer = true,
        discoveryRadius = 2048,
        updateFrequency = 60,
        firstInitMenu = true,
        fastClose = true, -- used only for initializing the pinned state
        clearCacheOnClose = true,
        overrideDefault = false,
        preserveCloseBtn = false, -- local
        saveVisibilityStateInInterfaceMenu = false, -- deprecated
        resetSizePos = false,
        zoomingMul = 1.4,
    },
    legend = {
        markerSize = 7, -- text
        entranceSize = 7,
        isolEntranceSize = 12,
        worldMarkerSize = 16,
        playerMarkerSize = 48,
        zoomToGroup = 10,
        zoomToName = 6.2,
        onlyDiscovered = true,
        forceWorldDiscovery = false,
        detailedIcons = true,
        hideGroupedMarkers = true,
        visitedCellsOnWorldMap = false, -- deprecated
        transportOnlyDiscovered = false,
        localMarkerBackground = true,
        worldMarkerShadow = false,
        alpha = {
            region = 8,
            entrance = 95,
            city = 75,
            transport = 80,
            interiorMapOverlay = 35,
            background = 65, -- local
            backgroundAlt = nil, -- local
        },
        visibility = {
            regions = true,
            cities = true,
            places = true,
            playerMarker = true,
            labels = true,
            markers = true,
            transport = false,
        }
    },
    tileset = {
        onlyDiscovered = true, -- fog
        visitedCellsOnWorldMap = false,
        useLocalTexturesOnWorld = false,
        zoomToShow = 3.5,
    },
    fastTravel = {
        enabled = false,
        onlyDiscovered = true,
        allowToInterior = false,
        withFollowers = false,
        onlyReachable = true,
        passTime = false,
        cooldown = 0,
        baseMagickaCost = 30,
        additionalCost = 4,
        currency = "FTCurrencyMagicka", -- Magicka, Gold, Health, Free
    },
    notes = {
        mapFontSize = 10,
        markerVisibility = {
            personal = true,
            global = false,
        },
        listForAllCharacters = false,
    },
    search = {
        maxObjectResults = 20,
        inInventory = true,
    },
    data = {
        initializer = commonData.dataInitializerTypes[1],
        useTilemap = false,
        safeInit = true,
        autoDataUpdate = true,
        forceUpdateData = false,
        hasSafeInitMessageBeenShown = false,
        altExMapPath = nil,
        ---@type advancedWorldMap.mapImageInfo
        altExMapInfo = nil,
        altExMapAlpha = 6,
    },
    input = {
        version = 5,
        gamepadControls = true,
        gamepadControlsBumperMode = true,
        leftStickMode = false,
        togglePinHotkey = nil,
        toggleMapTypeHotkey = nil,
        contextMenuHotkey = "C_Y",
        moveHistoryBackHotkey = "MB4",
        moveHistoryForwardHotkey = "MB5",
        toggleTransportHotkey = nil,
        cycleTransportHotkey = nil,
        topMarkerHotkey = "C_DPadUp",
        rightMarkerHotkey = "C_DPadRight",
        bottomMarkerHotkey = "C_DPadDown",
        leftMarkerHotkey = "C_DPadLeft",
        quickMenuHotkey = "C_X",
        validateMHotkey = nil, -- temporary
    },
    ui = {
        fontSize = 18,
        defaultColor = commonData.defaultColor,
        playerMarkerColor = commonData.defaultColor,
        markerDefaultColor = commonData.markerDefaultColor,
        defaultLightColor = commonData.defaultLightColor,
        defaultDarkColor = commonData.defaultDarkColor,
        markerBackgroundColor = commonData.backgroundColor,
        markerBackgroundAltColor = commonData.backgroundColor,
        worldDefaultColor = commonData.markerDefaultColor,
        worldDefaultAltColor = nil,
        worldDefaultLightColor = commonData.defaultLightColor,
        worldDefaultDarkColor = commonData.defaultDarkColor,
        worldMarkerShadowColor = commonData.backgroundColor,
        worldMarkerShadowLightColor = commonData.backgroundColor,

        -- colors that are currently used only in the header
        normalColor = openmwColors.getNormalColor() or commonData.defaultColor,
        whiteColor = openmwColors.getNormalPressedColor() or commonData.whiteColor,
        normalBackgroundColor = openmwColors.getBacgroundColor() or commonData.backgroundColor,

        backgroundColor = commonData.backgroundColor,
        -- disabledColor = commonData.disabledColor,
        foundMarkerColor = commonData.foundMarkerColor,
        foundMarkerLightColor = commonData.foundMarkerLightColor,
        textShadowColor = commonData.textShadowColor,
        defaultTextureColor = commonData.defaultTextureColor,
        travelCaravanerColor = commonData.travelCaravanerColor,
        travelShipmasterColor = commonData.travelShipmasterColor,
        travelGuildGuideColor = commonData.travelGuildGuideColor,
        travelOtherColor = commonData.travelOtherColor,
        mouseScrollAmount = 36,
        headerBackgroundAlpha = 100,
        scrollArrowSize = 16,
        resizerSize = 16,
        textHeightMul = 0.7,
        worldMarkerShadow = false, -- deprecated
        alpha = 100, -- deprecated
        minimapAlpha = 100, -- deprecated
        thickBorders = true,
        coverHeader = true,
        headerSize = 18,
        gamepadHotkeyOverlay = true,
    },
    message = {
        transportFeatureInfoShown = 0,
        minimapFeatureInfoShown = 0,
        firstInitMenuShown = 0,
        firstInitMenuShownCurrent = 3, -- local
    }
}

this.keyToTrigger = {
    ["input.contextMenuHotkey"] = commonData.contextMenuKeyId,
    ["input.togglePinHotkey"] = commonData.togglePinKeyId,
    ["input.toggleMapTypeHotkey"] = commonData.toggleMapTypeKeyId,
    ["input.moveHistoryBackHotkey"] = commonData.moveHistoryBackKeyId,
    ["input.moveHistoryForwardHotkey"] = commonData.moveHistoryForwardKeyId,
    ["input.toggleTransportHotkey"] = commonData.toggleTransportKeyId,
    ["input.cycleTransportHotkey"] = commonData.cycleTransportKeyId,
    ["input.quickMenuHotkey"] = commonData.quickMenuKeyId,
    ["input.topMarkerHotkey"] = commonData.topMarkerKeyId,
    ["input.rightMarkerHotkey"] = commonData.rightMarkerKeyId,
    ["input.bottomMarkerHotkey"] = commonData.bottomMarkerKeyId,
    ["input.leftMarkerHotkey"] = commonData.leftMarkerKeyId,
}


---@class questGuider.config
this.data = tableLib.deepcopy(this.default)

return this