# Отрадная — Центр (Unity-порт)

Порт игры «Отрадная — Центр» с Godot 4.8 на **Unity 6000.7.1f1**. Мир не перегенерируется: данные экспортированы из Godot-проекта скриптами `tools/export_unity_world.gd` и `tools/export_unity_characters.gd` в `Assets/StreamingAssets/` (JSON + бинарные массивы мешей, текстур, анимаций, звуков), а Unity-скрипты собирают по ним сцену на лету.

## Что перенесено

- **Мир Отрадной**: 878 узлов, 569 MultiMesh-групп (114 764 инстанса, рисуются `Graphics.DrawMeshInstanced` с отсечением по фрустуму и дистанции), 9830 коллайдеров, 93 таблички, 280 источников света, 14 дверей, 10 колец-качелей, река Уруп, небо и смена дня/ночи с освещением фонарей.
- **7 героев** по фото (`igor`, `eldar`, `pgf`, `dima`, `spartak`, `narych`, `nikita`): GLB-модель `male_base_mesh.glb` (Rigify, 56 костей), процедурная одежда/причёски/детали вершинными цветами, 18 запечённых клипов анимаций (idle/walk/run/jump/fall/land/emote/sit_idle/driving), эмоции (включая танец «Тренд»), удары кулаками (комбо из 3 ударов), KO и подъём.
- **NPC и толпа**: 16 именных NPC (герои, казак, прохожие, школьник) с ходьбой по навигационным точкам и обходом препятствий; толпа из 300 логических пешеходов (пул из 24 анимированных ригов на ближайших).
- **Машины**: 13 припаркованных автомобилей (включая Kia Rio с максималкой 200 км/ч и Приору/Гранту), посадка/выход (`F`), ручник (`Space`), фары (`L`), сигнал (`H`), камера (`C`), спидометр и звуки.
- **HUD и меню**: выбор героя, загрузка, HUD с миникартой, тостами и спидометром, большая карта (`M`), пауза с настройками (FOV, чувствительность, инверсия Y, громкость), эмбиент (ветер, птицы, город, река).
- **Автотест**: запуск `Otradnaya.exe -otr_hero igor -otr_selftest -otr_shots <папка> -otr_log <файл>` — проверка загрузки мира, NPC, эмоций, удара, двери, качелей, машины, ручника и выхода; снимки сохраняются в `docs/screenshots/u0…u8*.png`.

## Управление

`WASD` — ходьба · `Shift` — бег · `Space` — прыжок · `ЛКМ` — удар · `E` — дверь/кольцо · `F` — машина · `1–9` — эмоции · `T` — время суток · `R` — дождь · `M` — карта · `C` — камера в машине · `H` — сигнал · `L` — фары · `Esc` — пауза.

В машине: `W/S` — газ/тормоз, `A/D` — руль, `Space` — ручник, `F` — выйти.

## Сборка и запуск

Требуется **Unity 6000.7.1f1** с модулем Windows Build Support.

```powershell
# Пересобрать сцену/настройки и Windows-сборку (batchmode)
& "C:\Users\n8989\Unity\Hub\Editor\6000.7.1f1\Editor\Unity.exe" -batchmode -nographics -quit `
  -projectPath "<путь>\OtradnayaUnity" `
  -executeMethod Otradnaya.EditorTools.OtradnayaSetup.BuildWindows `
  -logFile "$env:TEMP\otradnaya_build.log"
```

Готовая сборка: `Build/Otradnaya.exe` (запускается без Unity).

В редакторе: открыть папку `OtradnayaUnity`, меню **Otradnaya → Настроить проект** и **Otradnaya → Собрать Windows-сборку**; игра стартует из любой сцены (`GameRoot.AutoBoot`).

## Структура

- `Assets/Scripts/Core/` — `GameRoot.cs` (точка входа, фазы, спавн, автотест), `Json.cs`, `Sfx.cs`, `Settings.cs`.
- `Assets/Scripts/World/` — `WorldLoader.cs`, `MatLib.cs`, `WorldInfo.cs`, `WorldComponents.cs` (таблички, двери, кольца, огонь).
- `Assets/Scripts/Environment/EnvironmentController.cs` — небо, солнце, туман, время суток, дождь, фонари.
- `Assets/Scripts/Characters/` — `GlbBase.cs`, `CharacterData.cs`, `CharacterMeshBuilder.cs`, `CharacterAnimator.cs`, `CharacterRig.cs`, `NpcWalker.cs`, `Crowd.cs`.
- `Assets/Scripts/Player/PlayerController.cs` — герой, камера, взаимодействия, бой.
- `Assets/Scripts/Vehicles/` — `CarModelBuilder.cs`, `Vehicle.cs`.
- `Assets/Scripts/UI/` — `GameUI.cs`, `MapRenderer.cs`.
- `Assets/Editor/OtradnayaSetup.cs` — сцена, PlayerSettings, сборка Windows.
- `Assets/StreamingAssets/` — экспортированные мир, персонажи, анимации, звуки, текстуры.
- `Assets/Resources/Shaders/` — `OtradnayaLit`, `OtradnayaFoliage`, `OtradnayaWater`, `OtradnayaSky`, `OtradnayaUnlit`.
- `docs/screenshots/` — скриншоты автотеста (`u0-select` … `u8-bigmap`).

## Ограничения порта

- **Онлайн-режим** (ENet / Radmin VPN, до 8 игроков в Godot-версии) в Unity-порт пока не перенесён — доступна одиночная игра.
- Упрощённая физика машин (аркадная модель, как в оригинале), процедурные low-poly модели машин.
- Интерфейс выполнен на IMGUI.
- `Library/`, `Build/`, `Logs/`, `UserSettings/` в репозиторий не входят (см. `.gitignore`).

## Атрибуция

- Анимации: Animation Library Standard © Quaternius, CC0.
- Текстуры: ambientCG, CC0.
- Модель персонажа `male_base_mesh.glb` — из материалов проекта.
