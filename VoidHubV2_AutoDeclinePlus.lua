-- VoidHub V2 Auto Decline+ M3.1 (ported from V3 for V2): faster local lock recovery and eventless lock rescue.
-- Bounded outbound responses remain unchanged; never increase server spam.
-- Server-authoritative freezes can still defeat client-side recovery.
-- Based on Freeze(5).txt: Freeze can FireServer CarryRequest in a Heartbeat loop
-- WITHOUT waiting for SendRequestGui, so event-only defenses can respond too late.
-- No idle network spam; immediate request handling plus short, bounded follow-up.
-- Auto Send/Accept must be OFF while Auto Decline+ is ON. No immunity guarantee.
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
local lastProactiveAt=-math.huge
local lastDeclineAt=-math.huge
local lastStopAt=-math.huge
local proactiveCycles=0
local promptEvents=0
local lastPromptAt=-math.huge
local latestEvent="NONE"
local requestEvents=0
local carryEvents=0
local recoveries=0
local detectedLocks=0
local lastIncomingAt=-math.huge
local activeUntil=0
local attackerTimes={}
local eventTimes={}
local overlapUntil=0
local overlapDetected=0
local maxObservedPressure=0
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
    lastProactiveAt=-math.huge
    attackerTimes={}
    eventTimes={}
    overlapUntil=0
    latestEvent="RESPAWN"
    if humanoid then
        connect(humanoid.Died,function()
            if alive and os.clock()-lastIncomingAt<10 then
                attackDeaths+=1
                warn("[VOID HUB V359 Decline+ M3] Death during incoming-request window; check Auto Accept OFF and server-side freeze handling. Requests="..requestEvents.." Declines="..replyAttempts.." Carry="..carryEvents) 
            else
                warn("[VOID HUB V359 Decline+ M3] Death with NO recent incoming request detected; freeze may bypass client request events.")
            end
        end)
    end
end
connect(me.CharacterAdded,attach)
if me.Character then task.defer(attach,me.Character) end

local function fireDecline()
    local now=os.clock()
    if now-lastDeclineAt<0.08 then return false end
    local remote=RS:FindFirstChild("DeclineRequest",true)
    if not (remote and remote:IsA("RemoteEvent")) then
        missingDecline+=1
        return false
    end
    -- Confirmed from the game's original VoidHub request handler:
    -- DeclineRequest is called with no requester argument.
    lastDeclineAt=now
    local ok=pcall(function() remote:FireServer() end)
    if ok then replyAttempts+=1 else declineErrors+=1 end
    return ok
end

local function fireStopCarry()
    local now=os.clock()
    if now-lastStopAt<0.08 then return false end
    local remote=RS:FindFirstChild("StopCarry",true)
    if not (remote and remote:IsA("RemoteEvent")) then
        missingStop+=1
        return false
    end
    lastStopAt=now
    local ok=pcall(function() remote:FireServer() end)
    if ok then stopAttempts+=1 end
    return ok
end

