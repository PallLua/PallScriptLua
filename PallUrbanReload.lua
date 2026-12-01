--// 1. Load Aether UI
local Aether
local ok, err = pcall(function()
    local src = game:HttpGet("https://raw.githubusercontent.com/jaylensotufffff/aether-ui-release-v1.00/main/library.lua")
    local fn = loadstring(src)
    if fn then Aether = fn() end
end)

if not ok or not Aether then
    return game:GetService("StarterGui"):SetCore("SendNotification", {Title="miku", Text="Gagal load Aether. Nyalain 'Allow loadstring' di Delta!", Duration=10})
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

if not Drawing then
    return game:GetService("StarterGui"):SetCore("SendNotification", {Title="miku", Text="Executor gak support Drawing!", Duration=5})
end

--// 2. CONFIG SILENT AIM (Diambil dari script NEMESIS)
local Config = {
    Silent = {
        Enabled = false,
        UseFOV = true,
        MaxDistance = 350,
        TeamCheck = true,
        WallCheck = false,
        Part = "Head",
        HitChance = 100,
        FOV = 130,
    },
}

--// 3. FUNGSI TARGETING (FULL DARI SCRIPT LU)
local function getAimPart(char, partName)
    partName = partName or "Head"
    if partName == "HumanoidRootPart" then return char:FindFirstChild("HumanoidRootPart")
    elseif partName == "UpperTorso" then return char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") end
    return char:FindFirstChild("Head")
end

local function silentVisibilityCheck(part, char)
    if not Config.Silent.WallCheck then return true end
    local filter = { LocalPlayer.Character }
    if char then table.insert(filter, char) end
    local rp = RaycastParams.new()
    rp.FilterType = Enum.RaycastFilterType.Exclude
    rp.FilterDescendantsInstances = filter
    local origin = Camera.CFrame.Position
    local result = workspace:Raycast(origin, part.Position - origin, rp)
    return result == nil
end

local function getSilentTarget()
    if not Config.Silent.Enabled then return nil end
    local chance = Config.Silent.HitChance or 100
    if chance < 100 and math.random(1, 100) > chance then return nil end
    
    local closest, best = nil, Config.Silent.UseFOV and Config.Silent.FOV or math.huge
    local center = Vector2.new(Camera.ViewportSize.X * 0.5, Camera.ViewportSize.Y * 0.5)
    local camPos = Camera.CFrame.Position
    local maxDist = Config.Silent.MaxDistance or 350

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local skip = false
            if Config.Silent.TeamCheck and plr.Team and plr.Team == LocalPlayer.Team then skip = true end
            if not skip then
                local char = plr.Character
                if char then
                    local hum = char:FindFirstChildOfClass("Humanoid")
                    if hum and hum.Health > 0 then
                        local part = getAimPart(char, Config.Silent.Part)
                        if part then
                            local dist3d = (part.Position - camPos).Magnitude
                            if dist3d <= maxDist then
                                local screen, onScreen = Camera:WorldToViewportPoint(part.Position)
                                if onScreen and screen.Z > 0 then
                                    local dist = (Vector2.new(screen.X, screen.Y) - center).Magnitude
                                    if (not Config.Silent.UseFOV or dist <= Config.Silent.FOV) and dist < best then
                                        if silentVisibilityCheck(part, char) then closest = part best = dist end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    return closest
end

--// 4. HOOK SILENT AIM (FULL DARI SCRIPT LU)
local silentHooked = false
local silentOldNamecall = nil

local function ensureSilentHook()
    if silentHooked then return true end
    if type(hookmetamethod) ~= "function" or type(getnamecallmethod) ~= "function" then return false end
    
    local ok = pcall(function()
        silentOldNamecall = hookmetamethod(Camera, "__namecall", function(self, ...)
            local method = getnamecallmethod()
            if (method == "ViewportPointToRay" or method == "ScreenPointToRay") and self == Camera and Config.Silent.Enabled then
                local okTarget, target = pcall(getSilentTarget)
                if okTarget and target and target.Parent then
                    local origin = Camera.CFrame.Position
                    local aimPos = target.Position
                    return Ray.new(origin, (aimPos - origin).Unit * 1000)
                end
            end
            return silentOldNamecall(self, ...)
        end)
    end)
    
    if ok then silentHooked = true return true end
    return false
