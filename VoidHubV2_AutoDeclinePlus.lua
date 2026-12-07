-- VoidHub V354: Auto Decline+ incoming-request defense and bounded mobility recovery.
-- One response per incoming request. No FireServer inside Heartbeat.
-- Does not force a CFrame return or overwrite Anti Farm/Anti Grab.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local me = Players.LocalPlayer
if not me then return end

local env = _G
pcall(function()
    if type(getgenv)=="function" and type(getgenv())=="table" then env=getgenv() end
end)
if type(env.__VOIDHUB_AUTO_DECLINE_PLUS_STOP)=="function" then
    pcall(env.__VOIDHUB_AUTO_DECLINE_PLUS_STOP)
end

local config = env.__VOIDHUB_AUTO_DECLINE_PLUS_CONFIG
if type(config)~="table" then
    config={ Enabled=true, MoveRecovery=true }
    env.__VOIDHUB_AUTO_DECLINE_PLUS_CONFIG=config
end
if config.Enabled==nil then config.Enabled=true end
if config.MoveRecovery==nil then config.MoveRecovery=true end
local alive=true
local connections={}
local lastReply={}
local replyAttempts=0
local activeUntil=0
local character,humanoid,root,lastWalk=nil,nil,nil,16
local lastUpdate=0
local panel
local function connect(signal,fn)
    local c=signal:Connect(fn)
    table.insert(connections,c)
    return c
end
local function setEnabled(on)
    config.Enabled=on==true
    env.__VOIDHUB_AUTO_DECLINE_PLUS_ENABLED=config.Enabled
    if config.Enabled then
        local trusted=env.__VOIDHUB_TRUSTED_ACCEPT_CONFIG
        if type(trusted)=="table" then trusted.Enabled=false end
    else
        activeUntil=0
    end
end
local function stop()
    alive=false
    -- Preserve the user's toggle preference on reload.
    -- Only clear the live guard while the old instance shuts down.
    env.__VOIDHUB_AUTO_DECLINE_PLUS_ENABLED=false
    activeUntil=0
    for _,c in ipairs(connections) do pcall(function() c:Disconnect() end) end
    table.clear(connections)
    if panel and panel.Parent then panel:Destroy() end
    env.__VOIDHUB_AUTO_DECLINE_PLUS_STOP=nil
end
env.__VOIDHUB_AUTO_DECLINE_PLUS_STOP=stop
setEnabled(config.Enabled)

local function attach(c)
    character=c
    humanoid=c:FindFirstChildOfClass("Humanoid") or c:WaitForChild("Humanoid",5)
    root=c:FindFirstChild("HumanoidRootPart") or c:WaitForChild("HumanoidRootPart",5)
    lastWalk=(humanoid and humanoid.WalkSpeed>1) and humanoid.WalkSpeed or 16
    activeUntil=0
end
connect(me.CharacterAdded,attach)
if me.Character then task.defer(attach,me.Character) end
connect(Players.PlayerRemoving,function(p) lastReply[p.UserId]=nil end)

local function incomingRequest(requester)
    if not alive or not config.Enabled then return end
    if requester==me then return end
    activeUntil=math.max(activeUntil,os.clock()+2.5)
    -- Only send a decline against a verified remote and a verified other player.
    -- CarryRequest:FireServer(..., 1, ...) is an ACCEPT path and must never be used here.
    if typeof(requester)~="Instance" or not requester:IsA("Player")
        or requester.Parent~=Players then return end
    local now=os.clock()
    if now-(lastReply[requester.UserId] or -math.huge)<0.12 then return end
    lastReply[requester.UserId]=now
    local decline=RS:FindFirstChild("DeclineRequest",true)
    if decline and decline:IsA("RemoteEvent") then
        local ok=pcall(function() decline:FireServer(requester) end)
        if ok then replyAttempts+=1 end
    end
end

-- Some games place the event in a subfolder: FindFirstChild's recursive
-- lookup is safer than assuming Remotes is always at the root.
local listened={}
local function watchRemote(remote)
    if not alive or listened[remote] or not remote:IsA("RemoteEvent") then return end
    if remote.Name=="SendRequestGui" then
        listened[remote]=true
        connect(remote.OnClientEvent,incomingRequest)
    elseif remote.Name=="CarryStarted" then
        listened[remote]=true
        connect(remote.OnClientEvent,function(other)
            if config.Enabled and other~=me then
                activeUntil=math.max(activeUntil,os.clock()+2.5)
            end
        end)
    end
end
for _,remote in ipairs(RS:GetDescendants()) do watchRemote(remote) end
connect(RS.DescendantAdded,watchRemote)

-- Limited, local-only motion recovery. No teleport loops or network spam.
-- The server may still reapply its freeze, carry, or position corrections.
connect(RunService.Heartbeat,function()
    if not alive or not config.Enabled or not config.MoveRecovery then return end
    local now=os.clock()
    if now-lastUpdate<0.05 then return end
    lastUpdate=now
    local h=humanoid
    local r=root
    if not h or not r or not character or character~=me.Character or h.Health<=0 then return end
    local moving=h.MoveDirection.Magnitude>0.15
    -- If movement is unexpectedly disabled while the user is trying to move,
    -- briefly try to restore it; never interfere with intentional sitting.
    if moving and not h.SeatPart
        and (h.WalkSpeed<1 or h.PlatformStand or r.Anchored) then
        activeUntil=math.max(activeUntil,now+0.85)
    end
    if now>activeUntil then
        if h.WalkSpeed>1 then lastWalk=h.WalkSpeed end
        return
    end
    if h.SeatPart then return end
    if h.WalkSpeed<1 then pcall(function() h.WalkSpeed=math.max(8,lastWalk) end) end
    if h.PlatformStand then pcall(function() h.PlatformStand=false end) end
    if h.Sit then pcall(function() h.Sit=false end) end
    if r.Anchored then pcall(function() r.Anchored=false end) end
    local state=h:GetState()
    if state==Enum.HumanoidStateType.Physics
        or state==Enum.HumanoidStateType.PlatformStanding then
        pcall(function() h:ChangeState(Enum.HumanoidStateType.Running) end)
    end
end)

