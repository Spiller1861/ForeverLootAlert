local _, F = ...
local L = F.L
local button

local function position()
    local angle = math.rad(F.db.minimapAngle)
    local x = math.cos(angle) * (Minimap:GetWidth() / 2 + 5)
    local y = math.sin(angle) * (Minimap:GetHeight() / 2 + 5)
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

local function followCursor()
    local mx, my = Minimap:GetCenter()
    if not mx or not my then return end
    local px, py = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    local x, y = px / scale - mx, py / scale - my
    if x == 0 and y == 0 then return end
    local atan2 = math.atan2 or math.atan
    F.db.minimapAngle = math.deg(atan2(y, x)) % 360
    position()
end

local function hideTooltip(self)
    if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
end

local function stopDragging(self)
    self:SetScript("OnUpdate", nil)
    hideTooltip(self)
end

function F.RefreshMinimapButton()
    if not F.db or not Minimap then return end
    if not button then
        button = CreateFrame("Button", "ForeverLootAlertMinimapButton", Minimap)
        button:SetSize(31, 31)
        button:SetFrameLevel(Minimap:GetFrameLevel() + 8)
        button:SetClampedToScreen(true)
        button:EnableMouse(true)
        button:RegisterForClicks("LeftButtonUp")
        button:RegisterForDrag("LeftButton")

        local dragged = false
        button:SetScript("OnMouseDown", function() dragged = false end)
        button:SetScript("OnClick", function()
            if not dragged then F.ShowSettings() end
        end)
        button:SetScript("OnDragStart", function(self)
            dragged = true
            hideTooltip(self)
            self:SetScript("OnUpdate", followCursor)
        end)
        button:SetScript("OnDragStop", stopDragging)
        button:SetScript("OnHide", stopDragging)
        button:SetScript("OnEnter", function(self)
            if self:GetScript("OnUpdate") then return end
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:SetText(L.TITLE)
            GameTooltip:AddLine(L.MINIMAP_OPEN, .9, .9, .9)
            GameTooltip:AddLine(L.MINIMAP_MOVE, .7, .7, .7)
            GameTooltip:Show()
        end)
        button:SetScript("OnLeave", hideTooltip)
        Minimap:HookScript("OnSizeChanged", position)
        position()

        button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
        local border = button:CreateTexture(nil, "OVERLAY")
        border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
        border:SetSize(53, 53)
        border:SetPoint("TOPLEFT", button, "TOPLEFT")

        local icon = button:CreateTexture(nil, "ARTWORK")
        icon:SetSize(20, 20)
        icon:SetPoint("CENTER", button, "CENTER", 0, 1)
        icon:SetTexture("Interface\\Icons\\INV_Misc_Bag_10")
        local mask = button:CreateMaskTexture()
        mask:SetAllPoints(icon)
        mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        icon:AddMaskTexture(mask)
        return
    end
    position()
end

local login = CreateFrame("Frame")
login:RegisterEvent("PLAYER_LOGIN")
login:SetScript("OnEvent", function(self)
    F.RefreshMinimapButton()
    self:UnregisterEvent("PLAYER_LOGIN")
end)