end

--// 5. ESP CONFIG & DRAWINGS
local CONFIG = {
    ESP = false, Box = true, HealthBar = true, Bone = true, Distance = true,
    WalkSpeed = 16, UnlimitedAmmo = false
}

local espData, prevPos = {}, {}

local SKELETON = {
    {"Head", "UpperTorso"}, {"UpperTorso", "LowerTorso"}, {"LowerTorso", "HumanoidRootPart"},
    {"LeftUpperArm", "UpperTorso"}, {"LeftLowerArm", "LeftUpperArm"}, {"LeftHand", "LeftLowerArm"},
    {"RightUpperArm", "UpperTorso"}, {"RightLowerArm", "RightUpperArm"}, {"RightHand", "RightLowerArm"},
    {"LeftUpperLeg", "LowerTorso"}, {"LeftLowerLeg", "LeftUpperLeg"}, {"LeftFoot", "LeftLowerLeg"},
    {"RightUpperLeg", "LowerTorso"}, {"RightLowerLeg", "RightUpperLeg"}, {"RightFoot", "RightLowerLeg"}
}

-- Native FOV
local parentGui = game:GetService("CoreGui")
if gethui then pcall(function() parentGui = gethui() end) end

local fovGui = Instance.new("ScreenGui")
fovGui.Name = "miku_fov_native"
fovGui.ResetOnSpawn = false
fovGui.IgnoreGuiInset = true
fovGui.Parent = parentGui

local fovFrame = Instance.new("Frame")
fovFrame.Size = UDim2.new(0, 260, 0, 260)
fovFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
fovFrame.AnchorPoint = Vector2.new(0.5, 0.5)
fovFrame.BackgroundTransparency = 1
fovFrame.BorderSizePixel = 0
fovFrame.Visible = false
fovFrame.Parent = fovGui

local fovCorner = Instance.new("UICorner")
fovCorner.CornerRadius = UDim.new(1, 0)
fovCorner.Parent = fovFrame

local fovStroke = Instance.new("UIStroke")
fovStroke.Color = Color3.fromRGB(255, 100, 200)
fovStroke.Thickness = 1.5
fovStroke.Parent = fovFrame

--// 6. FUNGSI WALKSPEED & AMMO
local function applyWalkSpeed()
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then hum.WalkSpeed = CONFIG.WalkSpeed end
end
LocalPlayer.CharacterAdded:Connect(function() task.wait(1); applyWalkSpeed() end)

local function injectAmmo(container)
    if not container or not CONFIG.UnlimitedAmmo then return end
    for _, tool in ipairs(container:GetChildren()) do
        if tool:IsA("Tool") then
            for _, child in ipairs(tool:GetDescendants()) do
                if child:IsA("ValueBase") and (string.find(string.lower(child.Name), "ammo") or string.find(string.lower(child.Name), "clip")) then
                    pcall(function() child.Value = 999 end)
                end
            end
        end
    end
end
task.spawn(function() while task.wait(0.5) do if CONFIG.UnlimitedAmmo then injectAmmo(LocalPlayer:FindFirstChild("Backpack")); injectAmmo(LocalPlayer.Character) end end end)

--// 7. ESP INIT & RENDER
local function initESP(plr)
    if espData[plr] then return end
    local d = {
        box = Drawing.new("Square"), name = Drawing.new("Text"),
        healthBg = Drawing.new("Square"), healthBar = Drawing.new("Square"),
        distance = Drawing.new("Text"), bones = {}
    }
    d.box.Thickness = 1; d.box.Color = Color3.fromRGB(0, 255, 200); d.box.Filled = false
    d.name.Size = 14; d.name.Center = true; d.name.Outline = true; d.name.Color = Color3.fromRGB(255, 255, 255)
    d.healthBg.Thickness = 1; d.healthBg.Filled = true; d.healthBg.Color = Color3.fromRGB(30, 30, 30); d.healthBg.Visible = false
    d.healthBar.Thickness = 1; d.healthBar.Filled = true; d.healthBar.Color = Color3.fromRGB(0, 255, 0); d.healthBar.Visible = false
    d.distance.Size = 12; d.distance.Center = true; d.distance.Outline = true; d.distance.Color = Color3.fromRGB(200, 200, 200)
    for i = 1, #SKELETON do
        local line = Drawing.new("Line"); line.Thickness = 1; line.Color = Color3.fromRGB(255, 255, 255); line.Visible = false
        table.insert(d.bones, line)
    end
    espData[plr] = d
