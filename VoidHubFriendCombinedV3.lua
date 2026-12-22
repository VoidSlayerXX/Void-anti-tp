-- VOID HUB FRIEND COMBINED | Mini60 + Friend Defense + V3-style defense updates
-- Single mini black/white panel: Auto Block, Anti Grab, Anti Ragdoll,
-- Auto Decline, Anti Void, No Slow, Walk Speed. Seven switches default ON; no whitelist kick.
-- Preserves the practical recovery approach from the separate Friend scripts,
-- plus the eight-hit round trip and event-triggered defensive requests.
-- A standalone adapted client implementation, not a byte-for-byte copy
-- of the original V2/V3 packed scripts. Server rules still apply.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
assert(LocalPlayer, "Void Defense Mini must run on the Roblox client")

local env = _G
pcall(function()
    if type(getgenv) == "function" and type(getgenv()) == "table" then
        env = getgenv()
    end
end)

-- Stop previous releases if they were executed in this session.
for _, key in ipairs({"__VOIDHUB_FRIEND_COMBINED_STOP", "__VOID_DEFENSE_MINI_5_STOP", "__VOID_DEFENSE_HUB_STOP"}) do
    if type(env[key]) == "function" then
        pcall(env[key])
    end
end

local Settings = {
    AutoBlock = true,
    AntiGrab = true,
    AntiRagdoll = true,
    AutoDecline = true,
    AntiVoid = true,
    NoSlow = true,
    WalkSpeed = true,
}

local BLOCK_SECONDS = 0.75
local SCAN_SECONDS = 0.12
local DECLINE_SECONDS = 0.20
local RECOVER_SECONDS = 0.35
local HIT_CHAIN_SECONDS = 14
local HIT_THRESHOLD = 8
local VOID_BELOW_SAFE = 90
local VOID_FALL_SPEED = -65
-- Requested Walk Speed maximum. The script never deliberately exceeds 20.
local WALK_SPEED_MAX = 20

local active = true
local gui
local globalConnections = {}
local characterConnections = {}
local remoteConnections = {}
local registeredRemotes = setmetatable({}, {__mode = "k"})
local cachedRemotes = {}
local character, humanoid, root, safeCFrame
local lastHealth, hitCount, lastHitTime = nil, 0, -math.huge
local hitTimestamps = {}
local pendingEightHitUntil = -math.huge
local lastBlock, lastDecline, lastRecovery = -math.huge, -math.huge, -math.huge
local lastSafeUpdate, lastScan, lastGrabTeleport = -math.huge, -math.huge, -math.huge
-- Outgoing-carry grace prevents a just-released player from making
-- our own Anti Grab mistake the action for an incoming grab.
local outgoingCarryUntil = -math.huge
local OUTGOING_CARRY_GRACE = 1.8

-- Anti Grab V2: keep the position from BEFORE the grab. A brief correction
-- window handles delayed teleports without fighting the player's movement.
local grabReturnCFrame = nil
local grabReturnCharacter = nil
local grabReturnUntil = -math.huge
local grabReturnCorrections = 0
local lastGrabCorrection = -math.huge
local GRAB_RETURN_WINDOW = 1.4
local GRAB_RETURN_GAP = 0.16
local GRAB_MAX_CORRECTIONS = 3
local GRAB_RETURN_MIN_DISTANCE = 8
local lastPromptResponse = -math.huge
local successfulDeclineRequests = 0
local successfulBlockRequests = 0
local lastWarnings = {}
local lastLogText = "Ready | 7 features ON"
local logLabel
local recentlyIncomingUntil = 0
local wasHeld = false
local pendingEightHit = false
local lastClassroomRequest = -math.huge
local CLASSROOM_REQUEST_COOLDOWN = 3.0
-- V3-style eight-hit trigger: count eight damage events within 14 seconds.
-- Perform a classroom -> checkpoint round trip, then re-arm.
-- The classroom is the user's saved location or a ClassroomSpawn BasePart.
local RAGDOLL_CLASSROOM_HOLD = 0.32
local ragdollTripActive = false
local lastRagdollTripAt = -math.huge
local classroomCFrame = env.__VOID_DEFENSE_MINI_CLASSROOM_CFRAME
local ragdollTripRevision = 0

-- No Slow records normal movement values per character. The optional
-- Walk Speed control raises movement up to 20 at most, without a remote call.
-- Both controls share a single updater so they cannot fight each other.
local noSlowWalk, noSlowJump, noSlowUseJumpPower = nil, nil, nil
local noSlowSpawnAt, lastNoSlowAttempt = os.clock(), -math.huge
local noSlowStepElapsed, noSlowRecoveries = 0, 0
local NO_SLOW_POLL = 0.16
local NO_SLOW_COOLDOWN = 0.35

local function resetNoSlow()
    noSlowWalk, noSlowJump, noSlowUseJumpPower = nil, nil, nil
    noSlowSpawnAt = os.clock()
    lastNoSlowAttempt = -math.huge
    noSlowStepElapsed = 0
end

local function info(message)
    lastLogText = tostring(message)
    if logLabel and logLabel.Parent then
        logLabel.Text = lastLogText
    end
    print("[VOID DEFENSE MINI] " .. lastLogText)
end

local function warnSlow(key, message, spacing)
    local now = os.clock()
    if now - (lastWarnings[key] or -math.huge) >= (spacing or 8) then
        lastWarnings[key] = now
        warn("[VOID DEFENSE MINI] " .. message)
        if logLabel and logLabel.Parent then
            logLabel.Text = message
        end
    end
end

