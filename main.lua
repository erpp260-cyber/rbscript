--========================================================
-- S1NGLE HUB v3.3 | SILENT AIM FIX + SEPARATE FOV + SIMPLE ESP
--========================================================

local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local TweenService=game:GetService("TweenService")
local RunService=game:GetService("RunService")
local VirtualUser=game:GetService("VirtualUser")
local Player=Players.LocalPlayer
local PlayerGui=Player:WaitForChild("PlayerGui")
local Camera=workspace.CurrentCamera

local Old=PlayerGui:FindFirstChild("S1NGLE_HUB")
if Old then Old:Destroy() end

local Themes={
["Red & Black"]={BG=Color3.fromRGB(13,13,16),Panel=Color3.fromRGB(27,27,32),Accent=Color3.fromRGB(200,25,45),Text=Color3.fromRGB(255,255,255),Muted=Color3.fromRGB(155,155,165)},
["White & Black"]={BG=Color3.fromRGB(8,8,8),Panel=Color3.fromRGB(32,32,32),Accent=Color3.fromRGB(245,245,245),Text=Color3.fromRGB(255,255,255),Muted=Color3.fromRGB(175,175,175)},
["Black & Purple"]={BG=Color3.fromRGB(7,5,13),Panel=Color3.fromRGB(24,18,37),Accent=Color3.fromRGB(155,75,255),Text=Color3.fromRGB(255,255,255),Muted=Color3.fromRGB(170,155,190)}}
local Theme=Themes["Red & Black"]

local Config={
ESP=false,ESPNames=true,ESPHealth=true,
Aimbot=false,InstantAim=false,AutoShoot=false,
SilentAim=false,SilentFOV=150,SilentCircle=true,
AimPart="Head",Smoothness=0.25,FOV=120,FOVCircle=true,
TeamCheck=false,WallCheck=false,
Speed=16,JumpPower=50,InfiniteJump=false}
_G._s1ngleConfig=Config
_G._s1ngleTarget=nil

local function getAimPoint()
if UIS.TouchEnabled and not UIS.KeyboardEnabled then
local vp=Camera.ViewportSize; return Vector2.new(vp.X/2,vp.Y/2)
end
return UIS:GetMouseLocation()
end

local function getBestTarget(fovOverride)
local fov=fovOverride or Config.FOV
local best,bestDist=nil,math.huge
local aimPoint=getAimPoint()
for _,p in pairs(Players:GetPlayers()) do
if p==Player then continue end
if Config.TeamCheck and p.Team and p.Team==Player.Team then continue end
local char=p.Character; if not char then continue end
local humanoid=char:FindFirstChildOfClass("Humanoid")
if not humanoid or humanoid.Health<=0 then continue end
local part=char:FindFirstChild(Config.AimPart) or char:FindFirstChild("HumanoidRootPart")
if not part then continue end
local screenPos,onScreen=Camera:WorldToViewportPoint(part.Position)
if not onScreen then continue end
local dist=(Vector2.new(screenPos.X,screenPos.Y)-aimPoint).Magnitude
if dist>fov then continue end
if Config.WallCheck then
local params=RaycastParams.new()
params.FilterDescendantsInstances={Player.Character,char}
params.FilterType=Enum.RaycastFilterType.Exclude
local res=workspace:Raycast(Camera.CFrame.Position,part.Position-Camera.CFrame.Position,params)
if res then continue end
end
if dist<bestDist then bestDist=dist; best={player=p,part=part} end
end
return best
end

--========================================================
-- SILENT AIM: Camera.CFrame + Mouse.Hit/Target hook
--========================================================

local silentHooked=false
local inSilentHook=false

local function installSilentAim()
if silentHooked then return end
silentHooked=true
if not getrawmetatable then return end
local ok,err=pcall(function()
local mt=getrawmetatable(game)
local oldIndex=mt.__index
if setreadonly then setreadonly(mt,false) end
mt.__index=newcclosure(function(self,key)
if inSilentHook then return oldIndex(self,key) end
local cfg=_G._s1ngleConfig
if cfg and cfg.SilentAim then
local target=_G._s1ngleTarget
if target and target.part and target.part.Parent then
if self==workspace.CurrentCamera and key=="CFrame" then
inSilentHook=true
local realCF=oldIndex(workspace.CurrentCamera,"CFrame")
inSilentHook=false
return CFrame.new(realCF.Position,target.part.Position)
end
if self==Player:GetMouse() then
if key=="Hit" then
inSilentHook=true
local realHit=oldIndex(self,"Hit")
inSilentHook=false
return CFrame.new(realHit.Position,target.part.Position)
elseif key=="Target" then
return target.part
end
end
end
end
return oldIndex(self,key)
end)
if setreadonly then setreadonly(mt,true) end
end)
if not ok then warn("silent aim hook failed: "..tostring(err)) end
end

