--[[
====================================================================
  AETHER EXECUTOR v2  |  Material 3 GUI для Roblox (Luau)
====================================================================
  Как запустить:
    1) Открой свой executor (Synapse / Krnl / Delta / любой Luau)
    2) Вставь ВЕСЬ этот файл и нажми Execute
    ИЛИ одной строкой (см. loader.lua):
    loadstring(game:HttpGet("https://raw.githubusercontent.com/MRAZOTA-debug/aether-lua-executor/main/executor.lua"))()

  Вкладки:
    Execute     - редактор кода + кнопка Execute
    Load        - пресеты, загрузка по URL, загрузка из файла
    Paste       - вставить из буфера обмена / по ссылке Pastebin
    Performance - оптимизация (Material Switch: ON/OFF)
    Playground  - гибкие настройки для тестов: WalkSpeed/Jump/FOV/Gravity/время,
                  тема Material 3, клавиша показа окна, прозрачность
    Backdoor    - пассивный поиск бэкдоров: имена Remote + исходники скриптов.
                  НИЧЕГО не отправляет на сервер (без payload-проб).

  Клавиша по умолчанию RightShift - скрыть/показать окно (меняется в Playground)
  Кнопка "—" в заголовке - свернуть в полоску, "+" - развернуть обратно
  Двойной клик по заголовку - тоже свернуть/развернуть
====================================================================
]]

-- ============================ CONFIG ============================
local CONFIG = {
    Title       = "AETHER EXECUTOR",
    ToggleKey   = Enum.KeyCode.RightShift,
    WindowSize  = UDim2.new(0, 700, 0, 470),
    WindowBarH  = 48,

    Presets = {
        {
            Name = "Infinite Yield (admin)",
            Url  = "https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source",
        },
        {
            Name = "Инфо об игроке / месте",
            Code = [[
local P = game.Players.LocalPlayer
print("Игрок:", P.Name, "| PlaceId:", game.PlaceId, "| JobId:", game.JobId)
print("Объектов в Workspace:", #game.Workspace:GetDescendants())
]],
        },
        {
            Name = "Speed = 50",
            Code = [[
local h = game.Players.LocalPlayer.Character and game.Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
if h then h.WalkSpeed = 50; print("WalkSpeed = 50") end
]],
        },
        {
            Name = "Сбросить Speed / Jump",
            Code = [[
local h = game.Players.LocalPlayer.Character and game.Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
if h then h.WalkSpeed = 16; h.JumpPower = 50; print("Сброшено") end
]],
        },
        {
            Name = "Fly (WASD + E/Q, выкл - F)",
            Code = [[
local P = game.Players.LocalPlayer
local C = P.Character; if not C then return end
local HRP = C:WaitForChild("HumanoidRootPart")
local bv = Instance.new("BodyVelocity", HRP); bv.MaxForce = Vector3.new(1e5,1e5,1e5)
local UIS = game:GetService("UserInputService"); local fly = true
task.spawn(function()
    while fly do local d = Vector3.zero
        local cam = workspace.CurrentCamera.CFrame
        if UIS:IsKeyDown(Enum.KeyCode.W) then d = d + cam.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.S) then d = d - cam.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.E) then d = d + Vector3.new(0,1,0) end
        if UIS:IsKeyDown(Enum.KeyCode.Q) then d = d - Vector3.new(0,1,0) end
        bv.Velocity = d * 50; task.wait()
    end
end)
print("Fly включён. F - выключить")
UIS.InputBegan:Connect(function(i) if i.KeyCode == Enum.KeyCode.F then fly = false; bv:Destroy() end end)
]],
        },
    },
}

-- ============================ СЕРВИСЫ ============================
local Players          = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Lighting         = game:GetService("Lighting")
local Player           = Players.LocalPlayer
local PlayerGui        = Player:WaitForChild("PlayerGui")

local old = PlayerGui:FindFirstChild("AetherExecutor")
if old then old:Destroy() end

-- ============================ MATERIAL 3 ТЕМА ============================
-- Базовая тёмная схема M3. Цвета можно менять на лету в Playground.
local THEMES = {
    Purple = { primary = Color3.fromRGB(208,188,255), onPrimary = Color3.fromRGB(56,30,114),
               secondaryContainer = Color3.fromRGB(74,68,88) },
    Blue   = { primary = Color3.fromRGB(174,199,255), onPrimary = Color3.fromRGB(10,44,105),
               secondaryContainer = Color3.fromRGB(41,54,78) },
    Green  = { primary = Color3.fromRGB(134,213,181), onPrimary = Color3.fromRGB(2,60,44),
               secondaryContainer = Color3.fromRGB(45,70,62) },
    Rose   = { primary = Color3.fromRGB(255,184,201), onPrimary = Color3.fromRGB(88,18,46),
               secondaryContainer = Color3.fromRGB(82,52,66) },
}
local T = {
    primary     = THEMES.Purple.primary,
    onPrimary   = THEMES.Purple.onPrimary,
    secondaryContainer = THEMES.Purple.secondaryContainer,
    surface     = Color3.fromRGB(20,18,24),     -- Surface
    surfaceLow  = Color3.fromRGB(16,14,20),     -- Surface Container Lowest
    container   = Color3.fromRGB(33,31,38),     -- Surface Container
    containerHigh = Color3.fromRGB(43,41,48),   -- Surface Container High
    onSurface   = Color3.fromRGB(230,224,233),  -- On Surface
    variant     = Color3.fromRGB(202,196,208),  -- On Surface Variant
    outline     = Color3.fromRGB(147,143,153),  -- Outline
    error       = Color3.fromRGB(242,184,181),
    errorContainer = Color3.fromRGB(140,40,50),
    success     = Color3.fromRGB(146,220,170),
}

-- Реестр элементов, чьё оформление зависит от темы (чтобы перекрашивать на лету)
local themeTargets = {} -- {obj, kind} kind: primary | tonal | container | surface | stroke | primaryText
local function reg(obj, kind)
    table.insert(themeTargets, {obj = obj, kind = kind})
    return obj
end
local function isTextObj(obj)
    return obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox")
end
local function applyTheme()
    for _, e in ipairs(themeTargets) do
        local o, k = e.obj, e.kind
        if k == "primary" then
            o.BackgroundColor3 = T.primary
            if isTextObj(o) then o.TextColor3 = T.onPrimary end
        elseif k == "tonal" then
            o.BackgroundColor3 = T.secondaryContainer
            if isTextObj(o) then o.TextColor3 = T.onSurface end
        elseif k == "container" then
            o.BackgroundColor3 = T.container
            if isTextObj(o) then o.TextColor3 = T.onSurface end
        elseif k == "surface" then
            o.BackgroundColor3 = T.surface
        elseif k == "stroke" then
            o.Color = T.outline
        elseif k == "primaryText" then
            if isTextObj(o) then o.TextColor3 = T.primary end
        end
    end
end

