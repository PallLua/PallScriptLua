--// LANGKAH 1: LOAD WINDUI & CONFIG
local WindUI
local ok, result = pcall(function()
    return loadstring(game:HttpGet("https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua"))()
end)

if ok and result then
    WindUI = result
else
    -- Kalau Delta nge-block loadstring, script berhenti di sini dengan aman
    return game:GetService("StarterGui"):SetCore("SendNotification", {
        Title = "miku", Text = "Gagal load WindUI. Delta lu rewel, baka!", Duration = 5
    })
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local CONFIG = {
    ESP = false,
    Box = true,
    Health = true,
    Bone = true,
    Distance = true,
}
--// LANGKAH 2: DRAWING OBJECTS
if not Drawing then
    return game:GetService("StarterGui"):SetCore("SendNotification", {
        Title = "miku", Text = "Executor gak support Drawing!", Duration = 5
    })
end

local espData = {}

-- Garis-garis buat skeleton (bone)
local SKELETON = {
    {"Head", "UpperTorso"}, {"UpperTorso", "LowerTorso"}, {"LowerTorso", "HumanoidRootPart"},
    {"LeftUpperArm", "UpperTorso"}, {"LeftLowerArm", "LeftUpperArm"}, {"LeftHand", "LeftLowerArm"},
    {"RightUpperArm", "UpperTorso"}, {"RightLowerArm", "RightUpperArm"}, {"RightHand", "RightLowerArm"},
    {"LeftUpperLeg", "LowerTorso"}, {"LeftLowerLeg", "LeftUpperLeg"}, {"LeftFoot", "LeftLowerLeg"},
    {"RightUpperLeg", "LowerTorso"}, {"RightLowerLeg", "RightUpperLeg"}, {"RightFoot", "RightLowerLeg"}
}

local function initESP(plr)
    if espData[plr] then return end
    
    local d = {
        box = Drawing.new("Square"),
        name = Drawing.new("Text"),
        health = Drawing.new("Text"),
        distance = Drawing.new("Text"),
        bones = {}
    }
    
    d.box.Thickness = 1
    d.box.Color = Color3.fromRGB(0, 255, 200)
    d.box.Filled = false
    
    d.name.Size = 14
    d.name.Center = true
    d.name.Outline = true
    d.name.Color = Color3.fromRGB(255, 255, 255)
    
    d.health.Size = 12
    d.health.Center = true
    d.health.Outline = true
    d.health.Color = Color3.fromRGB(255, 80, 80)
    
    d.distance.Size = 12
    d.distance.Center = true
    d.distance.Outline = true
    d.distance.Color = Color3.fromRGB(200, 200, 200)

    for i = 1, #SKELETON do
        local line = Drawing.new("Line")
        line.Thickness = 1
        line.Color = Color3.fromRGB(255, 255, 255)
        line.Visible = false
        table.insert(d.bones, line)
    end
    
    espData[plr] = d
end

for _, p in ipairs(Players:GetPlayers()) do
    if p ~= LocalPlayer then initESP(p) end
end
Players.PlayerAdded:Connect(function(p) if p ~= LocalPlayer then initESP(p) end end)
--// LANGKAH 3: RENDER LOOP ESP
RunService.RenderStepped:Connect(function()
    for plr, d in pairs(espData) do
        local char = plr.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local head = char and char:FindFirstChild("Head")

        if CONFIG.ESP and char and hum and hum.Health > 0 and hrp and head then
            local top, onScreen = Camera:WorldToViewportPoint(head.Position + Vector3.new(0, 0.5, 0))
            local bottom = Camera:WorldToViewportPoint(hrp.Position - Vector3.new(0, 2.5, 0))

            if onScreen then
                -- 1. BOX
                local h = math.abs(top.Y - bottom.Y)
                local w = h * 0.55
                d.box.Size = Vector2.new(w, h)
                d.box.Position = Vector2.new(top.X - w/2, top.Y)
                d.box.Visible = CONFIG.Box

                -- 2. HEALTH & NAME
                d.name.Text = plr.Name
                d.name.Position = Vector2.new(top.X, top.Y - 16)
                d.name.Visible = true
                
                d.health.Text = math.floor(hum.Health) .. " HP"
                d.health.Position = Vector2.new(top.X, bottom.Y + 2)
                d.health.Visible = CONFIG.Health

                -- 3. DISTANCE
                local dist = math.floor((hrp.Position - Camera.CFrame.Position).Magnitude)
                d.distance.Text = dist .. "m"
                d.distance.Position = Vector2.new(top.X, bottom.Y + 16)
                d.distance.Visible = CONFIG.Distance

                -- 4. BONE (SKELETON)
                for i, conn in ipairs(SKELETON) do
                    local p1 = char:FindFirstChild(conn[1])
                    local p2 = char:FindFirstChild(conn[2])
                    local line = d.bones[i]
                    
                    if CONFIG.Bone and p1 and p2 then
                        local sp1, ok1 = Camera:WorldToViewportPoint(p1.Position)
                        local sp2, ok2 = Camera:WorldToViewportPoint(p2.Position)
                        
                        if ok1 and ok2 then
                            line.From = Vector2.new(sp1.X, sp1.Y)
                            line.To = Vector2.new(sp2.X, sp2.Y)
                            line.Visible = true
                        else
                            line.Visible = false
                        end
                    else
                        line.Visible = false
                    end
                end
            else
                -- Kalau di luar layar, sembunyiin semua
                d.box.Visible = false; d.name.Visible = false; d.health.Visible = false; d.distance.Visible = false
                for _, line in ipairs(d.bones) do line.Visible = false end
            end
        else
            d.box.Visible = false; d.name.Visible = false; d.health.Visible = false; d.distance.Visible = false
            for _, line in ipairs(d.bones) do line.Visible = false end
        end
    end
end)
--// LANGKAH 4: WINDUI INTERFACE
local Window = WindUI:CreateWindow({
    Title = "miku • ur esp",
    Folder = "miku_ur_esp",
    Icon = "eye",
    Theme = "Dark",
    OpenButton = {
        Title = "miku ui",
        Enabled = true,
        Draggable = true,
        Scale = 0.5,
        Color = ColorSequence.new(Color3.fromHex("#00FFC8"), Color3.fromHex("#0077FF")),
    },
})

local ESPTab = Window:Tab({ Title = "Visual", Icon = "eye" })
ESPTab:Section({ Title = "ESP Settings" })

ESPTab:Toggle({
    Title = "Enable ESP",
    Desc = "Nyalain semua indera",
    Value = false,
    Callback = function(v) CONFIG.ESP = v end,
})

ESPTab:Toggle({
    Title = "Bounding Box",
    Value = true,
    Callback = function(v) CONFIG.Box = v end,
})

ESPTab:Toggle({
    Title = "Health Text",
    Value = true,
    Callback = function(v) CONFIG.Health = v end,
})

ESPTab:Toggle({
    Title = "Skeleton (Bone)",
    Desc = "Nampilin tulang musuh",
    Value = true,
    Callback = function(v) CONFIG.Bone = v end,
})

ESPTab:Toggle({
    Title = "Distance",
    Desc = "Jarak dalam meter",
    Value = true,
    Callback = function(v) CONFIG.Distance = v end,
})
