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
-- AIMBOT (CAMERA LOCK)
-- Silent aim di atas tidak disentuh.
-- Tanpa keybind / RMB — full toggle, mobile-friendly.
--=============================================================================
do
    local Aimbot = {
        Enabled       = false,
        TargetPlayers = true,   -- <<< fitur "Aim at Player"
        TargetNPCs    = false,  -- <<< fitur "Aim at NPC / Zombie"
        Part          = "Head",
        FOV           = 120,
        Smooth        = 0.35,
        MaxDistance   = 1000,
        WallCheck     = true,
        TeamCheck     = true,
        AutoFire      = false,
    }

    local Camera = Workspace.CurrentCamera
    local Touch  = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

    --== util =================================================================

    local function localChar()
        local char = LocalPlayer.Character
        if not char or not char.Parent then return nil end
        if char:GetAttribute("Downed") then return nil end
        local hum = char:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 or hum.SeatPart then return nil end
        return char
    end

    local function alive(char)
        if not char or not char.Parent then return false end
        if char:FindFirstChildOfClass("ForceField") then return false end
        local hum = char:FindFirstChildOfClass("Humanoid")
        return hum ~= nil and hum.Health > 0
    end

    local function aimPart(char)
        if not char then return nil end
        for _, name in ipairs({ Aimbot.Part, "Head", "HumanoidRootPart", "UpperTorso" }) do
            local part = char:FindFirstChild(name)
            if part and part:IsA("BasePart") then return part end
        end
    end

    local function visible(part)
        if not Aimbot.WallCheck or not Camera then return true end
        local filter = { Camera }
        if LocalPlayer.Character then table.insert(filter, LocalPlayer.Character) end
        local rp = RaycastParams.new()
        rp.FilterType = Enum.RaycastFilterType.Exclude
        rp.FilterDescendantsInstances = filter
        local origin = Camera.CFrame.Position
        local hit = Workspace:Raycast(origin, part.Position - origin, rp)
        return hit == nil or (part.Parent and hit.Instance:IsDescendantOf(part.Parent))
    end

    --== scoring ==============================================================

    local center = Vector2.new(0, 0)

    local function score(char, part)
        if not alive(char) or not Camera then return nil end
        if not char:FindFirstChildOfClass("Humanoid") then return nil end
        local dist = (part.Position - Camera.CFrame.Position).Magnitude
        if dist > Aimbot.MaxDistance then return nil end

        local screen, onScreen = Camera:WorldToViewportPoint(part.Position)
        if not onScreen or screen.Z <= 0 then return nil end

        local pixel = (Vector2.new(screen.X, screen.Y) - center).Magnitude
        if pixel > Aimbot.FOV or not visible(part) then return nil end
        return pixel
    end

    --== npc cache ============================================================

    local npcs, lastScan = {}, -1

    local function scanNPCs()
        local now = os.clock()
        if now - lastScan < 0.25 then return end
        lastScan, npcs = now, {}
        local hood = Workspace:FindFirstChild("HoodLocal")
        for _, obj in ipairs((hood or Workspace):GetChildren()) do
            if obj:IsA("Model") and not Players:GetPlayerFromCharacter(obj) then
                local hum = obj:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 then table.insert(npcs, obj) end
            end
        end
    end

    --== target ===============================================================

    local function findTarget()
        if not Camera then return nil end
        center = Vector2.new(Camera.ViewportSize.X * 0.5, Camera.ViewportSize.Y * 0.5)

        local best, bestScore = nil, math.huge

        -- Aim at Player
        if Aimbot.TargetPlayers then
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer then
                    local sameTeam = Aimbot.TeamCheck
                        and plr.Team ~= nil and LocalPlayer.Team ~= nil
                        and plr.Team == LocalPlayer.Team
                    if not sameTeam then
                        local char = plr.Character
                        local part = aimPart(char)
                        if part then
                            local s = score(char, part)
                            if s and s < bestScore then best, bestScore = part, s end
                        end
                    end
                end
            end
        end

        -- Aim at NPC / Zombie
        if Aimbot.TargetNPCs then
            scanNPCs()
            for _, obj in ipairs(npcs) do
                if obj.Parent and alive(obj) then
                    local part = aimPart(obj)
                    if part then
                        local s = score(obj, part)
                        if s and s < bestScore then best, bestScore = part, s end
                    end
                end
            end
        end

        return best
    end

    --== aim + fire ===========================================================

    local function aimAt(part, dt)
        if not part or not part.Parent or not Camera then return end
        local origin = Camera.CFrame.Position
        if (part.Position - origin).Magnitude < 0.001 then return end
        local desired = CFrame.lookAt(origin, part.Position)
        if Aimbot.Smooth > 0 then
            local alpha = 1 - math.exp(-Aimbot.Smooth * 60 * dt)
            Camera.CFrame = Camera.CFrame:Lerp(desired, math.clamp(alpha, 0, 1))
        else
            Camera.CFrame = desired
        end
    end

    local lastFire = 0
    local function fire()
        local now = os.clock()
        if now - lastFire < 0.1 then return end
        lastFire = now

        -- PC: mouse1click kalau ada
        if type(mouse1click) == "function" then
            pcall(mouse1click)
            return
        end

        -- Android / executor tanpa mouse1click: VirtualUser
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:Button1Down(Vector2.zero)
            VirtualUser:Button1Up(Vector2.zero)
        end)
    end

    --== fov circle ===========================================================

    local circle
    do
        local ok, c = pcall(function()
            local d = Drawing.new("Circle")
            d.Thickness = Touch and 2 or 1
            d.Color     = Color3.fromRGB(142, 232, 96)
            d.Filled    = false
            d.Visible   = false
            return d
        end)
        if ok then circle = c end
    end

    --== render ===============================================================

    local function render(dt)
        local char = localChar()
        if not Aimbot.Enabled or not char or not Camera then
            if circle then circle.Visible = false end
            return
        end

        center = Vector2.new(Camera.ViewportSize.X * 0.5, Camera.ViewportSize.Y * 0.5)

        if circle then
            circle.Visible  = true
            circle.Position = center
            circle.Radius   = Aimbot.FOV
        end

        local target = findTarget()
        if target then
            aimAt(target, dt)
            if Aimbot.AutoFire then fire() end
        end
    end

    pcall(function() RunService:UnbindFromRenderStep("PallAimbot") end)
    RunService:BindToRenderStep("PallAimbot", Enum.RenderPriority.Camera.Value + 1, render)

    --== ui ===================================================================

    local ok, err = pcall(function()
        local box
        local okR, right = pcall(function() return CombatTab:AddRightGroupbox("Aimbot", { Icon = "crosshair" }) end)
        if okR and right then
            box = right
        else
            box = CombatTab:AddLeftGroupbox("Aimbot", { Icon = "crosshair" })
        end

        box:AddToggle("Aimbot_Enabled", {
            Text = "Enable Aimbot",
            Default = false,
            Callback = function(v) Aimbot.Enabled = v end,
        })

        box:AddDivider()

        -- >>> FITUR AIM AT PLAYER
        box:AddToggle("Aimbot_Players", {
            Text = "Aim at Player",
            Default = true,
            Callback = function(v) Aimbot.TargetPlayers = v end,
        })

        -- >>> FITUR AIM AT NPC / ZOMBIE
        box:AddToggle("Aimbot_NPC", {
            Text = "Aim at NPC / Zombie",
            Default = false,
            Callback = function(v) Aimbot.TargetNPCs = v end,
        })

        box:AddDivider()

        box:AddSlider("Aimbot_FOV", {
            Text = "FOV", Min = 10, Max = 360, Default = 120,
            Callback = function(v) Aimbot.FOV = v end,
        })

        box:AddSlider("Aimbot_Smooth", {
            Text = "Smooth", Min = 0, Max = 100, Default = 35, Suffix = "%",
            Callback = function(v) Aimbot.Smooth = v / 100 end,
        })

        box:AddSlider("Aimbot_Dist", {
            Text = "Max Distance", Min = 100, Max = 2000, Default = 1000,
            Callback = function(v) Aimbot.MaxDistance = v end,
        })

        box:AddDropdown("Aimbot_Part", {
            Text = "Target Part",
            Values = { "Head", "HumanoidRootPart", "UpperTorso" },
            Default = 1,
            Callback = function(v) Aimbot.Part = v end,
        })

        box:AddToggle("Aimbot_Team", {
            Text = "Team Check", Default = true,
            Callback = function(v) Aimbot.TeamCheck = v end,
        })

        box:AddToggle("Aimbot_Wall", {
            Text = "Wall Check", Default = true,
            Callback = function(v) Aimbot.WallCheck = v end,
        })

        box:AddToggle("Aimbot_Fire", {
            Text = "Auto Fire", Default = false,
            Callback = function(v) Aimbot.AutoFire = v end,
        })
    end)

    Aether:Notify({
        Title    = "miku",
        Text     = ok and "Aimbot siap. Silent aim tidak diubah." or ("Aimbot UI error: " .. tostring(err)),
        Type     = ok and "success" or "error",
        Duration = ok and 6 or 10,
    })
end
