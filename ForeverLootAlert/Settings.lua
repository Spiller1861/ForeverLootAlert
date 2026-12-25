local _, F = ...
local L = F.L
local panel, controls, selectedPage
local moveActive, refreshing = false, false

local function button(parent, text, width, x, y)
    local control = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    control:SetSize(width, 25)
    control:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    control:SetText(text)
    return control
end

local function label(parent, text, x, y)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    fs:SetText(text)
    return fs
end

local function toggle(parent, text, x, y, change)
    local check = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    check:SetSize(26, 26)
    check:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    local caption = label(parent, text, x + 31, y - 6)
    caption:SetTextColor(0.9, 0.9, 0.92)
    check:SetScript("OnClick", function(self) change(self:GetChecked() and true or false) end)
    return check
end

local function slider(parent, text, x, y, low, high, step, format, change)
    local caption = label(parent, text, x, y)
    local control = CreateFrame("Slider", nil, parent, "OptionsSliderTemplate")
    control:SetSize(245, 16)
    control:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y - 26)
    control:SetMinMaxValues(low, high)
    control:SetValueStep(step)
    control:SetObeyStepOnDrag(true)
    if control.Low then control.Low:SetText(tostring(low)) end
    if control.High then control.High:SetText(tostring(high)) end
    if control.Text then control.Text:SetText("") end
    control:SetScript("OnValueChanged", function(_, value)
        caption:SetText(text .. "  " .. string.format(format, value))
        if not refreshing then change(value) end
    end)
    return control
end

local function updateIconLimit()
    local a = F.db.appearance
    local maxSize = math.min(100, a.height - 18)
    a.iconSize = math.min(a.iconSize, maxSize)
    controls.look.iconSize:SetMinMaxValues(32, maxSize)
    if controls.look.iconSize.High then controls.look.iconSize.High:SetText(tostring(maxSize)) end
    controls.look.iconSize:SetValue(a.iconSize)
end

local function refresh()
    if not panel or not F.db then return end
    refreshing = true
    controls.enabled:SetChecked(F.db.enabled)
    controls.sound:SetChecked(F.db.sound)
    controls.sync:SetChecked(F.db.sync)
    controls.debug:SetChecked(F.db.debug)
    local a = F.db.appearance
    controls.look.width:SetValue(a.width)
    controls.look.height:SetValue(a.height)
    updateIconLimit()
    controls.look.opacity:SetValue(a.opacity)
    controls.look.gap:SetValue(a.gap)
    controls.direction:SetText(a.direction == "UP" and L.STACK_UP or L.STACK_DOWN)
    controls.duration:SetValue(F.db.duration)
    controls.scale:SetValue(F.db.scale)
    controls.quality:SetText(F.QualityName(F.db.minQuality))
    for quality, check in pairs(controls.sounds) do
        check:SetChecked(F.db.soundQuality[quality] ~= false)
        controls.kitLabels[quality]()
    end
    controls.move:SetText(moveActive and L.LOCK or L.MOVE)
    if controls.refreshGear then controls.refreshGear() end
    refreshing = false
    F.ApplyAppearance()
end

local function showPage(page)
    selectedPage = page
    for name, frame in pairs(controls.pages) do
        frame:SetShown(name == page)
        controls.tabs[name]:SetEnabled(name ~= page)
    end
    if page == "appearance" then
        F.PreviewAppearance(controls.preview)
    else
        F.HideAppearancePreview()
        if moveActive then
            moveActive = F.SetMoving(false)
            controls.move:SetText(L.MOVE)
        end
    end
end

