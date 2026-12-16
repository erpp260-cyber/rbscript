--========================================================
-- S1NGLE HUB v3.0 | KEYLESS + FPS CHEATS
--========================================================

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local VirtualUser = game:GetService("VirtualUser")

local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")
local Camera = workspace.CurrentCamera

local Old = PlayerGui:FindFirstChild("S1NGLE_HUB")
if Old then Old:Destroy() end

--========================================================
-- THEMES
--========================================================

local Themes = {
    ["Red & Black"] = { BG = Color3.fromRGB(13,13,16), Panel = Color3.fromRGB(27,27,32), Accent = Color3.fromRGB(200,25,45), Text = Color3.fromRGB(255,255,255), Muted = Color3.fromRGB(155,155,165) },
    ["White & Black"] = { BG = Color3.fromRGB(8,8,8), Panel = Color3.fromRGB(32,32,32), Accent = Color3.fromRGB(245,245,245), Text = Color3.fromRGB(255,255,255), Muted = Color3.fromRGB(175,175,175) },
    ["Black & Purple"] = { BG = Color3.fromRGB(7,5,13), Panel = Color3.fromRGB(24,18,37), Accent = Color3.fromRGB(155,75,255), Text = Color3.fromRGB(255,255,255), Muted = Color3.fromRGB(170,155,190) }
}

local Theme = Themes["Red & Black"]
local Minimized = false

--========================================================
-- CONFIG
--========================================================

local Config = {
    ESP = false, ESPNames = true, ESPDistance = true, ESPHealth = true,
    Aimbot = false, InstantAim = false, AutoShoot = false,
    AimPart = "Head", Smoothness = 0.25, FOV = 120, FOVCircle = true,
    TeamCheck = false, WallCheck = false,
    Speed = 16, JumpPower = 50, InfiniteJump = false,
}

--========================================================
-- CHEAT: ESP
--========================================================

local espObjects = {}

local function clearESP()
    for _, obj in pairs(espObjects) do
        if obj.Highlight then obj.Highlight:Destroy() end
        if obj.Billboard then obj.Billboard:Destroy() end
        if obj.Conn then obj.Conn:Disconnect() end
    end
    espObjects = {}
end

local function createESP(player)
    if player == Player then return end
    local char = player.Character
    if not char then return end
    local humanoid = char:FindFirstChildOfClass("Humanoid")
    local head = char:FindFirstChild("Head")
    if not humanoid or not head then return end

    local highlight = Instance.new("Highlight")
    highlight.FillColor = Color3.fromRGB(200, 25, 45)
    highlight.FillTransparency = 0.72
    highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
    highlight.OutlineSize = 2
    highlight.Adornee = char
    highlight.Parent = char

    local billboard = Instance.new("BillboardGui")
    billboard.Size = UDim2.new(0, 220, 0, 44)
    billboard.StudsOffset = Vector3.new(0, 2.5, 0)
    billboard.AlwaysOnTop = true
    billboard.Adornee = head
    billboard.Parent = char

    local nameLabel = Instance.new("TextLabel")
    nameLabel.Size = UDim2.new(1, 0, 0, 20)
    nameLabel.BackgroundTransparency = 1
    nameLabel.Text = player.Name
    nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    nameLabel.TextStrokeTransparency = 0
    nameLabel.Font = Enum.Font.SourceSansBold
    nameLabel.TextSize = 15
    nameLabel.Parent = billboard

    local infoLabel = Instance.new("TextLabel")
    infoLabel.Size = UDim2.new(1, 0, 0, 16)
    infoLabel.Position = UDim2.new(0, 0, 0, 20)
    infoLabel.BackgroundTransparency = 1
    infoLabel.Text = ""
    infoLabel.TextColor3 = Color3.fromRGB(220, 220, 220)
    infoLabel.TextStrokeTransparency = 0
    infoLabel.Font = Enum.Font.SourceSans
    infoLabel.TextSize = 12
    infoLabel.Parent = billboard

    espObjects[player] = {
        Highlight = highlight,
        Billboard = billboard,
        NameLabel = nameLabel,
        InfoLabel = infoLabel,
        Conn = RunService.RenderStepped:Connect(function()
            if not char or not char.Parent then return end
            if Config.ESPNames then
                nameLabel.Visible = true
                nameLabel.Text = player.Name
            else
                nameLabel.Visible = false
            end
            local parts = {}
            if Config.ESPDistance then
                local myChar = Player.Character
                if myChar and myChar:FindFirstChild("Head") and head then
                    local dist = (myChar.Head.Position - head.Position).Magnitude
                    table.insert(parts, string.format("%d studs", math.floor(dist)))
                end
            end
            if Config.ESPHealth then
                table.insert(parts, string.format("%d HP", math.floor(humanoid.Health)))
            end
            if #parts > 0 then
                infoLabel.Visible = true
                infoLabel.Text = table.concat(parts, " | ")
            else
                infoLabel.Visible = false
            end
        end)
    }