-- ============================ ХЕЛПЕРЫ ============================
local function corner(obj, r)
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 12); c.Parent = obj; return c
end
local function stroke(obj, color, thick)
    local s = Instance.new("UIStroke")
    s.Color = color or T.outline; s.Thickness = thick or 1; s.Parent = obj
    reg(s, "stroke")
    return s
end
local function pad(obj, l, t, r, b)
    local p = Instance.new("UIPadding")
    p.PaddingLeft = UDim.new(0, l or 0); p.PaddingTop = UDim.new(0, t or 0)
    p.PaddingRight = UDim.new(0, r or 0); p.PaddingBottom = UDim.new(0, b or 0)
    p.Parent = obj; return p
end
-- kind: "filled" (primary) | "tonal" (secondaryContainer) | "error" | "outlined"
local function button(parent, text, pos, size, kind, cb)
    local b = Instance.new("TextButton")
    b.Text = text; b.Position = pos; b.Size = size
    b.Font = Enum.Font.GothamBold; b.TextSize = 13; b.AutoButtonColor = true
    b.Parent = parent; corner(b, 999) -- M3: полностью скруглённые кнопки
    if kind == "filled" then
        b.BackgroundColor3 = T.primary; b.TextColor3 = T.onPrimary; reg(b, "primary")
    elseif kind == "error" then
        b.BackgroundColor3 = T.errorContainer; b.TextColor3 = T.error
    elseif kind == "outlined" then
        b.BackgroundColor3 = T.container; b.TextColor3 = T.primary; stroke(b); reg(b, "primaryText")
    else -- tonal (по умолчанию)
        b.BackgroundColor3 = T.secondaryContainer; b.TextColor3 = T.onSurface; reg(b, "tonal")
    end
    if cb then b.MouseButton1Click:Connect(cb) end
    return b
end
local function label(parent, text, size, pos, color, align)
    local l = Instance.new("TextLabel")
    l.Text = text; l.Size = size; l.Position = pos
    l.BackgroundTransparency = 1; l.TextColor3 = color or T.onSurface
    l.Font = Enum.Font.Gotham; l.TextSize = 14; l.TextXAlignment = align or Enum.TextXAlignment.Left
    l.Parent = parent; return l
end
local function textbox(parent, placeholder, pos, size, multiline)
    local t = Instance.new("TextBox")
    t.PlaceholderText = placeholder; t.Text = ""
    t.Position = pos; t.Size = size
    t.BackgroundColor3 = T.surfaceLow; t.TextColor3 = T.onSurface
    t.PlaceholderColor3 = T.variant; t.Font = Enum.Font.Code; t.TextSize = 13
    t.ClearTextOnFocus = false; t.MultiLine = multiline and true or false
    t.TextXAlignment = Enum.TextXAlignment.Left; t.TextYAlignment = Enum.TextYAlignment.Top
    t.Parent = parent; corner(t, 8); stroke(t)
    if multiline then pad(t, 10, 8, 10, 8) end
    return t
end
local function statusLabel(parent, stat)
    local l = label(parent, stat or "Готово", UDim2.new(1,-16,0,22), UDim2.new(0,8,1,-30), T.variant)
    l.TextWrapped = true; l.Font = Enum.Font.Code; l.TextSize = 12; return l
end
local function card(parent, pos, size)
    local f = Instance.new("Frame")
    f.Position = pos; f.Size = size; f.BackgroundColor3 = T.container
    f.Parent = parent; corner(f, 16); stroke(f); reg(f, "container")
    return f
end

-- MATERIAL SWITCH: трек 52x32 + бегунок. Визуалом управляет ТОЛЬКО set(v).
local allSwitches = {}
local function refreshSwitch(sw)
    if sw.on then
        sw.track.BackgroundColor3 = T.primary
        sw.thumb.BackgroundColor3 = T.onPrimary
        sw.thumb.Position = UDim2.new(0, 29, 0.5, -9)
    else
        sw.track.BackgroundColor3 = T.containerHigh
        sw.thumb.BackgroundColor3 = T.variant
        sw.thumb.Position = UDim2.new(0, 5, 0.5, -9)
    end
end
local function makeSwitch(parent, pos, initial, cb)
    local track = Instance.new("Frame")
    track.Position = pos; track.Size = UDim2.new(0, 52, 0, 32)
    track.BackgroundColor3 = T.containerHigh; track.Parent = parent
    corner(track, 999); stroke(track)
    local thumb = Instance.new("Frame")
    thumb.Size = UDim2.new(0, 18, 0, 18); thumb.BackgroundColor3 = T.variant
    thumb.ZIndex = 3; thumb.Parent = track; corner(thumb, 999)
    local click = Instance.new("TextButton")
    click.Text = ""; click.Size = UDim2.new(1,0,1,0); click.BackgroundTransparency = 1
    click.AutoButtonColor = false; click.ZIndex = 4; click.Parent = track
    local sw = { track = track, thumb = thumb, on = initial and true or false, cb = cb }
    function sw.set(v)
        sw.on = v and true or false
        refreshSwitch(sw)
    end
    click.MouseButton1Click:Connect(function()
        sw.set(not sw.on)
        if sw.cb then sw.cb(sw.on) end
    end)
    refreshSwitch(sw)
    table.insert(allSwitches, sw)
    return sw
end

-- ============================ ВЫПОЛНЕНИЕ / ЗАГРУЗКА ============================
local function runCode(code, stat)
    local function set(t) if stat then stat.Text = t end print("[Executor] " .. t) end
    if not code or code == "" then set("Пусто — вставьте код"); return false end
    local loader = loadstring or load
    if not loader then set("loadstring недоступен в этом executor"); return false end
    local fn, err = loader(code)
    if not fn then set("Ошибка синтаксиса: " .. tostring(err)); return false end
    local ok, err2 = pcall(fn)
    if ok then set("Выполнено успешно") else set("Ошибка: " .. tostring(err2)) end
    return ok
end
local function fetchUrl(url)
    local ok, res = pcall(function() return game:HttpGet(url) end)
    if ok and res and res ~= "" then return res end
    return nil
end
local function normalizePaste(url)
    if url:find("pastebin%.com/") and not url:find("pastebin%.com/raw/") then
        local id = url:match("pastebin%.com/([%w]+)")
        if id then return "https://pastebin.com/raw/" .. id end
    end
    return url
end

-- ============================ PERFORMANCE (ядро) ============================
local Perf = { stores = {}, removedEffects = {}, state = {} } -- state[idx] = ЕДИНЫЙ источник правды

local function eachDescendant(fn)
    local n = 0
    for _, d in ipairs(workspace:GetDescendants()) do
        local ok, acted = pcall(fn, d)
        if ok and acted then n = n + 1 end
    end
    return n
end

-- Освещение: Anti Fog / Full Bright (исходные значения сохраняются для отката)
local function lightingAtmosphere()
    return Lighting:FindFirstChildOfClass("Atmosphere")
