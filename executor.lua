--[[
====================================================================
  AETHER EXECUTOR  |  Lua GUI для Roblox (Luau)
====================================================================
  Как запустить:
    1) Открой свой executor (Synapse / Krnl / Delta / любой Luau)
    2) Вставь ВЕСЬ этот файл и нажми Execute

  Вкладки:
    Execute     - редактор кода + кнопка Execute
    Load        - пресеты, загрузка по URL, загрузка из файла
    Paste       - вставить из буфера обмена / по ссылке Pastebin
    Performance - оптимизация: текстуры, тени, эффекты, графика, FPS

  Клавиша RightShift - скрыть / показать окно
  Закрыть окно       - кнопка X (скрипт можно запустить снова)

  Совместимость: loadstring/load, HttpGet, getclipboard, listfiles
  используются ТОЛЬКО если они есть в твоём executor (проверяется pcall).
====================================================================
]]

-- ============================ CONFIG ============================
local CONFIG = {
    Title       = "AETHER EXECUTOR",
    ToggleKey   = Enum.KeyCode.RightShift, -- клавиша скрыть/показать

    -- Пресеты для вкладки Load. Добавляй свои: Name + Url или Name + Code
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
print("FPS limit test: ", #game.Workspace:GetDescendants(), " объектов в Workspace")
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
            Name = "Fly (удерживай E / Q - вверх/вниз)",
            Code = [[
local P = game.Players.LocalPlayer
local C = P.Character; if not C then return end
local HRP = C:WaitForChild("HumanoidRootPart")
local bv = Instance.new("BodyVelocity", HRP); bv.MaxForce = Vector3.new(1e5,1e5,1e5)
local UIS = game:GetService("UserInputService"); local fly = true
local function step()
    while fly do local d = Vector3.zero
        local cam = workspace.CurrentCamera.CFrame
        if UIS:IsKeyDown(Enum.KeyCode.W) then d = d + cam.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.S) then d = d - cam.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.E) then d = d + Vector3.new(0,1,0) end
        if UIS:IsKeyDown(Enum.KeyCode.Q) then d = d - Vector3.new(0,1,0) end
        bv.Velocity = d * 50; task.wait()
    end
end
task.spawn(step)
print("Fly включён. Нажми F чтобы выключить")
UIS.InputBegan:Connect(function(i) if i.KeyCode == Enum.KeyCode.F then fly = false; bv:Destroy() end end)
]],
        },
    },
}

-- ============================ СЕРВИСЫ ============================
local Players         = game:GetService("Players")
local UserInputService= game:GetService("UserInputService")
local Lighting        = game:GetService("Lighting")
local Player          = Players.LocalPlayer
local PlayerGui       = Player:WaitForChild("PlayerGui")

-- Удалить старое окно, если скрипт запустили повторно
local old = PlayerGui:FindFirstChild("AetherExecutor")
if old then old:Destroy() end

-- ============================ ЦВЕТА ============================
local C_BG      = Color3.fromRGB(18, 18, 24)
local C_SIDE    = Color3.fromRGB(24, 24, 33)
local C_PAGE    = Color3.fromRGB(15, 15, 20)
local C_BTN     = Color3.fromRGB(38, 38, 52)
local C_BTN_HOV = Color3.fromRGB(52, 52, 70)
local C_ACCENT  = Color3.fromRGB(0, 170, 255)
local C_GREEN   = Color3.fromRGB(0, 180, 90)
local C_RED     = Color3.fromRGB(200, 60, 60)
local C_TEXT    = Color3.fromRGB(235, 235, 245)
local C_MUTED   = Color3.fromRGB(150, 150, 170)
local C_STROKE  = Color3.fromRGB(60, 60, 80)

-- ============================ ХЕЛПЕРЫ ============================
local function corner(obj, r)
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 8); c.Parent = obj; return c
end
local function stroke(obj)
    local s = Instance.new("UIStroke"); s.Color = C_STROKE; s.Thickness = 1; s.Parent = obj; return s
