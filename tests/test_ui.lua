-- Lightweight mock smoke test for native UI construction and actions.
local F, frames, timers = {}, {}, {}
local currentTime = 100
function GetTime() return currentTime end
function time() return 1700000000 end
date = os.date
function GetLocale() return os.getenv("FLOOT_TEST_LOCALE") or "ruRU" end
function GetInstanceInfo() return "Dungeon", "party", 1, "Normal", 5,0,false,289 end
local function newObject(name)
    local obj = { name=name, scripts={}, events={}, text="", shown=true, value=0, scroll=0 }
    local methods = {
        SetScript=function(self,event,handler) self.scripts[event]=handler end,
        HookScript=function(self,event,handler) self.scripts[event]=handler end,
        RegisterEvent=function(self,event) self.events[event]=true end,
        UnregisterEvent=function(self,event) self.events[event]=nil end,
        SetText=function(self,text) self.text=text end,
        GetText=function(self) return self.text end,
        GetName=function(self) return self.name end,
        GetFrameLevel=function() return 1 end,
        CreateTexture=function(self)
            local texture=newObject()
            self.textures=self.textures or {}
            self.textures[#self.textures+1]=texture
            return texture
        end,
        CreateMaskTexture=function() return newObject() end,
        SetTexture=function(self,asset) self.asset=asset end,
        AddMaskTexture=function(self,mask) self.mask=mask end,
        EnableMouse=function(self,enabled) self.mouseEnabled=enabled end,
        CreateFontString=function() return newObject() end,
        SetChecked=function(self,value) self.checked=value end,
        GetChecked=function(self) return self.checked end,
        SetValue=function(self,value)
            self.value=value
            if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self,value) end
        end,
        SetSize=function(self,w,h) self.width,self.height=w,h end,
        GetVerticalScroll=function(self) return self.scroll end,
        GetVerticalScrollRange=function() return 0 end,
        SetVerticalScroll=function(self,v) self.scroll=v end,
        GetPoint=function() return "TOPRIGHT",nil,"TOPRIGHT",-30,-160 end,
        IsShown=function(self) return self.shown end,
        Show=function(self) self.shown=true end,
        Hide=function(self) self.shown=false end,
        SetShown=function(self,v) self.shown=v end,
    }
    return setmetatable(obj,{__index=function(_,key)
        if methods[key] then return methods[key] end
        if key=="Low" or key=="High" or key=="Text" or key=="item" or key=="link" or key=="textures" then return nil end
        return function() end
    end})
