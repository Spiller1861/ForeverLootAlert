local _, F = ...

local function tr(en, ru)
    return GetLocale() == "ruRU" and ru or en
end

function F.RunDiagnostics()
    local db = F.db
    if not db then return {} end

    local latest = {}
    local lastBoE, lastLootSound
    for _, entry in ipairs(db.diagnostics) do
        if type(entry) == "table" and entry.version == F.version and type(entry.kind) == "string" then
            latest[entry.kind] = entry
            if entry.kind == "loot" and entry.bindType == 2 then lastBoE = entry end
            if entry.kind == "sound" and entry.preview == false then lastLootSound = entry end
        end
    end

    local rows = {}
    local function row(id, name, status, detail)
        rows[#rows+1] = { id=id, name=name, status=status, detail=detail }
    end
    row("addon", "Forever Loot Alert " .. F.version, db.enabled and "ready" or "off",
        db.enabled and tr("Loot notifications are enabled.", "Уведомления о добыче включены.")
            or tr("Enable loot notifications on the Settings tab.", "Включи уведомления на вкладке «Настройки»."))

    local loot, fight = latest.loot, latest.encounter_end
    local name = tr("Boss loot", "Добыча боссов")
    if db.enabled then
        if loot then
            row("loot", name, "ready", loot.display
                and tr("The last confirmed item passed your notification filters.", "Последний подтверждённый предмет прошёл фильтры уведомлений.")
                or tr("Your filters hid the last confirmed item. Check item quality and class filters.", "Последний подтверждённый предмет скрыт фильтрами качества или класса."))
        else
            row("loot", name, "waiting", fight
                and tr("A boss fight was recorded. Open the boss loot window to check item detection.", "Бой записан. Открой окно добычи босса, чтобы проверить обнаружение предметов.")
                or tr("Kill a dungeon or raid boss and open the loot window.", "Победи босса подземелья или рейда и открой окно добычи."))
        end
    end

    local soundOn = false
    for _, quality in ipairs(F.SoundQualities()) do
        if db.soundQuality[quality] ~= false then soundOn = true; break end
    end
    name = tr("Loot sound", "Звук добычи")
    if not db.sound or not soundOn then
        row("sound", name, "off", tr("Enable sound and an item quality on the Sounds tab.", "Включи звук и нужное качество на вкладке «Звуки»."))
    elseif lastLootSound and lastLootSound.success == false then
        row("sound", name, "error", tr("The last loot sound failed. Try another sound on the Sounds tab.", "Клиент отклонил последний звук добычи. Попробуй другой на вкладке «Звуки»."))
    elseif lastLootSound and lastLootSound.success == true then
        row("sound", name, "ready", tr("The client accepted the last loot sound. If silent, check Sound Effects volume.",
            "Клиент принял последний звук добычи. Если его не слышно, проверь громкость звуковых эффектов."))
    else
        row("sound", name, "waiting", tr("No loot sounds recorded. Use Listen on the Sounds tab to check audibility.",
            "Звук добычи пока не записан. Проверь слышимость через «Прослушать» на вкладке «Звуки»."))
    end

    name = tr("Equipment comparison", "Сравнение экипировки")
    if not db.gear.showUpgrade then
        row("comparison", name, "off", tr("Enable comparison on the Classes and Gear tab.", "Включи сравнение на вкладке «Классы и экипировка»."))
    elseif loot and loot.upgradeKnown then
        row("comparison", name, "ready", tr("The last item could be compared. Hover the card icon for details.",
            "Последний предмет удалось сравнить. Подробности доступны при наведении на иконку."))
    else
        row("comparison", name, "waiting", tr("A comparable equipped item and stats for both items are required.",
            "Нужна подходящая надетая вещь и характеристики обоих предметов."))
    end

    name = tr("Auction price", "Цена аукциона")
    if not F.GetAuctionPriceAPI() then
        row("auction", name, "unavailable", tr("Enable Auctionator to show auction prices on bind-on-equip loot.",
            "Для аукционных цен экипировки BoE нужен включённый Auctionator."))
    elseif lastBoE and lastBoE.priceKnown then
        row("auction", name, "ready", tr("Auctionator had a price for the last bind-on-equip item.", "Auctionator нашёл цену последнего предмета BoE."))
    elseif lastBoE then
        row("auction", name, "waiting", tr("No recent cached price for the last bind-on-equip item.", "В кэше Auctionator нет свежей цены последнего предмета BoE."))
    else
        row("auction", name, "waiting", tr("Auctionator is available. Waiting for bind-on-equip loot.", "Auctionator доступен. Ожидается добыча BoE."))
    end

    name = tr("Group sharing", "Обмен с группой")
    local registration = latest.sync_register
    if not db.sync or not db.enabled then
        row("sync", name, "off", tr("Enable loot notifications and group sharing on the Settings tab.",
            "Включи уведомления и обмен с группой на вкладке «Настройки»."))
    elseif registration and registration.success == false then
        row("sync", name, "error", tr("Group sharing could not start. Reload the interface with /reload.",
            "Не удалось запустить обмен. Перезагрузи интерфейс командой /reload."))
    elseif latest.sync_receive then
        row("sync", name, "ready", tr("Confirmed boss loot was received from a group member.",
            "Получена подтверждённая добыча босса от участника группы."))
    else
        row("sync", name, "waiting", tr("To check sharing, defeat a boss with another player who has this addon.",
            "Для проверки победи босса с другим игроком, у которого установлен аддон."))
    end

    local loaded = latest.loaded
    row("settings", tr("Saved settings", "Сохранение настроек"), loaded and loaded.settingsRestored and "ready" or "waiting",
        loaded and loaded.settingsRestored and tr("Settings were restored on load.", "Настройки восстановлены при загрузке.")
            or tr("Use /reload to verify that settings are restored.", "Выполни /reload, чтобы проверить восстановление настроек."))
    return rows
end

function F.BuildDiagnostics(page, ui)
    local refresh = ui.button(page,tr("Refresh status","Обновить состояние"),190,12,-10)
    local scroll = CreateFrame("ScrollFrame",nil,page,"UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT",page,"TOPLEFT",12,-48)
    scroll:SetPoint("BOTTOMRIGHT",page,"BOTTOMRIGHT",-30,12)
    local body = CreateFrame("Frame",nil,scroll)
    body:SetSize(670,1)
    scroll:SetScrollChild(body)
    local lines = {}
    local colors = {ready={.3,1,.4},error={1,.35,.35},waiting={.75,.77,.81},off={.75,.77,.81},unavailable={1,.8,.2}}
    local states = {ready=tr("Ready","Работает"),error=tr("Error","Ошибка"),
        waiting=tr("Waiting","Ожидание"),off=tr("Off","Выключено"),unavailable=tr("Unavailable","Недоступно")}

    local function render()
        local y, index = 0, 0
        local function line(text, color)
            index=index+1
            local fs=lines[index]
            if not fs then
                fs=body:CreateFontString(nil,"OVERLAY","GameFontNormal")
                fs:SetWidth(660)
                fs:SetJustifyH("LEFT")
                fs:SetWordWrap(true)
                lines[index]=fs
            end
            fs:ClearAllPoints()
            fs:SetPoint("TOPLEFT",body,"TOPLEFT",0,-y)
            fs:SetTextColor(color[1],color[2],color[3])
            fs:SetText(text)
            fs:Show()
            y=y+math.max(19,(fs:GetStringHeight() or 0)+4)
        end

        for _, result in ipairs(F.RunDiagnostics()) do
            line(result.name .. " — " .. states[result.status], colors[result.status])
            line(result.detail, {.76,.78,.82})
            y=y+8
        end
        for i=index+1,#lines do lines[i]:Hide() end
        body:SetHeight(math.max(1,y))
    end
    refresh:SetScript("OnClick",render)
    page:HookScript("OnShow",render)
end