end
local function label(parent, text, size, pos, color, align)
    local l = Instance.new("TextLabel")
    l.Text = text; l.Size = size; l.Position = pos
    l.BackgroundTransparency = 1; l.TextColor3 = color or C_TEXT
    l.Font = Enum.Font.Gotham; l.TextSize = 14; l.TextXAlignment = align or Enum.TextXAlignment.Left
    l.Parent = parent; return l
end
local function button(parent, text, pos, size, color, cb)
    local b = Instance.new("TextButton")
    b.Text = text; b.Position = pos; b.Size = size
    b.BackgroundColor3 = color or C_BTN; b.TextColor3 = C_TEXT
    b.Font = Enum.Font.GothamBold; b.TextSize = 13; b.AutoButtonColor = true
    b.Parent = parent; corner(b, 8); stroke(b)
    if cb then b.MouseButton1Click:Connect(cb) end
    return b
end
local function textbox(parent, placeholder, pos, size, multiline)
    local t = Instance.new("TextBox")
    t.PlaceholderText = placeholder; t.Text = ""
    t.Position = pos; t.Size = size
    t.BackgroundColor3 = Color3.fromRGB(10, 10, 14); t.TextColor3 = C_TEXT
    t.PlaceholderColor3 = C_MUTED; t.Font = Enum.Font.Code; t.TextSize = 13
    t.ClearTextOnFocus = false; t.MultiLine = multiline and true or false
    t.TextXAlignment = Enum.TextXAlignment.Left; t.TextYAlignment = Enum.TextYAlignment.Top
    t.Parent = parent; corner(t, 8); stroke(t)
    if multiline then
        local pad = Instance.new("UIPadding")
        pad.PaddingLeft = UDim.new(0,8); pad.PaddingTop = UDim.new(0,8); pad.PaddingRight = UDim.new(0,8); pad.Parent = t
    end
    return t
end
local function statusLabel(parent, stat)
    local l = label(parent, stat or "Готово", UDim2.new(1,-16,0,22), UDim2.new(0,8,1,-30), C_MUTED)
    l.TextWrapped = true; return l
end

-- Выполнение кода (loadstring есть в Luau/executor, load - запасной вариант)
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

-- Pastebin: обычная ссылка -> raw
local function normalizePaste(url)
    if url:find("pastebin%.com/") and not url:find("pastebin%.com/raw/") then
        local id = url:match("pastebin%.com/([%w]+)")
        if id then return "https://pastebin.com/raw/" .. id end
    end
    return url
end

-- ============================ PERFORMANCE (ядро) ============================
-- Всё обратимо там, где возможно: текстуры/частицы не удаляются, а выключаются.
local Perf = { stores = {}, removedEffects = {} }

local function eachDescendant(fn)
    local n = 0
    for _, d in ipairs(workspace:GetDescendants()) do
        local ok, acted = pcall(fn, d)
        if ok and acted then n = n + 1 end
    end
    return n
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
        Name = "Убрать постобработку (Blur/Bloom/ColorCorrection...)",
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
}

local function applyToggle(idx, on, stat)
    local t = Perf.Toggles[idx]; if not t then return end
    if on then
        local ok, n = pcall(t.Apply)
        if stat then stat.Text = ok and ("Включено: " .. t.Name .. (type(n)=="number" and (" — затронуто объектов: "..n) or ""))
                                   or ("Ошибка: " .. t.Name) end
    else
        local ok = pcall(t.Revert)
        if stat then stat.Text = ok and ("Выключено: " .. t.Name) or ("Ошибка сброса: " .. t.Name) end
    end
end

-- ============================ GUI ============================
local gui = Instance.new("ScreenGui")
gui.Name = "AetherExecutor"; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = true
gui.DisplayOrder = 999; gui.Parent = PlayerGui

local main = Instance.new("Frame")
main.Name = "Main"; main.Size = UDim2.new(0, 680, 0, 450); main.Position = UDim2.new(0.5, -340, 0.5, -225)
main.BackgroundColor3 = C_BG; main.Active = true; main.Draggable = false; main.Parent = gui
corner(main, 12); stroke(main)

