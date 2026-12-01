--[[
    ═══════════════════════════════════════════════════════════
    miku — urban reload (Aether UI Edition)
    UI: Aether UI (https://github.com/jaylensotufffff/aether-ui-release-v1.00)
    ═══════════════════════════════════════════════════════════
--]]

--// 1. Load Aether UI
local Lib = loadstring(game:HttpGet("https://raw.githubusercontent.com/jaylensotufffff/aether-ui-release-v1.00/main/library.lua"))()

--// 2. Core Services & Config
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

if not Drawing then
    return game:GetService("StarterGui"):SetCore("SendNotification", {Title="miku", Text="Executor gak support Drawing, baka!", Duration=5})
end

local CONFIG = {
    ESP = false, Box = true, Health = true, Bone = true, Distance = true,
    Aimbot = false, AimFOV = 150, AimSmooth = 0.15, AimPart = "Head", ShowFOV = true,
    AutoFarm = false, FarmRadius = 500
}

local espData = {}
local prevPos = {}

local SKELETON = {
    {"Head", "UpperTorso"}, {"UpperTorso", "LowerTorso"}, {"LowerTorso", "HumanoidRootPart"},
    {"LeftUpperArm", "UpperTorso"}, {"LeftLowerArm", "LeftUpperArm"}, {"LeftHand", "LeftLowerArm"},
    {"RightUpperArm", "UpperTorso"}, {"RightLowerArm", "RightUpperArm"}, {"RightHand", "RightLowerArm"},
    {"LeftUpperLeg", "LowerTorso"}, {"LeftLowerLeg", "LeftUpperLeg"}, {"LeftFoot", "LeftLowerLeg"},
    {"RightUpperLeg", "LowerTorso"}, {"RightLowerLeg", "RightUpperLeg"}, {"RightFoot", "RightLowerLeg"}
}

local fovCircle = Drawing.new("Circle")
fovCircle.Thickness = 1
fovCircle.Color = Color3.fromRGB(255, 255, 255)
fovCircle.Filled = false

--// 3. Utility Functions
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

local function initESP(plr)
    if espData[plr] then return end
    local d = {
        box = Drawing.new("Square"), name = Drawing.new("Text"), health = Drawing.new("Text"),
        distance = Drawing.new("Text"), bones = {}
    }
    d.box.Thickness = 1; d.box.Color = Color3.fromRGB(0, 255, 200); d.box.Filled = false
    d.name.Size = 14; d.name.Center = true; d.name.Outline = true; d.name.Color = Color3.fromRGB(255, 255, 255)
    d.health.Size = 12; d.health.Center = true; d.health.Outline = true; d.health.Color = Color3.fromRGB(255, 80, 80)
    d.distance.Size = 12; d.distance.Center = true; d.distance.Outline = true; d.distance.Color = Color3.fromRGB(200, 200, 200)
    for i = 1, #SKELETON do
        local line = Drawing.new("Line")
        line.Thickness = 1; line.Color = Color3.fromRGB(255, 255, 255); line.Visible = false
        table.insert(d.bones, line)
    end
    espData[plr] = d
end

local function getClosestTarget()
    local center = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
    local best, bestDist = nil, CONFIG.AimFOV
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local char = plr.Character
            local part = char and char:FindFirstChild(CONFIG.AimPart)
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if part and hum and hum.Health > 0 then
                local pos = getPredictedPos(part, plr)
                local sp, onScreen = Camera:WorldToViewportPoint(pos)
                if onScreen then
                    local dist = (Vector2.new(sp.X, sp.Y) - center).Magnitude
                    if dist < bestDist then bestDist = dist; best = part end
                end
            end
        end
    end
    return best
end

local function getZombieTarget()
    local hood = Workspace:FindFirstChild("HoodLocal")
    if not hood then return nil end
    local best, bestDist = nil, CONFIG.FarmRadius
    for _, model in ipairs(hood:GetChildren()) do
        if model.Name:find("Zombie") then
            local head = model:FindFirstChild("Head")
            local hum = model:FindFirstChildOfClass("Humanoid")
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

--// 4. Render Loop
RunService.RenderStepped:Connect(function(dt)
    for plr, d in pairs(espData) do
        local char = plr.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local head = char and char:FindFirstChild("Head")

        if CONFIG.ESP and char and hum and hum.Health > 0 and hrp and head then
            local top, onScreen = Camera:WorldToViewportPoint(head.Position + Vector3.new(0, 0.5, 0))
            local bottom = Camera:WorldToViewportPoint(hrp.Position - Vector3.new(0, 2.5, 0))
            if onScreen then
                local h = math.abs(top.Y - bottom.Y)
                local w = h * 0.55
                d.box.Size = Vector2.new(w, h); d.box.Position = Vector2.new(top.X - w/2, top.Y); d.box.Visible = CONFIG.Box
                d.name.Text = plr.Name; d.name.Position = Vector2.new(top.X, top.Y - 16); d.name.Visible = true
                d.health.Text = math.floor(hum.Health) .. " HP"; d.health.Position = Vector2.new(top.X, bottom.Y + 2); d.health.Visible = CONFIG.Health
                
                local dist = math.floor((hrp.Position - Camera.CFrame.Position).Magnitude)
                d.distance.Text = dist .. "m"; d.distance.Position = Vector2.new(top.X, bottom.Y + 16); d.distance.Visible = CONFIG.Distance

                for i, conn in ipairs(SKELETON) do
                    local p1 = char:FindFirstChild(conn[1])
                    local p2 = char:FindFirstChild(conn[2])
                    local line = d.bones[i]
                    if CONFIG.Bone and p1 and p2 then
                        local sp1, ok1 = Camera:WorldToViewportPoint(p1.Position)
                        local sp2, ok2 = Camera:WorldToViewportPoint(p2.Position)
                        if ok1 and ok2 then
                            line.From = Vector2.new(sp1.X, sp1.Y); line.To = Vector2.new(sp2.X, sp2.Y); line.Visible = true
                        else line.Visible = false end
                    else line.Visible = false end
                end
            else
                d.box.Visible = false; d.name.Visible = false; d.health.Visible = false; d.distance.Visible = false
                for _, line in ipairs(d.bones) do line.Visible = false end
            end
        else
            d.box.Visible = false; d.name.Visible = false; d.health.Visible = false; d.distance.Visible = false
            for _, line in ipairs(d.bones) do line.Visible = false end
        end
    end

    local center = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
    fovCircle.Visible = CONFIG.Aimbot and CONFIG.ShowFOV
    fovCircle.Position = center
    fovCircle.Radius = CONFIG.AimFOV

    if CONFIG.Aimbot or CONFIG.AutoFarm then
        local target = nil
        if CONFIG.AutoFarm then target = getZombieTarget() end
        if not target and CONFIG.Aimbot then target = getClosestTarget() end
        if target then
            local targetCF = CFrame.lookAt(Camera.CFrame.Position, target.Position)
            Camera.CFrame = Camera.CFrame:Lerp(targetCF, CONFIG.AimSmooth)
        end
    end
end)

for _, p in ipairs(Players:GetPlayers()) do if p ~= LocalPlayer then initESP(p) end end
Players.PlayerAdded:Connect(function(p) if p ~= LocalPlayer then initESP(p) end end)

--// 5. AETHER UI IMPLEMENTATION
local Window = Lib:CreateWindow({
    Title = "miku",
    Subtitle = "urban reload",
    Icon = "crosshair",
    Folder = "miku_ur",
    Version = "1.0.0",
    ToggleKey = Enum.KeyCode.RightShift,
})

-- Tab Visual (ESP)
local VisualTab = Window:AddTab("Visual", "eye")
local ESPBox = VisualTab:AddLeftGroupbox("ESP Settings", { Icon = "box" })

ESPBox:AddToggle("ESP_Enabled", {
    Text = "Enable ESP",
    Default = false,
    Callback = function(v) CONFIG.ESP = v end
})

ESPBox:AddToggle("ESP_Box", {
    Text = "Bounding Box",
    Default = true,
    Callback = function(v) CONFIG.Box = v end
})

ESPBox:AddToggle("ESP_Health", {
    Text = "Health Text",
    Default = true,
    Callback = function(v) CONFIG.Health = v end
})

ESPBox:AddToggle("ESP_Bone", {
    Text = "Skeleton (Bone)",
    Default = true,
    Callback = function(v) CONFIG.Bone = v end
})

ESPBox:AddToggle("ESP_Distance", {
    Text = "Distance",
    Default = true,
    Callback = function(v) CONFIG.Distance = v end
})

-- Tab Combat (Aimbot & Autofarm)
local CombatTab = Window:AddTab("Combat", "crosshair")
local AimBox = CombatTab:AddLeftGroupbox("Aimbot Settings", { Icon = "target" })

AimBox:AddToggle("Aim_Enabled", {
    Text = "Enable Aimbot",
    Default = false,
    Callback = function(v) CONFIG.Aimbot = v end
})

AimBox:AddSlider("Aim_FOV", {
    Text = "FOV Radius",
    Min = 50,
    Max = 500,
    Default = 150,
    Suffix = "px",
    Callback = function(v) CONFIG.AimFOV = v end
})

AimBox:AddSlider("Aim_Smooth", {
    Text = "Smoothing",
    Min = 0.01,
    Max = 1,
    Default = 0.15,
    Rounding = 2,
    Callback = function(v) CONFIG.AimSmooth = v end
})

AimBox:AddDropdown("Aim_Part", {
    Text = "Target Part",
    Values = {"Head", "HumanoidRootPart", "UpperTorso", "LowerTorso"},
    Default = 1,
    Callback = function(v) CONFIG.AimPart = v end
})

local FarmBox = CombatTab:AddRightGroupbox("Zombie Autofarm", { Icon = "zap" })

FarmBox:AddToggle("Farm_Enabled", {
    Text = "Enable Zombie Farm",
    Default = false,
    Callback = function(v) CONFIG.AutoFarm = v end
})

FarmBox:AddSlider("Farm_Radius", {
    Text = "Farm Radius",
    Min = 100,
    Max = 2000,
    Default = 500,
    Suffix = "px",
    Callback = function(v) CONFIG.FarmRadius = v end
})

--// Notifikasi Load Sukses
Lib:Notify({
    Title = "miku",
    Text = "Aether UI loaded. Jangan bikin aku ngetik ulang lagi, baka.",
    Type = "success",
    Duration = 5
})
