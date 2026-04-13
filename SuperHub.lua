-- [[ Antigravity Super Hub v2 - 高級控制選單 ]] --
-- 功能：拉桿調整(Slider)、自定義按鍵(Keybinds)、UI隱藏、傳送、視覺高亮、座標點、快速垂直移動

local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
local noclipEnabled = false
local wallHighlightEnabled = false
local uiVisible = true

-- 預設按鍵與數值
local toggleKey = Enum.KeyCode.RightShift
local noclipKey = Enum.KeyCode.F
local upKey = Enum.KeyCode.C
local downKey = Enum.KeyCode.V
local verticalMoveDistance = 20

local waypoints = {}
local highlightedParts = {}

-- [[ UI 基礎框架 ]] --
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "EVADE GOD"
if CoreGui:FindFirstChild(ScreenGui.Name) then CoreGui[ScreenGui.Name]:Destroy() end
ScreenGui.Parent = CoreGui

local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0, 480, 0, 380)
MainFrame.Position = UDim2.new(0.5, -240, 0.5, -190)
MainFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Draggable = true
MainFrame.Parent = ScreenGui

local UICorner = Instance.new("UICorner")
UICorner.CornerRadius = UDim.new(0, 12)
UICorner.Parent = MainFrame

-- [[ 側邊導航欄 ]] --
local SideBar = Instance.new("Frame")
SideBar.Size = UDim2.new(0, 120, 1, 0)
SideBar.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
SideBar.BorderSizePixel = 0
SideBar.Parent = MainFrame

local SideCorner = Instance.new("UICorner")
SideCorner.CornerRadius = UDim.new(0, 12)
SideCorner.Parent = SideBar

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, 0, 0, 50)
Title.Text = "EVADE GOD v2"
Title.TextColor3 = Color3.fromRGB(0, 200, 255)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 16
Title.BackgroundTransparency = 1
Title.Parent = SideBar

local TabContainer = Instance.new("Frame")
TabContainer.Size = UDim2.new(1, 0, 1, -60)
TabContainer.Position = UDim2.new(0, 0, 0, 55)
TabContainer.BackgroundTransparency = 1
TabContainer.Parent = SideBar

local TabList = Instance.new("UIListLayout")
TabList.Padding = UDim.new(0, 5)
TabList.HorizontalAlignment = Enum.HorizontalAlignment.Center
TabList.Parent = TabContainer

local ContentFrame = Instance.new("Frame")
ContentFrame.Size = UDim2.new(1, -135, 1, -20)
ContentFrame.Position = UDim2.new(0, 127, 0, 10)
ContentFrame.BackgroundTransparency = 1
ContentFrame.Parent = MainFrame

local Pages = {}

local function CreatePage(name)
    local page = Instance.new("ScrollingFrame")
    page.Size = UDim2.new(1, 0, 1, 0)
    page.BackgroundTransparency = 1
    page.Visible = false
    page.CanvasSize = UDim2.new(0, 0, 0, 0)
    page.ScrollBarThickness = 2
    page.ScrollBarImageColor3 = Color3.fromRGB(80, 80, 80)
    page.Parent = ContentFrame
    
    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 10)
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    layout.Parent = page
    
    Pages[name] = page
    return page
end

local function CreateTab(name, pageName)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0.9, 0, 0, 38)
    btn.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
    btn.Text = name
    btn.TextColor3 = Color3.fromRGB(150, 150, 150)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 13
    btn.Parent = TabContainer
    
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
    
    btn.MouseButton1Click:Connect(function()
        for n, p in pairs(Pages) do p.Visible = (n == pageName) end
        for _, b in pairs(TabContainer:GetChildren()) do 
            if b:IsA("TextButton") then b.TextColor3 = Color3.fromRGB(150, 150, 150) end
        end
        btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    end)
    return btn
end

local LocalPage = CreatePage("Local")
local TPPage = CreatePage("TP")
local VisualPage = CreatePage("Visual")
local WaypointPage = CreatePage("Waypoint")

local t1 = CreateTab("本地屬性", "Local")
CreateTab("玩家列表", "TP")
CreateTab("視覺高亮", "Visual")
CreateTab("座標標記", "Waypoint")

Pages["Local"].Visible = true
t1.TextColor3 = Color3.fromRGB(255, 255, 255)

-- [[ 高級 UI 組件 ]] --

