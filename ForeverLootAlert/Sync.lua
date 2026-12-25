local _, F = ...
local PREFIX = "ForeverLoot1"
local MAX_QUEUE = 80
local queue, scheduled, registered = {}, false, false
local traffic = {}

local function channel()
    if LE_PARTY_CATEGORY_INSTANCE and F.Call(IsInGroup, LE_PARTY_CATEGORY_INSTANCE) then return "INSTANCE_CHAT" end
    if F.Call(IsInRaid) then return "RAID" end
    if F.Call(IsInGroup) then return "PARTY" end
end

local function register()
    if registered then return true end
    local fn = C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix or RegisterAddonMessagePrefix
    local result = F.Call(fn, PREFIX)
    registered = result == true or result == 0 or result == 1
    F.Record("sync_register", { success = registered, result = result })
    return registered
end

local function senderInGroup(sender)
    if F.IsSecret(sender) or type(sender) ~= "string" or #sender > 128 then return false end
    local realm = F.Call(GetNormalizedRealmName)
    local function matches(unit)
        local name, unitRealm = F.Call(UnitFullName, unit)
        if not name then name, unitRealm = F.Call(UnitName, unit) end
        if not name then return false end
        if sender == name then return true end
        unitRealm = unitRealm and unitRealm ~= "" and unitRealm or realm
        return type(unitRealm) == "string" and sender == name .. "-" .. unitRealm:gsub("%s", "")
    end
    local raid = F.Call(IsInRaid)
    local num = F.Call(GetNumGroupMembers) or 0
    if type(num) ~= "number" then return false end
    for i = 1, math.min(40, num) do
        if matches((raid and "raid" or "party") .. i) then return true end
    end
    return false
end

local function pump()
    scheduled = false
    if not F.db or not F.db.enabled or not F.db.sync then queue = {}; return end
    local entry = table.remove(queue, 1)
    if not entry then return end
    local current = F.GetContext()
    local route = channel()
    if current and current.map == entry.map and route == entry.route and register() then
        local fn = C_ChatInfo and C_ChatInfo.SendAddonMessage or SendAddonMessage
        local result = F.Call(fn, PREFIX, entry.message, route)
        F.Record("sync_send", { route = route, result = result })
    end
    if #queue > 0 and C_Timer and C_Timer.After then
        scheduled = true
        C_Timer.After(0.35, pump)
    end
end

function F.SendSource(fight, guid, payload, total)
    if not F.db or not F.db.sync or not F.db.enabled or not register() then return end
    local route = channel()
    if not route or #queue >= MAX_QUEUE or not F.SourceCreature(guid) then return end
    local message = table.concat({"1", fight.id, fight.map, fight.difficulty, fight.time, guid, payload, total}, "\t")
    if #message > 255 then return end
    queue[#queue + 1] = { message = message, map = fight.map, route = route }
    if not scheduled then
        scheduled = true
        if C_Timer and C_Timer.After then C_Timer.After(0.35, pump) else pump() end
    end
end

local function numeric(s, minimum, maximum)
    if not s or not s:match("^%d+$") then return nil end
    local n = tonumber(s)
    if not n or n < minimum or n > maximum then return nil end
    return n
end

function F.DecodeSync(message)
    if F.IsSecret(message) or type(message) ~= "string" or #message > 255 then return nil end
    local parts = {}
    for value in (message .. "\t"):gmatch("(.-)\t") do parts[#parts + 1] = value end
    if #parts ~= 8 or parts[1] ~= "1" then return nil end
    local id = numeric(parts[2], 1, 10000000)
    local map = numeric(parts[3], 1, 10000000)
    local difficulty = numeric(parts[4], 0, 10000)
    local stamp = numeric(parts[5], 1, 4102444800)
    local guid, payload = parts[6], parts[7]
    local count = numeric(parts[8], 1, 100)
    if not id or not map or not difficulty or not stamp or not count or not F.SourceCreature(guid)
        or not F.ItemPayload(payload) then return nil end
    return {id=id,map=map,difficulty=difficulty,stamp=stamp,guid=guid,payload=payload,count=count}
end

function F.ReceiveSync(prefix, message, route, sender)
    if not F.db or not F.db.enabled or not F.db.sync or F.IsSecret(prefix)
        or F.IsSecret(route) or prefix ~= PREFIX or route ~= channel() or not route
        or not senderInGroup(sender) then return false end
    local now = GetTime()
    local rate = traffic[sender]
    if not rate or now - rate.start >= 5 then rate = { start = now, count = 0 }; traffic[sender] = rate end
    rate.count = rate.count + 1
    if rate.count > 25 then return false end
    local packet = F.DecodeSync(message)
    if not packet then return false end
    local id, map, difficulty, stamp = packet.id,packet.map,packet.difficulty,packet.stamp
    local guid,payload,count = packet.guid,packet.payload,packet.count
    local context = F.GetContext()
    if not context or context.map ~= map or context.difficulty ~= difficulty then return false end
    local fight = F.FindSource(guid, id, stamp)
    if not fight then return false end
    local accepted = F.ObserveSource(fight, guid, payload, count, true)
    if accepted then F.Record("sync_receive", { fight = fight.id, route = route, item = payload, count = count }) end
    return accepted
end

local frame = CreateFrame("Frame")
for _, event in ipairs({"PLAYER_LOGIN", "CHAT_MSG_ADDON", "GROUP_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD"}) do
    pcall(frame.RegisterEvent, frame, event)
end
frame:SetScript("OnEvent", function(_, event, ...)
    if event == "PLAYER_LOGIN" then register()
    elseif event == "CHAT_MSG_ADDON" then F.ReceiveSync(...)
    elseif event == "GROUP_ROSTER_UPDATE" then traffic = {}
    else queue = {}; traffic = {} end
end)

