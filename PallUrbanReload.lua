local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

if not Drawing then
    game:GetService("StarterGui"):SetCore("SendNotification", {Title="miku", Text="Executor gak support Drawing!", Duration=5})
    return
end

local CONFIG = {
    Aimbot = false, AimFOV = 150, AimSmooth = 0.15, AimPart = "Head",
    ShowFOV = true, ESP = false, Box = true, Name = true, Health = true,
    AutoFarm = false, FarmRadius = 500,
}

local prevPos = {}
local espData = {}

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

local fovCircle = Drawing.new("Circle")
fovCircle.Thickness = 1
fovCircle.Color = Color3.fromRGB(255, 255, 255)
fovCircle.Filled = false

local function initESP(plr)
    if espData[plr] then return end
    espData[plr] = { box = Drawing.new("Square"), name = Drawing.new("Text"), hp = Drawing.new("Text") }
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
            local targetCF = CFrame.lookAt(Camera.CFrame.Position, target.Position)
            Camera.CFrame = Camera.CFrame:Lerp(targetCF, CONFIG.AimSmooth)
        end
    end
end)

Players.PlayerAdded:Connect(initESP)
for _, p in ipairs(Players:GetPlayers()) do initESP(p) end

local parentGui = game:GetService("CoreGui")
if gethui then pcall(function() parentGui = gethui() end) end

local gui = Instance.new("ScreenGui")
gui.Name = "miku_ui"
gui.ResetOnSpawn = false
gui.Parent = parentGui

local toggleBtn = Instance.new("TextButton")
toggleBtn.Size = UDim2.new(0, 50, 0, 50)
toggleBtn.Position = UDim2.new(0, 20, 0.5, -25)
toggleBtn.BackgroundColor3 = Color3.fromRGB(0, 200, 170)
toggleBtn.Text = "M"
toggleBtn.TextColor3 = Color3.new(1,1,1)
toggleBtn.Font = Enum.Font.GothamBold
toggleBtn.TextSize = 24
toggleBtn.Parent = gui
Instance.new("UICorner", toggleBtn).CornerRadius = UDim.new(1,0)

local menu = Instance.new("Frame")
menu.Size = UDim2.new(0, 260, 0, 230)
menu.Position = UDim2.new(0.5, -130, 0.5, -115)
menu.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
menu.Visible = false
menu.Active = true
menu.Draggable = true
menu.Parent = gui
Instance.new("UICorner", menu).CornerRadius = UDim.new(0,8)

toggleBtn.MouseButton1Click:Connect(function() menu.Visible = not menu.Visible end)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 40)
title.BackgroundColor3 = Color3.fromRGB(14, 14, 18)
title.Text = "miku • native"
title.TextColor3 = Color3.new(1,1,1)
title.Font = Enum.Font.GothamBold
title.Parent = menu
Instance.new("UICorner", title).CornerRadius = UDim.new(0,8)

local function makeBtn(text, y, callback)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, -20, 0, 35)
    b.Position = UDim2.new(0, 10, 0, y)
    b.BackgroundColor3 = Color3.fromRGB(40, 40, 48)
    b.TextColor3 = Color3.new(1,1,1)
    b.Font = Enum.Font.Gotham
    b.TextSize = 13
    b.Text = text
    b.Parent = menu
    Instance.new("UICorner", b).CornerRadius = UDim.new(0,6)
    b.MouseButton1Click:Connect(callback)
    return b
end

local btnESP = makeBtn("ESP: OFF", 50, function()
    CONFIG.ESP = not CONFIG.ESP
    btnESP.Text = "ESP: " .. (CONFIG.ESP and "ON" or "OFF")
end)

local btnAim = makeBtn("Aimbot: OFF", 95, function()
    CONFIG.Aimbot = not CONFIG.Aimbot
    btnAim.Text = "Aimbot: " .. (CONFIG.Aimbot and "ON" or "OFF")
end)

local btnFarm = makeBtn("Zombie Farm: OFF", 140, function()
    CONFIG.AutoFarm = not CONFIG.AutoFarm
    btnFarm.Text = "Zombie Farm: " .. (CONFIG.AutoFarm and "ON" or "OFF")
end)

makeBtn("CLOSE", 185, function() menu.Visible = false end)
