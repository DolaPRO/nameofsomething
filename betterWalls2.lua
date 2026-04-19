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
local UPDATE_RATE = 1/30 -- ~30Hz update interval

--// Utilities
local function IsAlive(plr)
    local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
    return hum and hum.Health > 0
end

local function ShouldDraw(plr)
    if plr == LocalPlayer then return false end
    
    -- 1. Alive Check
    if Env.Settings.AliveCheck and not IsAlive(plr) then 
        return false 
    end

    -- 2. Team Check Logic
    if Env.Settings.TeamCheck then
        -- Automatically hide teammates if TeamCheck is enabled
        if plr.Team == LocalPlayer.Team then 
            return false 
        end

        -- If specific teams are selected in the GUI dropdown, filter by those
        local selected = _G.SelectedTeams or {}
        if next(selected) ~= nil then
            if not plr.Team or not selected[plr.Team.Name] then
                return false
            end
        end
    end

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

local function UpdateESP(plr, esp)
    local char = plr.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")

    if not hrp or (Env.Settings.AliveCheck and (not hum or hum.Health <= 0)) then
        esp.Name.Visible = false
        esp.Box.Visible = false
        return
    end

    local pos, onScreen = Camera:WorldToViewportPoint(hrp.Position)
    if not onScreen then
        esp.Name.Visible = false
        esp.Box.Visible = false
        return
    end

    local screenPos = Vector2.new(pos.X, pos.Y)

    --========================
    -- TEXT (FIX DEFINITIVO)
    --========================
    if Env.Visuals.ESP.Enabled then
        local parts = {}

        if Env.Visuals.ESP.ShowName then
            table.insert(parts, plr.Name)
        end

        if Env.Visuals.ESP.ShowHealth and hum then
            table.insert(parts, ("[%d]"):format(math.floor(hum.Health)))
        end

        if Env.Visuals.ESP.ShowDistance then
            local dist = (Camera.CFrame.Position - hrp.Position).Magnitude
            table.insert(parts, ("(%d)"):format(math.floor(dist)))
        end

        if #parts > 0 then
            esp.Name.Text = table.concat(parts, " ")
            esp.Name.Position = screenPos + Vector2.new(0, -30)
            esp.Name.Size = Env.Visuals.ESP.TextSize
            esp.Name.Color = Env.Visuals.ESP.Color
            esp.Name.Visible = true
        else
            esp.Name.Visible = false
        end
    else
        esp.Name.Visible = false
    end

    --========================
    -- BOX
    --========================
    if Env.Visuals.Boxes.Enabled then
        esp.Box.Size = Vector2.new(40, 60)
        esp.Box.Position = screenPos - esp.Box.Size / 2
        esp.Box.Thickness = Env.Visuals.Boxes.Thickness
        esp.Box.Color = Env.Visuals.Boxes.Color
        esp.Box.Visible = true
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
