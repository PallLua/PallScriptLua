--[[
    ═══════════════════════════════════════════════════════════
    miku — urban reload (WindUI Mobile Edition)
    Fitur: Aimbot (Lerp), Zombie Autofarm, ESP, Ghost ESP
    ═══════════════════════════════════════════════════════════
--]]

--// 1. Load WindUI (langsung ke raw GitHub)
local WindUI
local ok, result = pcall(function()
    return loadstring(game:HttpGet("https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua"))()
end)

if ok and result then
    WindUI = result
else
    return game:GetService("StarterGui"):SetCore("SendNotification", {
        Title = "miku", 
        Text = "Gagal load WindUI. Cek koneksi lu, baka!", 
        Duration = 5
    })
end

--// Cek Drawing support
if not Drawing then
    return game:GetService("StarterGui"):SetCore("SendNotification", {
        Title = "miku", 
        Text = "Executor gak support Drawing!", 
        Duration = 5
    })
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

--// Config
local CONFIG = {
    Aimbot = false,
    AimFOV = 150,
    AimSmooth = 0.15,
    AimPart = "Head",
    ShowFOV = true,
    ESP = false,
    Box = true,
    Name = true,
    Health = true,
    AutoFarm = false,
    FarmRadius = 500,
}

local aimTarget = nil
local prevPos = {}

--// Utils
local function getPart(char, name) return char and char:FindFirstChild(name) end
local function getHum(char) return char and char:FindFirstChildOfClass("Humanoid") end

local function getPredictedPos(part, plr)
    local pid = tostring(plr.UserId)
    local now = tick()
    local prev = prevPos[pid]
    prevPos[pid] = {pos = part.Position, t = now}
    if not prev then return part.Position end
    local dt = now - prev.t
    if dt <= 0 or dt > 0.5 then return part.Position end
    local vel = (part.Position - prev.pos) / dt
    return part.Position + vel * 0.07
end

--// ESP Drawing
local espData = {}
local fovCircle = Drawing.new("Circle")
fovCircle.Thickness = 1; fovCircle.Color = Color3.fromRGB(255, 255, 255); fovCircle.Filled = false

local function initESP(plr)
    if espData[plr] then return end
    espData[plr] = {
        box = Drawing.new("Square"),
        name = Drawing.new("Text"),
        hp = Drawing.new("Text")
    }
    espData[plr].box.Thickness = 1; espData[plr].box.Color = Color3.fromRGB(0, 255, 200); espData[plr].box.Filled = false
    espData[plr].name.Size = 14; espData[plr].name.Center = true; espData[plr].name.Outline = true
    espData[plr].hp.Size = 12; espData[plr].hp.Center = true; espData[plr].hp.Outline = true; espData[plr].hp.Color = Color3.fromRGB(255,80,80)
end

local function updateESP()
    for plr, d in pairs(espData) do
        local char = plr.Character
        local hum = getHum(char)
        local hrp = getPart(char, "HumanoidRootPart")
        local head = getPart(char, "Head")
        
        if CONFIG.ESP and char and hum and hum.Health > 0 and hrp and head then
            local top = Camera:WorldToViewportPoint(head.Position + Vector3.new(0,0.5,0))
            local bot = Camera:WorldToViewportPoint(hrp.Position - Vector3.new(0,2.5,0))
            local _, onScreen = Camera:WorldToViewportPoint(hrp.Position)
            
            if onScreen then
                local h = math.abs(top.Y - bot.Y)
                local w = h * 0.55
                d.box.Size = Vector2.new(w, h); d.box.Position = Vector2.new(top.X - w/2, top.Y); d.box.Visible = CONFIG.Box
                d.name.Text = plr.Name; d.name.Position = Vector2.new(top.X, top.Y - 16); d.name.Visible = CONFIG.Name
                d.hp.Text = math.floor(hum.Health) .. " HP"; d.hp.Position = Vector2.new(top.X, bot.Y + 2); d.hp.Visible = CONFIG.Health
            else
                d.box.Visible = false; d.name.Visible = false; d.hp.Visible = false
            end
        else
            d.box.Visible = false; d.name.Visible = false; d.hp.Visible = false
        end
    end
end

--// Aimbot Logic
local function getClosestTarget()
    local center = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
    local best, bestDist = nil, CONFIG.AimFOV
    
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local char = plr.Character
            local part = getPart(char, CONFIG.AimPart)
            local hum = getHum(char)
            if part and hum and hum.Health > 0 then
                local pos = getPredictedPos(part, plr)
                local sp, onScreen = Camera:WorldToViewportPoint(pos)
                if onScreen then
                    local dist = (Vector2.new(sp.X, sp.Y) - center).Magnitude
                    if dist < bestDist then
                        bestDist = dist; best = part
                    end
                end
            end
        end
    end
    return best
end