end

local function removeESP(player)
    local obj = espObjects[player]
    if not obj then return end
    if obj.Highlight then obj.Highlight:Destroy() end
    if obj.Billboard then obj.Billboard:Destroy() end
    if obj.Conn then obj.Conn:Disconnect() end
    espObjects[player] = nil
end

local function refreshESP()
    if not Config.ESP then
        if next(espObjects) then clearESP() end
        return
    end
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= Player and not espObjects[p] then
            createESP(p)
        end
    end
end

Players.PlayerAdded:Connect(function(p)
    p.CharacterAdded:Connect(function()
        task.wait(0.5)
        if Config.ESP then createESP(p) end
    end)
end)

Players.PlayerRemoving:Connect(function(p)
    removeESP(p)
end)

task.spawn(function()
    while task.wait(0.5) do
        refreshESP()
    end
end)

--========================================================
-- CHEAT: AIMBOT
--========================================================

local isMobile = UIS.TouchEnabled and not UIS.KeyboardEnabled

local function getAimPoint()
    if isMobile then
        local vp = Camera.ViewportSize
        return Vector2.new(vp.X / 2, vp.Y / 2)
    else
        return UIS:GetMouseLocation()
    end
end

local function getBestTarget()
    local best = nil
    local bestDist = math.huge
    local aimPoint = getAimPoint()

    for _, p in pairs(Players:GetPlayers()) do
        if p == Player then continue end
        if Config.TeamCheck and p.Team and p.Team == Player.Team then continue end
        local char = p.Character
        if not char then continue end
        local humanoid = char:FindFirstChildOfClass("Humanoid")
        if not humanoid or humanoid.Health <= 0 then continue end
        local part = char:FindFirstChild(Config.AimPart)
        if not part then part = char:FindFirstChild("HumanoidRootPart") end
        if not part then continue end

        local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
        if not onScreen then continue end

        local dist = (Vector2.new(screenPos.X, screenPos.Y) - aimPoint).Magnitude
        if dist > Config.FOV then continue end

        if Config.WallCheck then
            local params = RaycastParams.new()
            params.FilterDescendantsInstances = {Player.Character, char}
            params.FilterType = Enum.RaycastFilterType.Exclude
            local res = workspace:Raycast(Camera.CFrame.Position, part.Position - Camera.CFrame.Position, params)
            if res then continue end
        end

        if dist < bestDist then
            bestDist = dist
            best = { player = p, part = part }
        end
    end
    return best
end

local fovCircle
pcall(function()
    if Drawing then
        fovCircle = Drawing.new("Circle")
        fovCircle.Visible = false
        fovCircle.Thickness = 2
        fovCircle.NumSides = 64
        fovCircle.Radius = Config.FOV
        fovCircle.Color = Color3.fromRGB(255, 255, 255)
        fovCircle.Transparency = 0.7
        fovCircle.Filled = false
    end
end)

local lastShot = 0

