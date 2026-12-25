local addonName = ...
local frame = CreateFrame("Frame")
local PREFIX = "FLootProbe1"
local MAX_RECORDS = 3000
local db, session
local registeredPrefix
local lastPing
local encounter
local observedItems = {}
local recordedHistory = {}
local function secret(v)
    return type(issecretvalue) == "function" and issecretvalue(v)
end

local events = {
    "ENCOUNTER_START", "ENCOUNTER_END", "ENCOUNTER_LOOT_RECEIVED",
    "START_LOOT_ROLL", "LOOT_READY", "LOOT_OPENED", "LOOT_CLOSED",
    "CHAT_MSG_LOOT", "CHAT_MSG_ADDON", "GET_ITEM_INFO_RECEIVED",
    "PLAYER_ENTERING_WORLD", "LOOT_SLOT_CLEARED", "CANCEL_LOOT_ROLL",
    "LOOT_HISTORY_UPDATE_ENCOUNTER", "LOOT_HISTORY_UPDATE_DROP",
}

local function value(v)
    if secret(v) then return "<secret>" end
    if v == nil then return "<nil>" end
    local ok, result = pcall(tostring, v)
    return ok and result:sub(1, 1024) or "<unavailable>"
end

local function pack(...)
    local result = {}
    for i = 1, select("#", ...) do
        result[i] = value(select(i, ...))
    end
    return result
end

local function invoke(fn, ...)
    if type(fn) ~= "function" then return false, "missing" end
    return pcall(fn, ...)
end