-- 1. 數值拉桿 (Slider)
local function CreateSlider(name, min, max, default, parent, callback)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(0.9, 0, 0, 45)
    frame.BackgroundTransparency = 1
    frame.Parent = parent
    
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 0, 20)
    label.BackgroundTransparency = 1
    label.Text = name .. ": " .. default
    label.TextColor3 = Color3.fromRGB(200, 200, 200)
    label.Font = Enum.Font.GothamBold
    label.TextSize = 12
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = frame
    
    local sliderBg = Instance.new("Frame")
    sliderBg.Size = UDim2.new(1, 0, 0, 6)
    sliderBg.Position = UDim2.new(0, 0, 0, 25)
    sliderBg.BackgroundColor3 = Color3.fromRGB(40, 40, 45)
    sliderBg.BorderSizePixel = 0
    sliderBg.Parent = frame
    Instance.new("UICorner", sliderBg).CornerRadius = UDim.new(1, 0)
    
    local sliderFill = Instance.new("Frame")
    sliderFill.Size = UDim2.new((default - min) / (max - min), 0, 1, 0)
    sliderFill.BackgroundColor3 = Color3.fromRGB(0, 180, 255)
    sliderFill.BorderSizePixel = 0
    sliderFill.Parent = sliderBg
    Instance.new("UICorner", sliderFill).CornerRadius = UDim.new(1, 0)
    
    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 12, 0, 12)
    knob.Position = UDim2.new(1, -6, 0.5, -6)
    knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    knob.BorderSizePixel = 0
    knob.Parent = sliderFill
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)
    
    local dragging = false
    
    local function Update(input)
        local pos = math.clamp((input.Position.X - sliderBg.AbsolutePosition.X) / sliderBg.AbsoluteSize.X, 0, 1)
        sliderFill.Size = UDim2.new(pos, 0, 1, 0)
        local value = math.floor(min + (max - min) * pos)
        label.Text = name .. ": " .. value
        callback(value)
    end
    
    knob.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = true end
    end)
    
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
    end)
    
    UserInputService.InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            Update(input)
        end
    end)
end

-- 2. 按鍵綁定 (Keybind)
local function CreateKeybind(name, default, parent, callback)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(0.9, 0, 0, 35)
    frame.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
    frame.Parent = parent
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 6)
    
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(0.6, 0, 1, 0)
    label.BackgroundTransparency = 1
    label.Text = "  " .. name
    label.TextColor3 = Color3.fromRGB(200, 200, 200)
    label.Font = Enum.Font.Gotham
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = frame
    
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0.35, 0, 0.8, 0)
    btn.Position = UDim2.new(0.6, 0, 0.1, 0)
    btn.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
    btn.Text = default.Name
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.GothamBold
    btn.Parent = frame
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 4)
    
    local waiting = false
    btn.MouseButton1Click:Connect(function()
        waiting = true
        btn.Text = "..."
    end)
    
    UserInputService.InputBegan:Connect(function(input)
        if waiting and input.UserInputType == Enum.UserInputType.Keyboard then
            waiting = false
            btn.Text = input.KeyCode.Name
            callback(input.KeyCode)
        end
    end)
end

-- 3. 開關按鈕 (Toggle)
local function CreateToggle(text, status, parent, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0.9, 0, 0, 35)
    btn.BackgroundColor3 = status and Color3.fromRGB(60, 200, 60) or Color3.fromRGB(200, 60, 60)
    btn.Text = text .. ": " .. (status and "開啟" or "關閉")
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.GothamBold
    btn.Parent = parent
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
    
    btn.MouseButton1Click:Connect(function()
        status = not status
        btn.Text = text .. ": " .. (status and "開啟" or "關閉")
        btn.BackgroundColor3 = status and Color3.fromRGB(60, 200, 60) or Color3.fromRGB(200, 60, 60)
        callback(status)
    end)
    return btn
end

-- [[ 1. 本地屬性具體實作 ]] --

CreateSlider("移動速度", 16, 200, 16, LocalPage, function(v)
    if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid") then
        LocalPlayer.Character.Humanoid.WalkSpeed = v
    end
end)

CreateSlider("跳躍高度", 50, 500, 50, LocalPage, function(v)
    if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid") then
        LocalPlayer.Character.Humanoid.UseJumpPower = true
        LocalPlayer.Character.Humanoid.JumpPower = v
    end
end)

local function Section(text, parent)
    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(0.9, 0, 0, 20)
    l.BackgroundTransparency = 1
    l.Text = "-- " .. text .. " --"
    l.TextColor3 = Color3.fromRGB(100, 100, 100)
    l.Font = Enum.Font.GothamBold
    l.TextSize = 10
    l.Parent = parent
end

Section("快速移動", LocalPage)

CreateSlider("移動距離", 5, 100, 20, LocalPage, function(v)
    verticalMoveDistance = v
end)

CreateKeybind("向上按鍵", upKey, LocalPage, function(key) upKey = key end)
CreateKeybind("向下按鍵", downKey, LocalPage, function(key) downKey = key end)

Section("其餘功能", LocalPage)

