--========================================================
-- S1NGLE HUB v4.0 | SILENT AIM (RAYCAST REDIRECT) + MODERN UI + BOX ESP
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
    ["Midnight"] = {
        BG = Color3.fromRGB(10, 10, 14),
        Surface = Color3.fromRGB(20, 20, 28),
        Card = Color3.fromRGB(28, 28, 38),
        Accent = Color3.fromRGB(220, 40, 60),
        AccentDim = Color3.fromRGB(140, 25, 40),
        Text = Color3.fromRGB(240, 240, 245),
        Muted = Color3.fromRGB(120, 120, 135),
        Border = Color3.fromRGB(45, 45, 60),
    },
    ["Light"] = {
        BG = Color3.fromRGB(245, 245, 250),
        Surface = Color3.fromRGB(255, 255, 255),
        Card = Color3.fromRGB(235, 235, 242),
        Accent = Color3.fromRGB(60, 100, 220),
        AccentDim = Color3.fromRGB(40, 70, 160),
        Text = Color3.fromRGB(25, 25, 35),
        Muted = Color3.fromRGB(120, 120, 135),
        Border = Color3.fromRGB(210, 210, 220),
    },
    ["Purple"] = {
        BG = Color3.fromRGB(12, 8, 20),
        Surface = Color3.fromRGB(24, 18, 40),
        Card = Color3.fromRGB(34, 25, 55),
        Accent = Color3.fromRGB(160, 90, 255),
        AccentDim = Color3.fromRGB(100, 55, 180),
        Text = Color3.fromRGB(240, 235, 255),
        Muted = Color3.fromRGB(150, 140, 175),
        Border = Color3.fromRGB(55, 45, 80),
    },
}
local Theme = Themes["Midnight"]

--========================================================
-- CONFIG
--========================================================

local Config = {
    ESP = false, ESPNames = true, ESPHealth = true, ESPBoxes = true,
    Aimbot = false, InstantAim = false, AutoShoot = false,
    SilentAim = false, SilentFOV = 150, SilentCircle = true,
    AimPart = "Head", Smoothness = 0.25, FOV = 120, FOVCircle = true,
    TeamCheck = false, WallCheck = false,
    Speed = 16, JumpPower = 50, InfiniteJump = false,
}
_G._s1ngleConfig = Config
_G._s1ngleTarget = nil

--========================================================
-- TARGET
--========================================================

local function getAimPoint()
    if UIS.TouchEnabled and not UIS.KeyboardEnabled then
        local vp = Camera.ViewportSize
        return Vector2.new(vp.X / 2, vp.Y / 2)
    end
    return UIS:GetMouseLocation()
end

local function getBestTarget(fovOverride)
    local fov = fovOverride or Config.FOV
    local best, bestDist = nil, math.huge
    local aimPoint = getAimPoint()
    for _, p in pairs(Players:GetPlayers()) do
        if p == Player then continue end
        if Config.TeamCheck and p.Team and p.Team == Player.Team then continue end
        local char = p.Character
        if not char then continue end
        local humanoid = char:FindFirstChildOfClass("Humanoid")
        if not humanoid or humanoid.Health <= 0 then continue end
        local part = char:FindFirstChild(Config.AimPart) or char:FindFirstChild("HumanoidRootPart")
        if not part then continue end
        local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
        if not onScreen then continue end
        local dist = (Vector2.new(screenPos.X, screenPos.Y) - aimPoint).Magnitude
        if dist > fov then continue end
        if Config.WallCheck then
            local params = RaycastParams.new()
            params.FilterDescendantsInstances = { Player.Character, char }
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

--========================================================
-- SILENT AIM: redirect Raycast / FindPartOnRay to target
--========================================================

local silentHooked = false
local silentOK = false

local function installSilentAim()
    if silentHooked then return end
    silentHooked = true
    if not hookmetamethod or not getrawmetatable then return end
    local ok, err = pcall(function()
        hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
            local method = getnamecallmethod()
            local cfg = _G._s1ngleConfig
            if cfg and cfg.SilentAim then
                local target = _G._s1ngleTarget
                if target and target.part and target.part.Parent then
                    if method == "Raycast" then
                        local args = { ... }
                        if typeof(args[1]) == "Vector3" and typeof(args[2]) == "Vector3" then
                            args[2] = target.part.Position - args[1]
                        end
                        return self.Raycast(self, table.unpack(args))
                    elseif method == "FindPartOnRay" or method == "FindPartOnRayWithIgnoreList" then
                        local args = { ... }
                        if typeof(args[1]) == "Ray" then
                            args[1] = Ray.new(args[1].Origin, target.part.Position - args[1].Origin)
                        end
                        return self[method](self, table.unpack(args))
                    end
                end
            end
            return self[method](self, ...)
        end))
        silentOK = true
    end)
    if not ok then
        silentOK = false
        warn("silent aim hook failed: " .. tostring(err))
    end
