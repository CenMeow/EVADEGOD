-- [[ evade god- 高級控制選單 ]] --
-- 功能：拉桿調整(Slider)、自定義按鍵(Keybinds)、UI隱藏、傳送、視覺高亮、座標點、快速垂直移動

local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
local noclipEnabled = false
local wallHighlightEnabled = false
local autoTPtoWallEnabled = false
local autoCarryEnabled = false
local globalRescueEnabled = false
local autoReviveEnabled = false
local rescueMode = "Carry" 
local autoEvacEnabled = false
local rescueSafetyEnabled = false
local fullbrightEnabled = false
local autoBuyEnabled = false
local targetBuyItem = "Medkit"
local targetBuyQuantity = 1
local rescueDestination = "SafeSpot" 
local rescueRange = 50
local evacDistance = 30
local rescueSafetyDistance = 30
local safeHeightOffset = 20
local uiVisible = true

-- 預設按鍵與數值
local toggleKey = Enum.KeyCode.RightShift
local noclipKey = Enum.KeyCode.F
local upKey = Enum.KeyCode.C
local downKey = Enum.KeyCode.V
local verticalMoveDistance = 20

local waypoints = {}
local highlightedParts = {}
local notificationContainer = nil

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
Title.Text = "EVADE GOD"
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
local AutoPage = CreatePage("Auto")
local ShopPage = CreatePage("Shop")

local t1 = CreateTab("本地屬性", "Local")
CreateTab("玩家列表", "TP")
CreateTab("視覺高亮", "Visual")
CreateTab("座標標記", "Waypoint")
CreateTab("自動化", "Auto")
CreateTab("商店補貨", "Shop")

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
        if input.UserInputType == Enum.UserInputType.MouseButton1 then 
            dragging = true 
            MainFrame.Active = false -- [BUG-FIX] 暫時關閉視窗活性，防止拖拽衝突
        end
    end)
    
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 and dragging then 
            dragging = false 
            MainFrame.Active = true -- [BUG-FIX] 恢復視窗活性
            MainFrame.Draggable = true
        end
    end)
    
    UserInputService.InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            MainFrame.Draggable = false -- [BUG-FIX] 強制鎖定視窗位移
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

-- 4. 通知系統 (Notifications)
local function Notify(title, text, duration)
    if not notificationContainer then
        notificationContainer = Instance.new("Frame")
        notificationContainer.Size = UDim2.new(0, 250, 1, 0)
        notificationContainer.Position = UDim2.new(1, -260, 0, 0)
        notificationContainer.BackgroundTransparency = 1
        notificationContainer.Parent = ScreenGui
        
        local layout = Instance.new("UIListLayout")
        layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
        layout.Padding = UDim.new(0, 10)
        layout.Parent = notificationContainer
        
        local padding = Instance.new("UIPadding")
        padding.PaddingBottom = UDim.new(0, 20)
        padding.Parent = notificationContainer
    end
    
    local card = Instance.new("Frame")
    card.Size = UDim2.new(1, 0, 0, 0)
    card.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
    card.BorderSizePixel = 0
    card.ClipsDescendants = true
    card.Transparency = 1
    card.Parent = notificationContainer
    
    local corner = Instance.new("UICorner", card)
    corner.CornerRadius = UDim.new(0, 8)
    
    local accent = Instance.new("Frame")
    accent.Size = UDim2.new(0, 4, 1, 0)
    accent.BackgroundColor3 = Color3.fromRGB(0, 180, 255)
    accent.BorderSizePixel = 0
    accent.Parent = card
    
    local t = Instance.new("TextLabel")
    t.Size = UDim2.new(1, -15, 0, 20)
    t.Position = UDim2.new(0, 15, 0, 8)
    t.BackgroundTransparency = 1
    t.Text = title
    t.TextColor3 = Color3.fromRGB(0, 180, 255)
    t.Font = Enum.Font.GothamBold
    t.TextSize = 13
    t.TextXAlignment = Enum.TextXAlignment.Left
    t.Parent = card
    
    local desc = Instance.new("TextLabel")
    desc.Size = UDim2.new(1, -15, 0, 30)
    desc.Position = UDim2.new(0, 15, 0, 26)
    desc.BackgroundTransparency = 1
    desc.Text = text
    desc.TextColor3 = Color3.fromRGB(200, 200, 200)
    desc.Font = Enum.Font.Gotham
    desc.TextSize = 11
    desc.TextXAlignment = Enum.TextXAlignment.Left
    desc.TextWrapped = true
    desc.Parent = card
    
    local function TweenPosition(obj, sizeY, transparency, time)
        game:GetService("TweenService"):Create(obj, TweenInfo.new(time, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
            Size = UDim2.new(1, 0, 0, sizeY),
            Transparency = transparency
        }):Play()
    end
    
    TweenPosition(card, 65, 0, 0.5)
    
    task.spawn(function()
        task.wait(duration or 3)
        TweenPosition(card, 0, 1, 0.5)
        task.wait(0.5)
        card:Destroy()
    end)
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
CreateKeybind("ui開關鍵", toggleKey, LocalPage, function(key) toggleKey = key end)