CreateKeybind("Noclip 綁定", noclipKey, LocalPage, function(key) noclipKey = key end)
CreateToggle("Noclip 狀態", false, LocalPage, function(s) noclipEnabled = s end)
CreateKeybind("選單開關鍵 (隱藏 UI)", toggleKey, LocalPage, function(key) toggleKey = key end)

-- [[ 2. 玩家傳送列表 ]] --
local SearchBox = Instance.new("TextBox")
SearchBox.Size = UDim2.new(0.95, 0, 0, 32)
SearchBox.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
SearchBox.PlaceholderText = " 搜索玩家..."
SearchBox.Text = ""
SearchBox.TextColor3 = Color3.fromRGB(255, 255, 255)
SearchBox.Font = Enum.Font.Gotham
SearchBox.Parent = TPPage
Instance.new("UICorner", SearchBox).CornerRadius = UDim.new(0, 6)

local TPList = Instance.new("Frame")
TPList.Size = UDim2.new(1, 0, 0, 0)
TPList.BackgroundTransparency = 1
TPList.Parent = TPPage
Instance.new("UIListLayout", TPList).Padding = UDim.new(0, 5)

local function RefreshTPList()
    for _, c in pairs(TPList:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
    local search = SearchBox.Text:lower()
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and (search == "" or p.Name:lower():find(search) or p.DisplayName:lower():find(search)) then
            local pBtn = Instance.new("TextButton")
            pBtn.Size = UDim2.new(0.95, 0, 0, 32)
            pBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 50)
            pBtn.Text = p.DisplayName .. " (@" .. p.Name .. ")"
            pBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
            pBtn.Font = Enum.Font.Gotham
            pBtn.TextSize = 12
            pBtn.Parent = TPList
            Instance.new("UICorner", pBtn).CornerRadius = UDim.new(0, 4)
            pBtn.MouseButton1Click:Connect(function()
                if p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                    LocalPlayer.Character.HumanoidRootPart.CFrame = p.Character.HumanoidRootPart.CFrame * CFrame.new(0, 3, 0)
                    LocalPlayer.Character.HumanoidRootPart.AssemblyLinearVelocity = Vector3.new(0,0,0)
                end
            end)
        end
    end
end
SearchBox:GetPropertyChangedSignal("Text"):Connect(RefreshTPList)
Players.PlayerAdded:Connect(RefreshTPList)
Players.PlayerRemoving:Connect(RefreshTPList)
RefreshTPList()

-- [[ 3. 視覺高亮邏輯 ]] --
local function UpdateVisuals()
    for _, box in pairs(highlightedParts) do if box then box:Destroy() end end
    highlightedParts = {}
    if wallHighlightEnabled then
        for _, obj in pairs(Workspace:GetDescendants()) do
            if obj:IsA("BasePart") and obj.Transparency >= 0.9 and obj.CanCollide and not obj:IsDescendantOf(LocalPlayer.Character) then
                local box = Instance.new("SelectionBox")
                box.Adornee = obj
                box.Color3 = Color3.fromRGB(255, 50, 50)
                box.LineThickness = 0.05
                box.SurfaceTransparency = 0.8
                box.SurfaceColor3 = Color3.fromRGB(255, 50, 50)
                box.Parent = obj
                table.insert(highlightedParts, box)
            end
        end
    end
end

CreateToggle("空氣牆高亮", false, VisualPage, function(s)
    wallHighlightEnabled = s
    UpdateVisuals()
end)

local RefreshVisualBtn = Instance.new("TextButton")
RefreshVisualBtn.Size = UDim2.new(0.9, 0, 0, 35)
RefreshVisualBtn.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
RefreshVisualBtn.Text = "手動刷新掃描"
RefreshVisualBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
RefreshVisualBtn.Font = Enum.Font.GothamBold
RefreshVisualBtn.Parent = VisualPage
Instance.new("UICorner", RefreshVisualBtn).CornerRadius = UDim.new(0, 6)
RefreshVisualBtn.MouseButton1Click:Connect(UpdateVisuals)

-- [[ 4. 座標點管理 ]] --
local WP_Input = Instance.new("TextBox")
WP_Input.Size = UDim2.new(0.95, 0, 0, 32)
WP_Input.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
WP_Input.PlaceholderText = " 存儲點名稱..."
WP_Input.Text = ""
WP_Input.TextColor3 = Color3.fromRGB(255, 255, 255)
WP_Input.Font = Enum.Font.Gotham
WP_Input.Parent = WaypointPage
Instance.new("UICorner", WP_Input).CornerRadius = UDim.new(0, 6)

