-- VoidHub V4: native V3-style overhead player selector and mini GUI.
-- Client-only overlay. Nothing is broadcast to other players.
local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local RunService=game:GetService("RunService")
local me=Players.LocalPlayer
if not me then return nil end
local env=_G
pcall(function()
    if type(getgenv)=="function" and type(getgenv())=="table" then env=getgenv() end
end)
if type(env.__VOIDHUB_V4_HEAD_MINI_STOP)=="function" then
    pcall(env.__VOIDHUB_V4_HEAD_MINI_STOP)
end
local pg=me:WaitForChild("PlayerGui")
local old=pg:FindFirstChild("VoidHubV4Mini")
if old then old:Destroy() end
local alive=true
local headOn=true
local miniOn=true
local selected=nil
local suppressed={}
local markers={}
local connections={}
local spectating=nil
local updateAt=0
local WHITE=Color3.fromRGB(246,246,250)
local MUTED=Color3.fromRGB(169,172,181)
local BLACK=Color3.fromRGB(15,16,20)
local PANEL=Color3.fromRGB(29,30,36)
local function connect(sig,callback)
    local c=sig:Connect(callback)
    connections[#connections+1]=c
    return c
end
local function rounded(obj,r)
    local c=Instance.new("UICorner")
    c.CornerRadius=UDim.new(0,r)
    c.Parent=obj
end
local function bordered(obj)
    local b=Instance.new("UIStroke")
    b.Color=Color3.fromRGB(167,170,182)
    b.Transparency=0.46
    b.Thickness=1
    b.Parent=obj
end
local function label(parent,name,text,size)
    local l=Instance.new("TextLabel")
    l.Name=name
    l.BackgroundTransparency=1
    l.Text=text
    l.TextColor3=WHITE
    l.Font=Enum.Font.GothamSemibold
    l.TextSize=size or 13
    l.TextXAlignment=Enum.TextXAlignment.Left
    l.TextTruncate=Enum.TextTruncate.AtEnd
    l.Parent=parent
    return l
end
local function button(parent,text,x,y,w,h)
    local b=Instance.new("TextButton")
    b.BackgroundColor3=PANEL
    b.TextColor3=WHITE
    b.Font=Enum.Font.GothamBold
    b.TextSize=11
    b.Text=text
    b.Position=UDim2.fromOffset(x,y)
    b.Size=UDim2.fromOffset(w,h)
    b.AutoButtonColor=true
    b.Parent=parent
    rounded(b,7)
    bordered(b)
    return b
end
local screen=Instance.new("ScreenGui")
screen.Name="VoidHubV4Mini"
screen.ResetOnSpawn=false
screen.IgnoreGuiInset=false
screen.DisplayOrder=910
screen.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
screen.Parent=pg
local panel=Instance.new("Frame")
panel.Name="MiniPanel"
panel.Size=UDim2.fromOffset(282,220)
panel.AnchorPoint=Vector2.new(1,0.5)
panel.Position=UDim2.new(1,-15,0.5,0)
panel.BackgroundColor3=BLACK
panel.Visible=false
panel.Parent=screen
rounded(panel,12)
bordered(panel)
local top=Instance.new("Frame")
top.Name="TopStrip"
top.BackgroundColor3=Color3.fromRGB(39,40,47)
top.Size=UDim2.new(1,0,0,38)
top.Parent=panel
rounded(top,11)
label(top,"Brand","V 4  /  PLAYER MONITOR",12).Position=UDim2.fromOffset(12,9)
local close=button(top,"X",244,5,30,28)
local name=label(panel,"PlayerName","No player selected",16)
name.Position=UDim2.fromOffset(12,48)
name.Size=UDim2.new(1,-24,0,26)
local details=label(panel,"PlayerStats","HP: --  |  DIST: --",12)
details.TextColor3=MUTED
details.Position=UDim2.fromOffset(12,81)
details.Size=UDim2.new(1,-24,0,21)
local watch=button(panel,"VIEW",12,114,121,32)
local hide=button(panel,"REMOVE HEAD UI",146,114,124,32)
local toggle=button(panel,"HEAD UI: ON",12,157,121,32)
local hub=button(panel,"OPEN V4",146,157,124,32)
local tip=label(panel,"Guide","E: select nearby  /  tap a name on mobile",10)
tip.TextColor3=MUTED
tip.Position=UDim2.fromOffset(13,197)
tip.Size=UDim2.new(1,-26,0,16)
local function characterParts(plr)
    local c=plr and plr.Character
    return c and c:FindFirstChild("Head"),
        c and c:FindFirstChild("HumanoidRootPart"),
        c and c:FindFirstChildOfClass("Humanoid")
end
local function getDistance(plr)
    local own=me.Character and me.Character:FindFirstChild("HumanoidRootPart")
    local _,root=characterParts(plr)
    if not own or not root then return math.huge end
    return (own.Position-root.Position).Magnitude
end
local function removeMarker(plr)
    local marker=markers[plr]
    if marker then
        marker:Destroy()
        markers[plr]=nil
    end
end
local function paintToggle()
    toggle.Text=headOn and "HEAD UI: ON" or "HEAD UI: OFF"
end
local function updateMini()
    if not selected or selected.Parent~=Players then
        selected=nil
        panel.Visible=false
        return
    end
    name.Text=selected.DisplayName.."  /  @"..selected.Name
    local _,_,hum=characterParts(selected)
    local hp=hum and math.floor(hum.Health+0.5) or 0
    local max=hum and math.floor(hum.MaxHealth+0.5) or 0
    local distance=getDistance(selected)
    details.Text="HP  "..hp.."/"..max.."     DIST  "
        ..(distance<math.huge and tostring(math.floor(distance+0.5)).." studs" or "N/A")
    watch.Text=spectating==selected and "STOP VIEW" or "VIEW"
    hide.Text=suppressed[selected.UserId] and "SHOW HEAD UI" or "REMOVE HEAD UI"
end
local function selectPlayer(plr)
    if not alive or not miniOn or not plr or plr==me then return end
    selected=plr
    panel.Visible=true
    updateMini()
end
local function makeMarker(plr)
    if not alive or not headOn or plr==me or suppressed[plr.UserId] then
        removeMarker(plr)
        return
    end
    local head,root,hum=characterParts(plr)
    if not head or not root or not hum or hum.Health<=0 then
        removeMarker(plr)
        return
    end
    local existing=markers[plr]
    if existing and existing.Parent then
        existing.Adornee=head
        return
    end
    local badge=Instance.new("BillboardGui")
    badge.Name="VoidHubV4Head_"..plr.UserId
    badge.Size=UDim2.fromOffset(146,44)
    badge.StudsOffsetWorldSpace=Vector3.new(0,2.7,0)
    badge.Adornee=head
    badge.AlwaysOnTop=true
    badge.Active=true
    badge.MaxDistance=90
    badge.LightInfluence=0
    badge.ResetOnSpawn=false
    badge.Parent=pg
    local press=Instance.new("TextButton")
    press.Name="TapToOpenMini"
    press.Active=true
    press.Size=UDim2.fromScale(1,1)
    press.BackgroundColor3=Color3.fromRGB(21,22,27)
    press.BackgroundTransparency=0.14
    press.TextColor3=WHITE
    press.Text=plr.DisplayName.."  [E]"
    press.TextSize=12
    press.TextWrapped=true
    press.Font=Enum.Font.GothamBold
    press.Parent=badge
    rounded(press,7)
    bordered(press)
    connect(press.Activated,function() selectPlayer(plr) end)
    markers[plr]=badge
end
local function nearest()
    local best,bestDistance=nil,65
    for _,p in ipairs(Players:GetPlayers()) do
        if p~=me and not suppressed[p.UserId] then
            local d=getDistance(p)
            if d<bestDistance then best,bestDistance=p,d end
        end
    end
    return best
end
local function stopView()
    if not spectating then return end
    spectating=nil
    local cam=workspace.CurrentCamera
    local own=me.Character and me.Character:FindFirstChildOfClass("Humanoid")
    if cam and own then cam.CameraSubject=own end
end
connect(close.Activated,function() panel.Visible=false end)
connect(watch.Activated,function()
    if not selected then return end
    if spectating==selected then
        stopView()
    else
        local _,_,hum=characterParts(selected)
        local camera=workspace.CurrentCamera
        if not hum or not camera then return end
        spectating=selected
        camera.CameraSubject=hum
    end
    updateMini()
end)
connect(hide.Activated,function()
    if not selected then return end
    local id=selected.UserId
    suppressed[id]=not suppressed[id]
    if suppressed[id] then removeMarker(selected) end
    if headOn and not suppressed[id] then makeMarker(selected) end
    updateMini()
end)
connect(toggle.Activated,function()
    headOn=not headOn
    if not headOn then
        for p in pairs(markers) do removeMarker(p) end
    end
    paintToggle()
end)
connect(hub.Activated,function()
    local v4=pg:FindFirstChild("VoidHubV4Main")
    local window=v4 and v4:FindFirstChild("Window")
    if window then window.Visible=true end
    panel.Visible=false
end)
connect(UIS.InputBegan,function(input,processed)
    if processed or not alive or not headOn or not miniOn then return end
    if input.KeyCode==Enum.KeyCode.E and not UIS:GetFocusedTextBox() then
        selectPlayer(nearest())
    end
end)
connect(Players.PlayerRemoving,function(p)
    removeMarker(p)
    if selected==p then selected=nil; panel.Visible=false end
    if spectating==p then stopView() end
    suppressed[p.UserId]=nil
end)
connect(me.CharacterAdded,function()
    if spectating then stopView() end
end)
connect(RunService.Heartbeat,function()
    if not alive then return end
    local now=os.clock()
    if now-updateAt<0.25 then return end
    updateAt=now
    if headOn then
        for _,p in ipairs(Players:GetPlayers()) do
            if p~=me then makeMarker(p) end
        end
    end
    if panel.Visible then updateMini() end
    if spectating then
        local _,_,hum=characterParts(spectating)
        local camera=workspace.CurrentCamera
        if not hum or hum.Health<=0 then stopView()
        elseif camera and camera.CameraSubject~=hum then camera.CameraSubject=hum end
    end
end)
local API={}
function API.SetHeadUI(on)
    headOn=on==true
    if not headOn then
        for p in pairs(markers) do removeMarker(p) end
    else
        for _,p in ipairs(Players:GetPlayers()) do if p~=me then makeMarker(p) end end
    end
    paintToggle()
    return headOn
end
function API.SetMiniUI(on)
    miniOn=on==true
    if not miniOn then panel.Visible=false;stopView() end
    return miniOn
end
function API.OpenMini()
    if not miniOn then return false end
    selectPlayer(nearest())
    return selected~=nil
end
function API.RemoveAllHeads()
    return API.SetHeadUI(false)
end
function API.CloseMini()
    panel.Visible=false
    stopView()
end
function API.Unload()
    if not alive then return end
    alive=false
    stopView()
    for p in pairs(markers) do removeMarker(p) end
    for _,c in ipairs(connections) do pcall(function()c:Disconnect()end)end
    table.clear(connections)
    if screen.Parent then screen:Destroy() end
    if env.__VOIDHUB_V4_HEAD_MINI_STOP==API.Unload then
        env.__VOIDHUB_V4_HEAD_MINI_STOP=nil
    end
end
paintToggle()
env.__VOIDHUB_V4_HEAD_MINI_STOP=API.Unload
print("[VOIDHUB V4 HEAD MINI] Native overlay ready. E to select; tap on mobile.")
return API