RunService.RenderStepped:Connect(function()
    if not Camera then Camera = workspace.CurrentCamera end

    if fovCircle then
        if Config.Aimbot and Config.FOVCircle then
            fovCircle.Visible = true
            fovCircle.Radius = Config.FOV
            fovCircle.Position = getAimPoint()
        else
            fovCircle.Visible = false
        end
    end

    if not Config.Aimbot then return end

    local target = getBestTarget()
    if not target then return end

    local desired = CFrame.new(Camera.CFrame.Position, target.part.Position)
    if Config.InstantAim then
        Camera.CFrame = desired
    else
        Camera.CFrame = Camera.CFrame:Lerp(desired, Config.Smoothness)
    end

    if Config.AutoShoot and os.clock() - lastShot > 0.1 then
        lastShot = os.clock()
        pcall(function()
            VirtualUser:ClickButton1(Vector2.new())
        end)
    end
end)

workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    Camera = workspace.CurrentCamera
end)

--========================================================
-- CHEAT: MOVEMENT
--========================================================

UIS.JumpRequest:Connect(function()
    if Config.InfiniteJump then
        local char = Player.Character
        if char and char:FindFirstChildOfClass("Humanoid") then
            char:FindFirstChildOfClass("Humanoid"):ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end
end)

Player.CharacterAdded:Connect(function(char)
    task.wait(1)
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.WalkSpeed = Config.Speed
        hum.JumpPower = Config.JumpPower
        hum.UseJumpPower = true
    end
end)

--========================================================
-- GUI HELPERS
--========================================================

local ThemedElements = {}

local function Corner(obj, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius)
    c.Parent = obj
    return c
end

local function Outline(obj, color, thickness)
    local s = Instance.new("UIStroke")
    s.Color = color
    s.Thickness = thickness or 1
    s.Parent = obj
    return s
end

local function Label(parent, text, size, pos, fontSize)
    local l = Instance.new("TextLabel")
    l.BackgroundTransparency = 1
    l.Size = size
    l.Position = pos
    l.Text = text
    l.Font = Enum.Font.GothamBold
    l.TextSize = fontSize or 14
    l.TextColor3 = Theme.Text
    l.Parent = parent
    return l
end

local function Button(parent, text, size, pos)
    local b = Instance.new("TextButton")
    b.Size = size
    b.Position = pos
    b.BackgroundColor3 = Theme.Panel
    b.TextColor3 = Theme.Text
    b.Text = text
    b.TextSize = 12
    b.Font = Enum.Font.GothamBold
    b.BorderSizePixel = 0
    b.AutoButtonColor = true
    b.Parent = parent
    Corner(b, 7)
    return b
end

local function Toggle(parent, text, default, callback)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 30)
    row.BackgroundTransparency = 1
    row.Parent = parent

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -60, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 13
    lbl.TextColor3 = Theme.Text
    lbl.Parent = row

    local pill = Instance.new("TextButton")
    pill.Size = UDim2.new(0, 44, 0, 22)
    pill.Position = UDim2.new(1, -44, 0.5, -11)
    pill.BackgroundColor3 = Theme.BG
    pill.BorderSizePixel = 0
    pill.Text = ""
    pill.AutoButtonColor = false
    pill.Parent = row
    Corner(pill, 11)

    local dot = Instance.new("Frame")
    dot.Size = UDim2.new(0, 18, 0, 18)
    dot.Position = UDim2.new(0, 2, 0.5, -9)
    dot.BackgroundColor3 = Theme.Muted
    dot.BorderSizePixel = 0
    dot.Parent = pill
    Corner(dot, 9)

    local state = default
    local function apply(v)
        if v then
            pill.BackgroundColor3 = Theme.Accent
            dot.BackgroundColor3 = Theme.Text
            dot.Position = UDim2.new(1, -20, 0.5, -9)
        else
            pill.BackgroundColor3 = Theme.BG
            dot.BackgroundColor3 = Theme.Muted
            dot.Position = UDim2.new(0, 2, 0.5, -9)
        end
    end
    apply(default)

    local function setState(v)
        state = v
        apply(v)
        if callback then callback(v) end
    end

    pill.MouseButton1Click:Connect(function()
        setState(not state)
    end)

    ThemedElements[#ThemedElements + 1] = {
        kind = "toggle", lbl = lbl, pill = pill, dot = dot,
        state = function() return state end,
    }

    return { Set = setState, Get = function() return state end }
