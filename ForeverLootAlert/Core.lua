-- SPDX-License-Identifier: MIT
--[[
MIT License

Copyright (c) 2026 Forever Loot Alert contributors

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
]]
local addonName, F = ...
F.addonName = addonName
F.version = "0.4.3"

local function defaults()
    return { version = F.version, enabled = true, minQuality = 0, duration = 10, scale = 1, sound = true,
        soundQuality = {}, soundKits = {}, sync = true, history = {}, debug = false, diagnostics = {},
        gear = { classes = {}, showUpgrade = true, showGearScore = true },
        appearance = { width = 420, height = 78, iconSize = 50, opacity = 0.96, gap = 6, direction = "DOWN" },
        minimapAngle = 205,
        position = { point = "TOPRIGHT", relativePoint = "TOPRIGHT", x = -30, y = -160 } }
end

local function clamp(value, fallback, low, high)
    if type(value) ~= "number" or value ~= value then return fallback end
    return math.max(low, math.min(high, value))
end

local function settings(saved)
    local db = defaults()
    if type(saved) ~= "table" then return db end
    for key, default in pairs(db) do
        if type(saved[key]) == type(default) then db[key] = saved[key] end
    end
    db.duration = clamp(db.duration, 10, 3, 30)
    db.scale = clamp(db.scale, 1, 0.65, 1.5)
    db.minQuality = math.floor(clamp(db.minQuality, 0, 0, 20))
    db.minimapAngle = clamp(db.minimapAngle, 205, 0, 360) % 360
    local appearance = db.appearance
    appearance.width = clamp(appearance.width, 420, 280, 760)
    appearance.height = clamp(appearance.height, 78, 68, 150)
    appearance.iconSize = clamp(appearance.iconSize, 50, 32, math.min(100, appearance.height - 18))
    appearance.opacity = clamp(appearance.opacity, 0.96, 0.25, 1)
    appearance.gap = clamp(appearance.gap, 6, 0, 30)
    appearance.direction = appearance.direction == "UP" and "UP" or "DOWN"
    local gear = db.gear
    if type(gear.classes) ~= "table" then gear.classes = {} end
    if type(gear.showUpgrade) ~= "boolean" then gear.showUpgrade = true end
    if type(gear.showGearScore) ~= "boolean" then gear.showGearScore = true end
    for classID, selection in pairs(gear.classes) do
        if type(classID) ~= "number" or type(selection) ~= "table" then
            gear.classes[classID] = nil
        else
            selection.enabled = selection.enabled == true
            if type(selection.specs) ~= "table" then selection.specs = {} end
        end
    end
    for quality, kit in pairs(db.soundKits) do
        if type(quality) ~= "number" or type(kit) ~= "number" or kit < 1 or kit % 1 ~= 0 then
            db.soundKits[quality] = nil
        end
    end
    for i = #db.history, 1, -1 do
        local fight = db.history[i]
        if type(fight) ~= "table" or type(fight.items) ~= "table" then table.remove(db.history, i) end
    end
    while #db.history > 100 do table.remove(db.history) end
    while #db.diagnostics > 250 do table.remove(db.diagnostics, 1) end
    return db
end
F.NormalizeSettings = settings

function F.IsSecret(value)
    return type(issecretvalue) == "function" and issecretvalue(value)
end

function F.Call(fn, ...)
    if type(fn) ~= "function" then return nil end
    local function results(ok, ...)
        if not ok then return nil end
        for i = 1, select("#", ...) do
            if F.IsSecret(select(i, ...)) then return nil end
        end
        return ...
    end
    return results(pcall(fn, ...))
end

function F.Print(message)
    print("|cff70b9ffForever Loot Alert|r " .. tostring(message))
end

function F.Debug(message)
    if F.db and F.db.debug then F.Print(message) end
end

function F.Record(kind, fields)
    if not F.db then return end
    local event = { kind = kind, time = time(), uptime = GetTime(), version = F.version }
    for key, value in pairs(fields or {}) do
        if not F.IsSecret(value) and (type(value) == "number" or type(value) == "boolean") then
            event[key] = value
        elseif not F.IsSecret(value) and type(value) == "string" then
            event[key] = value:sub(1, 200)
        end
    end
    local records = F.db.diagnostics
    records[#records + 1] = event
    if #records > 250 then table.remove(records, 1) end
end

function F.ResetSettings()
    local history = F.db.history
    local diagnostics = F.db.diagnostics
    F.db = defaults()
    F.db.history = history
    F.db.diagnostics = diagnostics
    ForeverLootAlertDB = F.db
    if F.OnReady then F.OnReady() end
    F.Record("reset")
end

function F.GetContext()
    local name, kind, difficulty, _, _, _, _, map = F.Call(GetInstanceInfo)
    if (kind ~= "party" and kind ~= "raid") or type(map) ~= "number" or type(difficulty) ~= "number" then return nil end
    return { name = name, kind = kind, map = map, difficulty = difficulty }
end

function F.Emit(item, fight, isTest)
    if not F.db or not F.db.enabled then return false end
    local assessment = F.AssessGear and F.AssessGear(item, fight) or nil
    local display = isTest or (assessment and F.ShouldNotify and F.ShouldNotify(item, fight, assessment)
        or (not assessment and item.quality >= F.db.minQuality))
    if not isTest then
        if F.AddHistory then F.AddHistory(item, fight) end
        F.Record("loot", { fight = fight.id, item = item.id, quantity = item.quantity,
            quality = item.quality, display = display and true or false, bindType = item.bindType,
            matches = assessment and assessment.matches, priceKnown = assessment and assessment.price ~= nil,
            upgradeKnown = assessment and assessment.comparisons ~= nil, rateKnown = assessment and assessment.dropRate ~= nil })
    end
    if display and F.Notify then F.Notify(item, fight, assessment) end
    return true
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent", function(_, _, name)
    if name ~= addonName then return end
    local saved = ForeverLootAlertDB
    local persisted = type(saved) == "table" and saved.version == F.version and
        type(saved.appearance) == "table" and type(saved.gear) == "table" and type(saved.soundQuality) == "table"
    F.db = settings(saved)
    if F.NormalizeGearSelections then F.NormalizeGearSelections(F.db.gear) end
    ForeverLootAlertDB = F.db
    F.db.version = F.version
    local client, build, _, interface = F.Call(GetBuildInfo)
    F.Record("loaded", { client = client, build = build, interface = interface, settingsRestored = persisted })
    if F.OnReady then F.OnReady() end
    frame:UnregisterEvent("ADDON_LOADED")
end)

