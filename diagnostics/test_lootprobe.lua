-- Standalone mock test: lua diagnostics/test_lootprobe.lua
local frame = { events = {} }
function frame:RegisterEvent(event)
    if event == "CANCEL_LOOT_ROLL" then error("unsupported event") end
    self.events[event] = true
end
function frame:UnregisterEvent(event) self.events[event] = nil end
function frame:SetScript(_, handler) self.handler = handler end
function CreateFrame() return frame end
local now = 123
function GetTime() return now end
time = os.time
function GetBuildInfo() return "1.60.1", "71619", "", 16001 end
function GetLocale() return "ruRU" end
function GetInstanceInfo() return "Dungeon", "party" end
function IsInInstance() return true, "party" end
function IsInGroup() return true end
function IsInRaid() return false end
function UnitGUID() return "Creature-0-0-0-0-123-456" end
local SECRET = {}
function issecretvalue(v) return rawequal(v, SECRET) end
local link = "|cff0070dd|Hitem:123:0|h[Mock item]|h|r"
function GetNumLootItems() return 2 end
function GetLootSlotInfo() return 1, "Mock item", 1, nil, 3 end
function GetLootSlotLink(slot) return slot == 1 and link or SECRET end
function GetLootSourceInfo() return UnitGUID(), 1 end
function GetLootRollItemLink() return link end
C_Item = { GetItemInfo = function() return "Mock item", link, 3 end }
local sent = 0
C_ChatInfo = {
    RegisterAddonMessagePrefix = function(prefix) assert(prefix == "FLootProbe1"); return 0 end,
    SendAddonMessage = function(prefix, _, channel)
        assert(prefix == "FLootProbe1" and channel == "PARTY")
        sent = sent + 1
        return 0
    end,
}
SlashCmdList = {}
assert(loadfile("diagnostics/LootProbe/LootProbe.lua"))("LootProbe")
local function fire(event, ...)
    if frame.events[event] then frame.handler(frame, event, ...) end
end
fire("ADDON_LOADED", "LootProbe")
assert(LootProbeDB.active)
local records = LootProbeDB.sessions[1].records
local function find(kind, name)
    for _, row in ipairs(records) do
        if row.kind == kind and (row.name == name or row.event == name) then return row end
    end
end
assert(find("register", "CANCEL_LOOT_ROLL").returns[1] == "false")
fire("ENCOUNTER_START", 99, "Mock boss", 1, 5)
fire("LOOT_READY", false)
fire("LOOT_OPENED", false, false)
fire("START_LOOT_ROLL", 12, 1000)
fire("CHAT_MSG_LOOT", "Received " .. link)
fire("ENCOUNTER_LOOT_RECEIVED", 99, 123, link, 1)
fire("ENCOUNTER_END", 99, "Mock boss", 1, 5, 1)
assert(find("event", "ENCOUNTER_END").encounter.success == "1")
assert(find("api", "GetLootSourceInfo").returns[1] == "true")
assert(find("api", "GetLootRollItemLink").returns[2] == link)
assert(find("availability", "GetItemInfo").type == "nil")
local secretSeen
for _, row in ipairs(records) do
    if row.kind == "api" and row.name == "GetLootSlotLink" and row.returns[2] == "<secret>" then
        secretSeen = true
    end
end
assert(secretSeen, "secret value not recorded")
SlashCmdList.LOOTPROBE("ping")
SlashCmdList.LOOTPROBE("ping")
assert(sent == 1)
now = now + 5
SlashCmdList.LOOTPROBE("ping")
assert(sent == 2)
fire("CHAT_MSG_ADDON", "FLootProbe1", "PING:1:2", "PARTY", "Tester")
assert(find("event", "CHAT_MSG_ADDON").args[4] == "Tester")
for i = 1, 3100 do fire("LOOT_CLOSED") end
assert(#records == 3000 and LootProbeDB.sessions[1].dropped > 0)
SlashCmdList.LOOTPROBE("stop")
assert(not LootProbeDB.active)
SlashCmdList.LOOTPROBE("start")
assert(LootProbeDB.active and #LootProbeDB.sessions == 2)
print("LootProbe mock checks passed")