end

--========================================================
-- ESP
--========================================================

local espObjects = {}

local function makeBox()
    if not Drawing then return nil end
    local ok, rect = pcall(function()
        local r = Drawing.new("Square")
        r.Visible = false
        r.Thickness = 1.5
        r.Color = Color3.fromRGB(220, 40, 60)
        r.Filled = false
        r.Transparency = 1
        return r
    end)
    return ok and rect or nil
end

local function clearESP()
    for _, obj in pairs(espObjects) do
        if obj.Billboard then obj.Billboard:Destroy() end
        if obj.Box then pcall(function() obj.Box:Remove() end) end
    end
    espObjects = {}
end

local function createESP(player)
    if player == Player then return end
    local char = player.Character
    if not char then return end
    local humanoid = char:FindFirstChildOfClass("Humanoid")
    if not humanoid then return end
    local head = char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
    if not head then return end

    local bb = Instance.new("BillboardGui")
    bb.Name = "QueESP"
    bb.Size = UDim2.new(0, 180, 0, 34)
    bb.StudsOffset = Vector3.new(0, 2.8, 0)
    bb.AlwaysOnTop = true
    bb.Adornee = head
    bb.Parent = head

    local nl = Instance.new("TextLabel")
    nl.Size = UDim2.new(1, 0, 0, 18)
    nl.BackgroundTransparency = 1
    nl.Text = player.Name
    nl.TextColor3 = Color3.fromRGB(255, 255, 255)
    nl.TextStrokeTransparency = 0
    nl.Font = Enum.Font.SourceSansBold
    nl.TextSize = 15
    nl.Parent = bb

    local hl = Instance.new("TextLabel")
    hl.Size = UDim2.new(1, 0, 0, 16)
    hl.Position = UDim2.new(0, 0, 0, 18)
    hl.BackgroundTransparency = 1
    hl.TextColor3 = Color3.fromRGB(255, 80, 80)
    hl.TextStrokeTransparency = 0
    hl.Font = Enum.Font.SourceSansBold
    hl.TextSize = 13
    hl.Parent = bb

    espObjects[player] = {
        Character = char, Head = head,
        Billboard = bb, NameLabel = nl, HealthLabel = hl,
        Box = makeBox(),
    }
end

local function removeESP(player)
    local obj = espObjects[player]
    if not obj then return end
    if obj.Billboard then obj.Billboard:Destroy() end
    if obj.Box then pcall(function() obj.Box:Remove() end) end
    espObjects[player] = nil
end

local function updateESPObjects()
    if not Config.ESP then
        if next(espObjects) then clearESP() end
        return
    end
    for _, p in pairs(Players:GetPlayers()) do
        if p == Player then continue end
        local obj = espObjects[p]
        if obj and (obj.Character ~= p.Character or not obj.Billboard.Parent) then
            removeESP(p)
        end
        if not espObjects[p] then createESP(p) end
    end
end

local function hookChar(p)
    if p == Player then return end
    p.CharacterAdded:Connect(function()
        task.wait(0.5)
        if Config.ESP then removeESP(p); createESP(p) end
    end)
end
for _, p in pairs(Players:GetPlayers()) do hookChar(p) end
Players.PlayerAdded:Connect(hookChar)
Players.PlayerRemoving:Connect(function(p) removeESP(p) end)
task.spawn(function() while task.wait(0.3) do updateESPObjects() end end)

--========================================================
-- MOVEMENT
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
        hum.UseJumpPower = true
        hum.JumpPower = Config.JumpPower
    end
end)

--========================================================
-- UI HELPERS
--========================================================

local Themed = {}

local function Corner(obj, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r)
    c.Parent = obj
    return c
end

local function Stroke(obj, col, t)
    local s = Instance.new("UIStroke")
    s.Color = col
    s.Thickness = t or 1
    s.Parent = obj
    return s
end

local function Label(parent, text, size, pos, fs)
    local l = Instance.new("TextLabel")
    l.BackgroundTransparency = 1
    l.Size = size
    l.Position = pos
    l.Text = text
    l.Font = Enum.Font.GothamMedium
    l.TextSize = fs or 14
    l.TextColor3 = Theme.Text
    l.Parent = parent
    return l
end

local function Button(parent, text, size, pos)
    local b = Instance.new("TextButton")
    b.Size = size
    b.Position = pos
    b.BackgroundColor3 = Theme.Card
    b.TextColor3 = Theme.Text
    b.Text = text
    b.TextSize = 12
    b.Font = Enum.Font.GothamMedium
    b.BorderSizePixel = 0
    b.AutoButtonColor = false
    b.Parent = parent
    Corner(b, 8)
    return b
end

