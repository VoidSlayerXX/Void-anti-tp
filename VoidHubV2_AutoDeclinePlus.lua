-- VoidHub V355 Auto Decline+ R3: event-driven request defense, bounded lock rescue.
-- No fixed cooldown dropping request events; use game's original no-arg DeclineRequest.
-- Lock-rescue retries are bounded and run outside Heartbeat (not remote spam).
-- Auto Send/Accept must be OFF while Auto Decline+ is ON.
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
    config={ Enabled=true, MoveRecovery=true, LockRescue=true }
    env.__VOIDHUB_AUTO_DECLINE_PLUS_CONFIG=config
end
if config.Enabled==nil then config.Enabled=true end
if config.MoveRecovery==nil then config.MoveRecovery=true end
if config.LockRescue==nil then config.LockRescue=true end
local alive=true
local connections={}
local replyAttempts=0
local stopAttempts=0
local declineErrors=0
local missingDecline=0
local missingStop=0
local attackDeaths=0
local lockRescueActions=0
local lockRescueBudget=0
local lastRescueAt=-math.huge
local latestEvent="NONE"
local requestEvents=0
local carryEvents=0
local recoveries=0
local detectedLocks=0
local lastIncomingAt=-math.huge
local activeUntil=0
local inForcedLock=false
local lastStatusUpdate=0
local updateStatus=nil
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
    lastIncomingAt=-math.huge
    inForcedLock=false
    lockRescueBudget=0
    latestEvent="RESPAWN"
    if humanoid then
        connect(humanoid.Died,function()
            if alive and os.clock()-lastIncomingAt<10 then
                attackDeaths+=1
                warn("[VOID HUB Decline+ R3] Death during incoming-request window; check Auto Accept OFF and server-side freeze handling. Requests="..requestEvents.." Declines="..replyAttempts.." Carry="..carryEvents) 
            else
                warn("[VOID HUB Decline+ R3] Death with NO recent incoming request detected; freeze may bypass client request events.")
            end
        end)
    end
end
connect(me.CharacterAdded,attach)
if me.Character then task.defer(attach,me.Character) end

local function fireDecline()
    local remote=RS:FindFirstChild("DeclineRequest",true)
    if not (remote and remote:IsA("RemoteEvent")) then
        missingDecline+=1
        return false
    end
    -- Confirmed from the game's original VoidHub request handler:
    -- DeclineRequest is called with no requester argument.
    local ok=pcall(function() remote:FireServer() end)
    if ok then replyAttempts+=1 else declineErrors+=1 end
    return ok
end

local function fireStopCarry()
    local remote=RS:FindFirstChild("StopCarry",true)
    if not (remote and remote:IsA("RemoteEvent")) then
        missingStop+=1
        return false
    end
    local ok=pcall(function() remote:FireServer() end)
    if ok then stopAttempts+=1 end
    return ok
end

