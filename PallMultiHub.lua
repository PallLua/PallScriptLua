--[[
    ═══════════════════════════════════════════════════════════
    PALL MULTI-HUB — Router  v2.0.0
    Support : DQR (Lobby+Dungeon), Dice Poly, STK, Urban Reload
    ═══════════════════════════════════════════════════════════
--]]

--============================================================
-- DAFTAR GAME  (PlaceId key, GameId opsional buat fallback)
--============================================================
local GAMES = {
    -- Dungeon Quest Reborn
    [77649408247578] = {
        Name    = "Dungeon Quest Reborn (Lobby)",
        URL     = "https://raw.githubusercontent.com/PallLua/PallScriptLua/refs/heads/main/PallDQR.lua",
        Folder  = "pallhubv610",
        GameId  = 3223302526,
    },
    [85776757589518] = {
        Name    = "Dungeon Quest Reborn (Dungeon)",
        URL     = "https://raw.githubusercontent.com/PallLua/PallScriptLua/refs/heads/main/PallDQR.lua",
        Folder  = "pallhubv610",
        GameId  = 3223302526,
    },

    -- Dice Poly
    [112499281467636] = {
        Name    = "Dice Poly",
        URL     = "https://raw.githubusercontent.com/PallLua/PallScriptLua/refs/heads/main/PallDicePoly.lua",
        Folder  = "palldice",
        GameId  = 11169846345,
    },

    -- Survive The Killer
    [4580204640] = {
        Name    = "Survive The Killer",
        URL     = "https://raw.githubusercontent.com/PallLua/PallScriptLua/refs/heads/main/PallSTK.lua",
        Folder  = "pallstk",
        GameId  = 1927128019,
    },

    -- Urban Reload
[84448037861644] = {
    Name    = "Urban Reload",
    URL     = "https://raw.githubusercontent.com/PallLua/PallScriptLua/refs/heads/main/PallUrbanReload.lua",
    Folder  = "pallurban",
    GameId  = 10769552054,
},

--============================================================
-- DETEKSI GAME
--============================================================
local Players       = game:GetService("Players")
local LocalPlayer   = Players.LocalPlayer

local currentPlace  = game.PlaceId
local currentGameId = game.GameId

local function resolveConfig()
    local byPlace = GAMES[currentPlace]
    if byPlace and not byPlace.Disabled then return byPlace end

    for _, entry in pairs(GAMES) do
        if entry.GameId and entry.GameId ~= 0
           and entry.GameId == currentGameId
           and not entry.Disabled then
            return entry
        end
    end
    return nil
end

--============================================================
-- UI HELPERS
--============================================================
local function notif(titleText, bodyText, accent, ttl)
    pcall(function()
        local gui = Instance.new("ScreenGui")
        gui.Name = "PallMH_Notify"
        gui.ResetOnSpawn = false
        gui.IgnoreGuiInset = true
        gui.Parent = LocalPlayer:WaitForChild("PlayerGui")

        local frame = Instance.new("Frame")
        frame.Size = UDim2.new(0, 340, 0, 120)
        frame.Position = UDim2.new(0.5, -170, 0, 80)
        frame.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
        frame.BorderSizePixel = 0
        frame.Parent = gui

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 10)
        corner.Parent = frame

        local stroke = Instance.new("UIStroke")
        stroke.Color = accent or Color3.fromRGB(255, 200, 60)
        stroke.Thickness = 1
        stroke.Transparency = 0.4
        stroke.Parent = frame

        local title = Instance.new("TextLabel")
        title.Size = UDim2.new(1, -20, 0, 28)
        title.Position = UDim2.new(0, 10, 0, 8)
        title.BackgroundTransparency = 1
        title.Text = titleText
        title.TextColor3 = accent or Color3.fromRGB(255, 200, 60)
        title.TextSize = 16
        title.Font = Enum.Font.GothamBold
        title.TextXAlignment = Enum.TextXAlignment.Left
        title.Parent = frame

        local body = Instance.new("TextLabel")
        body.Size = UDim2.new(1, -20, 0, 70)
        body.Position = UDim2.new(0, 10, 0, 38)
        body.BackgroundTransparency = 1
        body.Text = bodyText
        body.TextColor3 = Color3.fromRGB(200, 200, 210)
        body.TextSize = 12
        body.Font = Enum.Font.Gotham
        body.TextWrapped = true
        body.TextXAlignment = Enum.TextXAlignment.Left
        body.TextYAlignment = Enum.TextYAlignment.Top
        body.Parent = frame

        task.delay(ttl or 10, function()
            if gui and gui.Parent then gui:Destroy() end
        end)
    end)
end

--============================================================
-- LOAD WINDUI (sekali, dengan theme)
--============================================================
local function loadWindUI()
    if _G.PallWindUI then return _G.PallWindUI end

    local ok, result = pcall(function()
        local src = game:HttpGet("https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua")
        local fn  = loadstring(src)
        if not fn then error("parse gagal") end
        return fn()
    end)

    if ok and result then
        _G.PallWindUI = result
        pcall(function()
            _G.PallWindUI:SetTheme("Dark")
        end)
        return result
    end

    warn("[PALL-MH] WindUI gagal: " .. tostring(result))
    return nil
end

--============================================================
-- RUN
--============================================================
local config = resolveConfig()

if config then
    print("═══════════════════════════════════════════")
    print("[PALL-MH] Detected: " .. config.Name)
    print("[PALL-MH] PlaceId : " .. currentPlace)
    print("═══════════════════════════════════════════")

    loadWindUI()  -- pastikan UI siap sebelum module ambil alih

    local okFetch, content = pcall(game.HttpGet, game, config.URL)
    if not okFetch or type(content) ~= "string" or content == "" then
        warn("[PALL-MH] Gagal fetch module: " .. tostring(content))
        notif("Pall Multi-Hub", "Gagal fetch module.\nCek URL GitHub.", Color3.fromRGB(255, 80, 80), 8)
        return
    end

    local fn, err = loadstring(content, "=PallModule")
    if not fn then
        warn("[PALL-MH] Gagal parse: " .. tostring(err))
        notif("Pall Multi-Hub", "Module gagal di-parse.\n" .. tostring(err), Color3.fromRGB(255, 80, 80), 10)
        return
    end

    -- sandbox ringan: setfenv ke getfenv(0) biar module tetap dapat globals tapi bisa kita trace
    local okRun, errRun = pcall(fn)
    if not okRun then
        warn("[PALL-MH] Module error: " .. tostring(errRun))
        notif("Pall Multi-Hub", "Module error:\n" .. tostring(errRun), Color3.fromRGB(255, 80, 80), 10)
    else
        print("[PALL-MH] Module " .. config.Name .. " loaded.")
    end

else
    -- game belum di-support
    print("═══════════════════════════════════════════")
    print("[PALL-MH] Game belum di-support.")
    print("[PALL-MH] PlaceId : " .. currentPlace)
    print("[PALL-MH] GameId  : " .. currentGameId)
    print("═══════════════════════════════════════════")

    notif(
        "Pall Multi-Hub",
        string.format(
            "Game belum di-support.\n\nPlaceId : %d\nGameId  : %d\n\nCopas PlaceId ini ke tabel GAMES buat nambahin.",
            currentPlace, currentGameId
        ),
        Color3.fromRGB(255, 200, 60),
        15
    )
end