end

RunService.RenderStepped:Connect(function()
    -- Update FOV Native
    fovFrame.Visible = Config.Silent.Enabled
    if Config.Silent.Enabled then
        fovFrame.Size = UDim2.new(0, Config.Silent.FOV * 2, 0, Config.Silent.FOV * 2)
    end

    for plr, d in pairs(espData) do
        local char = plr.Character; local hum = char and char:FindFirstChildOfClass("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart"); local head = char and char:FindFirstChild("Head")
        if CONFIG.ESP and char and hum and hum.Health > 0 and hrp and head then
            local top, onScreen = Camera:WorldToViewportPoint(head.Position + Vector3.new(0, 0.5, 0))
            local bottom = Camera:WorldToViewportPoint(hrp.Position - Vector3.new(0, 2.5, 0))
            if onScreen then
                local h = math.abs(top.Y - bottom.Y); local w = h * 0.55
                d.box.Size = Vector2.new(w, h); d.box.Position = Vector2.new(top.X - w/2, top.Y); d.box.Visible = CONFIG.Box
                d.name.Text = plr.Name; d.name.Position = Vector2.new(top.X, top.Y - 16); d.name.Visible = true

                local healthPercent = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
                local barWidth = 4
                local barX = top.X - w/2 - 6
                d.healthBg.Size = Vector2.new(barWidth, h); d.healthBg.Position = Vector2.new(barX, top.Y); d.healthBg.Visible = CONFIG.HealthBar
                d.healthBar.Size = Vector2.new(barWidth, h * healthPercent); d.healthBar.Position = Vector2.new(barX, top.Y + (h * (1 - healthPercent)))
                d.healthBar.Color = Color3.fromRGB(255 * (1 - healthPercent), 255 * healthPercent, 0); d.healthBar.Visible = CONFIG.HealthBar

                local dist = math.floor((hrp.Position - Camera.CFrame.Position).Magnitude)
                d.distance.Text = dist .. "m"; d.distance.Position = Vector2.new(top.X, bottom.Y + 16); d.distance.Visible = CONFIG.Distance
                for i, conn in ipairs(SKELETON) do
                    local p1 = char:FindFirstChild(conn[1]); local p2 = char:FindFirstChild(conn[2]); local line = d.bones[i]
                    if CONFIG.Bone and p1 and p2 then
                        local sp1, ok1 = Camera:WorldToViewportPoint(p1.Position)
                        local sp2, ok2 = Camera:WorldToViewportPoint(p2.Position)
                        if ok1 and ok2 then line.From = Vector2.new(sp1.X, sp1.Y); line.To = Vector2.new(sp2.X, sp2.Y); line.Visible = true
                        else line.Visible = false end
                    else line.Visible = false end
                end
            else
                d.box.Visible = false; d.name.Visible = false; d.healthBg.Visible = false; d.healthBar.Visible = false; d.distance.Visible = false
                for _, line in ipairs(d.bones) do line.Visible = false end
            end
        else
            d.box.Visible = false; d.name.Visible = false; d.healthBg.Visible = false; d.healthBar.Visible = false; d.distance.Visible = false
            for _, line in ipairs(d.bones) do line.Visible = false end
        end
    end
end)

for _, p in ipairs(Players:GetPlayers()) do if p ~= LocalPlayer then initESP(p) end end
Players.PlayerAdded:Connect(function(p) if p ~= LocalPlayer then initESP(p) end end)

--// 8. AETHER UI
local Window = Aether:CreateWindow({
    Title = "miku", Subtitle = "nemesis silent", Icon = "crosshair", Folder = "miku_ur", Version = "10.0.0", ToggleKey = Enum.KeyCode.RightShift,
})

