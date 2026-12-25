local _, F = ...
local L = F.L
local WIDTH, HEIGHT, GAP, ICON = 420, 78, 6, 50
local MAX_VISIBLE, MAX_QUEUE = 4, 24
local anchor, mover
local previewCard, previewParent
local active, pending, pool = {}, {}, {}
local lastSound = -10
local queuedSounds, soundFlushScheduled = {}, false
local moving = false
local soundDefs = { [0]=31581, [1]=51402, [2]=233239, [3]=31578, [4]=63971, [5]=50111 }
local availableKits = {51402,254761,233239,31581,31578,63971,50111}
function F.SoundQualities() return {0,1,2,3,4,5} end
local function appearance()
    local a = F.db and F.db.appearance or {}
    WIDTH = math.max(280, math.min(760, tonumber(a.width) or 420))
    HEIGHT = math.max(68, math.min(150, tonumber(a.height) or 78))
    GAP = math.max(0, math.min(30, tonumber(a.gap) or 6))
    ICON = math.min(math.max(32, math.min(100, tonumber(a.iconSize) or 50)), HEIGHT - 18)
    return a
end

local function solid(parent, layer, r, g, b, a)
    local texture = parent:CreateTexture(nil, layer)
    texture:SetColorTexture(r, g, b, a)
    return texture
end

local function edges(frame, parent)
    local edge = {}
    for i = 1, 4 do edge[i] = solid(parent, "OVERLAY", 1, 1, 1, 1) end
    edge[1]:SetPoint("TOPLEFT", frame, "TOPLEFT")
    edge[1]:SetPoint("TOPRIGHT", frame, "TOPRIGHT")
    edge[1]:SetHeight(2)
    edge[2]:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT")
    edge[2]:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT")
    edge[2]:SetHeight(2)
    edge[3]:SetPoint("TOPLEFT", frame, "TOPLEFT")
    edge[3]:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT")
    edge[3]:SetWidth(2)
    edge[4]:SetPoint("TOPRIGHT", frame, "TOPRIGHT")
    edge[4]:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT")
    edge[4]:SetWidth(2)
    return edge
end

local function soundKit(quality)
    local kits=F.db and F.db.soundKits or {}
    quality = math.min(5, quality)
    return tonumber(kits[quality]) or soundDefs[quality]
end
local function emitSound(quality, preview)
    local kit = soundKit(quality)
    local success = false
    if kit and type(PlaySound) == "function" then
        local ok, result = pcall(PlaySound, kit, "SFX")
        success = ok and not F.IsSecret(result) and result == true
    end
    F.Record("sound", { quality=quality, kit=kit, success=success, preview=preview and true or false })
    return success
end
local function playQuality(quality, demo)
    quality = math.min(5, quality)
    if not F.db or not F.db.sound or F.db.soundQuality[quality] == false then return end
    queuedSounds[quality] = queuedSounds[quality] == "loot" and "loot" or (demo and "demo" or "loot")
    if soundFlushScheduled then return end
    soundFlushScheduled = true
    local wait = math.max(0.08, 1.1 - (GetTime() - lastSound))
    local function flush()
        soundFlushScheduled = false
        local highest, kind
        if F.db and F.db.sound then
            for candidate, source in pairs(queuedSounds) do
                if F.db.soundQuality[candidate] ~= false and (not highest or (kind == "demo" and source == "loot")
                    or (kind == source and candidate > highest)) then
                    highest, kind = candidate, source
                end
            end
        end
        queuedSounds = {}
        if highest then
            lastSound = GetTime()
            emitSound(highest, kind == "demo")
        end
    end
    if C_Timer and C_Timer.After then C_Timer.After(wait,flush) else flush() end
end

function F.PreviewSound(quality)
    if not F.db then return false end
    local success = emitSound(quality, true)
    if not success then F.Print(L.SOUND_UNAVAILABLE) end
    return success
end

