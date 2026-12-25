local _, F = ...
local en = {
    TITLE = "Forever Loot Alert",
    MINIMAP_OPEN = "Click to open settings",
    MINIMAP_MOVE = "Drag to move around the minimap",
    ENABLE = "Enable notifications",
    QUALITY = "Minimum quality",
    DURATION = "Notification duration (seconds)",
    SCALE = "Notification scale",
    MOVE = "Move notifications",
    LOCK = "Lock position",
    SOUND = "Play sounds",
    SYNC = "Synchronize with group members",
    HISTORY = "Loot history",
    TEST = "Test notifications",
    RESET = "Reset settings",
    RESET_CONFIRM = "Reset Forever Loot Alert settings?",
    CLEAR = "Clear history",
    CLEAR_CONFIRM = "Delete all saved loot history?",
    SEARCH = "Search",
    BOSS_SEARCH = "Boss",
    ITEM_SEARCH = "Item",
    EMPTY = "No matching loot.",
    ALL = "All qualities",
    CLOSE = "Close",
    PREVIEW = "Preview",
    DEBUG = "Diagnostics",
    DEBUG_LOG = "Detailed logging",
    DEBUG_ON = "Diagnostics enabled.",
    DEBUG_OFF = "Diagnostics disabled.",
    STATUS = "Version %s • saved diagnostic records: %d",
    SAMPLE_BOSS = "Test notification",
    SAMPLE_NOT_READY = "Item data is loading. Try the test again in a moment.",
    SYNC_HINT = "Other players need the addon for shared loot.",
    MOVE_HINT = "Drag here to move alerts",
    SETTINGS = "Settings",
    CONFIRM = "Confirm",
    CANCEL = "Cancel",
    UNKNOWN_BOSS = "Unknown boss",
    UNKNOWN_INSTANCE = "Unknown instance",
    NONE = "None",
    SOUND_UNAVAILABLE = "This client did not play the requested sound.",
    NOTIFY_LOOK = "Notification appearance",
    CARD_WIDTH = "Card width", CARD_HEIGHT = "Card height", ICON_SIZE = "Icon size",
    OPACITY = "Background opacity", CARD_GAP = "Card spacing", CARD_SCALE = "Card scale",
    STACK_UP = "Stack upward", STACK_DOWN = "Stack downward", PREVIEW_CARD = "Preview card",
    SAMPLE_ITEM = "Sample item",
    PREVIEW_HINT = "The preview follows your appearance settings. Use Test notifications to see the actual size and stack on screen.",
    GEAR_TAB = "Classes and gear",
    LOOK_TAB = "Appearance",
    SOUND_TAB = "Sounds",
    FITS_CLASSES = "Suitable classes:",
    CLASS_FILTERS = "Class and specialization filters",
    ALL_CLASS_HINT = "No selected classes = all gear. BoE always shown.",
    SHOW_UPGRADES = "Compare equipped stats",
    ITEM_LEVEL = "Item level %d",
    STAT_COMPARE_HINT = "Loot cards show stat changes for the equipped item in the same slot. Hover the icon for details.",
    STAT_COMPARE_WITH = "Compared with %s",
    STAT_COMPARE_EQUAL = "No changes in available stats",
    WEAPON_DPS = "Weapon DPS",
    SHOW_GEARSCORE = "Show item GearScore",
    GEARSCORE_LABEL = "GearScore: %d",
    GEARSCORE_HINT = "Item GearScore is based on item level, quality and slot.",
    BIND_PICKUP = "Bind on pickup",
    PRICE_LABEL = "Auction Price:",
    VENDOR_PRICE = "Vendor Sell Price:",
    VENDOR_UNIT_PRICE = "Vendor (each):",
    PRICE_NO_DATA = "No data",
    PRICE_SOURCE = "Price source:",
    PRICE_AGE = "Last seen %d day(s) ago",
    DROP_CHANCE = "Drop chance: %.1f%%",
    DROP_SOURCE = "Drop chance source:",
    SOUND_LESSER="Lesser loot", SOUND_TOAST="Loot toast", SOUND_QUEST="World quest",
    SOUND_BONUS="Bonus loot", SOUND_EPIC="Epic loot", SOUND_LEGENDARY="Legendary loot",
    SOUND_RAID="Triumph", SOUND_CUSTOM="Custom sound",
}
local ru = {
    TITLE = "Forever Loot Alert",
    MINIMAP_OPEN = "Щелчок открывает настройки",
    MINIMAP_MOVE = "Перетащи кнопку вдоль края миникарты",
    ENABLE = "Включить уведомления",
    QUALITY = "Минимальное качество",
    DURATION = "Время уведомления (сек.)",
    SCALE = "Масштаб уведомлений",
    MOVE = "Переместить уведомления",
    LOCK = "Закрепить положение",
    SOUND = "Звуковое сопровождение",
    SYNC = "Синхронизация с участниками группы",
    HISTORY = "История добычи",
    TEST = "Тест уведомлений",
    RESET = "Сбросить настройки",
    RESET_CONFIRM = "Сбросить настройки Forever Loot Alert?",
    CLEAR = "Очистить историю",
    CLEAR_CONFIRM = "Удалить всю сохранённую историю добычи?",
    SEARCH = "Поиск",
    BOSS_SEARCH = "Босс",
    ITEM_SEARCH = "Предмет",
    EMPTY = "Подходящая добыча не найдена.",
    ALL = "Все качества",
    CLOSE = "Закрыть",
    PREVIEW = "Прослушать",
    DEBUG = "Диагностика",
    DEBUG_LOG = "Подробный журнал",
    DEBUG_ON = "Диагностика включена.",
    DEBUG_OFF = "Диагностика выключена.",
    STATUS = "Версия %s • сохранённых записей диагностики: %d",
    SAMPLE_BOSS = "Тестовое уведомление",
    SAMPLE_NOT_READY = "Данные предметов загружаются. Повторите тест через несколько секунд.",
    SYNC_HINT = "Для обмена добычей участникам группы нужен аддон.",
    MOVE_HINT = "Перетащите для перемещения",
    SETTINGS = "Настройки",
    CONFIRM = "Подтвердить",
    CANCEL = "Отмена",
    UNKNOWN_BOSS = "Неизвестный босс",
    UNKNOWN_INSTANCE = "Неизвестное подземелье",
    NONE = "Нет",
    SOUND_UNAVAILABLE = "Клиент не воспроизвёл выбранный звук.",
    NOTIFY_LOOK = "Внешний вид уведомлений",
    CARD_WIDTH = "Ширина карточки", CARD_HEIGHT = "Высота карточки", ICON_SIZE = "Размер значка",
    OPACITY = "Прозрачность фона", CARD_GAP = "Зазор карточек", CARD_SCALE = "Масштаб карточек",
    STACK_UP = "Стекать вверх", STACK_DOWN = "Стекать вниз", PREVIEW_CARD = "Предпросмотр карточки",
    SAMPLE_ITEM = "Пример предмета",
    PREVIEW_HINT = "Предпросмотр обновляется при изменении параметров. Тест уведомлений покажет фактический размер и расположение на экране.",
    GEAR_TAB = "Классы и экипировка",
    LOOK_TAB = "Внешний вид",
    SOUND_TAB = "Звуки",
    FITS_CLASSES = "Подходящие классы:",
    CLASS_FILTERS = "Фильтры классов и специализаций",
    ALL_CLASS_HINT = "Если классы не выбраны, видна вся экипировка. BoE показываются всегда.",
    SHOW_UPGRADES = "Сравнивать характеристики экипировки",
    ITEM_LEVEL = "Уровень %d",
    STAT_COMPARE_HINT = "Карточка показывает изменения характеристик при замене предмета в той же ячейке. Наведи курсор на иконку для подробностей.",
    STAT_COMPARE_WITH = "Сравнение с предметом «%s»",
    STAT_COMPARE_EQUAL = "Доступные характеристики совпадают",
    WEAPON_DPS = "DPS оружия",
    SHOW_GEARSCORE = "Показывать GearScore предмета",
    GEARSCORE_LABEL = "GearScore: %d",
    GEARSCORE_HINT = "GearScore предмета зависит от уровня, качества и ячейки экипировки.",
    BIND_PICKUP = "Персональный",
    PRICE_LABEL = "Цена аукциона:",
    VENDOR_PRICE = "Торговцу:",
    VENDOR_UNIT_PRICE = "Торговцу за шт.:",
    PRICE_NO_DATA = "Нет данных",
    PRICE_SOURCE = "Источник цены:",
    PRICE_AGE = "Цена замечена %d дн. назад",
    DROP_CHANCE = "Шанс выпадения: %.1f%%",
    DROP_SOURCE = "Источник шанса:",
    SOUND_LESSER="Простая добыча", SOUND_TOAST="Уведомление о добыче", SOUND_QUEST="Мировое задание",
    SOUND_BONUS="Дополнительная добыча", SOUND_EPIC="Эпическая добыча", SOUND_LEGENDARY="Легендарная добыча",
    SOUND_RAID="Триумф", SOUND_CUSTOM="Другой звук",
}
F.L = setmetatable(GetLocale() == "ruRU" and ru or en, { __index = en })

function F.QualityName(quality)
    if quality == -1 then return F.L.ALL end
    return _G["ITEM_QUALITY" .. tostring(quality) .. "_DESC"] or tostring(quality)
end

function F.QualityColor(quality)
    local color = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
    if color then return color.r, color.g, color.b end
    local fn = C_Item and C_Item.GetItemQualityColor or GetItemQualityColor
    if type(fn) == "function" then
        local ok, r, g, b = pcall(fn, quality)
        if ok and type(r) == "number" and type(g) == "number" and type(b) == "number" then
            return r, g, b
        end
    end
    return 0.8, 0.8, 0.8
end

function F.Qualities()
    local list = {}
    if ITEM_QUALITY_COLORS then
        for quality in pairs(ITEM_QUALITY_COLORS) do
            if type(quality) == "number" then list[#list + 1] = quality end
        end
    end
    if #list == 0 then for quality = 0, 7 do list[#list + 1] = quality end end
    table.sort(list)
    return list
end