local VisualTab = Window:AddTab("Visual", "eye")
local ESPBox = VisualTab:AddLeftGroupbox("ESP Settings", { Icon = "box" })
ESPBox:AddToggle("ESP_Enabled", { Text = "Enable ESP", Default = false, Callback = function(v) CONFIG.ESP = v end })
ESPBox:AddToggle("ESP_Box", { Text = "Bounding Box", Default = true, Callback = function(v) CONFIG.Box = v end })
ESPBox:AddToggle("ESP_HealthBar", { Text = "Health Bar", Default = true, Callback = function(v) CONFIG.HealthBar = v end })
ESPBox:AddToggle("ESP_Bone", { Text = "Skeleton (Bone)", Default = true, Callback = function(v) CONFIG.Bone = v end })
ESPBox:AddToggle("ESP_Distance", { Text = "Distance", Default = true, Callback = function(v) CONFIG.Distance = v end })

local CombatTab = Window:AddTab("Combat", "crosshair")
local SilentBox = CombatTab:AddLeftGroupbox("Nemesis Silent Aim", { Icon = "mouse-pointer" })
SilentBox:AddToggle("Silent_Enabled", { Text = "Enable Silent Aim", Default = false, Callback = function(v) 
    Config.Silent.Enabled = v 
    if v then ensureSilentHook() end
end })
SilentBox:AddSlider("Silent_FOV", { Text = "FOV Radius", Min = 50, Max = 500, Default = 130, Callback = function(v) Config.Silent.FOV = v end })
SilentBox:AddSlider("Silent_Dist", { Text = "Max Distance", Min = 100, Max = 1000, Default = 350, Callback = function(v) Config.Silent.MaxDistance = v end })
SilentBox:AddSlider("Silent_Chance", { Text = "Hit Chance %", Min = 0, Max = 100, Default = 100, Callback = function(v) Config.Silent.HitChance = v end })
SilentBox:AddDropdown("Silent_Part", { Text = "Target Part", Values = {"Head", "HumanoidRootPart", "UpperTorso"}, Default = 1, Callback = function(v) Config.Silent.Part = v end })
SilentBox:AddToggle("Silent_Team", { Text = "Team Check", Default = true, Callback = function(v) Config.Silent.TeamCheck = v end })
SilentBox:AddToggle("Silent_Wall", { Text = "Wall Check (Matiin = Wallbang)", Default = false, Callback = function(v) Config.Silent.WallCheck = v end })
SilentBox:AddToggle("Silent_UseFOV", { Text = "Use FOV Limit", Default = true, Callback = function(v) Config.Silent.UseFOV = v end })

local PlayerTab = Window:AddTab("Player", "user")
local PlayerBox = PlayerTab:AddLeftGroupbox("Movement", { Icon = "footprints" })
PlayerBox:AddSlider("Speed_Slider", { Text = "WalkSpeed", Min = 16, Max = 150, Default = 16, Suffix = "spd", Callback = function(v) CONFIG.WalkSpeed = v; applyWalkSpeed() end })
PlayerBox:AddToggle("Ammo_Toggle", { Text = "Unlimited Ammo", Default = false, Callback = function(v) CONFIG.UnlimitedAmmo = v end })

Aether:Notify({ Title = "miku", Text = "Nemesis Silent Aim loaded. Full logic, no cut!", Type = "success", Duration = 7 })

--=============================================================================
-- TAMBAHAN: AIMBOT & ZOMBIE FARM
-- Blok di atas TIDAK diubah. Semua di bawah ini adalah modul baru.
-- Seluruh tambahan dibungkus pcall supaya kalau error, menu asli tetap aman.
--=============================================================================

