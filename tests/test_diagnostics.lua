local F={version="0.4.1",db={enabled=true,sound=true,soundQuality={},sync=true,gear={showUpgrade=true},diagnostics={}}}
function F.IsSecret() return false end
function F.Call(fn,...) if type(fn)=="function" then return fn(...) end end
local function load(name) assert(loadfile("ForeverLootAlert/"..name..".lua"))("ForeverLootAlert",F) end
load("GearScore")
local score=F.CalculateGearScore
assert(score(200,4,"INVTYPE_2HWEAPON")==math.floor((200-91.45)/.65*2*1.8618))
assert(score(130,3,"INVTYPE_HEAD")==math.floor((130-.75)/1.8*1.8618))
assert(score(90,4,"INVTYPE_HEAD")==math.floor((90-.25)/1.6275*1.8618))
assert(score(200,5,"INVTYPE_HEAD")==math.floor((200-91.45)/.65*1.8618*1.3))
assert(score(200,7,"INVTYPE_HEAD")==math.floor((200-81.375)/.8125*1.8618))
assert(score(100,1,"INVTYPE_HEAD")==math.floor((100-8)/2*1.8618*.005))
assert(score(100,4,"INVTYPE_SHIRT")==0)
assert(score(100,4,"UNKNOWN")==nil)
assert(score(nil,4,"INVTYPE_HEAD")==nil)
C_Item={GetDetailedItemLevelInfo=function() return 200 end}
assert(F.GetItemLevel({link="item:1",itemLevel=100})==200)
C_Item.GetDetailedItemLevelInfo=function() return nil end
assert(F.GetItemLevel({link="item:1",itemLevel=100})==100)
function GetLocale() return "enUS" end
F.SoundQualities=function() return {0,1,2,3,4,5} end
load("MarketData")
load("Diagnostics")

local function byId()
    local results={}
    for _, row in ipairs(F.RunDiagnostics()) do results[row.id]=row end
    return results
end

local records={
    {version="old",kind="loot",bindType=2,priceKnown=true,upgradeKnown=true},
    {version=F.version,kind="loaded"},
    {version=F.version,kind="sound",success=true,preview=true},
    {version=F.version,kind="demo"},
}
F.db.diagnostics=records
local rows=byId()
assert(rows.loot.status=="waiting" and rows.comparison.status=="waiting")
assert(rows.sound.status=="waiting" and rows.auction.status=="unavailable")
assert(rows.settings.status=="waiting" and #records==4)

Auctionator={API={v1={GetAuctionPriceByItemLink=function() end,GetAuctionAgeByItemLink=function() end}}}
records[#records+1]={version=F.version,kind="loot",display=true,bindType=2,priceKnown=true,upgradeKnown=true}
records[#records+1]={version=F.version,kind="sync_receive"}
records[#records+1]={version=F.version,kind="sound",success=false,preview=false}
records[#records+1]={version=F.version,kind="sound",success=true,preview=true}
records[#records+1]={version=F.version,kind="loaded",settingsRestored=true}
rows=byId()
assert(rows.loot.status=="ready" and rows.comparison.status=="ready" and rows.auction.status=="ready")
assert(rows.sync.status=="ready" and rows.settings.status=="ready")
assert(rows.sound.status=="error", "preview cannot hide a failed loot sound")

records[#records+1]={version=F.version,kind="loot",display=false,bindType=1}
records[#records+1]={version=F.version,kind="sync_register",success=false}
rows=byId()
assert(rows.loot.detail:find("filters hid",1,true) and rows.comparison.status=="waiting")
assert(rows.auction.status=="ready" and rows.sync.status=="error")

F.db.enabled=false
F.db.sound=false
F.db.gear.showUpgrade=false
rows=byId()
assert(rows.addon.status=="off" and rows.loot==nil and rows.sync.status=="off")
assert(rows.sound.status=="off" and rows.comparison.status=="off")
print("PASS: user diagnostics, live observations, settings states and GearScore")