end
local function saveLighting(key)
    if Perf[key] then return Perf[key] end
    local atm = lightingAtmosphere()
    Perf[key] = {
        Brightness = Lighting.Brightness,
        Ambient = Lighting.Ambient,
        OutdoorAmbient = Lighting.OutdoorAmbient,
        FogStart = Lighting.FogStart,
        FogEnd = Lighting.FogEnd,
        ExposureCompensation = Lighting.ExposureCompensation,
        atmDensity = atm and atm.Density or nil,
        atmHaze = atm and atm.Haze or nil,
    }
    return Perf[key]
end
local function applyAntiFogRaw()
    Lighting.FogStart = 999999
    Lighting.FogEnd = 1000000
    local atm = lightingAtmosphere()
    if atm then atm.Density = 0; atm.Haze = 0 end
end
local function restoreAntiFog()
    local o = Perf._fogOrig; if not o then return end
    Lighting.FogStart = o.FogStart; Lighting.FogEnd = o.FogEnd
    local atm = lightingAtmosphere()
    if atm and o.atmDensity ~= nil then atm.Density = o.atmDensity; atm.Haze = o.atmHaze end
end
local function applyFullBrightRaw()
    Lighting.Ambient = Color3.new(1, 1, 1)
    Lighting.OutdoorAmbient = Color3.new(1, 1, 1)
    Lighting.Brightness = 2
    Lighting.ExposureCompensation = 0.5
end
local function restoreFullBright()
    local o = Perf._fbOrig; if not o then return end
    Lighting.Ambient = o.Ambient; Lighting.OutdoorAmbient = o.OutdoorAmbient
    Lighting.Brightness = o.Brightness; Lighting.ExposureCompensation = o.ExposureCompensation
end

Perf.Toggles = {
    {
        Name = "Низкое качество графики",
        Apply = function() Settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end,
        Revert = function() Settings().Rendering.QualityLevel = Enum.QualityLevel.Level21 end,
    },
    {
        Name = "Отключить тени",
        Apply = function() Perf._shadows = Lighting.GlobalShadows; Lighting.GlobalShadows = false end,
        Revert = function() Lighting.GlobalShadows = Perf._shadows ~= false end,
    },
    {
        Name = "Убрать текстуры и декали (Decal/Texture)",
        Apply = function()
            Perf.stores.textures = {}
            return eachDescendant(function(d)
                if d:IsA("Decal") or d:IsA("Texture") then
                    table.insert(Perf.stores.textures, {o=d, t=d.Transparency}); d.Transparency = 1; return true
                end
            end)
        end,
        Revert = function()
            if Perf.stores.textures then for _, v in ipairs(Perf.stores.textures) do pcall(function() v.o.Transparency = v.t end) end end
            Perf.stores.textures = nil
        end,
    },
    {
        Name = "Отключить частицы, дым, огонь, искры",
        Apply = function()
            Perf.stores.particles = {}
            return eachDescendant(function(d)
                if d:IsA("ParticleEmitter") or d:IsA("Smoke") or d:IsA("Fire") or d:IsA("Sparkles")
                or d:IsA("Beam") or d:IsA("Trail") then
                    table.insert(Perf.stores.particles, d); d.Enabled = false; return true
                end
            end)
        end,
        Revert = function()
            if Perf.stores.particles then for _, d in ipairs(Perf.stores.particles) do pcall(function() d.Enabled = true end) end end
            Perf.stores.particles = nil
        end,
    },
    {
        Name = "Убрать постобработку (Blur/Bloom/...)",
        Apply = function()
            Perf.removedEffects = {}
            for _, e in ipairs(Lighting:GetChildren()) do
                if e:IsA("BlurEffect") or e:IsA("BloomEffect") or e:IsA("ColorCorrectionEffect")
                or e:IsA("DepthOfFieldEffect") or e:IsA("SunRaysEffect") then
                    table.insert(Perf.removedEffects, e); e.Parent = nil
                end
            end
            return #Perf.removedEffects
        end,
        Revert = function()
            for _, e in ipairs(Perf.removedEffects) do pcall(function() e.Parent = Lighting end) end
            Perf.removedEffects = {}
        end,
    },
    {
        Name = "Отключить свет и звуки в мире",
        Apply = function()
            Perf.stores.lightsSounds = {}
            return eachDescendant(function(d)
                if d:IsA("PointLight") or d:IsA("SpotLight") or d:IsA("SurfaceLight") then
                    table.insert(Perf.stores.lightsSounds, {o=d, b=d.Brightness}); d.Brightness = 0; return true
                elseif d:IsA("Sound") then
                    table.insert(Perf.stores.lightsSounds, {o=d, b=d.Volume}); d.Volume = 0; return true
                end
            end)
        end,
        Revert = function()
            if Perf.stores.lightsSounds then for _, v in ipairs(Perf.stores.lightsSounds) do
                pcall(function() if v.o:IsA("Sound") then v.o.Volume = v.b else v.o.Brightness = v.b end end)
            end end
            Perf.stores.lightsSounds = nil
        end,
    },
    {
        Name = "Anti Fog (без тумана)",
        Apply = function() saveLighting("_fogOrig"); applyAntiFogRaw(); return 1 end,
        Revert = function() restoreAntiFog() end,
    },
    {
        Name = "Full Bright (ярко везде)",
        Apply = function() saveLighting("_fbOrig"); applyFullBrightRaw(); return 1 end,
        Revert = function() restoreFullBright() end,
    },
    {
        Name = "Loop Full Bright (постоянно)",
        Hint = "Цикл каждые 0.1с заново применяет Full Bright — игра не сможет сбросить освещение. Выключи тоггл, чтобы остановить цикл и вернуть исходное освещение",
        Apply = function()
            saveLighting("_fbOrig")
            Perf._loopFB = true
            applyFullBrightRaw()
            if not Perf._loopFBRunning then
                Perf._loopFBRunning = true
                task.spawn(function()
                    while Perf._loopFB do
                        applyFullBrightRaw()
                        task.wait(0.1)
                    end
                    Perf._loopFBRunning = false
                end)
            end
            return 1
        end,
        Revert = function()
            Perf._loopFB = false -- цикл завершится на следующей итерации
            restoreFullBright()
        end,
    },
}

local function applyToggle(idx, on, stat)
    local t = Perf.Toggles[idx]; if not t then return end
    if on then
        local ok, n = pcall(t.Apply)
        if stat then stat.Text = ok and ("ON: " .. t.Name .. (type(n)=="number" and (" — затронуто: "..n) or ""))
                                   or ("Ошибка: " .. t.Name) end
    else
        local ok = pcall(t.Revert)
        if stat then stat.Text = ok and ("OFF: " .. t.Name) or ("Ошибка сброса: " .. t.Name) end
    end
end

