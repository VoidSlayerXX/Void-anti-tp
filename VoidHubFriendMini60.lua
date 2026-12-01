-- VOIDHUB | FRIEND MINI 60
-- Standalone local defense GUI: Anti-Void + Auto Decline.
-- No whitelist requirement, telemetry, chat collection or attack features.
-- Auto Decline uses available game remotes; server determines outcomes.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
if not player then return end
local playerGui = player:WaitForChild("PlayerGui", 10)
if not playerGui then return end

local existing = playerGui:FindFirstChild("VoidHubFriendMini60")
if existing then existing:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "VoidHubFriendMini60"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 250
gui.Parent = playerGui

local connections = {}
local charConnections = {}
local alive = true
local antiVoidOn, declineOn = true, true
local lastSafe, lastSafeAt, lastRescue = nil, -math.huge, -math.huge
local lastReject, lastIncoming = -math.huge, -math.huge
local rescued, rejected = 0, 0
local character, humanoid, root = nil, nil, nil

local function connect(signal, callback)
    local c = signal:Connect(callback)
    connections[#connections+1] = c
    return c
end
local function connectChar(signal, callback)
    local c = signal:Connect(callback)
    charConnections[#charConnections+1] = c
    return c
end
local function clearCharConnections()
    for _, c in ipairs(charConnections) do pcall(function() c:Disconnect() end) end
    table.clear(charConnections)
end
local function cleanup()
    if not alive then return end
    alive = false
    clearCharConnections()
    for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
    table.clear(connections)
end
gui.Destroying:Connect(cleanup)

local BG = Color3.fromRGB(11,11,13)
local PANEL = Color3.fromRGB(25,25,28)
local BORDER = Color3.fromRGB(77,77,82)
local WHITE = Color3.fromRGB(245,245,245)
local MUTED = Color3.fromRGB(164,164,170)

local function corner(target, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius)
    c.Parent = target
end
local function stroke(target)
    local s = Instance.new("UIStroke")
    s.Thickness = 1
    s.Transparency = 0.22
    s.Color = BORDER
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = target
end
local function makeText(parent, text, pos, size, fontSize, bold, color)
    local obj = Instance.new("TextLabel")
    obj.Position = pos
    obj.Size = size
    obj.BackgroundTransparency = 1
    obj.Text = text
    obj.TextSize = fontSize
    obj.TextColor3 = color or WHITE
    obj.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
    obj.TextXAlignment = Enum.TextXAlignment.Left
    obj.TextYAlignment = Enum.TextYAlignment.Center
    obj.TextTruncate = Enum.TextTruncate.AtEnd
    obj.Parent = parent
    return obj
end

-- 530 x 350 at 60% = 318 x 210 screen pixels.
local frame = Instance.new("Frame")
frame.Name = "MiniWindow"
frame.Size = UDim2.fromOffset(530,350)
frame.Position = UDim2.new(0.5,-159,0.5,-105)
frame.BackgroundColor3 = BG
frame.BorderSizePixel = 0
frame.Active = true
frame.Parent = gui
corner(frame, 16)
stroke(frame)

local sizeScale = Instance.new("UIScale")
sizeScale.Name = "MiniScale60Percent"
sizeScale.Scale = 0.60
sizeScale.Parent = frame

local topbar = Instance.new("Frame")
topbar.Name = "DragHandle"
topbar.Size = UDim2.new(1,0,0,66)
topbar.BackgroundTransparency = 1
topbar.Active = true
topbar.Parent = frame

makeText(topbar,"VOIDHUB  /  MINI GUARD",
    UDim2.fromOffset(20,10),UDim2.fromOffset(414,30),20,true)
makeText(topbar,"FRIEND EDITION  •  60% SCALE  •  DRAG TO MOVE",
    UDim2.fromOffset(20,39),UDim2.fromOffset(410,18),12,false,MUTED)

local close = Instance.new("TextButton")
close.Name = "Close"
close.Position = UDim2.fromOffset(465,15)
close.Size = UDim2.fromOffset(42,36)
close.BackgroundColor3 = PANEL
close.Text = "X"
close.Font = Enum.Font.GothamBold
close.TextSize = 18
close.TextColor3 = WHITE
close.BorderSizePixel = 0
close.AutoButtonColor = true
close.Parent = frame
corner(close, 9)
connect(close.Activated,function() gui:Destroy() end)

local function card(name,y,title,description)
    local surface = Instance.new("Frame")
    surface.Name = name
    surface.Position = UDim2.fromOffset(16,y)
    surface.Size = UDim2.fromOffset(498,103)
    surface.BackgroundColor3 = PANEL
    surface.BorderSizePixel = 0
    surface.Parent = frame
    corner(surface,12)
    stroke(surface)
    makeText(surface,title,UDim2.fromOffset(15,11),
        UDim2.fromOffset(330,27),18,true)
    local desc=makeText(surface,description,UDim2.fromOffset(15,47),
        UDim2.fromOffset(330,39),13,false,MUTED)
    desc.TextWrapped=true
    desc.TextYAlignment=Enum.TextYAlignment.Top

    local button=Instance.new("TextButton")
    button.Name="Toggle"
    button.Position=UDim2.fromOffset(367,27)
    button.Size=UDim2.fromOffset(113,48)
    button.Font=Enum.Font.GothamBold
    button.TextSize=17
    button.AutoButtonColor=false
    button.BorderSizePixel=0
    button.Parent=surface
    corner(button,10)
    return button,desc
end

local voidButton,voidStatus=card("AntiVoid",78,"ANTI VOID",
    "Saves a solid-ground checkpoint and attempts to recover from a void fall.")
local declineButton,declineStatus=card("AutoDecline",190,"AUTO DECLINE",
    "Rejects incoming carry / invitation requests when game remotes are available.")

local footer=makeText(frame,
    "LOCAL DEFENSE  •  GAME SERVER HAS FINAL CONTROL",
    UDim2.fromOffset(19,311),UDim2.fromOffset(492,25),
    12,false,MUTED)

local function buttonState(button,enabled)
    button.Text=enabled and "ON" or "OFF"
    button.BackgroundColor3=enabled and WHITE or Color3.fromRGB(57,57,62)
    button.TextColor3=enabled and BG or WHITE
end
local function refresh()
    if not alive then return end
    buttonState(voidButton,antiVoidOn)
    buttonState(declineButton,declineOn)
    if not antiVoidOn then
        voidStatus.Text="OFF  •  Falls are not intercepted."
    elseif lastSafe then
        voidStatus.Text=("Checkpoint saved  •  Recoveries: %d"):format(rescued)
    else
        voidStatus.Text="ON  •  Waiting for safe ground..."
    end
    if not declineOn then
        declineStatus.Text="OFF  •  Incoming requests are not rejected."
    else
        local hasReject=RS:FindFirstChild("DeclineRequest")
        local hasStop=RS:FindFirstChild("StopCarry")
        if not hasReject and not hasStop then
            declineStatus.Text="ON  •  Required game remotes not found."
        else
            declineStatus.Text=("ON  •  Requests handled: %d"):format(rejected)
        end
    end
end
connect(voidButton.Activated,function()
    antiVoidOn=not antiVoidOn
    if not antiVoidOn then lastSafe=nil end
    refresh()
end)
connect(declineButton.Activated,function()
    declineOn=not declineOn
    refresh()
end)

-- Drag from the title region; works with mouse and touch.
local dragging,dragInput,dragOrigin,windowOrigin=false,nil,nil,nil
connect(topbar.InputBegan,function(input)
    if input.UserInputType~=Enum.UserInputType.MouseButton1
        and input.UserInputType~=Enum.UserInputType.Touch then return end
    dragging=true
    dragInput=input
    dragOrigin=input.Position
    windowOrigin=frame.Position
    local ended
    ended=input.Changed:Connect(function()
        if input.UserInputState==Enum.UserInputState.End then
            dragging=false
            if ended then ended:Disconnect() end
        end
    end)
end)
connect(UIS.InputChanged,function(input)
    if not dragging or not dragOrigin or not windowOrigin then return end
    if input.UserInputType~=Enum.UserInputType.MouseMovement
        and input~=dragInput then return end
    local delta=input.Position-dragOrigin
    frame.Position=UDim2.new(windowOrigin.X.Scale,windowOrigin.X.Offset+delta.X,
        windowOrigin.Y.Scale,windowOrigin.Y.Offset+delta.Y)
end)

local function safeGround(c,h,r)
    if not c or not h or not r or h.Health<=0
        or h.PlatformStand or h.Sit or r.Anchored
        or h.FloorMaterial==Enum.Material.Air
        or r.AssemblyLinearVelocity.Magnitude>105 then return false end
    if r.Position.Y<=Workspace.FallenPartsDestroyHeight+85 then return false end
    local params=RaycastParams.new()
    params.FilterType=Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances={c}
    params.IgnoreWater=true
    local hit=Workspace:Raycast(r.Position+Vector3.new(0,2,0),
        Vector3.new(0,-12,0),params)
    return hit~=nil and hit.Instance~=nil and hit.Instance.CanCollide
end

local function rescueVoid(now)
    if not antiVoidOn or not lastSafe
        or now-lastSafeAt>30 or now-lastRescue<0.55 then return end
    if not character or character~=player.Character
        or not humanoid or humanoid.Health<=0 or not root then return end
    local cutoff=Workspace.FallenPartsDestroyHeight+58
    local y=root.Position.Y
    local vy=root.AssemblyLinearVelocity.Y
    local nearVoid=y<=cutoff or (vy<-35 and y+vy*0.35<=cutoff)
    local dangerousFall=vy<-75 and y<lastSafe.Position.Y-65
    if not nearVoid and not dangerousFall then return end
    -- One short correction, not a per-frame lock or infinite TP loop.
    local landing=lastSafe*CFrame.new(0,3,0)
    if (root.Position-landing.Position).Magnitude<6 then return end
    lastRescue=now
    local ok=pcall(function()
        character:PivotTo(landing)
        root.AssemblyLinearVelocity=Vector3.zero
        root.AssemblyAngularVelocity=Vector3.zero
    end)
    if ok then
        rescued=rescued+1
        refresh()
    end
end

local function getCurrentParts()
    local c=player.Character
    local h=c and c:FindFirstChildOfClass("Humanoid")
    local r=c and c:FindFirstChild("HumanoidRootPart")
    if not h or not r or h.Health<=0 then return c,nil,nil end
    return c,h,r
end

local function rejectIncoming()
    if not alive or not declineOn then return end
    local now=os.clock()
    if now-lastReject<0.10 then return end
    local decline=RS:FindFirstChild("DeclineRequest")
    local stop=RS:FindFirstChild("StopCarry")
    if not ((decline and decline:IsA("RemoteEvent"))
        or (stop and stop:IsA("RemoteEvent"))) then return end
    lastReject=now
    local fired=false
    if decline and decline:IsA("RemoteEvent") then
        local ok=pcall(function() decline:FireServer() end)
        fired=fired or ok
    end
    if stop and stop:IsA("RemoteEvent") then
        local ok=pcall(function() stop:FireServer() end)
        fired=fired or ok
    end
    if fired then
        rejected=rejected+1
        refresh()
    end
end

local function releaseAfterIncoming()
    if not declineOn or os.clock()-lastIncoming>1.7 then return end
    local c,h,r=getCurrentParts()
    if not c or not h or not r then return end
    if not (h.PlatformStand or r.Anchored
        or (h.Sit and h.SeatPart==nil)) then return end
    rejectIncoming()
    -- Locally unstick after an observed request; server may restore the lock.
    pcall(function()
        if r.Anchored then r.Anchored=false end
        if h.PlatformStand then
            h.PlatformStand=false
            h:ChangeState(Enum.HumanoidStateType.GettingUp)
        end
        if h.Sit and not h.SeatPart then h.Sit=false end
    end)
end

local function incomingRequest()
    if not declineOn or not alive then return end
    lastIncoming=os.clock()
    rejectIncoming()
    releaseAfterIncoming()
end

local hooked={}
local function hookRemote(name)
    if hooked[name] then return end
    local remote=RS:FindFirstChild(name)
    if not remote or not remote:IsA("RemoteEvent") then return end
    hooked[name]=true
    connect(remote.OnClientEvent,incomingRequest)
end
hookRemote("CarryStarted")
hookRemote("SendRequestGui")
connect(RS.ChildAdded,function(child)
    if child.Name=="CarryStarted" or child.Name=="SendRequestGui" then
        hookRemote(child.Name)
    end
end)

local function attachCharacter(c)
    clearCharConnections()
    character,humanoid,root=nil,nil,nil
    lastSafe,lastSafeAt=nil,-math.huge
    lastIncoming=-math.huge
    character=c
    if not c then refresh(); return end
    humanoid=c:FindFirstChildOfClass("Humanoid")
    root=c:FindFirstChild("HumanoidRootPart")
    if not humanoid or not root then
        local hum=c:WaitForChild("Humanoid",6)
        local r=c:WaitForChild("HumanoidRootPart",6)
        if player.Character~=c or not alive then return end
        humanoid,root=hum,r
    end
    if not humanoid or not root then return end
    connectChar(humanoid:GetPropertyChangedSignal("PlatformStand"),
        releaseAfterIncoming)
    connectChar(root:GetPropertyChangedSignal("Anchored"),
        releaseAfterIncoming)
    refresh()
end
connect(player.CharacterAdded,function(c)
    task.spawn(attachCharacter,c)
end)
if player.Character then task.spawn(attachCharacter,player.Character) end

local step,uiStep=0,0
connect(RunService.Heartbeat,function(dt)
    if not alive then return end
    dt=math.clamp(tonumber(dt) or 0,0,0.12)
    step=step+dt
    uiStep=uiStep+dt
    if step>=0.05 then
        step=0
        local c,h,r=getCurrentParts()
        if c==character and h and r then
            local now=os.clock()
            rescueVoid(now)
            if antiVoidOn and now-lastRescue>0.35
                and safeGround(c,h,r) and now-lastSafeAt>=0.12 then
                lastSafe=c:GetPivot()
                lastSafeAt=now
            end
            if declineOn and now-lastIncoming<=1.7 then
                releaseAfterIncoming()
            end
        end
    end
    if uiStep>=0.5 then
        uiStep=0
        refresh()
    end
end)

refresh()
print("[VOIDHUB FRIEND MINI 60] Anti-Void / Auto Decline loaded")
