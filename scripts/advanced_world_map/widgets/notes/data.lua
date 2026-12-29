local util = require("openmw.util")
local playerRef = require("openmw.self")
local NPC = require("openmw.types").NPC
local storage = require("openmw.storage")
local vfs = require("openmw.vfs")
local ui = require("openmw.ui")

local commonData = require("scripts.advanced_world_map.common")
local localStorage = require("scripts.advanced_world_map.storage.localStorage")
local mapDataHandler = require("scripts.advanced_world_map.mapDataHandler")
local tableLib = require("scripts.advanced_world_map.utils.table")
local celllLib = require("scripts.advanced_world_map.utils.cell")

local config = require("scripts.advanced_world_map.config.config")


local this = {}

this.data = nil
---@type table<string, table<string, advancedWorldMap.widget.notes.data.doorMarkerData>>
this.doors = nil


local function getDataTable()
    return this.data
end

local function getDoorTable()
    return this.doors
end


function this.getMarkerId(plName, cellId, pos)
    return string.format("%s_%s_%d_%d", plName or NPC.record(playerRef.recordId).name, cellId or commonData.exteriorMapId, pos.x, pos.y)
end


local function getOldDataTable()
    if not localStorage.isPlayerStorageReady() then return end

    local data = localStorage.data[commonData.notesFieldId]
    localStorage.data[commonData.notesFieldId] = nil

    if data then
        local newData = {}
        for cellId, cellData in pairs(data) do
            newData[cellId] = {}
            for id, dt in pairs(cellData) do
                dt.plName = NPC.record(playerRef.recordId).name or ""
                local nId = this.getMarkerId(dt.plName, cellId, dt.pos)
                newData[cellId][nId] = dt
            end
        end
        return newData
    end
end


---@class advancedWorldMap.widget.notes.data.markerData
---@field cellId string?
---@field pos Vector2
---@field name string?
---@field descr string?
---@field colorId integer?
---@field nameColorId integer?
---@field namePosId integer?
---@field plName string?
---@field icon string?
---@field size number?
---@field onWorldMap boolean?

---@class advancedWorldMap.widget.notes.data.doorMarkerData
---@field cellId string?
---@field dCellId string
---@field dHash string
---@field pos Vector2
---@field name string?
---@field descr string?
---@field colorId integer?
---@field nameColorId integer?
---@field plName string?
---@field icon string?

---@class advancedWorldMap.widget.notes.data.addMarkerDataParams
---@field cellId string?
---@field pos Vector2
---@field name string?
---@field descr string?
---@field colorId integer?
---@field nameColorId integer?
---@field namePosId integer?
---@field plName string?
---@field icon string?
---@field size number?
---@field onWorldMap boolean?

this.colors = {
    commonData.defaultColor,
    util.color.rgb(1, 0, 0),
    util.color.rgb(0, 1, 0),
    util.color.rgb(0, 0, 1),
    util.color.rgb(1, 1, 0),
    util.color.rgb(1, 0, 1),
    util.color.rgb(0, 1, 1),
    util.color.rgb(1, 1, 1),
}


this.markerSizeNames = {
    "S",
    "M",
    "L",
    "X1",
    "X2",
    "X3",
}


---@param params advancedWorldMap.widget.notes.data.addMarkerDataParams|advancedWorldMap.widget.notes.data.markerData
---@param onWorldMap boolean?
---@return advancedWorldMap.widget.notes.data.markerData?
function this.addMarkerData(params, onWorldMap)
    local cellId = params.cellId or commonData.exteriorMapId
    local id = this.getMarkerId(params.plName, cellId, params.pos)

    local dataTable = getDataTable()
    if not dataTable then return end

    dataTable[cellId] = dataTable[cellId] or {}
    local dt = {
        cellId = params.cellId,
        pos = params.pos,
        name = params.name,
        descr = params.descr,
        colorId = params.colorId,
        nameColorId = params.nameColorId,
        namePosId = params.namePosId,
        plName = params.plName,
        icon = params.icon,
        size = params.size,
        onWorldMap = params.onWorldMap
    }
    if onWorldMap ~= nil then
        params.onWorldMap = onWorldMap
        dt.onWorldMap = onWorldMap
    end
    dataTable[cellId][id] = dt

    return dt
end


---@param params advancedWorldMap.widget.notes.data.doorMarkerData
---@return advancedWorldMap.widget.notes.data.doorMarkerData?
function this.addDoorMarkerData(params)
    local dataTable = getDoorTable()
    if not dataTable then return end

    if not params.dHash then return end
    dataTable[params.dHash] = dataTable[params.dHash] or {}

    if not params.plName then return end
    dataTable[params.dHash][params.plName] = params

    return params