-- Section header (small caps + accent line)
local function SectionHeader(parent, text)
    local holder = Instance.new("Frame")
    holder.Size = UDim2.new(1, 0, 0, 28)
    holder.BackgroundTransparency = 1
    holder.Parent = parent

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(0, 3, 0, 14)
    bar.Position = UDim2.new(0, 0, 0.5, -7)
    bar.BackgroundColor3 = Theme.Accent
    bar.BorderSizePixel = 0
    bar.Parent = holder
    Corner(bar, 2)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -12, 1, 0)
    lbl.Position = UDim2.new(0, 12, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = string.upper(text)
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 10
    lbl.TextColor3 = Theme.Muted
    lbl.Parent = holder

    Themed[#Themed+1] = { kind = "section", bar = bar, lbl = lbl }
    return holder
end

-- Toggle: pill switch
local function Toggle(parent, text, default, cb)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 32)
    row.BackgroundTransparency = 1
    row.Parent = parent

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -56, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 13
    lbl.TextColor3 = Theme.Text
    lbl.Parent = row

    local pill = Instance.new("TextButton")
    pill.Size = UDim2.new(0, 42, 0, 20)
    pill.Position = UDim2.new(1, -42, 0.5, -10)
    pill.BackgroundColor3 = Theme.Border
    pill.BorderSizePixel = 0
    pill.Text = ""
    pill.AutoButtonColor = false
    pill.Parent = row
    Corner(pill, 10)

    local dot = Instance.new("Frame")
    dot.Size = UDim2.new(0, 14, 0, 14)
    dot.Position = UDim2.new(0, 3, 0.5, -7)
    dot.BackgroundColor3 = Theme.Muted
    dot.BorderSizePixel = 0
    dot.Parent = pill
    Corner(dot, 7)

    local state = default
    local function apply(v)
        if v then
            pill.BackgroundColor3 = Theme.Accent
            dot.BackgroundColor3 = Theme.Text
            dot.Position = UDim2.new(1, -17, 0.5, -7)
        else
            pill.BackgroundColor3 = Theme.Border
            dot.BackgroundColor3 = Theme.Muted
            dot.Position = UDim2.new(0, 3, 0.5, -7)
        end
    end
    apply(default)

    pill.MouseButton1Click:Connect(function()
        state = not state
        apply(state)
        if cb then cb(state) end
    end)

    Themed[#Themed+1] = { kind = "toggle", lbl = lbl, pill = pill, dot = dot, state = function() return state end }
    return { Set = function(v) state = v; apply(v) end, Get = function() return state end, Row = row }
end

-- Slider
local function Slider(parent, text, min, max, default, cb)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 46)
    row.BackgroundTransparency = 1
    row.Parent = parent

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -60, 0, 18)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 13
    lbl.TextColor3 = Theme.Text
    lbl.Parent = row

    local vl = Instance.new("TextLabel")
    vl.Size = UDim2.new(0, 55, 0, 18)
    vl.Position = UDim2.new(1, -55, 0, 0)
    vl.BackgroundTransparency = 1
    vl.Text = string.format("%.2f", default)
    vl.TextXAlignment = Enum.TextXAlignment.Right
    vl.Font = Enum.Font.GothamBold
    vl.TextSize = 13
    vl.TextColor3 = Theme.Accent
    vl.Parent = row

    local hit = Instance.new("Frame")
    hit.Size = UDim2.new(1, 0, 0, 20)
    hit.Position = UDim2.new(0, 0, 0, 22)
    hit.BackgroundColor3 = Theme.Border
    hit.BorderSizePixel = 0
    hit.Parent = row
    Corner(hit, 4)

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(0.5, 0, 1, 0)
    fill.BackgroundColor3 = Theme.Accent
    fill.BorderSizePixel = 0
    fill.Parent = hit
    Corner(fill, 4)

    local value = default
    local function setV(v)
        value = math.clamp(v, min, max)
        local a = (value - min) / (max - min)
        fill.Size = UDim2.new(a, 0, 1, 0)
        vl.Text = string.format("%.2f", value)
        if cb then cb(value) end
    end

    local dragging = false
    local function fromInp(inp)
        local pos, size = hit.AbsolutePosition, hit.AbsoluteSize
        local rel = math.clamp((inp.Position.X - pos.X) / size.X, 0, 1)
        setV(min + (max - min) * rel)
    end

    hit.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            fromInp(inp)
        end
    end)
    UIS.InputChanged:Connect(function(inp)
        if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
            fromInp(inp)
        end
    end)
    UIS.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)

    Themed[#Themed+1] = { kind = "slider", lbl = lbl, valLbl = vl, hit = hit, fill = fill }
    return { Row = row, Set = setV, Get = function() return value end }
end

-- Dropdown
local function Dropdown(parent, options, default, cb)
    local open = false
    local current = default

    local holder = Instance.new("Frame")
    holder.Size = UDim2.new(1, 0, 0, 34)
    holder.BackgroundTransparency = 1
    holder.Parent = parent

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 34)
    btn.BackgroundColor3 = Theme.Card
    btn.TextColor3 = Theme.Text
    btn.Text = default .. "    ▾"
    btn.TextSize = 12
    btn.Font = Enum.Font.GothamMedium
    btn.BorderSizePixel = 0
    btn.AutoButtonColor = false
    btn.Parent = holder
    Corner(btn, 8)

    local list = Instance.new("Frame")
    list.Size = UDim2.new(1, 0, 0, #options * 30)
    list.Position = UDim2.new(0, 0, 0, 36)
    list.BackgroundColor3 = Theme.Card
    list.BorderSizePixel = 0
    list.Visible = false
    list.Parent = holder
    Corner(list, 8)
    Stroke(list, Theme.Border, 1)

    for i, opt in ipairs(options) do
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1, -8, 0, 26)
        b.Position = UDim2.new(0, 4, 0, (i - 1) * 30 + 2)
        b.BackgroundColor3 = Theme.Surface
        b.TextColor3 = Theme.Text
        b.Text = opt
        b.TextSize = 12
        b.Font = Enum.Font.Gotham
        b.BorderSizePixel = 0
        b.AutoButtonColor = false
        b.Parent = list
        Corner(b, 5)
        b.MouseButton1Click:Connect(function()
            current = opt
            btn.Text = current .. "    ▾"
            list.Visible = false
            open = false
            if cb then cb(opt) end
        end)
    end

    btn.MouseButton1Click:Connect(function()
        open = not open
        list.Visible = open
        btn.Text = current .. (open and "    ▴" or "    ▾")
    end)

    Themed[#Themed+1] = { kind = "dropdown", btn = btn, list = list }
end

--========================================================
-- GUI ROOT
--========================================================

local Gui = Instance.new("ScreenGui")
Gui.Name = "S1NGLE_HUB"
Gui.ResetOnSpawn = false
Gui.IgnoreGuiInset = true
Gui.DisplayOrder = 999
Gui.Parent = PlayerGui

-- FOV circles
local FOVFrame = Instance.new("Frame")
FOVFrame.Name = "FOVCircle"
FOVFrame.Size = UDim2.fromOffset(Config.FOV * 2, Config.FOV * 2)
FOVFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
FOVFrame.AnchorPoint = Vector2.new(0.5, 0.5)
FOVFrame.BackgroundTransparency = 1
FOVFrame.BorderSizePixel = 2
FOVFrame.BorderColor3 = Color3.fromRGB(255, 255, 255)
FOVFrame.Visible = false
FOVFrame.Active = false
FOVFrame.Parent = Gui
local FOVCorner = Instance.new("UICorner")
FOVCorner.CornerRadius = UDim.new(0, Config.FOV)
FOVCorner.Parent = FOVFrame

local SilentFOVFrame = Instance.new("Frame")
SilentFOVFrame.Name = "SilentFOVCircle"
SilentFOVFrame.Size = UDim2.fromOffset(Config.SilentFOV * 2, Config.SilentFOV * 2)
SilentFOVFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
SilentFOVFrame.AnchorPoint = Vector2.new(0.5, 0.5)
SilentFOVFrame.BackgroundTransparency = 1
SilentFOVFrame.BorderSizePixel = 2
SilentFOVFrame.BorderColor3 = Color3.fromRGB(220, 40, 60)
SilentFOVFrame.Visible = false
SilentFOVFrame.Active = false
SilentFOVFrame.Parent = Gui
local SilentFOVCorner = Instance.new("UICorner")
SilentFOVCorner.CornerRadius = UDim.new(0, Config.SilentFOV)
SilentFOVCorner.Parent = SilentFOVFrame

local function updateFOVCircles()
    FOVFrame.Size = UDim2.fromOffset(Config.FOV * 2, Config.FOV * 2)
    FOVCorner.CornerRadius = UDim.new(0, Config.FOV)
    SilentFOVFrame.Size = UDim2.fromOffset(Config.SilentFOV * 2, Config.SilentFOV * 2)
    SilentFOVCorner.CornerRadius = UDim.new(0, Config.SilentFOV)
end

-- Floating logo
local Logo = Instance.new("TextButton")
Logo.Name = "RR_Logo"
Logo.Size = UDim2.fromOffset(50, 50)
Logo.Position = UDim2.new(0, 12, 0.5, -25)
Logo.BackgroundColor3 = Theme.Surface
Logo.Text = ""
Logo.BorderSizePixel = 0
Logo.AutoButtonColor = false
Logo.Parent = Gui
Corner(Logo, 25)
local LogoStroke = Stroke(Logo, Theme.Accent, 2)

local LogoText = Instance.new("TextLabel")
LogoText.Size = UDim2.fromScale(1, 1)
LogoText.BackgroundTransparency = 1
LogoText.Text = "S1"
LogoText.Font = Enum.Font.GothamBlack
LogoText.TextSize = 18
LogoText.TextColor3 = Theme.Accent
LogoText.Parent = Logo

-- Main window
local Main = Instance.new("Frame")
Main.Name = "Main"
Main.Size = UDim2.fromOffset(540, 380)
Main.Position = UDim2.new(0.5, 0, 0.5, 0)
Main.AnchorPoint = Vector2.new(0.5, 0.5)
Main.BackgroundColor3 = Theme.BG
Main.BackgroundTransparency = 0.04
Main.BorderSizePixel = 0
Main.Visible = false
Main.Parent = Gui
Corner(Main, 14)
local MainStroke = Stroke(Main, Theme.Border, 1)

local Scale = Instance.new("UIScale")
Scale.Parent = Main
local function updateScale()
    local cam = workspace.CurrentCamera
    if not cam then return end
    local v = cam.ViewportSize
    Scale.Scale = math.max(0.55, math.min(1, (v.X - 20) / 540, (v.Y - 25) / 380))
end
updateScale()
if workspace.CurrentCamera then
    workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
end

-- Header
local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 52)
Header.BackgroundColor3 = Theme.Surface
Header.BorderSizePixel = 0
Header.Parent = Main
Corner(Header, 14)

