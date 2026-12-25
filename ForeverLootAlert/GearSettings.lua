local _, F = ...
local L = F.L

function F.BuildGearSettings(page, ui)
    local label, toggle = ui.label, ui.toggle
    local classes = F.GetClasses()
    local classChecks, specChecks = {}, {}
    local function selection(id)
        local entry = F.db.gear.classes[id]
        if not entry then entry={enabled=false,specs={}}; F.db.gear.classes[id]=entry end
        return entry
    end
    local function refreshChecks()
        for id, entry in pairs(classChecks) do
            local choice = selection(id)
            local all = choice.enabled and not next(choice.specs)
            entry.widget:SetChecked(all)
            entry.partial:SetShown(choice.enabled and not all)
        end
        for _, entry in ipairs(specChecks) do
            local choice = selection(entry.classID)
            entry.widget:SetChecked(F.IsSpecSelected(choice, entry.specID))
        end
    end
    label(page,L.CLASS_FILTERS,10,-8)
    local hint=label(page,L.ALL_CLASS_HINT,10,-32)
    hint:SetWidth(308); hint:SetJustifyH("LEFT"); hint:SetTextColor(.7,.75,.8)
    local scroll=CreateFrame("ScrollFrame",nil,page,"UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT",10,-76); scroll:SetSize(305,350)
    local list=CreateFrame("Frame",nil,scroll)
    list:SetSize(280,1); scroll:SetScrollChild(list)
    local y=0
    for _, class in ipairs(classes) do
        local id=class.id
        local icon=list:CreateTexture(nil,"ARTWORK")
        icon:SetSize(22,22); icon:SetPoint("TOPLEFT",list,"TOPLEFT",2,-y-2)
        local coords=CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class.token]
        if coords then
            icon:SetTexture("Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes")
            icon:SetTexCoord(unpack(coords))
        else
            local atlas="classicon-"..tostring(class.token):lower()
            if C_Texture and F.Call(C_Texture.GetAtlasInfo,atlas) then icon:SetAtlas(atlas)
            else icon:SetTexture(134400) end
        end
        local classCheck=toggle(list,class.name,28,-y,function(value)
            local choice = selection(id)
            choice.enabled, choice.specs = value, {}
            refreshChecks()
        end)
        local partial = classCheck:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        partial:SetPoint("CENTER")
        partial:SetText("–")
        classChecks[id] = {widget=classCheck, partial=partial}
        y=y+30
        for _, spec in ipairs(class.specs) do
            local sid=spec.id
            local widget=toggle(list,spec.name,52,-y,function(value)
                local choice=selection(id)
                if choice.enabled and not next(choice.specs) and not value then
                    for _, candidate in ipairs(class.specs) do choice.specs[candidate.id] = true end
                end
                choice.specs[sid]=value and true or nil
                choice.enabled = next(choice.specs) ~= nil
                local all = choice.enabled
                for _, candidate in ipairs(class.specs) do
                    if not choice.specs[candidate.id] then all = false; break end
                end
                if all then choice.specs = {} end
                refreshChecks()
            end)
            specChecks[#specChecks+1]={classID=id,specID=sid,widget=widget}
            y=y+27
        end
        y=y+8
    end
    list:SetHeight(math.max(1,y))
    local upgrade=toggle(page,L.SHOW_UPGRADES,350,-6,function(value) F.db.gear.showUpgrade=value end)
    local score=toggle(page,L.SHOW_GEARSCORE,350,-40,function(value) F.db.gear.showGearScore=value end)
    local compareHint=label(page,L.STAT_COMPARE_HINT,350,-80)
    compareHint:SetWidth(355)
    compareHint:SetJustifyH("LEFT")
    compareHint:SetTextColor(.7,.75,.8)
    return function()
        refreshChecks()
        upgrade:SetChecked(F.db.gear.showUpgrade)
        score:SetChecked(F.db.gear.showGearScore)
    end
end