CreateToggle("全圖亮亮 (Fullbright)", false, LocalPage, function(s)
    fullbrightEnabled = s
    if not s then
        -- 恢復默認 (部分場景可能不同，此為一般標準)
        game.Lighting.Brightness = 1
        game.Lighting.ClockTime = 12
        game.Lighting.FogEnd = 1000
        game.Lighting.GlobalShadows = true
        game.Lighting.Ambient = Color3.fromRGB(127, 127, 127)
        game.Lighting.OutdoorAmbient = Color3.fromRGB(127, 127, 127)
    end
end)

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

-- [[ 3. 商店補貨分頁內容 ]] --
Section("自動商店補貨", ShopPage)

CreateToggle("啟用自動補貨", false, ShopPage, function(s)
    autoBuyEnabled = s
end)

-- 物品列表
local shopItems = {
    "Medkit", "Cola", "Radar", "Teleporter", 
    "Stun Grenade", "Barrier", "Landmine"
}

-- 下拉選單 UI
local DropdownContainer = Instance.new("Frame")
DropdownContainer.Size = UDim2.new(0.9, 0, 0, 35)
DropdownContainer.BackgroundColor3 = Color3.fromRGB(45, 45, 50)
DropdownContainer.ClipsDescendants = true
DropdownContainer.Parent = ShopPage
Instance.new("UICorner", DropdownContainer).CornerRadius = UDim.new(0, 6)

local DropdownBtn = Instance.new("TextButton")
DropdownBtn.Size = UDim2.new(1, 0, 0, 35)
DropdownBtn.BackgroundTransparency = 1
DropdownBtn.Text = "目標物品: " .. targetBuyItem .. " ▼"
DropdownBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
DropdownBtn.Font = Enum.Font.GothamBold
DropdownBtn.TextSize = 14
DropdownBtn.Parent = DropdownContainer

