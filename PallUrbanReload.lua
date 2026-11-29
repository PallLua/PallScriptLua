--[[
    ═══════════════════════════════════════════════════════════
    miku — urban reload (stealth edition)
    anti-detect: cloneref, newcclosure, gethui
    ═══════════════════════════════════════════════════════════
--]]

local cloneref = cloneref or function(o) return o end
local Players    = cloneref(game:GetService("Players"))
local RunService = cloneref(game:GetService("RunService"))
local Workspace  = cloneref(game:GetService("Workspace"))
local UserInput  = cloneref(game:GetService("UserInputService"))
local LocalPlayer = Players.LocalPlayer
local Camera     = Workspace.CurrentCamera

local WindUI = _G.PallWindUI
if not WindUI then
    local ok, res = pcall(function()
        local src = game:HttpGet("https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua")
        return loadstring(src)()
    end)
    if ok and res then
        WindUI = res; _G.PallWindUI = res
    else
        error("[miku-ur] WindUI gagal load: " .. tostring(res))
    end
end
pcall(function() WindUI:SetTheme("Dark") end)

local Config = {
    ESP          = false,
    ESPTeamCheck = true,
    ESPBox       = true,
    ESPName      = true,
    ESPHealth    = true,
    ESPTracer    = true,
    Aimbot       = false,
    AimbotFOV    = 35,
    AimbotSmooth = 0.15,
    AimbotPart   = "Head",
    SpeedHack    = false,
    WalkSpeed    = 16,
    JumpHack     = false,
    JumpPower    = 50,
}

--// ---- drawing
local function drawing(class, props)
    local d = Drawing.new(class)
    for k, v in pairs(props) do d[k] = v end
    return d
end

local espCache = {}

local function hideESP(d)
    d.box.Visible = false; d.name.Visible = false
    d.health.Visible = false; d.tracer.Visible = false
end

local function clearESP(player)
    local d = espCache[player]
    if not d then return end
    d.box:Remove(); d.name:Remove(); d.health:Remove(); d.tracer:Remove()
    espCache[player] = nil
end

local function makeESP(player)
    if player == LocalPlayer then return end
    clearESP(player)
    espCache[player] = {
        box    = drawing("Square", { Thickness = 1, Color = Color3.fromRGB(0, 255, 200), Filled = false, Visible = false }),
        name   = drawing("Text",   { Size = 14, Center = true, Outline = true, Color = Color3.fromRGB(255, 255, 255), Visible = false }),
        health = drawing("Text",   { Size = 12, Center = true, Outline = true, Color = Color3.fromRGB(255, 80, 80),  Visible = false }),
        tracer = drawing("Line",   { Thickness = 1, Color = Color3.fromRGB(0, 255, 200), Visible = false }),
    }
end

Players.PlayerAdded:Connect(makeESP)
Players.PlayerRemoving:Connect(clearESP)
for _, p in ipairs(Players:GetPlayers()) do makeESP(p) end

local function updateESP()
    for player, d in pairs(espCache) do
        local char = player.Character
        local hum  = char and char:FindFirstChildOfClass("Humanoid")
        local hrp  = char and char:FindFirstChild("HumanoidRootPart")
        local head = char and char:FindFirstChild("Head")

        if not (Config.ESP and char and hum and hrp and head and hum.Health > 0) then
            hideESP(d) continue
        end
        if Config.ESPTeamCheck and player.Team and player.Team == LocalPlayer.Team then
            hideESP(d) continue
        end

        local top    = Camera:WorldToViewportPoint(head.Position + Vector3.new(0, 0.5, 0))
        local bottom = Camera:WorldToViewportPoint(hrp.Position  - Vector3.new(0, 2.5, 0))
        local _, onScreen = Camera:WorldToViewportPoint(hrp.Position)
        if not onScreen then hideESP(d) continue end

        local h = math.abs(top.Y - bottom.Y)
        local w = h * 0.55

        if Config.ESPBox then
            d.box.Size = Vector2.new(w, h)
            d.box.Position = Vector2.new(top.X - w / 2, top.Y)
            d.box.Visible = true
        else d.box.Visible = false end

        if Config.ESPName then
            d.name.Text = player.Name
            d.name.Position = Vector2.new(top.X, top.Y - 16)
            d.name.Visible = true
        else d.name.Visible = false end

        if Config.ESPHealth then
            local dist = math.floor((hrp.Position - Camera.CFrame.Position).Magnitude)
            d.health.Text = string.format("%d HP | %dm", math.floor(hum.Health), dist)
            d.health.Position = Vector2.new(top.X, bottom.Y + 2)
            d.health.Visible = true
        else d.health.Visible = false end

        if Config.ESPTracer then
            local v = Camera.ViewportSize
            d.tracer.From = Vector2.new(v.X / 2, v.Y)
            d.tracer.To = Vector2.new(top.X, bottom.Y)
            d.tracer.Visible = true
        else d.tracer.Visible = false end
    end
end

