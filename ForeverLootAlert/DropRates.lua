local _, F = ...
-- Keys: build:instanceMapID:difficultyID:encounterID:itemID.
-- Values: { percent = number, source = source URL, date = YYYY-MM-DD }.
-- No exact, version-matched Forever rates were validated during research.
local verified = {}
function F.LookupDropRate(records, build, item, fight)
    if not item or not fight or not fight.map or not fight.difficulty or not fight.id then return nil end
    if not build then return nil end
    local key = table.concat({build, fight.map, fight.difficulty, fight.id, item.id}, ":")
    local entry = records[key]
    if type(entry) == "table" and type(entry.percent) == "number" and entry.percent >= 0 and entry.percent <= 100
        and type(entry.source) == "string" and entry.source ~= "" then return entry end
end
function F.GetDropRate(item,fight)
    local _, build = F.Call(GetBuildInfo)
    return F.LookupDropRate(verified, build, item, fight)
end
