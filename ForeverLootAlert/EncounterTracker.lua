local _, F = ...
F.fights = {}
local current, serial = nil, 0

function F.SourceCreature(guid)
    if F.IsSecret(guid) or type(guid) ~= "string" then return nil end
    local map, creature = guid:match("^Creature%-%d+%-%d+%-(%d+)%-%d+%-(%d+)%-%x+$")
    return tonumber(creature), tonumber(map)
end

local function captureUnits(fight)
    for index = 1, 5 do
        local guid = F.Call(UnitGUID, "boss" .. index)
        if guid and F.SourceCreature(guid) then fight.guids[guid] = true end
    end
end

local function make(id, name, context)
    serial = serial + 1
    local stamp = time()
    return { key = tostring(context.map) .. ":" .. stamp .. ":" .. serial,
        id = id, name = name, instanceName = context.name, map = context.map,
        difficulty = context.difficulty, time = stamp, started = GetTime(),
        guids = {}, creatures = {}, sources = {}, historyDrops = {}, eventTotals = {}, emitted = {}, pending = {} }
end

function F.CurrentFight()
    return current
end

function F.FindFight(id, map, killTime)
    local context = F.GetContext()
    if not context or context.map ~= map then return nil end
    local found
    for _, fight in ipairs(F.fights) do
        if fight.id == id and fight.map == map and fight.difficulty == context.difficulty and
            fight.ended and GetTime() - fight.ended <= 1800 and
            (not killTime or math.abs(fight.time - killTime) <= 8) and
            (not found or fight.ended > found.ended) then found = fight end
    end
    return found
end

function F.FindSource(guid, encounterID, killTime)
    local context = F.GetContext()
    local creature, map = F.SourceCreature(guid)
    if not context or not creature or map ~= context.map then return nil end
    local match, ambiguous
    for _, fight in ipairs(F.fights) do
        if fight.map == context.map and fight.difficulty == context.difficulty and
            GetTime() - fight.ended <= 1800 and
            (not encounterID or encounterID == fight.id) and
            (not killTime or math.abs(fight.time - killTime) <= 8) then
            if fight.guids[guid] then return fight end
            if fight.creatures[creature] then
                if match then ambiguous = true end
                match = fight
            end
        end
    end
    if not ambiguous then return match end
end

function F.StartEncounter(id, name)
    local context = F.GetContext()
    if not F.db or not F.db.enabled or not context or F.IsSecret(id) or F.IsSecret(name)
        or type(id) ~= "number" or type(name) ~= "string" then return end
    current = make(id, name, context)
    F.Record("encounter_start", { id = id, name = name, map = context.map })
    captureUnits(current)
    if F.CaptureLootBaseline then F.CaptureLootBaseline(current) end
end

function F.EndEncounter(id, name, difficulty, size, success, status)
    if F.IsSecret(id) or F.IsSecret(name) or F.IsSecret(success) then return end
    local context = F.GetContext()
    local fight = current
    current = nil
    if not context or not F.db or not F.db.enabled or success ~= 1 then return end
    if type(id) ~= "number" or type(name) ~= "string" then return end
    if not fight or fight.id ~= id or fight.map ~= context.map then fight = make(id, name, context) end
    captureUnits(fight)
    if not F.IsSecret(status) and type(status) == "table" then
        for _, unit in ipairs(status) do
            if not F.IsSecret(unit) and type(unit) == "table" then
                local creature = unit.creatureID
                if not F.IsSecret(creature) and type(creature) == "number" then
                    fight.creatures[creature] = true
                end
            end
        end
    end
    fight.time = time()
    fight.ended = GetTime()
    local creatureCount, guidCount = 0, 0
    for _ in pairs(fight.creatures) do creatureCount = creatureCount + 1 end
    for _ in pairs(fight.guids) do guidCount = guidCount + 1 end
    F.Record("encounter_end", { id = id, name = name, creatures = creatureCount, guids = guidCount })
    table.insert(F.fights, 1, fight)
    while #F.fights > 20 do table.remove(F.fights) end
    if F.FlushFight then F.FlushFight(fight) end
    if F.ScanEncounterHistory then F.ScanEncounterHistory(fight) end
    return fight
end

local frame = CreateFrame("Frame")
for _, event in ipairs({"ENCOUNTER_START", "ENCOUNTER_END", "INSTANCE_ENCOUNTER_ENGAGE_UNIT", "PLAYER_ENTERING_WORLD"}) do
    pcall(frame.RegisterEvent, frame, event)
end
frame:SetScript("OnEvent", function(_, event, ...)
    if event == "ENCOUNTER_START" then F.StartEncounter(...)
    elseif event == "ENCOUNTER_END" then F.EndEncounter(...)
    elseif event == "INSTANCE_ENCOUNTER_ENGAGE_UNIT" and current then captureUnits(current)
    elseif event == "PLAYER_ENTERING_WORLD" then
        current = nil
        F.fights = {}
    end
end)