--========================================================
-- SIMPLE ESP: name + HP
--========================================================

local espObjects={}
local function clearESP()
for _,obj in pairs(espObjects) do
if obj.Billboard then obj.Billboard:Destroy() end
end
espObjects={}
end

local function createESP(player)
if player==Player then return end
local char=player.Character; if not char then return end
local humanoid=char:FindFirstChildOfClass("Humanoid"); if not humanoid then return end
local head=char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
if not head then return end
local bb=Instance.new("BillboardGui")
bb.Name="QueESP"
bb.Size=UDim2.new(0,180,0,34)
bb.StudsOffset=Vector3.new(0,2.8,0)
bb.AlwaysOnTop=true
bb.Adornee=head
bb.Parent=head
local nl=Instance.new("TextLabel")
nl.Size=UDim2.new(1,0,0,18); nl.BackgroundTransparency=1; nl.Text=player.Name
nl.TextColor3=Color3.fromRGB(255,255,255); nl.TextStrokeTransparency=0
nl.Font=Enum.Font.SourceSansBold; nl.TextSize=15; nl.Parent=bb
local hl=Instance.new("TextLabel")
hl.Size=UDim2.new(1,0,0,16); hl.Position=UDim2.new(0,0,0,18); hl.BackgroundTransparency=1
hl.TextColor3=Color3.fromRGB(255,80,80); hl.TextStrokeTransparency=0
hl.Font=Enum.Font.SourceSansBold; hl.TextSize=13; hl.Parent=bb
espObjects[player]={Character=char,Billboard=bb,NameLabel=nl,HealthLabel=hl}
end

local function removeESP(player)
local obj=espObjects[player]; if not obj then return end
if obj.Billboard then obj.Billboard:Destroy() end
espObjects[player]=nil
end

local function updateESPObjects()
if not Config.ESP then if next(espObjects) then clearESP() end return end
for _,p in pairs(Players:GetPlayers()) do
if p==Player then continue end
local obj=espObjects[p]
if obj and (obj.Character~=p.Character or not obj.Billboard.Parent) then removeESP(p) end
if not espObjects[p] then createESP(p) end
end
end

local function hookChar(p)
if p==Player then return end
p.CharacterAdded:Connect(function()
task.wait(0.5)
if Config.ESP then removeESP(p); createESP(p) end
end)
end
for _,p in pairs(Players:GetPlayers()) do hookChar(p) end
Players.PlayerAdded:Connect(hookChar)
Players.PlayerRemoving:Connect(function(p) removeESP(p) end)
task.spawn(function() while task.wait(0.3) do updateESPObjects() end end)

RunService.RenderStepped:Connect(function()
if not Config.ESP then return end
for player,obj in pairs(espObjects) do
local char=obj.Character
if not char or not char.Parent then continue end
local hum=char:FindFirstChildOfClass("Humanoid")
if not hum then continue end
obj.NameLabel.Visible=Config.ESPNames
if Config.ESPHealth then
obj.HealthLabel.Visible=true
obj.HealthLabel.Text=math.floor(hum.Health).." HP"
else
obj.HealthLabel.Visible=false
end
end
end)

--========================================================
-- MOVEMENT
--========================================================

UIS.JumpRequest:Connect(function()
if Config.InfiniteJump then
local char=Player.Character
if char and char:FindFirstChildOfClass("Humanoid") then
char:FindFirstChildOfClass("Humanoid"):ChangeState(Enum.HumanoidStateType.Jumping)
end end end)

Player.CharacterAdded:Connect(function(char)
task.wait(1)
local hum=char:FindFirstChildOfClass("Humanoid")
if hum then hum.WalkSpeed=Config.Speed; hum.UseJumpPower=true; hum.JumpPower=Config.JumpPower end
end)

--========================================================
-- GUI HELPERS
--========================================================

local ThemedElements={}
local function Corner(obj,r) local c=Instance.new("UICorner"); c.CornerRadius=UDim.new(0,r); c.Parent=obj; return c end
local function Outline(obj,col,t) local s=Instance.new("UIStroke"); s.Color=col; s.Thickness=t or 1; s.Parent=obj; return s end
local function Label(parent,text,size,pos,fs)
local l=Instance.new("TextLabel")
l.BackgroundTransparency=1; l.Size=size; l.Position=pos; l.Text=text
l.Font=Enum.Font.GothamBold; l.TextSize=fs or 14; l.TextColor3=Theme.Text; l.Parent=parent
return l
end
local function Button(parent,text,size,pos)
local b=Instance.new("TextButton")
b.Size=size; b.Position=pos; b.BackgroundColor3=Theme.Panel; b.TextColor3=Theme.Text
b.Text=text; b.TextSize=12; b.Font=Enum.Font.GothamBold; b.BorderSizePixel=0
b.AutoButtonColor=true; b.Parent=parent; Corner(b,7)
return b
end

