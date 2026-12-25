local _, F = ...
local function stat(name) return "ITEM_MOD_" .. name .. "_SHORT" end
local aliases = {
    ITEM_MOD_SPELL_DAMAGE_DONE_SHORT=stat("SPELL_POWER"),
    ITEM_MOD_HEALING_DONE_SHORT=stat("SPELL_HEALING_DONE"),
    ITEM_MOD_MANA_REGENERATION_SHORT=stat("MANA_REGENERATION"),
    ITEM_MOD_MANA_REGEN_SHORT=stat("MANA_REGENERATION"),
    ITEM_MOD_SPELL_PENETRATION_SHORT=stat("SPELL_PENETRATION"),
    RESISTANCE0_NAME=stat("ARMOR"),
}
local dpsKey = stat("DAMAGE_PER_SECOND")
local function readStats(link)
    local fn = C_Item and C_Item.GetItemStats or GetItemStats
    local source = F.Call(fn, link)
    if type(source) ~= "table" then return nil end
    local result = {}
    for key, value in pairs(source) do
        if F.IsSecret(key) or F.IsSecret(value) or type(key) ~= "string" or type(value) ~= "number"
            or value ~= value then return nil end
        local canonical = aliases[key] or key
        if result[canonical] and result[canonical] ~= value then return nil end
        result[canonical] = value
    end
    return result
end
local function any(stats, names)
    if not stats then return false end
    for _, name in ipairs(names) do if (stats[stat(name)] or 0) > 0 then return true end end
    return false
end

local function tooltip(item)
    return C_TooltipInfo and F.Call(C_TooltipInfo.GetHyperlink, item.link)
end