local OptionFrame = Instance.new("ScrollingFrame")
OptionFrame.Size = UDim2.new(1, 0, 0, 150)
OptionFrame.Position = UDim2.new(0, 0, 0, 35)
OptionFrame.BackgroundTransparency = 1
OptionFrame.CanvasSize = UDim2.new(0, 0, 0, #shopItems * 30)
OptionFrame.ScrollBarThickness = 2
OptionFrame.Visible = false
OptionFrame.Parent = DropdownContainer

local OptionList = Instance.new("UIListLayout")
OptionList.Parent = OptionFrame

local isDropdownOpen = false
DropdownBtn.MouseButton1Click:Connect(function()
    isDropdownOpen = not isDropdownOpen
    if isDropdownOpen then
        DropdownContainer:TweenSize(UDim2.new(0.9, 0, 0, 185), "Out", "Quart", 0.3, true)
        OptionFrame.Visible = true
        DropdownBtn.Text = "目標物品: " .. targetBuyItem .. " ▲"
    else
        DropdownContainer:TweenSize(UDim2.new(0.9, 0, 0, 35), "Out", "Quart", 0.3, true)
        task.wait(0.3)
        if not isDropdownOpen then OptionFrame.Visible = false end
        DropdownBtn.Text = "目標物品: " .. targetBuyItem .. " ▼"
    end
end)

for _, itemName in pairs(shopItems) do
    local Opt = Instance.new("TextButton")
    Opt.Size = UDim2.new(1, 0, 0, 30)
    Opt.BackgroundTransparency = 1
    Opt.Text = itemName
    Opt.TextColor3 = Color3.fromRGB(200, 200, 200)
    Opt.Font = Enum.Font.Gotham
    Opt.TextSize = 13
    Opt.Parent = OptionFrame
    
    Opt.MouseButton1Click:Connect(function()
        targetBuyItem = itemName
        DropdownBtn.Text = "目標物品: " .. targetBuyItem .. " ▼"
        isDropdownOpen = false
        DropdownContainer:TweenSize(UDim2.new(0.9, 0, 0, 35), "Out", "Quart", 0.3, true)
        task.wait(0.3)
        OptionFrame.Visible = false
    end)
end

CreateSlider("庫存目標數量", 1, 10, 1, ShopPage, function(v)
    targetBuyQuantity = v
end)

Section("庫存狀態", ShopPage)
local InventoryLabel = Instance.new("TextLabel")
InventoryLabel.Size = UDim2.new(0.9, 0, 0, 25)
InventoryLabel.BackgroundTransparency = 1
InventoryLabel.TextColor3 = Color3.fromRGB(0, 200, 255)
InventoryLabel.Font = Enum.Font.Gotham
InventoryLabel.TextSize = 14
InventoryLabel.Text = "當前持有: 掃描中..."
InventoryLabel.Parent = ShopPage

-- 商店自動化迴圈
task.spawn(function()
    while task.wait(3) do
        if autoBuyEnabled then
            local count = 0
            if LocalPlayer.Character then
                for _, item in pairs(LocalPlayer.Backpack:GetChildren()) do
                    if item.Name == targetBuyItem then count = count + 1 end
                end
                for _, item in pairs(LocalPlayer.Character:GetChildren()) do
                    if item.Name == targetBuyItem then count = count + 1 end
                end
            end
            
            InventoryLabel.Text = "當前持有 [" .. targetBuyItem .. "]: " .. count .. " / " .. targetBuyQuantity
            
            if count < targetBuyQuantity then
                local Events = game:GetService("ReplicatedStorage"):FindFirstChild("Events")
                if Events and Events:FindFirstChild("Shop") then
                    Events.Shop:InvokeServer("BuyItem", targetBuyItem)
                    Notify("商店補貨", "偵測到庫存不足，已自動購買: " .. targetBuyItem, 2)
                end
            end
        end
    end
end)

-- [[ 4. 視覺高亮邏輯 ]] --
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

-- [[ 5. 自動化功能實作 ]] --

-- 偵測地圖是否完全載入
local function WaitForMapLoad()
    local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
    local startWait = tick()
    
    local function IsLoadingUIActive()
        -- 模糊搜尋所有關鍵字相關 UI
        local keywords = {"load", "map", "transition"}
        for _, gui in pairs(PlayerGui:GetChildren()) do
            if gui:IsA("ScreenGui") then
                local nameLower = gui.Name:lower()
                for _, kw in pairs(keywords) do
                    if nameLower:find(kw) then
                        -- 檢查 Enabled 或內部的 Frame 是否可見
                        if gui.Enabled then
                            local frame = gui:FindFirstChildOfClass("Frame")
                            if not frame or frame.Visible then
                                return true
                            end
                        end
                    end
                end
            end
        end
        return false
    end

    Notify("加載偵測", "正在監測地圖與角色狀態...", 2)
    
    while tick() - startWait < 30 do -- 最多等待 30 秒保險震盪
        local gameFolder = Workspace:FindFirstChild("Game")
        local mapFolder = gameFolder and gameFolder:FindFirstChild("Map")
        local char = LocalPlayer.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        
        -- 核心判定：如果有地圖零件，且 UI 消失，且角色座標已經穩定（代表已經生成完成）
        if mapFolder and #mapFolder:GetChildren() > 5 and not IsLoadingUIActive() then
            if root and root.Position.Y > -100 then -- 檢查是否不在虛空
                task.wait(2) -- 最後的物理穩定緩衝
                return true
            end
        end
        
        -- 每秒回報進度
        task.wait(1)
    end
    
    Notify("偵測逾時", "已切入強制保險模式，執行傳送", 2)
    return true
end

-- Fullbright 持續刷新迴圈
task.spawn(function()
    while task.wait(0.5) do
        if fullbrightEnabled then
            game.Lighting.Brightness = 2
            game.Lighting.ClockTime = 14
            game.Lighting.FogEnd = 999999
            game.Lighting.GlobalShadows = false
            game.Lighting.Ambient = Color3.fromRGB(255, 255, 255)
            game.Lighting.OutdoorAmbient = Color3.fromRGB(255, 255, 255)
        end
    end
end)

local privatePlatform = nil
local function CreatePrivateSafeZone()
    if privatePlatform and privatePlatform.Parent then return privatePlatform end
    
    privatePlatform = Instance.new("Part")
    privatePlatform.Name = "SafeZone_Private"
    privatePlatform.Size = Vector3.new(100, 1, 100)
    privatePlatform.Position = Vector3.new(0, 2500, 0) -- 絕對高空
    privatePlatform.Anchored = true
    privatePlatform.Transparency = 0.5
    privatePlatform.Color = Color3.fromRGB(0, 255, 255)
    privatePlatform.Parent = Workspace
    
    local decoder = Instance.new("SelectionBox")
    decoder.Adornee = privatePlatform
    decoder.Color3 = Color3.fromRGB(0, 255, 255)
    decoder.Parent = privatePlatform
    
    return privatePlatform
end

-- [NEW] 尋找全圖最高且可站立的官方零件 (隊友可用)
local lastHighestPart = nil
local function FindHighestMapPart()
    local mapFolder = Workspace:FindFirstChild("Game") and Workspace.Game:FindFirstChild("Map")
    if not mapFolder then return nil end
    
    local maxScore = -1
    local bestPart = nil
    
    -- 優先搜尋 InvisParts，若無則搜尋整個 Map
    local searchScope = mapFolder:FindFirstChild("InvisParts") and mapFolder.InvisParts:GetDescendants() or mapFolder:GetDescendants()
    
    for _, obj in pairs(searchScope) do
        if obj:IsA("BasePart") and obj.Transparency >= 0.5 and obj.CanCollide then
            -- 評分比重：水平(50%) > 高度(30%) > 體積(20%)
            local isHorizontal = obj.Size.Y < obj.Size.X and obj.Size.Y < obj.Size.Z
            if not isHorizontal then continue end
            
            local score = (obj.Position.Y * 0.5) + (obj.Size.X * obj.Size.Z * 0.01)
            
            local name = obj.Name:lower()
            if name:find("ceiling") or name:find("roof") or name:find("invisible") then
                score = score + 500
            end
            
            if score > maxScore then
                maxScore = score
                bestPart = obj
            end
        end
    end
    return bestPart
end

local function TPtoAirWall(forcePublic)
    local isCarrying = LocalPlayer.Character and (LocalPlayer.Character:FindFirstChild("Carry") or LocalPlayer.Character:GetAttribute("Carrying"))
    local targetWall = nil
    local targetType = ""
    
    if forcePublic or isCarrying then
        -- 救人中，必須去地圖實體零件，隊友才不會掉下去
        targetWall = FindHighestMapPart()
        targetType = "地圖最高點"
    end
    
    -- 如果沒抓人或是沒找到合適的地圖零件，則使用私人絕對安全區
    if not targetWall then
        targetWall = CreatePrivateSafeZone()
        targetType = "腳本生成平台"
    end
    
    if targetWall and LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
        local root = LocalPlayer.Character.HumanoidRootPart
        -- 確保座標偏移
        local yOffset = (targetWall.Name == "SafeZone_Private") and 5 or (targetWall.Size.Y/2 + 3)
        root.CFrame = targetWall.CFrame * CFrame.new(0, yOffset, 0)
        root.AssemblyLinearVelocity = Vector3.new(0,0,0)
        
        task.spawn(function()
            local oldNoclip = noclipEnabled
            noclipEnabled = true
            task.wait(1.5)
            noclipEnabled = oldNoclip
        end)
        
        if StatusLabel then
            StatusLabel.Text = "目標: " .. targetType
        end
        Notify("TP 成功", "目的地: " .. targetType, 3)
    end
end

CreateToggle("回合結束/換圖自動傳送", false, AutoPage, function(s)
    autoTPtoWallEnabled = s
end)

local ManualTPBtn = Instance.new("TextButton")
ManualTPBtn.Size = UDim2.new(0.9, 0, 0, 35)
ManualTPBtn.BackgroundColor3 = Color3.fromRGB(0, 150, 200)
ManualTPBtn.Text = "立即傳送至最遠/最大空氣牆"
ManualTPBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ManualTPBtn.Font = Enum.Font.GothamBold
ManualTPBtn.Parent = AutoPage
Instance.new("UICorner", ManualTPBtn).CornerRadius = UDim.new(0, 6)
ManualTPBtn.MouseButton1Click:Connect(TPtoAirWall)

CreateSlider("安全高度偏移", 0, 100, 20, AutoPage, function(v)
    safeHeightOffset = v
end)

Section("防nextbot", AutoPage)
CreateToggle("自動回安全區", false, AutoPage, function(s)
    autoEvacEnabled = s
end)

CreateSlider("回安全區距離", 10, 100, 30, AutoPage, function(v)
    evacDistance = v
end)

CreateToggle("安全救援判定", false, AutoPage, function(s)
    rescueSafetyEnabled = s
end)

CreateSlider("隊友威脅偵測半徑", 10, 100, 30, AutoPage, function(v)
    rescueSafetyDistance = v
end)

Section("自動抓人", AutoPage)
CreateToggle("自動抓人", false, AutoPage, function(s)
    autoCarryEnabled = s
end)

CreateToggle("全圖傳送", false, AutoPage, function(s)
    globalRescueEnabled = s
end)

local ModeBtn = Instance.new("TextButton")
ModeBtn.Size = UDim2.new(0.9, 0, 0, 35)
ModeBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 50)
ModeBtn.Text = "救援模式: 搬運回城"
ModeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ModeBtn.Font = Enum.Font.GothamBold
ModeBtn.Parent = AutoPage
Instance.new("UICorner", ModeBtn).CornerRadius = UDim.new(0, 6)
ModeBtn.MouseButton1Click:Connect(function()
    if rescueMode == "Carry" then
        rescueMode = "Instant"
        ModeBtn.Text = "救援模式: 原地復活"
    else
        rescueMode = "Carry"
        ModeBtn.Text = "救援模式: 搬運回城"
    end
end)