end

local function Slider(parent, text, min, max, default, callback)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 44)
    row.BackgroundTransparency = 1
    row.Parent = parent

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -70, 0, 18)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 13
    lbl.TextColor3 = Theme.Text
    lbl.Parent = row

    local valLbl = Instance.new("TextLabel")
    valLbl.Size = UDim2.new(0, 65, 0, 18)
    valLbl.Position = UDim2.new(1, -65, 0, 0)
    valLbl.BackgroundTransparency = 1
    valLbl.Text = string.format("%.2f", default)
    valLbl.TextXAlignment = Enum.TextXAlignment.Right
    valLbl.Font = Enum.Font.GothamBold
    valLbl.TextSize = 13
    valLbl.TextColor3 = Theme.Accent
    valLbl.Parent = row

    local hit = Instance.new("Frame")
    hit.Size = UDim2.new(1, 0, 0, 22)
    hit.Position = UDim2.new(0, 0, 0, 22)
    hit.BackgroundColor3 = Theme.BG
    hit.BackgroundTransparency = 0.5
    hit.BorderSizePixel = 0
    hit.Parent = row
    Corner(hit, 3)

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(0.5, 0, 1, 0)
    fill.BackgroundColor3 = Theme.Accent
    fill.BorderSizePixel = 0
    fill.Parent = hit
    Corner(fill, 3)

    local value = default
    local function setValue(v)
        value = math.clamp(v, min, max)
        local a = (value - min) / (max - min)
        fill.Size = UDim2.new(a, 0, 1, 0)
        valLbl.Text = string.format("%.2f", value)
        if callback then callback(value) end
    end

    local dragging = false
    local function fromInput(input)
        local pos = hit.AbsolutePosition
        local size = hit.AbsoluteSize
        local rel = math.clamp((input.Position.X - pos.X) / size.X, 0, 1)
        setValue(min + (max - min) * rel)
    end

    hit.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            fromInput(input)
        end
    end)

    UIS.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch) then
            fromInput(input)
        end
    end)

    UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)

    ThemedElements[#ThemedElements + 1] = {
        kind = "slider", lbl = lbl, valLbl = valLbl, hit = hit, fill = fill,
    }

    return { Set = setValue, Get = function() return value end }
end

local function Dropdown(parent, options, default, callback)
    local open = false
    local current = default

    local holder = Instance.new("Frame")
    holder.Size = UDim2.new(1, 0, 0, 34)
    holder.BackgroundTransparency = 1
    holder.Parent = parent

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 34)
    btn.BackgroundColor3 = Theme.BG
    btn.TextColor3 = Theme.Text
    btn.Text = default .. "    ▼"
    btn.TextSize = 13
    btn.Font = Enum.Font.Gotham
    btn.BorderSizePixel = 0
    btn.AutoButtonColor = true
    btn.Parent = holder
    Corner(btn, 6)

    local list = Instance.new("Frame")
    list.Size = UDim2.new(1, 0, 0, #options * 30)
    list.Position = UDim2.new(0, 0, 0, 34)
    list.BackgroundColor3 = Theme.BG
    list.BorderSizePixel = 0
    list.Visible = false
    list.Parent = holder
    Corner(list, 6)
    Outline(list, Theme.Accent, 1)

    for i, opt in ipairs(options) do
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1, -8, 0, 28)
        b.Position = UDim2.new(0, 4, 0, (i - 1) * 30 + 2)
        b.BackgroundColor3 = Theme.Panel
        b.TextColor3 = Theme.Text
        b.Text = opt
        b.TextSize = 12
        b.Font = Enum.Font.Gotham
        b.BorderSizePixel = 0
        b.Parent = list
        Corner(b, 4)
        b.MouseButton1Click:Connect(function()
            current = opt
            btn.Text = current .. "    ▼"
            list.Visible = false
            open = false
            if callback then callback(opt) end
        end)
    end

    btn.MouseButton1Click:Connect(function()
        open = not open
        list.Visible = open
        btn.Text = current .. (open and "    ▲" or "    ▼")
    end)

    ThemedElements[#ThemedElements + 1] = {
        kind = "dropdown", btn = btn, list = list,
    }

    return { Get = function() return current end }