-- Заголовок (перетаскивание)
local titleBar = Instance.new("Frame")
titleBar.Size = UDim2.new(1,0,0,40); titleBar.BackgroundColor3 = C_SIDE; titleBar.Parent = main
corner(titleBar, 12)
local titleLbl = label(titleBar, "  " .. CONFIG.Title, UDim2.new(1,-90,1,0), UDim2.new(0,0,0,0), C_TEXT)
titleLbl.Font = Enum.Font.GothamBold; titleLbl.TextSize = 15
local btnMin  = button(titleBar, "–", UDim2.new(0,34,0,28), UDim2.new(1,-76,0,6), C_BTN)
local btnClose= button(titleBar, "✕", UDim2.new(0,34,0,28), UDim2.new(1,-38,0,6), C_RED)
btnClose.MouseButton1Click:Connect(function() gui:Destroy() end)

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

-- Боковое меню вкладок
local side = Instance.new("Frame")
side.Size = UDim2.new(0,140,1,-40); side.Position = UDim2.new(0,0,0,40); side.BackgroundTransparency = 1; side.Parent = main

local tabs = {"Execute","Load","Paste","Performance"}
local pages = {}
local tabBtns = {}
for i, name in ipairs(tabs) do
    local b = button(side, name, UDim2.new(0,8,0,8+(i-1)*44), UDim2.new(1,-16,0,36), C_BTN)
    tabBtns[name] = b
    local p = Instance.new("Frame")
    p.Name = name .. "Page"; p.Size = UDim2.new(1,-148,1,-48); p.Position = UDim2.new(0,148,0,48)
    p.BackgroundTransparency = 1; p.Parent = main; p.Visible = false
    pages[name] = p
    b.MouseButton1Click:Connect(function()
        for n, pg in pairs(pages) do pg.Visible = (n == name) end
        for n, tb in pairs(tabBtns) do tb.BackgroundColor3 = (n == name) and C_ACCENT or C_BTN end
    end)
end
pages.Execute.Visible = true; tabBtns.Execute.BackgroundColor3 = C_ACCENT

local minimized = false
btnMin.MouseButton1Click:Connect(function()
    minimized = not minimized
    main.Size = minimized and UDim2.new(0,680,0,40) or UDim2.new(0,680,0,450)
    side.Visible = not minimized
    for _, pg in pairs(pages) do if not minimized then pg.Visible = (pg == pages.Execute) end if minimized then pg.Visible = false end end
    if not minimized then
        for n, tb in pairs(tabBtns) do tb.BackgroundColor3 = (n == "Execute") and C_ACCENT or C_BTN end
    end
    btnMin.Text = minimized and "+" or "–"
end)

-- Клавиша показа/скрытия
UserInputService.InputBegan:Connect(function(i, processed)
    if not processed and i.KeyCode == CONFIG.ToggleKey then main.Visible = not main.Visible end
end)

-- ---------- Страница Execute ----------
do
    local p = pages.Execute
    local ed = textbox(p, "-- Вставьте Lua-код сюда\nprint('Hello, world!')",
        UDim2.new(0,0,0,0), UDim2.new(1,0,1,-92), true)
    local stat = statusLabel(p, "Готово. RightShift — скрыть окно")
    button(p, "▶  Execute", UDim2.new(0,0,1,-62), UDim2.new(0,150,0,34), C_GREEN, function()
        runCode(ed.Text, stat)
    end)
    button(p, "Clear", UDim2.new(0,160,1,-62), UDim2.new(0,100,0,34), C_BTN, function() ed.Text = "" end)
    button(p, "Пример", UDim2.new(0,270,1,-62), UDim2.new(0,110,0,34), C_BTN, function()
        ed.Text = "local P = game.Players.LocalPlayer\nprint('Игрок:', P.Name)\nprint('PlaceId:', game.PlaceId)"
    end)
    button(p, "Копировать код", UDim2.new(1,-150,1,-62), UDim2.new(0,150,0,34), C_BTN, function()
        if setclipboard then pcall(setclipboard, ed.Text); stat.Text = "Код скопирован" else stat.Text = "setclipboard недоступен" end
    end)