-- Re-arm the limited defense when a second/third player sends a new
-- request, even if the previous freeze is still holding the character.
local function markPressure(...)
    local now=os.clock()
    for i=1,select("#",...) do
        local value=select(i,...)
        if typeof(value)=="Instance" and value:IsA("Player")
            and value~=me and value.Parent==Players then
            attackerTimes[value.UserId]=now
        end
    end
    local concurrent=0
    for id,timeSeen in pairs(attackerTimes) do
        if now-timeSeen<=3.0 then concurrent+=1
        else attackerTimes[id]=nil end
    end
    -- Only the latest three events matter for detecting a burst.
    -- Bounding this history prevents a request flood from growing
    -- an expensive list on the client.
    eventTimes[#eventTimes+1]=now
    if #eventTimes>3 then table.remove(eventTimes,1) end
    while #eventTimes>0 and now-eventTimes[1]>1.5 do
        table.remove(eventTimes,1)
    end
    -- The server does not always reveal each sender. A burst of request
    -- events is pressure evidence, not proof of three separate users.
    local highPressure=concurrent>=2 or #eventTimes>=3
    if highPressure then
        overlapUntil=math.max(overlapUntil,now+3.2)
        overlapDetected+=1
    end
    maxObservedPressure=math.max(maxObservedPressure,
        concurrent,highPressure and math.min(3,#eventTimes) or 0)
    activeUntil=math.max(activeUntil,now+(highPressure and 3.4 or 2.0))
    lockRescueBudget=math.min(16,
        math.max(lockRescueBudget,3)+(highPressure and 5 or 2))
    if highPressure then lastProactiveAt=-math.huge end
end

local function incomingRequest(...)
    if not alive or not config.Enabled then return end
    -- The Player argument may identify the request recipient instead
    -- of the requester. A self-only payload is NOT proof it is safe
    -- to ignore an incoming request. Decline without interpreting it.
    local now=os.clock()
    requestEvents+=1
    lastIncomingAt=now
    markPressure(...)
    latestEvent=(now<=overlapUntil) and "OVERLAPPING REQUESTS" or "INCOMING REQUEST"
    -- Prompt delivery can already trail CarryRequest: react without waiting.
    fireDecline()
    fireStopCarry()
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
        connect(remote.OnClientEvent,function(...)
            if not alive or not config.Enabled then return end
            local now=os.clock()
            carryEvents+=1
            lastIncomingAt=now
            markPressure(...)
            latestEvent=(now<=overlapUntil) and "OVERLAPPING CARRY" or "CARRY STARTED"
            -- The event arguments may vary; protection handles the carry signal.
            fireStopCarry()
            fireDecline()
        end)
    elseif remote.Name=="TogglePrompts" then
        listened[remote]=true
        connect(remote.OnClientEvent,function(...)
            if not alive or not config.Enabled then return end
            local now=os.clock()
            promptEvents+=1
            lastIncomingAt=now
            markPressure(...)
            latestEvent=(now<=overlapUntil) and "OVERLAPPING PROMPTS" or "PROMPT"
            -- Avoid a possible echo loop if the server re-sends this event.
            if now-lastPromptAt>=0.20 then
                lastPromptAt=now
                pcall(function() remote:FireServer(false) end)
            end
            fireDecline()
        end)
    end
end
for _,remote in ipairs(RS:GetDescendants()) do watchRemote(remote) end
connect(RS.DescendantAdded,watchRemote)

-- Freeze(5).txt can send requests without a GUI event. Use brief
-- follow-up cancellation only for an observed request or actual movement lock.
-- IMPORTANT: the idle state sends NO network requests, preventing accumulated
-- post-attack lag or continuous DeclineRequest / StopCarry traffic.
task.spawn(function()
    while alive do
        task.wait(0.06)
        if alive and config.Enabled then
            local now=os.clock()
            local active=now<=activeUntil or inForcedLock
            local interval=now<=overlapUntil and 0.11
                or (now<=activeUntil and 0.14 or 0.28)
            if active and now-lastProactiveAt>=interval then
                local h=humanoid
                if h and h.Health>0 and character==me.Character then
                    lastProactiveAt=now
                    proactiveCycles+=1
                    fireDecline()
                    fireStopCarry()
                end
            end
        end
    end
end)

-- Limited, local-only motion recovery. No teleport loops or network spam.
-- The server may still reapply its freeze, carry, or position corrections.
connect(RunService.Heartbeat,function()
    if not alive or not config.Enabled or not config.MoveRecovery then return end
    local now=os.clock()
    -- Local Humanoid recovery at most 40 times/s; no extra server traffic.
    if now-lastUpdate<0.025 then return end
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
    local recentIncoming=(now-lastIncomingAt)<=1.10
    -- A freeze that bypasses all request events must still be detected
    -- when WalkSpeed/PlatformStand/Anchored is forced to a lock state.
    local shouldRecover=(recentIncoming or now<=activeUntil or inForcedLock or moving or hardLock)
        and suspicious and not h.SeatPart
    if shouldRecover then
        if not inForcedLock then
            inForcedLock=true
            detectedLocks+=1
            latestEvent="MOVEMENT LOCK"
            lockRescueBudget=math.max(lockRescueBudget,7)
            -- Request-spam freezes may bypass SendRequestGui entirely.
            -- Give this confirmed lock a short release window even if
            -- no incoming request event was observed.
            activeUntil=math.max(activeUntil,now+1.5)
            -- Further overlapping events replenish the bounded budget.
            lastRescueAt=-math.huge
            print("[VOID HUB V359 M3] Freeze/Bring movement lock detected #"..detectedLocks)
        end
    elseif not suspicious then
        inForcedLock=false
        lockRescueBudget=0
        -- No lingering recovery tail once movement is healthy.
        if now-lastIncomingAt>0.25 then activeUntil=math.min(activeUntil,now) end
    end
    if (now>activeUntil and not inForcedLock) or h.SeatPart then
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
            and now<=activeUntil
            and lockRescueBudget>0 and now-lastRescueAt>=0.16
            and humanoid and humanoid.Health>0 and not humanoid.SeatPart then
            lockRescueBudget-=1
            lastRescueAt=now
            if fireStopCarry() then lockRescueActions+=1 end
            if now<=overlapUntil then fireDecline() end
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
    label.Text="AUTO DECLINE+ V2 M3 / MULTI FREEZE"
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
        status.Text="Request events: "..requestEvents.." | Carry: "..carryEvents..
            " | Prompt: "..promptEvents.." | Guard cycles: "..proactiveCycles..
            "\nDecline SENDS: "..replyAttempts.." | Stop sends: "..stopAttempts..
            " | Errors: "..declineErrors..
            "\nLocks: "..detectedLocks.." | Rescue: "..lockRescueActions..
            " | Deaths: "..attackDeaths.." | Local fixes: "..recoveries.." | Multi: "..maxObservedPressure..
            "\nEvent: "..latestEvent.." | Remote: "..(declinable and "FOUND" or "MISSING")..
            "\nAuto Send & Accept MUST be OFF. Server-side effects can still win."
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
            if not ok then warn("[VOID HUB V359] Auto Decline+ UI: "..tostring(why)) end
            if gui:GetAttribute("VoidHubRelease") then
                gui:SetAttribute("VoidHubRelease","V359")
            end
        end
        task.wait(1.5)
    end
end)
print("[VOID HUB V2 M3.1] Bounded Auto Decline active; fast local recovery, eventless lock rescue, no idle remote spam. Auto Accept OFF.")
