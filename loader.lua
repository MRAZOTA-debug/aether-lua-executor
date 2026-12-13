--[[
  AETHER EXECUTOR — загрузчик одной строкой
  Вставь ОДНУ строку ниже в свой executor и нажми Execute.
  GUI подгрузится с GitHub: github.com/MRAZOTA-debug/aether-lua-executor
]]

-- Вариант 1 (основной, работает везде в Roblox):
loadstring(game:HttpGet("https://raw.githubusercontent.com/MRAZOTA-debug/aether-lua-executor/main/executor.lua"))()

-- Вариант 2 (если твой executor даёт глобальный HttpGet):
-- loadstring(HttpGet("https://raw.githubusercontent.com/MRAZOTA-debug/aether-lua-executor/main/executor.lua"))()

-- Только Performance-boost, без GUI:
-- loadstring(game:HttpGet("https://raw.githubusercontent.com/MRAZOTA-debug/aether-lua-executor/main/performance.lua"))()
-- loadstring(HttpGet("https://raw.githubusercontent.com/MRAZOTA-debug/aether-lua-executor/main/performance.lua"))()