local function layout()
    local a = appearance()
    local function resize(card)
        card:ClearAllPoints()
        local rows = card.extraRows or 0
        local cardHeight = math.max(HEIGHT, 68 + rows * 16)
        card:SetSize(WIDTH, cardHeight)
        card.iconButton:SetSize(ICON, ICON)
        card.iconButton:ClearAllPoints(); card.iconButton:SetPoint("LEFT", card, "LEFT", 10, 0)
        local top = math.floor((cardHeight - 68 - rows * 16) / 2) + 8
        for _,fs in ipairs({card.boss,card.name,card.detail}) do
            fs:ClearAllPoints()
            local offset = fs == card.boss and 0 or (fs == card.name and 15 or 33)
            fs:SetPoint("TOPLEFT", card, "TOPLEFT", ICON + 18, -top - offset)
            fs:SetWidth(WIDTH - ICON - 46)
            fs:SetHeight(fs == card.name and 18 or 14)
        end
        for index, fs in ipairs(card.extras) do
            fs:ClearAllPoints()
            fs:SetPoint("TOPLEFT", card, "TOPLEFT", ICON + 18, -top - 33 - index * 16)
            fs:SetWidth(WIDTH - ICON - 46)
            fs:SetHeight(14)
        end
        card.glow:ClearAllPoints(); card.glow:SetPoint("CENTER",card.iconButton,"CENTER"); card.glow:SetSize(ICON+19,ICON+19)
        card.track:ClearAllPoints(); card.track:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", ICON + 18, 9); card.track:SetWidth(WIDTH - ICON - 44)
        if card.item then
            local fraction = card.preview and 1 or math.max(0, (card.duration - card.elapsed) / card.duration)
            card.progress:SetWidth(math.max(0.01, (WIDTH - ICON - 44) * fraction))
        end
        card.background:SetColorTexture(0.06,0.07,0.1,tonumber(a.opacity) or 0.96)
        return cardHeight
    end
    for _,card in ipairs(pool) do resize(card) end
    local offset, previousHeight = 0, 0
    for index, card in ipairs(active) do
        local cardHeight = resize(card)
        if index > 1 then
            offset = offset + (a.direction == "UP" and cardHeight + GAP or -previousHeight - GAP)
        end
        card:SetPoint("TOPLEFT", anchor, "TOPLEFT", 0, offset)
        previousHeight = cardHeight
    end
    anchor:SetSize(WIDTH, HEIGHT)
    if previewCard and previewCard:IsShown() then
        local previewHeight = resize(previewCard)
        local width = previewParent:GetWidth() or 410
        local height = previewParent:GetHeight() or 180
        previewCard:SetScale(math.min(1, math.max(0.1, width / WIDTH), math.max(0.1, height / previewHeight)))
        previewCard:SetPoint("CENTER", previewParent, "CENTER")
    end
end

local function createAnchor()
    if anchor then return end
    anchor = CreateFrame("Frame", nil, UIParent)
    anchor:SetSize(WIDTH, HEIGHT)
    anchor:SetFrameStrata("HIGH")
    anchor:SetMovable(true)
    anchor:SetClampedToScreen(true)
    mover = CreateFrame("Button", nil, anchor)
    mover:SetAllPoints()
    mover:SetFrameLevel(anchor:GetFrameLevel() + 15)
    local bg = solid(mover, "BACKGROUND", 0.08, 0.09, 0.12, 0.95)
    bg:SetAllPoints()
    local title = mover:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("CENTER")
    title:SetText(L.MOVE_HINT)
    mover:RegisterForDrag("LeftButton")
    mover:SetScript("OnDragStart", function() anchor:StartMoving() end)
    mover:SetScript("OnDragStop", function()
        anchor:StopMovingOrSizing()
        local point, _, relativePoint, x, y = anchor:GetPoint()
        F.db.position = { point = point, relativePoint = relativePoint, x = x, y = y }
    end)
    mover:Hide()
end