end

--========================================================
-- GUI ROOT + LOGO
--========================================================

local Gui = Instance.new("ScreenGui")
Gui.Name = "S1NGLE_HUB"
Gui.ResetOnSpawn = false
Gui.IgnoreGuiInset = true
Gui.DisplayOrder = 999
Gui.Parent = PlayerGui

local Logo = Instance.new("TextButton")
Logo.Name = "RR_Logo"
Logo.Size = UDim2.fromOffset(54, 54)
Logo.Position = UDim2.new(0, 12, 0.5, -27)
Logo.BackgroundColor3 = Theme.BG
Logo.Text = ""
Logo.BorderSizePixel = 0
Logo.Parent = Gui
Corner(Logo, 50)

local LogoStroke = Outline(Logo, Theme.Accent, 2)

local Arc = Instance.new("Frame")
Arc.Size = UDim2.fromScale(1, 0.48)
Arc.BackgroundTransparency = 1
Arc.Parent = Logo

local LogoLetters = {}
for i, character in ipairs({"S", "1", "N", "G", "L", "E"}) do
    local angle = math.rad(-50 + (i - 1) * 20)
    local letter = Instance.new("TextLabel")
    letter.BackgroundTransparency = 1
    letter.Size = UDim2.fromOffset(11, 12)
    letter.AnchorPoint = Vector2.new(0.5, 0.5)
    letter.Position = UDim2.new(0.5 + math.sin(angle) * 0.37, 0, 0.88 - math.cos(angle) * 0.43, 0)
    letter.Rotation = math.deg(angle) * 0.7
    letter.Text = character
    letter.TextSize = 7
    letter.Font = Enum.Font.GothamBlack
    letter.TextColor3 = Theme.Accent
    letter.Parent = Arc
    table.insert(LogoLetters, letter)
end

local RR = Label(Logo, "RR", UDim2.new(1, 0, 0, 30), UDim2.new(0, 0, 0, 23), 21)
RR.Font = Enum.Font.GothamBlack
RR.TextXAlignment = Enum.TextXAlignment.Center

--========================================================
-- MAIN WINDOW
--========================================================

local Main = Instance.new("Frame")
Main.Name = "Main"
Main.Size = UDim2.fromOffset(520, 360)
Main.Position = UDim2.new(0.5, 0, 0.5, 0)
Main.AnchorPoint = Vector2.new(0.5, 0.5)
Main.BackgroundColor3 = Theme.BG
Main.BackgroundTransparency = 0.08
Main.BorderSizePixel = 0
Main.Visible = false
Main.Parent = Gui
Corner(Main, 12)

local MainStroke = Outline(Main, Theme.Accent, 1.5)

local Scale = Instance.new("UIScale")
Scale.Parent = Main

local function UpdateScale()
    local cam = workspace.CurrentCamera
    if not cam then return end
    local v = cam.ViewportSize
    Scale.Scale = math.max(0.55, math.min(1, (v.X - 20) / 520, (v.Y - 25) / 360))
        end
UpdateScale()
if workspace.CurrentCamera then
    workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(UpdateScale)
end

local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 46)
Header.BackgroundColor3 = Theme.Panel
Header.BorderSizePixel = 0
Header.Parent = Main
Corner(Header, 12)

local HeaderTitle = Label(Header, "S1NGLE HUB", UDim2.new(0, 140, 1, 0), UDim2.new(0, 13, 0, 0), 16)
local TierBadge = Label(Header, "v3.0", UDim2.new(0, 90, 1, 0), UDim2.new(0, 140, 0, 0), 10)
TierBadge.TextColor3 = Theme.Accent