local SaveWPBtn = Instance.new("TextButton")
SaveWPBtn.Size = UDim2.new(0.95, 0, 0, 35)
SaveWPBtn.BackgroundColor3 = Color3.fromRGB(0, 200, 255)
SaveWPBtn.Text = "標記當前座標"
SaveWPBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
SaveWPBtn.Font = Enum.Font.GothamBold
SaveWPBtn.Parent = WaypointPage
Instance.new("UICorner", SaveWPBtn).CornerRadius = UDim.new(0, 6)

local WPList = Instance.new("Frame")
WPList.Size = UDim2.new(1, 0, 0, 0)
WPList.BackgroundTransparency = 1
WPList.Parent = WaypointPage
Instance.new("UIListLayout", WPList).Padding = UDim.new(0, 5)

local function RefreshWPList()
    for _, c in pairs(WPList:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
    for i, wp in pairs(waypoints) do
        local f = Instance.new("Frame")
        f.Size = UDim2.new(0.95, 0, 0, 35)
        f.BackgroundColor3 = Color3.fromRGB(40, 40, 45)
        f.Parent = WPList
        Instance.new("UICorner", f).CornerRadius = UDim.new(0, 6)
        
        local l = Instance.new("TextLabel")
        l.Size = UDim2.new(0.6, 0, 1, 0)
        l.BackgroundTransparency = 1
        l.Text = "  " .. wp.Name
        l.TextColor3 = Color3.fromRGB(255, 255, 255)
        l.TextXAlignment = Enum.TextXAlignment.Left
        l.Font = Enum.Font.Gotham
        l.Parent = f
        
        local tp = Instance.new("TextButton")
        tp.Text = "TP"
        tp.Size = UDim2.new(0.15, 0, 0.8, 0)
        tp.Position = UDim2.new(0.65, 0, 0.1, 0)
        tp.BackgroundColor3 = Color3.fromRGB(60, 200, 60)
        tp.TextColor3 = Color3.fromRGB(255, 255, 255)
        tp.Parent = f
        Instance.new("UICorner", tp).CornerRadius = UDim.new(0, 4)
        tp.MouseButton1Click:Connect(function()
            if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
                LocalPlayer.Character.HumanoidRootPart.CFrame = wp.Pos
                LocalPlayer.Character.HumanoidRootPart.AssemblyLinearVelocity = Vector3.new(0,0,0)
            end
        end)
        
        local del = Instance.new("TextButton")
        del.Text = "X"
        del.Size = UDim2.new(0.15, 0, 0.8, 0)
        del.Position = UDim2.new(0.82, 0, 0.1, 0)
        del.BackgroundColor3 = Color3.fromRGB(200, 60, 60)
        del.TextColor3 = Color3.fromRGB(255, 255, 255)
        del.Parent = f
        Instance.new("UICorner", del).CornerRadius = UDim.new(0, 4)
        del.MouseButton1Click:Connect(function() 
            table.remove(waypoints, i)
            RefreshWPList()
        end)
    end
end

SaveWPBtn.MouseButton1Click:Connect(function()
    local name = WP_Input.Text ~= "" and WP_Input.Text or ("座標點 " .. (#waypoints + 1))
    if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
        table.insert(waypoints, {Name = name, Pos = LocalPlayer.Character.HumanoidRootPart.CFrame})
        RefreshWPList()
        WP_Input.Text = ""
    end
end)

-- [[ 全局監聽與優化 ]] --

UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    
    -- UI 顯示切換
    if input.KeyCode == toggleKey then
        uiVisible = not uiVisible
        MainFrame.Visible = uiVisible
    end
    
    -- Noclip 按鍵切換
    if input.KeyCode == noclipKey then
        noclipEnabled = not noclipEnabled
    end
    
    -- 快速垂直移動
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if root then
        if input.KeyCode == upKey then
            root.CFrame = root.CFrame * CFrame.new(0, verticalMoveDistance, 0)
            root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
        elseif input.KeyCode == downKey then
            root.CFrame = root.CFrame * CFrame.new(0, -verticalMoveDistance, 0)
            root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
        end
    end
end)

RunService.Stepped:Connect(function()
    if noclipEnabled and LocalPlayer.Character then
        for _, p in pairs(LocalPlayer.Character:GetDescendants()) do
            if p:IsA("BasePart") then p.CanCollide = false end
        end
    end
end)

RunService.RenderStepped:Connect(function()
    LocalPage.CanvasSize = UDim2.new(0, 0, 0, LocalPage.UIListLayout.AbsoluteContentSize.Y + 20)
    TPPage.CanvasSize = UDim2.new(0, 0, 0, TPList.UIListLayout.AbsoluteContentSize.Y + 50)
    WaypointPage.CanvasSize = UDim2.new(0, 0, 0, WPList.UIListLayout.AbsoluteContentSize.Y + 100)
end)

print("EVADE GOD")
