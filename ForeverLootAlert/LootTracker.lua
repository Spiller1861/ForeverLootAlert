local _, F = ...
local MAX_COUNT = 100
local pending = {}
local MAX_PENDING = 256

function F.ItemPayload(link)
    if F.IsSecret(link) or type(link) ~= "string" or #link > 1024 then return nil end
    local payload = link:match("|H(item:[%d:%-]+)|h") or link:match("^(item:[%d:%-]+)$")
    if not payload or #payload > 180 then return nil end
    local id = tonumber(payload:match("^item:(%d+):") or payload:match("^item:(%d+)$"))
    if not id or id < 1 then return nil end
    return payload, id
end

function F.ItemKey(payload)
    local fields = {}
    local data = payload:sub(6)
    for field in (data .. ":"):gmatch("(.-):") do fields[#fields + 1] = field end
    if #fields >= 9 then fields[9] = "" end
    if #fields >= 10 then fields[10] = "" end
    return (table.concat(fields, ":"):gsub(":+$", ""))
end

local function metadata(payload, quantity)
    local _, id = F.ItemPayload(payload)
    if not id then return false end
    local getItem = C_Item and C_Item.GetItemInfo or GetItemInfo
    local name, link, quality, itemLevel, minLevel, _, subType, _, equipLoc, icon,
        sellPrice, classID, subClassID, bindType, _, setID = F.Call(getItem, payload)
    if not name or not link or type(quality) ~= "number" then return nil end
    if type(equipLoc) ~= "string" or equipLoc == "" or
        equipLoc == "INVTYPE_NON_EQUIP_IGNORE" or equipLoc == "INVTYPE_NON_EQUIP" or equipLoc == "INVTYPE_AMMO" or
        classID == 6 or
        not equipLoc:match("^INVTYPE_") then return false end
    local vendorPrice = type(sellPrice) == "number" and sellPrice > 0 and sellPrice % 1 == 0 and sellPrice or nil
    return { id = id, name = name, link = link, quality = quality, icon = icon,
        subType = subType, quantity = quantity, equipLoc = equipLoc, classID = classID,
        subClassID = subClassID, bindType = bindType, minLevel = minLevel, setID = setID, itemLevel=itemLevel,
        vendorPrice = vendorPrice }
end
F.ReadItemMetadata = metadata

function F.ObservationTotal(fight, key)
    local sourceTotal, historyTotal = 0, 0
    for _, source in pairs(fight.sources) do sourceTotal = sourceTotal + (source[key] or 0) end
    for _, dropKey in pairs(fight.historyDrops) do
        if dropKey == key then historyTotal = historyTotal + 1 end
    end
    return math.min(MAX_COUNT, math.max(sourceTotal, historyTotal, fight.eventTotals[key] or 0))
end

local function queue(fight, key, payload)
    local pendingKey = fight.key .. "|" .. key
    if not pending[pendingKey] then
        local count = 0
        for _ in pairs(pending) do count = count + 1 end
        if count >= MAX_PENDING then return end
    end
    local _, itemID = F.ItemPayload(payload)
    pending[pendingKey] = { fight = fight, key = key, payload = payload, id = itemID }
    if C_Item and C_Item.RequestLoadItemDataByID then
        F.Call(C_Item.RequestLoadItemDataByID, itemID)
    end
end

local function reconcile(fight, key, payload)
    fight.pending[key] = payload
    if not fight.ended or not F.db or not F.db.enabled then return end
    local count = F.ObservationTotal(fight, key)
    local delta = count - (fight.emitted[key] or 0)
    if delta <= 0 then return end
    local item = metadata(payload, delta)
    if item == nil then queue(fight, key, payload); return end
    pending[fight.key .. "|" .. key] = nil
    fight.emitted[key] = count
    if item then F.Emit(item, fight, false) end
end

function F.FlushFight(fight)
    for key, payload in pairs(fight.pending) do reconcile(fight, key, payload) end
end

function F.ObserveSource(fight, source, payload, total, remote)
    if not F.db or not F.db.enabled or not fight or not fight.ended or type(total) ~= "number"
        or total < 1 or total > MAX_COUNT or total % 1 ~= 0 then return false end
    local valid = F.ItemPayload(payload)
    if not valid or not F.SourceCreature(source) or F.FindSource(source, fight.id, fight.time) ~= fight then
        return false
    end
    local key = F.ItemKey(payload)
    local ledger = fight.sources[source]
    if not ledger then
        local sources = 0
        for _ in pairs(fight.sources) do sources = sources + 1 end
        if sources >= 16 then return false end
        ledger = {}
        fight.sources[source] = ledger
    end
    if not ledger[key] then
        fight.observations = (fight.observations or 0) + 1
        if fight.observations > 200 then return false end
    end
    if total <= (ledger[key] or 0) then return false end
    ledger[key] = total
    F.Record("loot_source", { fight = fight.id, item = payload, count = total, remote = remote and true or false })
    reconcile(fight, key, payload)
    if not remote and F.SendSource then
        local item = metadata(payload, 1)
        if item then F.SendSource(fight, source, payload, total)
        elseif item == nil then
            fight.pendingSync = fight.pendingSync or {}
            fight.pendingSync[source .. "|" .. key] = { source=source, payload=payload, total=total }
        end
    end
    return true
end

local function captureSlots()
    if not F.db or not F.db.enabled or not F.GetContext() then return end
    local count = F.Call(GetNumLootItems)
    if type(count) ~= "number" then return end
    local snapshot, order = {}, {}
    local function collect(slot, ...)
        local payload = F.ItemPayload(F.Call(GetLootSlotLink, slot))
        if not payload then return end
        for i = 1, select("#", ...), 2 do
            local guid, quantity = select(i, ...), select(i + 1, ...)
            if not F.IsSecret(guid) and not F.IsSecret(quantity) and type(quantity) == "number"
                and quantity > 0 and quantity % 1 == 0 then
                local fight = F.FindSource(guid)
                if fight then
                    local key = guid .. "|" .. F.ItemKey(payload)
                    local entry = snapshot[key]
                    if not entry then
                        entry = { fight = fight, source = guid, payload = payload, total = 0 }
                        snapshot[key] = entry
                        order[#order + 1] = entry
                    end
                    entry.total = math.min(MAX_COUNT, entry.total + quantity)
                end
            end
        end
    end
    for slot = 1, math.min(100, count) do
        collect(slot, F.Call(GetLootSourceInfo, slot))
    end
    for _, entry in ipairs(order) do
        F.ObserveSource(entry.fight, entry.source, entry.payload, entry.total, false)
    end
end
F.CaptureLootSlots = captureSlots

local function encounterDrops(id)
    return C_LootHistory and F.Call(C_LootHistory.GetSortedDropsForEncounter, id)
end

function F.CaptureLootBaseline(fight)
    if not C_LootHistory then return end
    local stamp = F.Call(C_LootHistory.GetLootHistoryTime)
    if type(stamp) ~= "number" then return end
    fight.historyStart = stamp
    fight.baseline = {}
    local drops = encounterDrops(fight.id)
    if type(drops) == "table" then
        for _, drop in ipairs(drops) do
            if not F.IsSecret(drop) and type(drop) == "table" then
                local key = drop.lootListKey
                if not F.IsSecret(key) and type(key) == "number" then fight.baseline[key] = true end
            end
        end
    end
end

function F.ScanEncounterHistory(fight)
    if not fight or not fight.historyStart or not fight.ended or not C_LootHistory then return end
    local info = F.Call(C_LootHistory.GetInfoForEncounter, fight.id)
    local function matching(value)
        if F.IsSecret(value) or type(value) ~= "table" then return false end
        local name, id, stamp = value.encounterName, value.encounterID, value.startTime
        return not F.IsSecret(name) and not F.IsSecret(id) and not F.IsSecret(stamp) and
            name == fight.name and type(id) == "number" and type(stamp) == "number" and stamp >= fight.historyStart
    end
    if not matching(info) then
        info = nil
        local encounters = F.Call(C_LootHistory.GetAllEncounterInfos)
        if type(encounters) ~= "table" then return end
        for _, candidate in ipairs(encounters) do
            if matching(candidate) then
                if info then return end
                info = candidate
            end
        end
    end
    if not info then return end
    local id = info.encounterID
    for _, newer in ipairs(F.fights) do
        if newer == fight then break end
        if newer.map == fight.map and newer.name == fight.name and newer.historyStart
            and newer.historyStart <= info.startTime then
            return
        end
    end
    local drops = encounterDrops(id)
    if type(drops) ~= "table" then return end
    for _, drop in ipairs(drops) do
        if not F.IsSecret(drop) and type(drop) == "table" then
            local key, stamp, link = drop.lootListKey, drop.startTime, drop.itemHyperlink
            if not F.IsSecret(key) and key == nil then key = drop.lootListID end
            if not F.IsSecret(key) and not F.IsSecret(stamp) and type(key) == "number" and
                type(stamp) == "number" and stamp >= fight.historyStart and
                (id ~= fight.id or not fight.baseline[key]) and not fight.historyDrops[tostring(id) .. ":" .. key] then
                local payload = F.ItemPayload(link)
                if payload then
                    local itemKey = F.ItemKey(payload)
                    fight.historyDrops[tostring(id) .. ":" .. key] = itemKey
                    F.Record("loot_history", { fight = fight.id, item = payload })
                    reconcile(fight, itemKey, payload)
                end
            end
        end
    end
end

local function encounterLoot(id, itemID, link, quantity)
    if not F.db or not F.db.enabled or F.IsSecret(id) or F.IsSecret(itemID) or F.IsSecret(quantity) then return end
    local context = F.GetContext()
    local payload, actualID = F.ItemPayload(link)
    if not context or not payload or itemID ~= actualID or type(quantity) ~= "number" or
        quantity < 1 or quantity > MAX_COUNT or quantity % 1 ~= 0 then return end
    local fight = F.CurrentFight()
    if not fight or fight.id ~= id then fight = F.FindFight(id, context.map) end
    if not fight then return end
    local key = F.ItemKey(payload)
    fight.eventTotals[key] = math.min(MAX_COUNT, (fight.eventTotals[key] or 0) + quantity)
    F.Record("encounter_loot", { fight = id, item = payload, quantity = quantity })
    reconcile(fight, key, payload)
end

local frame = CreateFrame("Frame")
for _, event in ipairs({"LOOT_READY", "LOOT_OPENED", "START_LOOT_ROLL", "ENCOUNTER_LOOT_RECEIVED",
    "LOOT_HISTORY_UPDATE_ENCOUNTER", "LOOT_HISTORY_UPDATE_DROP", "GET_ITEM_INFO_RECEIVED", "PLAYER_ENTERING_WORLD"}) do
    pcall(frame.RegisterEvent, frame, event)
end
frame:SetScript("OnEvent", function(_, event, ...)
    if not F.db or not F.db.enabled then return end
    if event == "LOOT_READY" or event == "LOOT_OPENED" then captureSlots()
    elseif event == "ENCOUNTER_LOOT_RECEIVED" then encounterLoot(...)
    elseif event == "GET_ITEM_INFO_RECEIVED" then
        local id, success = ...
        if F.IsSecret(id) or F.IsSecret(success) or not success then return end
        for _, entry in pairs(pending) do
            if entry.id == id then reconcile(entry.fight, entry.key, entry.payload) end
        end
        for _, fight in ipairs(F.fights) do
            for key, entry in pairs(fight.pendingSync or {}) do
                local _, itemID = F.ItemPayload(entry.payload)
                if itemID == id then
                    local item = metadata(entry.payload, 1)
                    if item and F.SendSource then
                        F.SendSource(fight, entry.source, entry.payload, entry.total)
                    end
                    if item ~= nil then fight.pendingSync[key] = nil end
                end
            end
        end
    elseif event == "PLAYER_ENTERING_WORLD" then pending = {}
    elseif event == "START_LOOT_ROLL" then
        local rollID, _, handle = ...
        if not F.IsSecret(rollID) and type(rollID) == "number" then
            local link = F.Call(GetLootRollItemLink, rollID)
            if F.ItemPayload(link) then
                local latest = F.fights[1]
                local _, itemID = F.ItemPayload(link)
                F.Record("roll", { id = rollID, item = itemID, sinceEncounter = latest and GetTime() - latest.ended })
                F.Debug("START_LOOT_ROLL " .. rollID .. " " .. link ..
                    (not F.IsSecret(handle) and type(handle) == "number" and " #" .. handle or ""))
            end
        end
        local fight = F.fights[1]
        if fight and GetTime() - fight.ended <= 10 then
            F.ScanEncounterHistory(fight)
            captureSlots()
        end
    else
        local id = ...
        local context = F.GetContext()
        if not F.IsSecret(id) and context then
            local direct = F.FindFight(id, context.map)
            if direct then F.ScanEncounterHistory(direct)
            else
                for _, fight in ipairs(F.fights) do
                    if GetTime() - fight.ended <= 30 then F.ScanEncounterHistory(fight) end
                end
            end
        end
    end
end)

