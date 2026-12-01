-- LSB AIMBOT - Beta 0.0.1 (ESP Fixed Only)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

if PlayerGui:FindFirstChild("LSBAimbotGui") then
    PlayerGui.LSBAimbotGui:Destroy()
end

local DEFAULT_WALK_SPEED = 16
local DEFAULT_JUMP_POWER = 50

local Settings = { 
    Aimbot = false, 
    ESP = false, 
    ESPConfig = {
        Tracer = true,
        Box = true,
        Name = true,
        Distance = true,
        Skeleton = false,
        Health = true
    },
    CheckWall = false, 
    CheckTeam = false, 
    CheckKill = false, 
    MotionBlur = false,
    BlurIntensity = 5,
    SpeedToggle = false,
    JumpToggle = false,
    WalkSpeed = DEFAULT_WALK_SPEED,
    JumpPower = DEFAULT_JUMP_POWER,
    FOVValue = 100, 
    Language = "VN" 
}

local LangData = {
    ["VN"] = { 
        Title = "LSB ULTRALOCK", 
        Aim = "Aimbot", 
        Esp = "Định Vị (ESP)", 
        EspConfigBtn = "Cấu hình ESP",
        EspTracer = "Đường kẻ",
        EspBox = "Khung",
        EspName = "Tên",
        EspDistance = "Khoảng cách",
        EspSkeleton = "Xương",
        EspHealth = "Máu",
        Wall = "Kiểm Tra Tường", 
        Team = "Kiểm Tra Team", 
        Kill = "Kiểm Tra Kill", 
        MotionBlurTxt = "Motion Blur (Beta)",
        BlurSliderTxt = "Cường Độ Blur",
        FovTxt = "FOV", 
        SpeedTxt = "Tốc Độ Chạy",
        JumpTxt = "Cường Độ Nhảy",
        SpeedTgl = "Bật Tốc Độ Chạy",
        JumpTgl = "Bật Nhảy Cao",
        LangBtn = "Ngôn Ngữ: VN"
    },
    ["EN"] = { 
        Title = "LSB ULTRALOCK", 
        Aim = "Aimbot", 
        Esp = "ESP System", 
        EspConfigBtn = "ESP Config",
        EspTracer = "Tracers",
        EspBox = "Box",
        EspName = "Name",
        EspDistance = "Distance",
        EspSkeleton = "Skeleton",
        EspHealth = "Health",
        Wall = "Check Wall", 
        Team = "Check Team", 
        Kill = "Check Kill", 
        MotionBlurTxt = "Motion Blur (Beta)",
        BlurSliderTxt = "Blur Intensity",
        FovTxt = "FOV Radius", 
        SpeedTxt = "WalkSpeed",
        JumpTxt = "JumpPower",
        SpeedTgl = "Enable Speed",
        JumpTgl = "Enable High Jump",
        LangBtn = "Language: EN"
    }
}

local function GetRainbow() return Color3.fromHSV(tick() % 5 / 5, 0.8, 1) end

local BlurEffect = Lighting:FindFirstChild("LSB_Blur") or Instance.new("BlurEffect")
BlurEffect.Name = "LSB_Blur"
BlurEffect.Parent = Lighting
BlurEffect.Enabled = false
BlurEffect.Size = 0

local FOVCircle = Drawing.new("Circle")
FOVCircle.Thickness = 2; FOVCircle.NumSides = 60; FOVCircle.Filled = false; FOVCircle.Transparency = 1; FOVCircle.Visible = false

local function IsVisible(targetPart, targetCharacter)
    if not Settings.CheckWall then return true end
    if not Camera or not targetPart then return false end

    local origin = Camera.CFrame.Position
    local direction = targetPart.Position - origin

    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Exclude
    local filterInstances = {}
    if LocalPlayer.Character then
        table.insert(filterInstances, LocalPlayer.Character)
    end
    if targetCharacter then
        table.insert(filterInstances, targetCharacter)
    end
    rayParams.FilterDescendantsInstances = filterInstances
    rayParams.IgnoreWater = true

    local result = workspace:Raycast(origin, direction, rayParams)
    if not result then
        return true
    end

    -- Bỏ qua các part gần như tàng hình / không cản đạn
    if result.Instance and result.Instance:IsA("BasePart") then
        if result.Instance.Transparency >= 0.9 or not result.Instance.CanCollide then
            return true
        end
    end

    return false
end

