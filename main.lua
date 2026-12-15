
-- RB Mobile Menu
-- Delta Android / Luau

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")

local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "RB_Menu"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999
gui.Parent = player:WaitForChild("PlayerGui")

-- Floating RB button
local button = Instance.new("TextButton")
button.Name = "RB_Button"
button.Size = UDim2.fromOffset(48, 48)
button.Position = UDim2.new(1, -70, 0.55, 0)
button.BackgroundColor3 = Color3.fromRGB(25, 29, 39)
button.Text = "RB"
button.TextColor3 = Color3.fromRGB(255,255,255)
button.TextSize = 17
button.Font = Enum.Font.GothamBold
button.BorderSizePixel = 0
button.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(1, 0)
corner.Parent = button

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(85, 155, 255)
stroke.Thickness = 2
stroke.Parent = button

-- Main menu
local menu = Instance.new("Frame")
menu.Name = "MainMenu"
menu.Size = UDim2.fromOffset(240, 180)
menu.Position = UDim2.new(1, -260, 0.55, -100)
menu.BackgroundColor3 = Color3.fromRGB(22, 26, 35)
menu.BorderSizePixel = 0
menu.Visible = false
menu.Parent = gui

local menuCorner = Instance.new("UICorner")
menuCorner.CornerRadius = UDim.new(0, 10)
menuCorner.Parent = menu

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 42)
title.BackgroundTransparency = 1
title.Text = "RB | Research Menu"
title.TextColor3 = Color3.fromRGB(255,255,255)
title.Font = Enum.Font.GothamBold
title.TextSize = 16
title.Parent = menu

local function addLabel(name, y)
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -20, 0, 28)
    label.Position = UDim2.fromOffset(10, y)
    label.BackgroundColor3 = Color3.fromRGB(38, 45, 59)
    label.Text = name
    label.TextColor3 = Color3.fromRGB(180, 195, 220)
    label.Font = Enum.Font.Gotham
    label.TextSize = 12
    label.Parent = menu

    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 6)
    c.Parent = label
end

addLabel("ESP testing: OFF", 52)
addLabel("Combat testing: OFF", 86)
addLabel("Movement testing: OFF", 120)

-- Toggle menu
button.Activated:Connect(function()
    menu.Visible = not menu.Visible
end)

-- Drag button
local dragging = false
local dragStart
local startPosition

button.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch
    or input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = true
        dragStart = input.Position
        startPosition = button.Position
    end
end)

UIS.InputChanged:Connect(function(input)
    if dragging and (
        input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseMovement
    ) then
        local delta = input.Position - dragStart
        button.Position = UDim2.new(
            startPosition.X.Scale,
            startPosition.X.Offset + delta.X,
            startPosition.Y.Scale,
            startPosition.Y.Offset + delta.Y
        )
    end
end)

UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch
    or input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = false
    end
end)