-- ============================ BACKDOOR SCANNER (пассивный) ============================
-- Идеи из публичных примеров (в т.ч. LALOL Hub Backdoor Scanner, github.com/Its-LALOL/LALOL-Hub):
--   * пропускать легитимные системы: Adonis (__FUNCTION), HD Admin (Signals), DefaultChatSystemChatEvents
--   * помечать Remote со случайно-сгенерированными именами (в том примере код генерировался 12-30 символов)
--   * сканировать ВСЕ RemoteEvent/RemoteFunction в игре
-- ОТЛИЧИЕ от того примера: мы НЕ отправляем payload в Remote и ничего не эксплуатируем.
-- Только читаем: имена объектов и Source скриптов, доступных клиенту.
local BD_IgnoredNames = {
    ["__FUNCTION"] = true, ["HDAdminClient"] = true,
    ["DefaultChatSystemChatEvents"] = true, ["AetherExecutor"] = true,
}
-- паттерн источника -> вес
local BD_Patterns = {
    { pat = "loadstring", w = 3, label = "loadstring" },
    { pat = "httpget",    w = 3, label = "HttpGet" },
    { pat = "backdoor",   w = 3, label = "backdoor" },
    { pat = "getfenv",    w = 2, label = "getfenv" },
    { pat = "setfenv",    w = 2, label = "setfenv" },
    { pat = "require(",   w = 1, label = "require(n)" },
    { pat = "_g.",        w = 1, label = "_G" },
}
local function bdSkipped(obj)
    local ok, full = pcall(function() return obj:GetFullName() end)
    if ok and full then
        if full:sub(1, 7) == "CoreGui" then return true end
        if full:sub(1, 24) == "RobloxReplicatedStorage" then return true end
    end
    local p = obj
    while p and p ~= game do
        if BD_IgnoredNames[p.Name] then return true end
        p = p.Parent
    end
    return false
end
local function bdRandomName(name)
    if #name < 12 then return false end
    if not name:match("^[%w_%-]+$") then return false end
    return (name:find("%d") ~= nil) and (name:find("%a") ~= nil)
end
-- Возвращает список находок: {obj, path, kind="Script"/"Remote", reasons={...}, risk="HIGH"/"MEDIUM"}
local function scanBackdoors(addFn, statFn)
    local found, localScripts = {}, {}
    local checkedScripts, checkedRemotes, total = 0, 0, 0
    addFn = addFn or function() end
    for _, root in ipairs({workspace, game:GetService("ReplicatedStorage"), game:GetService("StarterGui"), game:GetService("StarterPlayer")}) do
        local list = {}
        local ok = pcall(function() list = root:GetDescendants() end)
        if ok then
            for _, obj in ipairs(list) do
                total = total + 1
                if total % 400 == 0 then
                    if statFn then statFn("Сканирую... проверено объектов: " .. total) end
                    task.wait()
                end
                if not bdSkipped(obj) then
                    -- Скрипты: смотрим исходник (у серверных Source клиенту недоступен - будет пустым)
                    if obj:IsA("Script") or obj:IsA("LocalScript") or obj:IsA("ModuleScript") then
                        checkedScripts = checkedScripts + 1
                        local src = ""
                        pcall(function() src = obj.Source or "" end)
                        if src ~= "" then
                            local low = src:lower()
                            local score, reasons = 0, {}
                            for _, p in ipairs(BD_Patterns) do
                                if low:find(p.pat, 1, true) then score = score + p.w; table.insert(reasons, p.label) end
                            end
                            if obj.Name:lower():find("backdoor", 1, true) then score = score + 3; table.insert(reasons, "имя:backdoor") end
                            if score >= 3 then
                                local item = { obj = obj, kind = obj.ClassName, risk = score >= 5 and "HIGH" or "MEDIUM", reasons = reasons }
                                table.insert(found, item); addFn(item)
                                if obj:IsA("LocalScript") then table.insert(localScripts, obj) end
                            end
                        end
                    -- Remote: только имя (ничего не вызываем!)
                    elseif obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction") then
                        checkedRemotes = checkedRemotes + 1
                        local low = obj.Name:lower()
                        local score, reasons = 0, {}
                        if low:find("backdoor", 1, true) then score = score + 3; table.insert(reasons, "имя:backdoor") end
                        if low:find("loadstring", 1, true) or low:find("exec", 1, true) then score = score + 2; table.insert(reasons, "имя:exec/loadstring") end
                        if low:find("steal", 1, true) or low:find("exploit", 1, true) then score = score + 2; table.insert(reasons, "имя:steal/exploit") end
                        if bdRandomName(obj.Name) then score = score + 2; table.insert(reasons, "случайное имя (" .. #obj.Name .. " симв.)") end
                        if score >= 2 then
                            local item = { obj = obj, kind = obj.ClassName, risk = score >= 3 and "HIGH" or "MEDIUM", reasons = reasons }
                            table.insert(found, item); addFn(item)
                        end
                    end
                end
            end
        end
    end
    return found, localScripts, checkedScripts, checkedRemotes
end

-- ============================ GUI ============================
local gui = Instance.new("ScreenGui")
gui.Name = "AetherExecutor"; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = true
gui.DisplayOrder = 999; gui.Parent = PlayerGui

local main = Instance.new("Frame")
main.Name = "Main"; main.Size = CONFIG.WindowSize
main.Position = UDim2.new(0.5, -700/2, 0.5, -470/2)
main.BackgroundColor3 = T.surface; main.Active = true; main.Parent = gui
corner(main, 20); local mainStroke = stroke(main); reg(main, "surface")

-- Заголовок (M3 top app bar)
local titleBar = Instance.new("Frame")
titleBar.Size = UDim2.new(1,0,0,CONFIG.WindowBarH); titleBar.BackgroundColor3 = T.container
titleBar.Parent = main; corner(titleBar, 20); reg(titleBar, "container")
-- прямоугольник поверх скруглённых нижних углов шапки
local titleFlat = Instance.new("Frame")
titleFlat.Size = UDim2.new(1,0,0,24); titleFlat.Position = UDim2.new(0,0,0,24)
titleFlat.BackgroundColor3 = T.container; titleFlat.BorderSizePixel = 0; titleFlat.Parent = titleBar
reg(titleFlat, "container")
local titleLbl = label(titleBar, "  " .. CONFIG.Title, UDim2.new(1,-120,1,0), UDim2.new(0,0,0,0), T.onSurface)
titleLbl.Font = Enum.Font.GothamBold; titleLbl.TextSize = 15
local btnMin   = button(titleBar, "—", UDim2.new(0,44,0,34), UDim2.new(1,-98,0,7), "tonal")
local btnClose = button(titleBar, "✕", UDim2.new(0,44,0,34), UDim2.new(1,-48,0,7), "error")
btnMin.TextSize = 22; btnMin.ZIndex = 5 -- сворачивание: крупная отдельная кнопка слева от ✕
btnClose.TextSize = 16; btnClose.ZIndex = 5
btnClose.MouseButton1Click:Connect(function() gui:Destroy() end)

-- Перетаскивание за заголовок
local dragging, dragStart, startPos
titleBar.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        dragging = true; dragStart = i.Position; startPos = main.Position
        i.Changed:Connect(function() if i.UserInputState == Enum.UserInputState.End then dragging = false end end)
    end
end)
UserInputService.InputChanged:Connect(function(i)
    if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
        local d = i.Position - dragStart
        main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
    end
end)