local function IsTargetValid(plr)
    if not plr or plr == LocalPlayer then return false end
    local char = plr.Character
    if not char then return false end

    local head = char:FindFirstChild("Head")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not head or not head:IsA("BasePart") or not hum then return false end

    if Settings.CheckTeam and plr.Team and LocalPlayer.Team and plr.Team == LocalPlayer.Team then
        return false
    end

    if Settings.CheckKill then
        if hum.Health <= 0 or hum:GetState() == Enum.HumanoidStateType.Dead then
            return false
        end
    end

    return true
end

local function GetBestTarget(centerScreen)
    local bestTargetPart = nil
    local bestChar = nil
    local shortestDist = Settings.FOVValue

    for _, plr in ipairs(Players:GetPlayers()) do
        if IsTargetValid(plr) then
            local char = plr.Character
            local head = char:FindFirstChild("Head")
            local screenPos = Camera:WorldToViewportPoint(head.Position)

            if screenPos.Z > 0 then
                local screenVec = Vector2.new(screenPos.X, screenPos.Y)
                local mag = (screenVec - centerScreen).Magnitude

                if mag <= shortestDist and IsVisible(head, char) then
                    shortestDist = mag
                    bestTargetPart = head
                    bestChar = char
                end
            end
        end
    end

    return bestTargetPart, bestChar
end

local function IsThirdPersonCam(cam, char)
    local head = char and char:FindFirstChild("Head")
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local anchor = head or root
    if not anchor or not cam then return false end
    return (cam.CFrame.Position - anchor.Position).Magnitude > 2.2
end

local lastCamCF = Camera.CFrame
local VisualUpdaters = {}

RunService.RenderStepped:Connect(function()
    Camera = workspace.CurrentCamera
    if not Camera then return end

    local rainbow = GetRainbow()
    local centerScreen = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)

    FOVCircle.Visible = Settings.Aimbot
    FOVCircle.Color = rainbow
    FOVCircle.Radius = Settings.FOVValue
    FOVCircle.Position = centerScreen

    local myChar = LocalPlayer.Character

    -- Logic Aimbot
    if Settings.Aimbot and Settings.FOVValue > 0 and Camera.CameraType ~= Enum.CameraType.Scriptable then
        local targetHead = GetBestTarget(centerScreen)
        if targetHead then
            local camPos = Camera.CFrame.Position
            local goalCF = CFrame.lookAt(camPos, targetHead.Position)
            local alpha = IsThirdPersonCam(Camera, myChar) and 0.14 or 0.42
            local blendedCF = Camera.CFrame:Lerp(goalCF, alpha)
            Camera.CFrame = CFrame.new(camPos) * blendedCF.Rotation
        end
    end

    -- Logic Speed & Jump
    local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
    if myHum then
        if Settings.SpeedToggle then
            if myHum.WalkSpeed ~= Settings.WalkSpeed then
                myHum.WalkSpeed = Settings.WalkSpeed
            end
        else
            if myHum.WalkSpeed ~= DEFAULT_WALK_SPEED then
                myHum.WalkSpeed = DEFAULT_WALK_SPEED
            end
        end

        if Settings.JumpToggle then
            if not myHum.UseJumpPower then
                myHum.UseJumpPower = true
            end
            if myHum.JumpPower ~= Settings.JumpPower then
                myHum.JumpPower = Settings.JumpPower
            end
        else
            if myHum.UseJumpPower and myHum.JumpPower ~= DEFAULT_JUMP_POWER then
                myHum.JumpPower = DEFAULT_JUMP_POWER
            end
        end
    end

    -- Logic Motion Blur
    if Settings.MotionBlur then
        local camRotDelta = (Camera.CFrame.LookVector - lastCamCF.LookVector).Magnitude
        BlurEffect.Enabled = true
        BlurEffect.Size = math.clamp(camRotDelta * (Settings.BlurIntensity * 12), 0, 56)
    else
        BlurEffect.Enabled = false
        BlurEffect.Size = 0
    end
    lastCamCF = Camera.CFrame

    for _, fn in ipairs(VisualUpdaters) do
        fn(rainbow)
    end
end)

