-- VoidHub V4: V3 Auto Decline+ M3.1 core, transplanted without the V3 GUI.
-- Preserve V3 event/ragdoll/movement-lock recovery, no idle network traffic.
-- VoidHub V3 Auto Decline+ M3.1: faster local lock recovery and eventless lock rescue.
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
if type(env.__VOIDHUB_V4_AUTO_DECLINE_STOP)=="function" then
    pcall(env.__VOIDHUB_V4_AUTO_DECLINE_STOP)
end

local config = env.__VOIDHUB_V4_AUTO_DECLINE_CONFIG
if type(config)~="table" then
    config={ Enabled=false, MoveRecovery=true, LockRescue=true }
    env.__VOIDHUB_V4_AUTO_DECLINE_CONFIG=config
end
if config.Enabled==nil then config.Enabled=false end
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
    env.__VOIDHUB_V4_AUTO_DECLINE_ENABLED=config.Enabled
    if config.Enabled then
        local trusted=env.__VOIDHUB_TRUSTED_ACCEPT_CONFIG
        if type(trusted)=="table" then trusted.Enabled=false end
    else
        activeUntil=0
    end
end
local function stop()
    if not alive then return end
    alive=false
    -- Preserve the user's toggle preference on reload.
    -- Only clear the live guard while the old instance shuts down.
    env.__VOIDHUB_V4_AUTO_DECLINE_ENABLED=false
    activeUntil=0
    for _,c in ipairs(connections) do pcall(function() c:Disconnect() end) end
    table.clear(connections)
    if panel and panel.Parent then panel:Destroy() end
    env.__VOIDHUB_V4_AUTO_DECLINE_STOP=nil
end
env.__VOIDHUB_V4_AUTO_DECLINE_STOP=stop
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
                warn("[VOIDHUB V4 Decline+ R3] Death during incoming-request window; check Auto Accept OFF and server-side freeze handling. Requests="..requestEvents.." Declines="..replyAttempts.." Carry="..carryEvents) 
            else
                warn("[VOIDHUB V4 Decline+ R3] Death with NO recent incoming request detected; freeze may bypass client request events.")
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
            print("[VOIDHUB V4 V355 R3] Freeze/Bring movement lock detected #"..detectedLocks)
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


local api={}
function api.SetEnabled(on)
    setEnabled(on)
    return config.Enabled
end
function api.IsEnabled()
    return alive and config.Enabled==true
end
function api.SetMoveRecovery(on)
    config.MoveRecovery=on==true
end
function api.SetLockRescue(on)
    config.LockRescue=on==true
end
function api.Snapshot()
    return {
        requests=requestEvents, carries=carryEvents,
        replies=replyAttempts, stopped=stopAttempts,
        locks=detectedLocks, recoveries=recoveries,
        active=config.Enabled==true, event=latestEvent,
    }
end
function api.Stop()
    stop()
end
return api