local MinButton = Button(Header, "—", UDim2.fromOffset(30, 28), UDim2.new(1, -72, 0, 9))
local CloseButton = Button(Header, "X", UDim2.fromOffset(30, 28), UDim2.new(1, -36, 0, 9))

local PlayerInfo = Label(Main, "PLAYER: " .. Player.Name, UDim2.new(1, -25, 0, 22), UDim2.new(0, 13, 0, 49), 11)
PlayerInfo.TextColor3 = Theme.Muted

local Sidebar = Instance.new("Frame")
Sidebar.Size = UDim2.new(0, 122, 1, -86)
Sidebar.Position = UDim2.new(0, 9, 0, 77)
Sidebar.BackgroundColor3 = Theme.Panel
Sidebar.BorderSizePixel = 0
Sidebar.Parent = Main
Corner(Sidebar, 9)

local Content = Instance.new("Frame")
Content.Size = UDim2.new(1, -143, 1, -86)
Content.Position = UDim2.new(0, 134, 0, 77)
Content.BackgroundColor3 = Theme.Panel
Content.BorderSizePixel = 0
Content.ClipsDescendants = true
Content.Parent = Main
Corner(Content, 9)

--========================================================
-- PAGES
--========================================================

local Pages = {}

local function CreatePage(name)
    local page = Instance.new("Frame")
    page.Name = name
    page.Size = UDim2.fromScale(1, 1)
    page.BackgroundTransparency = 1
    page.Visible = false
    page.Parent = Content

    local title = Label(page, name, UDim2.new(1, -24, 0, 34), UDim2.new(0, 12, 0, 12), 18)

    local description = Label(page, "", UDim2.new(1, -24, 0, 34), UDim2.new(0, 12, 0, 49), 11)
    description.Font = Enum.Font.Gotham
    description.TextWrapped = true
    description.TextYAlignment = Enum.TextYAlignment.Top
    description.TextColor3 = Theme.Muted

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1, -24, 1, -92)
    scroll.Position = UDim2.new(0, 12, 0, 86)
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 3
    scroll.ScrollBarImageColor3 = Theme.Accent
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.Parent = page

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 5)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = scroll

    Pages[name] = { Frame = page, Title = title, Description = description, Scroll = scroll }
    return page
end

CreatePage("HOME")
CreatePage("COMBAT")
CreatePage("ESP")
CreatePage("MOVEMENT")
CreatePage("SETTINGS")

--========================================================
-- HOME
--========================================================

local HomePage = Pages["HOME"].Frame

local Avatar = Instance.new("ImageLabel")
Avatar.Size = UDim2.fromOffset(76, 76)
Avatar.Position = UDim2.new(0.5, -38, 0, 12)
Avatar.BackgroundColor3 = Theme.BG
Avatar.BorderSizePixel = 0
Avatar.Parent = HomePage
Corner(Avatar, 50)
local AvatarStroke = Outline(Avatar, Theme.Accent, 2)

