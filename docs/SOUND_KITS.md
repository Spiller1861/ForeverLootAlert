# Встроенные звуки WoW Forever

Для уведомлений используются встроенные SoundKit. Внешние аудиофайлы в архив не входят. Идентификаторы принадлежат каталогу WoW Forever и доступны для выбора и прослушивания в настройках.

| Качество по умолчанию | SoundKit ID | Игровой звук |
|---|---:|---|
| Низкое (0) | 31581 | [Bonus loot roll end](https://www.wowhead.com/forever/sound=31581/ui-bonuslootroll-end-01) |
| Обычное (1) | 51402 | [Lesser loot toast](https://www.wowhead.com/forever/sound=51402/ui-loot-toast-lesser-item-won-01) |
| Необычное (2) | 233239 | [World quest complete](https://www.wowhead.com/forever/ko/sound=233239/ui-worldquest-complete) |
| Редкое (3) | 31578 | [Epic loot toast](https://www.wowhead.com/forever/sound=31578/ui-epicloot-toast-01) |
| Эпическое (4) | 63971 | [Legendary item toast](https://www.wowhead.com/forever/sound=63971/ui-legendary-item-toast) |
| Легендарное (5) | 50111 | [Raid boss defeated](https://www.wowhead.com/forever/fr/sound=50111/ui-raid-boss-defeated-01) |

Каталог подтверждает наличие идентификаторов в ветке Forever. Фактическое воспроизведение и громкость проверяются в клиенте с помощью кнопки прослушивания. Возвращаемый флаг [PlaySound](https://warcraft.wiki.gg/wiki/API:PlaySound) сохраняется в диагностике ForeverLootAlertDB. Значение true означает, что клиент принял воспроизведение.

В сохранённой сессии 0.1.1 клиент принял каждый выбранный SoundKit; свежий журнал 0.2.0 также содержит 21 успешный вызов 31581. В 0.3.0 наборы перераспределены по указанной шкале, предпочтения пользователя сохранены. Настройки показывают качества 0–5. Если встречается экипировка более высокого качества, используются параметры легендарной категории. Короткие пачки объединяются с приоритетом старшего качества и паузой 1,1 с.