-- Tạo GUI
local ScreenGui2 = Instance.new("ScreenGui", PlayerGui)
ScreenGui2.Name = "LSBAimbotGui"
ScreenGui2.ResetOnSpawn = false
ScreenGui2.DisplayOrder = 1000
ScreenGui2.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local MiniLogo2 = Instance.new("TextButton", ScreenGui2)
MiniLogo2.Size = UDim2.new(0, 54, 0, 54); MiniLogo2.Position = UDim2.new(0.05, 0, 0.1, 0); MiniLogo2.BackgroundColor3 = Color3.fromRGB(0, 0, 0); MiniLogo2.BackgroundTransparency = 0.5; MiniLogo2.Text = "L"; MiniLogo2.Font = Enum.Font.GothamBold; MiniLogo2.TextSize = 24; MiniLogo2.Visible = false; MiniLogo2.ZIndex = 20; Instance.new("UICorner", MiniLogo2).CornerRadius = UDim.new(1, 0)
local MiniStroke2 = Instance.new("UIStroke", MiniLogo2); MiniStroke2.Thickness = 2

local MainFrame2 = Instance.new("Frame", ScreenGui2)
MainFrame2.Size = UDim2.new(0, 550, 0, 450); MainFrame2.Position = UDim2.new(0.5, -275, 0.5, -225); MainFrame2.BackgroundColor3 = Color3.fromRGB(20, 20, 20); MainFrame2.BackgroundTransparency = 0.2; MainFrame2.Active = true; MainFrame2.ZIndex = 10; Instance.new("UICorner", MainFrame2).CornerRadius = UDim.new(0, 15)
local MainStroke2 = Instance.new("UIStroke", MainFrame2); MainStroke2.Thickness = 2
local Grad2 = Instance.new("UIGradient", MainFrame2)
Grad2.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 0)),
    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(0, 255, 0)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 0, 255))
})

local function MakeDraggable(guiObject, isButton)
    local dragging = false
    local dragInput = nil
    local dragStart = nil
    local startPos = nil
    local movedDist = 0
    local suppressClick = false

    guiObject.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragInput = input
            dragStart = input.Position
            startPos = guiObject.Position
            movedDist = 0
            suppressClick = false

            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                    if isButton and movedDist > 6 then
                        suppressClick = true
                        task.delay(0.05, function()
                            suppressClick = false
                        end)
                    end
                end
            end)
        end
    end)

    guiObject.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if dragging and input == dragInput then
            local delta = input.Position - dragStart
            movedDist = math.max(movedDist, delta.Magnitude)
            guiObject.Position = UDim2.new(
                startPos.X.Scale,
                startPos.X.Offset + delta.X,
                startPos.Y.Scale,
                startPos.Y.Offset + delta.Y
            )
        end
    end)

    return function()
        return suppressClick
    end
end

MakeDraggable(MainFrame2, false)
local WasMiniDragged = MakeDraggable(MiniLogo2, true)

local Minus2 = Instance.new("TextButton", MainFrame2)
Minus2.Size = UDim2.new(0, 35, 0, 35); Minus2.Position = UDim2.new(1, -40, 0, 5); Minus2.Text = "-"; Minus2.Font = Enum.Font.GothamBold; Minus2.TextSize = 30; Minus2.BackgroundTransparency = 1; Minus2.TextColor3 = Color3.fromRGB(255, 255, 255)

local Title2 = Instance.new("TextLabel", MainFrame2)
Title2.Size = UDim2.new(0, 135, 0, 40); Title2.Position = UDim2.new(0, 15, 0, 5); Title2.BackgroundTransparency = 1; Title2.Font = Enum.Font.GothamBold; Title2.TextSize = 20; Title2.TextXAlignment = 0

local BetaTag = Instance.new("TextLabel", MainFrame2)
BetaTag.Size = UDim2.new(0, 100, 0, 40); BetaTag.Position = UDim2.new(0, 155, 0, 7); BetaTag.BackgroundTransparency = 1; BetaTag.Font = Enum.Font.GothamMedium; BetaTag.TextSize = 12; BetaTag.TextColor3 = Color3.fromRGB(255, 255, 255); BetaTag.TextTransparency = 0.5; BetaTag.TextXAlignment = 0; BetaTag.Text = "Beta 0.0.1"

local TabButtonHolder = Instance.new("Frame", MainFrame2)
TabButtonHolder.Size = UDim2.new(1, -30, 0, 35); TabButtonHolder.Position = UDim2.new(0, 15, 0, 45); TabButtonHolder.BackgroundTransparency = 1
local TabListLayout = Instance.new("UIListLayout", TabButtonHolder)
TabListLayout.FillDirection = Enum.FillDirection.Horizontal
TabListLayout.Padding = UDim.new(0, 6)

local TabFrames = {}
local TabButtons = {}