local function restrictions(info, classes)
    if type(info) ~= "table" or F.IsSecret(info.lines) or type(info.lines) ~= "table" then return nil, false end
    local format = ITEM_CLASSES_ALLOWED
    local prefix = type(format) == "string" and format:match("^(.-)%%s")
    if prefix then
        for _, line in ipairs(info.lines) do
            if not F.IsSecret(line) and type(line) == "table" and not F.IsSecret(line.leftText) and type(line.leftText) == "string" then
                local text = line.leftText:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
                if text:sub(1,#prefix) == prefix then
                    local result = {}
                    for _, class in ipairs(classes) do
                        if text:sub(#prefix+1):find(class.name, 1, true) then result[class.id] = true end
                    end
                    if next(result) then return result, true end
                    return nil, false
                end
            end
        end
    end
    return nil, prefix ~= nil
end

local function specIDs(item)
    local source = C_Item and F.Call(C_Item.GetItemSpecInfo, item.link)
    if type(source) ~= "table" then return nil end
    local result = {}
    for _, id in ipairs(source) do
        if F.IsSecret(id) then return nil end
        if type(id) == "number" then result[id] = true end
    end
    if next(result) then return result end
end

local physicalStats = {"STRENGTH","AGILITY","ATTACK_POWER","RANGED_ATTACK_POWER","EXPERTISE_RATING","ARMOR_PENETRATION","PHYSICAL_DAMAGE"}
local casterStats = {"SPELL_POWER","ARCANE_DAMAGE","FIRE_DAMAGE","NATURE_DAMAGE","FROST_DAMAGE","SHADOW_DAMAGE","HOLY_DAMAGE","SPELL_PENETRATION"}
local manaStats = {"INTELLECT","SPIRIT","MANA_REGENERATION"}
local healingStats = {"SPELL_HEALING_DONE"}
local tankStats = {"DEFENSE_SKILL_RATING","BLOCK_VALUE","BLOCK_RATING","DODGE_RATING","PARRY_RATING"}

local function suitability(item, class, spec, stats, exact, allowed, restrictionKnown)
    if allowed and not allowed[class.id] then return false end
    local classMatch = exact and class.apiSpecID and exact[class.apiSpecID]
    if exact and not (classMatch or exact[spec.id]) then return false end
    local equip = item.equipLoc
    if item.classID == 2 and type(item.subClassID) == "number" and class.weapons and not class.weapons[item.subClassID] then return false end
    if item.classID == 4 and type(item.subClassID) == "number" then
        local sub = item.subClassID
        if sub >= 1 and sub <= 4 and equip ~= "INVTYPE_CLOAK" and class.armor and sub > class.armor then return false end
        if sub >= 6 and class.extraArmor and not class.extraArmor[sub] then return false end
    end
    if equip == "INVTYPE_HOLDABLE" and class.id == 3 then return false end
    local role = spec.affinity
    local physical, caster, mana, healing, tank = any(stats,physicalStats), any(stats,casterStats),
        any(stats,manaStats), any(stats,healingStats), any(stats,tankStats)
    if role == "caster" and physical and not (caster or mana) then return false end
    if role == "healer" and physical and not (healing or caster or mana) then return false end
    if role == "physical" and (caster or healing) and not physical then return false end
    if role == "tank" and (healing or caster) and not (tank or physical) then return false end
    if exact and not classMatch then return true end
    if not (restrictionKnown or classMatch) or not stats or not role or not item.classID then return nil end
    if role == "caster" and (caster or mana) then return true end
    if role == "healer" and (healing or mana or caster) then return true end
    if role == "physical" and physical then return true end
    if role == "tank" and (tank or physical or (stats[stat("STAMINA")] or 0) > 0) then return true end
    if role == "hybrid" and (physical or caster or mana) then return true end
    return nil
end

function F.IsSpecSelected(selection, id)
    if not selection or not selection.enabled then return false end
    for _, on in pairs(selection.specs or {}) do
        if on == true then return selection.specs[id] == true end
    end
    return true
end

local slots = { INVTYPE_HEAD=1,INVTYPE_NECK=2,INVTYPE_SHOULDER=3,INVTYPE_BODY=4,INVTYPE_CHEST=5,
    INVTYPE_ROBE=5,INVTYPE_WAIST=6,INVTYPE_LEGS=7,INVTYPE_FEET=8,INVTYPE_WRIST=9,INVTYPE_HAND=10,
    INVTYPE_CLOAK=15,INVTYPE_WEAPONMAINHAND=16,INVTYPE_WEAPONOFFHAND=17,INVTYPE_SHIELD=17,
    INVTYPE_HOLDABLE=17,INVTYPE_RANGED=18,INVTYPE_RANGEDRIGHT=18,INVTYPE_THROWN=18,INVTYPE_RELIC=18 }

local function weaponDps(info)
    if type(DPS_TEMPLATE) ~= "string" or type(info) ~= "table"
        or F.IsSecret(info.lines) or type(info.lines) ~= "table" then return nil end
    local first, last = DPS_TEMPLATE:find("%%[-+%.%d]*[sdf]")
    if not first then return nil end
    local function escape(value) return (value:gsub("(%W)", "%%%1")) end
    local pattern = "^" .. escape(DPS_TEMPLATE:sub(1, first-1)) .. "(%d+[.,]?%d*)"
        .. escape(DPS_TEMPLATE:sub(last+1)) .. "$"
    for _, line in ipairs(info.lines) do
        if not F.IsSecret(line) and type(line) == "table" and not F.IsSecret(line.leftText)
            and type(line.leftText) == "string" then
            local value = line.leftText:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):match(pattern)
            if value then return tonumber((value:gsub(",", "."))) end
        end
    end
end

local function includeWeaponDps(item, stats, info)
    if stats and item.classID == 2 and not stats[dpsKey] then stats[dpsKey] = weaponDps(info) end
end

function F.CompareItemStats(current, equipped)
    local changes = {}
    local function add(key, value, old)
        local delta = value - old
        if delta ~= 0 and (key == "RESISTANCE0_NAME" or key:match("^ITEM_MOD_")) then
            changes[#changes+1] = { key=key, delta=delta }
        end
    end
    for key, value in pairs(current) do
        if key ~= dpsKey or equipped[key] ~= nil then add(key, value, equipped[key] or 0) end
    end
    for key, value in pairs(equipped) do
        if key ~= dpsKey and current[key] == nil then add(key, 0, value) end
    end
    table.sort(changes,function(a,b)
        if (a.key == dpsKey) ~= (b.key == dpsKey) then return a.key == dpsKey end
        if math.abs(a.delta) ~= math.abs(b.delta) then return math.abs(a.delta) > math.abs(b.delta) end
        return a.key < b.key
    end)
    return changes
end

local function equipment(slot)
    local link = F.Call(GetInventoryItemLink, "player", slot)
    if not link then return nil end
    local item = F.ReadItemMetadata(link, 1)
    if type(item) == "table" then return item end
end

local function uniqueAllowed(item, otherLink)
    if not otherLink then return true end
    local category, maximum
    if C_Item then category, maximum = F.Call(C_Item.GetItemUniqueness, item.link) end
    if type(category) == "number" and category > 0 and maximum == 1 then
        local otherCategory = F.Call(C_Item.GetItemUniqueness, otherLink)
        if otherCategory == category then return false end
    end
    local _, otherID = F.ItemPayload(otherLink)
    if otherID == item.id and maximum == nil then return false end
    return true
end

local function comparisonSlots(equip)
    if equip == "INVTYPE_FINGER" then return {11,12} end
    if equip == "INVTYPE_TRINKET" then return {13,14} end
    if equip == "INVTYPE_WEAPON" then return {16,17} end
    if equip == "INVTYPE_2HWEAPON" then return {16} end
    if slots[equip] then return {slots[equip]} end
    return {}
end

local function comparableSlot(equip, equipped, slot)
    local oldType = equipped.equipLoc
    if slot == 16 then
        return (equip == "INVTYPE_2HWEAPON") == (oldType == "INVTYPE_2HWEAPON")
    end
    if slot == 17 then
        if equip == "INVTYPE_WEAPON" or equip == "INVTYPE_WEAPONOFFHAND" then return equipped.classID == 2 end
        return equip == oldType
    end
    return true
end

local pairedSlot = {[11]=12,[12]=11,[13]=14,[14]=13,[16]=17,[17]=16}
local function compareEquipment(item, stats, playerCanEquip)
    if not (F.db.gear.showUpgrade and playerCanEquip and stats) then return nil end
    local playerLevel = F.Call(UnitLevel, "player")
    if type(item.minLevel) == "number" and type(playerLevel) == "number" and item.minLevel > playerLevel then return nil end
    if C_Item and F.Call(C_Item.IsUsableItem, item.link) == false then return nil end
    local comparisons = {}
    for _,slot in ipairs(comparisonSlots(item.equipLoc)) do
        local equipped = equipment(slot)
        local otherSlot = pairedSlot[slot]
        local other = otherSlot and F.Call(GetInventoryItemLink, "player", otherSlot)
        if equipped and comparableSlot(item.equipLoc, equipped, slot) and uniqueAllowed(item, other) then
            local oldStats = readStats(equipped.link)
            if oldStats then
                if equipped.classID == 2 and not oldStats[dpsKey] then
                    includeWeaponDps(equipped, oldStats, tooltip(equipped))
                end
                comparisons[#comparisons+1] = {slot=slot, name=equipped.name, changes=F.CompareItemStats(stats, oldStats)}
            end
        end
    end
    if #comparisons > 0 then return comparisons end
end

function F.AssessGear(item, fight)
    local classes = F.GetClasses()
    local stats, info, exact = readStats(item.link), tooltip(item), specIDs(item)
    if exact then
        local recognized = false
        for _, class in ipairs(classes) do
            if class.apiSpecID and exact[class.apiSpecID] then recognized = true; break end
            for _, spec in ipairs(class.specs) do if exact[spec.id] then recognized = true; break end end
            if recognized then break end
        end
        if not recognized then exact = nil end
    end
    local allowed, restrictionKnown = restrictions(info, classes)
    local result = { boe=item.bindType == 2, classes={}, matches=nil }
    local selected, match, unknown = false, false, false
    local choices = F.db.gear.classes
    local _, playerToken, playerClassID = F.Call(UnitClass, "player")
    local playerCanEquip = false
    for _, class in ipairs(classes) do
        local choice = choices[class.id]
        local enabled = choice and choice.enabled
        if enabled then selected = true end
        if enabled and #class.specs == 0 then unknown = true end
        local classMatches = false
        for _, spec in ipairs(class.specs) do
            local fits = suitability(item,class,spec,stats,exact,allowed,restrictionKnown)
            if fits ~= false and (class.id == playerClassID or class.token == playerToken) then
                playerCanEquip = true
            end
            if enabled and F.IsSpecSelected(choice,spec.id) then
                if fits == true then match=true elseif fits == nil then unknown=true end
            end
            if fits == true and (not enabled or F.IsSpecSelected(choice,spec.id)) then classMatches = true end
        end
        if classMatches then result.classes[#result.classes+1] = {id=class.id,name=class.name,token=class.token} end
    end
    if selected then
        if match then result.matches = true elseif not unknown then result.matches = false end
        local selectedClasses = {}
        for _, class in ipairs(result.classes) do
            if choices[class.id] and choices[class.id].enabled then selectedClasses[#selectedClasses+1]=class end
        end
        result.classes = selectedClasses
    end
    if result.boe then result.price = F.GetMarketPrice(item) end
    result.itemLevel = F.GetItemLevel(item)
    if F.db.gear.showGearScore then
        result.gearScore = F.CalculateGearScore(result.itemLevel, item.quality, item.equipLoc)
    end
    includeWeaponDps(item, stats, info)
    result.comparisons = compareEquipment(item, stats, playerCanEquip)
    result.dropRate = F.GetDropRate(item, fight)
    return result
end

function F.ShouldNotify(item, fight, assessment, dbOverride)
    if assessment and assessment.boe then return true end
    local db = dbOverride or F.db
    if (tonumber(item.quality) or 0) < (db.minQuality or 0) then return false end
    return not assessment or assessment.matches ~= false
end