end
function CreateFrame(_, name)
    local f=newObject(name)
    frames[#frames+1]=f
    return f
end
UIParent=newObject("UIParent")
Minimap=newObject("Minimap")
function Minimap:GetWidth() return 140 end
function Minimap:GetHeight() return 140 end
function Minimap:GetCenter() return 100,100 end
function Minimap:GetEffectiveScale() return .5 end
function GetCursorPosition() return 50,95 end
GameTooltip=newObject("GameTooltip")
function GameTooltip:IsOwned() return false end
StaticPopupDialogs={}
SlashCmdList={}
UISpecialFrames={}
function StaticPopup_Show() end
ITEM_QUALITY_COLORS={[0]={r=.5,g=.5,b=.5},[1]={r=1,g=1,b=1},[2]={r=0,g=1,b=0},[3]={r=0,g=.4,b=1},[4]={r=.6,g=.2,b=1},[5]={r=1,g=.5,b=0}}
SOUNDKIT={IG_MAINMENU_OPTION_CHECKBOX_ON=1,READY_CHECK=2,UI_EPICLOOT_TOAST=3}
local played=0
function PlaySound(kit) played=played+1;lastPlayedKit=kit;return true end
C_Timer={After=function(_,cb) timers[#timers+1]=cb end}
local qualityByID={[25]=1,[15255]=2,[14538]=3,[17103]=4,[19019]=5}
C_Item={GetItemInfo=function(id)
    return "Item "..id,"|cnIQ3:|Hitem:"..id.."|h[Item]|h|r",qualityByID[id] or 3,60,55,"Armor","Cloth",1,"INVTYPE_CHEST",123
end}
local tooltipLines={}
function GameTooltip:AddLine(line) tooltipLines[#tooltipLines+1]=line end
for _,file in ipairs({"Locales","Core","EncounterTracker","LootTracker","Sync","GearProfiles","GearScore","MarketData",
    "DropRates","GearEvaluator","GearSettings","Notifications","History","Diagnostics","Minimap","Settings"}) do
    assert(loadfile("ForeverLootAlert/"..file..".lua"))("ForeverLootAlert",F)
end
for _,frame in ipairs(frames) do
    if frame.events.ADDON_LOADED then frame.scripts.OnEvent(frame,"ADDON_LOADED","ForeverLootAlert") end
end
local minimapButton
for _, frame in ipairs(frames) do
    if frame.name == "ForeverLootAlertMinimapButton" then minimapButton=frame; break end
end
assert(minimapButton and minimapButton.width==31 and minimapButton.mouseEnabled==true)
assert(minimapButton.textures[2].asset=="Interface\\Icons\\INV_Misc_Bag_10")
assert(minimapButton.textures[2].mask.asset=="Interface\\CharacterFrame\\TempPortraitAlphaMask")
minimapButton.scripts.OnMouseDown(minimapButton)
minimapButton.scripts.OnDragStart(minimapButton)
minimapButton.scripts.OnUpdate(minimapButton)
minimapButton.scripts.OnDragStop(minimapButton)
assert(math.abs(F.db.minimapAngle-90)<.001 and minimapButton.scripts.OnUpdate==nil)
assert(F.NormalizeSettings(F.db).minimapAngle==F.db.minimapAngle)
local framesAfterDrag=#frames
minimapButton.scripts.OnClick(minimapButton)
assert(#frames==framesAfterDrag, "dragging must not open settings")
minimapButton.scripts.OnMouseDown(minimapButton)
minimapButton.scripts.OnClick(minimapButton)
assert(#frames>framesAfterDrag, "clicking the minimap button opens settings")
assert(F.SoundKitFor(0)==31581 and F.SoundKitFor(1)==51402 and F.SoundKitFor(2)==233239)
assert(F.SoundKitFor(3)==31578 and F.SoundKitFor(4)==63971 and F.SoundKitFor(5)==50111 and F.SoundKitFor(6)==50111)
assert(#F.SoundQualities()==6 and not F.SoundKitName(63971):find("63971",1,true))
F.PreviewSound(0); assert(lastPlayedKit==31581)
F.PreviewSound(1); assert(lastPlayedKit==51402)
F.PreviewSound(2); assert(lastPlayedKit==233239)
local historyBefore=#F.db.history
local tabs = {}
local testButtons = 0
for _, frame in ipairs(frames) do
    if frame.scripts.OnClick and frame.text == F.L.TEST then testButtons = testButtons + 1 end
    if frame.scripts.OnClick and (frame.text == F.L.LOOK_TAB or frame.text == F.L.SOUND_TAB or frame.text == F.L.GEAR_TAB
        or frame.text == F.L.DEBUG) then
        tabs[frame.text] = frame
    end
end
assert(tabs[F.L.LOOK_TAB] and tabs[F.L.SOUND_TAB] and tabs[F.L.GEAR_TAB])
assert(tabs[F.L.DEBUG] and testButtons==1 and #F.DemoCards()==6)
tabs[F.L.DEBUG].scripts.OnClick()
local runDiagnostics
for _, frame in ipairs(frames) do
    assert(frame.text ~= "Запустить все тесты" and frame.text ~= "Run all tests")
    if frame.text == "Обновить состояние" or frame.text == "Refresh status" then runDiagnostics=frame end
end
assert(runDiagnostics and runDiagnostics.scripts.OnClick)
runDiagnostics.scripts.OnClick()
local diagnostics=F.RunDiagnostics()
assert(#diagnostics==7 and diagnostics[1].id=="addon" and diagnostics[1].status=="ready")
tabs[F.L.GEAR_TAB].scripts.OnClick()
for _,frame in ipairs(frames) do
    assert(not (frame.text == F.L.PREVIEW_CARD and frame.scripts.OnClick), "preview must be a label")
end
tabs[F.L.LOOK_TAB].scripts.OnClick()
assert(#F.db.history==historyBefore and _G.lastSoundQuality==nil and _G.queuedSoundQuality==nil)
local previewCard
for _,frame in ipairs(frames) do if frame.preview == true and frame.width then previewCard=frame end end
assert(previewCard and previewCard.width==420)
assert(previewCard.scripts.OnUpdate == nil)
F.db.appearance.width=560; F.db.appearance.height=100; F.db.appearance.iconSize=70; F.ApplyAppearance()
assert(previewCard.width==560 and previewCard.height==100)
tabs[F.L.SOUND_TAB].scripts.OnClick()
assert(not previewCard:IsShown())
assert(F.SoundKitFor(4)==63971)
local previousPlay = PlaySound
PlaySound = function() return nil end
assert(not F.PreviewSound(4))
assert(F.db.diagnostics[#F.db.diagnostics].success == false)
PlaySound = previousPlay
local before = played
F.Notify({name="Common",link="item:25",quality=1,icon=123}, {name="Boss"})
F.Notify({name="Epic",link="item:17103",quality=4,icon=123}, {name="Boss"})
assert(#timers == 1 and played == before)
currentTime = currentTime + 1
table.remove(timers, 1)()
assert(played == before + 1 and lastPlayedKit == 63971)
F.HideNotifications()
F.Notify({name="Mock BoE",link="item:1",quality=4,icon=123,quantity=2,vendorPrice=12540}, {name="Boss"},
    {boe=true,price={copper=2450000,age=1,source="mock"},dropRate={percent=12.5,source="mock"},
        itemLevel=68,comparisons={{name="Equipped",changes={{key="ITEM_MOD_DAMAGE_PER_SECOND_SHORT",delta=3.5},
            {key="ITEM_MOD_STAMINA_SHORT",delta=-2}}}}})
local enriched
for _,frame in ipairs(frames) do
    if type(frame.item)=="table" and frame.item.name=="Mock BoE" then enriched=frame end
end
assert(enriched and enriched.extraRows==4 and enriched.height>=132)
assert(enriched.detail:GetText():find(string.format(F.L.ITEM_LEVEL,68),1,true))
assert(enriched.extras[1]:GetText():find(F.L.PRICE_LABEL,1,true))
assert(enriched.extras[2]:GetText():find("+3.5 "..F.L.WEAPON_DPS,1,true) and enriched.extras[2]:GetText():find("-2 ",1,true))
local vendorText = enriched.extras[3]:GetText()
assert(vendorText:find(F.L.VENDOR_UNIT_PRICE.." 1 ",1,true) and vendorText:find(" 25 ",1,true)
    and vendorText:find(" 40 ",1,true))
assert(enriched.extras[4]:GetText() == string.format(F.L.DROP_CHANCE,12.5))
enriched.iconButton.scripts.OnEnter(enriched.iconButton)
local tooltipText=table.concat(tooltipLines,"\n")
assert(tooltipText:find(string.format(F.L.STAT_COMPARE_WITH,"Equipped"),1,true))
assert(tooltipText:find(F.L.WEAPON_DPS,1,true) and tooltipText:find("-2 ",1,true))
F.HideNotifications()
F.Notify({name="Mock BoP",link="item:2",quality=4,icon=123,bindType=1,vendorPrice=107}, {name="Boss"}, {})
assert(enriched.extraRows==1 and enriched.extras[1]:GetText():find(F.L.VENDOR_PRICE.." 1 ",1,true))
assert(not enriched.extras[2]:IsShown() and not enriched.extras[3]:IsShown() and not enriched.extras[4]:IsShown())
F.HideNotifications()
SlashCmdList.FOREVERLOOTALERT("history")
SlashCmdList.FOREVERLOOTALERT("test")
while #timers>0 do currentTime=currentTime+1;table.remove(timers,1)() end
assert(#F.db.history==0 and played>0)
assert(F.db.diagnostics[#F.db.diagnostics].kind=="sound" and F.db.diagnostics[#F.db.diagnostics].preview==true)
F.SetMoving(true)
F.SetMoving(false)
F.ApplyPosition()
local initialFrames=#frames
for _,frame in ipairs(frames) do if frame.scripts.OnUpdate then frame.scripts.OnUpdate(frame,11) end end
assert(#frames==initialFrames)
F.HideNotifications()
assert(F.HistoryMatches({quality=3,name="Тёмный меч"},{name="Гандлинг",instanceName="Некроситет"},
    {quality=-1,boss="ГАНДЛИНГ",item="МЕЧ",search="НЕКРОСИТЕТ"}))
print("PASS: native UI construction, slash commands, demo isolation, timer and localized search mock")

