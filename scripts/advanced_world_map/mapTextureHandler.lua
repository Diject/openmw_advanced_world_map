local vfs = require("openmw.vfs")
local markup = require("openmw.markup")
local core = require("openmw.core")
local ui = require("openmw.ui")
local util = require("openmw.util")

local log = require("scripts.advanced_world_map.utils.log")

local commonData = require("scripts.advanced_world_map.common")
local eventSys = require("scripts.advanced_world_map.eventSys")

local config = require("scripts.advanced_world_map.config.config")

local mapData = require("scripts.advanced_world_map.mapDataHandler")


---@class advancedWorldMap.mapImageInfo
---@field version integer
---@field time integer
---@field file string
---@field width integer
---@field height integer
---@field tileSize integer?
---@field pixelsPerCell integer
---@field gridX {min : integer, max : integer}
---@field gridY {min : integer, max : integer}
---@field bColor number[]?
---@field textures table<string, number>?
---@field ext string?

---@class advancedWorldMap.localCellInfo
---@field mX integer?
---@field mY integer
---@field nA number
---@field width integer
---@field height integer
---@field ext string?

---@class advancedWorldMap.localCellInfoV2
---@field v integer
---@field oX integer
---@field oY integer
---@field nA number
---@field wT integer
---@field hT integer
---@field tS integer?
---@field tSc number?
---@field ext string?
---@field mBnds {min : number[], max : number[]}

local this = {}


local directories = {
    [commonData.dataInitializerTypes[2]] = commonData.customMapDir,
    [commonData.dataInitializerTypes[3]] = commonData.questDataMapDir,
    [commonData.dataInitializerTypes[4]] = commonData.defaultTRMapDir,
    [commonData.dataInitializerTypes[5]] = commonData.defaultBaseMapDir,
}


---@type string?
this.mapImagePath = nil
---@type advancedWorldMap.mapImageInfo?
this.mapInfo = nil
---@type string?
this.mapDir = nil

---@type string?
this.tilemapDir = nil
---@type advancedWorldMap.mapImageInfo?
this.tilemapInfo = nil
---@type string?
this.tilemapAltDir = nil

---@type table<string, boolean|any>
this.localMapTextureCache = {}

this.localCellTextureCache = {}

this.worldTextureCache = {}

---@type table<string, advancedWorldMap.localCellInfo|advancedWorldMap.localCellInfoV2>
this.localCellInfo = {}

this.localTextureExtension = ".png"
this.isLocalTextureExtensionPng = true

local ss, err = pcall(function ()
    if vfs.fileExists(commonData.localMapTexturesDir.."tInfo.yaml") then
        local tInfo = markup.loadYaml(commonData.localMapTexturesDir.."tInfo.yaml")
        this.localTextureExtension = tInfo.ext
        this.isLocalTextureExtensionPng = tInfo.ext == ".png"
    end
end)
if not ss then print(err) end


---@return string?
---@return advancedWorldMap.mapImageInfo?
---@return string?
local function getMapImage(dirPath)
    local mapInfo
    local imagePath

    local mapInfoPath = dirPath.."mapInfo.yaml"

    if vfs.fileExists(mapInfoPath) then
        local s, res = pcall(function ()
            mapInfo = markup.loadYaml(mapInfoPath)
            local path = dirPath..mapInfo.file
            if vfs.fileExists(path) then
                imagePath = path
            end
        end)
    else
        return
    end

    return imagePath, mapInfo, dirPath
end


local function setWorldMapInfo(mapInfo, dirPath, mapImagePath, internal)
    if dirPath and config.data.data.useTilemap and vfs.fileExists(dirPath..commonData.tilemapSubDir.."mapInfo.yaml") then
        dirPath = dirPath..commonData.tilemapSubDir
        mapInfo = markup.loadYaml(dirPath.."mapInfo.yaml")
    end
    local eventData = {imagePath = mapImagePath, mapInfo = mapInfo, dirPath = dirPath, internal = internal}
    eventSys.triggerEvent(eventSys.EVENT.onWorldMapTextureInit, eventData)

    if eventData.mapInfo and eventData.dirPath then
        this.mapImagePath = eventData.imagePath
        this.mapDir = eventData.dirPath
        this.mapInfo = eventData.mapInfo
        log("World map image initialized from: "..eventData.dirPath)
        return true
    end
    return false
end