-- Боковая навигация (M3 navigation rail)
local side = Instance.new("Frame")
side.Size = UDim2.new(0,150,1,-CONFIG.WindowBarH); side.Position = UDim2.new(0,0,0,CONFIG.WindowBarH)
side.BackgroundColor3 = T.surfaceLow; side.Parent = main; reg(side, "surface")
local sideFlat = Instance.new("Frame") -- сгладить правый верхний угол под шапкой
sideFlat.Size = UDim2.new(0,24,0,24); sideFlat.Position = UDim2.new(1,-24,0,0)
sideFlat.BackgroundColor3 = T.surfaceLow; sideFlat.BorderSizePixel = 0; sideFlat.Parent = side

local tabs = {"Execute","Load","Paste","Performance","Playground","Backdoor"}
local pages, tabBtns = {}, {}
local currentTab, minimized = "Execute", false

local function showTab(name)
    currentTab = name
    for n, pg in pairs(pages) do pg.Visible = (n == name) and not minimized end
    for n, tb in pairs(tabBtns) do
        if n == name then
            tb.BackgroundColor3 = T.primary
            tb.TextColor3 = T.onPrimary
        else
            tb.BackgroundColor3 = T.secondaryContainer
            tb.TextColor3 = T.onSurface
        end
    end
end

for i, name in ipairs(tabs) do
    local b = Instance.new("TextButton")
    b.Text = name; b.Position = UDim2.new(0,8,0,10+(i-1)*46); b.Size = UDim2.new(1,-16,0,38)
    b.Font = Enum.Font.GothamBold; b.TextSize = 13; b.AutoButtonColor = true
    b.BackgroundColor3 = T.secondaryContainer; b.TextColor3 = T.onSurface
    b.Parent = side; corner(b, 999) -- M3 pill
    tabBtns[name] = b
    local p = Instance.new("Frame")
    p.Name = name .. "Page"; p.Size = UDim2.new(1,-158,1,-(CONFIG.WindowBarH+8)); p.Position = UDim2.new(0,158,0,CONFIG.WindowBarH+8)
    p.BackgroundTransparency = 1; p.Parent = main; p.Visible = false
    pages[name] = p
    b.MouseButton1Click:Connect(function() showTab(name) end)
end

-- СВОРАЧИВАНИЕ «—» / РАЗВОРАЧИВАНИЕ «+» (фикс: одна функция, текущая вкладка сохраняется)
local function setMinimized(v)
    minimized = v and true or false
    main.Size = minimized and UDim2.new(CONFIG.WindowSize.X.Scale, CONFIG.WindowSize.X.Offset, 0, CONFIG.WindowBarH)
                           or CONFIG.WindowSize
    side.Visible = not minimized
    btnMin.Text = minimized and "+" or "—"
    titleLbl.Text = "  " .. CONFIG.Title .. (minimized and "    —  нажми «+», чтобы развернуть" or "")
    if minimized then
        for _, pg in pairs(pages) do pg.Visible = false end
    else
        showTab(currentTab)
    end
end
btnMin.MouseButton1Click:Connect(function() setMinimized(not minimized) end)
local lastClick = 0
titleBar.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 then
        local now = tick()
        if now - lastClick < 0.35 then setMinimized(not minimized) end
        lastClick = now
    end
end)

-- Клавиша показа/скрытия окна
UserInputService.InputBegan:Connect(function(i, processed)
    if not processed and i.KeyCode == CONFIG.ToggleKey then main.Visible = not main.Visible end
end)

showTab("Execute")

-- ---------- Страница Execute ----------
do
    local p = pages.Execute
    textbox(p, "-- Вставьте Lua-код сюда\nprint('Hello, world!')", UDim2.new(0,0,0,0), UDim2.new(1,0,1,-92), true)
    local ed = p:FindFirstChildOfClass("TextBox")
    local stat = statusLabel(p, "Готово. Двойной клик по заголовку или «—» — свернуть")
    button(p, "▶  Execute", UDim2.new(0,0,1,-62), UDim2.new(0,150,0,36), "filled", function() runCode(ed.Text, stat) end)
    button(p, "Clear", UDim2.new(0,160,1,-62), UDim2.new(0,100,0,36), "tonal", function() ed.Text = "" end)
    button(p, "Пример", UDim2.new(0,270,1,-62), UDim2.new(0,110,0,36), "tonal", function()
        ed.Text = "local P = game.Players.LocalPlayer\nprint('Игрок:', P.Name)\nprint('PlaceId:', game.PlaceId)"
    end)
    button(p, "Копировать код", UDim2.new(1,-160,1,-62), UDim2.new(0,160,0,36), "outlined", function()
        if setclipboard then pcall(setclipboard, ed.Text); stat.Text = "Код скопирован" else stat.Text = "setclipboard недоступен" end
    end)
end

-- ---------- Страница Load ----------
do
    local p = pages.Load
    local stat = statusLabel(p, "Выберите пресет или введите URL")
    local list = Instance.new("ScrollingFrame")
    list.Size = UDim2.new(1,0,1,-150); list.BackgroundTransparency = 1; list.BorderSizePixel = 0
    list.ScrollBarThickness = 6; list.AutomaticCanvasSize = Enum.AutomaticSize.Y; list.Parent = p
    local lay = Instance.new("UIListLayout"); lay.Padding = UDim.new(0,8); lay.Parent = list

    for _, preset in ipairs(CONFIG.Presets) do
        local row = Instance.new("Frame"); row.Size = UDim2.new(1,-8,0,40); row.BackgroundTransparency = 1; row.Parent = list
        label(row, preset.Name, UDim2.new(1,-120,1,0), UDim2.new(0,4,0,0))
        button(row, "Load", UDim2.new(1,-110,0,5), UDim2.new(0,100,0,30), "filled", function()
            if preset.Url then
                stat.Text = "Загружаю: " .. preset.Url
                local code = fetchUrl(preset.Url)
                if code then runCode(code, stat) else stat.Text = "Не удалось загрузить по URL" end
            elseif preset.Code then runCode(preset.Code, stat) end
        end)
    end

    label(p, "Загрузить скрипт по URL / HttpGet:", UDim2.new(1,0,0,20), UDim2.new(0,0,1,-126), T.variant)
    local urlBox = textbox(p, "https://example.com/script.lua", UDim2.new(0,0,1,-102), UDim2.new(1,-110,0,32), false)
    button(p, "Load URL", UDim2.new(1,-100,1,-102), UDim2.new(0,100,0,32), "filled", function()
        local code = fetchUrl(normalizePaste(urlBox.Text))
        if code then runCode(code, stat) else stat.Text = "Ошибка загрузки URL" end
    end)

    if listfiles and readfile then
        button(p, "Файлы workspace: обновить список", UDim2.new(0,0,1,-62), UDim2.new(0,270,0,32), "tonal", function()
            for _, ch in ipairs(list:GetChildren()) do if ch:IsA("Frame") then ch:Destroy() end end
            local ok, files = pcall(listfiles, "")
            if not ok or not files then stat.Text = "listfiles недоступен"; return end
            if #files == 0 then stat.Text = "Файлов нет"; return end
            stat.Text = "Найдено файлов: " .. #files
            for _, f in ipairs(files) do
                local row = Instance.new("Frame"); row.Size = UDim2.new(1,-8,0,40); row.BackgroundTransparency = 1; row.Parent = list
                label(row, tostring(f), UDim2.new(1,-120,1,0), UDim2.new(0,4,0,0))
                button(row, "Load file", UDim2.new(1,-110,0,5), UDim2.new(0,100,0,30), "filled", function()
                    local ok2, code = pcall(readfile, f)
                    if ok2 then runCode(code, stat) else stat.Text = "Не удалось прочитать файл" end
                end)
            end
        end)
    else
        label(p, "Файловые функции (readfile/listfiles) недоступны в этом executor", UDim2.new(1,0,0,20), UDim2.new(0,0,1,-62), T.variant)
    end