local HeaderTitle = Instance.new("TextLabel")
HeaderTitle.Size = UDim2.new(0, 200, 1, 0)
HeaderTitle.Position = UDim2.new(0, 16, 0, 0)
HeaderTitle.BackgroundTransparency = 1
HeaderTitle.Text = "S1NGLE HUB"
HeaderTitle.TextXAlignment = Enum.TextXAlignment.Left
HeaderTitle.Font = Enum.Font.GothamBold
HeaderTitle.TextSize = 15
HeaderTitle.TextColor3 = Theme.Text
HeaderTitle.Parent = Header

local VersionBadge = Instance.new("TextLabel")
VersionBadge.Size = UDim2.new(0, 50, 0, 18)
VersionBadge.Position = UDim2.new(1, -110, 0.5, -9)
VersionBadge.BackgroundColor3 = Theme.Card
VersionBadge.Text = "v4.0"
VersionBadge.TextSize = 10
VersionBadge.Font = Enum.Font.GothamBold
VersionBadge.TextColor3 = Theme.Accent
VersionBadge.Parent = Header
Corner(VersionBadge, 4)

local MinButton = Button(Header, "—", UDim2.fromOffset(28, 26), UDim2.new(1, -68, 0.5, -13))
local CloseButton = Button(Header, "✕", UDim2.fromOffset(28, 26), UDim2.new(1, -36, 0.5, -13))