local function findSettings()
    local roots={}
    local pg=me:FindFirstChildOfClass("PlayerGui")
    if pg then roots[#roots+1]=pg end
    pcall(function() roots[#roots+1]=game:GetService("CoreGui") end)
    pcall(function()
        if type(gethui)=="function" then roots[#roots+1]=gethui() end
    end)
    for _,parent in ipairs(roots) do
        if parent then
            for _,gui in ipairs(parent:GetDescendants()) do
                if gui:IsA("ScreenGui") and
                    (gui:GetAttribute("VoidHubRelease") or gui.Name:lower():find("voidhub")) then
                    for _,node in ipairs(gui:GetDescendants()) do
                        if node:IsA("ScrollingFrame") and node.Name:lower():find("settings") then
                            return gui,node
                        end
                    end
                end
            end
        end
    end
end

local function buildPanel(gui,page)
    if panel and panel.Parent==page then return end
    if panel and panel.Parent then panel:Destroy() end
    local layout=page:FindFirstChildOfClass("UIListLayout")
    local bottom=8
    local order=0
    for _,ch in ipairs(page:GetChildren()) do
        if ch:IsA("GuiObject") then
            bottom=math.max(bottom,ch.Position.Y.Offset+ch.Size.Y.Offset+12)
            order=math.max(order,ch.LayoutOrder)
        end
    end
    local card=Instance.new("Frame")
    card.Name="VoidAutoDeclinePlus"
    card.Size=UDim2.new(1,-20,0,105)
    card.Position=UDim2.fromOffset(10,bottom)
    card.LayoutOrder=order+30
    card.BackgroundColor3=Color3.fromRGB(29,33,43)
    card.BorderSizePixel=0
    card.Parent=page
    panel=card
    local corner=Instance.new("UICorner")
    corner.CornerRadius=UDim.new(0,8)
    corner.Parent=card
    local stroke=Instance.new("UIStroke")
    stroke.Color=Color3.fromRGB(120,130,145)
    stroke.Transparency=0.55
    stroke.Parent=card
    local label=Instance.new("TextLabel")
    label.BackgroundTransparency=1
    label.Position=UDim2.fromOffset(12,6)
    label.Size=UDim2.new(1,-92,0,25)
    label.Text="AUTO DECLINE+  /  MOVE"
    label.TextColor3=Color3.fromRGB(245,247,250)
    label.Font=Enum.Font.GothamBold
    label.TextSize=12
    label.TextXAlignment=Enum.TextXAlignment.Left
    label.Parent=card
    local toggle=Instance.new("TextButton")
    toggle.Name="DeclinePlusToggle"
    toggle.Size=UDim2.fromOffset(66,25)
    toggle.Position=UDim2.new(1,-78,0,6)
    toggle.TextColor3=Color3.new(1,1,1)
    toggle.TextSize=12
    toggle.Font=Enum.Font.GothamBold
    toggle.BorderSizePixel=0
    toggle.Parent=card
    local tc=Instance.new("UICorner")
    tc.CornerRadius=UDim.new(0,6)
    tc.Parent=toggle
    local status=Instance.new("TextLabel")
    status.BackgroundTransparency=1
    status.Position=UDim2.fromOffset(12,38)
    status.Size=UDim2.new(1,-24,0,60)
    status.TextWrapped=true
    status.TextXAlignment=Enum.TextXAlignment.Left
    status.TextYAlignment=Enum.TextYAlignment.Top
    status.TextColor3=Color3.fromRGB(185,194,207)
    status.Font=Enum.Font.Gotham
    status.TextSize=11
    status.Parent=card
    local function paint()
        toggle.Text=config.Enabled and "ON" or "OFF"
        toggle.BackgroundColor3=config.Enabled
            and Color3.fromRGB(38,143,105) or Color3.fromRGB(92,96,110)
        status.Text="Incoming requests: decline (when supported) | "..
            "Freeze/Bring mobility recovery | Attempts: "..replyAttempts..
            "\nLocal recovery only; server-imposed locks may persist."
        local accent=gui:GetAttribute("V188ThemeAccent")
        if typeof(accent)=="Color3" then stroke.Color=accent end
    end
    connect(toggle.Activated,function() setEnabled(not config.Enabled);paint() end)
    connect(gui:GetAttributeChangedSignal("V188ThemeAccent"),paint)
    if page:IsA("ScrollingFrame") then
        local y=bottom+118
        if layout then
            task.defer(function()
                if alive and page.Parent and layout.Parent then
                    page.CanvasSize=UDim2.new(0,0,0,
                        math.max(page.CanvasSize.Y.Offset,layout.AbsoluteContentSize.Y+24))
                end
            end)
        else
            page.CanvasSize=UDim2.new(0,0,0,math.max(page.CanvasSize.Y.Offset,y))
        end
    end
    paint()
end
task.spawn(function()
    while alive do
        local gui,page=findSettings()
        if gui and page then
            local ok,why=pcall(buildPanel,gui,page)
            if not ok then warn("[VOID HUB V354] Auto Decline+ UI: "..tostring(why)) end
            if gui:GetAttribute("VoidHubRelease") then
                gui:SetAttribute("VoidHubRelease","V354")
            end
        end
        task.wait(1.5)
    end
end)
print("[VOID HUB V354] Auto Decline+ active; local Freeze/Bring movement recovery armed")
