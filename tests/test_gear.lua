local F = { db = { minQuality=0,
    gear={classes={},showUpgrade=true} } }
local function load(name) assert(loadfile("ForeverLootAlert/"..name..".lua"))("ForeverLootAlert",F) end
function F.IsSecret() return false end
function F.Call(fn,...) if type(fn)=="function" then local function results(ok,...) if ok then return ... end end; return results(pcall(fn,...)) end end
function F.ItemPayload(link) if type(link)=="string" then return link,tonumber(link:match("item:(%d+)")) end end
function GetLocale() return "enUS" end
local now, traitsReady = 0, false
function GetTime() return now end
function GetBuildInfo() return "1.60.1","71619","",16001 end
local playerID, playerToken = 8, "MAGE"
function UnitClass() return "Mage",playerToken,playerID end
function UnitLevel() return 60 end
local ids = {[8]={62,63,64},[1]={71,72,73}}
C_SpecializationInfo={ GetNumSpecializationsForClassID=function(id) return id==8 and 1 or 3 end,
    GetSpecializationInfo=function(i,a,b,c,d,e,id)
        if id==8 then return 9008,"Mage","",1,"DAMAGER" end
        if ids[id] then return ids[id][i],(id==8 and ({"Arcane","Fire","Frost"})[i] or ({"Arms","Fury","Protection"})[i]),"",1,"DAMAGER" end
    end }
C_ClassTalents={GetTraitTreeForSpec=function(id) if id==9008 then return 800 end end,
    GetActiveConfigID=function() return 10 end}
C_Traits={
    GetGroupDisplayInfoByTreeID=function()
        if not traitsReady then return nil end
        return {{groupID=83,orderIndex=2,displayName="Frost"},{groupID=81,orderIndex=0,displayName="Arcane"},
            {groupID=82,orderIndex=1,displayName="Fire"}}
    end,
}
ITEM_CLASSES_ALLOWED="Classes: %s"
C_TooltipInfo={GetHyperlink=function(link) return {lines={}} end}
local items, itemStats, itemSpecs, equipped = {}, {}, {}, {}
local function make(id, equipLoc, classID, subClassID, quality, bind, stats, specs)
    local link="item:"..id
    local item={id=id,link=link,name=link,equipLoc=equipLoc,classID=classID,subClassID=subClassID,
        quality=quality,bindType=bind,minLevel=60,itemLevel=66}
    items[link]=item;itemStats[link]=stats;itemSpecs[link]=specs
    return item