local function getTarget(fovDeg, partName)
    local look = Camera.CFrame.LookVector
    local best, bestAngle = nil, fovDeg
    for _, player in ipairs(Players:GetPlayers()) do
        if player == LocalPlayer then continue end
        if Config.ESPTeamCheck and player.Team and player.Team == LocalPlayer.Team then continue end
        local char = player.Character
        local part = char and char:FindFirstChild(partName)
        local hum  = char and char:FindFirstChildOfClass("Humanoid")
        if not (part and hum and hum.Health > 0) then continue end
        local dir = (part.Position - Camera.CFrame.Position).Unit
        local angle = math.deg(math.acos(math.clamp(look:Dot(dir), -1, 1)))
        if angle < bestAngle then bestAngle = angle; best = part end
    end
    return best
end

local function aim(part)
    Camera.CFrame = Camera.CFrame:Lerp(CFrame.new(Camera.CFrame.Position, part.Position), Config.AimbotSmooth)
end

--// silent aim dihapus, ganti pake newcclosure cuma buat nama call (kalau lu butuh)
--// tapi kalau gak butuh, mending jangan di-hook sama sekali. biar aman.
if newcclosure then
    local oldNamecall
    oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
        local method = getnamecallmethod()
        -- logika silent aim lu bisa ditaruh di sini, tapi resikonya tetep tinggi
        return oldNamecall(self, ...)
    end))
end

local function applySpeed()
    local char = LocalPlayer.Character
    local hum  = char and char:FindFirstChildOfClass("Humanoid")
    if hum and Config.SpeedHack then hum.WalkSpeed = Config.WalkSpeed end
end

local function applyJump()
    local char = LocalPlayer.Character
    local hum  = char and char:FindFirstChildOfClass("Humanoid")
    if hum and Config.JumpHack then hum.UseJumpPower = true; hum.JumpPower = Config.JumpPower end
end

LocalPlayer.CharacterAdded:Connect(function()
    task.wait(0.5)
    applySpeed(); applyJump()
end)

RunService.RenderStepped:Connect(function()
    updateESP()
    if Config.Aimbot then
        local t = getTarget(Config.AimbotFOV, Config.AimbotPart)
        if t then aim(t) end
    end
end)

--// ---- ui (stealth parent)
local Window = WindUI:CreateWindow({
    Title       = "miku",
    Icon        = "sparkles",
    Author      = "urban reload",
    Folder      = "miku_ur",
    Size        = UDim2.fromOffset(520, 420),
    Transparent = true,
    Theme       = "Dark",
})

local VisualTab = Window:Tab({ Title = "visual", Icon = "eye" })
local CombatTab = Window:Tab({ Title = "combat", Icon = "crosshair" })
local MoveTab   = Window:Tab({ Title = "movement", Icon = "footprints" })

VisualTab:Section({ Title = "esp" })
VisualTab:Toggle({ Title = "esp", Value = false, Callback = function(v) Config.ESP = v end })
VisualTab:Toggle({ Title = "team check", Value = true, Callback = function(v) Config.ESPTeamCheck = v end })
VisualTab:Toggle({ Title = "box", Value = true, Callback = function(v) Config.ESPBox = v end })
VisualTab:Toggle({ Title = "name", Value = true, Callback = function(v) Config.ESPName = v end })
VisualTab:Toggle({ Title = "health + distance", Value = true, Callback = function(v) Config.ESPHealth = v end })
VisualTab:Toggle({ Title = "tracer", Value = true, Callback = function(v) Config.ESPTracer = v end })

CombatTab:Section({ Title = "aimbot" })
CombatTab:Toggle({ Title = "aimbot", Value = false, Callback = function(v) Config.Aimbot = v end })
CombatTab:Slider({ Title = "fov", Value = { Min = 5, Max = 90, Default = 35 }, Callback = function(v) Config.AimbotFOV = v end })
CombatTab:Slider({ Title = "smooth", Value = { Min = 0.05, Max = 1, Default = 0.15 }, Callback = function(v) Config.AimbotSmooth = v end })
CombatTab:Dropdown({ Title = "aim part", Values = { "Head", "HumanoidRootPart", "UpperTorso", "LowerTorso" }, Value = "Head", Callback = function(v) Config.AimbotPart = v end })

MoveTab:Section({ Title = "speed" })
MoveTab:Toggle({ Title = "speed hack", Value = false, Callback = function(v) Config.SpeedHack = v; applySpeed() end })
MoveTab:Slider({ Title = "walkspeed", Value = { Min = 16, Max = 120, Default = 16 }, Callback = function(v) Config.WalkSpeed = v; applySpeed() end })

MoveTab:Section({ Title = "jump" })
MoveTab:Toggle({ Title = "jump power", Value = false, Callback = function(v) Config.JumpHack = v; applyJump() end })
MoveTab:Slider({ Title = "power", Value = { Min = 50, Max = 250, Default = 50 }, Callback = function(v) Config.JumpPower = v; applyJump() end })

Window:SelectTab(1)

--// pastiin UI gak bocor di PlayerGui biasa
pcall(function()
    local gui = Window.Gui or Window.Root
    if gui and syn and syn.protect_gui then
        syn.protect_gui(gui)
        gui.Parent = game:GetService("CoreGui")
    elseif gui and gethui then
        gui.Parent = gethui()
    end
end)