local function Toggle(parent,text,default,cb)
local row=Instance.new("Frame")
row.Size=UDim2.new(1,0,0,30); row.BackgroundTransparency=1; row.Parent=parent
local lbl=Instance.new("TextLabel")
lbl.Size=UDim2.new(1,-60,1,0); lbl.BackgroundTransparency=1; lbl.Text=text
lbl.TextXAlignment=Enum.TextXAlignment.Left; lbl.Font=Enum.Font.Gotham
lbl.TextSize=13; lbl.TextColor3=Theme.Text; lbl.Parent=row
local pill=Instance.new("TextButton")
pill.Size=UDim2.new(0,44,0,22); pill.Position=UDim2.new(1,-44,0.5,-11)
pill.BackgroundColor3=Theme.BG; pill.BorderSizePixel=0; pill.Text=""
pill.AutoButtonColor=false; pill.Parent=row; Corner(pill,11)
local dot=Instance.new("Frame")
dot.Size=UDim2.new(0,18,0,18); dot.Position=UDim2.new(0,2,0.5,-9)
dot.BackgroundColor3=Theme.Muted; dot.BorderSizePixel=0; dot.Parent=pill; Corner(dot,9)
local state=default
local function apply(v)
if v then pill.BackgroundColor3=Theme.Accent; dot.BackgroundColor3=Theme.Text; dot.Position=UDim2.new(1,-20,0.5,-9)
else pill.BackgroundColor3=Theme.BG; dot.BackgroundColor3=Theme.Muted; dot.Position=UDim2.new(0,2,0.5,-9) end
end
apply(default)
pill.MouseButton1Click:Connect(function() state=not state; apply(state); if cb then cb(state) end end)
ThemedElements[#ThemedElements+1]={kind="toggle",lbl=lbl,pill=pill,dot=dot,state=function() return state end}
return { Set=function(v) state=v; apply(v) end, Get=function() return state end, Row=row }
end

local function Slider(parent,text,min,max,default,cb)
local row=Instance.new("Frame")
row.Size=UDim2.new(1,0,0,44); row.BackgroundTransparency=1; row.Parent=parent
local lbl=Instance.new("TextLabel")
lbl.Size=UDim2.new(1,-70,0,18); lbl.BackgroundTransparency=1; lbl.Text=text
lbl.TextXAlignment=Enum.TextXAlignment.Left; lbl.Font=Enum.Font.Gotham
lbl.TextSize=13; lbl.TextColor3=Theme.Text; lbl.Parent=row
local vl=Instance.new("TextLabel")
vl.Size=UDim2.new(0,65,0,18); vl.Position=UDim2.new(1,-65,0,0); vl.BackgroundTransparency=1
vl.Text=string.format("%.2f",default); vl.TextXAlignment=Enum.TextXAlignment.Right
vl.Font=Enum.Font.GothamBold; vl.TextSize=13; vl.TextColor3=Theme.Accent; vl.Parent=row
local hit=Instance.new("Frame")
hit.Size=UDim2.new(1,0,0,22); hit.Position=UDim2.new(0,0,0,22)
hit.BackgroundColor3=Theme.BG; hit.BackgroundTransparency=0.5; hit.BorderSizePixel=0; hit.Parent=row; Corner(hit,3)
local fill=Instance.new("Frame")
fill.Size=UDim2.new(0.5,0,1,0); fill.BackgroundColor3=Theme.Accent; fill.BorderSizePixel=0; fill.Parent=hit; Corner(fill,3)
local value=default
local function setV(v)
value=math.clamp(v,min,max)
local a=(value-min)/(max-min)
fill.Size=UDim2.new(a,0,1,0); vl.Text=string.format("%.2f",value)
if cb then cb(value) end
end
local dragging=false
local function fromInp(inp)
local pos,size=hit.AbsolutePosition,hit.AbsoluteSize
local rel=math.clamp((inp.Position.X-pos.X)/size.X,0,1)
setV(min+(max-min)*rel)
end
hit.InputBegan:Connect(function(inp)
if inp.UserInputType==Enum.UserInputType.MouseButton1 or inp.UserInputType==Enum.UserInputType.Touch then dragging=true; fromInp(inp) end
end)
UIS.InputChanged:Connect(function(inp)
if dragging and (inp.UserInputType==Enum.UserInputType.MouseMovement or inp.UserInputType==Enum.UserInputType.Touch) then fromInp(inp) end
end)
UIS.InputEnded:Connect(function(inp)
if inp.UserInputType==Enum.UserInputType.MouseButton1 or inp.UserInputType==Enum.UserInputType.Touch then dragging=false end
end)
ThemedElements[#ThemedElements+1]={kind="slider",lbl=lbl,valLbl=vl,hit=hit,fill=fill}
return { Row=row, Set=setV, Get=function() return value end }
end

local function Dropdown(parent,options,default,cb)
local open=false; local current=default
local holder=Instance.new("Frame")
holder.Size=UDim2.new(1,0,0,34); holder.BackgroundTransparency=1; holder.Parent=parent
local btn=Instance.new("TextButton")
btn.Size=UDim2.new(1,0,0,34); btn.BackgroundColor3=Theme.BG; btn.TextColor3=Theme.Text
btn.Text=default.."    ▼"; btn.TextSize=13; btn.Font=Enum.Font.Gotham
btn.BorderSizePixel=0; btn.AutoButtonColor=true; btn.Parent=holder; Corner(btn,6)
local list=Instance.new("Frame")
list.Size=UDim2.new(1,0,0,#options*30); list.Position=UDim2.new(0,0,0,34)
list.BackgroundColor3=Theme.BG; list.BorderSizePixel=0; list.Visible=false; list.Parent=holder
Corner(list,6); Outline(list,Theme.Accent,1)
for i,opt in ipairs(options) do
local b=Instance.new("TextButton")
b.Size=UDim2.new(1,-8,0,28); b.Position=UDim2.new(0,4,0,(i-1)*30+2)
b.BackgroundColor3=Theme.Panel; b.TextColor3=Theme.Text; b.Text=opt
b.TextSize=12; b.Font=Enum.Font.Gotham; b.BorderSizePixel=0; b.Parent=list; Corner(b,4)
b.MouseButton1Click:Connect(function()
current=opt; btn.Text=current.."    ▼"; list.Visible=false; open=false
if cb then cb(opt) end
end)
end
btn.MouseButton1Click:Connect(function()
open=not open; list.Visible=open
btn.Text=current..(open and "    ▲" or "    ▼")
end)
ThemedElements[#ThemedElements+1]={kind="dropdown",btn=btn,list=list}
end

--========================================================
-- GUI ROOT + FOV CIRCLES + LOGO
--========================================================

local Gui=Instance.new("ScreenGui")
Gui.Name="S1NGLE_HUB"; Gui.ResetOnSpawn=false; Gui.IgnoreGuiInset=true
Gui.DisplayOrder=999; Gui.Parent=PlayerGui

local FOVFrame=Instance.new("Frame")
FOVFrame.Name="FOVCircle"
FOVFrame.Size=UDim2.fromOffset(Config.FOV*2,Config.FOV*2)
FOVFrame.Position=UDim2.new(0.5,0,0.5,0)
FOVFrame.AnchorPoint=Vector2.new(0.5,0.5)
FOVFrame.BackgroundTransparency=1; FOVFrame.BorderSizePixel=2
FOVFrame.BorderColor3=Color3.fromRGB(255,255,255)
FOVFrame.Visible=false; FOVFrame.Active=false; FOVFrame.Parent=Gui
local FOVCorner=Instance.new("UICorner")
FOVCorner.CornerRadius=UDim.new(0,Config.FOV); FOVCorner.Parent=FOVFrame

local SilentFOVFrame=Instance.new("Frame")
SilentFOVFrame.Name="SilentFOVCircle"
SilentFOVFrame.Size=UDim2.fromOffset(Config.SilentFOV*2,Config.SilentFOV*2)
SilentFOVFrame.Position=UDim2.new(0.5,0,0.5,0)
SilentFOVFrame.AnchorPoint=Vector2.new(0.5,0.5)
SilentFOVFrame.BackgroundTransparency=1; SilentFOVFrame.BorderSizePixel=2
SilentFOVFrame.BorderColor3=Color3.fromRGB(255,80,80)
SilentFOVFrame.Visible=false; SilentFOVFrame.Active=false; SilentFOVFrame.Parent=Gui
local SilentFOVCorner=Instance.new("UICorner")
SilentFOVCorner.CornerRadius=UDim.new(0,Config.SilentFOV); SilentFOVCorner.Parent=SilentFOVFrame

local function updateFOVCircles()
FOVFrame.Size=UDim2.fromOffset(Config.FOV*2,Config.FOV*2)
FOVCorner.CornerRadius=UDim.new(0,Config.FOV)
SilentFOVFrame.Size=UDim2.fromOffset(Config.SilentFOV*2,Config.SilentFOV*2)
SilentFOVCorner.CornerRadius=UDim.new(0,Config.SilentFOV)
end

local Logo=Instance.new("TextButton")
Logo.Name="RR_Logo"; Logo.Size=UDim2.fromOffset(54,54)
Logo.Position=UDim2.new(0,12,0.5,-27)
Logo.BackgroundColor3=Theme.BG; Logo.Text=""
Logo.BorderSizePixel=0; Logo.Parent=Gui; Corner(Logo,50)
local LogoStroke=Outline(Logo,Theme.Accent,2)
local Arc=Instance.new("Frame")
Arc.Size=UDim2.fromScale(1,0.48); Arc.BackgroundTransparency=1; Arc.Parent=Logo
local LogoLetters={}
for i,ch in ipairs({"S","1","N","G","L","E"}) do
local angle=math.rad(-50+(i-1)*20)
local letter=Instance.new("TextLabel")
letter.BackgroundTransparency=1; letter.Size=UDim2.fromOffset(11,12)
letter.AnchorPoint=Vector2.new(0.5,0.5)
letter.Position=UDim2.new(0.5+math.sin(angle)*0.37,0,0.88-math.cos(angle)*0.43,0)
letter.Rotation=math.deg(angle)*0.7; letter.Text=ch; letter.TextSize=7
letter.Font=Enum.Font.GothamBlack; letter.TextColor3=Theme.Accent; letter.Parent=Arc
table.insert(LogoLetters,letter)
end
local RR=Label(Logo,"RR",UDim2.new(1,0,0,30),UDim2.new(0,0,0,23),21)
RR.Font=Enum.Font.GothamBlack; RR.TextXAlignment=Enum.TextXAlignment.Center

local Main=Instance.new("Frame")
Main.Name="Main"; Main.Size=UDim2.fromOffset(520,360)
Main.Position=UDim2.new(0.5,0,0.5,0); Main.AnchorPoint=Vector2.new(0.5,0.5)
Main.BackgroundColor3=Theme.BG; Main.BackgroundTransparency=0.08
Main.BorderSizePixel=0; Main.Visible=false; Main.Parent=Gui; Corner(Main,12)
local MainStroke=Outline(Main,Theme.Accent,1.5)

local Scale=Instance.new("UIScale"); Scale.Parent=Main
local function updateScale()
local cam=workspace.CurrentCamera; if not cam then return end
local v=cam.ViewportSize
Scale.Scale=math.max(0.55,math.min(1,(v.X-20)/520,(v.Y-25)/360))
end
updateScale()
if workspace.CurrentCamera then
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
end

local Header=Instance.new("Frame")
Header.Size=UDim2.new(1,0,0,46); Header.BackgroundColor3=Theme.Panel
Header.BorderSizePixel=0; Header.Parent=Main; Corner(Header,12)
local HeaderTitle=Label(Header,"S1NGLE HUB",UDim2.new(0,140,1,0),UDim2.new(0,13,0,0),16)
local TierBadge=Label(Header,"v3.3",UDim2.new(0,90,1,0),UDim2.new(0,140,0,0),10)
TierBadge.TextColor3=Theme.Accent
local MinButton=Button(Header,"—",UDim2.fromOffset(30,28),UDim2.new(1,-72,0,9))
local CloseButton=Button(Header,"X",UDim2.fromOffset(30,28),UDim2.new(1,-36,0,9))
local PlayerInfo=Label(Main,"PLAYER: "..Player.Name,UDim2.new(1,-25,0,22),UDim2.new(0,13,0,49),11)
PlayerInfo.TextColor3=Theme.Muted

local Sidebar=Instance.new("Frame")
Sidebar.Size=UDim2.new(0,122,1,-86); Sidebar.Position=UDim2.new(0,9,0,77)
Sidebar.BackgroundColor3=Theme.Panel; Sidebar.BorderSizePixel=0; Sidebar.Parent=Main; Corner(Sidebar,9)
local Content=Instance.new("Frame")
Content.Size=UDim2.new(1,-143,1,-86); Content.Position=UDim2.new(0,134,0,77)
Content.BackgroundColor3=Theme.Panel; Content.BorderSizePixel=0
Content.ClipsDescendants=true; Content.Parent=Main; Corner(Content,9)

local Pages={}
local function CreatePage(name)
local page=Instance.new("Frame")
page.Name=name; page.Size=UDim2.fromScale(1,1); page.BackgroundTransparency=1
page.Visible=false; page.Parent=Content
local title=Label(page,name,UDim2.new(1,-24,0,34),UDim2.new(0,12,0,12),18)
local desc=Label(page,"",UDim2.new(1,-24,0,34),UDim2.new(0,12,0,49),11)
desc.Font=Enum.Font.Gotham; desc.TextWrapped=true
desc.TextYAlignment=Enum.TextYAlignment.Top; desc.TextColor3=Theme.Muted
local scroll=Instance.new("ScrollingFrame")
scroll.Size=UDim2.new(1,-24,1,-92); scroll.Position=UDim2.new(0,12,0,86)
scroll.BackgroundTransparency=1; scroll.BorderSizePixel=0
scroll.ScrollBarThickness=3; scroll.ScrollBarImageColor3=Theme.Accent
scroll.CanvasSize=UDim2.new(0,0,0,0); scroll.AutomaticCanvasSize=Enum.AutomaticSize.Y
scroll.Parent=page
local layout=Instance.new("UIListLayout")
layout.Padding=UDim.new(0,5); layout.SortOrder=Enum.SortOrder.LayoutOrder; layout.Parent=scroll
Pages[name]={Frame=page,Title=title,Description=desc,Scroll=scroll}
end
CreatePage("HOME"); CreatePage("COMBAT"); CreatePage("ESP"); CreatePage("MOVEMENT"); CreatePage("SETTINGS")

local HomePage=Pages["HOME"].Frame
local Avatar=Instance.new("ImageLabel")
Avatar.Size=UDim2.fromOffset(76,76); Avatar.Position=UDim2.new(0.5,-38,0,12)
Avatar.BackgroundColor3=Theme.BG; Avatar.BorderSizePixel=0; Avatar.Parent=HomePage; Corner(Avatar,50)
local AvatarStroke=Outline(Avatar,Theme.Accent,2)
local ok,thumb=pcall(function()
return Players:GetUserThumbnailAsync(Player.UserId,Enum.ThumbnailType.HeadShot,Enum.ThumbnailSize.Size150x150)
end)
if ok then Avatar.Image=thumb end
local Welcome=Label(HomePage,"Welcome to S1NGLE HUB",UDim2.new(1,-20,0,30),UDim2.new(0,10,0,100),16)
Welcome.TextXAlignment=Enum.TextXAlignment.Center
local Username=Label(HomePage,Player.Name,UDim2.new(1,-20,0,25),UDim2.new(0,10,0,134),13)
Username.TextXAlignment=Enum.TextXAlignment.Center; Username.TextColor3=Theme.Muted
local UserTier=Label(HomePage,"KEYLESS • v3.3",UDim2.new(1,-20,0,25),UDim2.new(0,10,0,163),12)
UserTier.TextXAlignment=Enum.TextXAlignment.Center; UserTier.TextColor3=Theme.Accent

Pages["COMBAT"].Description.Text="Aimbot, silent aim, target settings."
Pages["ESP"].Description.Text="Name and HP above players."
Pages["MOVEMENT"].Description.Text="Speed and jump."
Pages["SETTINGS"].Description.Text="Theme."

local function ShowPage(name)
for pn,data in pairs(Pages) do data.Frame.Visible=(pn==name) end
end
local function SideButton(text,y,cb)
local b=Button(Sidebar,text,UDim2.new(1,-12,0,34),UDim2.new(0,6,0,y))
b.MouseButton1Click:Connect(cb); return b
end
SideButton("HOME",8,function() ShowPage("HOME") end)
SideButton("COMBAT",50,function() ShowPage("COMBAT") end)
SideButton("ESP",92,function() ShowPage("ESP") end)
SideButton("MOVEMENT",134,function() ShowPage("MOVEMENT") end)
SideButton("SETTINGS",176,function() ShowPage("SETTINGS") end)
ShowPage("HOME")

--========================================================
-- COMBAT PAGE — Silent Aim expands into its own FOV controls
--========================================================

local CombatScroll=Pages["COMBAT"].Scroll

-- helper: create a sub-row that lives inside the scroll and is hidden until parent is enabled
local function makeSilentSubRow()
local row=Instance.new("Frame")
row.Name="SilentSubRow"
row.Size=UDim2.new(1,0,0,44)
row.BackgroundTransparency=1
row.Visible=false
row.Parent=CombatScroll
-- placeholder to keep order; we'll add slider+toggle as children below
local layout=Instance.new("UIListLayout")
layout.Padding=UDim.new(0,3)
layout.Parent=row
Slider(row,"Silent FOV",40,600,150,function(v)
Config.SilentFOV=v
updateFOVCircles()
end)
Toggle(row,"Silent FOV Circle",true,function(v) Config.SilentCircle=v end)
-- grow height dynamically
row.AutomaticSize=Enum.AutomaticSize.Y
return row
end

local silentSubRow=makeSilentSubRow()

Toggle(CombatScroll,"Aimbot",false,function(v) Config.Aimbot=v end)
Toggle(CombatScroll,"Instant Aim",false,function(v) Config.InstantAim=v end)
Toggle(CombatScroll,"Auto Shoot",false,function(v) Config.AutoShoot=v end)
Toggle(CombatScroll,"FOV Circle",true,function(v) Config.FOVCircle=v end)

-- Silent Aim: main toggle with sub-row wired below it
local silentToggle
silentToggle=Toggle(CombatScroll,"Silent Aim",false,function(v)
Config.SilentAim=v
if v then
installSilentAim()
silentSubRow.Visible=true
silentSubRow.LayoutOrder=9999
else
silentSubRow.Visible=false
end
end)
-- parent the sub-row to the scroll, positioned by layout order
silentSubRow.LayoutOrder=9998

Toggle(CombatScroll,"Team Check",false,function(v) Config.TeamCheck=v end)
Toggle(CombatScroll,"Wall Check",false,function(v) Config.WallCheck=v end)
Dropdown(CombatScroll,{"Head","HumanoidRootPart","UpperTorso"},"Head",function(v) Config.AimPart=v end)
Slider(CombatScroll,"Smoothness",0.05,1,0.25,function(v) Config.Smoothness=v end)
Slider(CombatScroll,"FOV Radius",20,400,120,function(v) Config.FOV=v; updateFOVCircles() end)

--========================================================
-- ESP PAGE
--========================================================

local ESPScroll=Pages["ESP"].Scroll
Toggle(ESPScroll,"ESP",false,function(v) Config.ESP=v; if not v then clearESP() end end)
Toggle(ESPScroll,"Names",true,function(v) Config.ESPNames=v end)
Toggle(ESPScroll,"HP",true,function(v) Config.ESPHealth=v end)

--========================================================
-- MOVEMENT PAGE
--========================================================

local MoveScroll=Pages["MOVEMENT"].Scroll
Slider(MoveScroll,"Walk Speed",16,200,16,function(v)
Config.Speed=v
local hum=Player.Character and Player.Character:FindFirstChildOfClass("Humanoid")
if hum then hum.WalkSpeed=v end
end)
Slider(MoveScroll,"Jump Power",50,500,50,function(v)
Config.JumpPower=v
local hum=Player.Character and Player.Character:FindFirstChildOfClass("Humanoid")
if hum then hum.UseJumpPower=true; hum.JumpPower=v end
end)
Toggle(MoveScroll,"Infinite Jump",false,function(v) Config.InfiniteJump=v end)

--========================================================
-- SETTINGS PAGE
--========================================================

local SettingsScroll=Pages["SETTINGS"].Scroll
local ThemeLabel=Label(SettingsScroll,"Theme",UDim2.new(1,0,0,20),UDim2.new(0,0,0,0),13)
ThemeLabel.Font=Enum.Font.Gotham; ThemeLabel.TextXAlignment=Enum.TextXAlignment.Left

local function ApplyTheme(name)
local sel=Themes[name]; if not sel then return end
Theme=sel
Main.BackgroundColor3=Theme.BG; Header.BackgroundColor3=Theme.Panel
Sidebar.BackgroundColor3=Theme.Panel; Content.BackgroundColor3=Theme.Panel
MainStroke.Color=Theme.Accent
HeaderTitle.TextColor3=Theme.Text; TierBadge.TextColor3=Theme.Accent
PlayerInfo.TextColor3=Theme.Muted
Logo.BackgroundColor3=Theme.BG; LogoStroke.Color=Theme.Accent
RR.TextColor3=Theme.Text
for _,letter in ipairs(LogoLetters) do letter.TextColor3=Theme.Accent end
for _,data in pairs(Pages) do
data.Title.TextColor3=Theme.Text; data.Description.TextColor3=Theme.Muted
end
Avatar.BackgroundColor3=Theme.BG; AvatarStroke.Color=Theme.Accent
Welcome.TextColor3=Theme.Text; Username.TextColor3=Theme.Muted; UserTier.TextColor3=Theme.Accent
for _,b in ipairs(Sidebar:GetChildren()) do
if b:IsA("TextButton") then b.BackgroundColor3=Theme.BG; b.TextColor3=Theme.Text end
end
for _,b in ipairs(Header:GetChildren()) do
if b:IsA("TextButton") then b.BackgroundColor3=Theme.BG; b.TextColor3=Theme.Text end
end
for _,el in ipairs(ThemedElements) do
if el.kind=="toggle" then
el.lbl.TextColor3=Theme.Text
local s=el.state()
el.pill.BackgroundColor3=s and Theme.Accent or Theme.BG
el.dot.BackgroundColor3=s and Theme.Text or Theme.Muted
elseif el.kind=="slider" then
el.lbl.TextColor3=Theme.Text; el.valLbl.TextColor3=Theme.Accent
el.hit.BackgroundColor3=Theme.BG; el.fill.BackgroundColor3=Theme.Accent
elseif el.kind=="dropdown" then
el.btn.BackgroundColor3=Theme.BG; el.btn.TextColor3=Theme.Text
el.list.BackgroundColor3=Theme.BG
end
end
end
Dropdown(SettingsScroll,{"Red & Black","White & Black","Black & Purple"},"Red & Black",ApplyTheme)

Logo.MouseButton1Click:Connect(function()
Main.Visible=not Main.Visible
if Main.Visible then
updateScale()
Main.Size=UDim2.fromOffset(490,335)
TweenService:Create(Main,TweenInfo.new(0.2,Enum.EasingStyle.Back),{Size=UDim2.fromOffset(520,360)}):Play()
end
end)
CloseButton.MouseButton1Click:Connect(function() Main.Visible=false end)

local Minimized=false
MinButton.MouseButton1Click:Connect(function()
Minimized=not Minimized
Sidebar.Visible=not Minimized; Content.Visible=not Minimized; PlayerInfo.Visible=not Minimized
Main:TweenSize(Minimized and UDim2.fromOffset(520,46) or UDim2.fromOffset(520,360),Enum.EasingDirection.Out,Enum.EasingStyle.Quad,0.2,true)
end)

local Dragging=false
local DragStart,StartPos
Header.InputBegan:Connect(function(inp)
if inp.UserInputType==Enum.UserInputType.MouseButton1 or inp.UserInputType==Enum.UserInputType.Touch then
Dragging=true; DragStart=inp.Position; StartPos=Main.Position
end
end)
UIS.InputChanged:Connect(function(inp)
if not Dragging then return end
if inp.UserInputType==Enum.UserInputType.MouseMovement or inp.UserInputType==Enum.UserInputType.Touch then
local d=inp.Position-DragStart
Main.Position=UDim2.new(StartPos.X.Scale,StartPos.X.Offset+d.X,StartPos.Y.Scale,StartPos.Y.Offset+d.Y)
end
end)
UIS.InputEnded:Connect(function(inp)
if inp.UserInputType==Enum.UserInputType.MouseButton1 or inp.UserInputType==Enum.UserInputType.Touch then
Dragging=false
end
end)

--========================================================
-- MAIN LOOP
--========================================================

local lastShot=0
local function click()
pcall(function()
if mouse1click then mouse1click()
else VirtualUser:ClickButton1(Vector2.new(0,0)) end
end)
end

RunService.RenderStepped:Connect(function()
if not Camera then Camera=workspace.CurrentCamera end

-- target for silent aim (uses silent FOV)
local silentTarget=getBestTarget(Config.SilentFOV)
_G._s1ngleTarget=silentTarget

-- target for aimbot (uses regular FOV)
local aimTarget=getBestTarget(Config.FOV)

-- ESP health/name visibility
if Config.ESP then
for _,obj in pairs(espObjects) do
local char=obj.Character
if not char or not char.Parent then continue end
local hum=char:FindFirstChildOfClass("Humanoid")
if not hum then continue end
obj.NameLabel.Visible=Config.ESPNames
obj.HealthLabel.Visible=Config.ESPHealth
if Config.ESPHealth then obj.HealthLabel.Text=math.floor(hum.Health).." HP" end
end
end

-- FOV circles
FOVFrame.Visible=(Config.Aimbot and Config.FOVCircle)
SilentFOVFrame.Visible=(Config.SilentAim and Config.SilentCircle)

-- Aimbot
if Config.Aimbot and aimTarget then
local desired=CFrame.new(Camera.CFrame.Position,aimTarget.part.Position)
if Config.InstantAim then Camera.CFrame=desired
else Camera.CFrame=Camera.CFrame:Lerp(desired,Config.Smoothness) end
if Config.AutoShoot and os.clock()-lastShot>0.1 then
lastShot=os.clock(); click()
end
end
end)

workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
Camera=workspace.CurrentCamera
end)

Main.Visible=false
print("S1NGLE HUB v3.3 loaded")
