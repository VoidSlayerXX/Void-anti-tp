-- VoidHub V4 / V3 Freeze V6 port.
-- V3G26 event-priority queue tuning; V4 request cap unchanged.
-- Original V3 targeting/priority/carry function with a bounded rate.
-- All is allowed only for a pre-approved roster in private test servers.
local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local RS=game:GetService("ReplicatedStorage")
local Player=Players.LocalPlayer
if not Player then return nil end
local env=_G
pcall(function()
    if type(getgenv)=="function" and type(getgenv())=="table" then
        env=getgenv()
    end
end)
if type(env.__VOIDHUB_V4_FREEZE_STOP)=="function" then
    pcall(env.__VOIDHUB_V4_FREEZE_STOP)
end
local Gui=Player:FindFirstChildOfClass("PlayerGui")
    and Player.PlayerGui:FindFirstChild("VoidHubV4Main")
local State={Blacklist={}}
local autoSendAcceptConnections={}
local CarryRequest=RS:FindFirstChild("CarryRequest",true)
local SendRequestGui=RS:FindFirstChild("SendRequestGui",true)
local CarryStarted=RS:FindFirstChild("CarryStarted",true)
local SharedTeleportOwner=nil
local SharedTeleportCooldownUntil=0
local DeathTPIsEscaping=false
local chosen=nil
local selectedAll=false
local approvedUsernames={}
local started=false
local heartbeatRangeScanCount=0
local lastRangeScanAt=-math.huge
local receivedPromptCount=0
local outgoingRequestCount=0
local v3PriorityEventsServed=0
local function inPrivateTest()
    local ok,privateId=pcall(function() return game.PrivateServerId end)
    return ok and type(privateId)=="string" and #privateId>0
end
-- Only usernames pre-approved for voluntary private testing qualify.
-- No chat commands or remote chat listeners are required.
local function syncApprovedPlayers()
    table.clear(State.Blacklist)
    local count=0
    for _,other in ipairs(Players:GetPlayers()) do
        if other~=Player and approvedUsernames[other.Name:lower()]==true then
            State.Blacklist[other]=true
            count+=1
        end
    end
    return count
end
local function countApproved()
    local count=0
    for _,other in ipairs(Players:GetPlayers()) do
        if other~=Player and approvedUsernames[other.Name:lower()]==true then
            count+=1
        end
    end
    return count
end
local function isManualGrabWindow()
    local char=Player.Character
    local hum=char and char:FindFirstChildOfClass("Humanoid")
    return hum and hum:GetAttribute("Grabbing")==true or false
end
local function shouldFreezeTarget(other)
    if selectedAll then
        return inPrivateTest() and other and other~=Player
            and approvedUsernames[other.Name:lower()]==true
            and State.Blacklist[other]==true
    end
    return other and chosen and other==chosen and State.Blacklist[other]==true
end
local function StopAutoSendAccept()
    for key,link in pairs(autoSendAcceptConnections) do
        if link then pcall(function() link:Disconnect() end) end
        autoSendAcceptConnections[key]=nil
    end
    started=false
end