end

-- ---------- Страница Paste ----------
do
    local p = pages.Paste
    local stat = statusLabel(p, "Вставьте код, ссылку Pastebin или нажмите Paste")
    local ed = textbox(p, "-- Paste: вставьте код сюда\n-- или ссылку вида https://pastebin.com/xxxx",
        UDim2.new(0,0,0,0), UDim2.new(1,0,1,-92), true)
    button(p, "Paste из буфера", UDim2.new(0,0,1,-62), UDim2.new(0,170,0,36), "filled", function()
        if getclipboard then
            local ok, txt = pcall(getclipboard)
            if ok and txt then ed.Text = tostring(txt); stat.Text = "Вставлено из буфера" else stat.Text = "Буфер пуст / недоступен" end
        else stat.Text = "getclipboard недоступен в этом executor" end
    end)
    button(p, "▶ Execute Paste", UDim2.new(0,180,1,-62), UDim2.new(0,160,0,36), "filled", function()
        local t = ed.Text
        if t:match("^%s*https?://") then
            local code = fetchUrl(normalizePaste(t))
            if code then runCode(code, stat) else stat.Text = "Не удалось загрузить по ссылке" end
        else runCode(t, stat) end
    end)
    button(p, "Clear", UDim2.new(1,-110,1,-62), UDim2.new(0,110,0,36), "tonal", function() ed.Text = "" end)
end

-- ---------- Страница Performance (Material Switch, единое состояние) ----------
do
    local p = pages.Performance
    local stat = statusLabel(p, "Switch справа: ON = оптимизация включена")
    local list = Instance.new("ScrollingFrame")
    list.Size = UDim2.new(1,0,1,-102); list.BackgroundTransparency = 1; list.BorderSizePixel = 0
    list.ScrollBarThickness = 6; list.AutomaticCanvasSize = Enum.AutomaticSize.Y; list.Parent = p
    local lay = Instance.new("UIListLayout"); lay.Padding = UDim.new(0,8); lay.Parent = list

    -- ФИКС «не превращаются в On»: состояние живёт в Perf.state[idx], а не в замыканиях строк.
    -- Клик по Switch, «Применить ВСЁ» и «Сбросить всё» идут через ОДНУ функцию setPerfToggle.
    local perfSwitches, perfStateLabels = {}, {}
    local function setPerfToggle(idx, on)
        Perf.state[idx] = on and true or false
        if perfSwitches[idx] then perfSwitches[idx].set(Perf.state[idx]) end
        if perfStateLabels[idx] then
            local l = perfStateLabels[idx]
            l.Text = Perf.state[idx] and "ON" or "OFF"
            l.TextColor3 = Perf.state[idx] and T.primary or T.variant
        end
        applyToggle(idx, Perf.state[idx], stat)
    end

    for idx, t in ipairs(Perf.Toggles) do
        local row = card(list, UDim2.new(0,0,0,0), UDim2.new(1,-8,0,56))
        label(row, t.Name, UDim2.new(1,-170,1,0), UDim2.new(0,14,0,0))
        local st = label(row, "OFF", UDim2.new(0,42,0,20), UDim2.new(1,-112,0.5,-10), T.variant, Enum.TextXAlignment.Right)
        st.Font = Enum.Font.GothamBold
        perfStateLabels[idx] = st
        Perf.state[idx] = false
        perfSwitches[idx] = makeSwitch(row, UDim2.new(1,-62,0.5,-16), false, function(on)
            setPerfToggle(idx, on)
        end)
    end

    button(p, "Применить ВСЁ", UDim2.new(0,0,1,-62), UDim2.new(0,170,0,36), "filled", function()
        for i = 1, #Perf.Toggles do setPerfToggle(i, true) end
    end)
    button(p, "Сбросить всё", UDim2.new(0,180,1,-62), UDim2.new(0,150,0,36), "tonal", function()
        for i = 1, #Perf.Toggles do setPerfToggle(i, false) end
    end)
    button(p, "Очистить память (GC)", UDim2.new(1,-200,1,-62), UDim2.new(0,200,0,36), "outlined", function()
        collectgarbage("collect"); stat.Text = "Память очищена (collectgarbage)"
    end)
end