local PlayerBar = Instance.new("Frame")
PlayerBar.Size = UDim2.new(1, -24, 0, 26)
PlayerBar.Position = UDim2.new(0, 12, 0, 58)
PlayerBar.BackgroundTransparency = 1
PlayerBar.Parent = Main

local PlayerDot = Instance.new("Frame")
PlayerDot.Size = UDim2.fromOffset(8, 8)
PlayerDot.Position = UDim2.new(0, 4, 0.5, -4)
PlayerDot.BackgroundColor3 = Theme.Accent
PlayerDot.BorderSizePixel = 0
PlayerDot.Parent = PlayerBar
Corner(PlayerDot, 4)

local PlayerInfo = Instance.new("TextLabel")
PlayerInfo.Size = UDim2.new(1, -24, 1, 0)
PlayerInfo.Position = UDim2.new(0, 18, 0, 0)
PlayerInfo.BackgroundTransparency = 1
PlayerInfo.Text = Player.Name
PlayerInfo.TextXAlignment = Enum.TextXAlignment.Left
PlayerInfo.Font = Enum.Font.GothamMedium
PlayerInfo.TextSize = 12
PlayerInfo.TextColor3 = Theme.Muted
PlayerInfo.Parent = PlayerBar

-- Sidebar
local Sidebar = Instance.new("Frame")
Sidebar.Size = UDim2.new(0, 128, 1, -120)
Sidebar.Position = UDim2.new(0, 12, 0, 88)
Sidebar.BackgroundColor3 = Theme.Surface
Sidebar.BorderSizePixel = 0
Sidebar.Parent = Main
Corner(Sidebar, 10)

local SideLayout = Instance.new("UIListLayout")
SideLayout.Padding = UDim.new(0, 4)
SideLayout.Parent = Sidebar

-- Content
local Content = Instance.new("Frame")
Content.Size = UDim2.new(1, -164, 1, -120)
Content.Position = UDim2.new(0, 152, 0, 88)
Content.BackgroundColor3 = Theme.Surface
Content.BorderSizePixel = 0
Content.ClipsDescendants = true
Content.Parent = Main
Corner(Content, 10)

-- Pages
local Pages = {}

