-- Class capabilities adapted from the MIT-licensed WoWSims
-- Forever repository at commit a42b7bb5e82250186464ae97cd7f3c331a883801.
-- Copyright (c) 2022 wowsims team. See third-party notice in this file.
local _, F = ...
local function list(values)
    local result = {}
    for value in values:gmatch("%d+") do result[tonumber(value)] = true end
    return result
end
-- WoWSims Forever capabilities_auto_gen.ts, converted using Blizzard's
-- ItemArmorSubclass and ItemWeaponSubclass numeric enums.
local definitions = {
    {1,"WARRIOR","Warrior","Воин",4,"0 1 2 3 4 5 6 7 8 10 13 15 16 18","6",{{71,"Arms","Оружие","physical"},{72,"Fury","Неистовство","physical"},{73,"Protection","Защита","tank"}}},
    {2,"PALADIN","Paladin","Паладин",4,"0 1 4 5 6 7 8","6 7",{{65,"Holy","Свет","healer"},{66,"Protection","Защита","tank"},{70,"Retribution","Воздаяние","hybrid"}}},
    {3,"HUNTER","Hunter","Охотник",3,"0 1 2 3 6 7 8 10 13 15 18","",{{253,"Beast Mastery","Повелитель зверей","physical"},{254,"Marksmanship","Стрельба","physical"},{255,"Survival","Выживание","physical"}}},
    {4,"ROGUE","Rogue","Разбойник",2,"0 2 3 4 7 13 15 16 18","",{{259,"Assassination","Ликвидация","physical"},{260,"Combat","Бой","physical"},{261,"Subtlety","Скрытность","physical"}}},
    {5,"PRIEST","Priest","Жрец",1,"4 10 15 19","",{{256,"Discipline","Послушание","healer"},{257,"Holy","Свет","healer"},{258,"Shadow","Тьма","caster"}}},
    {7,"SHAMAN","Shaman","Шаман",3,"0 1 4 5 10 13 15","6 9",{{262,"Elemental","Стихии","caster"},{263,"Enhancement","Совершенствование","hybrid"},{264,"Restoration","Исцеление","healer"}}},
    {8,"MAGE","Mage","Маг",1,"7 10 15 19","",{{62,"Arcane","Тайная магия","caster"},{63,"Fire","Огонь","caster"},{64,"Frost","Лёд","caster"}}},
    {9,"WARLOCK","Warlock","Чернокнижник",1,"7 10 15 19","",{{265,"Affliction","Колдовство","caster"},{266,"Demonology","Демонология","caster"},{267,"Destruction","Разрушение","caster"}}},
    {11,"DRUID","Druid","Друид",2,"4 5 6 10 13 15","8",{{102,"Balance","Баланс","caster"},{103,"Feral Combat","Сила зверя","hybrid"},{105,"Restoration","Исцеление","healer"}}},
}
local cached, refreshAfter
local function displayGroups(classSpecID)
    if not classSpecID or not C_ClassTalents or not C_Traits then return {} end
    local tree = F.Call(C_ClassTalents.GetTraitTreeForSpec, classSpecID)
    if type(tree) ~= "number" then return {} end
    local groups = F.Call(C_Traits.GetGroupDisplayInfoByTreeID, tree)
    if type(groups) ~= "table" then return {} end
    local ordered, seen = {}, {}
    for _, group in ipairs(groups) do
        if not F.IsSecret(group) and type(group) == "table" then
            local id, order, name, icon = group.groupID, group.orderIndex, group.displayName, group.icon
            if not F.IsSecret(id) and not F.IsSecret(order) and not F.IsSecret(name)
                and type(id) == "number" and type(order) == "number" and type(name) == "string"
                and name ~= "" and not seen[order] then
                ordered[#ordered+1] = { id=id, order=order, name=name, icon=not F.IsSecret(icon) and icon or nil }
                seen[order] = true
            end
        end
    end
    if #ordered ~= 3 then return {} end
    table.sort(ordered,function(a,b) return a.order < b.order end)
    return ordered
end

function F.GetClasses()
    local now = GetTime()
    if cached and (not refreshAfter or now < refreshAfter) then return cached end
    local output = {}
    local complete = true
    local russian = GetLocale() == "ruRU"
    local api = C_SpecializationInfo
    for _, row in ipairs(definitions) do
        local id = row[1]
        local info = C_CreatureInfo and F.Call(C_CreatureInfo.GetClassInfo, id)
        local class = { id=id, token=row[2], name=russian and row[4] or row[3],
            armor=row[5], weapons=list(row[6]), extraArmor=list(row[7]), specs={} }
        if type(info) == "table" and not F.IsSecret(info.className) and type(info.className) == "string" then
            class.name = info.className
        end
        local count = api and F.Call(api.GetNumSpecializationsForClassID, id)
        local classSpecID = api and F.Call(api.GetSpecializationInfo, 1, false, false, nil, nil, nil, id)
        if type(classSpecID) ~= "number" or classSpecID < 1 then
            classSpecID = F.Call(GetSpecializationInfoForClassID, id, 1)
        end
        local groups = displayGroups(classSpecID)
        if #groups ~= 3 then complete = false end
        if count == 1 or #groups == 3 then
            if type(classSpecID) == "number" and classSpecID > 0 then class.apiSpecID = classSpecID end
        end
        for index, fallback in ipairs(row[8]) do
            local group = groups[index]
            class.specs[index] = {
                id=fallback[1], affinity=fallback[4],
                name=group and group.name or (russian and fallback[3] or fallback[2]),
                icon=group and group.icon, groupID=group and group.id,
            }
        end
        output[#output+1] = class
    end
    cached = output
    refreshAfter = not complete and now + 2 or nil
    return output
end

function F.NormalizeGearSelections(gear)
    for _, row in ipairs(definitions) do
        local selection = gear.classes[row[1]]
        local valid = {}
        for _, spec in ipairs(row[8]) do
            valid[spec[1]] = true
        end
        if selection then
            for id in pairs(selection.specs) do
                if not valid[id] then selection.specs[id] = nil end
            end
        end
    end
end

-- MIT License (WoWSims team, copyright (c) 2022)
-- Permission is hereby granted, free of charge, to any person obtaining a copy
-- of this software and associated documentation files (the "Software"), to deal
-- in the Software without restriction, including without limitation the rights
-- to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
-- copies of the Software, and to permit persons to whom the Software is
-- furnished to do so, subject to the following conditions:
-- The above copyright notice and this permission notice shall be included in all
-- copies or substantial portions of the Software.
-- THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
-- IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
-- FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
-- AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
-- LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
-- OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
-- SOFTWARE.