---@return boolean
local function initMapImage(initializerType)
    local imagePath, mapInfo, dirPath

    local function doWork()
        if initializerType == commonData.dataInitializerTypes[2] then
            imagePath, mapInfo, dirPath = getMapImage(commonData.customMapDir)
        elseif initializerType == commonData.dataInitializerTypes[3] then
            imagePath, mapInfo, dirPath = getMapImage(commonData.questDataMapDir)
        elseif initializerType == commonData.dataInitializerTypes[4] then
            imagePath, mapInfo, dirPath = getMapImage(commonData.defaultTRMapDir)
        elseif initializerType == commonData.dataInitializerTypes[5] then
            imagePath, mapInfo, dirPath = getMapImage(commonData.defaultBaseMapDir)
        elseif initializerType == commonData.dataInitializerTypes[1] then
            local mapGridArea = 1
            if mapData.grid then
                mapGridArea = (mapData.grid.max.x - mapData.grid.min.x) * (mapData.grid.max.y - mapData.grid.min.y)
            end

            do
                local path, info = getMapImage(commonData.customMapDir)
                if info then
                    local area = (info.gridX.max - info.gridX.min) * (info.gridY.max - info.gridY.min)
                    local v = area / mapGridArea
                    if v > 0.75 then
                        imagePath = path
                        mapInfo = info
                        dirPath = commonData.customMapDir
                        return
                    end
                end
            end

            local data = {}
            for id, dir in pairs(directories) do
                local path, info = getMapImage(dir)
                if info then
                    local area = (info.gridX.max - info.gridX.min) * (info.gridY.max - info.gridY.min)
                    table.insert(data, {path, info, area / mapGridArea, dir})
                end
            end

            table.sort(data, function (a, b)
                return (a[3] < b[3]) or (a[3] == b[3] and (a[2].time or 0) > (b[2].time or 0))
            end)

            for _, dt in ipairs(data) do
                local v = dt[3] or 0
                if v > 0.9 then
                    imagePath = dt[1]
                    mapInfo = dt[2]
                    dirPath = dt[4]
                    break
                end
            end

            if not mapInfo then
                if next(data) then
                    local dt = data[#data]
                    imagePath = dt[1]
                    mapInfo = dt[2]
                    dirPath = dt[4]
                end
            end
        end
    end

    doWork()

    return setWorldMapInfo(mapInfo, dirPath, imagePath, true)
end


function this.setWorldMapInfo(mapInfo, dirPath, mapImagePath)
    return setWorldMapInfo(mapInfo, dirPath, mapImagePath, false)
end


function this.init()
    if initMapImage(config.data.data.initializer) then
        return true
    end

    if config.data.data.initializer ~= commonData.dataInitializerTypes[1] and
            config.data.data.initializer ~= commonData.dataInitializerTypes[6] and
            initMapImage(commonData.dataInitializerTypes[1]) then
        return true
    end

    log("Map image wasn't set up")
    this.mapImagePath = nil
    this.mapInfo = nil
    return false
end


local function findTilemap(path)
    if not path then return end

    if string.find(path, commonData.tilemapSubDir, 1, true) and
            vfs.fileExists(path.."mapInfo.yaml") then
        local mapInfo = markup.loadYaml(path.."mapInfo.yaml")
        return path, mapInfo

    elseif vfs.fileExists(path..commonData.tilemapSubDir.."mapInfo.yaml") then
        path = path..commonData.tilemapSubDir
        local mapInfo = markup.loadYaml(path.."mapInfo.yaml")
        return path, mapInfo
    end
end


function this.initTilemap()
    local dirPath, mapInfo = findTilemap(this.mapDir)
    if not dirPath or not mapInfo and config.data.data.altExMapPath then
        dirPath, mapInfo = findTilemap(config.data.data.altExMapPath)
    end

    local eventData = {mapInfo = mapInfo, dirPath = dirPath, dirPathAlt = nil}
    eventSys.triggerEvent(eventSys.EVENT.onTileMapTextureInit, eventData)

    if eventData.dirPath and eventData.mapInfo then
        this.tilemapDir = eventData.dirPath
        this.tilemapInfo = eventData.mapInfo
        this.tilemapAltDir = eventData.dirPathAlt
    else
        this.tilemapDir = nil
        this.tilemapInfo = nil
        this.tilemapAltDir = nil
    end
end



---@return any texture
---@return boolean? wasInCache
function this.getLocalMapTexture(gridX, gridY)
    local id = string.format("(%d,%d)", gridX, gridY)

    if this.localMapTextureCache[id] then return this.localMapTextureCache[id] ~= true and this.localMapTextureCache[id] or nil, true end

    local eventData = {gridX = gridX, gridY = gridY, path = string.format("%s%s", commonData.localMapTexturesDir, id)}
    eventSys.triggerEvent(eventSys.EVENT.onWorldMapLocalTextureGet, eventData)

    local path = eventData.path..this.localTextureExtension
    local exists = vfs.fileExists(path)

    if not exists and not this.isLocalTextureExtensionPng then
        path = eventData.path..".png"
    end

    if not vfs.fileExists(path) then
        this.localMapTextureCache[id] = true
        return
    end

    local texture = ui.texture{ path = path }
    this.localMapTextureCache[id] = texture

    return texture
end


function this.isWorldLocalMapTextureExists(gridX, gridY)
    local id = string.format("(%d,%d)", gridX, gridY)
    local cacheVal = this.localMapTextureCache[id]
    if cacheVal == true then
        return false
    elseif cacheVal then
        return true
    end

    local texture = this.getLocalMapTexture(gridX, gridY)

    return texture ~= nil
end


function this.isLocalWorldMapTextureInCache(gridX, gridY)
    return this.localMapTextureCache[string.format("(%d,%d)", gridX, gridY)] ~= nil
end


function this.getLocalCellInfo(cellId)
    if this.localCellInfo[cellId] then
        return this.localCellInfo[cellId]
    end

    local path = string.format("%s%s.yaml", commonData.localMapTexturesDir, cellId:gsub(":", ""))
    if not vfs.fileExists(path) then
        this.localCellInfo[cellId] = {} ---@diagnostic disable-line: missing-fields
    else
        this.localCellInfo[cellId] = markup.loadYaml(path)
    end

    return this.localCellInfo[cellId]
end


function this.getLocalCellMapTextures(cellId)
    if this.localCellTextureCache[cellId] then
        return this.localCellTextureCache[cellId]
    end

    local cellInfo = this.getLocalCellInfo(cellId)
    if not cellInfo.oX and not cellInfo.mX then return end

    local res = {}

    if cellInfo.v == 2 then
        local path = string.format("%s%s%s", commonData.localMapTexturesDir, cellId:gsub(":", ""), cellInfo.ext or ".png")

        if vfs.fileExists(path) then
            local texture = ui.texture{ path = path }
            res[1] = {[1] = texture}
        end

    else
        for y = 1, cellInfo.height do
            local arr = {}
            for x = 1, cellInfo.width do
                local path = string.format("%s%s [%d,%d]%s", commonData.localMapTexturesDir, cellId:gsub(":", ""), x - 1, y - 1,
                    cellInfo.ext or ".png")

                if vfs.fileExists(path) then
                    local texture = ui.texture{ path = path }
                    arr[x] = texture
                end
            end
            res[y] = arr
        end
    end

    this.localCellTextureCache[cellId] = res
    return res
end


function this.isLocalCellTextureInCache(cellId)
    return this.localCellTextureCache[cellId] ~= nil
end


function this.clearInteriorTextureCache()
    for i, _ in pairs(this.localCellTextureCache) do
        this.localCellTextureCache[i] = nil
    end
    for i, _ in pairs(this.localCellInfo) do
        this.localCellInfo[i] = nil
    end
end


function this.getWorldMapTexture()
    if not this.mapImagePath or not vfs.fileExists(this.mapImagePath) then return end

    if this.worldTextureCache[this.mapImagePath] then
        return this.worldTextureCache[this.mapImagePath]
    end

    local texture = ui.texture{ path = this.mapImagePath }
    this.worldTextureCache[this.mapImagePath] = texture
    return texture
end


function this.isWorldMapTextureInCache()
    return this.worldTextureCache[this.mapImagePath or ""] ~= nil
end


local function getV2TexturePath(mapInfo, dir, x, y)
    local fName = ("(%d,%d)"):format(x, y)
    local fNameExt = fName..(mapInfo.ext or ".png")
    local path
    if mapInfo.textures and not mapInfo.textures[fNameExt] then
        path = ""
    else
        path = dir..fNameExt
    end
    return path, fName
end


function this.getWorldMapTextureV2(x, y)
    if not this.mapDir then return end
    local path, fName = getV2TexturePath(this.mapInfo, this.mapDir, x, y)

    if this.worldTextureCache[fName] then
        return this.worldTextureCache[fName]
    end

    local eventData = {x = x, y = y, path = path, mapInfo = this.mapInfo}
    eventSys.triggerEvent(eventSys.EVENT.onWorldMapTextureGet, eventData)

    if not vfs.fileExists(eventData.path) then return end

    local texture = ui.texture{ path = eventData.path }
    this.worldTextureCache[fName] = texture
    return texture
end


function this.getWorldMapTextureV2_alt(x, y)
    local dataConfig = config.data.data
    if not dataConfig.altExMapPath then return end

    local path, fName = getV2TexturePath(dataConfig.altExMapInfo, dataConfig.altExMapPath, x, y)

    local cacheKey = "a"..fName
    if this.worldTextureCache[cacheKey] then
        return this.worldTextureCache[cacheKey]
    end

    local eventData = {x = x, y = y, path = path, mapInfo = dataConfig.altExMapInfo}
    eventSys.triggerEvent(eventSys.EVENT.onWorldMapOverlayTextureGet, eventData)

    if not vfs.fileExists(eventData.path) then return end

    local texture = ui.texture{ path = eventData.path }
    this.worldTextureCache[cacheKey] = texture
    return texture
end


function this.isWorldMapTextureV2InCache(x, y)
    return this.worldTextureCache[string.format("(%d,%d)", x, y)] ~= nil
end


---@return number?
function this.getTilemapTileGridSize()
    if not this.tilemapDir or not this.tilemapInfo then return end

    ---@type advancedWorldMap.mapImageInfo
    local mapInfo = this.tilemapInfo
    local pixelsPerCell = mapInfo.pixelsPerCell
    local tileSize = mapInfo.tileSize or (pixelsPerCell * 16)
    local tileGridSize = tileSize / pixelsPerCell

    return tileGridSize
end


---@return {tx: number, ty: number, s: number, e: number, t: any}[]?
function this.getTilemapRowTextures(sGrX, eGrX, grY)
    if not this.tilemapDir or not this.tilemapInfo then return end

    ---@type advancedWorldMap.mapImageInfo
    local mapInfo = this.tilemapInfo
    local pixelsPerCell = mapInfo.pixelsPerCell
    local tileSize = mapInfo.tileSize or (pixelsPerCell * 16)
    local tileGridSize = tileSize / pixelsPerCell
    local yTile = math.floor(grY / tileGridSize)

    local res = {}
    local p = sGrX * pixelsPerCell
    local ep = (eGrX + 1) * pixelsPerCell
    local offsetY = tileSize * (1 - (grY % tileGridSize) / tileGridSize)
    for i = math.floor(sGrX / tileGridSize), math.floor(eGrX / tileGridSize) do
        local cacheId = string.format("_t_%d_%d", i, yTile)
        local path = this.worldTextureCache[cacheId]

        if type(path) ~= "boolean" then
            if not path then
                if this.tilemapAltDir then
                    path = ("%s(%d,%d)%s"):format(this.tilemapAltDir, i, yTile, this.tilemapInfo.ext or ".png")
                    if not vfs.fileExists(path) then
                        path = nil
                    else
                        this.worldTextureCache[cacheId] = path
                    end
                end
            end
            if not path then
                path = getV2TexturePath(this.tilemapInfo, this.tilemapDir, i, yTile)
                if not vfs.fileExists(path) then
                    path = nil
                    this.worldTextureCache[cacheId] = false
                else
                    this.worldTextureCache[cacheId] = path
                end
            end

            if path then
                local tL = i * tileSize
                local tR = tL + tileSize
                local s = math.max(p, tL)
                local e = math.min(ep, tR)

                table.insert(res, {
                    s = s / pixelsPerCell,
                    e = e / pixelsPerCell,
                    t = ui.texture{ path = path, offset = util.vector2(s % tileSize, offsetY - pixelsPerCell), size = util.vector2(e - s, pixelsPerCell)}
                })

                p = e
            end
        end
    end

    return res
end


function this.clearWorldMapTextureCache()
    for i, _ in pairs(this.worldTextureCache) do
        this.worldTextureCache[i] = nil
    end
end


return this