local function incomingRequest(requester)
    if not alive or not config.Enabled then return end
    if requester==me then return end
    -- Discard malformed requests; do not send acceptance messages.
    if typeof(requester)~="Instance" or not requester:IsA("Player")
        or requester.Parent~=Players then return end
    local now=os.clock()
    requestEvents+=1
    lastIncomingAt=now
    activeUntil=math.max(activeUntil,now+12.0)
    latestEvent="INCOMING REQUEST"
    -- Respond to EACH real incoming event. The old 0.10s cooldown could
    -- leave a fast chain of freeze requests unanswered.
    fireDecline()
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
                local now=os.clock()
                carryEvents+=1
                lastIncomingAt=now
                activeUntil=math.max(activeUntil,now+12.0)
                latestEvent="CARRY STARTED"
                -- If the server started a carry despite a previous decline,
                -- immediately request the game's normal stop-carry action.
                fireStopCarry()
                fireDecline()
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
    local state=h:GetState()
    local hardLock=(h.WalkSpeed<1 or h.PlatformStand or r.Anchored)
    local physicsLock=(state==Enum.HumanoidStateType.Physics
        or state==Enum.HumanoidStateType.PlatformStanding)
    local suspicious=hardLock or physicsLock
    -- Movement input may be ZERO during a freeze, even while WASD is pressed.
    local recentIncoming=(now-lastIncomingAt)<=12.0
    local shouldRecover=(recentIncoming or now<=activeUntil or moving)
        and suspicious and not h.SeatPart
    if shouldRecover then
        activeUntil=math.max(activeUntil,now+1.50)
        if not inForcedLock then
            inForcedLock=true
            detectedLocks+=1
            latestEvent="MOVEMENT LOCK"
            lockRescueBudget=5 -- at most five additional StopCarry calls per detected lock
            lastRescueAt=-math.huge
            print("[VOID HUB V355 R3] Freeze/Bring movement lock detected #"..detectedLocks)
        end
    elseif not suspicious then
        inForcedLock=false
        lockRescueBudget=0
    end
    if now>activeUntil or h.SeatPart then
        if not suspicious and h.WalkSpeed>1 then lastWalk=h.WalkSpeed end
        if updateStatus and now-lastStatusUpdate>=0.75 then
            lastStatusUpdate=now
            updateStatus()
        end
        return
    end
    if h.WalkSpeed<1 then
        local ok=pcall(function() h.WalkSpeed=math.max(8,lastWalk) end)
        if ok then recoveries+=1 end
    end
    if h.PlatformStand then
        local ok=pcall(function() h.PlatformStand=false end)
        if ok then recoveries+=1 end
    end
    if h.Sit then pcall(function() h.Sit=false end) end
    if r.Anchored then
        local ok=pcall(function() r.Anchored=false end)
        if ok then recoveries+=1 end
    end
    if physicsLock then
        local ok=pcall(function() h:ChangeState(Enum.HumanoidStateType.Running) end)
        if ok then recoveries+=1 end
    end
    if updateStatus and now-lastStatusUpdate>=0.75 then
        lastStatusUpdate=now
        updateStatus()
    end
end)

-- A limited follow-up if a REAL movement lock remains after the first decline.
-- This is separate from Heartbeat and never spams every frame.
task.spawn(function()
    while alive do
        task.wait(0.22)
        local now=os.clock()
        if alive and config.Enabled and config.LockRescue and inForcedLock
            and now-lastIncomingAt<=12.0 and now<=activeUntil
            and lockRescueBudget>0 and now-lastRescueAt>=0.25
            and humanoid and humanoid.Health>0 and not humanoid.SeatPart then
            lockRescueBudget-=1
            lastRescueAt=now
            if fireStopCarry() then lockRescueActions+=1 end
        end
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
    card.Size=UDim2.new(1,-20,0,165)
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
    label.Text="AUTO DECLINE+ R3 / MOVE"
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
    status.Size=UDim2.new(1,-24,0,119)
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
        local decline=RS:FindFirstChild("DeclineRequest",true)
        local declinable=decline and decline:IsA("RemoteEvent")
        status.Text="Requests: "..requestEvents.." | Carry: "..carryEvents..
            " | Declines: "..replyAttempts.." | Stop: "..stopAttempts..
            "\nLocks: "..detectedLocks.." | Rescue: "..lockRescueActions..
            " | Deaths: "..attackDeaths.." | Local fixes: "..recoveries..
            "\nEvent: "..latestEvent.." | Decline: "..(declinable and "FOUND" or "MISSING")..
            " | Errors: "..declineErrors..
            "\nIMPORTANT: Turn OFF Auto Send & Accept / Freeze Auto-Accept."..
            "\nClient can't override server-side kills."
        local accent=gui:GetAttribute("V188ThemeAccent")
        if typeof(accent)=="Color3" then stroke.Color=accent end
    end
    updateStatus=paint
    connect(toggle.Activated,function() setEnabled(not config.Enabled);paint() end)
    connect(gui:GetAttributeChangedSignal("V188ThemeAccent"),paint)
    if page:IsA("ScrollingFrame") then
        local y=bottom+179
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
            if not ok then warn("[VOID HUB V355] Auto Decline+ UI: "..tostring(why)) end
            if gui:GetAttribute("VoidHubRelease") then
                gui:SetAttribute("VoidHubRelease","V355")
            end
        end
        task.wait(1.5)
    end
end)
print("[VOID HUB V355 R3] Auto Decline+ active. Auto Send & Accept must be OFF. Bounded rescue enabled.")
