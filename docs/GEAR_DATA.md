# Расширение 0.2.0 — данные и ограничения

## 0.4.0. Автоматическое сравнение

Карточка показывает до двух изменений характеристик при замене предмета. Подсказка иконки показывает все доступные изменения и отдельное сравнение с каждым допустимым надетым кольцом или аксессуаром. Сравниваются числовые характеристики, предоставляемые `C_Item.GetItemStats`. DPS оружия берётся из этих данных или из локализованной строки игровой подсказки и сравнивается при наличии чисел у обоих предметов. Сравнение оружия ограничено сопоставимыми ячейками и раскладками. Пустая ячейка не даёт исходного предмета для сравнения. Числа отображают свойства предметов. Таланты, проки и итоговый боевой DPS персонажа в расчёт не входят. [API характеристик](https://warcraft.wiki.gg/wiki/API_C_Item.GetItemStats), [API подсказок](https://warcraft.wiki.gg/wiki/API:C_TooltipInfo.GetHyperlink).

Профили весов из исторического описания ниже использовались до 0.4.0. Редактор удалён, существующие числовые веса игнорируются. Фильтры классов и веток используют ограничения предмета и группы характеристик.

## Реальная проверка предыдущей версии

23.12.2026 в 19:44:07 появился сохранённый ForeverLootAlert.lua. История содержит 7 боёв в Стратхольме и 11 фактических записей предметов. Это подтверждает работу обнаружения добычи и сохранение истории. Дублированных предметов в рамках одного боя в сохранённой выборке не обнаружено.

В истории за Мастера-канонира Вилли присутствуют «Ядра для мини-пушки» (13377). Исправлено исключение боеприпасов по INVTYPE_AMMO / ItemClass.Projectile (6); прежняя запись скрывается при подтверждении метаданных, исходный SavedVariables не изменяется вручную.

Журнал LootProbe по-прежнему содержит первоначальную сессию из 3000 записей, dropped=345. Сохранённая таблица ForeverLootAlertDB имеет старую схему без appearance, diagnostics и soundKits, поэтому нельзя установить, что именно 0.1.1 сформировала этот файл. В 0.2.0 номер версии выводится в заголовке настроек и командой `/floot status`, а также сохраняется в DB.

## Реализация

1. Пригодность класса и специализации определяется локально, с учётом C_Item.GetItemSpecInfo, доступных видов брони/оружия, ограничений tooltip и направленности характеристик. Данные классов получаются через C_CreatureInfo.GetClassInfo и C_SpecializationInfo.GetSpecializationInfo; запасной список девяти классов соответствует Forever. Неопределённая пригодность сохраняет предмет видимым, без утверждения о подходящем классе.
2. BoE (Enum.ItemBind.OnEquip = 2) игнорирует фильтры класса и качества, но проходит основную проверку фактической экипировки босса.
3. Auctionator 360 установлен в клиенте и его TOC включает Interface 16001. Используются только публичные GetAuctionPriceByItemLink и GetAuctionAgeByItemLink. Отображается последняя наблюдавшаяся цена в медных монетах с возрастом до 7 дней. Если возраст/цена неизвестны, показывается «Цена: Нет данных». Сканирование не запускается.
4. GearEvaluator оценивает предметы по сумме статов, умноженных на веса профиля. Выбранная спецификация ограничена текущим классом; автоматический режим использует активную специализацию. Два кольца/аксессуара сравниваются с наименее оценённым допустимым заменяемым предметом, двуручное оружие сравнивается с суммой оценок главной и второй руки. Если вес, DPS оружия, ограничения, эффект, комплект или положительная оценка надетой вещи недоступны, процент скрывается. Оценка не учитывает капы, таланты и экипировку как результат полноценной симуляции.
5. DropRates.lua предназначен для обновляемых фактов по ключу build:map:difficulty:encounter:item. Достоверные точные вероятности для данной сборки не подтверждены. Таблица пока пуста, строка шанса скрыта.
6. Карточка использует новые строки только при наличии соответствующих данных: BoE/привязка, подходящие классы, цена, стрелка и процент, шанс. Сетевой протокол прежний; фильтры, цены и расчёты локальны, история сохраняет исходные данные экипировки независимо от фильтров.

## Источники

- [Blizzard API Item, ветка Forever](https://raw.githubusercontent.com/Gethe/wow-ui-source/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/ItemDocumentation.lua) — метаданные, BindType, stats, item spec, уникальность и предметные эффекты.
- [Blizzard API SpecializationInfo](https://raw.githubusercontent.com/Gethe/wow-ui-source/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/SpecializationInfoDocumentation.lua), [CreatureInfo](https://raw.githubusercontent.com/Gethe/wow-ui-source/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/CreatureInfoDocumentation.lua) — классы и специализации.
- [Blizzard API ItemConstants](https://raw.githubusercontent.com/Gethe/wow-ui-source/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/ItemConstantsDocumentation.lua), [TooltipInfoShared](https://raw.githubusercontent.com/Gethe/wow-ui-source/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/TooltipInfoSharedDocumentation.lua) — числовые категории оружия/брони, привязка, строки tooltip.
- [Auctionator](https://www.curseforge.com/wow/addons/auctionator), локальный исходник `Source/API/v1/GetAuctionPrice.lua` / `GetAuctionAge.lua` — сигнатуры и данные.
- [WoWSims Forever, MIT, commit a42b7bb5 от 23.12.2026](https://github.com/wowsims/forever/tree/a42b7bb5e82250186464ae97cd7f3c331a883801/ui/specs) — пресеты статов для level 60. [Список допустимых типов экипировки](https://github.com/wowsims/forever/blob/a42b7bb5e82250186464ae97cd7f3c331a883801/ui/sim/player/classes/capabilities_auto_gen.ts).
- [Feral Hybrid](https://github.com/wowsims/forever/blob/a42b7bb5e82250186464ae97cd7f3c331a883801/ui/specs/druid/feral_ep.ts) — среднее двух опубликованных компонентов.

Числовые начальные профили взяты из названных пресетов WoWSims Forever для Balance/Feral, Retribution, Discipline/Holy/Shadow, Assassination/Combat/Subtlety, Elemental/Enhancement и Arms/Fury/Protection. Пресеты Mage и Warlock в проверенном MIT исходнике не содержат начальных EP весов; Hunter использует отдельные режимы Weave/Turret/Melee без однозначного соответствия деревьям. Прочие специализации доступны в интерфейсе, но числовые веса требуется настроить вручную. Профиль хранит источник, commit, класс, специализацию, роль, ограничения и пользовательские переопределения.

Имеющиеся общественные таблицы частот и старые таблицы Classic не являются подтверждёнными серверными вероятностями конкретной сборки Forever. Подставные значения в тестах не включаются в релизный DropRates.lua.

API, цены, ограничения tooltip, числовые ключи характеристик и живой рендер новых карточек требуют проверки непосредственно на установленном клиенте. Для этого в LootProbe 0.1.2 добавлена команда `/lp inspect <itemID>`.

## 0.3.0. Ветки талантов и GearScore

В журнале 0.2.0 от 25.12.2026 — 30 записей экипировки, 3 BoE, 2 известных цены Auctionator, 41 наблюдение журнала добычи и 21 успешный вызов SoundKit. Оценок улучшения и подтверждений межклиентской доставки в этой выборке нет. LootProbe сохранил первоначальную сессию. В настройках мага сохранён системный ID 1482, который заменял отображение трёх веток одной строкой «Маг».

В Forever система специализаций выделяет одну запись на класс. Три ветки получаются через GetTraitTreeForSpec и GetGroupDisplayInfoByTreeID. Названия и значки берутся из клиента, порядок сопоставляется с существующими ключами проверенных профилей WoWSims. Если игра не вернула все три ветки, доступны названия из перечня Forever. Автоматическое сравнение выбирает ветку с наибольшим числом вложенных очков из GetGroupCurrencyInfo; при равенстве, нуле или недоступности данных нужен ручной выбор. Предыдущий выбор системного ID мигрирует в выбор всего класса. [Интерфейс талантов Blizzard для Camelot](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_PlayerSpells/Camelot/ClassTalents/Blizzard_ClassTalentsFrame.lua), [документация API талантов](https://raw.githubusercontent.com/Gethe/wow-ui-source/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/SharedTraitsDocumentation.lua).

GearScore предмета использует формулу GearScoreLite с уровнем предмета, качеством и коэффициентом ячейки. Формула сверена с алгоритмом установленного GearScore Forever 1.6.0. Последний хранит расчёт в приватном пространстве имён и не требуется для работы. Это оценка отдельного предмета, не сумма персонажа и не процент улучшения по весам характеристик. [GearScore Forever](https://www.curseforge.com/wow/addons/gearscore-forever), [семейство GearScoreLite / GearScoreTBCClassic](https://www.curseforge.com/wow/addons/gearscoretbcclassic).