local addOk, addErr = pcall(function()
    --// A0. Helper groupbox: coba kanan, fallback ke kiri
    local function safeGroupbox(tab, preferRight, title, icon)
        if preferRight then
            local ok, gb = pcall(function() return tab:AddRightGroupbox(title, { Icon = icon }) end)
            if ok and gb then return gb end
        end
        local ok, gb = pcall(function() return tab:AddLeftGroupbox(title, { Icon = icon }) end)
        if ok and gb then return gb end
        return nil
    end

    --// A1. Config modul baru
    local AimbotCfg = {
        Enabled = false, Part = "Head", FOV = 120, Smooth = 0.35,
        MaxDistance = 1000, WallCheck = true, TeamCheck = true, AutoFire = false,
    }
    local ZombieCfg = {
        Enabled = false, Range = 150, AutoFire = true,
        NameFilter = "zombie", Part = "Head",
    }

    --// A2. Aimbot helpers
    local function aimbotIsAlive(char)
        if not char then return false end
        local hum = char:FindFirstChildOfClass("Humanoid")
        return hum and hum.Health > 0
    end

    local function aimbotLOS(part)
        if not AimbotCfg.WallCheck then return true end
        local rp = RaycastParams.new()
        rp.FilterType = Enum.RaycastFilterType.Exclude
        rp.FilterDescendantsInstances = { LocalPlayer.Character, Camera }
        local origin = Camera.CFrame.Position
        local result = workspace:Raycast(origin, part.Position - origin, rp)
        return result == nil or (part.Parent and result.Instance:IsDescendantOf(part.Parent))
    end

    local function aimbotGetTarget()
        local best, bestScore = nil, math.huge
        local center = Vector2.new(Camera.ViewportSize.X * 0.5, Camera.ViewportSize.Y * 0.5)
        local camPos = Camera.CFrame.Position
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and aimbotIsAlive(plr.Character) then
                local skip = AimbotCfg.TeamCheck and plr.Team and LocalPlayer.Team and plr.Team == LocalPlayer.Team
                if not skip then
                    local char = plr.Character
                    local part = char:FindFirstChild(AimbotCfg.Part) or char:FindFirstChild("HumanoidRootPart")
                    if part then
                        local dist3d = (part.Position - camPos).Magnitude
                        if dist3d <= AimbotCfg.MaxDistance then
                            local screen, onScreen = Camera:WorldToViewportPoint(part.Position)
                            if onScreen and screen.Z > 0 then
                                local pixelDist = (Vector2.new(screen.X, screen.Y) - center).Magnitude
                                if pixelDist <= AimbotCfg.FOV and pixelDist < bestScore and aimbotLOS(part) then
                                    best = part
                                    bestScore = pixelDist
                                end
                            end
                        end
                    end
                end
            end
        end
        return best
    end

    local function aimbotAimAt(part, dt)
        if not part or not part.Parent then return end
        local desired = CFrame.lookAt(Camera.CFrame.Position, part.Position)
        if AimbotCfg.Smooth > 0 then
            local alpha = 1 - math.exp(-AimbotCfg.Smooth * 60 * dt)
            Camera.CFrame = Camera.CFrame:Lerp(desired, alpha)
        else
            Camera.CFrame = desired
        end
    end

    --// A3. Zombie helpers
    local function zombieIsValid(model)
        if not model or not model:IsA("Model") then return false end
        if model == LocalPlayer.Character then return false end
        if Players:GetPlayerFromCharacter(model) then return false end
        local hum = model:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 then return false end
        if ZombieCfg.NameFilter ~= "" and not string.find(string.lower(model.Name), string.lower(ZombieCfg.NameFilter)) then
            return false
        end
        return true
    end

    local function zombieGetNearest()
        local best, bestDist = nil, math.huge
        local camPos = Camera.CFrame.Position
        for _, obj in ipairs(workspace:GetDescendants()) do
            if zombieIsValid(obj) then
                local part = obj:FindFirstChild(ZombieCfg.Part) or obj:FindFirstChild("HumanoidRootPart")
                if part then
                    local d = (part.Position - camPos).Magnitude
                    if d < bestDist and d <= ZombieCfg.Range then
                        best = part
                        bestDist = d
                    end
                end
            end
        end
        return best
    end

    --// A4. Attack helper
    local function tryAttack()
        if type(mouse1click) == "function" then
            pcall(mouse1click)
            return
        end
        local char = LocalPlayer.Character
        local tool = char and char:FindFirstChildOfClass("Tool")
        if tool then pcall(function() tool:Activate() end) end
    end

    --// A5. Loop aimbot
    local lastAimClick = 0
    RunService.RenderStepped:Connect(function(dt)
        if not AimbotCfg.Enabled then return end
        local target = aimbotGetTarget()
        if target then
            aimbotAimAt(target, dt)
            if AimbotCfg.AutoFire and (os.clock() - lastAimClick) > 0.05 then
                lastAimClick = os.clock()
                tryAttack()
            end
        end
    end)

    --// A6. Loop zombie farm (scan di-throttle)
    local zombieCache, lastZombieScan, lastZombieClick = nil, 0, 0
    RunService.Heartbeat:Connect(function()
        if not ZombieCfg.Enabled then return end
        local now = os.clock()
        if (now - lastZombieScan) > 0.2 or not zombieCache or not zombieCache.Parent then
            lastZombieScan = now
            zombieCache = zombieGetNearest()
        end
        local target = zombieCache
        if target and target.Parent then
            Camera.CFrame = CFrame.lookAt(Camera.CFrame.Position, target.Position)
            if ZombieCfg.AutoFire and (os.clock() - lastZombieClick) > 0.1 then
                lastZombieClick = os.clock()
                tryAttack()
            end
        end
    end)

    --// A7. UI Aimbot (Combat tab)
    local AimbotBox = safeGroupbox(CombatTab, true, "Aimbot (Camera)", "crosshair")
    if AimbotBox then
        AimbotBox:AddToggle("Aimbot_Enabled", { Text = "Enable Aimbot", Default = false, Callback = function(v) AimbotCfg.Enabled = v end })
        AimbotBox:AddSlider("Aimbot_FOV", { Text = "FOV", Min = 10, Max = 360, Default = 120, Callback = function(v) AimbotCfg.FOV = v end })
        AimbotBox:AddSlider("Aimbot_Smooth", { Text = "Smooth", Min = 0, Max = 1, Default = 0.35, Callback = function(v) AimbotCfg.Smooth = v end })
        AimbotBox:AddSlider("Aimbot_Dist", { Text = "Max Distance", Min = 100, Max = 2000, Default = 1000, Callback = function(v) AimbotCfg.MaxDistance = v end })
        AimbotBox:AddDropdown("Aimbot_Part", { Text = "Target Part", Values = {"Head", "HumanoidRootPart", "UpperTorso"}, Default = 1, Callback = function(v) AimbotCfg.Part = v end })
        AimbotBox:AddToggle("Aimbot_Team", { Text = "Team Check", Default = true, Callback = function(v) AimbotCfg.TeamCheck = v end })
        AimbotBox:AddToggle("Aimbot_Wall", { Text = "Wall Check", Default = true, Callback = function(v) AimbotCfg.WallCheck = v end })
        AimbotBox:AddToggle("Aimbot_AutoFire", { Text = "Auto Fire", Default = false, Callback = function(v) AimbotCfg.AutoFire = v end })
    end

    --// A8. UI Zombie Farm (tab baru, pakai ikon "eye" yang sudah terbukti)
    local farmOk, FarmTab = pcall(function() return Window:AddTab("Farm", "eye") end)
    if farmOk and FarmTab then
        local FarmBox = safeGroupbox(FarmTab, false, "Zombie Farm", "box")
        if FarmBox then
            FarmBox:AddToggle("Zombie_Enabled", { Text = "Enable Zombie Farm", Default = false, Callback = function(v) ZombieCfg.Enabled = v end })
            FarmBox:AddSlider("Zombie_Range", { Text = "Farm Range", Min = 20, Max = 500, Default = 150, Callback = function(v) ZombieCfg.Range = v end })
            FarmBox:AddToggle("Zombie_AutoFire", { Text = "Auto Fire (Attack)", Default = true, Callback = function(v) ZombieCfg.AutoFire = v end })
            FarmBox:AddDropdown("Zombie_Part", { Text = "Target Part", Values = {"Head", "HumanoidRootPart", "UpperTorso"}, Default = 1, Callback = function(v) ZombieCfg.Part = v end })
            pcall(function()
                FarmBox:AddInput("Zombie_NameFilter", { Text = "Name Filter", Default = "zombie", Placeholder = "zombie", Callback = function(v) ZombieCfg.NameFilter = v end })
            end)
        end
    end
end)

if addOk then
    Aether:Notify({ Title = "miku", Text = "Aimbot + Zombie Farm siap di tab Combat & Farm.", Type = "success", Duration = 6 })
else
    Aether:Notify({ Title = "miku", Text = "Tambahan gagal: " .. tostring(addErr), Type = "warning", Duration = 10 })
    warn("[miku] additions error: " .. tostring(addErr))
end
