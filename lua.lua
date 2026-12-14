```lua
--[[
    Dark Hub
    Modelo completo (template) baseado no script Vextom compartilhado no chat.
    Main:
      - Jump   : toggle, keybind, Power
      - Soru   : toggle, keybind, troca instantânea para Melle/Fruit/Gun/Sword
      - Stopper: toggle, keybind
]]

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local LP = Players.LocalPlayer

local env = (getgenv and getgenv()) or _G

if env.DarkHubLoaded and env.DarkHubCleanup then
    pcall(env.DarkHubCleanup)
end

env.DarkHubLoaded = true

-- =========================
-- Config
-- =========================

local Config = {
    Jump = {
        Enabled = false,
        Key = Enum.KeyCode.Space,
        Power = 120,
    },

    Soru = {
        Enabled = false,
        Key = Enum.KeyCode.R,
        Weapon = "Melle",
    },

    Stopper = {
        Enabled = false,
        Key = Enum.KeyCode.G,
    },
}

local WeaponOptions = {
    "Melle",
    "Fruit",
    "Gun",
    "Sword",
}

-- =========================
-- State / cleanup
-- =========================

local connections = {}
local gui = nil
local listeningBind = nil

local function track(conn)
    if conn then
        table.insert(connections, conn)
    end

    return conn
end

local function cleanup()
    for _, conn in ipairs(connections) do
        pcall(function()
            conn:Disconnect()
        end)
    end

    table.clear(connections)

    if gui then
        pcall(function()
            gui:Destroy()
        end)

        gui = nil
    end

    listeningBind = nil
    env.DarkHubLoaded = false
    env.DarkHubCleanup = nil
end

env.DarkHubCleanup = cleanup

-- =========================
-- Helpers
-- =========================

local function getChar()
    return LP.Character
end

local function getHumanoid()
    local char = getChar()

    if not char then
        return nil
    end

    return char:FindFirstChildOfClass("Humanoid")
end

local function getHRP()
    local char = getChar()

    if not char then
        return nil
    end

    return char:FindFirstChild("HumanoidRootPart")
end

local function isTyping()
    return UIS:GetFocusedTextBox() ~= nil
end

local function keyName(keyCode)
    if typeof(keyCode) == "EnumItem" then
        return keyCode.Name
    end

    return "None"
end

local function clamp(n, minV, maxV)
    if n < minV then
        return minV
    end

    if n > maxV then
        return maxV
    end

    return n
end

local function safeText(v, fallback)
    if v == nil then
        return fallback
    end

    local s = tostring(v)

    if s == "" then
        return fallback
    end

    return s
end

-- =========================
-- Weapon swap
-- =========================

local function toolMatchesType(tool, wType)
    if not tool or not tool:IsA("Tool") then
        return false
    end

    local tip = tostring(tool.ToolTip or "")
    local nameLower = string.lower(tool.Name or "")

    if wType == "Melee" or wType == "Melle" then
        return tip == "Melee"
            or string.find(string.lower(tip), "melee", 1, true) ~= nil

    elseif wType == "Fruit" then
        return tip == "Blox Fruit"
            or string.find(string.lower(tip), "blox fruit", 1, true) ~= nil
            or string.find(nameLower, "fruit", 1, true) ~= nil

    elseif wType == "Gun" then
        return tip == "Gun"
            or string.find(string.lower(tip), "gun", 1, true) ~= nil

    elseif wType == "Sword" then
        return tip == "Sword"
            or string.find(string.lower(tip), "sword", 1, true) ~= nil
    end

    return false
end

local function findWeaponType(wType)
    local char = getChar()
    local backpack = LP:FindFirstChild("Backpack")

    if char then
        for _, tool in ipairs(char:GetChildren()) do
            if toolMatchesType(tool, wType) then
                return tool
            end
        end
    end

    if backpack then
        for _, tool in ipairs(backpack:GetChildren()) do
            if toolMatchesType(tool, wType) then
                return tool
            end
        end
    end

    return nil
end

local function equipWeaponType(wType)
    local char = getChar()
    local humanoid = getHumanoid()

    if not char or not humanoid or humanoid.Health <= 0 then
        return nil, false
    end

    local equipped = char:FindFirstChildOfClass("Tool")

    if equipped and toolMatchesType(equipped, wType) then
        return equipped, false
    end

    local backpack = LP:FindFirstChild("Backpack")

    if backpack then
        for _, tool in ipairs(backpack:GetChildren()) do
            if toolMatchesType(tool, wType) then
                pcall(function()
                    humanoid:EquipTool(tool)
                end)

                return tool, true
            end
        end
    end

    local found = findWeaponType(wType)

    if found and found.Parent == backpack then
        pcall(function()
            humanoid:EquipTool(found)
        end)

        return found, true
    end

    return char:FindFirstChildOfClass("Tool"), false
end

-- =========================
-- Actions
-- =========================

local jumpBusy = false

local function doJump()
    if jumpBusy then
        return
    end

    local hrp = getHRP()
    local humanoid = getHumanoid()

    if not hrp or not humanoid or humanoid.Health <= 0 then
        return
    end

    jumpBusy = true

    local power = tonumber(Config.Jump.Power) or 120
    power = clamp(power, 10, 700)

    local oldAttachment = hrp:FindFirstChild("DarkHubJumpAtt")
    local oldVelocity = hrp:FindFirstChild("DarkHubJumpLV")

    if oldVelocity then
        pcall(function()
            oldVelocity:Destroy()
        end)
    end

    if oldAttachment then
        pcall(function()
            oldAttachment:Destroy()
        end)
    end

    local att = Instance.new("Attachment")
    att.Name = "DarkHubJumpAtt"
    att.Parent = hrp

    local lv = Instance.new("LinearVelocity")
    lv.Name = "DarkHubJumpLV"
    lv.Attachment0 = att
    lv.MaxForce = math.huge
    lv.RelativeTo = Enum.ActuatorRelativeTo.World
    lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
    lv.VectorVelocity = Vector3.new(0, power, 0)
    lv.Parent = hrp

    task.delay(0.15, function()
        pcall(function()
            lv:Destroy()
        end)

        pcall(function()
            att:Destroy()
        end)

        jumpBusy = false
    end)
end

local function doSoruSwap()
    local wType = Config.Soru.Weapon or "Melle"
    local valid = false

    for _, v in ipairs(WeaponOptions) do
        if v == wType then
            valid = true
            break
        end
    end

    if not valid then
        wType = "Melle"
    end

    equipWeaponType(wType)
end

local function doStopper()
    local hrp = getHRP()

    if not hrp then
        return
    end

    pcall(function()
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
    end)

    local humanoid = getHumanoid()

    if humanoid then
        pcall(function()
            humanoid:ChangeState(Enum.HumanoidStateType.Running)
        end)
    end
end

-- =========================
-- GUI parent
-- =========================

local function getGuiParent()
    local ok, hui = pcall(function()
        if gethui then
            return gethui()
        end

        return nil
    end)

    if ok and typeof(hui) == "Instance" then
        return hui
    end

    local ok2, cg = pcall(function()
        return game:GetService("CoreGui")
    end)

    if ok2 and typeof(cg) == "Instance" then
        local canUse = pcall(function()
            local t = Instance.new("Folder")
            t.Name = "__DarkHubTest"
            t.Parent = cg
            t:Destroy()
        end)

        if canUse then
            return cg
        end
    end

    return LP:WaitForChild("PlayerGui")
end

local guiParent = getGuiParent()

local oldGui = guiParent:FindFirstChild("DarkHub")

if oldGui then
    pcall(function()
        oldGui:Destroy()
    end)
end

-- =========================
-- Create GUI
-- =========================

gui = Instance.new("ScreenGui")
gui.Name = "DarkHub"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999999
gui.Parent = guiParent

-- =========================
-- Main window
-- =========================

local main = Instance.new("Frame")
main.Name = "Main"
main.Size = UDim2.new(0, 390, 0, 350)
main.Position = UDim2.new(0.5, -195, 0.5, -175)
main.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
main.BorderSizePixel = 0
main.Parent = gui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 12)
mainCorner.Parent = main

local mainStroke = Instance.new("UIStroke")
mainStroke.Color = Color3.fromRGB(48, 48, 58)
mainStroke.Thickness = 1
mainStroke.Transparency = 0.15
mainStroke.Parent = main

-- =========================
-- Header
-- =========================

local header = Instance.new("Frame")
header.Name = "Header"
header.Size = UDim2.new(1, 0, 0, 62)
header.Position = UDim2.new(0, 0, 0, 0)
header.BackgroundColor3 = Color3.fromRGB(22, 22, 28)
header.BorderSizePixel = 0
header.Parent = main

local headerCorner = Instance.new("UICorner")
headerCorner.CornerRadius = UDim.new(0, 12)
headerCorner.Parent = header

local headerFix = Instance.new("Frame")
headerFix.Size = UDim2.new(1, 0, 0, 14)
headerFix.Position = UDim2.new(0, 0, 1, -14)
headerFix.BackgroundColor3 = Color3.fromRGB(22, 22, 28)
headerFix.BorderSizePixel = 0
headerFix.Parent = header

local title = Instance.new("TextLabel")
title.Name = "Title"
title.Size = UDim2.new(1, -120, 0, 24)
title.Position = UDim2.new(0, 16, 0, 6)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.TextSize = 20
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = Color3.fromRGB(240, 240, 245)
title.Text = "Dark Hub"
title.Parent = header

local subtitle = Instance.new("TextLabel")
subtitle.Name = "Subtitle"
subtitle.Size = UDim2.new(1, -120, 0, 16)
subtitle.Position = UDim2.new(0, 16, 0, 30)
subtitle.BackgroundTransparency = 1
subtitle.Font = Enum.Font.Gotham
subtitle.TextSize = 11
subtitle.TextXAlignment = Enum.TextXAlignment.Left
subtitle.TextColor3 = Color3.fromRGB(150, 150, 165)
subtitle.Text = "Main  |  Jump  |  Soru  |  Stopper"
subtitle.Parent = header

local closeBtn = Instance.new("TextButton")
closeBtn.Name = "Close"
closeBtn.Size = UDim2.new(0, 30, 0, 30)
closeBtn.Position = UDim2.new(1, -40, 0, 11)
closeBtn.BackgroundColor3 = Color3.fromRGB(170, 55, 55)
closeBtn.BorderSizePixel = 0
closeBtn.AutoButtonColor = true
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 14
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.Text = "X"
closeBtn.Parent = header

local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 8)
closeCorner.Parent = closeBtn

local miniBtn = Instance.new("TextButton")
miniBtn.Name = "Minimize"
miniBtn.Size = UDim2.new(0, 30, 0, 30)
miniBtn.Position = UDim2.new(1, -76, 0, 11)
miniBtn.BackgroundColor3 = Color3.fromRGB(65, 65, 78)
miniBtn.BorderSizePixel = 0
miniBtn.AutoButtonColor = true
miniBtn.Font = Enum.Font.GothamBold
miniBtn.TextSize = 16
miniBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
miniBtn.Text = "-"
miniBtn.Parent = header

local miniCorner = Instance.new("UICorner")
miniCorner.CornerRadius = UDim.new(0, 8)
miniCorner.Parent = miniBtn

-- =========================
-- Content
-- =========================

local content = Instance.new("ScrollingFrame")
content.Name = "Content"
content.Size = UDim2.new(1, -20, 1, -74)
content.Position = UDim2.new(0, 10, 0, 69)
content.BackgroundTransparency = 1
content.BorderSizePixel = 0
content.CanvasSize = UDim2.new(0, 0, 0, 0)
content.ScrollBarThickness = 4
content.ScrollBarImageColor3 = Color3.fromRGB(90, 90, 105)
content.Parent = main

local contentLayout = Instance.new("UIListLayout")
contentLayout.Padding = UDim.new(0, 8)
contentLayout.SortOrder = Enum.SortOrder.LayoutOrder
contentLayout.Parent = content

local contentPadding = Instance.new("UIPadding")
contentPadding.PaddingTop = UDim.new(0, 2)
contentPadding.PaddingBottom = UDim.new(0, 8)
contentPadding.PaddingLeft = UDim.new(0, 2)
contentPadding.PaddingRight = UDim.new(0, 2)
contentPadding.Parent = content

track(contentLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    content.CanvasSize = UDim2.new(
        0,
        0,
        0,
        contentLayout.AbsoluteContentSize.Y + 12
    )
end))

-- =========================
-- UI Helpers
-- =========================

local function createSectionTitle(text)
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 0, 22)
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.GothamBold
    label.TextSize = 13
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextColor3 = Color3.fromRGB(195, 195, 210)
    label.Text = text
    label.LayoutOrder = 1
    label.Parent = content

    return label
end

local function createDivider()
    local divider = Instance.new("Frame")
    divider.Size = UDim2.new(1, 0, 0, 1)
    divider.BackgroundColor3 = Color3.fromRGB(42, 42, 52)
    divider.BorderSizePixel = 0
    divider.LayoutOrder = 2
    divider.Parent = content

    return divider
end

local function createRow(height)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, height or 46)
    row.BackgroundColor3 = Color3.fromRGB(25, 25, 31)
    row.BorderSizePixel = 0
    row.LayoutOrder = 3
    row.Parent = content

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = row

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(44, 44, 55)
    stroke.Thickness = 1
    stroke.Transparency = 0.25
    stroke.Parent = row

    return row
end

local function createLabel(parent, text, size, position)
    local label = Instance.new("TextLabel")
    label.Size = size
    label.Position = position
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.GothamMedium
    label.TextSize = 13
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextColor3 = Color3.fromRGB(230, 230, 238)
    label.Text = text
    label.Parent = parent

    return label
end

local function createSmallLabel(parent, text, position)
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(0, 155, 0, 16)
    label.Position = position
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.Gotham
    label.TextSize = 10
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextColor3 = Color3.fromRGB(130, 130, 145)
    label.Text = text
    label.Parent = parent

    return label
end

local function createToggle(parent, enabled)
    local button = Instance.new("TextButton")
    button.Size = UDim2.new(0, 72, 0, 30)
    button.Position = UDim2.new(1, -84, 0.5, -15)
    button.BackgroundColor3 = enabled
        and Color3.fromRGB(65, 150, 95)
        or Color3.fromRGB(55, 55, 67)
    button.BorderSizePixel = 0
    button.AutoButtonColor = false
    button.Font = Enum.Font.GothamBold
    button.TextSize = 11
    button.TextColor3 = Color3.fromRGB(255, 255, 255)
    button.Text = enabled and "ON" or "OFF"
    button.Parent = parent

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = button

    return button
end

local function setToggleVisual(button, state)
    local targetColor = state
        and Color3.fromRGB(65, 150, 95)
        or Color3.fromRGB(55, 55, 67)

    TweenService:Create(
        button,
        TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        {
            BackgroundColor3 = targetColor,
        }
    ):Play()

    button.Text = state and "ON" or "OFF"
end

local function createKeyButton(parent, currentKey, position)
    local button = Instance.new("TextButton")
    button.Size = UDim2.new(0, 90, 0, 28)
    button.Position = position
    button.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
    button.BorderSizePixel = 0
    button.AutoButtonColor = false
    button.Font = Enum.Font.GothamMedium
    button.TextSize = 11
    button.TextColor3 = Color3.fromRGB(230, 230, 238)
    button.Text = keyName(currentKey)
    button.Parent = parent

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 7)
    corner.Parent = button

    return button
end

local function createSlider(parent, currentValue, minValue, maxValue)
    local holder = Instance.new("Frame")
    holder.Size = UDim2.new(0, 150, 0, 28)
    holder.Position = UDim2.new(1, -164, 0.5, -14)
    holder.BackgroundTransparency = 1
    holder.Parent = parent

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1, 0, 0, 5)
    bar.Position = UDim2.new(0, 0, 0.5, -2)
    bar.BackgroundColor3 = Color3.fromRGB(52, 52, 63)
    bar.BorderSizePixel = 0
    bar.Parent = holder

    local barCorner = Instance.new("UICorner")
    barCorner.CornerRadius = UDim.new(1, 0)
    barCorner.Parent = bar

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(
        (currentValue - minValue) / (maxValue - minValue),
        0,
        1,
        0
    )
    fill.BackgroundColor3 = Color3.fromRGB(100, 115, 220)
    fill.BorderSizePixel = 0
    fill.Parent = bar

    local fillCorner = Instance.new("UICorner")
    fillCorner.CornerRadius = UDim.new(1, 0)
    fillCorner.Parent = fill

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 14, 0, 14)
    knob.AnchorPoint = Vector2.new(0.5, 0.5)
    knob.Position = UDim2.new(
        (currentValue - minValue) / (maxValue - minValue),
        0,
        0.5,
        0
    )
    knob.BackgroundColor3 = Color3.fromRGB(235, 235, 245)
    knob.BorderSizePixel = 0
    knob.Parent = bar

    local knobCorner = Instance.new("UICorner")
    knobCorner.CornerRadius = UDim.new(1, 0)
    knobCorner.Parent = knob

    local dragging = false

    local function setFromX(x)
        local relative = (x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X
        relative = math.clamp(relative, 0, 1)

        local value = minValue + ((maxValue - minValue) * relative)
        value = math.floor(value + 0.5)

        fill.Size = UDim2.new(relative, 0, 1, 0)
        knob.Position = UDim2.new(relative, 0, 0.5, 0)

        return value
    end

    track(bar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then

            dragging = true

            local value = setFromX(input.Position.X)
            Config.Jump.Power = value
        end
    end))

    track(UIS.InputChanged:Connect(function(input)
        if not dragging then
            return
        end

        if input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch then

            local value = setFromX(input.Position.X)
            Config.Jump.Power = value
        end
    end))

    track(UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then

            dragging = false
        end
    end))

    return holder
end

-- =========================
-- Sections
-- =========================

createSectionTitle("MAIN")
createDivider()

-- =========================
-- Jump row
-- =========================

local jumpRow = createRow(78)

createLabel(
    jumpRow,
    "Jump",
    UDim2.new(0, 150, 0, 20),
    UDim2.new(0, 12, 0, 8)
)

createSmallLabel(
    jumpRow,
    "Client-side jump modification",
    UDim2.new(0, 12, 0, 33)
)

local jumpToggle = createToggle(
    jumpRow,
    Config.Jump.Enabled
)

track(jumpToggle.MouseButton1Click:Connect(function()
    Config.Jump.Enabled = not Config.Jump.Enabled
    setToggleVisual(jumpToggle, Config.Jump.Enabled)
end))

local jumpKeyBtn = createKeyButton(
    jumpRow,
    Config.Jump.Key,
    UDim2.new(1, -180, 0, 9)
)

track(jumpKeyBtn.MouseButton1Click:Connect(function()
    if listeningBind then
        return
    end

    listeningBind = "Jump"
    jumpKeyBtn.Text = "Press key..."

    local connection
    connection = UIS.InputBegan:Connect(function(input, gameProcessed)
        if gameProcessed then
            return
        end

        if input.UserInputType ~= Enum.UserInputType.Keyboard then
            return
        end

        if input.KeyCode == Enum.KeyCode.Unknown then
            return
        end

        Config.Jump.Key = input.KeyCode
        jumpKeyBtn.Text = keyName(Config.Jump.Key)
        listeningBind = nil

        pcall(function()
            connection:Disconnect()
        end)
    end)

    table.insert(connections, connection)
end))

local jumpPowerSlider = createSlider(
    jumpRow,
    Config.Jump.Power,
    10,
    700
)

-- =========================
-- Soru row
-- =========================

local soruRow = createRow(106)

createLabel(
    soruRow,
    "Soru",
    UDim2.new(0, 150, 0, 20),
    UDim2.new(0, 12, 0, 8)
)

createSmallLabel(
    soruRow,
    "Instant weapon switching",
    UDim2.new(0, 12, 0, 31)
)

local soruToggle = createToggle(
    soruRow,
    Config.Soru.Enabled
)

track(soruToggle.MouseButton1Click:Connect(function()
    Config.Soru.Enabled = not Config.Soru.Enabled
    setToggleVisual(soruToggle, Config.Soru.Enabled)
end))

local soruKeyBtn = createKeyButton(
    soruRow,
    Config.Soru.Key,
    UDim2.new(1, -180, 0, 9)
)

track(soruKeyBtn.MouseButton1Click:Connect(function()
    if listeningBind then
        return
    end

    listeningBind = "Soru"
    soruKeyBtn.Text = "Press key..."

    local connection
    connection = UIS.InputBegan:Connect(function(input, gameProcessed)
        if gameProcessed then
            return
        end

        if input.UserInputType ~= Enum.UserInputType.Keyboard then
            return
        end

        if input.KeyCode == Enum.KeyCode.Unknown then
            return
        end

        Config.Soru.Key = input.KeyCode
        soruKeyBtn.Text = keyName(Config.Soru.Key)
        listeningBind = nil

        pcall(function()
            connection:Disconnect()
        end)
    end)

    table.insert(connections, connection)
end))

local weaponButton = Instance.new("TextButton")
weaponButton.Size = UDim2.new(0, 150, 0, 28)
weaponButton.Position = UDim2.new(0, 12, 0, 61)
weaponButton.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
weaponButton.BorderSizePixel = 0
weaponButton.AutoButtonColor = false
weaponButton.Font = Enum.Font.GothamMedium
weaponButton.TextSize = 11
weaponButton.TextColor3 = Color3.fromRGB(230, 230, 238)
weaponButton.Text = "Weapon: " .. Config.Soru.Weapon
weaponButton.Parent = soruRow

local weaponCorner = Instance.new("UICorner")
weaponCorner.CornerRadius = UDim.new(0, 7)
weaponCorner.Parent = weaponButton

local weaponArrow = Instance.new("TextLabel")
weaponArrow.Size = UDim2.new(0, 20, 1, 0)
weaponArrow.Position = UDim2.new(1, -24, 0, 0)
weaponArrow.BackgroundTransparency = 1
weaponArrow.Font = Enum.Font.GothamBold
weaponArrow.TextSize = 12
weaponArrow.TextColor3 = Color3.fromRGB(160, 160, 175)
weaponArrow.Text = "▼"
weaponArrow.Parent = weaponButton

local weaponDropdown = Instance.new("Frame")
weaponDropdown.Size = UDim2.new(0, 150, 0, 0)
weaponDropdown.Position = UDim2.new(0, 12, 0, 91)
weaponDropdown.BackgroundColor3 = Color3.fromRGB(35, 35, 43)
weaponDropdown.BorderSizePixel = 0
weaponDropdown.Visible = false
weaponDropdown.ClipsDescendants = true
weaponDropdown.ZIndex = 50
weaponDropdown.Parent = soruRow

local weaponDropdownCorner = Instance.new("UICorner")
weaponDropdownCorner.CornerRadius = UDim.new(0, 7)
weaponDropdownCorner.Parent = weaponDropdown

local weaponList = Instance.new("UIListLayout")
weaponList.SortOrder = Enum.SortOrder.LayoutOrder
weaponList.Padding = UDim.new(0, 2)
weaponList.Parent = weaponDropdown

for index, option in ipairs(WeaponOptions) do
    local optionButton = Instance.new("TextButton")
    optionButton.Size = UDim2.new(1, -6, 0, 25)
    optionButton.Position = UDim2.new(0, 3, 0, 0)
    optionButton.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
    optionButton.BorderSizePixel = 0
    optionButton.AutoButtonColor = false
    optionButton.Font = Enum.Font.Gotham
    optionButton.TextSize = 11
    optionButton.TextColor3 = Color3.fromRGB(225, 225, 235)
    optionButton.Text = option
    optionButton.LayoutOrder = index
    optionButton.ZIndex = 51
    optionButton.Parent = weaponDropdown

    local optionCorner = Instance.new("UICorner")
    optionCorner.CornerRadius = UDim.new(0, 5)
    optionCorner.Parent = optionButton

    track(optionButton.MouseButton1Click:Connect(function()
        Config.Soru.Weapon = option
        weaponButton.Text = "Weapon: " .. Config.Soru.Weapon
        weaponDropdown.Visible = false

        TweenService:Create(
            weaponDropdown,
            TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            {
                Size = UDim2.new(0, 150, 0, 0)
            }
        ):Play()
    end))

    track(optionButton.MouseEnter:Connect(function()
        TweenService:Create(
            optionButton,
            TweenInfo.new(0.08),
            {
                BackgroundColor3 = Color3.fromRGB(60, 60, 72)
            }
        ):Play()
    end))

    track(optionButton.MouseLeave:Connect(function()
        TweenService:Create(
            optionButton,
            TweenInfo.new(0.08),
            {
                BackgroundColor3 = Color3.fromRGB(45, 45, 55)
            }
        ):Play()
    end))
end

track(weaponButton.MouseButton1Click:Connect(function()
    weaponDropdown.Visible = not weaponDropdown.Visible

    local targetHeight = weaponDropdown.Visible
        and (#WeaponOptions * 27)
        or 0

    TweenService:Create(
        weaponDropdown,
        TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        {
            Size = UDim2.new(0, 150, 0, targetHeight)
        }
    ):Play()
end))

-- =========================
-- Stopper row
-- =========================

local stopperRow = createRow(78)

createLabel(
    stopperRow,
    "Stopper",
    UDim2.new(0, 150, 0, 20),
    UDim2.new(0, 12, 0, 8)
)

createSmallLabel(
    stopperRow,
    "Stops current movement",
    UDim2.new(0, 12, 0, 33)
)

local stopperToggle = createToggle(
    stopperRow,
    Config.Stopper.Enabled
)

track(stopperToggle.MouseButton1Click:Connect(function()
    Config.Stopper.Enabled = not Config.Stopper.Enabled
    setToggleVisual(stopperToggle, Config.Stopper.Enabled)
end))

local stopperKeyBtn = createKeyButton(
    stopperRow,
    Config.Stopper.Key,
    UDim2.new(1, -180, 0, 9)
)

track(stopperKeyBtn.MouseButton1Click:Connect(function()
    if listeningBind then
        return
    end

    listeningBind = "Stopper"
    stopperKeyBtn.Text = "Press key..."

    local connection
    connection = UIS.InputBegan:Connect(function(input, gameProcessed)
        if gameProcessed then
            return
        end

        if input.UserInputType ~= Enum.UserInputType.Keyboard then
            return
        end

        if input.KeyCode == Enum.KeyCode.Unknown then
            return
        end

        Config.Stopper.Key = input.KeyCode
        stopperKeyBtn.Text = keyName(Config.Stopper.Key)
        listeningBind = nil

        pcall(function()
            connection:Disconnect()
        end)
    end)

    table.insert(connections, connection)
end))

-- =========================
-- Info row
-- =========================

local infoRow = createRow(70)

createLabel(
    infoRow,
    "Controls",
    UDim2.new(1, -24, 0, 18),
    UDim2.new(0, 12, 0, 8)
)

local infoText = Instance.new("TextLabel")
infoText.Size = UDim2.new(1, -24, 0, 34)
infoText.Position = UDim2.new(0, 12, 0, 28)
infoText.BackgroundTransparency = 1
infoText.Font = Enum.Font.Gotham
infoText.TextSize = 10
infoText.TextWrapped = true
infoText.TextXAlignment = Enum.TextXAlignment.Left
infoText.TextYAlignment = Enum.TextYAlignment.Top
infoText.TextColor3 = Color3.fromRGB(135, 135, 150)
infoText.Text = "Press the configured keys while the features are enabled."
infoText.Parent = infoRow

-- =========================
-- Window dragging
-- =========================

local draggingWindow = false
local dragStart = nil
local startPosition = nil

track(header.InputBegan:Connect(function(input)
    if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
        return
    end

    if input.Position.X > header.AbsolutePosition.X + header.AbsoluteSize.X - 90 then
        return
    end

    draggingWindow = true
    dragStart = input.Position
    startPosition = main.Position
end))

track(UIS.InputChanged:Connect(function(input)
    if not draggingWindow then
        return
    end

    if input.UserInputType ~= Enum.UserInputType.MouseMovement then
        return
    end

    local delta = input.Position - dragStart

    main.Position = UDim2.new(
        startPosition.X.Scale,
        startPosition.X.Offset + delta.X,
        startPosition.Y.Scale,
        startPosition.Y.Offset + delta.Y
    )
end))

track(UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        draggingWindow = false
    end
end))

-- =========================
-- Minimize
-- =========================

local minimized = false
local expandedSize = main.Size

track(miniBtn.MouseButton1Click:Connect(function()
    minimized = not minimized

    if minimized then
        miniBtn.Text = "+"
        expandedSize = main.Size

        TweenService:Create(
            main,
            TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            {
                Size = UDim2.new(
                    expandedSize.X.Scale,
                    expandedSize.X.Offset,
                    0,
                    62
                )
            }
        ):Play()

        content.Visible = false
    else
        miniBtn.Text = "-"

        content.Visible = true

        TweenService:Create(
            main,
            TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            {
                Size = expandedSize
            }
        ):Play()
    end
end))

-- =========================
-- Close
-- =========================

track(closeBtn.MouseButton1Click:Connect(function()
    cleanup()
end))

-- =========================
-- Keyboard handling
-- =========================

track(UIS.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed or isTyping() then
        return
    end

    if input.UserInputType ~= Enum.UserInputType.Keyboard then
        return
    end

    if listeningBind then
        return
    end

    if Config.Jump.Enabled and input.KeyCode == Config.Jump.Key then
        doJump()
        return
    end

    if Config.Soru.Enabled and input.KeyCode == Config.Soru.Key then
        doSoruSwap()
        return
    end

    if Config.Stopper.Enabled and input.KeyCode == Config.Stopper.Key then
        doStopper()
        return
    end
end))

-- =========================
-- Character handling
-- =========================

track(LP.CharacterAdded:Connect(function()
    jumpBusy = false

    task.wait(0.5)

    if Config.Soru.Enabled then
        pcall(function()
            doSoruSwap()
        end)
    end
end))

-- =========================
-- Main UI open animation
-- =========================

main.Size = UDim2.new(0, 350, 0, 0)

TweenService:Create(
    main,
    TweenInfo.new(
        0.25,
        Enum.EasingStyle.Back,
        Enum.EasingDirection.Out
    ),
    {
        Size = UDim2.new(0, 390, 0, 350)
    }
):Play()

-- =========================
-- Hover effects
-- =========================

track(closeBtn.MouseEnter:Connect(function()
    TweenService:Create(
        closeBtn,
        TweenInfo.new(0.1),
        {
            BackgroundColor3 = Color3.fromRGB(205, 65, 65)
        }
    ):Play()
end))

track(closeBtn.MouseLeave:Connect(function()
    TweenService:Create(
        closeBtn,
        TweenInfo.new(0.1),
        {
            BackgroundColor3 = Color3.fromRGB(170, 55, 55)
        }
    ):Play()
end))

track(miniBtn.MouseEnter:Connect(function()
    TweenService:Create(
        miniBtn,
        TweenInfo.new(0.1),
        {
            BackgroundColor3 = Color3.fromRGB(80, 80, 95)
        }
    ):Play()
end))

track(miniBtn.MouseLeave:Connect(function()
    TweenService:Create(
        miniBtn,
        TweenInfo.new(0.1),
        {
            BackgroundColor3 = Color3.fromRGB(65, 65, 78)
        }
    ):Play()
end))

track(jumpKeyBtn.MouseEnter:Connect(function()
    TweenService:Create(
        jumpKeyBtn,
        TweenInfo.new(0.1),
        {
            BackgroundColor3 = Color3.fromRGB(52, 52, 65)
        }
    ):Play()
end))

track(jumpKeyBtn.MouseLeave:Connect(function()
    TweenService:Create(
        jumpKeyBtn,
        TweenInfo.new(0.1),
        {
            BackgroundColor3 = Color3.fromRGB(40, 40, 50)
        }
    ):Play()
end))

track(soruKeyBtn.MouseEnter:Connect(function()
    TweenService:Create(
        soruKeyBtn,
        TweenInfo.new(0.1),
        {
            BackgroundColor3 = Color3.fromRGB(52, 52, 65)
        }
    ):Play()
end))

track(soruKeyBtn.MouseLeave:Connect(function()
    TweenService:Create(
        soruKeyBtn,
        TweenInfo.new(0.1),
        {
            BackgroundColor3 = Color3.fromRGB(40, 40, 50)
        }
    ):Play()
end))

track(stopperKeyBtn.MouseEnter:Connect(function()
    TweenService:Create(
        stopperKeyBtn,
        TweenInfo.new(0.1),
        {
            BackgroundColor3 = Color3.fromRGB(52, 52, 65)
        }
    ):Play()
end))

track(stopperKeyBtn.MouseLeave:Connect(function()
    TweenService:Create(
        stopperKeyBtn,
        TweenInfo.new(0.1),
        {
            BackgroundColor3 = Color3.fromRGB(40, 40, 50)
        }
    ):Play()
end))

track(weaponButton.MouseEnter:Connect(function()
    TweenService:Create(
        weaponButton,
        TweenInfo.new(0.1),
        {
            BackgroundColor3 = Color3.fromRGB(52, 52, 65)
        }
    ):Play()
end))

track(weaponButton.MouseLeave:Connect(function()
    if not weaponDropdown.Visible then
        TweenService:Create(
            weaponButton,
            TweenInfo.new(0.1),
            {
                BackgroundColor3 = Color3.fromRGB(40, 40, 50)
            }
        ):Play()
    end
end))

-- =========================
-- Reset weapon dropdown when clicking elsewhere
-- =========================

track(UIS.InputBegan:Connect(function(input)
    if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
        return
    end

    if not weaponDropdown.Visible then
        return
    end

    local mousePos = input.Position

    local insideButton =
        mousePos.X >= weaponButton.AbsolutePosition.X
        and mousePos.X <= weaponButton.AbsolutePosition.X + weaponButton.AbsoluteSize.X
        and mousePos.Y >= weaponButton.AbsolutePosition.Y
        and mousePos.Y <= weaponButton.AbsolutePosition.Y + weaponButton.AbsoluteSize.Y

    local insideDropdown =
        mousePos.X >= weaponDropdown.AbsolutePosition.X
        and mousePos.X <= weaponDropdown.AbsolutePosition.X + weaponDropdown.AbsoluteSize.X
        and mousePos.Y >= weaponDropdown.AbsolutePosition.Y
        and mousePos.Y <= weaponDropdown.AbsolutePosition.Y + weaponDropdown.AbsoluteSize.Y

    if not insideButton and not insideDropdown then
        weaponDropdown.Visible = false

        TweenService:Create(
            weaponDropdown,
            TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            {
                Size = UDim2.new(0, 150, 0, 0)
            }
        ):Play()
    end
end))

-- =========================
-- Safe startup
-- =========================

pcall(function()
    if Config.Soru.Enabled then
        doSoruSwap()
    end
end)

pcall(function()
    if Config.Stopper.Enabled then
        doStopper()
    end
end)

-- =========================
-- Final state
-- =========================

env.DarkHubConfig = Config
env.DarkHubGUI = gui
env.DarkHubCleanup = cleanup

```