local function CreatePage(name, desc)
    local page = Instance.new("Frame")
    page.Name = name
    page.Size = UDim2.fromScale(1, 1)
    page.BackgroundTransparency = 1
    page.Visible = false
    page.Parent = Content

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -24, 0, 30)
    title.Position = UDim2.new(0, 14, 0, 10)
    title.BackgroundTransparency = 1
    title.Text = name
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Font = Enum.Font.GothamBold
    title.TextSize = 16
    title.TextColor3 = Theme.Text
    title.Parent = page

    local sub = Instance.new("TextLabel")
    sub.Size = UDim2.new(1, -24, 0, 18)
    sub.Position = UDim2.new(0, 14, 0, 38)
    sub.BackgroundTransparency = 1
    sub.Text = desc or ""
    sub.TextXAlignment = Enum.TextXAlignment.Left
    sub.Font = Enum.Font.Gotham
    sub.TextSize = 11
    sub.TextColor3 = Theme.Muted
    sub.Parent = page

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1, -16, 1, -74)
    scroll.Position = UDim2.new(0, 8, 0, 62)
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 3
    scroll.ScrollBarImageColor3 = Theme.Border
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.Parent = page

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 4)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = scroll

    Pages[name] = { Frame = page, Title = title, Desc = sub, Scroll = scroll }
end

CreatePage("Home", "Welcome to S1NGLE HUB")
CreatePage("Combat", "Aimbot, silent aim, target acquisition")
CreatePage("ESP", "Name, HP, boxes")
CreatePage("Movement", "Speed and jump")
CreatePage("Settings", "Theme")

-- Home content
local HomePage = Pages["Home"].Frame
local Avatar = Instance.new("ImageLabel")
Avatar.Size = UDim2.fromOffset(72, 72)
Avatar.Position = UDim2.new(0.5, -36, 0, 10)
Avatar.BackgroundColor3 = Theme.Card
Avatar.BorderSizePixel = 0
Avatar.Parent = HomePage
Corner(Avatar, 36)
local AvatarStroke = Stroke(Avatar, Theme.Accent, 2)