local function record(kind, fields)
    if not session or not db.active then return end
    if #session.records >= MAX_RECORDS then
        session.dropped = session.dropped + 1
        return
    end
    fields = fields or {}
    fields.kind = kind
    fields.time = GetTime()
    fields.wallTime = time()
    session.records[#session.records + 1] = fields
end

local function probe(name, fn, ...)
    local result = pack(invoke(fn, ...))
    record("api", { name = name, args = pack(...), returns = result })
end

local function itemInfo(link)
    if secret(link) or type(link) ~= "string" then return end
    local itemID = link:match("item:(%d+)")
    if not itemID then return end
    observedItems[tonumber(itemID)] = true
    record("item", { id = itemID, link = value(link) })
    probe("C_Item.GetItemInfo", C_Item and C_Item.GetItemInfo, link)
    probe("GetItemInfo", GetItemInfo, link)
end

local function snapshotLoot(event)
    local ok, count = invoke(GetNumLootItems)
    record("loot_snapshot", { event = event, returns = pack(ok, count),
        target = pack(invoke(UnitGUID, "target")), encounter = encounter })
    if not ok or secret(count) or type(count) ~= "number" then return end
    for slot = 1, math.min(count, 100) do
        probe("GetLootSlotInfo", GetLootSlotInfo, slot)
        probe("GetLootSourceInfo", GetLootSourceInfo, slot)
        probe("GetLootSlotType", GetLootSlotType, slot)
        local linkOK, link = invoke(GetLootSlotLink, slot)
        record("api", { name = "GetLootSlotLink", args = pack(slot),
            returns = pack(linkOK, link) })
        if linkOK then itemInfo(link) end
    end
end

local function context()
    probe("GetInstanceInfo", GetInstanceInfo)
    probe("IsInInstance", IsInInstance)
    probe("GetLootMethod", GetLootMethod)
end

local function lookupHistory(trigger)
    if not C_LootHistory then return end
    local clockOK, currentTime = invoke(C_LootHistory.GetLootHistoryTime)
    local ok, infos = invoke(C_LootHistory.GetAllEncounterInfos)
    record("loot_history", { event=trigger, clock=pack(clockOK, currentTime), returns=pack(ok, infos) })
    if not ok or secret(infos) or type(infos) ~= "table" then return end
    for index, info in ipairs(infos) do
        if index > 10 then break end
        if not secret(info) and type(info) == "table" then
            local id = info.encounterID
            local infoArgs = pack(id, info.encounterName, info.startTime, info.duration)
            local signature = table.concat(infoArgs, "|")
            if not recordedHistory[signature] then
                recordedHistory[signature] = true
                record("loot_history_encounter", { args=infoArgs })
            end
            if not secret(id) and type(id) == "number" then
                local dropOK, drops = invoke(C_LootHistory.GetSortedDropsForEncounter, id)
                record("loot_history_drops", { encounterID=value(id), returns=pack(dropOK, drops) })
                if dropOK and not secret(drops) and type(drops) == "table" then
                    for dropIndex, drop in ipairs(drops) do
                        if dropIndex > 50 then break end
                        if not secret(drop) and type(drop) == "table" then
                            local dropArgs = pack(drop.lootListKey, drop.itemHyperlink, drop.startTime, drop.duration)
                            local dropSignature = value(id) .. "|" .. table.concat(dropArgs, "|")
                            if not recordedHistory[dropSignature] then
                                recordedHistory[dropSignature] = true
                                record("loot_history_drop", { encounterID=value(id), args=dropArgs })
                            end
                        end
                    end
                end
            end
        end
    end
end

local function apiInventory()
    local apis = {
        { "GetNumLootItems", GetNumLootItems },
        { "GetLootSlotInfo", GetLootSlotInfo },
        { "GetLootSlotLink", GetLootSlotLink },
        { "GetLootSourceInfo", GetLootSourceInfo },
        { "GetLootSlotType", GetLootSlotType },
        { "GetLootRollItemLink", GetLootRollItemLink },
        { "C_Item.GetItemInfo", C_Item and C_Item.GetItemInfo },
        { "GetItemInfo", GetItemInfo },
        { "C_ChatInfo.RegisterAddonMessagePrefix", C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix },
        { "C_ChatInfo.SendAddonMessage", C_ChatInfo and C_ChatInfo.SendAddonMessage },
        { "RegisterAddonMessagePrefix", RegisterAddonMessagePrefix },
        { "SendAddonMessage", SendAddonMessage },
        { "GetLootMethod", GetLootMethod },
        { "C_LootHistory.GetAllEncounterInfos", C_LootHistory and C_LootHistory.GetAllEncounterInfos },
        { "C_LootHistory.GetInfoForEncounter", C_LootHistory and C_LootHistory.GetInfoForEncounter },
        { "C_LootHistory.GetSortedDropsForEncounter", C_LootHistory and C_LootHistory.GetSortedDropsForEncounter },
        { "C_Item.GetItemStats", C_Item and C_Item.GetItemStats },
        { "C_Item.GetItemSpecInfo", C_Item and C_Item.GetItemSpecInfo },
        { "C_SpecializationInfo.GetSpecializationInfo", C_SpecializationInfo and C_SpecializationInfo.GetSpecializationInfo },
    }
    for _, api in ipairs(apis) do
        record("availability", { name = api[1], type = type(api[2]) })
    end
    local register = C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix
    if type(register) ~= "function" then register = RegisterAddonMessagePrefix end
    local ok, result = invoke(register, PREFIX)
    registeredPrefix = ok and not secret(result) and
        (result == true or result == nil or result == 0 or result == 1)
    record("prefix", { returns = pack(ok, result), prefix = PREFIX })
end

local function start()
    if session and db.active then return end
    encounter = nil
    observedItems = {}
    recordedHistory = {}
    db.active = true
    session = { build = pack(invoke(GetBuildInfo)), locale = value(GetLocale()),
        started = time(), records = {}, dropped = 0 }
    db.sessions[#db.sessions + 1] = session
    while #db.sessions > 5 do table.remove(db.sessions, 1) end
    for _, event in ipairs(events) do
        record("register", { event = event, returns = pack(pcall(frame.RegisterEvent, frame, event)) })
    end
    apiInventory()
    context()
    print("LootProbe: recording / запись включена.")
end

local function stop()
    if not db.active then return end
    record("stop")
    db.active = false
    for _, event in ipairs(events) do pcall(frame.UnregisterEvent, frame, event) end
    print("LootProbe: stopped / запись остановлена. /reload to save.")
end

local function inspectGear(argument)
    local id = tonumber(argument)
    if not id or id < 1 or id % 1 ~= 0 then print("LootProbe: /lp inspect <itemID>"); return end
    if not db.active then start() end
    probe("C_Item.GetItemInfo", C_Item and C_Item.GetItemInfo, id)
    local ok, _, link = invoke(C_Item and C_Item.GetItemInfo or GetItemInfo, id)
    if not ok or secret(link) or type(link) ~= "string" then
        if C_Item then invoke(C_Item.RequestLoadItemDataByID, id) end
        print("LootProbe: item data loading / повторите через несколько секунд.")
        return
    end
    local statsOK, stats = invoke(C_Item and C_Item.GetItemStats, link)
    record("gear_stats", { itemID=id, returns=pack(statsOK, stats) })
    if statsOK and not secret(stats) and type(stats) == "table" then
        local count = 0
        for key, stat in pairs(stats) do
            count = count + 1
            if count > 100 then break end
            record("gear_stat", { itemID=id, args=pack(key,stat) })
        end
    end
    local specOK, specs = invoke(C_Item and C_Item.GetItemSpecInfo, link)
    record("gear_specs", {itemID=id, returns=pack(specOK,specs)})
    if specOK and not secret(specs) and type(specs) == "table" then
        for index, specID in ipairs(specs) do
            if index > 50 then break end
            record("gear_spec", {itemID=id, specID=value(specID)})
        end
    end
    local specAPI = C_SpecializationInfo
    for _, classID in ipairs({1,2,3,4,5,7,8,9,11}) do
        local countOK, count = invoke(specAPI and specAPI.GetNumSpecializationsForClassID, classID)
        if countOK and not secret(count) and type(count) == "number" then
            for index=1,math.min(8,count) do
                probe("C_SpecializationInfo.GetSpecializationInfo",specAPI.GetSpecializationInfo,index,false,false,nil,nil,nil,classID)
            end
        end
    end
    local auctionAPI = Auctionator and Auctionator.API and Auctionator.API.v1
    if auctionAPI then
        probe("Auctionator.GetAuctionPriceByItemLink",auctionAPI.GetAuctionPriceByItemLink,"LootProbe",link)
        probe("Auctionator.GetAuctionAgeByItemLink",auctionAPI.GetAuctionAgeByItemLink,"LootProbe",link)
    end
    print("LootProbe: item inspection saved / проверка предмета записана.")
end

local function ping()
    if not db.active or not registeredPrefix then
        print("LootProbe: start recording and check addon prefix registration.")
        return
    end
    local now = GetTime()
    if lastPing and now - lastPing < 5 then return end
    local channel
    if IsInGroup and LE_PARTY_CATEGORY_INSTANCE and IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then
        channel = "INSTANCE_CHAT"
    elseif IsInRaid and IsInRaid() then
        channel = "RAID"
    elseif IsInGroup and IsInGroup() then
        channel = "PARTY"
    end
    if not channel then print("LootProbe: group required / нужна группа."); return end
    local send = C_ChatInfo and C_ChatInfo.SendAddonMessage
    if type(send) ~= "function" then send = SendAddonMessage end
    lastPing = now
    local message = "PING:" .. tostring(time()) .. ":" .. tostring(math.floor(now * 1000))
    local result = pack(invoke(send, PREFIX, message, channel))
    record("api", { name = "SendAddonMessage", args = pack(PREFIX, message, channel), returns = result })
    print("LootProbe: ping " .. channel .. " (call: " .. result[1] ..
        ", result: " .. (result[2] or "<none>") .. "). Check receiver log.")
end

frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent", function(_, event, ...)
    if event == "ADDON_LOADED" then
        if ... ~= addonName then return end
        frame:UnregisterEvent(event)
        if type(LootProbeDB) ~= "table" or type(LootProbeDB.sessions) ~= "table" then
            LootProbeDB = { sessions = {} }
        end
        db = LootProbeDB
        if db.active ~= false then start() end
        return
    end
    if not db or not db.active then return end
    if event == "CHAT_MSG_ADDON" then
        local prefix = ...
        if secret(prefix) or prefix ~= PREFIX then return end
    end
    if event == "GET_ITEM_INFO_RECEIVED" then
        local id = ...
        if secret(id) or not observedItems[id] then return end
        observedItems[id] = nil
    end
    local args = pack(...)
    if event == "ENCOUNTER_START" then
        encounter = { id = args[1], name = args[2], start = GetTime() }
    elseif event == "ENCOUNTER_END" then
        encounter = { id = args[1], name = args[2], ended = GetTime(), success = args[5] }
        local status = select(6, ...)
        if not secret(status) and type(status) == "table" then
            for index, unit in ipairs(status) do
                if index > 40 then break end
                if not secret(unit) and type(unit) == "table" then
                    record("encounter_unit", { encounter=encounter,
                        args=pack(unit.creatureID, unit.creatureName, unit.remainingHealthPercent) })
                end
            end
        end
        lookupHistory(event)
    elseif event == "PLAYER_ENTERING_WORLD" then
        encounter = nil
    end
    record("event", { event = event, args = args, encounter = encounter })
    if event == "PLAYER_ENTERING_WORLD" or event == "ENCOUNTER_START" or event == "ENCOUNTER_END" then
        context()
    end
    if event == "LOOT_READY" or event == "LOOT_OPENED" or event == "LOOT_SLOT_CLEARED" then
        snapshotLoot(event)
    elseif event == "START_LOOT_ROLL" then
        local rollID = ...
        local ok, link = invoke(GetLootRollItemLink, rollID)
        record("api", { name = "GetLootRollItemLink", args = pack(rollID), returns = pack(ok, link) })
        if ok then itemInfo(link) end
        lookupHistory(event)
    elseif event == "LOOT_HISTORY_UPDATE_ENCOUNTER" or event == "LOOT_HISTORY_UPDATE_DROP" then
        lookupHistory(event)
    elseif event == "ENCOUNTER_LOOT_RECEIVED" or event == "CHAT_MSG_LOOT" then
        for i = 1, select("#", ...) do
            local arg = select(i, ...)
            if not secret(arg) and type(arg) == "string" then
                local link = arg:match("(|c%x+|Hitem:.-|h.-|h|r)") or arg:match("(|Hitem:.-|h.-|h)")
                if link then itemInfo(link) end
            end
        end
    elseif event == "GET_ITEM_INFO_RECEIVED" then
        local id, success = ...
        if not secret(id) and type(id) == "number" and not secret(success) and success then
            probe("C_Item.GetItemInfo", C_Item and C_Item.GetItemInfo, id)
            probe("GetItemInfo", GetItemInfo, id)
        end
    end
end)

SLASH_LOOTPROBE1 = "/lootprobe"
SLASH_LOOTPROBE2 = "/lp"
SlashCmdList.LOOTPROBE = function(message)
    if not db then return end
    local command, argument = message:match("^(%S*)%s*(.*)$")
    command = command:lower()
    if command == "start" then start()
    elseif command == "stop" then stop()
    elseif command == "mark" then
        record("mark", { label = argument:sub(1, 160) })
        context()
        print("LootProbe: mark " .. argument)
    elseif command == "ping" then ping()
    elseif command == "inspect" then inspectGear(argument)
    elseif command == "save" then
        record("export")
        print("LootProbe: /reload or logout to save LootProbe.lua in WTF/Account/<account>/SavedVariables.")
    elseif command == "status" then
        print("LootProbe 0.1.2: " .. (db.active and "ON" or "OFF") .. ", records: " ..
            (session and #session.records or 0) .. ", dropped: " .. (session and session.dropped or 0))
    else
        print("LootProbe: /lp start | stop | status | mark <text> | ping | inspect <itemID> | save")
    end
end