local function connection(list, signal, callback)
    local result = signal:Connect(callback)
    list[#list + 1] = result
    return result
end

local function disconnectAll(list)
    for _, item in ipairs(list) do
        pcall(function() item:Disconnect() end)
    end
    table.clear(list)
end

local function ready()
    return active and character ~= nil and character == LocalPlayer.Character
        and humanoid ~= nil and humanoid.Parent ~= nil
        and root ~= nil and root.Parent ~= nil
        and humanoid.Health > 0
end

local function remote(name)
    local old = cachedRemotes[name]
    if old and old.Parent and old:IsDescendantOf(ReplicatedStorage) then
        return old
    end
    local new = ReplicatedStorage:FindFirstChild(name, true)
    if new and new:IsA("RemoteEvent") then
        cachedRemotes[name] = new
        return new
    end
    cachedRemotes[name] = nil
    return nil
end

local function blockRemote()
    local packages = ReplicatedStorage:FindFirstChild("Packages")
    local knit = packages and packages:FindFirstChild("Knit")
    local services = knit and knit:FindFirstChild("Services")
    local combat = services and services:FindFirstChild("CombatService")
    local rf = combat and combat:FindFirstChild("RF")
    local result = rf and rf:FindFirstChild("y")
    return result and result:IsA("RemoteFunction") and result or nil
end

local function requestBlock(on)
    local r = blockRemote()
    if not r then
        warnSlow("block-missing", "Auto Block: CombatService.RF.y unavailable", 12)
        return
    end
    local ok, errorMessage = pcall(function()
        r:InvokeServer(on == true)
    end)
    if not ok then
        warnSlow("block-error", "Auto Block request failed: " .. tostring(errorMessage), 8)
    else
        successfulBlockRequests = successfulBlockRequests + 1
    end
end

-- Only request blocking at a measured interval. No overlapping requests.
task.spawn(function()
    while active do
        if Settings.AutoBlock and ready() and
            os.clock() - lastBlock >= BLOCK_SECONDS then
            lastBlock = os.clock()
            requestBlock(true)
        end
        task.wait(0.12)
    end
end)

-- Shared request throttle prevents Anti Grab and Auto Decline from flooding
-- the same remotes when their incoming-carry signals overlap.
local function declineAndRelease()
    if not active or not (Settings.AutoDecline or Settings.AntiGrab) then
        return false
    end
    local now = os.clock()
    if now - lastDecline < DECLINE_SECONDS then
        return false
    end
    lastDecline = now
    local attempted = false
    for _, name in ipairs({"DeclineRequest", "StopCarry"}) do
        local r = remote(name)
        if r then
            attempted = true
            local ok, err = pcall(function() r:FireServer() end)
            if not ok then
                warnSlow("request-" .. name, name .. " failed: " .. tostring(err), 10)
            end
        end
    end
    if not attempted then
        warnSlow("decline-missing", "Decline/StopCarry remotes unavailable", 12)
    else
        successfulDeclineRequests = successfulDeclineRequests + 1
    end
    return attempted
end

local function stateIsRagdoll()
    if not ready() then return false end
    local state = humanoid:GetState()
    return humanoid.PlatformStand
        or state == Enum.HumanoidStateType.Ragdoll
        or state == Enum.HumanoidStateType.Physics
        or state == Enum.HumanoidStateType.FallingDown
end

local function hasGrabAttribute()
    if not ready() then return false end
    for _, owner in ipairs({character, humanoid}) do
        for _, key in ipairs({"Grabbed", "IsGrabbed", "BeingCarried", "Held"}) do
            if owner:GetAttribute(key) == true then return true end
        end
    end
    return false
end

local function carrierFromConnectedParts(part)
    if not part or not part.Parent then return nil end
    local ok, connected = pcall(function()
        return part:GetConnectedParts(true)
    end)
    if not ok then return nil end
    for _, otherPart in ipairs(connected) do
        if otherPart:IsA("BasePart") and not otherPart:IsDescendantOf(character) then
            local model = otherPart:FindFirstAncestorOfClass("Model")
            local player = model and Players:GetPlayerFromCharacter(model)
            if player and player ~= LocalPlayer then
                return player
            end
        end
    end
    return nil
end

local function actualCarrier()
    if not ready() then return nil end
    local other = carrierFromConnectedParts(root)
    if other then return other end
    -- Root can be unlinked while a torso/head joint is connected.
    for _, name in ipairs({"UpperTorso", "Torso", "Head"}) do
        local part = character:FindFirstChild(name)
        if part and part:IsA("BasePart") then
            other = carrierFromConnectedParts(part)
            if other then return other end
        end
    end
    return nil
end

-- V3 INCOMING-ONLY GUARD:
-- Physical attachment alone does not mean the OTHER player grabbed us.
-- During an outgoing grab, the same connection may exist while we are free.
local function isLocallyHeld()
    if not ready() then return false end
    local state = humanoid:GetState()
    return hasGrabAttribute()
        or humanoid.PlatformStand
        or (humanoid.Sit and not humanoid.SeatPart)
        or root.Anchored
        or state == Enum.HumanoidStateType.Physics
        or state == Enum.HumanoidStateType.Ragdoll
end

local function hasOutgoingCarryState()
    if not ready() then return false end
    for _, owner in ipairs({character, humanoid}) do
        for _, key in ipairs({
            "Carrying", "IsCarrying", "HoldingPlayer",
            "CarryingTarget", "GrabTarget", "CarriedPlayerUserId"
        }) do
            local value = owner:GetAttribute(key)
            if value ~= nil and value ~= false and value ~= 0
                and value ~= "" then
                return true
            end
        end
    end
    return false
end

local function isOtherPlayerHeld(otherPlayer)
    local otherCharacter = otherPlayer and otherPlayer.Character
    local otherHumanoid = otherCharacter
        and otherCharacter:FindFirstChildOfClass("Humanoid")
    if not otherHumanoid or otherHumanoid.Health <= 0 then return false end
    local state = otherHumanoid:GetState()
    if otherHumanoid.PlatformStand
        or (otherHumanoid.Sit and not otherHumanoid.SeatPart)
        or state == Enum.HumanoidStateType.Physics
        or state == Enum.HumanoidStateType.Ragdoll then
        return true
    end
    for _, key in ipairs({"Grabbed", "IsGrabbed", "BeingCarried", "Held"}) do
        if otherCharacter:GetAttribute(key) == true
            or otherHumanoid:GetAttribute(key) == true then
            return true
        end
    end
    return false
end

local function isOwnOutgoingGrab(linkedPlayer)
    if not ready() then return false end
    -- Prefer positive evidence that WE carry someone, even if a generic
    -- "Held" attribute is also set on our character during the animation.
    return hasOutgoingCarryState()
        or (linkedPlayer ~= nil and isOtherPlayerHeld(linkedPlayer))
end

local function incomingCarrierUserId()
    if not ready() then return nil end
    for _, owner in ipairs({character, humanoid}) do
        for _, key in ipairs({
            "GrabbedByUserId", "CarriedByUserId", "HeldByUserId",
            "CarrierUserId", "GrabbedBy"
        }) do
            local value = tonumber(owner:GetAttribute(key))
            if value and value > 0 and value ~= LocalPlayer.UserId then
                return value
            end
        end
    end
    return nil
end

local function confirmedIncomingGrab(linkedPlayer, now)
    if not ready() or hasOutgoingCarryState()
        or now < outgoingCarryUntil then return false end
    local byUserId = incomingCarrierUserId()
    if byUserId then
        -- An explicit victim/carrier ID is the strongest direction signal.
        return true
    end
    if not linkedPlayer or not isLocallyHeld() then return false end
    -- A connected character can be either the carrier or the victim.
    -- If the other player is restrained, do not treat them as the carrier.
    if isOtherPlayerHeld(linkedPlayer) then return false end
    return hasGrabAttribute()
        or humanoid.PlatformStand
        or (humanoid.Sit and not humanoid.SeatPart)
        or root.Anchored
end

-- One coordinated recovery method for all defenses; avoids competing TPs.
local function recover(kind, teleportToCheckpoint)
    if not ready() then return false end
    local now = os.clock()
    if now - lastRecovery < RECOVER_SECONDS then return false end
    lastRecovery = now
    local oldCharacter, oldHumanoid, oldRoot = character, humanoid, root
    local oldSafe = (kind == "Anti Grab" and grabReturnCFrame) or safeCFrame
    local ok, err = pcall(function()
        oldHumanoid.PlatformStand = false
        oldHumanoid.Sit = false
        oldHumanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
        if teleportToCheckpoint and oldSafe then
            oldRoot.Anchored = false
            -- Anti Grab returns to the PRE-GRAB checkpoint, not to a later
            -- location where the carrier may have moved the character.
            local offset = (kind == "Anti Grab") and 1.5 or 3
            local destination = oldSafe * CFrame.new(0, offset, 0)
            if (oldRoot.Position - destination.Position).Magnitude > 4 then
                oldCharacter:PivotTo(destination)
            end
            -- Keep horizontal movement and clear only dangerous downward velocity.
            local velocity = oldRoot.AssemblyLinearVelocity
            oldRoot.AssemblyLinearVelocity = Vector3.new(velocity.X, math.max(0, velocity.Y), velocity.Z)
        end
    end)
    if not ok then
        warnSlow("recover-" .. kind, kind .. " recovery failed: " .. tostring(err), 6)
        return false
    end
    info(kind .. ": recovery attempted (server determines outcome)")
    return true
end

local function handleRagdoll()
    if ragdollTripActive then return end
    if not (active and Settings.AntiRagdoll and ready()) then return end
    -- A confirmed grab should be handled by Anti Grab first, when enabled.
    if Settings.AntiGrab and (wasHeld or hasGrabAttribute()) then return end
    if stateIsRagdoll() then
        recover("Anti Ragdoll", false)
    end
end

-- Only the local player's position is changed by the standalone fallback.
-- For reliable gameplay in an owned game, the included SERVER controller
-- validates eight actual health reductions and performs the round trip.
local function findClassroomCFrame()
    if typeof(classroomCFrame) == "CFrame" then
        return classroomCFrame
    end
    for _, name in ipairs({
        "ClassroomSpawn", "ClassroomTeleport", "ClassroomDestination",
        "ClassroomSpawnLocation"
    }) do
        local part = workspace:FindFirstChild(name, true)
        if part and part:IsA("BasePart") then
            return part.CFrame * CFrame.new(0, 3, 0)
        end
    end
    return nil
end

local function startEightHitClassroomTrip()
    if not (active and Settings.AntiRagdoll and ready())
        or ragdollTripActive then return false end

    local now = os.clock()
    if now - lastRagdollTripAt < 1.1 then return false end

    local destination = findClassroomCFrame()
    if not destination then
        warnSlow("ragdoll-classroom-missing",
            "8 hits detected: visit classroom and press SET CLASSROOM first", 3)
        return false
    end

    local thisCharacter, thisHumanoid, thisRoot = character, humanoid, root
    -- Save the current valid position, otherwise use the last grounded one.
    local returnCFrame = safeCFrame or thisRoot.CFrame
    if not stateIsRagdoll() and not thisHumanoid.Sit
        and thisRoot.Position.Y > workspace.FallenPartsDestroyHeight + 85 then
        returnCFrame = thisRoot.CFrame
    end
    if not returnCFrame then return false end

    lastRagdollTripAt = now
    ragdollTripActive = true
    ragdollTripRevision = ragdollTripRevision + 1
    local token = ragdollTripRevision

    local request = remote("VoidDefenseRagdollTrip")
    if request then
        -- Server independently checks eight damage events, and moves only self.
        local ok, err = pcall(function() request:FireServer() end)
        if ok then
            info("Anti Ragdoll: 8 hits -> classroom round-trip requested")
            task.delay(3.0, function()
                if active and ragdollTripRevision == token and ragdollTripActive then
                    ragdollTripActive = false
                    warnSlow("ragdoll-trip-timeout",
                        "Classroom trip: no server confirmation", 3)
                end
            end)
            return true
        end
        ragdollTripActive = false
        warnSlow("ragdoll-trip-request", "Ragdoll trip remote failed: "
            .. tostring(err), 3)
        return false
    end

    -- Client-only fallback: best effort. The game server may reverse it.
    task.spawn(function()
        local ok, err = pcall(function()
            if not active or character ~= thisCharacter or not thisRoot.Parent then
                return
            end
            thisHumanoid.PlatformStand = false
            thisHumanoid.Sit = false
            thisHumanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
            thisCharacter:PivotTo(destination)
            info("Anti Ragdoll: classroom teleport attempted (8 hits)")
            task.wait(RAGDOLL_CLASSROOM_HOLD)
            if not active or character ~= thisCharacter
                or not thisRoot.Parent or thisHumanoid.Health <= 0 then return end
            thisCharacter:PivotTo(returnCFrame)
            thisHumanoid.PlatformStand = false
            thisHumanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
            local velocity = thisRoot.AssemblyLinearVelocity
            thisRoot.AssemblyLinearVelocity = Vector3.new(
                velocity.X, math.max(0, velocity.Y), velocity.Z)
            info("Anti Ragdoll: returned to saved position; rearmed")
        end)
        if not ok then
            warnSlow("ragdoll-trip-local", "Classroom trip failed: "
                .. tostring(err), 3)
        end
        if ragdollTripRevision == token then
            ragdollTripActive = false
        end
    end)
    return true
end

-- Incoming remote events can be sent even before a physical grab is visible.
local function noteIncoming()
    recentlyIncomingUntil = os.clock() + 1.25
end

local function hasOtherPlayerArgument(...)
    for index = 1, select("#", ...) do
        local candidate = select(index, ...)
        if typeof(candidate) == "Instance" then
            if candidate:IsA("Player") and candidate ~= LocalPlayer then
                return true
            end
            if candidate:IsA("Model") then
                local p = Players:GetPlayerFromCharacter(candidate)
                if p and p ~= LocalPlayer then return true end
            end
        end
    end
    return false
end

local function bindRemoteSignal(candidate)
    if not active or registeredRemotes[candidate]
        or not candidate:IsA("RemoteEvent") then return end

    if candidate.Name == "SendRequestGui" then
        registeredRemotes[candidate] = true
        connection(remoteConnections, candidate.OnClientEvent, function(...)
            -- A request prompt is not proof someone grabbed us. Also avoid
            -- stopping our own active carry when the UI updates on release.
            local other = ready() and actualCarrier() or nil
            if ready() and isOwnOutgoingGrab(other) then
                outgoingCarryUntil = os.clock() + OUTGOING_CARRY_GRACE
                return
            end
            if os.clock() < outgoingCarryUntil then return end
            noteIncoming()
            if Settings.AutoDecline then
                declineAndRelease()
                info("Auto Decline: request rejected")
            end
        end)
    elseif candidate.Name == "CarryStarted" then
        registeredRemotes[candidate] = true
        connection(remoteConnections, candidate.OnClientEvent, function(...)
            -- CarryStarted can fire while WE carry someone. Never interpret
            -- "another player in the arguments" as evidence we were grabbed.
            local now = os.clock()
            local other = ready() and actualCarrier() or nil
            if ready() and isOwnOutgoingGrab(other) then
                outgoingCarryUntil = now + OUTGOING_CARRY_GRACE
                return
            end
            local incomingVictim = confirmedIncomingGrab(other, now)
            if incomingVictim then
                noteIncoming()
                if Settings.AntiGrab or Settings.AutoDecline then
                    declineAndRelease()
                end
            end
        end)
    elseif candidate.Name == "VoidDefenseRagdollTrip" then
        registeredRemotes[candidate] = true
        connection(remoteConnections, candidate.OnClientEvent,
            function(status, message)
                if not active then return end
                if status == "started" then
                    info("Anti Ragdoll: 8 hits -> classroom (server confirmed)")
                elseif status == "done" then
                    ragdollTripActive = false
                    info("Anti Ragdoll: returned from classroom; ready again")
                elseif status == "denied" then
                    ragdollTripActive = false
                    warnSlow("trip-denied", "Anti Ragdoll: " .. tostring(message), 3)
                end
            end)
    elseif candidate.Name == "VoidDefenseClassroomCounter" then
        -- The companion server validates a real incoming grab before teleporting
        -- the carrier. A local script alone cannot move other players reliably.
        registeredRemotes[candidate] = true
        connection(remoteConnections, candidate.OnClientEvent, function(success, message)
            if not active then return end
            if success then
                info("Anti Grab: carrier sent to classroom")
            else
                warnSlow("classroom-response",
                    "Classroom counter: " .. tostring(message), 3)
            end
        end)
    elseif candidate.Name == "TogglePrompts" then
        registeredRemotes[candidate] = true
        connection(remoteConnections, candidate.OnClientEvent, function()
            local now = os.clock()
            if Settings.AutoDecline and now < recentlyIncomingUntil
                and now - lastPromptResponse >= 0.4 then
                -- Only respond during an incoming request, never idle-spam.
                local event = remote("TogglePrompts")
                if event then
                    lastPromptResponse = now
                    pcall(function() event:FireServer(false) end)
                end
            end
        end)
    end
end

for _, descendant in ipairs(ReplicatedStorage:GetDescendants()) do
    bindRemoteSignal(descendant)
end
connection(globalConnections, ReplicatedStorage.DescendantAdded, bindRemoteSignal)

-- Optional server-authorized counter: when another player's character is
-- physically connected to ours during a confirmed incoming grab, request the
-- server to move *that player* to ClassroomSpawn. Server rechecks the evidence.
local function requestClassroomCounter(carrier)
    if not (active and Settings.AntiGrab and ready() and carrier) then
        return false
    end

    local now = os.clock()
    if now - lastClassroomRequest < CLASSROOM_REQUEST_COOLDOWN then
        return false
    end

    local endpoint = remote("VoidDefenseClassroomCounter")
    if not endpoint then
        warnSlow("classroom-unavailable",
            "Classroom counter requires the included server script", 12)
        return false
    end

    lastClassroomRequest = now
    local ok, err = pcall(function()
        endpoint:FireServer(carrier.UserId)
    end)
    if not ok then
        warnSlow("classroom-request-failed",
            "Classroom counter request failed: " .. tostring(err), 8)
    end
    return ok
end

-- FriendMini60-style grounded checkpoint (raycast to avoid false floors).
local function hasSafeGround()
    if not ready() or humanoid.PlatformStand or humanoid.Sit
        or root.Anchored or humanoid.FloorMaterial == Enum.Material.Air
        or root.AssemblyLinearVelocity.Magnitude > 105
        or root.Position.Y <= workspace.FallenPartsDestroyHeight + 85 then
        return false
    end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {character}
    params.IgnoreWater = true
    local hit = workspace:Raycast(root.Position + Vector3.new(0,2,0),
        Vector3.new(0,-12,0), params)
    return hit ~= nil and hit.Instance.CanCollide
end

-- The old EventTeleportEvent anti-grab recovery was intentionally removed.
-- In this experience that remote can teleport the local player to a classroom
-- even when releasing somebody WE carried. Only the local safe-position
-- recovery remains in Anti Grab; server-controlled positions may override it.

local function updateSafePosition(now, grabbed)
    -- Do not overwrite the pre-grab checkpoint while returning from a grab.
    if grabReturnCFrame and now < grabReturnUntil then return end
    if grabbed or stateIsRagdoll() or not hasSafeGround() then return end
    if now - lastSafeUpdate < 0.12 then return end
    safeCFrame = character:GetPivot()
    lastSafeUpdate = now
end

local function clearGrabReturn()
    grabReturnCFrame = nil
    grabReturnCharacter = nil
    grabReturnUntil = -math.huge
    grabReturnCorrections = 0
    lastGrabCorrection = -math.huge
end

local function beginGrabReturn(now)
    if not ready() or grabReturnCFrame or not safeCFrame
        or now - lastSafeUpdate > 3.0 then return false end
    grabReturnCFrame = safeCFrame
    grabReturnCharacter = character
    grabReturnUntil = now + GRAB_RETURN_WINDOW
    grabReturnCorrections = 0
    lastGrabCorrection = -math.huge
    return true
end

local function correctDelayedGrabTeleport(now, stillHeld)
    if not grabReturnCFrame then return end
    if not Settings.AntiGrab or not ready()
        or character ~= grabReturnCharacter or ragdollTripActive
        or now >= grabReturnUntil then
        clearGrabReturn()
        return
    end
    local distance = (root.Position - grabReturnCFrame.Position).Magnitude
    -- Stop controlling the character as soon as recovery succeeds. Respect
    -- voluntary walking and avoid any ongoing rubber-band teleporting.
    if not stillHeld then
        if distance <= GRAB_RETURN_MIN_DISTANCE
            or (humanoid.MoveDirection.Magnitude > 0.05
                and not humanoid.PlatformStand and not humanoid.Sit) then
            clearGrabReturn()
            return
        end
    end
    if distance <= GRAB_RETURN_MIN_DISTANCE then return end
    if grabReturnCorrections >= GRAB_MAX_CORRECTIONS
        or now - lastGrabCorrection < GRAB_RETURN_GAP then return end
    grabReturnCorrections = grabReturnCorrections + 1
    lastGrabCorrection = now
    local oldC, oldH, oldR, destination = character, humanoid, root, grabReturnCFrame
    local ok, err = pcall(function()
        oldH.PlatformStand = false
        oldH.Sit = false
        oldR.Anchored = false
        oldH:ChangeState(Enum.HumanoidStateType.GettingUp)
        oldC:PivotTo(destination * CFrame.new(0, 1.5, 0))
        local velocity = oldR.AssemblyLinearVelocity
        oldR.AssemblyLinearVelocity = Vector3.new(velocity.X, math.max(0, velocity.Y), velocity.Z)
    end)
    if not ok then
        warnSlow("grab-return-failed",
            "Anti Grab delayed return failed: " .. tostring(err), 4)
        clearGrabReturn()
    end
end

local function checkAllDefenses()
    if not ready() then return end
    local now = os.clock()
    if now - lastScan < SCAN_SECONDS then return end
    lastScan = now

    -- Prioritize eight-hit round trips before Anti Void or other recovery.
    if pendingEightHit and Settings.AntiRagdoll then
        if now >= pendingEightHitUntil then
            pendingEightHit = false
        elseif startEightHitClassroomTrip() then
            pendingEightHit = false
            return
        end
    end
    if ragdollTripActive then return end

    local linkedCarrier = actualCarrier()
    local outgoingGrab = isOwnOutgoingGrab(linkedCarrier)
    if outgoingGrab then
        outgoingCarryUntil = now + OUTGOING_CARRY_GRACE
        -- A release/throw can keep physics states for several frames.
        -- Never launch Anti Grab from these outgoing-carry transitions.
        if grabReturnCFrame then clearGrabReturn() end
        recentlyIncomingUntil = 0
    end
    -- An incoming grab requires explicit carrier ID, or both a physical
    -- connection AND our own restrained state with an unrestrained carrier.
    -- Generic ragdoll/PlatformStand/remote prompts alone are insufficient.
    local grabbed = confirmedIncomingGrab(linkedCarrier, now)
    local attrGrabbed = grabbed and hasGrabAttribute()
    local recentEventHold = grabbed and now < recentlyIncomingUntil

    -- Anti Void has first priority when the character is about to be lost.
    if Settings.AntiVoid and safeCFrame and now - lastSafeUpdate <= 30 then
        local positionY = root.Position.Y
        local safeY = safeCFrame.Position.Y
        local nearDestroy = positionY < workspace.FallenPartsDestroyHeight + 65
        local dangerousFall = positionY < safeY - VOID_BELOW_SAFE
            and root.AssemblyLinearVelocity.Y < VOID_FALL_SPEED
        if nearDestroy or dangerousFall then
            if recover("Anti Void", true) then
                return
            end
        end
    end

    if Settings.AntiGrab and grabbed then
        if not wasHeld or now - lastGrabTeleport >= 1.6 then
            -- Lock the most recent grounded position BEFORE trying to escape.
            beginGrabReturn(now)
            lastGrabTeleport = now
            -- Return only our character to its previous checkpoint.
            -- Never use EventTeleportEvent or classroom counter remotes.
            declineAndRelease()
            -- Recover to the pre-grab spot, even if the carrier moved us.
            if grabReturnCFrame then
                recover("Anti Grab", true)
                info("Anti Grab: returning to your last safe place")
            else
                recover("Anti Grab", false)
                warnSlow("grab-no-checkpoint",
                    "Anti Grab released movement; no recent safe location saved", 4)
            end
        end
    end
    -- Correct a delayed server teleport only briefly, and stop on movement.
    correctDelayedGrabTeleport(now, grabbed)
    -- Eventless holds: Auto Decline can recover a verified carry even if
    -- Anti Grab is toggled OFF. The shared 0.20s request throttle applies.
    if Settings.AutoDecline and grabbed and not Settings.AntiGrab then
        declineAndRelease()
    end
    wasHeld = grabbed

    if Settings.AntiRagdoll then
        if stateIsRagdoll() then
            handleRagdoll()
        end
    end

    updateSafePosition(now, grabbed)
end

connection(globalConnections, RunService.Heartbeat, checkAllDefenses)

-- No Slow and Walk Speed share one updater. The 20-speed option never
-- lowers a faster natural game speed, and leaves immobilization alone.
-- Capture the original walking speed BEFORE enabling the optional boost.
local function checkNoSlow(dt)
    if not active then return end
    noSlowStepElapsed = noSlowStepElapsed + math.clamp(dt or 0, 0, 0.2)
    if noSlowStepElapsed < NO_SLOW_POLL then return end
    noSlowStepElapsed = 0
    if not ready() or humanoid.Sit or humanoid.PlatformStand
        or root.Anchored or hasGrabAttribute() or hasOutgoingCarryState()
        or os.clock() < outgoingCarryUntil
        or grabReturnCFrame or ragdollTripActive then return end
    local state = humanoid:GetState()
    if state == Enum.HumanoidStateType.Ragdoll
        or state == Enum.HumanoidStateType.Physics
        or state == Enum.HumanoidStateType.FallingDown
        or state == Enum.HumanoidStateType.Dead then return end

    local currentWalk = humanoid.WalkSpeed
    -- Wait until the character is fully initialized before recording baseline.
    if not noSlowWalk then
        if os.clock() - noSlowSpawnAt >= 0.55
            and currentWalk >= 8 and currentWalk <= 64 then
            noSlowWalk = currentWalk
            noSlowUseJumpPower = humanoid.UseJumpPower
            local jump = noSlowUseJumpPower and humanoid.JumpPower or humanoid.JumpHeight
            if jump > 0 then noSlowJump = jump end
        end
        return
    end
    if not Settings.NoSlow and not Settings.WalkSpeed then return end
    if os.clock() - lastNoSlowAttempt < NO_SLOW_COOLDOWN then return end

    local restored = false
    local ok = pcall(function()
        -- Walk Speed: up to 20, never over the requested maximum.
        -- A game's legitimate natural speed above 20 is left untouched.
        if Settings.WalkSpeed and noSlowWalk < WALK_SPEED_MAX then
            if currentWalk < WALK_SPEED_MAX - 0.5 then
                humanoid.WalkSpeed = WALK_SPEED_MAX
                restored = true
            end
        elseif Settings.NoSlow and currentWalk < noSlowWalk - 1.5 then
            humanoid.WalkSpeed = noSlowWalk
            restored = true
        end
        if Settings.NoSlow and noSlowJump
            and humanoid.UseJumpPower == noSlowUseJumpPower then
            if noSlowUseJumpPower and humanoid.JumpPower < noSlowJump * 0.8 then
                humanoid.JumpPower = noSlowJump
                restored = true
            elseif not noSlowUseJumpPower and humanoid.JumpHeight < noSlowJump * 0.8 then
                humanoid.JumpHeight = noSlowJump
                restored = true
            end
        end
    end)
    if ok and restored then
        lastNoSlowAttempt = os.clock()
        noSlowRecoveries = noSlowRecoveries + 1
        if noSlowRecoveries == 1 or noSlowRecoveries % 12 == 0 then
            info("Movement: speed checked / restored (" .. noSlowRecoveries .. ")")
        end
    end
end
connection(globalConnections, RunService.Heartbeat, checkNoSlow)

local function bindCharacter(newCharacter)
    disconnectAll(characterConnections)
    character, humanoid, root = newCharacter, nil, nil
    safeCFrame = nil
    resetNoSlow()
    clearGrabReturn()
    wasHeld = false
    recentlyIncomingUntil = 0
    outgoingCarryUntil = -math.huge
    pendingEightHit = false
    ragdollTripActive = false
    ragdollTripRevision = ragdollTripRevision + 1
    hitCount, lastHitTime = 0, -math.huge
    table.clear(hitTimestamps)
    pendingEightHitUntil = -math.huge
    lastGrabTeleport, lastRecovery = -math.huge, -math.huge
    lastSafeUpdate, lastTeleportEvent = -math.huge, -math.huge
    lastBlock = -math.huge
    lastClassroomRequest = -math.huge

    task.spawn(function()
        local newHumanoid = newCharacter:WaitForChild("Humanoid", 10)
        local newRoot = newCharacter:WaitForChild("HumanoidRootPart", 10)
        if not active or LocalPlayer.Character ~= newCharacter
            or not newHumanoid or not newRoot then return end

        humanoid, root = newHumanoid, newRoot
        lastHealth = newHumanoid.Health
        safeCFrame = newRoot.CFrame
        lastBlock = -math.huge

        connection(characterConnections, newHumanoid.HealthChanged, function(health)
            if not active or humanoid ~= newHumanoid then return end
            local previous = lastHealth or health
            if Settings.AntiRagdoll and health > 0 and health < previous - 0.01 then
                local now = os.clock()
                lastHitTime = now
                hitTimestamps[#hitTimestamps + 1] = now
                while #hitTimestamps > 0
                    and now - hitTimestamps[1] > HIT_CHAIN_SECONDS do
                    table.remove(hitTimestamps, 1)
                end
                hitCount = #hitTimestamps
                if hitCount >= HIT_THRESHOLD then
                    hitCount = 0
                    table.clear(hitTimestamps)
                    pendingEightHit = true
                    pendingEightHitUntil = now + 4.5
                end
            end
            lastHealth = health
        end)
        connection(characterConnections, newHumanoid.StateChanged, function(_, state)
            if Settings.AntiRagdoll and (
                state == Enum.HumanoidStateType.Ragdoll
                or state == Enum.HumanoidStateType.Physics
                or state == Enum.HumanoidStateType.FallingDown
            ) then
                handleRagdoll()
            end
        end)
        connection(characterConnections, newHumanoid:GetPropertyChangedSignal("PlatformStand"), function()
            if newHumanoid.PlatformStand and Settings.AntiRagdoll then
                handleRagdoll()
            end
        end)
        info("Respawn: seven feature toggles restored")
    end)
end

connection(globalConnections, LocalPlayer.CharacterAdded, bindCharacter)
if LocalPlayer.Character then bindCharacter(LocalPlayer.Character) end

-- Compact, draggable black-and-white GUI, without any other feature pages.
local playerGui = LocalPlayer:WaitForChild("PlayerGui")
gui = Instance.new("ScreenGui")
gui.Name = "VoidHubFriendCombinedV3"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local function new(className, properties, parent)
    local item = Instance.new(className)
    for key, value in pairs(properties) do item[key] = value end
    item.Parent = parent
    return item
end

local outer = new("Frame", {
    Name = "MiniWindow", Size = UDim2.fromOffset(292, 450),
    Position = UDim2.new(0.5, -146, 0.28, 0),
    BackgroundColor3 = Color3.fromRGB(15, 15, 16),
    BorderSizePixel = 0, Active = true,
}, gui)
new("UICorner", {CornerRadius = UDim.new(0, 9)}, outer)
new("UIStroke", {Color = Color3.fromRGB(230, 230, 230), Thickness = 1}, outer)

local top = new("Frame", {
    Name = "Header", Size = UDim2.new(1, 0, 0, 39),
    BackgroundColor3 = Color3.fromRGB(29, 29, 31),
    BorderSizePixel = 0, Active = true,
}, outer)
new("UICorner", {CornerRadius = UDim.new(0, 9)}, top)
new("TextLabel", {
    Size = UDim2.new(1, -74, 1, 0), Position = UDim2.fromOffset(11, 0),
    Text = "VOID FRIEND  |  COMBINED", BackgroundTransparency = 1,
    TextColor3 = Color3.fromRGB(250, 250, 250), Font = Enum.Font.GothamBold,
    TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
}, top)

local minimize = new("TextButton", {
    Size = UDim2.fromOffset(29, 27), Position = UDim2.new(1, -65, 0, 6),
    BackgroundColor3 = Color3.fromRGB(55, 55, 57), Text = "_",
    TextColor3 = Color3.fromRGB(250, 250, 250), TextSize = 16,
    Font = Enum.Font.GothamBold, BorderSizePixel = 0,
}, top)
new("UICorner", {CornerRadius = UDim.new(0, 5)}, minimize)
local close = new("TextButton", {
    Size = UDim2.fromOffset(29, 27), Position = UDim2.new(1, -33, 0, 6),
    BackgroundColor3 = Color3.fromRGB(55, 55, 57), Text = "X",
    TextColor3 = Color3.fromRGB(250, 250, 250), TextSize = 11,
    Font = Enum.Font.GothamBold, BorderSizePixel = 0,
}, top)
new("UICorner", {CornerRadius = UDim.new(0, 5)}, close)

local content = new("Frame", {
    Name = "Controls", Position = UDim2.fromOffset(8, 46),
    Size = UDim2.new(1, -16, 1, -54), BackgroundTransparency = 1,
}, outer)

local rows = {
    {"AutoBlock", "AUTO BLOCK", "V3 RF.y block"},
    {"AntiGrab", "ANTI GRAB", "V3 grab / recovery"},
    {"AntiRagdoll", "ANTI RAGDOLL", "8 hits -> classroom -> back"},
    {"AutoDecline", "AUTO DECLINE", "V3-style decline"},
    {"AntiVoid", "ANTI VOID", "Safe return"},
    {"NoSlow", "NO SLOW", "Restore normal movement"},
    {"WalkSpeed", "WALK SPEED", "Max 20 studs/sec"},
}

local redraw = {}
for index, item in ipairs(rows) do
    local key, label, description = item[1], item[2], item[3]
    local line = new("Frame", {
        Name = key, Size = UDim2.new(1, 0, 0, 41),
        Position = UDim2.fromOffset(0, (index - 1) * 45),
        BackgroundColor3 = Color3.fromRGB(33, 33, 35), BorderSizePixel = 0,
    }, content)
    new("UICorner", {CornerRadius = UDim.new(0, 6)}, line)
    new("TextLabel", {
        Size = UDim2.fromOffset(176, 18), Position = UDim2.fromOffset(10, 4),
        BackgroundTransparency = 1, Text = label,
        TextColor3 = Color3.fromRGB(245, 245, 245),
        Font = Enum.Font.GothamBold, TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, line)
    new("TextLabel", {
        Size = UDim2.fromOffset(176, 14), Position = UDim2.fromOffset(10, 22),
        BackgroundTransparency = 1, Text = description,
        TextColor3 = Color3.fromRGB(168, 168, 168),
        Font = Enum.Font.Gotham, TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, line)
    local button = new("TextButton", {
        Name = "Toggle", Size = UDim2.fromOffset(65, 27),
        Position = UDim2.new(1, -73, 0, 7),
        BackgroundColor3 = Color3.fromRGB(250, 250, 250),
        BorderSizePixel = 0, TextSize = 11,
        Font = Enum.Font.GothamBold,
    }, line)
    new("UICorner", {CornerRadius = UDim.new(0, 5)}, button)
    local function refresh()
        local enabled = Settings[key]
        button.Text = enabled and "ON" or "OFF"
        button.BackgroundColor3 = enabled
            and Color3.fromRGB(248, 248, 248)
            or Color3.fromRGB(75, 75, 77)
        button.TextColor3 = enabled
            and Color3.fromRGB(18, 18, 18)
            or Color3.fromRGB(240, 240, 240)
    end
    redraw[key] = refresh
    refresh()
    connection(globalConnections, button.Activated, function()
        Settings[key] = not Settings[key]
        refresh()
        if key == "AutoBlock" then
            if not Settings.AutoBlock then
                task.spawn(function() requestBlock(false) end)
            else
                lastBlock = -math.huge
            end
        end
        if key == "AntiGrab" and not Settings.AntiGrab then
            wasHeld = false
            recentlyIncomingUntil = 0
            outgoingCarryUntil = -math.huge
            clearGrabReturn()
        end
        if key == "NoSlow" and Settings.NoSlow then
            -- Preserve a known baseline; learn it on this character if missing.
            if not noSlowWalk then noSlowSpawnAt = os.clock() end
        end
        if key == "WalkSpeed" then
            lastNoSlowAttempt = -math.huge
            if Settings.WalkSpeed then
                if not noSlowWalk then noSlowSpawnAt = os.clock() end
            elseif ready() and noSlowWalk then
                -- Switching this feature OFF restores the saved default;
                -- do not interfere with a faster buff or ongoing grab.
                local current = humanoid.WalkSpeed
                if not humanoid.Sit and not humanoid.PlatformStand
                    and not grabReturnCFrame
                    and current > noSlowWalk + 0.5
                    and current <= WALK_SPEED_MAX + 0.5 then
                    pcall(function() humanoid.WalkSpeed = noSlowWalk end)
                end
            end
        end
        if key == "AntiRagdoll" and not Settings.AntiRagdoll then
            hitCount = 0
            table.clear(hitTimestamps)
            pendingEightHit = false
            pendingEightHitUntil = -math.huge
        end
        info(label .. ": " .. (Settings[key] and "ON" or "OFF"))
    end)
end

local setClassroom = new("TextButton", {
    Name = "SetClassroom", Position = UDim2.fromOffset(3, 318),
    Size = UDim2.fromOffset(269, 25),
    BackgroundColor3 = Color3.fromRGB(68, 68, 71),
    TextColor3 = Color3.fromRGB(255, 255, 255),
    Text = "SET CLASSROOM  (stand there first)",
    TextSize = 10, Font = Enum.Font.GothamBold,
    BorderSizePixel = 0,
}, content)
new("UICorner", {CornerRadius = UDim.new(0, 5)}, setClassroom)
connection(globalConnections, setClassroom.Activated, function()
    if not ready() then
        warnSlow("set-class", "Character not ready", 1)
        return
    end
    classroomCFrame = root.CFrame
    env.__VOID_DEFENSE_MINI_CLASSROOM_CFRAME = classroomCFrame
    info("Classroom position saved for the current session")
end)

logLabel = new("TextLabel", {
    Name = "Status", Position = UDim2.fromOffset(3, 348),
    Size = UDim2.new(1, -6, 0, 31), BackgroundTransparency = 1,
    Text = lastLogText, TextWrapped = true,
    TextColor3 = Color3.fromRGB(185, 185, 185),
    TextSize = 10, Font = Enum.Font.Gotham,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Center,
}, content)

local minimized = false
connection(globalConnections, minimize.Activated, function()
    minimized = not minimized
    content.Visible = not minimized
    outer.Size = minimized and UDim2.fromOffset(292, 39) or UDim2.fromOffset(292, 450)
    minimize.Text = minimized and "+" or "_"
end)

-- Dragging via header, PC and touch.
local dragging, dragStart, windowStart, dragInput = false, nil, nil, nil
connection(globalConnections, top.InputBegan, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        windowStart = outer.Position
        connection(globalConnections, input.Changed, function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)
connection(globalConnections, top.InputChanged, function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then
        dragInput = input
    end
end)
connection(globalConnections, UserInputService.InputChanged, function(input)
    if dragging and input == dragInput and dragStart and windowStart then
        local delta = input.Position - dragStart
        outer.Position = UDim2.new(
            windowStart.X.Scale, windowStart.X.Offset + delta.X,
            windowStart.Y.Scale, windowStart.Y.Offset + delta.Y
        )
    end
end)

local function stop()
    if not active then return end
    active = false
    Settings.AutoBlock = false
    task.spawn(function() requestBlock(false) end)
    disconnectAll(characterConnections)
    disconnectAll(remoteConnections)
    disconnectAll(globalConnections)
    if gui and gui.Parent then gui:Destroy() end
    if env.__VOIDHUB_FRIEND_COMBINED_STOP == stop then
        env.__VOIDHUB_FRIEND_COMBINED_STOP = nil
    end
    print("[VOID DEFENSE MINI] Unloaded")
end
env.__VOIDHUB_FRIEND_COMBINED_STOP = stop
connection(globalConnections, close.Activated, stop)

info("Combined Friend Hub ready | 7 features ON | Walk Speed maximum 20")