function F.ApplyPosition()
    createAnchor()
    local pos = F.db.position or {}
    local valid = { TOP=true, TOPLEFT=true, TOPRIGHT=true, BOTTOM=true, BOTTOMLEFT=true,
        BOTTOMRIGHT=true, CENTER=true, LEFT=true, RIGHT=true }
    local point = valid[pos.point] and pos.point or "TOPRIGHT"
    local relative = valid[pos.relativePoint] and pos.relativePoint or point
    anchor:ClearAllPoints()
    anchor:SetPoint(point, UIParent, relative, tonumber(pos.x) or -30, tonumber(pos.y) or -160)
    local a=appearance()
    anchor:SetSize(WIDTH,HEIGHT)
    anchor:SetScale(math.max(0.65, math.min(1.5, tonumber(F.db.scale) or 1)))
end

function F.SetMoving(value)
    createAnchor()
    moving = value and true or false
    mover:SetShown(moving)
    return moving
end

local showNext
local function dismiss(card)
    if not card.item then return end
    if GameTooltip:IsOwned(card.iconButton) then GameTooltip:Hide() end
    for i, current in ipairs(active) do
        if current == card then table.remove(active, i); break end
    end
    card:SetScript("OnUpdate", nil)
    card.item = nil
    card.preview = nil
    card.assessment = nil
    card:Hide()
    pool[#pool + 1] = card
    layout()
    showNext()
end

local function statChange(change)
    local label = change.key == "ITEM_MOD_DAMAGE_PER_SECOND_SHORT" and L.WEAPON_DPS or _G[change.key]
    if change.key == "ITEM_MOD_ARMOR_SHORT" then label = RESISTANCE0_NAME or label end
    if type(label) ~= "string" or label == "" then
        label = change.key:gsub("^ITEM_MOD_", ""):gsub("_SHORT$", ""):gsub("_", " "):lower()
    end
    local amount = change.delta % 1 == 0 and string.format("%+d", change.delta) or string.format("%+.1f", change.delta)
    local positive = change.delta > 0
    return (positive and "|cff3de082↑ " or "|cffff4a52↓ ") .. amount .. " " .. label .. "|r"
end

local function newCard(parent)
    parent = parent or anchor
    local card = CreateFrame("Frame", nil, parent)
    appearance(); card:SetSize(WIDTH, HEIGHT)
    card:SetFrameLevel(parent:GetFrameLevel() + 2)
    card.background = solid(card, "BACKGROUND", 0.06, 0.07, 0.1, tonumber(appearance().opacity) or 0.96)
    card.background:SetAllPoints()
    card.tint = solid(card, "BORDER", 1, 1, 1, 0.08)
    card.tint:SetAllPoints()
    local icon = CreateFrame("Button", nil, card)
    card.iconButton = icon
    icon:SetSize(ICON, ICON)
    icon:SetPoint("LEFT", card, "LEFT", 10, 0)
    card.icon = icon:CreateTexture(nil, "ARTWORK")
    card.icon:SetAllPoints()
    card.icon:SetTexCoord(0.06, 0.94, 0.06, 0.94)
    card.glow = card:CreateTexture(nil, "ARTWORK")
    card.glow:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
    card.glow:SetPoint("CENTER", icon, "CENTER")
    card.glow:SetSize(ICON + 19, ICON + 19)
    card.glow:SetBlendMode("ADD")
    card.border = edges(icon, icon)
    icon:SetScript("OnEnter", function(self)
        if not card.item then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if card.item.link then GameTooltip:SetHyperlink(card.item.link)
        else GameTooltip:SetText(card.item.name) end
        local assessment = card.assessment
        if assessment and GameTooltip.AddLine then
            if card.demo then GameTooltip:AddLine(L.SAMPLE_BOSS, 0.7, 0.8, 0.9) end
            local classNames = {}
            for _, class in ipairs(assessment.classes or {}) do
                local name = type(class) == "table" and class.name or class
                if type(name) == "string" then classNames[#classNames+1] = name end
            end
            if #classNames > 0 then GameTooltip:AddLine(L.FITS_CLASSES .. " " .. table.concat(classNames,", "), .7,.8,.9,true) end
            if assessment.price then
                GameTooltip:AddLine(L.PRICE_SOURCE .. " " .. tostring(assessment.price.source or "Auctionator"), 1, 0.8, 0.3)
                if type(assessment.price.age) == "number" then
                    GameTooltip:AddLine(string.format(L.PRICE_AGE, math.floor(assessment.price.age)), 0.8, 0.8, 0.8)
                end
            end
            if assessment.comparisons and F.db.gear.showUpgrade then
                for _, comparison in ipairs(assessment.comparisons) do
                    GameTooltip:AddLine(string.format(L.STAT_COMPARE_WITH, comparison.name), .9, .9, .9, true)
                    if #comparison.changes == 0 then GameTooltip:AddLine(L.STAT_COMPARE_EQUAL, .7, .7, .7) end
                    for _, change in ipairs(comparison.changes) do GameTooltip:AddLine(statChange(change)) end
                end
            end
            if assessment.gearScore and F.db.gear.showGearScore then
                GameTooltip:AddLine(L.GEARSCORE_HINT, 0.7, 0.7, 0.7, true)
            end
            if assessment.dropRate and assessment.dropRate.source then
                GameTooltip:AddLine(L.DROP_SOURCE .. " " .. assessment.dropRate.source, 0.7, 0.7, 0.7, true)
            end
        end
        GameTooltip:Show()
    end)
    icon:SetScript("OnLeave", function(self)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    local function label(template, y)
        local fs = card:CreateFontString(nil, "OVERLAY", template)
        fs:SetPoint("TOPLEFT", card, "TOPLEFT", ICON + 18, y)
        fs:SetWidth(WIDTH - ICON - 46)
        fs:SetHeight(18)
        fs:SetJustifyH("LEFT")
        fs:SetWordWrap(false)
        return fs
    end
    card.boss = label("GameFontHighlightSmall", -9)
    card.boss:SetTextColor(0.83, 0.84, 0.86)
    card.name = label("GameFontNormalLarge", -25)
    card.detail = label("GameFontHighlightSmall", -47)
    card.detail:SetTextColor(0.8, 0.81, 0.84)
    card.extras = { label("GameFontHighlightSmall", -63), label("GameFontHighlightSmall", -79),
        label("GameFontHighlightSmall", -95), label("GameFontHighlightSmall", -111) }
    for _, fs in ipairs(card.extras) do fs:Hide() end
    card.track = solid(card, "ARTWORK", 0.13, 0.14, 0.16, 1)
    card.track:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", ICON + 18, 9)
    card.track:SetSize(WIDTH - ICON - 44, 2)
    card.progress = solid(card, "OVERLAY", 1, 1, 1, 1)
    card.progress:SetPoint("LEFT", card.track, "LEFT")
    card.progress:SetHeight(2)
    local close = CreateFrame("Button", nil, card)
    close:SetSize(22, 22)
    close:SetPoint("TOPRIGHT", card, "TOPRIGHT", -3, -3)
    local glyph = close:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    glyph:SetPoint("CENTER")
    glyph:SetText("×")
    glyph:SetTextColor(0.75, 0.77, 0.81)
    close:SetScript("OnClick", function()
        if card == previewCard then F.HideAppearancePreview() else dismiss(card) end
    end)
    close:SetScript("OnEnter", function() glyph:SetTextColor(1, 1, 1) end)
    close:SetScript("OnLeave", function() glyph:SetTextColor(0.75, 0.77, 0.81) end)
    card.close = close
    return card
end

local function money(copper)
    if type(copper) ~= "number" then return L.PRICE_NO_DATA end
    local amounts = {math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100}
    local icons = {"Gold", "Silver", "Copper"}
    local parts = {}
    for index, amount in ipairs(amounts) do
        if amount > 0 then
            parts[#parts+1] = tostring(amount) .. " |TInterface\\MoneyFrame\\UI-" .. icons[index] .. "Icon:12:12|t"
        end
    end
    return table.concat(parts, " ")
end

local function addExtra(card, text, r, g, b)
    card.extraRows = card.extraRows + 1
    local line = card.extras[card.extraRows]
    line:SetText(text)
    line:SetTextColor(r, g, b)
    line:Show()
end

local function renderCard(card, item, fight, assessment)
    card.item = item
    card.demo = fight.demo == true
    card.assessment = assessment
    card.extraRows = 0
    for _, fs in ipairs(card.extras) do fs:Hide() end
    local quality = tonumber(item.quality) or 0
    local r, g, b = F.QualityColor(quality)
    card.icon:SetTexture(item.icon or 134400)
    card.glow:SetVertexColor(r, g, b, 0.22)
    for _, border in ipairs(card.border) do border:SetColorTexture(r, g, b, 1) end
    card.tint:SetColorTexture(r, g, b, 0.085)
    card.name:SetTextColor(r, g, b)
    card.name:SetText(item.name or item.link)
    card.boss:SetText(card.demo and L.SAMPLE_BOSS or fight.name or fight.instanceName or L.UNKNOWN_BOSS)
    local multiple = (item.quantity or 1) > 1
    local detail = F.QualityName(quality) .. (multiple and " ×" .. tostring(item.quantity) or "")
    if assessment then
        if assessment.itemLevel then detail = detail .. " • " .. string.format(L.ITEM_LEVEL, assessment.itemLevel) end
        if F.db.gear.showGearScore and type(assessment.gearScore) == "number" then
            detail = detail .. " • " .. string.format(L.GEARSCORE_LABEL, assessment.gearScore)
        end
        local bind = assessment.boe and "|cffff9d3bBoE|r" or (item.bindType == 1 and L.BIND_PICKUP or "")
        local classes = {}
        for _, class in ipairs(assessment.classes or {}) do
            local name = type(class) == "table" and class.name or class
            if type(name) == "string" then classes[#classes + 1] = name end
        end
        if #classes > 0 then
            local classText = table.concat(classes, ", ", 1, math.min(2, #classes))
            if #classes > 2 then classText = classText .. " +" .. (#classes - 2) end
            bind = bind .. (bind ~= "" and " • " or "") .. classText
        end
        if bind ~= "" then detail = detail .. " • " .. bind end
        if assessment.boe then
            addExtra(card, L.PRICE_LABEL .. " " .. (assessment.price and money(assessment.price.copper) or L.PRICE_NO_DATA),
                1, 0.78, 0.18)
        end
        if assessment.comparisons and F.db.gear.showUpgrade then
            local changes = assessment.comparisons[1].changes
            local first, second = changes[1], changes[2]
            for i=2,#changes do
                if (first.delta > 0) ~= (changes[i].delta > 0) then second=changes[i]; break end
            end
            local summary = first and statChange(first) or L.STAT_COMPARE_EQUAL
            if second then summary = summary .. "  " .. statChange(second) end
            addExtra(card, summary, .8, .81, .84)
        end
    end
    if item.subType and item.subType ~= "" then detail = detail .. " • " .. item.subType end
    if item.vendorPrice then
        local label = multiple and L.VENDOR_UNIT_PRICE or L.VENDOR_PRICE
        addExtra(card, label .. " " .. money(item.vendorPrice), 0.91, 0.83, 0.65)
    end
    if assessment and assessment.dropRate and type(assessment.dropRate.percent) == "number" then
        addExtra(card, string.format(L.DROP_CHANCE, assessment.dropRate.percent), 0.8, 0.81, 0.84)
    end
    card.detail:SetText(detail)
    card.progress:SetColorTexture(r, g, b, 1)
    card.track:SetColorTexture(r * 0.26, g * 0.26, b * 0.26, 0.8)
end

showNext = function()
    while #active < MAX_VISIBLE and #pending > 0 do
        local entry = table.remove(pending, 1)
        local item, fight = entry.item, entry.fight
        local card = table.remove(pool) or newCard()
        local quality = tonumber(item.quality) or 0
        renderCard(card, item, fight, entry.assessment)
        card.duration = math.max(3, math.min(30, tonumber(F.db.duration) or 10))
        card.elapsed = 0
        card:SetAlpha(0)
        card:Show()
        active[#active + 1] = card
        card:SetScript("OnUpdate", function(self, elapsed)
            self.elapsed = self.elapsed + elapsed
            local left = self.duration - self.elapsed
            if left <= 0 then dismiss(self); return end
            self:SetAlpha(math.min(1, self.elapsed / 0.18, left / 0.35))
            self.progress:SetWidth(math.max(0.01, (WIDTH - ICON - 44) * left / self.duration))
        end)
        playQuality(quality, fight.demo)
    end
    layout()
end

function F.Notify(item, fight, assessment)
    if not F.db or not item or not fight then return end
    createAnchor()
    if #active == 0 then F.ApplyPosition() end
    if #pending >= MAX_QUEUE then return end
    pending[#pending + 1] = { item = item, fight = fight, assessment = assessment }
    showNext()
end

function F.ApplyAppearance()
    appearance()
    if anchor then F.ApplyPosition(); layout() end
end
function F.PreviewAppearance(parent)
    if F.Record then F.Record("demo", {}) end
    createAnchor()
    if not previewCard then
        previewParent = parent or anchor
        previewCard = newCard(previewParent)
        previewCard.preview = true
    elseif parent and parent ~= previewParent then
        previewParent = parent
        previewCard:SetParent(parent)
        previewCard:SetFrameLevel(parent:GetFrameLevel() + 2)
    end
    local item = { name=L.SAMPLE_ITEM, link="|Hitem:17103|h[" .. L.SAMPLE_ITEM .. "]|h",
        quality=4, icon=134400, quantity=1 }
    renderCard(previewCard, item, {demo=true})
    previewCard.close:Hide()
    previewCard:SetAlpha(1)
    previewCard:Show()
    layout()
end
function F.HideAppearancePreview()
    if previewCard then
        if GameTooltip:IsOwned(previewCard.iconButton) then GameTooltip:Hide() end
        previewCard:Hide()
    end
end
function F.SoundKits() return availableKits end
function F.SoundKitFor(quality) return soundKit(quality) end
function F.SoundKitName(id)
    local names={[51402]=L.SOUND_LESSER,[254761]=L.SOUND_TOAST,[233239]=L.SOUND_QUEST,
        [31581]=L.SOUND_BONUS,[31578]=L.SOUND_EPIC,[63971]=L.SOUND_LEGENDARY,[50111]=L.SOUND_RAID}
    return names[id] or L.SOUND_CUSTOM
end

function F.HideNotifications()
    queuedSounds = {}
    pending = {}
    while #active > 0 do dismiss(active[#active]) end
end

local demoIcons = {134400, 133483, 135652, 135055, 135150, 134708}

function F.DemoCards()
    local cards = {}
    for _, quality in ipairs(F.SoundQualities()) do
        local item = { name=L.SAMPLE_ITEM .. " — " .. F.QualityName(quality),
            quality=quality, icon=demoIcons[quality+1], quantity=1, bindType=quality==2 and 2 or 1 }
        if quality >= 2 then item.vendorPrice = 1250 * quality end
        local assessment = { itemLevel=48+quality*4, gearScore=45+quality*38, boe=quality==2 }
        if quality == 2 then
            assessment.price = { copper=1254000, source=L.SAMPLE_BOSS }
            assessment.comparisons = {{name=L.SAMPLE_ITEM, changes={{key="ITEM_MOD_INTELLECT_SHORT",delta=-4}}}}
        elseif quality == 3 then
            assessment.boe, item.bindType = true, 2
        elseif quality == 4 then
            assessment.comparisons = {{name=L.SAMPLE_ITEM, changes={{key="ITEM_MOD_DAMAGE_PER_SECOND_SHORT",delta=3.5},
                {key="ITEM_MOD_INTELLECT_SHORT",delta=8},{key="ITEM_MOD_STAMINA_SHORT",delta=-5}}}}
            assessment.dropRate = { percent=12.5, source=L.SAMPLE_BOSS }
        end
        cards[#cards+1] = {item=item, assessment=assessment}
    end
    return cards
end

function F.Test()
    for _, card in ipairs(active) do if card.demo then return end end
    for _, entry in ipairs(pending) do if entry.fight.demo then return end end
    F.Record("demo", {})
    for _, entry in ipairs(F.DemoCards()) do
        F.Notify(entry.item, {demo=true}, entry.assessment)
    end
end