end
F.ReadItemMetadata=function(link) return items[link] end
function GetInventoryItemLink(unit,slot) return equipped[slot] end
C_Item={
    GetItemStats=function(link) return itemStats[link] end,
    GetItemSpecInfo=function(link) return itemSpecs[link] end,
    IsUsableItem=function() return true end,
}
load("GearProfiles");load("GearScore");load("MarketData");load("DropRates");load("GearEvaluator")
for _,class in ipairs(F.GetClasses()) do if class.id==8 then assert(class.specs[1].groupID==nil) end end
now, traitsReady = 3, true
local classes=F.GetClasses()
assert(#classes==9)
local mage
for _,c in ipairs(classes) do if c.id==8 then mage=c end end
assert(mage and #mage.specs==3)
assert(mage.apiSpecID==9008 and mage.specs[1].name=="Arcane" and mage.specs[3].groupID==83)
local legacy={classes={[8]={enabled=true,specs={[9008]=true}}}}
F.NormalizeGearSelections(legacy)
assert(legacy.classes[8].enabled and not next(legacy.classes[8].specs))
local caster=make(100,"INVTYPE_FINGER",4,0,3,1,{ITEM_MOD_INTELLECT_SHORT=20},{62})
local physical=make(101,"INVTYPE_FINGER",4,0,3,1,{ITEM_MOD_STRENGTH_SHORT=10},{62,71})
local boe=make(102,"INVTYPE_FINGER",4,0,1,2,{ITEM_MOD_STRENGTH_SHORT=10},{71})
local unknown=make(103,"INVTYPE_FINGER",4,0,3,1,nil,nil)
local classRated=make(111,"INVTYPE_FINGER",4,0,3,1,{ITEM_MOD_INTELLECT_SHORT=15},{9008})
F.db.gear.showUpgrade=false
assert(F.ShouldNotify(caster,{},F.AssessGear(caster,{})))
F.db.gear.classes[8]={enabled=true,specs={}}
assert(F.ShouldNotify(caster,{},F.AssessGear(caster,{})))
assert(not F.ShouldNotify(physical,{},F.AssessGear(physical,{})))
assert(F.ShouldNotify(classRated,{},F.AssessGear(classRated,{})))
assert(F.ShouldNotify(unknown,{},F.AssessGear(unknown,{})), "unknown data remains visible")
F.db.gear.classes[8].specs[63]=true
assert(not F.ShouldNotify(caster,{},F.AssessGear(caster,{})))
F.db.gear.classes[1]={enabled=true,specs={}}
assert(F.ShouldNotify(physical,{},F.AssessGear(physical,{})))
F.db.minQuality=4
assert(F.ShouldNotify(boe,{},F.AssessGear(boe,{})))
assert(not F.ShouldNotify(physical,{},F.AssessGear(physical,{})))
assert(F.GetMarketPrice(boe)==nil)
Auctionator={API={v1={GetAuctionPriceByItemLink=function() return 2450000 end,GetAuctionAgeByItemLink=function() return 1 end}}}
local price=F.AssessGear(boe,{}).price
assert(price.copper==2450000 and price.age==1)
Auctionator.API.v1.GetAuctionAgeByItemLink=function() return 8 end
assert(F.GetMarketPrice(boe)==nil)
Auctionator.API.v1.GetAuctionAgeByItemLink=nil
assert(F.GetMarketPrice(boe)==nil)
assert(F.GetDropRate(boe,{id=472,map=329,difficulty=1})==nil)
local testRates={["71619:329:1:472:102"]={percent=12.5,source="mock only"}}
assert(F.LookupDropRate(testRates,"71619",boe,{id=472,map=329,difficulty=1}).percent==12.5)
assert(F.LookupDropRate(testRates,"71619",boe,{id=472,map=329,difficulty=2})==nil)
assert(F.LookupDropRate(testRates,"71620",boe,{id=472,map=329,difficulty=1})==nil)
F.db.gear.classes={};F.db.minQuality=0;F.db.gear.showUpgrade=true
assert(F.AssessGear(caster,{}).comparisons==nil)
local ringA=make(104,"INVTYPE_FINGER",4,0,3,1,{ITEM_MOD_INTELLECT_SHORT=10,ITEM_MOD_STAMINA_SHORT=6},{62})
local ringB=make(105,"INVTYPE_FINGER",4,0,3,1,{ITEM_MOD_INTELLECT_SHORT=15},{62})
equipped[11]=ringA.link;equipped[12]=ringB.link
local result=F.AssessGear(caster,{})
local comparisons=result.comparisons
assert(result.itemLevel==66 and #comparisons==2 and comparisons[1].slot==11 and comparisons[2].slot==12)
assert(comparisons[1].changes[1].key=="ITEM_MOD_INTELLECT_SHORT" and comparisons[1].changes[1].delta==10)
assert(comparisons[1].changes[2].key=="ITEM_MOD_STAMINA_SHORT" and comparisons[1].changes[2].delta==-6)
assert(comparisons[2].changes[1].delta==5)
assert(#F.AssessGear(ringA,{}).comparisons==1, "exclude keeping a duplicate unique ring")
assert(F.AssessGear(unknown,{}).comparisons==nil)

local staff=make(108,"INVTYPE_2HWEAPON",2,10,3,1,{ITEM_MOD_INTELLECT_SHORT=15},{62})
local sword=make(109,"INVTYPE_WEAPONMAINHAND",2,7,3,1,{ITEM_MOD_INTELLECT_SHORT=5},{62})
local oldStaff=make(110,"INVTYPE_2HWEAPON",2,10,3,1,{ITEM_MOD_INTELLECT_SHORT=10},{62})
equipped[16]=sword.link
assert(F.AssessGear(staff,{}).comparisons==nil, "different weapon layouts")
equipped[16]=oldStaff.link
DPS_TEMPLATE="(%s ед. урона в секунду)"
C_TooltipInfo.GetHyperlink=function(link)
    local value=link==staff.link and "35,5" or "30,0"
    return {lines={{leftText="("..value.." ед. урона в секунду)"}}}
end
comparisons=F.AssessGear(staff,{}).comparisons
assert(comparisons[1].changes[1].key=="ITEM_MOD_DAMAGE_PER_SECOND_SHORT" and comparisons[1].changes[1].delta==5.5)
assert(comparisons[1].changes[2].key=="ITEM_MOD_INTELLECT_SHORT" and comparisons[1].changes[2].delta==5)
C_TooltipInfo.GetHyperlink=function() return {lines={}} end
itemStats[staff.link].ITEM_MOD_DAMAGE_PER_SECOND_SHORT=40
comparisons=F.AssessGear(staff,{}).comparisons
assert(#comparisons[1].changes==1, "unavailable equipped DPS must not be treated as zero")
F.db.gear.showUpgrade=false
assert(F.AssessGear(staff,{}).comparisons==nil)
print("PASS: class/spec filters, BoE prices, ring stat changes, and localized weapon DPS")
