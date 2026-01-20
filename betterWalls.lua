--[[ 
    WallHack Module (Optimized AirHub)
    Original by Exunys
    Optimized for performance & stability
]]

--// Guards
if not getgenv().AirHub or getgenv().AirHub.WallHack then return end

--// Services
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer

--// Locals
local Drawing = Drawing
local next = next
local tick = tick
local Vector2 = Vector2

--// Environment
getgenv().AirHub.WallHack = {
    Settings = {
        Enabled = false,
        TeamCheck = false,
        AliveCheck = true
    },

    Visuals = {
        ESP = {
            Enabled = false,
            ShowName = true,
            ShowHealth = true,
            ShowDistance = true,
            Color = Color3.fromRGB(255,255,255),
            TextSize = 13
        },

        Boxes = {
            Enabled = false,
            Thickness = 1,
            Color = Color3.fromRGB(255,255,255)
        }
    },

    Functions = {}
}

local Env = getgenv().AirHub.WallHack

--// State
local WrappedPlayers = {}
local Connections = {}
local LastUpdate = 0
local UPDATE_RATE = 0.1 -- 10Hz heavy logic

--// Utilities
local function IsAlive(plr)
    local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
    return hum and hum.Health > 0
end

local function ShouldDraw(plr)
    if plr == LocalPlayer then return false end
    if Env.Settings.TeamCheck and plr.Team == LocalPlayer.Team then return false end
    if Env.Settings.AliveCheck and not IsAlive(plr) then return false end
    return true
end

--// Create ESP wrapper
local function CreateESP(plr)
    local esp = {
        Name = Drawing.new("Text"),
        Box = Drawing.new("Square")
    }

    esp.Name.Center = true
    esp.Name.Outline = true
    esp.Box.Filled = false

    WrappedPlayers[plr] = esp
end

--// Remove ESP
local function RemoveESP(plr)
    local esp = WrappedPlayers[plr]
    if not esp then return end

    for _, d in pairs(esp) do
        d:Remove()
    end

    WrappedPlayers[plr] = nil
end

--// Update ESP (lightweight per-frame)
local function UpdateESP(plr, esp)
    local char = plr.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then
        esp.Name.Visible = false
        esp.Box.Visible = false
        return
    end

    local pos, onscreen = Camera:WorldToViewportPoint(hrp.Position)
    if not onscreen then
        esp.Name.Visible = false
        esp.Box.Visible = false
        return
    end

    local screenPos = Vector2.new(pos.X, pos.Y)

    -- TEXT
    if Env.Visuals.ESP.Enabled then
        esp.Name.Visible = true
        esp.Name.Position = screenPos + Vector2.new(0, -25)
        esp.Name.Size = Env.Visuals.ESP.TextSize
        esp.Name.Color = Env.Visuals.ESP.Color

        local text = plr.Name
        if Env.Visuals.ESP.ShowHealth then
            local hum = char:FindFirstChildOfClass("Humanoid")
            text ..= (" [%d]"):format(hum.Health)
        end
        if Env.Visuals.ESP.ShowDistance then
            local dist = (Camera.CFrame.Position - hrp.Position).Magnitude
            text ..= (" (%.0f)"):format(dist)
        end

        esp.Name.Text = text
    else
        esp.Name.Visible = false
    end

    -- BOX
    if Env.Visuals.Boxes.Enabled then
        esp.Box.Visible = true
        esp.Box.Size = Vector2.new(40, 60)
        esp.Box.Position = screenPos - esp.Box.Size / 2
        esp.Box.Thickness = Env.Visuals.Boxes.Thickness
        esp.Box.Color = Env.Visuals.Boxes.Color
    else
        esp.Box.Visible = false
    end
end

--// Main update loop
Connections.Render = RunService.RenderStepped:Connect(function()
    if not Env.Settings.Enabled then return end

    local now = tick()
    if now - LastUpdate < UPDATE_RATE then return end
    LastUpdate = now

    for _, plr in next, Players:GetPlayers() do
        if not ShouldDraw(plr) then
            RemoveESP(plr)
            continue
        end

        if not WrappedPlayers[plr] then
            CreateESP(plr)
        end

        UpdateESP(plr, WrappedPlayers[plr])
    end
end)

--// Player cleanup
Connections.PlayerRemoving = Players.PlayerRemoving:Connect(RemoveESP)

--// Functions
function Env.Functions:Restart()
    for _, esp in pairs(WrappedPlayers) do
        for _, d in pairs(esp) do d:Remove() end
    end
    table.clear(WrappedPlayers)
end

function Env.Functions:Exit()
    for _, c in pairs(Connections) do c:Disconnect() end
    Env.Functions:Restart()
    getgenv().AirHub.WallHack = nil
end
