--[[
====================================================================
  PERFORMANCE BOOST  |  отдельный скрипт (без GUI)
  Запуск: вставь ВЕСЬ файл в executor и нажми Execute
  Либо одной строкой:
    loadstring(game:HttpGet("URL_ТВОЙ_ХОСТИНГ/performance.lua"))()

  Что делает (по порядку):
    1. Графика на минимум            QualityLevel.Level01
    2. Тени OFF                       Lighting.GlobalShadows = false
    3. Постобработка OFF              Blur/Bloom/ColorCorrection/SunRays/DepthOfField
    4. Текстуры и декали OFF          Decal/Texture Transparency = 1  (не удаляет файл!)
    5. Частицы OFF                    ParticleEmitter/Smoke/Fire/Sparkles/Beam/Trail
    6. Свет и звуки в мире OFF        PointLight/SpotLight/SurfaceLight Brightness=0, Sound Volume=0
    7. Чистка памяти                  collectgarbage("collect")

  ВАЖНО про "удаление текстур с диска":
    Lua внутри Roblox НЕ имеет доступа к файлам на твоём ПК/телефоне,
    поэтому удалить папку content/textures из установки Roblox
    этот скрипт НЕ может. Текстуры выше просто скрываются в игре
    (именно это и даёт прирост FPS).
    Если хочешь чистить именно файлы Roblox на диске - это делается
    вручную, Roblox закрыт: см. раздел в README.md ("Файлы на диске").
    Если дашь точные пути папок - впишу их в CONFIG.FoldersToClean ниже,
    и (если executor поддерживает delfile) появится чистка через executor.
====================================================================
]]

local CONFIG = {
    -- Включи ТОЛЬКО если executor поддерживает delfile() И ты вписал свои пути.
    EnableFileClean = false,
    -- Пример (Windows): "C:\\Users\\ИМЯ\\AppData\\Local\\Roblox\\Versions\\version-XXXX\\content\\textures"
    FoldersToClean = {
        -- "content/textures/ТВОЙ_ПУТЬ_СЮДА",
    },
    -- Что чистить внутри папок (имена подпапок/файлов). Оставь пустым = ничего.
    FilePatterns = {},
}

local Lighting = game:GetService("Lighting")
local report = {}

local function each(fn)
    local n = 0
    for _, d in ipairs(workspace:GetDescendants()) do
        local ok, acted = pcall(fn, d)
        if ok and acted then n = n + 1 end
    end
    return n
end

-- 1-2. Графика и тени
pcall(function() Settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
Lighting.GlobalShadows = false
Lighting.EnvironmentDiffuseScale = 0
Lighting.EnvironmentSpecularScale = 0
report["Графика/тени"] = 1

-- 3. Постобработка
local postCount = 0
for _, e in ipairs(Lighting:GetChildren()) do
    if e:IsA("BlurEffect") or e:IsA("BloomEffect") or e:IsA("ColorCorrectionEffect")
    or e:IsA("DepthOfFieldEffect") or e:IsA("SunRaysEffect") then
        e:Destroy(); postCount = postCount + 1
    end
end
report["Постобработка удалена"] = postCount

-- 4. Текстуры и декали
report["Текстуры/декали скрыто"] = each(function(d)
    if d:IsA("Decal") or d:IsA("Texture") then d.Transparency = 1; return true end
end)

-- 5. Частицы и эффекты
report["Частицы/эффекты выключено"] = each(function(d)
    if d:IsA("ParticleEmitter") or d:IsA("Smoke") or d:IsA("Fire") or d:IsA("Sparkles")
    or d:IsA("Beam") or d:IsA("Trail") then
        d.Enabled = false; return true
    end
end)

-- 6. Свет и звуки
report["Свет/звук выключено"] = each(function(d)
    if d:IsA("PointLight") or d:IsA("SpotLight") or d:IsA("SurfaceLight") then
        d.Brightness = 0; return true
    elseif d:IsA("Sound") then
        d.Volume = 0; return true
    end
end)

-- 7. Память (2 раза - второй проход собирает хвосты)
collectgarbage("collect"); collectgarbage("collect")
report["GC"] = 1

-- ОПЦИОНАЛЬНО: чистка файлов через executor (по умолчанию ВЫКЛ)
if CONFIG.EnableFileClean and delfile then
    for _, folder in ipairs(CONFIG.FoldersToClean) do
        if listfiles then
            local ok, files = pcall(listfiles, folder)
            if ok and files then
                for _, f in ipairs(files) do pcall(delfile, f) end
                print("[Performance] Очищена папка:", folder, "-", #files, "файлов")
            end
        end
    end
end

-- Отчёт
print("========================================")
print("[Performance] Готово. Отчёт:")
for k, v in pairs(report) do print("  -", k, ":", v) end
print("  Всего объектов в Workspace:", #workspace:GetDescendants())
print("========================================")

-- Публичный откат (частично): можно вызвать из другого скрипта
_G.AetherPerformanceReset = function()
    Lighting.GlobalShadows = true
    pcall(function() Settings().Rendering.QualityLevel = Enum.QualityLevel.Level21 end)
    for _, d in ipairs(workspace:GetDescendants()) do
        pcall(function()
            if d:IsA("Decal") or d:IsA("Texture") then d.Transparency = 0 end
            if d:IsA("ParticleEmitter") or d:IsA("Smoke") or d:IsA("Fire") or d:IsA("Sparkles") then d.Enabled = true end
        end)
    end
    print("[Performance] Частичный сброс выполнен (постобработка не восстанавливается)")
end