end

-- ---------- Страница Load ----------
do
    local p = pages.Load
    local stat = statusLabel(p, "Выберите пресет или введите URL")
    local list = Instance.new("ScrollingFrame")
    list.Size = UDim2.new(1,0,1,-150); list.BackgroundTransparency = 1; list.BorderSizePixel = 0
    list.ScrollBarThickness = 6; list.CanvasSize = UDim2.new(0,0,0,0); list.AutomaticCanvasSize = Enum.AutomaticSize.Y; list.Parent = p
    local lay = Instance.new("UIListLayout"); lay.Padding = UDim.new(0,8); lay.Parent = list

    for _, preset in ipairs(CONFIG.Presets) do
        local row = Instance.new("Frame"); row.Size = UDim2.new(1,-8,0,38); row.BackgroundTransparency = 1; row.Parent = list
        label(row, preset.Name, UDim2.new(1,-120,1,0), UDim2.new(0,4,0,0))
        button(row, "Load", UDim2.new(1,-110,0,4), UDim2.new(0,100,0,30), C_ACCENT, function()
            if preset.Url then
                stat.Text = "Загружаю: " .. preset.Url
                local code = fetchUrl(preset.Url)
                if code then runCode(code, stat) else stat.Text = "Не удалось загрузить по URL (нет сети/HttpGet?)" end
            elseif preset.Code then runCode(preset.Code, stat) end
        end)
    end

    label(p, "Загрузить скрипт по URL / HttpGet:", UDim2.new(1,0,0,20), UDim2.new(0,0,1,-126), C_MUTED)
    local urlBox = textbox(p, "https://example.com/script.lua", UDim2.new(0,0,1,-102), UDim2.new(1,-110,0,30), false)
    button(p, "Load URL", UDim2.new(1,-100,1,-102), UDim2.new(0,100,0,30), C_GREEN, function()
        local u = normalizePaste(urlBox.Text)
        local code = fetchUrl(u)
        if code then runCode(code, stat) else stat.Text = "Ошибка загрузки URL" end
    end)

    -- Файлы executor (если поддерживаются)
    if listfiles and readfile then
        button(p, "Файлы workspace: обновить список", UDim2.new(0,0,1,-62), UDim2.new(0,260,0,30), C_BTN, function()
            for _, ch in ipairs(list:GetChildren()) do if ch:IsA("Frame") then ch:Destroy() end end
            local ok, files = pcall(listfiles, "")
            if not ok or not files then stat.Text = "listfiles недоступен"; return end
            if #files == 0 then stat.Text = "Файлов нет"; return end
            stat.Text = "Найдено файлов: " .. #files
            for _, f in ipairs(files) do
                local row = Instance.new("Frame"); row.Size = UDim2.new(1,-8,0,38); row.BackgroundTransparency = 1; row.Parent = list
                label(row, tostring(f), UDim2.new(1,-120,1,0), UDim2.new(0,4,0,0))
                button(row, "Load file", UDim2.new(1,-110,0,4), UDim2.new(0,100,0,30), C_ACCENT, function()
                    local ok2, code = pcall(readfile, f)
                    if ok2 then runCode(code, stat) else stat.Text = "Не удалось прочитать файл" end
                end)
            end
        end)
    else
        label(p, "Файловые функции (readfile/listfiles) недоступны в этом executor", UDim2.new(1,0,0,20), UDim2.new(0,0,1,-62), C_MUTED)
    end
end

