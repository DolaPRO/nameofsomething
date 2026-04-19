--[[
    Optimized Aimbot Module (AirHub)
    Original idea by Exunys
    Rewritten for performance, stability, prediction
]]

--// Guard
if not getgenv().AirHub or getgenv().AirHub.Aimbot then return end

--// Services
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer

--// Shortcuts
local Vector2 = Vector2
local Vector3 = Vector3
local Drawing = Drawing
local tick = tick
local next = next
local math_clamp = math.clamp

--// Environment
getgenv().AirHub.Aimbot = {
    Settings = {
        Enabled = false,
        Toggle = false,
        TriggerKey = "MouseButton2",
        LockPart = "Head",

        AliveCheck = true,
        WallCheck = false,

        Smoothness = 0.15, -- 0 = instant
        ThirdPerson = false,
    },

    Prediction = {
        Enabled = false,
        Adaptive = true,
        Amount = 0.13
    },

    FOV = {
        Enabled = true,
        Visible = true,
        Radius = 120,
        Color = Color3.fromRGB(255,255,255),
        LockedColor = Color3.fromRGB(255,80,80),
        Thickness = 1
    },

    Functions = {}
}

local Env = getgenv().AirHub.Aimbot

--// State
local Running = false
local LockedPlayer = nil
local LastScan = 0
local SCAN_RATE = 0.1 -- 10Hz
local Connections = {}

--// FOV Drawing
local FOVCircle = Drawing.new("Circle")
FOVCircle.Filled = false
FOVCircle.NumSides = 64

--// Utilities
local function IsAlive(plr)
    local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
    return hum and hum.Health > 0
end

local function ValidTarget(plr)
    if plr == LocalPlayer then return false end

    -- 1. Automatic Team Check (Prevents aiming at teammates)
    if plr.Team == LocalPlayer.Team then 
        return false 
    end

    -- 2. Dropdown Filter (Only targets teams selected in GUI)
    local selected = _G.SelectedTeams or {}
    if next(selected) ~= nil then
        if not plr.Team or not selected[plr.Team.Name] then
            return false
        end
    end

    -- 3. Alive check
    if Env.Settings.AliveCheck and not IsAlive(plr) then return false end

    -- 4. Check for the specific body part
    return plr.Character and plr.Character:FindFirstChild(Env.Settings.LockPart)
end

local function GetAimPosition(plr)
    local part = plr.Character[Env.Settings.LockPart]
    local pos = part.Position

    if Env.Prediction.Enabled then
        local vel = part.AssemblyLinearVelocity or Vector3.zero
        local pred = Env.Prediction.Amount

        if Env.Prediction.Adaptive then
            pred = math_clamp(vel.Magnitude / 250, 0.05, 0.25)
        end

        pos += vel * pred
    end

    return pos
end

--// Target Scan (THROTTLED)
local function FindTarget()
    local mousePos = UserInputService:GetMouseLocation()
    local bestDist = Env.FOV.Enabled and Env.FOV.Radius or math.huge
    local best = nil

    for _, plr in next, Players:GetPlayers() do
        if not ValidTarget(plr) then continue end

        local pos, onscreen = Camera:WorldToViewportPoint(
            plr.Character[Env.Settings.LockPart].Position
        )
        if not onscreen then continue end

        local dist = (Vector2.new(pos.X, pos.Y) - mousePos).Magnitude
        if dist < bestDist then
            bestDist = dist
            best = plr
        end
    end

    LockedPlayer = best
end

--// Aiming Logic
local function AimAt(dt)
    if not LockedPlayer then return end

    local targetPos = GetAimPosition(LockedPlayer)
    local cf = Camera.CFrame
    local desired = CFrame.new(cf.Position, targetPos)

    if Env.Settings.Smoothness > 0 then
        Camera.CFrame = cf:Lerp(desired, Env.Settings.Smoothness)
    else
        Camera.CFrame = desired
    end
end

--// Main Loop
Connections.Render = RunService.RenderStepped:Connect(function(dt)
    -- FOV
    if Env.FOV.Enabled and Env.Settings.Enabled then
        FOVCircle.Visible = Env.FOV.Visible
        FOVCircle.Position = UserInputService:GetMouseLocation()
        FOVCircle.Radius = Env.FOV.Radius
        FOVCircle.Thickness = Env.FOV.Thickness
        FOVCircle.Color = LockedPlayer and Env.FOV.LockedColor or Env.FOV.Color
    else
        FOVCircle.Visible = false
    end

    if not (Env.Settings.Enabled and Running) then
        LockedPlayer = nil
        return
    end

    local now = tick()
    if now - LastScan > SCAN_RATE then
        LastScan = now
        FindTarget()
    end

    AimAt(dt)
end)

--// Input
Connections.InputBegan = UserInputService.InputBegan:Connect(function(input, gpe)
    if gpe then return end

    if input.UserInputType.Name == Env.Settings.TriggerKey
    or input.KeyCode.Name == Env.Settings.TriggerKey then
        if Env.Settings.Toggle then
            Running = not Running
        else
            Running = true
        end
    end
end)

Connections.InputEnded = UserInputService.InputEnded:Connect(function(input)
    if not Env.Settings.Toggle then
        if input.UserInputType.Name == Env.Settings.TriggerKey
        or input.KeyCode.Name == Env.Settings.TriggerKey then
            Running = false
            LockedPlayer = nil
        end
    end
end)

--// Functions
function Env.Functions:Restart()
    Running = false
    LockedPlayer = nil
end

function Env.Functions:Exit()
    for _, c in pairs(Connections) do
        c:Disconnect()
    end
    FOVCircle:Remove()
    getgenv().AirHub.Aimbot = nil
end
