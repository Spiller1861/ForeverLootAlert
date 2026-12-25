local _, F = ...
local L = F.L
local historyWindow, refresh
local upper = "АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯ"
local lower = "абвгдеёжзийклмнопрстуфхцчшщъыьэюя"
local cyrillic = {}
for index = 1, #upper, 2 do cyrillic[upper:sub(index, index + 1)] = lower:sub(index, index + 1) end
local function lowered(value)
    if type(value) ~= "string" then return "" end
    value = value:gsub("[\208\209][\128-\191]", cyrillic)
    return (strlower or string.lower)(value)
end

local function contains(value, query)
    return query == "" or lowered(value):find(lowered(query), 1, true) ~= nil
end

local function matches(item, fight, filters)
    return (filters.quality == -1 or (tonumber(item.quality) or -1) >= filters.quality) and
        contains(fight.name, filters.boss) and contains(item.name, filters.item) and
        (contains(item.name, filters.search) or contains(fight.name, filters.search) or
            contains(fight.instanceName, filters.search))
end

F.HistoryMatches = matches

function F.AddHistory(item, fight)
    if type(fight.key) ~= "string" and type(fight.key) ~= "number" then return end
    local history = F.db.history
    local entry
    for _, existing in ipairs(history) do
        if existing.key == fight.key then entry = existing; break end
    end
    if not entry then
        entry = { key = fight.key, id = fight.id, name = fight.name, instanceName = fight.instanceName,
            time = fight.time or time(), map = fight.map, difficulty = fight.difficulty, items = {} }
        table.insert(history, 1, entry)
        while #history > 100 do table.remove(history) end
    end
    entry.items[#entry.items + 1] = {
        id = item.id, name = item.name, link = item.link, quality = item.quality,
        icon = item.icon, subType = item.subType, quantity = item.quantity or 1,
        equipLoc = item.equipLoc, classID = item.classID, subClassID = item.subClassID,
        bindType = item.bindType, minLevel = item.minLevel, setID = item.setID,
    }
    if historyWindow and historyWindow:IsShown() then refresh() end
end

function F.ClearHistory()
    F.db.history = {}
    if historyWindow and historyWindow:IsShown() then refresh() end
end

local function button(parent, text, w, h)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(w, h)
    b:SetText(text)
    return b
end

local function edit(parent, label, width, x)
    local caption = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    caption:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -42)
    caption:SetText(label)
    local box = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    box:SetPoint("TOPLEFT", parent, "TOPLEFT", x + 5, -57)
    box:SetSize(width - 10, 26)
    box:SetAutoFocus(false)
    box:SetMaxLetters(80)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    box:SetScript("OnTextChanged", function() if refresh then refresh() end end)
    return box
end