local ok, thumb = pcall(function()
    return Players:GetUserThumbnailAsync(Player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
end)
if ok then Avatar.Image = thumb end

local Welcome = Instance.new("TextLabel")
Welcome.Size = UDim2.new(1, -20, 0, 26)
Welcome.Position = UDim2.new(0, 10, 0, 92)
Welcome.BackgroundTransparency = 1
Welcome.Text = "Welcome, " .. Player.Name
Welcome.TextXAlignment = Enum.TextXAlignment.Center
Welcome.Font = Enum.Font.GothamBold
Welcome.TextSize = 15
Welcome.TextColor3 = Theme.Text
Welcome.Parent = HomePage

local KeylessBadge = Instance.new("TextLabel")
KeylessBadge.Size = UDim2.new(0, 100, 0, 20)
KeylessBadge.Position = UDim2.new(0.5, -50, 0, 122)
KeylessBadge.BackgroundColor3 = Theme.Card
KeylessBadge.Text = "KEYLESS"
KeylessBadge.Font = Enum.Font.GothamBold
KeylessBadge.TextSize = 10
KeylessBadge.TextColor3 = Theme.Accent
KeylessBadge.Parent = HomePage
Corner(KeylessBadge, 4)

-- Navigation
local function ShowPage(name)
    for pn, data in pairs(Pages) do
        data.Frame.Visible = (pn == name)
    end
end

local function SideButton(text, cb)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, -8, 0, 30)
    b.BackgroundColor3 = Theme.Surface
    b.Text = text
    b.TextSize = 12
    b.Font = Enum.Font.GothamMedium
    b.TextColor3 = Theme.Muted
    b.BorderSizePixel = 0
    b.AutoButtonColor = false
    b.Parent = Sidebar
    Corner(b, 6)
    b.MouseButton1Click:Connect(function()
        cb()
        b.BackgroundColor3 = Theme.Accent
        b.TextColor3 = Theme.Text
    end)
    Themed[#Themed+1] = { kind = "sidebtn", btn = b }
    return b
end

local sideButtons = {}
sideButtons.Home = SideButton("Home", function() ShowPage("Home") end)
sideButtons.Combat = SideButton("Combat", function() ShowPage("Combat") end)
sideButtons.ESP = SideButton("ESP", function() ShowPage("ESP") end)
sideButtons.Movement = SideButton("Movement", function() ShowPage("Movement") end)
sideButtons.Settings = SideButton("Settings", function() ShowPage("Settings") end)
ShowPage("Home")

--========================================================
-- COMBAT PAGE
--========================================================

local CombatScroll = Pages["Combat"].Scroll

SectionHeader(CombatScroll, "Aimbot")
Toggle(CombatScroll, "Aimbot", false, function(v) Config.Aimbot = v end)
Toggle(CombatScroll, "Instant Aim", false, function(v) Config.InstantAim = v end)
Toggle(CombatScroll, "Auto Shoot", false, function(v) Config.AutoShoot = v end)
Toggle(CombatScroll, "FOV Circle", true, function(v) Config.FOVCircle = v end)
Slider(CombatScroll, "FOV Radius", 20, 400, 120, function(v) Config.FOV = v; updateFOVCircles() end)
Slider(CombatScroll, "Smoothness", 0.05, 1, 0.25, function(v) Config.Smoothness = v end)

SectionHeader(CombatScroll, "Silent Aim")
local silentToggle = Toggle(CombatScroll, "Silent Aim", false, function(v)
    Config.SilentAim = v
    if v then installSilentAim() end
end)
Toggle(CombatScroll, "Silent FOV Circle", true, function(v) Config.SilentCircle = v end)
Slider(CombatScroll, "Silent FOV", 40, 600, 150, function(v)
    Config.SilentFOV = v
    updateFOVCircles()
end)

SectionHeader(CombatScroll, "Target")
Dropdown(CombatScroll, {"Head", "HumanoidRootPart", "UpperTorso"}, "Head", function(v) Config.AimPart = v end)
Toggle(CombatScroll, "Team Check", false, function(v) Config.TeamCheck = v end)
Toggle(CombatScroll, "Wall Check", false, function(v) Config.WallCheck = v end)

--========================================================
-- ESP PAGE
--========================================================

local ESPScroll = Pages["ESP"].Scroll
SectionHeader(ESPScroll, "Overlay")
Toggle(ESPScroll, "ESP", false, function(v)
    Config.ESP = v
    if not v then clearESP() end
end)
Toggle(ESPScroll, "Names", true, function(v) Config.ESPNames = v end)
Toggle(ESPScroll, "HP", true, function(v) Config.ESPHealth = v end)
Toggle(ESPScroll, "Boxes", true, function(v) Config.ESPBoxes = v end)

--========================================================
-- MOVEMENT PAGE
--========================================================

local MoveScroll = Pages["Movement"].Scroll
SectionHeader(MoveScroll, "Character")
Slider(MoveScroll, "Walk Speed", 16, 200, 16, function(v)
    Config.Speed = v
    local hum = Player.Character and Player.Character:FindFirstChildOfClass("Humanoid")
    if hum then hum.WalkSpeed = v end
end)
Slider(MoveScroll, "Jump Power", 50, 500, 50, function(v)
    Config.JumpPower = v
    local hum = Player.Character and Player.Character:FindFirstChildOfClass("Humanoid")
    if hum then hum.UseJumpPower = true; hum.JumpPower = v end
end)
Toggle(MoveScroll, "Infinite Jump", false, function(v) Config.InfiniteJump = v end)

--========================================================
-- SETTINGS PAGE
--========================================================

local SettingsScroll = Pages["Settings"].Scroll
SectionHeader(SettingsScroll, "Appearance")
Dropdown(SettingsScroll, {"Midnight", "Light", "Purple"}, "Midnight", function(name)
    Theme = Themes[name]

    Main.BackgroundColor3 = Theme.BG
    Header.BackgroundColor3 = Theme.Surface
    Sidebar.BackgroundColor3 = Theme.Surface
    Content.BackgroundColor3 = Theme.Surface
    MainStroke.Color = Theme.Border
    Logo.BackgroundColor3 = Theme.Surface
    LogoStroke.Color = Theme.Accent
    LogoText.TextColor3 = Theme.Accent
    HeaderTitle.TextColor3 = Theme.Text
    VersionBadge.BackgroundColor3 = Theme.Card
    VersionBadge.TextColor3 = Theme.Accent
    PlayerInfo.TextColor3 = Theme.Muted
    PlayerDot.BackgroundColor3 = Theme.Accent
    Avatar.BackgroundColor3 = Theme.Card
    AvatarStroke.Color = Theme.Accent
    Welcome.TextColor3 = Theme.Text
    KeylessBadge.BackgroundColor3 = Theme.Card
    KeylessBadge.TextColor3 = Theme.Accent

    for _, data in pairs(Pages) do
        data.Title.TextColor3 = Theme.Text
        data.Desc.TextColor3 = Theme.Muted
    end

    for _, b in ipairs({MinButton, CloseButton}) do
        b.BackgroundColor3 = Theme.Card
        b.TextColor3 = Theme.Text
    end

    for _, el in ipairs(Themed) do
        if el.kind == "toggle" then
            el.lbl.TextColor3 = Theme.Text
            local s = el.state()
            el.pill.BackgroundColor3 = s and Theme.Accent or Theme.Border
            el.dot.BackgroundColor3 = s and Theme.Text or Theme.Muted
        elseif el.kind == "slider" then
            el.lbl.TextColor3 = Theme.Text
            el.valLbl.TextColor3 = Theme.Accent
            el.hit.BackgroundColor3 = Theme.Border
            el.fill.BackgroundColor3 = Theme.Accent
        elseif el.kind == "dropdown" then
            el.btn.BackgroundColor3 = Theme.Card
            el.btn.TextColor3 = Theme.Text
            el.list.BackgroundColor3 = Theme.Card
        elseif el.kind == "sidebtn" then
            el.btn.BackgroundColor3 = Theme.Surface
            el.btn.TextColor3 = Theme.Muted
        elseif el.kind == "section" then
            el.bar.BackgroundColor3 = Theme.Accent
            el.lbl.TextColor3 = Theme.Muted
        end
    end
end)

--========================================================
-- WINDOW CONTROLS
--========================================================

Logo.MouseButton1Click:Connect(function()
    Main.Visible = not Main.Visible
    if Main.Visible then
        updateScale()
        Main.Size = UDim2.fromOffset(510, 355)
        TweenService:Create(Main, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(540, 380) }):Play()
    end
end)
CloseButton.MouseButton1Click:Connect(function() Main.Visible = false end)