CreateToggle("抓取後自動救人", false, AutoPage, function(s)
    autoReviveEnabled = s
end)

local DestBtn = Instance.new("TextButton")
DestBtn.Size = UDim2.new(0.9, 0, 0, 35)
DestBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 50)
DestBtn.Text = "目的地: 空氣牆"
DestBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
DestBtn.Font = Enum.Font.GothamBold
DestBtn.Parent = AutoPage
Instance.new("UICorner", DestBtn).CornerRadius = UDim.new(0, 6)
DestBtn.MouseButton1Click:Connect(function()
    if rescueDestination == "SafeSpot" then
        rescueDestination = "Original"
        DestBtn.Text = "目的地: 原定位置"
    else
        rescueDestination = "SafeSpot"
        DestBtn.Text = "目的地: 空氣牆"
    end
end)

CreateSlider("偵測距離", 10, 300, 50, AutoPage, function(v)
    rescueRange = v
end)

Section("狀態", AutoPage)
StatusLabel = Instance.new("TextLabel")
StatusLabel.Size = UDim2.new(0.9, 0, 0, 20)
StatusLabel.BackgroundTransparency = 1
StatusLabel.Text = "當前狀態: 待機"
StatusLabel.TextColor3 = Color3.fromRGB(150, 150, 150)
StatusLabel.Font = Enum.Font.Gotham
StatusLabel.TextSize = 12
StatusLabel.Parent = AutoPage