local ok, thumb = pcall(function()
    return Players:GetUserThumbnailAsync(Player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
end)
if ok then Avatar.Image = thumb end

local Welcome = Label(HomePage, "Welcome to S1NGLE HUB", UDim2.new(1, -20, 0, 30), UDim2.new(0, 10, 0, 100), 16)
Welcome.TextXAlignment = Enum.TextXAlignment.Center

local Username = Label(HomePage, Player.Name, UDim2.new(1, -20, 0, 25), UDim2.new(0, 10, 0, 134), 13)
Username.TextXAlignment = Enum.TextXAlignment.Center
Username.TextColor3 = Theme.Muted

local UserTier = Label(HomePage, "KEYLESS • v3.0", UDim2.new(1, -20, 0, 25), UDim2.new(0, 10, 0, 163), 12)
UserTier.TextXAlignment = Enum.TextXAlignment.Center
UserTier.TextColor3 = Theme.Accent

--========================================================
-- PAGE DESCRIPTIONS
--========================================================

Pages["COMBAT"].Description.Text = "Aimbot and target acquisition settings."
Pages["ESP"].Description.Text = "Player visuals and information overlays."
Pages["MOVEMENT"].Description.Text = "Character movement adjustments."
Pages["SETTINGS"].Description.Text = "Theme selector and appearance."

--========================================================
-- NAVIGATION
--========================================================

local function ShowPage(name)
    for pn, data in pairs(Pages) do
        data.Frame.Visible = (pn == name)
    end
end

local function SideButton(text, y, callback)
    local b = Button(Sidebar, text, UDim2.new(1, -12, 0, 34), UDim2.new(0, 6, 0, y))
    b.MouseButton1Click:Connect(callback)
    return b
end

SideButton("HOME", 8, function() ShowPage("HOME") end)
SideButton("COMBAT", 50, function() ShowPage("COMBAT") end)
SideButton("ESP", 92, function() ShowPage("ESP") end)
SideButton("MOVEMENT", 134, function() ShowPage("MOVEMENT") end)
SideButton("SETTINGS", 176, function() ShowPage("SETTINGS") end)

ShowPage("HOME")

--========================================================
-- COMBAT PAGE
--========================================================

local CombatScroll = Pages["COMBAT"].Scroll

Toggle(CombatScroll, "Aimbot", false, function(v) Config.Aimbot = v end)
Toggle(CombatScroll, "Instant Aim", false, function(v) Config.InstantAim = v end)
Toggle(CombatScroll, "Auto Shoot", false, function(v) Config.AutoShoot = v end)
Toggle(CombatScroll, "FOV Circle", true, function(v) Config.FOVCircle = v end)
Toggle(CombatScroll, "Team Check", false, function(v) Config.TeamCheck = v end)
Toggle(CombatScroll, "Wall Check", false, function(v) Config.WallCheck = v end)

Dropdown(CombatScroll, {"Head", "HumanoidRootPart", "UpperTorso"}, "Head", function(v)
    Config.AimPart = v
end)

Slider(CombatScroll, "Smoothness", 0.05, 1, 0.25, function(v)
    Config.Smoothness = v
end)

Slider(CombatScroll, "FOV Radius", 20, 400, 120, function(v)
    Config.FOV = v
end)

--========================================================
-- ESP PAGE
--========================================================

local ESPScroll = Pages["ESP"].Scroll

Toggle(ESPScroll, "ESP", false, function(v)
    Config.ESP = v
    if not v then clearESP() end
end)

Toggle(ESPScroll, "Names", true, function(v) Config.ESPNames = v end)
Toggle(ESPScroll, "Distance", true, function(v) Config.ESPDistance = v end)
Toggle(ESPScroll, "Health", true, function(v) Config.ESPHealth = v end)

--========================================================
-- MOVEMENT PAGE
--========================================================

local MoveScroll = Pages["MOVEMENT"].Scroll

Slider(MoveScroll, "Walk Speed", 16, 200, 16, function(v)
    Config.Speed = v
    local char = Player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then hum.WalkSpeed = v end
end)

Slider(MoveScroll, "Jump Power", 50, 500, 50, function(v)
    Config.JumpPower = v
    local char = Player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.UseJumpPower = true
        hum.JumpPower = v
    end
end)

Toggle(MoveScroll, "Infinite Jump", false, function(v)
    Config.InfiniteJump = v
end)

--========================================================
-- SETTINGS PAGE
--========================================================

local SettingsScroll = Pages["SETTINGS"].Scroll

local ThemeLabel = Label(SettingsScroll, "Theme", UDim2.new(1, 0, 0, 20), UDim2.new(0, 0, 0, 0), 13)
ThemeLabel.Font = Enum.Font.Gotham
ThemeLabel.TextXAlignment = Enum.TextXAlignment.Left

--========================================================
-- APPLY THEME
--========================================================

local function ApplyTheme(name)
    local selected = Themes[name]
    if not selected then return end
    Theme = selected

    Main.BackgroundColor3 = Theme.BG
    Header.BackgroundColor3 = Theme.Panel
    Sidebar.BackgroundColor3 = Theme.Panel
    Content.BackgroundColor3 = Theme.Panel
    MainStroke.Color = Theme.Accent

    HeaderTitle.TextColor3 = Theme.Text
    TierBadge.TextColor3 = Theme.Accent
    PlayerInfo.TextColor3 = Theme.Muted

    Logo.BackgroundColor3 = Theme.BG
    LogoStroke.Color = Theme.Accent
    RR.TextColor3 = Theme.Text

    for _, letter in ipairs(LogoLetters) do
        letter.TextColor3 = Theme.Accent
    end

    for _, data in pairs(Pages) do
        data.Title.TextColor3 = Theme.Text
        data.Description.TextColor3 = Theme.Muted
    end

    Avatar.BackgroundColor3 = Theme.BG
    AvatarStroke.Color = Theme.Accent
    Welcome.TextColor3 = Theme.Text
    Username.TextColor3 = Theme.Muted
    UserTier.TextColor3 = Theme.Accent

    for _, b in ipairs(Sidebar:GetChildren()) do
        if b:IsA("TextButton") then
            b.BackgroundColor3 = Theme.BG
            b.TextColor3 = Theme.Text
        end
    end

    for _, b in ipairs(Header:GetChildren()) do
        if b:IsA("TextButton") then
            b.BackgroundColor3 = Theme.BG
            b.TextColor3 = Theme.Text
        end
    end

    for _, el in ipairs(ThemedElements) do
        if el.kind == "toggle" then
            el.lbl.TextColor3 = Theme.Text
            local s = el.state()
            el.pill.BackgroundColor3 = s and Theme.Accent or Theme.BG
            el.dot.BackgroundColor3 = s and Theme.Text or Theme.Muted
        elseif el.kind == "slider" then
            el.lbl.TextColor3 = Theme.Text
            el.valLbl.TextColor3 = Theme.Accent
            el.hit.BackgroundColor3 = Theme.BG
            el.fill.BackgroundColor3 = Theme.Accent
        elseif el.kind == "dropdown" then
            el.btn.BackgroundColor3 = Theme.BG
            el.btn.TextColor3 = Theme.Text
            el.list.BackgroundColor3 = Theme.BG
        end
    end
end

Dropdown(SettingsScroll, {"Red & Black", "White & Black", "Black & Purple"}, "Red & Black", function(v)
    ApplyTheme(v)
end)

--========================================================
-- LOGO OPEN
--========================================================

Logo.MouseButton1Click:Connect(function()
    Main.Visible = not Main.Visible
    if Main.Visible then
        UpdateScale()
        Main.Size = UDim2.fromOffset(490, 335)
        TweenService:Create(Main, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(520, 360) }):Play()
    end
end)

