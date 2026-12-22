-- MANHUNT STEALTH & TAKEDOWN SYSTEM // #CASPERLAB
-- Built by fall-debug | Mobile & PC Executor Ready

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local CONFIG = {
    MaxRange = 7.5,
    BackAngleThreshold = 0.55,
    Cooldown = 3.0,
    StealthWalkSpeed = 11,
    NormalWalkSpeed = 16
}

local isStealth = false
local isExecuting = false
local lastExecTime = 0
local currentTarget = nil

local guiParent = (gethui and gethui()) or CoreGui
if guiParent:FindFirstChild("CasperManhuntUI") then
    guiParent:FindFirstChild("CasperManhuntUI"):Destroy()
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "CasperManhuntUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = guiParent

local FlashFrame = Instance.new("Frame")
FlashFrame.Size = UDim2.new(1, 0, 1, 0)
FlashFrame.BackgroundColor3 = Color3.fromRGB(160, 0, 25)
FlashFrame.BackgroundTransparency = 1
FlashFrame.BorderSizePixel = 0
FlashFrame.ZIndex = 1
FlashFrame.Parent = ScreenGui

local HudFrame = Instance.new("Frame")
HudFrame.Size = UDim2.new(0, 250, 0, 46)
HudFrame.Position = UDim2.new(0.5, -125, 0, 14)
HudFrame.BackgroundColor3 = Color3.fromRGB(10, 13, 20)
HudFrame.BackgroundTransparency = 0.15
HudFrame.BorderSizePixel = 0
HudFrame.Parent = ScreenGui

local HudCorner = Instance.new("UICorner")
HudCorner.CornerRadius = UDim.new(0, 12)
HudCorner.Parent = HudFrame

local HudStroke = Instance.new("UIStroke")
HudStroke.Color = Color3.fromRGB(0, 255, 136)
HudStroke.Thickness = 1.2
HudStroke.Parent = HudFrame

local StatusLabel = Instance.new("TextLabel")
StatusLabel.Size = UDim2.new(1, -16, 1, 0)
StatusLabel.Position = UDim2.new(0, 8, 0, 0)
StatusLabel.BackgroundTransparency = 1
StatusLabel.Font = Enum.Font.GothamBold
StatusLabel.TextSize = 12
StatusLabel.TextColor3 = Color3.fromRGB(240, 245, 255)
StatusLabel.Text = "MANHUNT CAM // SHADOW: SAFE"
StatusLabel.Parent = HudFrame

local StealthBtn = Instance.new("TextButton")
StealthBtn.Size = UDim2.new(0, 120, 0, 44)
StealthBtn.Position = UDim2.new(0, 24, 1, -140)
StealthBtn.BackgroundColor3 = Color3.fromRGB(14, 18, 28)
StealthBtn.Font = Enum.Font.GothamBlack
StealthBtn.TextSize = 13
StealthBtn.TextColor3 = Color3.fromRGB(0, 255, 136)
StealthBtn.Text = "STEALTH: OFF"
StealthBtn.Parent = ScreenGui

local StealthCorner = Instance.new("UICorner")
StealthCorner.CornerRadius = UDim.new(0, 12)
StealthCorner.Parent = StealthBtn

local StealthStroke = Instance.new("UIStroke")
StealthStroke.Color = Color3.fromRGB(0, 255, 136)
StealthStroke.Thickness = 1.5
StealthStroke.Parent = StealthBtn

local ExecBtn = Instance.new("TextButton")
ExecBtn.Size = UDim2.new(0, 135, 0, 50)
ExecBtn.Position = UDim2.new(1, -160, 1, -145)
ExecBtn.BackgroundColor3 = Color3.fromRGB(220, 20, 60)
ExecBtn.Font = Enum.Font.GothamBlack
ExecBtn.TextSize = 14
ExecBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ExecBtn.Text = "⚡ EXECUTE"
ExecBtn.Visible = false
ExecBtn.Parent = ScreenGui

local ExecCorner = Instance.new("UICorner")
ExecCorner.CornerRadius = UDim.new(0, 14)
ExecCorner.Parent = ExecBtn

local function checkShadowStatus(hrp)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {LocalPlayer.Character}

    local sunDir = Lighting:GetSunDirection()
    local ray = workspace:Raycast(hrp.Position, sunDir * 120, params)
    if ray ~= nil or Lighting.ClockTime >= 18.5 or Lighting.ClockTime <= 5.5 then
        return true
    end
    return false
end