local function CreateTab(name)
    local Btn = Instance.new("TextButton", TabButtonHolder)
    Btn.Size = UDim2.new(0.19, 0, 1, 0); Btn.BackgroundColor3 = Color3.fromRGB(35, 35, 35); Btn.Text = name; Btn.TextColor3 = Color3.fromRGB(200, 200, 200); Btn.Font = Enum.Font.GothamBold; Btn.TextSize = 13; Instance.new("UICorner", Btn).CornerRadius = UDim.new(0, 6)
    
    local Container = Instance.new("ScrollingFrame", MainFrame2)
    Container.Size = UDim2.new(1, -30, 1, -95); Container.Position = UDim2.new(0, 15, 0, 85); Container.BackgroundTransparency = 1; Container.ScrollBarThickness = 2; Container.Visible = false
    Container.CanvasSize = UDim2.new(0, 0, 0, 0)
    local Layout = Instance.new("UIListLayout", Container)
    Layout.Padding = UDim.new(0, 10)
    Layout.SortOrder = Enum.SortOrder.LayoutOrder

    Layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        Container.CanvasSize = UDim2.new(0, 0, 0, Layout.AbsoluteContentSize.Y + 15)
    end)
    
    TabFrames[name] = Container
    TabButtons[name] = Btn

    Btn.MouseButton1Click:Connect(function()
        for tName, tFrame in pairs(TabFrames) do
            tFrame.Visible = (tName == name)
            TabButtons[tName].BackgroundColor3 = (tName == name) and Color3.fromRGB(60, 60, 60) or Color3.fromRGB(35, 35, 35)
            TabButtons[tName].TextColor3 = (tName == name) and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(200, 200, 200)
        end
    end)
    return Container
end

local Tab1 = CreateTab("Aimbot")
local Tab2 = CreateTab("Esp")
local Tab3 = CreateTab("Khác")
local Tab4 = CreateTab("Di Chuyển")
local Tab5 = CreateTab("Setting")

TabFrames["Aimbot"].Visible = true
TabButtons["Aimbot"].BackgroundColor3 = Color3.fromRGB(60, 60, 60)
TabButtons["Aimbot"].TextColor3 = Color3.fromRGB(255, 255, 255)

local AimbotNote = Instance.new("TextLabel", Tab1)
AimbotNote.Size = UDim2.new(1, -10, 0, 32)
AimbotNote.BackgroundTransparency = 1
AimbotNote.Font = Enum.Font.GothamMedium
AimbotNote.TextSize = 12
AimbotNote.TextColor3 = Color3.fromRGB(255, 200, 90)
AimbotNote.TextXAlignment = Enum.TextXAlignment.Left
AimbotNote.TextWrapped = true
AimbotNote.Text = "aimbot đang lỗi rất khó fix chỉ hoạt động tốt ở góc nhìn thứ nhất"

local Toggles2 = {}; local FovLabel2; local FovBox2; local DynamicLabels = {}

local function BuildToggleRow(parentFrame, textKey, getter, setter, indent)
    local F = Instance.new("Frame", parentFrame)
    F.Size = UDim2.new(1, indent and -22 or -10, 0, 38)
    F.BackgroundTransparency = 1

    local L = Instance.new("TextLabel", F)
    L.Name = "TextLabel"
    L.Size = UDim2.new(0.7, 0, 1, 0)
    L.Font = Enum.Font.GothamBold
    L.TextColor3 = indent and Color3.fromRGB(220, 220, 220) or Color3.fromRGB(255, 255, 255)
    L.TextSize = indent and 13 or 14
    L.TextXAlignment = 0
    L.BackgroundTransparency = 1

    local S = Instance.new("Frame", F)
    S.Size = UDim2.new(0, 42, 0, 20)
    S.Position = UDim2.new(1, -45, 0.5, -10)
    S.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
    Instance.new("UICorner", S)

    local C = Instance.new("Frame", S)
    C.Size = UDim2.new(0, 16, 0, 16)
    C.Position = getter() and UDim2.new(1, -18, 0.5, -8) or UDim2.new(0, 2, 0.5, -8)
    C.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    Instance.new("UICorner", C)

    local B = Instance.new("TextButton", F)
    B.Size = UDim2.new(1, 0, 1, 0)
    B.BackgroundTransparency = 1
    B.Text = ""

    B.MouseButton1Click:Connect(function()
        local newState = not getter()
        setter(newState)
        TweenService:Create(C, TweenInfo.new(0.2), {
            Position = newState and UDim2.new(1, -18, 0.5, -8) or UDim2.new(0, 2, 0.5, -8)
        }):Play()
    end)

    Toggles2[textKey] = F
    table.insert(VisualUpdaters, function(r)
        S.BackgroundColor3 = getter() and r or Color3.fromRGB(50, 50, 50)
    end)
    return F