CloseButton.MouseButton1Click:Connect(function()
    Main.Visible = false
end)

--========================================================
-- MINIMIZE / RESTORE
--========================================================

MinButton.MouseButton1Click:Connect(function()
    Minimized = not Minimized
    Sidebar.Visible = not Minimized
    Content.Visible = not Minimized
    PlayerInfo.Visible = not Minimized
    Main:TweenSize(
        Minimized and UDim2.fromOffset(520, 46) or UDim2.fromOffset(520, 360),
        Enum.EasingDirection.Out,
        Enum.EasingStyle.Quad,
        0.2,
        true
    )
end)

--========================================================
-- DRAG (mouse + touch)
--========================================================

local Dragging = false
local DragStart
local StartPosition

Header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        Dragging = true
        DragStart = input.Position
        StartPosition = Main.Position
    end
end)

UIS.InputChanged:Connect(function(input)
    if not Dragging then return end
    if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then
        local delta = input.Position - DragStart
        Main.Position = UDim2.new(
            StartPosition.X.Scale, StartPosition.X.Offset + delta.X,
            StartPosition.Y.Scale, StartPosition.Y.Offset + delta.Y
        )
    end
end)

UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        Dragging = false
    end
end)

--========================================================
-- STARTUP
--========================================================

Main.Visible = false

print("S1NGLE HUB v3.0 loaded • keyless • tap RR to open")