end


---@param id string
---@param cellId string?
---@return advancedWorldMap.widget.notes.data.markerData?
function this.getMarkerData(id, cellId)
    local dataTable = getDataTable()
    if not dataTable then return end

    cellId = cellId or commonData.exteriorMapId

    if not dataTable[cellId] then return end

    return dataTable[cellId][id]
end


---@param data advancedWorldMap.widget.notes.data.markerData
function this.getMarkerDataAlt(data)
    local dataTable = getDataTable()
    if not dataTable then return end

    local cellId = data.cellId or commonData.exteriorMapId
    local id = this.getMarkerId(data.plName, cellId, data.pos)

    return this.getMarkerData(id, cellId)
end


---@param doorHash string
---@return table<string, advancedWorldMap.widget.notes.data.doorMarkerData>? ret by player name
function this.getDoorData(doorHash)
    local dataTable = getDoorTable()
    if not dataTable then return end

    return dataTable[doorHash]
end

---@param doorHash string
---@param plName string
---@return advancedWorldMap.widget.notes.data.doorMarkerData[]? ret
function this.getSortedDoorData(doorHash, plName)
    local doorData = this.getDoorData(doorHash)
    if not doorData then return end

    local ret = {}
    local currentPlData = doorData[plName]
    if currentPlData then
        table.insert(ret, currentPlData)
    end
    for plN, dt in pairs(doorData) do
        if plN ~= plName then
            table.insert(ret, dt)
        end
    end

    return next(ret) and ret or nil
end

---@param doorHash string
---@param plName string
---@return advancedWorldMap.widget.notes.data.doorMarkerData?
function this.getCurrentDoorData(doorHash, plName, returnPlayer, returnAny)
    local dt = this.getDoorData(doorHash)
    if not dt then return end

    local plDt = returnPlayer and dt[plName] or nil
    if plDt then
        return plDt
    elseif returnAny then
        for _, d in pairs(dt) do
            if d.plName ~= plName then
                return d
            end
        end
    end
end


---@param id string
---@param cellId string?
function this.removeMarkerData(id, cellId)
    local dataTable = getDataTable()
    if not dataTable then return end

    cellId = cellId or commonData.exteriorMapId

    if not dataTable[cellId] then return end

    dataTable[cellId][id] = nil
end


---@param doorHash string
---@param plName string
function this.removeDoorMarkerData(doorHash, plName)
    local dataTable = getDoorTable()
    if not dataTable then return end

    local dt = dataTable[doorHash]
    if not dt then return end

    dt[plName] = nil
end


---@param data advancedWorldMap.widget.notes.data.markerData|advancedWorldMap.widget.notes.data.doorMarkerData
function this.removeMarkerDataAlt(data)
    local dataTable = getDataTable()
    if not dataTable then return end

    if data.dHash then
        return data.plName and this.removeDoorMarkerData(data.dHash, data.plName)
    end

    local cellId = data.cellId or commonData.exteriorMapId
    local id = this.getMarkerId(data.plName, cellId, data.pos)

    return this.removeMarkerData(id, cellId)
end


---@param cellId string? nil for exterior map
function this.hasCellNotes(cellId)
    local dataTable = getDataTable()
    if not dataTable then return false end

    cellId = cellId or commonData.exteriorMapId

    if not dataTable[cellId] then return false end

    return next(dataTable[cellId]) ~= nil
end


---@param cellId string? nil for exterior map
function this.getCellData(cellId)
    local dataTable = getDataTable()
    if not dataTable then return false end

    cellId = cellId or commonData.exteriorMapId

    if not dataTable[cellId] then return false end

    return dataTable[cellId]
end


---@param cellId string?
---@return fun(): (cellId: string, id: string, data: advancedWorldMap.widget.notes.data.markerData)
function this.getCellIterator(cellId)
    local dataTable = getDataTable()
    if not dataTable then return coroutine.wrap(function() end) end

    local function iterator()
        cellId = cellId or commonData.exteriorMapId

        for id, markerData in pairs(dataTable[cellId] or {}) do
            coroutine.yield(cellId, id, markerData)
        end

    end

    return coroutine.wrap(iterator)
end


---@return fun(): (cellId: string, id: string, data: advancedWorldMap.widget.notes.data.markerData|advancedWorldMap.widget.notes.data.doorMarkerData)
function this.getIterator()
    local dataTable = getDataTable()
    if not dataTable then return coroutine.wrap(function() end) end
    local doorTable = getDoorTable() or {}

    local function iterator()
        for cellId, cellData in pairs(dataTable) do
            for id, markerData in pairs(cellData) do
                coroutine.yield(cellId, id, markerData)
            end
        end

        for hash, dt in pairs(doorTable) do
            for plId, markerData in pairs(dt) do
                coroutine.yield(markerData.cellId, hash, markerData)
            end
        end
    end

    return coroutine.wrap(iterator)