-- 偵測邏輯
spawn(function()
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local gameData = ReplicatedStorage:WaitForChild("GameData", 5)
    
    -- 初始檢查：如果已經在遊戲中，立即傳送
    if autoTPtoWallEnabled then
        TPtoAirWall()
    end
    
    if gameData then
        local status = gameData:WaitForChild("RoundStatus", 5)
        if status then
            status.Changed:Connect(function(val)
                StatusLabel.Text = "當前狀態: " .. tostring(val)
                -- 偵測到進入遊戲狀態 (Evade 通常為 "Ingame" 或類似字眼)
                -- 我們在狀態變更為非 Intermission 時觸發
                if val ~= "Intermission" and val ~= "Voting" then
                    Notify("階段 1: 偵測成功", "偵測到回合開始，正在等待地圖載入...", 4)
                    WaitForMapLoad()
                    if autoTPtoWallEnabled then
                        Notify("階段 2: 開始掃描", "正在尋找最安全的空氣牆位置...", 3)
                        TPtoAirWall()
                    end
                end
            end)
        end
    end
    
    -- 監聽換圖後的角色重生
    LocalPlayer.CharacterAdded:Connect(function()
        if autoTPtoWallEnabled then
            Notify("階段 1: 角色重生", "偵測到新地圖或重生，正在等待穩定載入...", 5)
            WaitForMapLoad()
            TPtoAirWall()
        end
    end)
end)