-- ---------- Страница Paste ----------
do
    local p = pages.Paste
    local stat = statusLabel(p, "Вставьте код, ссылку Pastebin или нажмите Paste")
    local ed = textbox(p, "-- Paste: вставьте код сюда\n-- или ссылку вида https://pastebin.com/xxxx",
        UDim2.new(0,0,0,0), UDim2.new(1,0,1,-92), true)
    button(p, "Paste из буфера", UDim2.new(0,0,1,-62), UDim2.new(0,170,0,34), C_ACCENT, function()
        if getclipboard then
            local ok, txt = pcall(getclipboard)
            if ok and txt then ed.Text = tostring(txt); stat.Text = "Вставлено из буфера обмена" else stat.Text = "Буфер пуст / недоступен" end
        else stat.Text = "getclipboard недоступен в этом executor" end
    end)
    button(p, "▶ Execute Paste", UDim2.new(0,180,1,-62), UDim2.new(0,160,0,34), C_GREEN, function()
        local t = ed.Text
        if t:match("^%s*https?://") then
            local code = fetchUrl(normalizePaste(t))
            if code then runCode(code, stat) else stat.Text = "Не удалось загрузить по ссылке" end
        else runCode(t, stat) end
    end)
    button(p, "Clear", UDim2.new(1,-110,1,-62), UDim2.new(0,110,0,34), C_BTN, function() ed.Text = "" end)
end

-- ---------- Страница Performance ----------
do
    local p = pages.Performance
    local stat = statusLabel(p, "Включайте по одному или «Применить всё»")
    local list = Instance.new("ScrollingFrame")
    list.Size = UDim2.new(1,0,1,-102); list.BackgroundTransparency = 1; list.BorderSizePixel = 0
    list.ScrollBarThickness = 6; list.AutomaticCanvasSize = Enum.AutomaticSize.Y; list.Parent = p
    local lay = Instance.new("UIListLayout"); lay.Padding = UDim.new(0,8); lay.Parent = list

    local toggleBtns = {}
    for idx, t in ipairs(Perf.Toggles) do
        local row = Instance.new("Frame"); row.Size = UDim2.new(1,-8,0,42); row.BackgroundColor3 = C_SIDE; row.Parent = list
        corner(row, 8); stroke(row)
        label(row, t.Name, UDim2.new(1,-110,1,0), UDim2.new(0,10,0,0))
        local state = false
        local b = button(row, "OFF", UDim2.new(1,-90,0,7), UDim2.new(0,78,0,28), C_BTN, function()
            state = not state
            b.Text = state and "ON" or "OFF"; b.BackgroundColor3 = state and C_GREEN or C_BTN
            applyToggle(idx, state, stat)
            toggleBtns[idx] = {btn=b, set=function(v) state=v; b.Text=v and "ON" or "OFF"; b.BackgroundColor3=v and C_GREEN or C_BTN end}
        end)
        toggleBtns[idx] = {btn=b, set=function(v) state=v; b.Text=v and "ON" or "OFF"; b.BackgroundColor3=v and C_GREEN or C_BTN end}
    end

    button(p, "Применить ВСЁ", UDim2.new(0,0,1,-62), UDim2.new(0,170,0,34), C_GREEN, function()
        for i = 1, #Perf.Toggles do if toggleBtns[i] then toggleBtns[i].set(true) end applyToggle(i, true, stat) end
        stat.Text = "Макс. оптимизация применена"
    end)
    button(p, "Сбросить всё", UDim2.new(0,180,1,-62), UDim2.new(0,150,0,34), C_BTN, function()
        for i = 1, #Perf.Toggles do if toggleBtns[i] then toggleBtns[i].set(false) end applyToggle(i, false, stat) end
        stat.Text = "Сброшено"
    end)
    button(p, "Очистить память (GC)", UDim2.new(1,-190,1,-62), UDim2.new(0,190,0,34), C_ACCENT, function()
        collectgarbage("collect"); stat.Text = "Память очищена (collectgarbage)"
    end)
end

print("[Executor] GUI загружен. Вкладки: Execute / Load / Paste / Performance. RightShift — скрыть/показать")

-- Публичное API (можно вызывать из другого скрипта)
_G.AetherExecutor = { Perf = Perf, runCode = runCode, gui = gui }