local Minimized = false
MinButton.MouseButton1Click:Connect(function()
    Minimized = not Minimized
    Sidebar.Visible = not Minimized
    Content.Visible = not Minimized
    PlayerBar.Visible = not Minimized
    Main:TweenSize(
        Minimized and UDim2.fromOffset(540, 56) or UDim2.fromOffset(540, 380),
        Enum.EasingDirection.Out, Enum.EasingStyle.Quad, 0.2, true
    )
end)

-- Drag
local Dragging = false
local DragStart, StartPos
Header.InputBegan:Connect(function(inp)
    if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
        Dragging = true
        DragStart = inp.Position
        StartPos = Main.Position
    end
end)
UIS.InputChanged:Connect(function(inp)
    if not Dragging then return end
    if inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch then
        local d = inp.Position - DragStart
        Main.Position = UDim2.new(StartPos.X.Scale, StartPos.X.Offset + d.X, StartPos.Y.Scale, StartPos.Y.Offset + d.Y)
    end
end)
UIS.InputEnded:Connect(function(inp)
    if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
        Dragging = false
    end
end)

--========================================================
-- MAIN LOOP
--========================================================

local lastShot = 0
local function click()
    pcall(function()
        if mouse1click then mouse1click() else VirtualUser:ClickButton1(Vector2.new(0, 0)) end
    end)
end

RunService.RenderStepped:Connect(function()
    if not Camera then Camera = workspace.CurrentCamera end

    local silentTarget = getBestTarget(Config.SilentFOV)
    _G._s1ngleTarget = silentTarget

    local aimTarget = getBestTarget(Config.FOV)

    if Config.ESP then
        for player, obj in pairs(espObjects) do
            local char = obj.Character
            if not char or not char.Parent then continue end
            local hum = char:FindFirstChildOfClass("Humanoid")
            if not hum then continue end
            obj.NameLabel.Visible = Config.ESPNames
            if Config.ESPHealth then
                obj.HealthLabel.Visible = true
                obj.HealthLabel.Text = math.floor(hum.Health) .. " HP"
            else
                obj.HealthLabel.Visible = false
            end
            if obj.Box then
                local head = char:FindFirstChild("Head")
                local root = char:FindFirstChild("HumanoidRootPart")
                if head and root then
                    local top = head.Position + Vector3.new(0, 0.5, 0)
                    local bottom = root.Position - Vector3.new(0, 3, 0)
                    local topScreen, topOn = Camera:WorldToViewportPoint(top)
                    local bottomScreen, bottomOn = Camera:WorldToViewportPoint(bottom)
                    if topOn and bottomOn then
                        local h = bottomScreen.Y - topScreen.Y
                        local w = h * 0.55
                        obj.Box.Size = Vector2.new(w, h)
                        obj.Box.Position = Vector2.new(topScreen.X - w / 2, topScreen.Y)
                        obj.Box.Visible = Config.ESPBoxes
                    else
                        obj.Box.Visible = false
                    end
                else
                    obj.Box.Visible = false
                end
            end
        end
    end

    FOVFrame.Visible = (Config.Aimbot and Config.FOVCircle)
    SilentFOVFrame.Visible = (Config.SilentAim and Config.SilentCircle)

    if Config.Aimbot and aimTarget then
        local desired = CFrame.new(Camera.CFrame.Position, aimTarget.part.Position)
        if Config.InstantAim then Camera.CFrame = desired
        else Camera.CFrame = Camera.CFrame:Lerp(desired, Config.Smoothness) end
        if Config.AutoShoot and os.clock() - lastShot > 0.1 then
            lastShot = os.clock()
            click()
        end
    end
end)

workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    Camera = workspace.CurrentCamera
end)

Main.Visible = false
print("S1NGLE HUB v4.0 loaded")
