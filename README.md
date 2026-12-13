# Aether Executor — Lua (Roblox Luau)

GUI-executor на Lua: редактор кода, загрузка скриптов, вставка из буфера и блок оптимизации Performance.

## Файлы

| Файл | Что это |
|---|---|
| [`executor.lua`](executor.lua) | Главный скрипт с GUI (485 строк, один файл — просто вставить в executor) |
| [`performance.lua`](performance.lua) | Отдельный скрипт «макс. FPS» без GUI: применяет всю оптимизацию одной кнопкой Execute |
| [`loader.lua`](loader.lua) | Одна строка `loadstring(game:HttpGet(...))()` — подгружает GUI с GitHub, сам файл вставлять не надо |
| `README.md` | Эта инструкция |

## Как запустить

### Одна строка (loader)

Вставь в executor одну строку и нажми Execute — GUI подгрузится с GitHub:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/MRAZOTA-debug/aether-lua-executor/main/executor.lua"))()
```

Если твой executor даёт глобальный `HttpGet`:

```lua
loadstring(HttpGet("https://raw.githubusercontent.com/MRAZOTA-debug/aether-lua-executor/main/executor.lua"))()
```

Только оптимизация без GUI — та же строка, но `performance.lua` вместо `executor.lua`. Готовые варианты лежат в [`loader.lua`](loader.lua).

### Полный файл

1. Открой свой executor (который уже умеет выполнять Luau: `loadstring`, `game:HttpGet`).
2. Вставь **весь** `executor.lua` в поле executor-а и нажми **Execute**.
3. Появится окно **AETHER EXECUTOR**. Перетаскивается за заголовок.
4. **RightShift** — скрыть / показать окно. Кнопка **✕** — закрыть (запусти скрипт снова, чтобы открыть).

> Отдельно `performance.lua` нужен, если хочешь оптимизацию без окна: вставил → Execute → всё применено, в консоли отчёт по каждому пункту.

## Вкладки

### Execute
- Большой редактор кода (многострочный).
- **▶ Execute** — выполнить код из редактора (`loadstring` → `pcall`, ошибки пишутся в статус и в консоль, а не крашат GUI).
- **Clear** — очистить, **Пример** — вставить демо-код, **Копировать код** — в буфер (`setclipboard`, если executor его даёт).

### Load
- **Пресеты** (кнопка Load у каждого): Infinite Yield по ссылке, инфо об игроке, Speed = 50, сброс Speed/Jump, встроенный Fly (WASD + E/Q, выкл — F).
- **Load URL** — поле для ссылки на `.lua`: скрипт скачивается через `game:HttpGet` и выполняется. Ссылки Pastebin сами превращаются в `raw`.
- **Файлы** — если executor поддерживает `listfiles`/`readfile`, кнопка покажет список файлов workspace и Load file выполнит выбранный.
- Свои пресеты: открой начало `executor.lua`, массив `CONFIG.Presets`, добавь `{ Name="...", Url="..." }` или `{ Name="...", Code=[[ ... ]] }`.

### Paste
- **Paste из буфера** — `getclipboard()` (если есть в executor).
- **▶ Execute Paste** — если вставлена ссылка (`http...` / Pastebin) — сначала скачает её, иначе выполнит код как есть.
- **Clear**.

### Performance
Тогглы включаются/выключаются по одному, есть **«Применить ВСЁ»**, **«Сбросить всё»** и **«Очистить память (GC)»**:

1. **Низкое качество графики** — `QualityLevel.Level01`
2. **Отключить тени** — `Lighting.GlobalShadows = false`
3. **Убрать текстуры и декали** — `Decal`/`Texture` → `Transparency = 1` (в игре; обратно — выключи тоггл)
4. **Частицы, дым, огонь, искры** — `ParticleEmitter`/`Smoke`/`Fire`/`Sparkles`/`Beam`/`Trail` → `Enabled = false`
5. **Постобработку** — удаляет `Blur/Bloom/ColorCorrection/DepthOfField/SunRays` из Lighting (при сбросе возвращаются обратно)
6. **Свет и звуки в мире** — `PointLight/SpotLight/SurfaceLight` → `Brightness = 0`, `Sound` → `Volume = 0`

Плюс `collectgarbage("collect")` для чистки памяти. В статусе показывается, сколько объектов затронул каждый пункт.

## Про «удаление лишнего от Roblox» и папки на диске

Lua внутри игры **не может** удалить файлы из папки Roblox на ПК/телефоне — у скрипта нет доступа к настоящей файловой системе (только виртуальный workspace executor-а). Поэтому так делают прирост FPS: текстуры/эффекты скрываются **в игре**, на диске ничего не трогается и всё обратимо.

Если нужна именно чистка файлов на диске (Windows, Roblox закрыт):

```text
%localappdata%\Roblox\Versions\<версия>\content\textures\      <- текстуры
%localappdata%\Roblox\Versions\<версия>\content\models\       <- модели (осторожно!)
```

Это **вручную**, после закрытия Roblox, и с бэкапом: Roblox может докачать/перепроверить файлы при обновлении, а удаление лишнего в `models` ломает загрузку игры. В `performance.lua` есть закладка под это — `CONFIG.FoldersToClean` + `EnableFileClean` (работает только если executor даёт `delfile`/`listfiles`) — по умолчанию **выключено**.

> Пришли точные пути папок и ссылок на свои скрипты — впишу их прямо в `CONFIG` (`Presets`, `FoldersToClean`), чтобы всё loaded одним файлом.

## Ограничения (зависит от executor-а)

- `getclipboard` / `setclipboard` / `readfile` / `listfiles` — есть не во всех executor-ах; скрипт проверяет наличие и честно пишет в статус «недоступен», GUI при этом не падает.
- `game:HttpGet` работает только на разрешённые домены в некоторых executor-ах.
- Часть тогглов Performance нельзя «вернуть» для объектов, которые игра подгрузила позже включения (например, новые частицы) — просто переключи тоггл ещё раз.

## Проверка

Синтаксис обоих файлов проверен `luau-compile` (Luau 0.750) — **compile OK**. Вне Roblox файлы ожидаемо останавливаются на `game:GetService` (таких глобалов вне игры нет).
