-- Mock test for live event flow. Run with Lua 5.1+ or Fengari.
local F, frames, timers = {}, {}, {}
local now, wall = 100, 1700000000
local group, secret = true, {}
function GetTime() return now end
function time() return wall end
function GetLocale() return "ruRU" end
function GetBuildInfo() return "1.60.1", "71619", "", 16001 end
function issecretvalue(value) return rawequal(value, secret) end
function GetInstanceInfo() return "Некроситет", "party", 1, "Normal", 5, 0, false, 289 end
function GetNormalizedRealmName() return "Realm" end
function IsInGroup(category) return group and not category end
function IsInRaid() return false end
function GetNumGroupMembers() return 2 end
function UnitFullName(unit)
    if unit == "party1" then return "Peer", "Realm" end
end
LE_PARTY_CATEGORY_INSTANCE = 1
local bossGUID = "Creature-0-38534-289-3270043-1853-FAF3D5CC91"
local trashGUID = "Creature-0-38534-289-3270043-9999-ABCD"
function UnitGUID() return secret end
local function link(id) return "|cnIQ3:|Hitem:" .. id .. "::::::::60:1482::1:::::::|h[Mock " .. id .. "]|h|r" end
local slots = {}
function GetNumLootItems() return #slots end
function GetLootSlotLink(slot) return link(slots[slot].id) end
function GetLootSourceInfo(slot) return slots[slot].guid, slots[slot].qty or 1 end
function GetLootRollItemLink() return link(13944) end
function CreateFrame()
    local frame = { events = {} }
    function frame:RegisterEvent(event) self.events[event] = true end
    function frame:UnregisterEvent(event) self.events[event] = nil end
    function frame:SetScript(_, handler) self.handler = handler end
    frames[#frames + 1] = frame
    return frame
end
local function fire(event, ...)
    for _, frame in ipairs(frames) do
        if frame.events[event] then frame.handler(frame, event, ...) end
    end
end
local sent, requested, drops = {}, {}, {}
local loaded = {}
C_Timer = { After = function(_, callback) timers[#timers + 1] = callback end }
local function runTimers()
    while #timers > 0 do table.remove(timers, 1)() end
end
C_Item = {
    GetItemInfo = function(payload)
        local id = tonumber(payload:match("item:(%d+)"))
        if id == 444 and not loaded[id] then return nil end
        local equip = id == 14514 and "INVTYPE_NON_EQUIP_IGNORE" or (id == 13377 and "INVTYPE_AMMO" or "INVTYPE_CHEST")
        return "Mock " .. id, link(id), 3, 60, 55, "Armor", "Cloth", 1, equip, 123,
            id == 13944 and 12540 or 0, id == 13377 and 6 or 4
    end,
    RequestLoadItemDataByID = function(id) requested[id] = true end,
}
C_ChatInfo = {
    RegisterAddonMessagePrefix = function() return 0 end,
    SendAddonMessage = function(prefix, message, channel)
        sent[#sent + 1] = { prefix, message, channel }
        return 0
    end,
}
C_LootHistory = {
    GetLootHistoryTime = function() return now end,
    GetInfoForEncounter = function(id) return { encounterName = "Boss", encounterID = id, startTime=now } end,
    GetSortedDropsForEncounter = function() return drops end,
}
StaticPopupDialogs = {}
ForeverLootAlertDB = { duration = 17, minQuality = 2, history = {},
    appearance = { width = 900, height = 68, iconSize = 100, opacity = 0.1, direction = "RIGHT" },
    soundKits = { [3] = 31581, [4] = "invalid" } }
for _, file in ipairs({"Locales", "Core", "EncounterTracker", "LootTracker", "Sync", "GearProfiles",
    "GearScore", "MarketData", "DropRates", "GearEvaluator", "History"}) do
    assert(loadfile("ForeverLootAlert/" .. file .. ".lua"))("ForeverLootAlert", F)
end
local notifications = {}
F.Notify = function(item, fight) notifications[#notifications + 1] = {item, fight} end
fire("ADDON_LOADED", "ForeverLootAlert")
fire("PLAYER_LOGIN")
assert(F.db.duration == 17 and F.db.minQuality == 2)
assert(F.db.appearance.width == 760 and F.db.appearance.height == 68 and F.db.appearance.iconSize == 50)
assert(F.db.appearance.opacity == 0.25 and F.db.appearance.direction == "DOWN" and F.db.appearance.gap == 6)
assert(F.db.soundKits[3] == 31581 and F.db.soundKits[4] == nil)
assert(F.db.diagnostics[1].kind == "loaded" and F.db.diagnostics[1].interface == 16001)
fire("ENCOUNTER_START", 2801, "Boss", 1, 5)
now = 110
fire("ENCOUNTER_END", 2801, "Boss", 1, 5, 1, {{creatureID=1853}})
assert(F.fights[1].id == 2801)
fire("START_LOOT_ROLL", 1, 180000, 92088835)
assert(#notifications == 0, "unconfirmed roll must not be attributed")
slots = {{id=13944,guid=bossGUID},{id=13944,guid=bossGUID},{id=16677,guid=trashGUID},{id=14514,guid=bossGUID},{id=13377,guid=bossGUID}}
fire("LOOT_READY")
fire("LOOT_OPENED")
assert(#notifications == 1 and notifications[1][1].quantity == 2)
assert(notifications[1][1].vendorPrice == 12540, "GetItemInfo returns the sale price per item")
assert(#F.db.history == 1 and #F.db.history[1].items == 1)
runTimers()
assert(#sent == 1 and sent[1][3] == "PARTY", "only confirmed equipment is sent")
local payload = F.ItemPayload(link(16677))
local packet = table.concat({"1",2801,289,1,wall,bossGUID,payload,1}, "\t")
assert(not F.ReceiveSync("ForeverLoot1", packet, "PARTY", "Stranger-Realm"))
assert(not F.ReceiveSync("ForeverLoot1", packet:gsub("^1", "2"), "PARTY", "Peer-Realm"))
assert(F.ReceiveSync("ForeverLoot1", packet, "PARTY", "Peer-Realm"))
assert(not F.ReceiveSync("ForeverLoot1", packet, "PARTY", "Peer-Realm"))
assert(#notifications == 2)
assert(notifications[2][1].vendorPrice == nil, "unsellable equipment has no vendor price")
slots = {{id=16677,guid=bossGUID}}
fire("LOOT_READY")
assert(#notifications == 2, "sync followed by local snapshot")
slots = {{id=444,guid=bossGUID}}
fire("LOOT_READY")
assert(requested[444] and #notifications == 2)
loaded[444] = true
fire("GET_ITEM_INFO_RECEIVED", 444, true)
assert(#notifications == 3)
runTimers()
-- A fresh battle can obtain confirmed drops directly from history before local loot opens.
fire("PLAYER_ENTERING_WORLD")
now, wall = 200, wall+100
drops = {}
fire("ENCOUNTER_START", 2801, "Boss", 1, 5)
now = 210
fire("ENCOUNTER_END", 2801, "Boss", 1, 5, 1, {{creatureID=1853}})
drops = {{lootListKey=100,itemHyperlink=link(13944),startTime=210},
         {lootListKey=101,itemHyperlink=link(13944),startTime=210}}
fire("LOOT_HISTORY_UPDATE_ENCOUNTER", 2801)
assert(#notifications == 5 and #F.db.history == 2)
slots = {{id=13944,guid=bossGUID},{id=13944,guid=bossGUID}}
fire("LOOT_OPENED")
assert(#notifications == 5, "history and local source reconcile repeated identical drops")
fire("ENCOUNTER_LOOT_RECEIVED", 2801, 13944, link(13944), 2)
assert(#notifications == 5, "direct event merges with history/source totals")
-- History limit, settings reset, demonstration isolation.
for i=1,105 do F.AddHistory(notifications[1][1], {key="sim" .. i, name="Boss", time=wall}) end
assert(#F.db.history == 100)
F.ResetSettings()
assert(F.db.duration == 10 and #F.db.history == 100)
assert(F.db.appearance.width == 420 and F.db.appearance.iconSize == 50)
assert(F.db.diagnostics[#F.db.diagnostics].kind == "reset")
for i=1,300 do F.Record("mock", { number=i, hidden=secret }) end
assert(#F.db.diagnostics == 250 and F.db.diagnostics[1].number == 51 and F.db.diagnostics[250].hidden == nil)
F.Emit(notifications[1][1], notifications[1][2], true)
assert(#F.db.history == 100)
F.ClearHistory()
assert(#F.db.history == 0)
for _, file in ipairs({"Notifications","Settings"}) do assert(loadfile("ForeverLootAlert/" .. file .. ".lua")) end
print("PASS: core, confirmed loot, delayed metadata, deduplication, synchronization and history")