-- ---------- Страница Playground (настройки для тестов) ----------
do
    local p = pages.Playground
    local stat = statusLabel(p, "Слайдеры применяются сразу. Дальше жми Execute на вкладке Execute для теста скриптов")
    local list = Instance.new("ScrollingFrame")
    list.Size = UDim2.new(1,0,1,-102); list.BackgroundTransparency = 1; list.BorderSizePixel = 0
    list.ScrollBarThickness = 6; list.AutomaticCanvasSize = Enum.AutomaticSize.Y; list.Parent = p
    local lay = Instance.new("UIListLayout"); lay.Padding = UDim.new(0,8); lay.Parent = list

    local function humanoid()
        local ch = Player.Character
        return ch and ch:FindFirstChildOfClass("Humanoid") or nil
    end

    -- Значения хранятся здесь; слайдер пишет сюда, applyPlayground читает отсюда.
    local PG = { vals = {}, autoRespawn = false }
    local sliders = {}

    local function applyPlayground()
        local h = humanoid()
        if h then
            if PG.vals.WalkSpeed then h.WalkSpeed = PG.vals.WalkSpeed end
            if PG.vals.JumpPower then h.JumpPower = PG.vals.JumpPower end
        end
        local cam = workspace.CurrentCamera
        if cam and PG.vals.FOV then cam.FieldOfView = PG.vals.FOV end
        if PG.vals.Gravity then workspace.Gravity = PG.vals.Gravity end
        if PG.vals.ClockTime then Lighting.ClockTime = PG.vals.ClockTime end
    end

    -- Слайдер Material 3: трек + заливка + бегунок, тянется мышью/пальцем
    local activeSlider = nil
    local function makeSlider(title, minV, maxV, defV, stepV, fmt, keys)
        local row = card(list, UDim2.new(0,0,0,0), UDim2.new(1,-8,0,62))
        label(row, title, UDim2.new(0.6,0,0,22), UDim2.new(0,14,0,5), T.onSurface)
        local valLbl = label(row, "", UDim2.new(0.4,-14,0,22), UDim2.new(0.6,0,0,5), T.primary, Enum.TextXAlignment.Right)
        valLbl.Font = Enum.Font.GothamBold; reg(valLbl, "primaryText")
        local track = Instance.new("Frame")
        track.Position = UDim2.new(0,14,0,38); track.Size = UDim2.new(1,-28,0,6)
        track.BackgroundColor3 = T.containerHigh; track.Parent = row; corner(track, 999)
        local fill = Instance.new("Frame")
        fill.Size = UDim2.new(0,1,1,0); fill.BackgroundColor3 = T.primary; fill.Parent = track
        corner(fill, 999); reg(fill, "primary")
        local thumb = Instance.new("Frame")
        thumb.AnchorPoint = Vector2.new(0.5, 0.5); thumb.Position = UDim2.new(0,0,0.5,0)
        thumb.Size = UDim2.new(0,20,0,20); thumb.BackgroundColor3 = T.primary; thumb.Parent = track
        corner(thumb, 999); reg(thumb, "primary")
        local hit = Instance.new("TextButton")
        hit.Text = ""; hit.Position = UDim2.new(0,0,0.5,-13); hit.Size = UDim2.new(1,0,0,26); hit.BackgroundTransparency = 1
        hit.AutoButtonColor = false; hit.Parent = track

        local sl = { min = minV, max = maxV, step = stepV, def = defV, track = track, fill = fill, thumb = thumb, valLbl = valLbl, fmt = fmt }
        local function fmtVal(v) return string.format(fmt, v) end
        function sl.set(v, fire)
            v = math.clamp(v, minV, maxV)
            v = math.floor((v - minV) / stepV + 0.5) * stepV + minV
            v = math.clamp(v, minV, maxV)
            local ratio = (v - minV) / (maxV - minV)
            fill.Size = UDim2.new(math.max(ratio, 0.001), 0, 1, 0)
            thumb.Position = UDim2.new(ratio, 0, 0.5, 0)
            valLbl.Text = fmtVal(v)
            PG.vals[keys] = v
            if fire then applyPlayground() end
            return v
        end
        function sl.fromX(x)
            local ax, aw = track.AbsolutePosition.X, track.AbsoluteSize.X
            if aw <= 0 then return end
            local ratio = math.clamp((x - ax) / aw, 0, 1)
            sl.set(minV + ratio * (maxV - minV), true)
        end
        hit.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                activeSlider = sl; sl.fromX(i.Position.X)
            end
        end)
        sl.set(defV, false)
        table.insert(sliders, sl)
        return sl
    end
    UserInputService.InputChanged:Connect(function(i)
        if activeSlider and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            activeSlider.fromX(i.Position.X)
        end
    end)
    UserInputService.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            activeSlider = nil
        end
    end)

    makeSlider("WalkSpeed (скорость ходьбы)", 16, 300, 16, 1, "%.0f", "WalkSpeed")
    makeSlider("JumpPower (сила прыжка)", 50, 500, 50, 5, "%.0f", "JumpPower")
    makeSlider("FOV камеры", 60, 130, 70, 1, "%.0f", "FOV")
    makeSlider("Гравитация Workspace", 0, 500, 196, 1, "%.0f", "Gravity")
    makeSlider("Время суток (ClockTime)", 0, 24, 14, 0.5, "%.1f", "ClockTime")

    -- Прозрачность окна
    do
        local row = card(list, UDim2.new(0,0,0,0), UDim2.new(1,-8,0,62))
        label(row, "Прозрачность окна", UDim2.new(0.6,0,0,22), UDim2.new(0,14,0,5), T.onSurface)
        local v = label(row, "0%", UDim2.new(0.4,-14,0,22), UDim2.new(0.6,0,0,5), T.primary, Enum.TextXAlignment.Right)
        v.Font = Enum.Font.GothamBold; reg(v, "primaryText")
        local track = Instance.new("Frame")
        track.Position = UDim2.new(0,14,0,38); track.Size = UDim2.new(1,-28,0,6)
        track.BackgroundColor3 = T.containerHigh; track.Parent = row; corner(track, 999)
        local fill = Instance.new("Frame"); fill.BackgroundColor3 = T.primary; fill.Parent = track; corner(fill, 999); reg(fill, "primary")
        local thumb = Instance.new("Frame")
        thumb.AnchorPoint = Vector2.new(0.5,0.5); thumb.Size = UDim2.new(0,20,0,20)
        thumb.BackgroundColor3 = T.primary; thumb.Parent = track; corner(thumb, 999); reg(thumb, "primary")
        local hit = Instance.new("TextButton")
        hit.Text = ""; hit.Position = UDim2.new(0,0,0.5,-13); hit.Size = UDim2.new(1,0,0,26); hit.BackgroundTransparency = 1; hit.AutoButtonColor = false; hit.Parent = track
        local function setOp(ratio)
            ratio = math.clamp(ratio, 0, 1)
            local pct = math.floor(ratio * 60 + 0.5) -- макс. 60% прозрачности фона, иначе нечитаемо
            fill.Size = UDim2.new(math.max(ratio,0.001),0,1,0)
            thumb.Position = UDim2.new(ratio,0,0.5,0)
            v.Text = pct .. "%"
            main.BackgroundTransparency = pct / 100
        end
        local opActive = false
        hit.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                opActive = true
                local ax, aw = track.AbsolutePosition.X, track.AbsoluteSize.X
                if aw > 0 then setOp((i.Position.X - ax) / aw) end
            end
        end)
        UserInputService.InputChanged:Connect(function(i)
            if opActive and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
                local ax, aw = track.AbsolutePosition.X, track.AbsoluteSize.X
                if aw > 0 then setOp((i.Position.X - ax) / aw) end
            end
        end)
        UserInputService.InputEnded:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then opActive = false end
        end)
        setOp(0)
    end

    -- Автоприменение после респауна
    do
        local row = card(list, UDim2.new(0,0,0,0), UDim2.new(1,-8,0,52))
        label(row, "Применять WalkSpeed/Jump после респауна", UDim2.new(1,-80,1,0), UDim2.new(0,14,0,0))
        makeSwitch(row, UDim2.new(1,-62,0.5,-16), false, function(on) PG.autoRespawn = on end)
    end
    Player.CharacterAdded:Connect(function()
        if PG.autoRespawn then task.wait(0.15); applyPlayground() end
    end)

    -- Тема Material 3
    do
        local row = card(list, UDim2.new(0,0,0,0), UDim2.new(1,-8,0,84))
        label(row, "Тема Material 3", UDim2.new(1,-16,0,22), UDim2.new(0,14,0,4), T.onSurface)
        local names = {"Purple","Blue","Green","Rose"}
        for i, nm in ipairs(names) do
            button(row, nm, UDim2.new(0.25*(i-1), 8 + (i-1)*2, 0, 34), UDim2.new(0.25, -14, 0, 38), "filled", function()
                T.primary = THEMES[nm].primary; T.onPrimary = THEMES[nm].onPrimary
                T.secondaryContainer = THEMES[nm].secondaryContainer
                applyTheme()
                showTab(currentTab)
                for _, sw in ipairs(allSwitches) do refreshSwitch(sw) end
                stat.Text = "Тема: " .. nm
            end)
        end
    end

    -- Клавиша показа окна
    do
        local row = card(list, UDim2.new(0,0,0,0), UDim2.new(1,-8,0,84))
        local keyLbl = label(row, "Клавиша скрыть/показать окно: RightShift", UDim2.new(1,-16,0,22), UDim2.new(0,14,0,4), T.onSurface)
        local keys = {
            { n = "RightShift", k = Enum.KeyCode.RightShift },
            { n = "F9", k = Enum.KeyCode.F9 },
            { n = "Insert", k = Enum.KeyCode.Insert },
        }
        for i, e in ipairs(keys) do
            button(row, e.n, UDim2.new((i-1)/3, 8 + (i-1)*2, 0, 34), UDim2.new(1/3, -14, 0, 38), "tonal", function()
                CONFIG.ToggleKey = e.k
                keyLbl.Text = "Клавиша скрыть/показать окно: " .. e.n
                stat.Text = "Теперь окно прячется клавишей " .. e.n
            end)
        end
    end

    button(p, "Применить всё", UDim2.new(0,0,1,-62), UDim2.new(0,150,0,36), "filled", function()
        applyPlayground(); stat.Text = "Настройки применены к персонажу/камере"
    end)
    button(p, "Сбросить всё", UDim2.new(0,160,1,-62), UDim2.new(0,150,0,36), "tonal", function()
        for _, sl in ipairs(sliders) do sl.set(sl.def, false) end
        applyPlayground(); main.BackgroundTransparency = 0
        stat.Text = "Сброшено к стандартным значениям"
    end)
    button(p, "Тест: показать значения", UDim2.new(1,-220,1,-62), UDim2.new(0,220,0,36), "outlined", function()
        local h = humanoid()
        stat.Text = string.format("WalkSpeed=%s JumpPower=%s FOV=%s Gravity=%s Time=%s",
            tostring(PG.vals.WalkSpeed), tostring(PG.vals.JumpPower), tostring(PG.vals.FOV),
            tostring(PG.vals.Gravity), tostring(PG.vals.ClockTime))
        print("[Playground] Humanoid:", h and (h.WalkSpeed .. "/" .. h.JumpPower) or "нет персонажа")
    end)
    _G.AetherPlayground = PG