--// Zombie Autofarm Logic (dari script lu)
local function getZombieTarget()
    local hood = Workspace:FindFirstChild("HoodLocal")
    if not hood then return nil end
    local best, bestDist = nil, CONFIG.FarmRadius
    for _, model in ipairs(hood:GetChildren()) do
        if model.Name:find("Zombie") then
            local head = model:FindFirstChild("Head")
            local hum = model:FindFirstChild("Humanoid")
            if head and hum and hum.Health > 0 then
                local sp, onScreen = Camera:WorldToViewportPoint(head.Position)
                if onScreen then
                    local dist = (Vector2.new(sp.X, sp.Y) - Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2)).Magnitude
                    if dist < bestDist then bestDist = dist; best = head end
                end
            end
        end
    end
    return best
end

--// Main Loop
RunService.RenderStepped:Connect(function(dt)
    updateESP()
    
    local center = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
    fovCircle.Visible = CONFIG.Aimbot and CONFIG.ShowFOV
    fovCircle.Position = center
    fovCircle.Radius = CONFIG.AimFOV

    if CONFIG.Aimbot or CONFIG.AutoFarm then
        local target = nil
        if CONFIG.AutoFarm then target = getZombieTarget() end
        if not target and CONFIG.Aimbot then target = getClosestTarget() end
        
        if target then
            local targetPos = target.Position
            local currentCF = Camera.CFrame
            local targetCF = CFrame.lookAt(currentCF.Position, targetPos)
            Camera.CFrame = currentCF:Lerp(targetCF, CONFIG.AimSmooth)
        end
    end
end)

Players.PlayerAdded:Connect(initESP)
for _, p in ipairs(Players:GetPlayers()) do initESP(p) end

--// WIND UI IMPLEMENTATION
local Window = WindUI:CreateWindow({
    Title = "miku • urban reload",
    Folder = "miku_ur_mobile",
    Icon = "crosshair",
    Size = UDim2.fromOffset(500, 400),
    Theme = "Dark",
    OpenButton = {
        Title = "miku ui",
        Enabled = true,
        Draggable = true,
        OnlyMobile = false, -- biar muncul di PC juga kalau mau tes
        Scale = 0.5,
        Color = ColorSequence.new(Color3.fromHex("#00FFC8"), Color3.fromHex("#0077FF")),
    },
})

-- Tab Visual
local VisualTab = Window:Tab({ Title = "Visual", Icon = "eye" })
VisualTab:Section({ Title = "ESP Settings" })

VisualTab:Toggle({
    Title = "Enable ESP",
    Desc = "Nampilin kotak & nama musuh",
    Value = false,
    Callback = function(state) CONFIG.ESP = state end,
})

VisualTab:Toggle({
    Title = "Box ESP",
    Value = true,
    Callback = function(state) CONFIG.Box = state end,
})

VisualTab:Toggle({
    Title = "Name & Health",
    Value = true,
    Callback = function(state) CONFIG.Name = state; CONFIG.Health = state end,
})

-- Tab Combat
local CombatTab = Window:Tab({ Title = "Combat", Icon = "crosshair" })
CombatTab:Section({ Title = "Aimbot Settings" })

CombatTab:Toggle({
    Title = "Enable Aimbot",
    Desc = "Kunci kamera ke musuh terdekat",
    Value = false,
    Callback = function(state) CONFIG.Aimbot = state end,
})

CombatTab:Toggle({
    Title = "Show FOV Circle",
    Value = true,
    Callback = function(state) CONFIG.ShowFOV = state end,
})

CombatTab:Slider({
    Title = "Aim FOV (Radius)",
    Step = 1,
    Value = { Min = 50, Max = 500, Default = 150 },
    Callback = function(val) CONFIG.AimFOV = val end,
})

CombatTab:Slider({
    Title = "Aim Smoothness",
    Step = 0.01,
    Value = { Min = 0.01, Max = 1, Default = 0.15 },
    Callback = function(val) CONFIG.AimSmooth = val end,
})

-- Tab Autofarm
local FarmTab = Window:Tab({ Title = "Autofarm", Icon = "zap" })
FarmTab:Section({ Title = "Zombie Autofarm" })

FarmTab:Toggle({
    Title = "Enable Zombie Farm",
    Desc = "Kunci kamera otomatis ke kepala zombie",
    Value = false,
    Callback = function(state) CONFIG.AutoFarm = state end,
})

FarmTab:Slider({
    Title = "Farm Radius (px)",
    Step = 10,
    Value = { Min = 50, Max = 1000, Default = 500 },
    Callback = function(val) CONFIG.FarmRadius = val end,
})

-- Notif Load Sukses
WindUI:Notify({
    Title = "miku",
    Content = "UI berhasil dimuat. Jangan bikin aku ngetik ulang lagi, baka.",
    Icon = "check",
    Duration = 5,
})