local function createPanel()
    if panel then return end
    panel = CreateFrame("Frame", "ForeverLootAlertSettingsFrame", UIParent, "BackdropTemplate")
    panel:SetSize(760, 580)
    panel:SetPoint("CENTER")
    local availableWidth, availableHeight = UIParent:GetWidth(), UIParent:GetHeight()
    if type(availableWidth) == "number" and type(availableHeight) == "number" then
        panel:SetScale(math.min(1, (availableWidth - 20) / 760, (availableHeight - 20) / 580))
    end
    panel:SetFrameStrata("DIALOG")
    panel:SetMovable(true)
    panel:EnableMouse(true)
    panel:SetClampedToScreen(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", function(self) self:StartMoving() end)
    panel:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    panel:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14,
        insets = { left=3, right=3, top=3, bottom=3 } })
    panel:SetBackdropColor(0.055, 0.065, 0.085, 0.97)
    panel:SetBackdropBorderColor(0.4, 0.42, 0.46)
    local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 18, -16)
    title:SetText(L.TITLE .. " " .. F.version .. " — " .. L.SETTINGS)
    local close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -4)
    controls = { sounds = {}, kitLabels = {}, pages = {}, tabs = {}, look = {} }
    for i, entry in ipairs({{"general", L.SETTINGS}, {"appearance", L.LOOK_TAB}, {"sounds", L.SOUND_TAB},
        {"gear", L.GEAR_TAB}, {"diagnostics", L.DEBUG}}) do
        local name, text = entry[1], entry[2]
        local frame = CreateFrame("Frame", nil, panel)
        frame:SetPoint("TOPLEFT", panel, "TOPLEFT", 15, -83)
        frame:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -15, 54)
        frame:Hide()
        controls.pages[name] = frame
        controls.tabs[name] = button(panel, text, 140, 20+(i-1)*144, -47)
        controls.tabs[name]:SetScript("OnClick", function() showPage(name) end)
    end
    local general = controls.pages.general
    local look = controls.pages.appearance
    local sounds = controls.pages.sounds
    controls.enabled = toggle(general, L.ENABLE, 10, -12, function(value)
        F.db.enabled = value
        if not value then F.HideNotifications() end
    end)
    label(general, L.QUALITY, 15, -58)
    controls.quality = button(general, "", 245, 13, -80)
    local qualities = F.Qualities()
    controls.quality:SetScript("OnClick", function(self)
        local index = 0
        for i, quality in ipairs(qualities) do if quality == F.db.minQuality then index = i; break end end
        F.db.minQuality = qualities[(index % #qualities) + 1]
        self:SetText(F.QualityName(F.db.minQuality))
    end)
    controls.duration = slider(general, L.DURATION, 15, -134, 3, 30, 1, "%d",
        function(value) F.db.duration = math.floor(value + 0.5) end)
    controls.sync = toggle(general, L.SYNC, 10, -207, function(value) F.db.sync = value end)
    local hint = label(general, L.SYNC_HINT, 15, -242)
    hint:SetWidth(390)
    hint:SetJustifyH("LEFT")
    hint:SetTextColor(0.65, 0.7, 0.78)
    controls.debug = toggle(general, L.DEBUG_LOG, 10, -290, function(value) F.db.debug = value end)

    local configs = {
        {"width", L.CARD_WIDTH, 280, 760, 10, "%d"},
        {"height", L.CARD_HEIGHT, 68, 150, 2, "%d"},
        {"iconSize", L.ICON_SIZE, 32, 100, 2, "%d"},
        {"opacity", L.OPACITY, 0.25, 1, 0.01, "%.2f"},
        {"gap", L.CARD_GAP, 0, 30, 1, "%d"},
    }
    for index, config in ipairs(configs) do
        local key = config[1]
        controls.look[key] = slider(look, config[2], 10, -10-(index-1)*61,
            config[3], config[4], config[5], config[6], function(value)
                F.db.appearance[key] = value
                if key == "height" then updateIconLimit() end
                F.ApplyAppearance()
            end)
    end
    controls.scale = slider(look, L.SCALE, 10, -315, 0.65, 1.5, 0.05, "%.2f",
        function(value) F.db.scale = value; F.ApplyPosition() end)
    controls.direction = button(look, L.STACK_DOWN, 245, 10, -375)
    controls.direction:SetScript("OnClick", function(self)
        local a = F.db.appearance
        a.direction = a.direction == "UP" and "DOWN" or "UP"
        self:SetText(a.direction == "UP" and L.STACK_UP or L.STACK_DOWN)
        F.ApplyAppearance()
    end)
    controls.move = button(look, L.MOVE, 245, 10, -406)
    controls.move:SetScript("OnClick", function(self)
        moveActive = F.SetMoving(not moveActive)
        self:SetText(moveActive and L.LOCK or L.MOVE)
    end)
    local previewLabel = label(look, L.PREVIEW_CARD, 300, -24)
    previewLabel:SetWidth(405)
    previewLabel:SetJustifyH("CENTER")
    controls.preview = CreateFrame("Frame", nil, look)
    controls.preview:SetPoint("TOPLEFT", look, "TOPLEFT", 292, -58)
    controls.preview:SetSize(420, 200)
    local bg = controls.preview:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.035, 0.045, 0.065, 0.95)
    local previewHint = label(look, L.PREVIEW_HINT, 300, -277)
    previewHint:SetWidth(405)
    previewHint:SetJustifyH("LEFT")
    previewHint:SetTextColor(0.68, 0.72, 0.8)
    if F.BuildGearSettings then
        controls.refreshGear = F.BuildGearSettings(controls.pages.gear, {label=label, button=button, toggle=toggle})
    end
    if F.BuildDiagnostics then
        F.BuildDiagnostics(controls.pages.diagnostics, {label=label, button=button, toggle=toggle})
    end

    controls.sound = toggle(sounds, L.SOUND, 10, -12, function(value) F.db.sound = value end)
    local soundScroll = CreateFrame("ScrollFrame", nil, sounds, "UIPanelScrollFrameTemplate")
    soundScroll:SetPoint("TOPLEFT", 10, -55)
    soundScroll:SetPoint("BOTTOMRIGHT", -26, 8)
    local soundContent = CreateFrame("Frame", nil, soundScroll)
    local soundQualities = F.SoundQualities()
    soundContent:SetSize(675, math.max(1, #soundQualities * 40))
    soundScroll:SetScrollChild(soundContent)
    for index, quality in ipairs(soundQualities) do
        local q = quality
        local y = -(index - 1) * 40
        controls.sounds[q] = toggle(soundContent, F.QualityName(q), 0, y, function(value)
            F.db.soundQuality[q] = value
        end)
        local choose = button(soundContent, "", 310, 205, y)
        local function setKitLabel() choose:SetText(F.SoundKitName(F.SoundKitFor(q))) end
        controls.kitLabels[q] = setKitLabel
        setKitLabel()
        choose:SetScript("OnClick", function()
            local kits, current = F.SoundKits(), F.SoundKitFor(q)
            local indexInList = 0
            for n, id in ipairs(kits) do if id == current then indexInList = n; break end end
            F.db.soundKits[q] = kits[indexInList % #kits + 1]
            setKitLabel()
        end)
        local preview = button(soundContent, L.PREVIEW, 115, 525, y)
        preview:SetScript("OnClick", function() F.PreviewSound(q) end)
    end
    button(panel, L.TEST, 170, 20, -540):SetScript("OnClick", F.Test)
    button(panel, L.HISTORY, 170, 215, -540):SetScript("OnClick", F.ShowHistory)
    button(panel, L.RESET, 170, 410, -540):SetScript("OnClick", function()
        StaticPopup_Show("FOREVER_LOOT_ALERT_RESET")
    end)
    panel:SetScript("OnHide", function()
        F.HideAppearancePreview()
        if moveActive then moveActive = F.SetMoving(false) end
    end)
    panel:Hide()
    if UISpecialFrames then UISpecialFrames[#UISpecialFrames + 1] = panel:GetName() end
end

function F.ShowSettings()
    createPanel()
    refresh()
    panel:Show()
    showPage(selectedPage or "general")
end

function F.OnReady()
    moveActive = false
    F.RefreshMinimapButton()
    F.SetMoving(false)
    F.ApplyPosition()
    refresh()
end

StaticPopupDialogs.FOREVER_LOOT_ALERT_RESET = {
    text = L.RESET_CONFIRM,
    button1 = L.CONFIRM, button2 = L.CANCEL,
    OnAccept = function() F.ResetSettings(); refresh() end,
    timeout = 0, whileDead = true, hideOnEscape = true,
}

SLASH_FOREVERLOOTALERT1 = "/floot"
SlashCmdList.FOREVERLOOTALERT = function(message)
    if not F.db then return end
    local command = (message or ""):match("^%s*(%S*)"):lower()
    if command == "history" then F.ShowHistory()
    elseif command == "test" then F.Test()
    elseif command == "debug" then
        F.db.debug = not F.db.debug
        F.Print(F.db.debug and L.DEBUG_ON or L.DEBUG_OFF)
        refresh()
    elseif command == "reset" then StaticPopup_Show("FOREVER_LOOT_ALERT_RESET")
    elseif command == "status" then F.Print(string.format(L.STATUS, F.version, #F.db.diagnostics))
    else F.ShowSettings() end
end