-- [[ 6. 智能監控與救援整合 ]] --
local function GetNearestNextbotDistance(pos)
    local minDist = 999999
    local npcFolder = Workspace:FindFirstChild("NPCs") or Workspace:FindFirstChild("Entities")
    
    if npcFolder then
        for _, npc in pairs(npcFolder:GetChildren()) do
            if npc:IsA("Model") and npc:FindFirstChild("HumanoidRootPart") then
                local dist = (pos - npc.HumanoidRootPart.Position).Magnitude
                if dist < minDist then
                    minDist = dist
                end
            end
        end
    end
    return minDist
end

-- 智能避險監控迴圈
task.spawn(function()
    while task.wait(0.2) do
        if autoEvacEnabled and LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
            -- 如果已經在極高處（安全區），則不觸發避險 TP
            if LocalPlayer.Character.HumanoidRootPart.Position.Y < 500 then 
                local dist = GetNearestNextbotDistance(LocalPlayer.Character.HumanoidRootPart.Position)
                if dist < evacDistance then
                    Notify("緊急避險", "偵測到 Nextbot 靠近！正在緊急撤離至安全區...", 3)
                    TPtoAirWall()
                    task.wait(2) -- 避免瞬間多次触發
                end
            end
        end
    end
end)

local function GetDownedPlayer()
    local nearest = nil
    -- 如果人在安全區 (Y > 1000)，強制使用極大偵測範圍，否則偵測不到地面的人
    local isHigh = (LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") and LocalPlayer.Character.HumanoidRootPart.Position.Y > 1000)
    local minDist = (globalRescueEnabled or isHigh) and 999999 or rescueRange
    
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
            local isDowned = p.Character:GetAttribute("Downed") or p.Character:FindFirstChild("Downed") or p.Character:FindFirstChild("KO")
            if isDowned then
                local dist = (LocalPlayer.Character.HumanoidRootPart.Position - p.Character.HumanoidRootPart.Position).Magnitude
                if dist < minDist then
                    minDist = dist
                    nearest = p
                end
            end
        end
    end
    return nearest
end

task.spawn(function()
    while task.wait(0.5) do
        if autoCarryEnabled and LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
            if not LocalPlayer.Character:FindFirstChild("Carry") and not LocalPlayer.Character:GetAttribute("Carrying") then
                local target = GetDownedPlayer()
                if target then
                    if rescueSafetyEnabled then
                        local threatDist = GetNearestNextbotDistance(target.Character.HumanoidRootPart.Position)
                        if threatDist < rescueSafetyDistance then
                            Notify("救援暫緩", "目標隊友身邊有威脅，等待 Nextbot 離開...", 1)
                            continue
                        end
                    end
                    
                    local originalCFrame = LocalPlayer.Character.HumanoidRootPart.CFrame
                    local Events = game:GetService("ReplicatedStorage"):FindFirstChild("Events")
                    if not Events then continue end
                    
                    if rescueMode == "Carry" then
                        Notify("救援開始", "正在定位並抓取隊友...", 2)
                        -- 強制傳送：只要距離稍遠就執行閃現，確保抓到人
                        local dist = (LocalPlayer.Character.HumanoidRootPart.Position - target.Character.HumanoidRootPart.Position).Magnitude
                        if dist > 10 or globalRescueEnabled then
                            LocalPlayer.Character.HumanoidRootPart.CFrame = target.Character.HumanoidRootPart.CFrame * CFrame.new(0, 3, 0)
                            task.wait(0.1)
                        end
                        
                        local grabRetries = 0
                        repeat
                            Events.Carry:FireServer(target, true)
                            task.wait(0.2)
                            grabRetries = grabRetries + 1
                        until LocalPlayer.Character:FindFirstChild("Carry") or grabRetries > 5
                        
                        if LocalPlayer.Character:FindFirstChild("Carry") then
                            Notify("抓取成功", "已成功抱起隊友，開始轉運...", 2)
                            if rescueDestination == "SafeSpot" then
                                TPtoAirWall(true) -- 強制使用實體零件安全區
                            elseif rescueDestination == "Original" then
                                LocalPlayer.Character.HumanoidRootPart.CFrame = originalCFrame
                            end
                            
                            if autoReviveEnabled then
                                task.wait(0.5)
                                Notify("執行治療", "正在安全處放下隊友並治療", 3)
                                Events.Carry:FireServer(target, false)
                                task.wait(0.2)
                                Events.Revive:FireServer(target)
                            end
                        else
                            Notify("救援超時", "抓取失敗，立即撤離！", 2)
                            TPtoAirWall()
                        end
                    else
                        Notify("原地救援", "正在閃現到隊友旁進行急救...", 2)
                        LocalPlayer.Character.HumanoidRootPart.CFrame = target.Character.HumanoidRootPart.CFrame * CFrame.new(0, 3, 0)
                        
                        local reviveRetries = 0
                        repeat
                            Events.Revive:FireServer(target)
                            task.wait(0.2)
                            reviveRetries = reviveRetries + 1
                            if GetNearestNextbotDistance(LocalPlayer.Character.HumanoidRootPart.Position) < 15 then
                                Notify("緊急中止", "Nextbot 逼近，放棄救援立即撤離！", 2)
                                break
                            end
                        until not target.Character:GetAttribute("Downed") or reviveRetries > 15
                        
                        Notify("救援結束", "急救完成，正在撤離...", 2)
                        TPtoAirWall(false) -- 自己撤離，可回私人平台
                    end
                end
            end
        end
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

-- [BUG-FIX] 強力 Noclip 實作
RunService.Stepped:Connect(function()
    if noclipEnabled and LocalPlayer.Character then
        for _, p in pairs(LocalPlayer.Character:GetDescendants()) do
            if p:IsA("BasePart") then 
                p.CanCollide = false 
            end
        end
    end
end)

-- 增加 Heartbeat 確保在物理模擬後仍然關閉碰撞
RunService.Heartbeat:Connect(function()
    if noclipEnabled and LocalPlayer.Character then
        local hum = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if hum then
            hum:ChangeState(11) -- NoPhysics
        end
        for _, p in pairs(LocalPlayer.Character:GetDescendants()) do
            if p:IsA("BasePart") and p.CanCollide then 
                p.CanCollide = false 
            end
        end
    end
end)

RunService.RenderStepped:Connect(function()
    LocalPage.CanvasSize = UDim2.new(0, 0, 0, LocalPage.UIListLayout.AbsoluteContentSize.Y + 20)
    TPPage.CanvasSize = UDim2.new(0, 0, 0, TPList.UIListLayout.AbsoluteContentSize.Y + 50)
    WaypointPage.CanvasSize = UDim2.new(0, 0, 0, WPList.UIListLayout.AbsoluteContentSize.Y + 100)
    AutoPage.CanvasSize = UDim2.new(0, 0, 0, AutoPage.UIListLayout.AbsoluteContentSize.Y + 20)
end)

print("EVADE GOD")
Notify("載入成功", "EVADE GOD已啟動", 3)