local function createHistory()
    if historyWindow then return end
    local window = CreateFrame("Frame", "ForeverLootAlertHistoryFrame", UIParent, "BackdropTemplate")
    historyWindow = window
    window:SetSize(660, 480)
    window:SetPoint("CENTER")
    window:SetFrameStrata("DIALOG")
    window:SetMovable(true)
    window:EnableMouse(true)
    window:SetClampedToScreen(true)
    window:RegisterForDrag("LeftButton")
    window:SetScript("OnDragStart", function(self) self:StartMoving() end)
    window:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    window:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14,
        insets = { left=3, right=3, top=3, bottom=3 } })
    window:SetBackdropColor(0.055, 0.065, 0.085, 0.97)
    window:SetBackdropBorderColor(0.4, 0.42, 0.46)
    local title = window:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 18, -16)
    title:SetText(L.HISTORY)
    local close = CreateFrame("Button", nil, window, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -4)
    local clear = button(window, L.CLEAR, 150, 25)
    clear:SetPoint("BOTTOMRIGHT", -18, 12)
    clear:SetScript("OnClick", function() StaticPopup_Show("FOREVER_LOOT_ALERT_CLEAR") end)
    local search = edit(window, L.SEARCH, 150, 18)
    local boss = edit(window, L.BOSS_SEARCH, 150, 174)
    local item = edit(window, L.ITEM_SEARCH, 150, 330)
    local quality = -1
    local qualityChoices = {-1}
    for _, q in ipairs(F.Qualities()) do qualityChoices[#qualityChoices + 1] = q end
    local qualityIndex = 1
    local qualityButton = button(window, F.QualityName(quality), 150, 25)
    qualityButton:SetPoint("TOPRIGHT", -18, -56)
    qualityButton:SetScript("OnClick", function()
        qualityIndex = qualityIndex % #qualityChoices + 1
        quality = qualityChoices[qualityIndex]
        qualityButton:SetText(F.QualityName(quality))
        refresh()
    end)
    local scroll = CreateFrame("ScrollFrame", nil, window, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 18, -96)
    scroll:SetPoint("BOTTOMRIGHT", -37, 48)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(602, 1)
    scroll:SetScrollChild(content)
    local rows, entries = {}, {}
    local ROW_HEIGHT = 35
    local VISIBLE_ROWS = 13

    local function row(index)
        if rows[index] then return rows[index] end
        local r = CreateFrame("Button", nil, content)
        r:SetSize(600, 32)
        local bg = r:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        r.bg = bg
        r.label = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        r.label:SetPoint("LEFT", 38, 0)
        r.label:SetWidth(550)
        r.label:SetJustifyH("LEFT")
        r.label:SetWordWrap(false)
        r.icon = r:CreateTexture(nil, "ARTWORK")
        r.icon:SetPoint("LEFT", 4, 0)
        r.icon:SetSize(26, 26)
        r:SetScript("OnEnter", function(self)
            if not self.link then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetHyperlink(self.link)
            GameTooltip:Show()
        end)
        r:SetScript("OnLeave", function(self) if GameTooltip:IsOwned(self) then GameTooltip:Hide() end end)
        rows[index] = r
        return r
    end

    local function render()
        local first = math.floor(scroll:GetVerticalScroll() / ROW_HEIGHT) + 1
        for index = 1, VISIBLE_ROWS do
            local entry = entries[first + index - 1]
            local line = row(index)
            if entry then
                line:ClearAllPoints()
                line:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -(first + index - 2) * ROW_HEIGHT)
                line:SetHeight(32)
                line.label:SetText(entry.text)
                line.label:SetTextColor(entry.r, entry.g, entry.b)
                line.label:ClearAllPoints()
                line.label:SetPoint("LEFT", entry.header and 7 or 40, 0)
                line.label:SetWidth(entry.header and 590 or 550)
                line.icon:SetTexture(entry.icon)
                line.icon:SetShown(entry.icon ~= nil)
                line.link = entry.link
                line.bg:SetColorTexture(entry.header and 0.115 or 0.077, 0.1, 0.14, 0.9)
                line:Show()
            else
                line:Hide()
                line.link = nil
            end
        end
    end
    scroll:HookScript("OnVerticalScroll", render)
    refresh = function()
        local filters = { quality=quality, boss=boss:GetText(), item=item:GetText(), search=search:GetText() }
        entries = {}
        local function place(text, link, icon, r, g, b, header)
            entries[#entries + 1] = { text=text, link=link, icon=icon, r=r, g=g, b=b, header=header }
        end
        for _, fight in ipairs(F.db.history) do
            local headerAdded = false
            for _, loot in ipairs(fight.items or {}) do
                local equipment = loot.equipLoc ~= "INVTYPE_AMMO" and loot.classID ~= 6
                if equipment and not loot.equipLoc and loot.link and F.ReadItemMetadata then
                    equipment = F.ReadItemMetadata(loot.link, 1) ~= false
                end
                if equipment and matches(loot, fight, filters) then
                    if not headerAdded then
                        local dateText = date("%d.%m.%Y %H:%M", fight.time or time())
                        place((fight.name or L.UNKNOWN_BOSS) .. "  •  " ..
                            (fight.instanceName or L.UNKNOWN_INSTANCE) .. "  •  " .. dateText,
                            nil, nil, 0.85, 0.77, 0.55, true)
                        headerAdded = true
                    end
                    local r, g, b = F.QualityColor(loot.quality)
                    place((loot.name or loot.link) .. ((loot.quantity or 1) > 1 and
                        " ×" .. tostring(loot.quantity) or ""), loot.link, loot.icon, r, g, b, false)
                end
            end
        end
        if #entries == 0 then place(L.EMPTY, nil, nil, 0.7, 0.7, 0.7, true) end
        content:SetHeight(math.max(1, #entries * ROW_HEIGHT))
        scroll:SetVerticalScroll(math.min(scroll:GetVerticalScroll(), scroll:GetVerticalScrollRange()))
        render()
    end
    window:Hide()
    if UISpecialFrames then UISpecialFrames[#UISpecialFrames + 1] = window:GetName() end
end

function F.ShowHistory()
    createHistory()
    refresh()
    historyWindow:Show()
end

StaticPopupDialogs.FOREVER_LOOT_ALERT_CLEAR = {
    text = L.CLEAR_CONFIRM,
    button1 = L.CONFIRM, button2 = L.CANCEL,
    OnAccept = function() F.ClearHistory() end,
    timeout = 0, whileDead = true, hideOnEscape = true,
}
