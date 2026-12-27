# FerrumCraft

Клиент Minecraft: Java Edition 26.4.1 на Rust. Отдельная сборка для Windows 8 / 8.1.

## Windows 8 / 8.1

1. Установи **Minecraft: Java Edition 26.4.1** и запусти её один раз в официальном лаунчере.
2. Скачай [FerrumCraft-Setup.bat](https://github.com/solarsolaroff-creator/FerrumCraft/releases/download/win8-build/FerrumCraft-Setup.bat) и запусти двойным кликом.
3. Скрипт сам скачает нужные файлы, найдёт Minecraft, при необходимости скачает Java 25, подготовит ресурсы и запустит игру.

При первом запуске нужно скачать около 90 МБ (компактный runtime и сжатый exe). Подготовка ресурсов занимает несколько минут, повторные запуски проходят быстро.

Если `.minecraft` лежит в нестандартном месте, скрипт спросит путь. При ошибке `VCRUNTIME140.dll` установи **Visual C++ Redistributable 2015–2022 x64**.

## Сборки

Готовый exe и runtime лежат в релизе **`win8-build`**:

- `FerrumCraft-win8-exe.zip` — пропатченный под Windows 8/8.1 клиент;
- `FerrumCraft-win8-runtime.zip` — `horizon-prepare.exe`, `exporters/`, `mods/`, данные подготовки.

Сборка exe автоматически выполняется в GitHub Actions (`Build FerrumCraft Windows exe (Win8-friendly)`).

## Что исправлено для Windows 8 / 8.1

- Убраны импорты Windows 10-функций управления CPU-наборами (`GetSystemCpuSetInformation` и др.) из `kernel32.dll`.
- Порядок графических бэкендов: **OpenGL → Vulkan → DX12** (DX12 на Windows 8 недоступен).

## Требования

- Своя лицензионная копия Minecraft: Java Edition 26.4.1.
- Windows 8 / 8.1 x64 (также должно работать на Windows 10/11 x64).
- Java 25 нужна только для первичной подготовки ресурсов; установщик найдёт её или скачает JRE 25 автоматически.

---

<sub>Это неофициальный проект, не связанный с Mojang Studios или Microsoft. Minecraft — торговая марка Mojang Synergies AB. Проект не содержит файлов Minecraft: ресурсы готовятся из вашей собственной копии игры.

Исходный код распространяется под лицензией GNU LGPL v3 или новее — см. [LICENSE](LICENSE), [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) и [LICENSES](LICENSES). Проект является форком открытого клиента Horizon; исходники и история изменений доступны в этом репозитории.</sub>