end

local function AddToggle(parentFrame, textKey, prop)
    return BuildToggleRow(parentFrame, textKey, function()
        return Settings[prop]
    end, function(val)
        Settings[prop] = val
    end, false)
end

local function AddESPSubToggle(parentFrame, textKey, subProp)
    return BuildToggleRow(parentFrame, textKey, function()
        return Settings.ESPConfig[subProp]
    end, function(val)
        Settings.ESPConfig[subProp] = val
    end, true)
end

local function AddSlider(parentFrame, textKey, max, prop, isFOV)
    local F = Instance.new("Frame", parentFrame); F.Size = UDim2.new(1, -10, 0, 55); F.BackgroundTransparency = 1
    local L = Instance.new("TextLabel", F); L.Size = UDim2.new(1, 0, 0, 20); L.Font = Enum.Font.GothamBold; L.TextColor3 = Color3.fromRGB(255,255,255); L.BackgroundTransparency = 1; L.TextXAlignment = 0
    
    if isFOV then 
        FovLabel2 = L 
    else 
        DynamicLabels[textKey] = {Label = L, Prop = prop}
    end
    
    local Bar = Instance.new("Frame", F); Bar.Size = UDim2.new(1, -70, 0, 8); Bar.Position = UDim2.new(0, 5, 0, 30); Bar.BackgroundColor3 = Color3.fromRGB(80,80,80); Instance.new("UICorner", Bar)
    local Fill = Instance.new("Frame", Bar); Fill.Size = UDim2.new(math.clamp(Settings[prop]/max, 0, 1), 0, 1, 0); Instance.new("UICorner", Fill)
    local Btn = Instance.new("TextButton", Bar); Btn.Size = UDim2.new(1, 0, 1, 0); Btn.BackgroundTransparency = 1; Btn.Text = ""
    
    local Box = Instance.new("TextBox", F)
    Box.Size = UDim2.new(0, 50, 0, 24); Box.Position = UDim2.new(1, -55, 0, 22); Box.BackgroundColor3 = Color3.fromRGB(15, 15, 15); Box.TextColor3 = Color3.fromRGB(255, 255, 255); Box.Font = Enum.Font.GothamBold; Box.TextSize = 12; Box.Text = tostring(Settings[prop]); Instance.new("UICorner", Box).CornerRadius = UDim.new(0, 5)
    local BoxStroke = Instance.new("UIStroke", Box); BoxStroke.Thickness = 1
    if isFOV then FovBox2 = Box end

    Btn.MouseButton1Down:Connect(function() 
        local move = RunService.RenderStepped:Connect(function() 
            local input = UserInputService:GetMouseLocation()
            local pos = math.clamp((input.X - Bar.AbsolutePosition.X) / Bar.AbsoluteSize.X, 0, 1)
            Settings[prop] = math.floor(pos * max)
            Fill.Size = UDim2.new(pos, 0, 1, 0)
            Box.Text = tostring(Settings[prop])
            if not isFOV and LangData[Settings.Language][textKey] then 
                L.Text = LangData[Settings.Language][textKey] .. ": " .. Settings[prop] 
            elseif isFOV and FovLabel2 then
                FovLabel2.Text = LangData[Settings.Language].FovTxt .. ": " .. Settings[prop]
            end
        end) 
        local release
        release = UserInputService.InputEnded:Connect(function(i) 
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then 
                if move then move:Disconnect() end
                if release then release:Disconnect() end
            end 
        end) 
    end)
    
    Box.FocusLost:Connect(function()
        local num = tonumber(Box.Text) or 0
        Settings[prop] = math.clamp(math.floor(num), 0, max)
        Fill.Size = UDim2.new(Settings[prop] / max, 0, 1, 0)
        Box.Text = tostring(Settings[prop])
        if not isFOV and LangData[Settings.Language][textKey] then 
            L.Text = LangData[Settings.Language][textKey] .. ": " .. Settings[prop] 
        elseif isFOV and FovLabel2 then
            FovLabel2.Text = LangData[Settings.Language].FovTxt .. ": " .. Settings[prop]
        end
    end)

    table.insert(VisualUpdaters, function(r)
        Fill.Size = UDim2.new(math.clamp(Settings[prop] / max, 0, 1), 0, 1, 0)
        Fill.BackgroundColor3 = r
        BoxStroke.Color = r
    end)