local function StartAutoSendAccept()
    for key, conn in pairs(autoSendAcceptConnections) do
        if conn then pcall(function() conn:Disconnect() end) end
        autoSendAcceptConnections[key] = nil
    end

    -- FREEZE V6: react to close blacklist targets, input events and
    -- respawns while preserving a fair, bounded remote-request budget.
    -- Server authority decides if a remote actually applies a freeze.
    -- Tiny configured intervals cannot exceed the Heartbeat frequency.
    local FREEZE_MAX_TRACKED_TARGETS = selectedAll and 12 or 1 -- opt-in private tests only
    local FREEZE_BATCH_INTERVAL = selectedAll and 0.75 or 0.50 -- bounded
    local FREEZE_MAX_REQUESTS_PER_BATCH = 1 -- existing network ceiling preserved
    local MAX_PRIORITY_QUEUE = 72
    local PRIORITY_REQUEUE_GAP = 0.04
    local PROXIMITY_PRIORITY_RADIUS = 32
    local FREEZE_MAX_RANGE = 1000 -- only eligible players within this distance
    local PROXIMITY_REQUEUE_GAP = 0.10
    local priorityQueue = {}
    local queuedPriority = setmetatable({}, {__mode = "k"})
    local lastQueuedPriority = setmetatable({}, {__mode = "k"})
    local lastNearPriority = setmetatable({}, {__mode = "k"})
    local seenTargetCharacter = setmetatable({}, {__mode = "k"})
    local batchElapsed = FREEZE_BATCH_INTERVAL
    local nextTargetIndex = 1
    local lastFreezeErrorAt = -math.huge
    -- V3-style event priority: wake an eligible queued target on the next
    -- permitted batch without raising request frequency or network budget.
    local eventPriorityPending = false
    -- V3 V356 event window and per-target/global cooldowns.
    -- These control queue priority, NOT extra FireServer calls.
    local V3_EVENT_WINDOW = 0.40
    local V3_EVENT_TARGET_GAP = 8.0
    local V3_EVENT_GLOBAL_GAP = 0.50
    local v3EventExpires=setmetatable({}, {__mode="k"})
    local v3EventLastByTarget=setmetatable({}, {__mode="k"})
    local v3EventLastGlobal=-math.huge
    -- V3G26 priority queue tuning, with the existing V4 single-request cap.
    -- In multi-tester mode, alternate a queued event with ordinary roster
    -- rotation so nearby/high-frequency events cannot starve other testers.
    local alternatePriority=false

    local function isReadyFreezeTarget(other)
        if other==nil or other==Player or other.Parent~=Players
            or not shouldFreezeTarget(other) then return false end
        -- Range is measured from our current root to the candidate's root,
        -- not from the mere presence of Player objects in Players.
        local myChar=Player.Character
        local theirChar=other.Character
        local myRoot=myChar and myChar:FindFirstChild("HumanoidRootPart")
        local theirRoot=theirChar and theirChar:FindFirstChild("HumanoidRootPart")
        if not myRoot or not theirRoot then return false end
        return (theirRoot.Position-myRoot.Position).Magnitude <= FREEZE_MAX_RANGE
    end

    -- Versions of the game can send Player, character, a body part,
    -- UserId, or an exact username in incoming carry notifications.
    local function playerFromIncoming(value)
        local kind = typeof(value)
        if kind == "number" and value > 0 then
            return Players:GetPlayerByUserId(math.floor(value))
        end
        if kind == "string" and value ~= "" then
            return Players:FindFirstChild(value)
        end
        if kind ~= "Instance" then return nil end
        if value:IsA("Player") then return value end
        if value:IsA("Model") then
            return Players:GetPlayerFromCharacter(value)
        end
        if value:IsA("BasePart") then
            local model = value:FindFirstAncestorOfClass("Model")
            return model and Players:GetPlayerFromCharacter(model) or nil
        end
        return nil
    end

    local function promoteFreezeTarget(target, now, ignoreGap)
        if not target or not isReadyFreezeTarget(target)
            or queuedPriority[target] or #priorityQueue >= MAX_PRIORITY_QUEUE then
            return
        end
        if not ignoreGap and now - (lastQueuedPriority[target] or -math.huge)
            < PRIORITY_REQUEUE_GAP then return end
        priorityQueue[#priorityQueue + 1] = target
        queuedPriority[target] = true
        lastQueuedPriority[target] = now
    end

    local function queueFreezePriority(...)
        local now = os.clock()
        receivedPromptCount+=1
        local queuedBefore = #priorityQueue
        for i = 1, select("#", ...) do
            local requester = playerFromIncoming(select(i, ...))
            -- Incoming prompt events only queue eligible, in-range targets.
            -- Outgoing requests remain limited by the Heartbeat budget.
            promoteFreezeTarget(requester, now, false)
            if requester and isReadyFreezeTarget(requester)
                and now - (v3EventLastByTarget[requester] or -math.huge) >= V3_EVENT_TARGET_GAP then
                v3EventExpires[requester] = now + V3_EVENT_WINDOW
            end
        end
        if #priorityQueue > queuedBefore then
            eventPriorityPending = true
        end
    end

    local function sendFreezeRequest(target)
        -- Mark the exact outgoing target before sending, so Anti-Grab can
        -- distinguish its own outgoing echo from a hostile incoming grab.
        local now = os.clock()
        Gui:SetAttribute("FreezeOutgoingUntil", now + 0.16)
        Gui:SetAttribute("FreezeOutboundAnyUntil", now + 0.16)
        Gui:SetAttribute("FreezeOutboundUntil_" .. tostring(target.UserId), now + 0.38)
        local ok, err = pcall(function()
            CarryRequest:FireServer(target, 1, 0, 1, 0, 180, 0)
        end)
        if ok then outgoingRequestCount+=1 end
        if not ok and os.clock() - lastFreezeErrorAt > 2 then
            lastFreezeErrorAt = os.clock()
            warn("[VOID HUB Freeze] CarryRequest failed: " .. tostring(err))
        end
        return ok
    end

    autoSendAcceptConnections.acceptIncoming =
        SendRequestGui.OnClientEvent:Connect(queueFreezePriority)
    -- Some servers do not expose CarryStarted; the prompt listener remains
    -- sufficient for selected-target requeueing.
    if CarryStarted and CarryStarted:IsA("RemoteEvent") then
        autoSendAcceptConnections.carryIncoming =
            CarryStarted.OnClientEvent:Connect(queueFreezePriority)
    end

    -- Read-only range discovery runs from Heartbeat without sending requests.
    -- This adapts the supplied all-player scan, but never mass-fires remotes.
    local function refreshHeartbeatRange()
        local count=0
        for _,candidate in ipairs(Players:GetPlayers()) do
            if isReadyFreezeTarget(candidate) then count+=1 end
        end
        heartbeatRangeScanCount=count
    end

    autoSendAcceptConnections.megaSpamLoop =
        RunService.Heartbeat:Connect(function(dt)
            local now=os.clock()
            if now-lastRangeScanAt>=0.10 then
                lastRangeScanAt=now
                refreshHeartbeatRange()
            end
            if isManualGrabWindow() or not next(State.Blacklist) then
                batchElapsed = FREEZE_BATCH_INTERVAL
                table.clear(priorityQueue)
                table.clear(queuedPriority)
                table.clear(seenTargetCharacter)
                table.clear(lastNearPriority)
                table.clear(v3EventExpires)
                eventPriorityPending = false
                return
            end
            -- Bring, Forcefield, Anti Grab and Death TP are also users of
            -- CarryRequest. Freeze yields during their teleport sequences,
            -- preventing multiple remotes from moving our own avatar.
            -- Anti-Grab ON / recovering flags must not stop Freeze.
            -- Only pause while physically held or another teleport owns
            -- the local character. This avoids self-Classroom feedback.
            local myChar = Player.Character
            local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
            local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
            local actuallyHeld = Gui:GetAttribute("ClassicAntiGrabEnabled") == true
                and myHum and myRoot
                and (myRoot.Anchored or myHum.PlatformStand
                    or (myHum.Sit and myHum.SeatPart == nil))
            if DeathTPIsEscaping
                or (SharedTeleportOwner ~= nil
                    and SharedTeleportOwner ~= "AntiGrab")
                or actuallyHeld
                or os.clock() < SharedTeleportCooldownUntil then
                batchElapsed = FREEZE_BATCH_INTERVAL
                return
            end
            batchElapsed += math.clamp(tonumber(dt) or 0, 0, 0.25)
            if batchElapsed < FREEZE_BATCH_INTERVAL then return end
            batchElapsed = 0

            local now = os.clock()
            local targets = {}
            local myChar = Player.Character
            local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
            for _, candidate in Players:GetPlayers() do
                if isReadyFreezeTarget(candidate) then
                    targets[#targets + 1] = candidate
                    if seenTargetCharacter[candidate] ~= candidate.Character then
                        seenTargetCharacter[candidate] = candidate.Character
                        -- Prioritize a newly ready respawn immediately.
                        promoteFreezeTarget(candidate, now, true)
                    elseif myRoot and candidate.Character then
                        local theirRoot = candidate.Character:FindFirstChild("HumanoidRootPart")
                        if theirRoot and
                            (theirRoot.Position - myRoot.Position).Magnitude
                                <= PROXIMITY_PRIORITY_RADIUS
                            and now - (lastNearPriority[candidate] or -math.huge)
                                >= PROXIMITY_REQUEUE_GAP then
                            -- Near targets are served promptly, but at least
                            -- one slot remains for other targets each batch.
                            promoteFreezeTarget(candidate, now, false)
                            lastNearPriority[candidate] = now
                        end
                    end
                    if #targets >= FREEZE_MAX_TRACKED_TARGETS then break end
                else
                    seenTargetCharacter[candidate] = nil
                    lastNearPriority[candidate] = nil
                end
            end
            if #targets == 0 then
                table.clear(priorityQueue)
                table.clear(queuedPriority)
                return
            end

            -- One request per distinct target in this batch. Leave one
            -- slot for round-robin when there are multiple candidates,
            -- so constant incoming signals cannot starve other targets.
            local budget = math.min(FREEZE_MAX_REQUESTS_PER_BATCH, #targets)
            local sent, served = 0, {}
            local priorityBudget = budget >= 2 and budget - 1 or budget
            if selectedAll and #targets>1 and budget==1 then
                alternatePriority=not alternatePriority
                if not alternatePriority then priorityBudget=0 end
            end
            -- V3 V356: recent, eligible incoming events get queue priority
            -- at the next permitted send boundary (no additional requests).
            for i=#priorityQueue,1,-1 do
                local candidate=priorityQueue[i]
                local expires=v3EventExpires[candidate]
                if expires and now > expires then
                    v3EventExpires[candidate]=nil
                elseif expires and isReadyFreezeTarget(candidate)
                    and now-v3EventLastGlobal >= V3_EVENT_GLOBAL_GAP then
                    if i>1 then
                        table.remove(priorityQueue,i)
                        table.insert(priorityQueue,1,candidate)
                    end
                    v3EventLastByTarget[candidate]=now
                    v3EventLastGlobal=now
                    v3EventExpires[candidate]=nil
                    v3PriorityEventsServed+=1
                    eventPriorityPending=true
                    break
                end
            end
            if eventPriorityPending and #priorityQueue>0 then
                priorityBudget=budget
            end
            eventPriorityPending=false
            while #priorityQueue > 0 and sent < priorityBudget do
                local player = table.remove(priorityQueue, 1)
                queuedPriority[player] = nil
                if isReadyFreezeTarget(player) then
                    local ok = sendFreezeRequest(player)
                    served[player] = true
                    sent += 1
                    if not ok then
                        -- Try a different target in the next batch rather than
                        -- retrying the same failed remote in this frame.
                        lastQueuedPriority[player] = os.clock()
                    end
                end
            end
            local checked = 0
            while sent < budget and checked < #targets do
                if nextTargetIndex > #targets then nextTargetIndex = 1 end
                local target = targets[nextTargetIndex]
                nextTargetIndex += 1
                checked += 1
                if target and not served[target] and isReadyFreezeTarget(target) then
                    local ok = sendFreezeRequest(target)
                    served[target] = true
                    sent += 1
                    if not ok then lastQueuedPriority[target] = os.clock() end
                end
            end
        end)
end



local API={}
function API.SetApprovedTesters(csv)
    table.clear(approvedUsernames)
    for name in tostring(csv or ""):gmatch("[^,%s;]+") do
        local key=name:gsub("^@",""):lower()
        if #key>=3 and #key<=20 and key:match("^[%w_]+$") then
            approvedUsernames[key]=true
        end
    end
    local n=0
    for _ in pairs(approvedUsernames) do n+=1 end
    if selectedAll then syncApprovedPlayers() end
    return true,n.." tester usernames approved. No chat commands required."
end
function API.SetTarget(name)
    name=tostring(name or ""):gsub("^%s+",""):gsub("%s+$","")
    if started then StopAutoSendAccept() end
    if name=="" then
        chosen=nil
        selectedAll=false
        table.clear(State.Blacklist)
        return false,"Enter an exact username or All."
    end
    if name:lower()=="all" then
        if not inPrivateTest() then
            chosen=nil
            selectedAll=false
            table.clear(State.Blacklist)
            return false,"All is restricted to approved players in a private test server."
        end
        chosen=nil
        selectedAll=true
        table.clear(State.Blacklist)
        local selected=syncApprovedPlayers()
        return true,"All private test: "..selected.." approved online players."
    end
    selectedAll=false
    local found=nil
    for _,candidate in ipairs(Players:GetPlayers()) do
        if candidate~=Player and candidate.Name:lower()==name:lower() then
            found=candidate
            break
        end
    end
    if not found then return false,"Player not online: "..name end
    table.clear(State.Blacklist)
    State.Blacklist[found]=true
    chosen=found
    return true,"Selected "..found.Name
end
function API.Start()
    if started then return true,"Already enabled" end
    if selectedAll then
        if not inPrivateTest() then
            return false,"All is only available in a private test server."
        end
    elseif not chosen or not chosen.Parent then
        return false,"Choose a player first"
    end
    if not Gui or not Gui.Parent then
        return false,"V4 GUI not available"
    end
    if not (CarryRequest and CarryRequest:IsA("RemoteEvent")
      and SendRequestGui and SendRequestGui:IsA("RemoteEvent")) then
        return false,"Game carry remotes unavailable"
    end
    local ok,why=pcall(StartAutoSendAccept)
    if not ok then
        StopAutoSendAccept()
        return false,tostring(why)
    end
    started=true
    if selectedAll then
        return true,"Private All armed ("..countApproved().." approved testers). No chat command needed."
    end
    return true,"V3 Freeze port active on "..chosen.Name.." (one request/0.5s max)"
end
function API.Stop()
    StopAutoSendAccept()
    return true,"Freeze stopped"
end
function API.IsEnabled() return started end
function API.GetStatus()
    return {
        enabled=started,
        target=selectedAll and "ALL (approved private testers)"
            or (chosen and chosen.Name or "NONE"),
        range=1000,
        inRange=heartbeatRangeScanCount,
        receivedPrompts=receivedPromptCount,
        v3PriorityEvents=v3PriorityEventsServed,
        sentRequests=outgoingRequestCount,
        interval=selectedAll and 0.75 or 0.50,
        maxPerInterval=1
    }
end
function API.Target()
    if selectedAll then return "ALL TEST ("..countApproved().." approved)" end
    return chosen and chosen.Name or "NONE"
end
local entering=Players.PlayerAdded:Connect(function(other)
    if selectedAll and inPrivateTest() and approvedUsernames[other.Name:lower()]==true then
        State.Blacklist[other]=true
    end
end)
local removing=Players.PlayerRemoving:Connect(function(other)
    State.Blacklist[other]=nil
    if chosen==other then
        StopAutoSendAccept()
        table.clear(State.Blacklist)
        chosen=nil
    end
end)
function API.Unload()
    StopAutoSendAccept()
    if entering then
        pcall(function() entering:Disconnect() end)
        entering=nil
    end
    if removing then
        pcall(function() removing:Disconnect() end)
        removing=nil
    end
    table.clear(State.Blacklist)
    table.clear(approvedUsernames)
    heartbeatRangeScanCount=0
    chosen=nil
    selectedAll=false
    if env.__VOIDHUB_V4_FREEZE_STOP==API.Unload then
        env.__VOIDHUB_V4_FREEZE_STOP=nil
    end
end
env.__VOIDHUB_V4_FREEZE_STOP=API.Unload
return API