end


---@return string[]
function this.getCharacterNames()
    local dataTable = getDataTable()
    if not dataTable then return {} end
    local doorTable = getDoorTable() or {}

    local names = {}
    for cellId, cellData in pairs(dataTable) do
        for id, markerData in pairs(cellData) do
            if markerData.plName then
                names[markerData.plName] = true
            end
        end
    end
    for h, dDt in pairs(doorTable) do
        for plName, _ in pairs(dDt) do
            names[plName] = true
        end
    end

    return tableLib.keys(names)
end


---@param dt advancedWorldMap.widget.notes.data.markerData|advancedWorldMap.widget.notes.data.doorMarkerData
---@return string
function this.getPosText(dt)
    local cellId = not dt.cellId and celllLib.getCellIdByPos(dt.pos) or dt.cellId
    local str = string.format("%s (%d, %d)", mapDataHandler.cellNameById[cellId] or "", dt.pos.x, dt.pos.y)
    return str
end


---@param dt advancedWorldMap.widget.notes.data.markerData|advancedWorldMap.widget.notes.data.doorMarkerData
---@param includeCellPos boolean? default=true
---@param insertLineBreaks boolean? default=true
function this.getDataText(dt, includeCellPos, insertLineBreaks, includeDoorName)
    local text = ""
    if dt.name and dt.name ~= "" and (not dt.dHash or includeDoorName) then
        text = text.."#"..(this.colors[dt.nameColorId or 1] or config.data.ui.defaultColor):asHex()..dt.name.."#"..config.data.ui.defaultColor:asHex()
    elseif includeDoorName and dt.dHash and mapDataHandler.isInitialized() then
        local cellEntrances = mapDataHandler.entrances[dt.dCellId or ""]
        for _, eDt in pairs(cellEntrances) do
            if eDt.dHash == dt.dHash then
                local dName = eDt.name or ""
                text = text.."#"..(this.colors[dt.nameColorId or 1] or config.data.ui.defaultColor):asHex()..dName.."#"..config.data.ui.defaultColor:asHex()
                break
            end
        end
    end
    if dt.descr and dt.descr ~= "" then
        text = text ~= "" and text..(insertLineBreaks ~= false and "\n\n" or "\n") or text
        text = text..dt.descr
    end
    if includeCellPos ~= false then
        text = text ~= "" and text..(insertLineBreaks ~= false and "\n\n" or "\n") or text
        local cellId = not dt.cellId and celllLib.getCellIdByPos(dt.pos) or dt.cellId
        local str = string.format("%s (%d, %d)", mapDataHandler.cellNameById[cellId] or "", dt.pos.x, dt.pos.y)
        text = text..str
    end

    return text
end


---@param dt advancedWorldMap.widget.notes.data.doorMarkerData
---@return string? name
---@return any? nameColor
---@return any? icon
---@return any? iconColor
function this.getDoorDataParams(dt)
    local name = dt.name
    local nColor = dt.nameColorId and this.colors[dt.nameColorId] or nil
    local icon = dt.icon and vfs.fileExists(dt.icon) and ui.texture{ path = dt.icon }
    local iconColor = dt.colorId and this.colors[dt.colorId] or nil
    return name, nColor, icon, iconColor
end


function this.loadData()
    local notesStorage = storage.playerSection(commonData.notesStorageName)
    local dt = notesStorage:asTable() or {}
    this.data = dt[commonData.notesFieldId] or {}

    this.doors = storage.playerSection(commonData.doorNotesStorageName):asTable() or {}

    local oldData = getOldDataTable()
    if oldData then
        tableLib.addMissing(this.data, oldData)
    end
end


function this.saveData()
    local notesStorage = storage.playerSection(commonData.notesStorageName)
    notesStorage:set(commonData.notesFieldId, this.data)
end

---@param doorHash string?
function this.saveDoorData(doorHash)
    local doorNotesStorage = storage.playerSection(commonData.doorNotesStorageName)
    if doorHash then
        if next(this.doors[doorHash] or {}) then
            doorNotesStorage:set(doorHash, this.doors[doorHash])
        else
            doorNotesStorage:set(doorHash, nil)
        end
    else
        for dh, dt in pairs(this.doors) do
            doorNotesStorage:set(dh, dt)
        end
    end
end


return this