local function findValidBackstabTarget()
    local myChar = LocalPlayer.Character
    local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
    local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
    if not myHrp or not myHum or myHum.Health <= 0 then return nil end

    local closestTarget = nil
    local shortestDist = CONFIG.MaxRange

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            local tHrp = plr.Character:FindFirstChild("HumanoidRootPart")
            local tHum = plr.Character:FindFirstChildOfClass("Humanoid")
            if tHrp and tHum and tHum.Health > 0 then
                local offset = myHrp.Position - tHrp.Position
                local dist = offset.Magnitude
                if dist <= shortestDist then
                    local dirToMe = offset.Unit
                    local targetLook = tHrp.CFrame.LookVector
                    local dot = targetLook:Dot(dirToMe)
                    if dot <= -CONFIG.BackAngleThreshold then
                        shortestDist = dist
                        closestTarget = plr.Character
                    end
                end
            end
        end
    end
    return closestTarget
end

local function performTakedown(targetChar)
    if isExecuting or (tick() - lastExecTime < CONFIG.Cooldown) then return end
    local myChar = LocalPlayer.Character
    local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
    local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
    local tHrp = targetChar and targetChar:FindFirstChild("HumanoidRootPart")
    if not myHrp or not myHum or not tHrp then return end

    isExecuting = true
    lastExecTime = tick()
    ExecBtn.Visible = false

    local behindCFrame = tHrp.CFrame * CFrame.new(0, 0, 2.2)
    myHrp.CFrame = CFrame.lookAt(behindCFrame.Position, tHrp.Position)

    FlashFrame.BackgroundTransparency = 0.45
    TweenService:Create(FlashFrame, TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        BackgroundTransparency = 1
    }):Play()

    local anim = Instance.new("Animation")
    anim.AnimationId = "rbxassetid://522635514"
    local track = myHum:LoadAnimation(anim)
    track:Play()
    track:AdjustSpeed(1.4)

    local oldCamType = Camera.CameraType
    Camera.CameraType = Enum.CameraType.Scriptable
    local startCam = tHrp.CFrame * CFrame.new(4.5, 2.2, -3.5)
    local endCam = tHrp.CFrame * CFrame.new(-3.8, 1.8, 3.8)
    Camera.CFrame = CFrame.lookAt(startCam.Position, tHrp.Position + Vector3.new(0, 1, 0))

    local camTween = TweenService:Create(Camera, TweenInfo.new(0.85, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
        CFrame = CFrame.lookAt(endCam.Position, tHrp.Position + Vector3.new(0, 1, 0))
    })
    camTween:Play()

    task.wait(0.9)
    Camera.CameraType = oldCamType
    isExecuting = false
end

StealthBtn.MouseButton1Click:Connect(function()
    isStealth = not isStealth
    local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    if isStealth then
        StealthBtn.Text = "STEALTH: ON"
        StealthBtn.BackgroundColor3 = Color3.fromRGB(0, 255, 136)
        StealthBtn.TextColor3 = Color3.fromRGB(5, 15, 10)
        if hum then hum.WalkSpeed = CONFIG.StealthWalkSpeed end
    else
        StealthBtn.Text = "STEALTH: OFF"
        StealthBtn.BackgroundColor3 = Color3.fromRGB(14, 18, 28)
        StealthBtn.TextColor3 = Color3.fromRGB(0, 255, 136)
        if hum then hum.WalkSpeed = CONFIG.NormalWalkSpeed end
    end
end)

ExecBtn.MouseButton1Click:Connect(function()
    if currentTarget then
        performTakedown(currentTarget)
    end
end)

RunService.Heartbeat:Connect(function()
    local myChar = LocalPlayer.Character
    local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if not myHrp then return end

    local inShadow = checkShadowStatus(myHrp)
    if inShadow then
        StatusLabel.Text = "MANHUNT // SHADOW: HIDDEN (BLUE)"
        HudStroke.Color = Color3.fromRGB(0, 210, 255)
    else
        StatusLabel.Text = "MANHUNT // SHADOW: EXPOSED"
        HudStroke.Color = Color3.fromRGB(255, 180, 0)
    end

    if not isExecuting then
        currentTarget = findValidBackstabTarget()
        if currentTarget and (tick() - lastExecTime >= CONFIG.Cooldown) then
            ExecBtn.Visible = true
            ExecBtn.Text = "⚡ EXECUTE [" .. currentTarget.Name .. "]"
        else
            ExecBtn.Visible = false
        end
    end
end)
