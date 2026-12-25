local _, F = ...
-- Independent implementation of the GearScoreTBCClassic (MIT) formula.
-- Compared with the installed Forever 1.6.0 implementation. No game API supplies GearScore.
local slots = {
    INVTYPE_2HWEAPON=2, INVTYPE_HEAD=1, INVTYPE_CHEST=1, INVTYPE_ROBE=1,
    INVTYPE_LEGS=1, INVTYPE_WEAPON=1, INVTYPE_WEAPONMAINHAND=1,
    INVTYPE_WEAPONOFFHAND=1, INVTYPE_SHIELD=1, INVTYPE_HOLDABLE=1,
    INVTYPE_SHOULDER=.75, INVTYPE_WAIST=.75, INVTYPE_FEET=.75, INVTYPE_HAND=.75,
    INVTYPE_TRINKET=.5625, INVTYPE_NECK=.5625, INVTYPE_WRIST=.5625,
    INVTYPE_FINGER=.5625, INVTYPE_CLOAK=.5625, INVTYPE_RANGED=.3164,
    INVTYPE_RANGEDRIGHT=.3164, INVTYPE_THROWN=.3164, INVTYPE_RELIC=.3164,
    INVTYPE_SHIRT=0, INVTYPE_BODY=0,
}
local high = {[2]={73,1},[3]={81.375,.8125},[4]={91.45,.65}}
local mid = {[2]={8,2},[3]={.75,1.8},[4]={26,1.2}}
function F.CalculateGearScore(ilvl, quality, equipLoc)
    if F.IsSecret(ilvl) or F.IsSecret(quality) or F.IsSecret(equipLoc)
        or type(ilvl) ~= "number" or ilvl ~= ilvl or ilvl <= 0 or ilvl == math.huge
        or type(quality) ~= "number" or type(equipLoc) ~= "string" then return nil end
    local slot = slots[equipLoc]
    if not slot or quality < 0 or quality > 7 or quality ~= math.floor(quality) then return nil end
    local scale = 1
    if quality <= 1 then quality, scale = 2, .005
    elseif quality == 5 or quality == 6 then quality, scale = 4, 1.3
    elseif quality == 7 then quality = 3 end
    local useMid = ilvl <= 120 or (quality == 4 and ilvl < 168)
        or (quality == 3 and ilvl < 148) or (quality == 2 and ilvl < 138)
    local pair = useMid and mid[quality] or high[quality]
    if quality == 4 and ilvl < 100 then pair = {.25,1.6275} end
    if not pair then return nil end
    return math.max(0, math.floor((ilvl-pair[1])/pair[2]*slot*1.8618*scale))
end
function F.IsItemLevel(level)
    return not F.IsSecret(level) and type(level) == "number" and level > 0
        and level < math.huge and level % 1 == 0
end

function F.GetItemLevel(item)
    if type(item) ~= "table" then return nil end
    local level
    if C_Item and C_Item.GetDetailedItemLevelInfo and item.link then
        level = F.Call(C_Item.GetDetailedItemLevelInfo, item.link)
    end
    if F.IsItemLevel(level) then return level end
    if F.IsItemLevel(item.itemLevel) then return item.itemLevel end
end