end

-- TAB 1: AIMBOT
AddToggle(Tab1, "Aim", "Aimbot")
AddSlider(Tab1, "FovTxt", 1000, "FOVValue", true)

-- TAB 2: ESP + CẤU HÌNH ESP
AddToggle(Tab2, "Esp", "ESP")

local EspConfigBtn = Instance.new("TextButton", Tab2)
EspConfigBtn.Size = UDim2.new(1, -10, 0, 36)
EspConfigBtn.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
EspConfigBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
EspConfigBtn.Font = Enum.Font.GothamBold
EspConfigBtn.TextSize = 13
Instance.new("UICorner", EspConfigBtn).CornerRadius = UDim.new(0, 6)
local EspConfigStroke = Instance.new("UIStroke", EspConfigBtn)
EspConfigStroke.Thickness = 1

local EspSubHolder = Instance.new("Frame", Tab2)
EspSubHolder.Name = "ESPSubConfigHolder"
EspSubHolder.Size = UDim2.new(1, -10, 0, 268)
EspSubHolder.BackgroundColor3 = Color3.fromRGB(28, 28, 28)
EspSubHolder.BackgroundTransparency = 0.35
EspSubHolder.Visible = false
Instance.new("UICorner", EspSubHolder).CornerRadius = UDim.new(0, 8)

local EspSubLayout = Instance.new("UIListLayout", EspSubHolder)
EspSubLayout.Padding = UDim.new(0, 4)
EspSubLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right

AddESPSubToggle(EspSubHolder, "EspTracer", "Tracer")
AddESPSubToggle(EspSubHolder, "EspBox", "Box")
AddESPSubToggle(EspSubHolder, "EspName", "Name")
AddESPSubToggle(EspSubHolder, "EspDistance", "Distance")
AddESPSubToggle(EspSubHolder, "EspSkeleton", "Skeleton")
AddESPSubToggle(EspSubHolder, "EspHealth", "Health")

local function RefreshEspConfigButtonText()
    local baseText = LangData[Settings.Language].EspConfigBtn
    EspConfigBtn.Text = (EspSubHolder.Visible and "▾ " or "▸ ") .. baseText
end

EspConfigBtn.MouseButton1Click:Connect(function()
    EspSubHolder.Visible = not EspSubHolder.Visible
    RefreshEspConfigButtonText()
end)

-- TAB 3: KHÁC
AddToggle(Tab3, "Wall", "CheckWall")
AddToggle(Tab3, "Kill", "CheckKill")
AddToggle(Tab3, "Team", "CheckTeam")
AddToggle(Tab3, "MotionBlurTxt", "MotionBlur")

-- TAB 4: DI CHUYỂN
AddToggle(Tab4, "SpeedTgl", "SpeedToggle")
AddToggle(Tab4, "JumpTgl", "JumpToggle")

-- TAB 5: SETTING
local LangBtn2 = Instance.new("TextButton", Tab5)
LangBtn2.Size = UDim2.new(1, -10, 0, 38); LangBtn2.BackgroundColor3 = Color3.fromRGB(35, 35, 35); LangBtn2.TextColor3 = Color3.fromRGB(255, 255, 255); LangBtn2.Font = Enum.Font.GothamBold; LangBtn2.TextSize = 14; Instance.new("UICorner", LangBtn2)

AddSlider(Tab5, "BlurSliderTxt", 10, "BlurIntensity", false)
AddSlider(Tab5, "SpeedTxt", 300, "WalkSpeed", false)
AddSlider(Tab5, "JumpTxt", 500, "JumpPower", false)

local function UpdateUI2()
    local L = LangData[Settings.Language]
    Title2.Text = L.Title
    LangBtn2.Text = L.LangBtn
    RefreshEspConfigButtonText()
    for k, f in pairs(Toggles2) do 
        if f:FindFirstChild("TextLabel") and L[k] then f.TextLabel.Text = L[k] end 
    end
    for k, item in pairs(DynamicLabels) do
        if L[k] then item.Label.Text = L[k] .. ": " .. Settings[item.Prop] end
    end
    if FovLabel2 then 
        FovLabel2.Text = L.FovTxt .. ": " .. Settings.FOVValue 
        if FovBox2 and not FovBox2:IsFocused() then FovBox2.Text = tostring(Settings.FOVValue) end
    end
end