end

-- ---------- Страница Backdoor (пассивный скан) ----------
do
    local p = pages.Backdoor
    local hint = label(p, "Пассивный скан: смотрит имена Remote и исходники скриптов, доступных клиенту.\nНа сервер НИЧЕГО не отправляется. Серверные скрипты клиент не видит — это ограничение Roblox.",
        UDim2.new(1,0,0,36), UDim2.new(0,0,0,0), T.variant)
    hint.TextWrapped = true; hint.TextSize = 12
    local stat = statusLabel(p, "Нажми «Сканировать»")
    local list = Instance.new("ScrollingFrame")
    list.Size = UDim2.new(1,0,1,-140); list.Position = UDim2.new(0,0,0,44)
    list.BackgroundTransparency = 1; list.BorderSizePixel = 0
    list.AutomaticCanvasSize = Enum.AutomaticSize.Y; list.ScrollBarThickness = 6; list.Parent = p
    local lay = Instance.new("UIListLayout"); lay.Padding = UDim.new(0,6); lay.Parent = list

    local foundLocals = {}
    local function clearResults()
        for _, ch in ipairs(list:GetChildren()) do if ch:IsA("Frame") then ch:Destroy() end end
        foundLocals = {}
    end
    local function addRow(item)
        local row = card(list, UDim2.new(0,0,0,0), UDim2.new(1,-8,0,54))
        local path = ""
        pcall(function() path = item.obj:GetFullName() end)
        local riskColor = item.risk == "HIGH" and T.error or T.primary
        local head = label(row, item.kind .. "  [" .. item.risk .. "]", UDim2.new(0.45,0,0,20), UDim2.new(0,12,0,4), riskColor)
        head.Font = Enum.Font.GothamBold; head.TextSize = 12
        local why = label(row, "признаки: " .. table.concat(item.reasons, ", "), UDim2.new(0.5,-12,0,20), UDim2.new(0.45,0,0,4), T.variant, Enum.TextXAlignment.Right)
        why.TextSize = 11
        local pathLbl = label(row, path, UDim2.new(1,-24,0,22), UDim2.new(0,12,0,26), T.onSurface)
        pathLbl.Font = Enum.Font.Code; pathLbl.TextSize = 11; pathLbl.TextTruncated = Enum.TextTruncate.AtEnd
    end

    local scanning = false
    button(p, "Сканировать", UDim2.new(0,0,1,-62), UDim2.new(0,150,0,36), "filled", function()
        if scanning then stat.Text = "Сканирование уже идёт..."; return end
        scanning = true
        clearResults()
        task.spawn(function()
            local found, locals, cs, cr = scanBackdoors(addRow, function(t) stat.Text = t end)
            foundLocals = locals
            scanning = false
            stat.Text = string.format("Готово: скриптов проверено %d, Remote %d, подозрительных %d (HIGH ищи в списке красным)",
                cs, cr, #found)
            print("[BackdoorScanner] Скриптов:", cs, "Remote:", cr, "Находок:", #found)
        end)
    end)
    button(p, "Очистить", UDim2.new(0,160,1,-62), UDim2.new(0,120,0,36), "tonal", function()
        clearResults(); stat.Text = "Результаты очищены"
    end)
    button(p, "Выкл. найденные LocalScript", UDim2.new(1,-240,1,-62), UDim2.new(0,240,0,36), "error", function()
        local n = 0
        for _, s in ipairs(foundLocals) do
            local ok = pcall(function() s.Disabled = true end)
            if ok then n = n + 1 end
        end
        stat.Text = "Отключено LocalScript: " .. n .. " (серверные скрипты клиентом не отключаются)"
    end)
end

print("[Executor] GUI v2 (Material 3) загружен: Execute / Load / Paste / Performance / Playground / Backdoor. «—» сворачивает, RightShift прячет окно")

-- Публичное API (можно вызывать из другого скрипта)
_G.AetherExecutor = { Perf = Perf, runCode = runCode, gui = gui, scanBackdoors = scanBackdoors, setMinimized = setMinimized }