-- Danh sách các cặp khớp vẽ Xương (hỗ trợ R15 & R6)
local SkeletonPairs = {
    {"Head", "UpperTorso"}, {"UpperTorso", "LowerTorso"},
    {"UpperTorso", "LeftUpperArm"}, {"LeftUpperArm", "LeftLowerArm"}, {"LeftLowerArm", "LeftHand"},
    {"UpperTorso", "RightUpperArm"}, {"RightUpperArm", "RightLowerArm"}, {"RightLowerArm", "RightHand"},
    {"LowerTorso", "LeftUpperLeg"}, {"LeftUpperLeg", "LeftLowerLeg"}, {"LeftLowerLeg", "LeftFoot"},
    {"LowerTorso", "RightUpperLeg"}, {"RightUpperLeg", "RightLowerLeg"}, {"RightLowerLeg", "RightFoot"},
    {"Head", "Torso"},
    {"Torso", "Left Arm"},
    {"Torso", "Right Arm"},
    {"Torso", "Left Leg"},
    {"Torso", "Right Leg"}
}

-- Logic ESP System (Fixed)
local function CreateESP2(p)
    if p == LocalPlayer then return end
    if not Drawing or not Drawing.new then return end

    local ok, Line, Box, NameTag, DistTag, HpBg, HpBar, HpText, BoneLines = pcall(function()
        local l = Drawing.new("Line"); l.Thickness = 1.5; l.Visible = false
        local b = Drawing.new("Square"); b.Thickness = 1.5; b.Filled = false; b.Visible = false
        local nt = Drawing.new("Text"); nt.Outline = true; nt.Center = true; nt.Size = 14; nt.Visible = false
        local dt = Drawing.new("Text"); dt.Outline = true; dt.Center = true; dt.Size = 13; dt.Visible = false
        local hbg = Drawing.new("Square"); hbg.Filled = true; hbg.Color = Color3.fromRGB(20, 20, 20); hbg.Transparency = 0.75; hbg.Visible = false
        local hb = Drawing.new("Square"); hb.Filled = true; hb.Visible = false
        local ht = Drawing.new("Text"); ht.Outline = true; ht.Center = false; ht.Size = 12; ht.Visible = false

        local bls = {}
        for _ = 1, #SkeletonPairs do
            local bLine = Drawing.new("Line")
            bLine.Thickness = 1.5
            bLine.Visible = false
            table.insert(bls, bLine)
        end
        return l, b, nt, dt, hbg, hb, ht, bls
    end)

    if not ok or not Line then return end

    local function HideESP()
        pcall(function()
            Line.Visible = false
            Box.Visible = false
            NameTag.Visible = false
            DistTag.Visible = false
            HpBg.Visible = false
            HpBar.Visible = false
            HpText.Visible = false
            for _, bLine in ipairs(BoneLines) do
                bLine.Visible = false
            end
        end)
    end

    local function RemoveESP()
        pcall(function() Line:Remove() end)
        pcall(function() Box:Remove() end)
        pcall(function() NameTag:Remove() end)
        pcall(function() DistTag:Remove() end)
        pcall(function() HpBg:Remove() end)
        pcall(function() HpBar:Remove() end)
        pcall(function() HpText:Remove() end)
        for _, bLine in ipairs(BoneLines) do
            pcall(function() bLine:Remove() end)
        end
    end

    local conn
    conn = RunService.RenderStepped:Connect(function()
        if not p or not p.Parent then
            RemoveESP()
            if conn then conn:Disconnect() end
            return
        end

        local cam = workspace.CurrentCamera
        local char = p.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local head = char and char:FindFirstChild("Head")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")

        if not Settings.ESP or not root or not myRoot or not cam then
            HideESP()
            return
        end

        if Settings.CheckTeam and p.Team and LocalPlayer.Team and p.Team == LocalPlayer.Team then
            HideESP()
            return
        end

        if Settings.CheckKill and hum and (hum.Health <= 0 or hum:GetState() == Enum.HumanoidStateType.Dead) then
            HideESP()
            return
        end

        local topWorld = head and (head.Position + Vector3.new(0, head.Size.Y * 0.65, 0)) or (root.Position + Vector3.new(0, 3, 0))
        local botWorld = root.Position - Vector3.new(0, 3.2, 0)
        local rootPos, onRoot = cam:WorldToViewportPoint(root.Position)
        local topPos, onTop = cam:WorldToViewportPoint(topWorld)
        local botPos, onBot = cam:WorldToViewportPoint(botWorld)

        if not (onRoot or onTop or onBot) or rootPos.Z <= 0 then
            HideESP()
            return
        end

        local r = GetRainbow()
        local cfg = Settings.ESPConfig
        local H = math.clamp(math.abs(botPos.Y - topPos.Y), 10, 1000)
        local W = H / 1.5
        local centerX = rootPos.X
        local boxX = centerX - W / 2
        local boxY = topPos.Y

        if cfg.Tracer then
            Line.Visible = true
            Line.From = Vector2.new(cam.ViewportSize.X / 2, 0)
            Line.To = Vector2.new(centerX, botPos.Y)
            Line.Color = r
        else
            Line.Visible = false
        end

        if cfg.Box then
            Box.Visible = true
            Box.Size = Vector2.new(W, H)
            Box.Position = Vector2.new(boxX, boxY)
            Box.Color = r
        else
            Box.Visible = false
        end

        if cfg.Name then
            NameTag.Visible = true
            NameTag.Text = string.format("%s (@%s)", p.DisplayName, p.Name)
            NameTag.Color = r
            NameTag.Position = Vector2.new(centerX, boxY - 18)
        else
            NameTag.Visible = false
        end

        if cfg.Distance then
            local Dist = math.floor((myRoot.Position - root.Position).Magnitude)
            DistTag.Visible = true
            DistTag.Text = string.format("[%dm]", Dist)
            DistTag.Color = r
            DistTag.Position = Vector2.new(centerX, boxY + H + 4)
        else
            DistTag.Visible = false
        end

        if cfg.Health and hum and hum.MaxHealth > 0 then
            local hpRatio = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
            local hpInt = math.ceil(hum.Health)
            local barW = 4
            local barX = boxX - barW - 4

            HpBg.Visible = true
            HpBg.Size = Vector2.new(barW, H)
            HpBg.Position = Vector2.new(barX, boxY)

            HpBar.Visible = true
            local fillH = math.max(1, H * hpRatio)
            HpBar.Size = Vector2.new(barW, fillH)
            HpBar.Position = Vector2.new(barX, boxY + (H - fillH))
            HpBar.Color = Color3.fromRGB(255, 60, 60):Lerp(Color3.fromRGB(60, 255, 100), hpRatio)

            HpText.Visible = true
            HpText.Text = tostring(hpInt) .. " HP"
            HpText.Color = HpBar.Color
            HpText.Position = Vector2.new(barX - 42, boxY + (H - fillH) - 2)
        else
            HpBg.Visible = false
            HpBar.Visible = false
            HpText.Visible = false
        end

        if cfg.Skeleton then
            for i, pair in ipairs(SkeletonPairs) do
                local bLine = BoneLines[i]
                local partA = char:FindFirstChild(pair[1])
                local partB = char:FindFirstChild(pair[2])
                if partA and partB and partA:IsA("BasePart") and partB:IsA("BasePart") then
                    local pA, onA = cam:WorldToViewportPoint(partA.Position)
                    local pB, onB = cam:WorldToViewportPoint(partB.Position)
                    if onA and onB and pA.Z > 0 and pB.Z > 0 then
                        bLine.Visible = true
                        bLine.From = Vector2.new(pA.X, pA.Y)
                        bLine.To = Vector2.new(pB.X, pB.Y)
                        bLine.Color = r
                    else
                        bLine.Visible = false
                    end
                else
                    bLine.Visible = false
                end
            end
        else
            for _, bLine in ipairs(BoneLines) do
                bLine.Visible = false
            end
        end
    end)
end

LangBtn2.MouseButton1Click:Connect(function() Settings.Language = (Settings.Language == "VN") and "EN" or "VN"; UpdateUI2() end)
Minus2.MouseButton1Click:Connect(function() MainFrame2.Visible = false; MiniLogo2.Visible = true end)
MiniLogo2.MouseButton1Click:Connect(function()
    if WasMiniDragged() then return end
    MainFrame2.Visible = true; MiniLogo2.Visible = false
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if not gameProcessed and input.KeyCode == Enum.KeyCode.Minus then
        local nextState = not MainFrame2.Visible
        MainFrame2.Visible = nextState
        MiniLogo2.Visible = not nextState
    end
end)

for _, p in pairs(Players:GetPlayers()) do CreateESP2(p) end
Players.PlayerAdded:Connect(CreateESP2)
UpdateUI2()

table.insert(VisualUpdaters, function(r)
    MainStroke2.Color = r
    Title2.TextColor3 = r
    MiniStroke2.Color = r
    MiniLogo2.TextColor3 = r
    EspConfigStroke.Color = r
    Grad2.Rotation = (Grad2.Rotation + 1) % 360
end)
