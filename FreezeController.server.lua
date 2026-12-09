-- VoidHub safe, server-authoritative Freeze for experiences you own.
-- INSTALL: Put this Script in ServerScriptService inside Roblox Studio.
-- Add trusted admins to ADMIN_USER_IDS for group-owned games.
-- This cannot grant server control in another creator's experience.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FREEZE_SECONDS = 5
local MAX_DISTANCE_STUDS = 40
local REQUEST_COOLDOWN_SECONDS = 0.25

local ADMIN_USER_IDS = {
    -- [123456789] = true, -- Replace with an authorized Roblox UserId
}

local remote = ReplicatedStorage:FindFirstChild("VoidFreezeRequest")
if not remote then
    remote = Instance.new("RemoteEvent")
    remote.Name = "VoidFreezeRequest"
    remote.Parent = ReplicatedStorage
end
assert(remote:IsA("RemoteEvent"), "VoidFreezeRequest must be a RemoteEvent")

local lastRequest = {}
local activeFreezes = {}
local heartbeatConnection = nil

-- V3 diagnostics: validated limits, not client-controlled values.
print(string.format("[VoidHub V3 Freeze] duration=%ds, range=%d studs, cooldown=%.2fs", FREEZE_SECONDS, MAX_DISTANCE_STUDS, REQUEST_COOLDOWN_SECONDS))

local function isAuthorized(player)
    if ADMIN_USER_IDS[player.UserId] then
        return true
    end
    return game.CreatorType == Enum.CreatorType.User
        and player.UserId == game.CreatorId
end

local function liveCharacter(player)
    local character = player.Character
    if not character then return nil end

    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local root = character:FindFirstChild("HumanoidRootPart")
    if not humanoid or not root or not root:IsA("BasePart") or humanoid.Health <= 0 then
        return nil
    end
    return humanoid, root
end

local function thaw(targetUserId)
    local state = activeFreezes[targetUserId]
    if not state then return end
    activeFreezes[targetUserId] = nil

    -- No per-frame work when no players are frozen.
    if not next(activeFreezes) and heartbeatConnection then
        heartbeatConnection:Disconnect()
        heartbeatConnection = nil
    end

    if state.root.Parent then
        state.root.Anchored = state.originalAnchored
    end
    if state.humanoid.Parent then
        state.humanoid.WalkSpeed = state.originalWalkSpeed
        state.humanoid.JumpPower = state.originalJumpPower
        state.humanoid.JumpHeight = state.originalJumpHeight
        state.humanoid.AutoRotate = state.originalAutoRotate
    end
end

-- Four lightweight freeze-state checks per Heartbeat for active freezes.
-- No extra RemoteEvent calls and no repeated request spam.
local function startFreezeHeartbeat()
    if heartbeatConnection then return end

    heartbeatConnection = RunService.Heartbeat:Connect(function()
        for targetUserId, state in pairs(activeFreezes) do
            if not state.root.Parent or not state.humanoid.Parent or state.humanoid.Health <= 0 then
                thaw(targetUserId)
            else
                -- Four checks: anchor, walk speed, jump movement, and rotation.
                if not state.root.Anchored then
                    state.root.Anchored = true
                end
                if state.humanoid.WalkSpeed ~= 0 then
                    state.humanoid.WalkSpeed = 0
                end
                if state.humanoid.JumpPower ~= 0 or state.humanoid.JumpHeight ~= 0 then
                    state.humanoid.JumpPower = 0
                    state.humanoid.JumpHeight = 0
                end
                if state.humanoid.AutoRotate then
                    state.humanoid.AutoRotate = false
                end
            end
        end
    end)
end

remote.OnServerEvent:Connect(function(sender, targetUserId)
    -- Reject unauthorized and over-frequent requests before doing expensive work.
    if not isAuthorized(sender) then return end

    local now = os.clock()
    local previous = lastRequest[sender.UserId]
    if previous and now - previous < REQUEST_COOLDOWN_SECONDS then return end
    lastRequest[sender.UserId] = now

    if typeof(targetUserId) ~= "number" or targetUserId ~= math.floor(targetUserId) then
        return
    end
    if targetUserId == sender.UserId then return end

    local target = Players:GetPlayerByUserId(targetUserId)
    if not target or activeFreezes[targetUserId] then return end

    local _, senderRoot = liveCharacter(sender)
    local targetHumanoid, targetRoot = liveCharacter(target)
    if not senderRoot or not targetHumanoid or not targetRoot then return end
    if (senderRoot.Position - targetRoot.Position).Magnitude > MAX_DISTANCE_STUDS then
        return
    end

    local state = {
        root = targetRoot,
        humanoid = targetHumanoid,
        originalAnchored = targetRoot.Anchored,
        originalWalkSpeed = targetHumanoid.WalkSpeed,
        originalJumpPower = targetHumanoid.JumpPower,
        originalJumpHeight = targetHumanoid.JumpHeight,
        originalAutoRotate = targetHumanoid.AutoRotate,
    }
    activeFreezes[targetUserId] = state

    -- A single immediate, authoritative state change: no repeated remote spam.
    targetRoot.AssemblyLinearVelocity = Vector3.zero
    targetRoot.AssemblyAngularVelocity = Vector3.zero
    targetRoot.Anchored = true
    targetHumanoid.WalkSpeed = 0
    targetHumanoid.JumpPower = 0
    targetHumanoid.JumpHeight = 0
    targetHumanoid.AutoRotate = false

    startFreezeHeartbeat()

    task.delay(FREEZE_SECONDS, function()
        if activeFreezes[targetUserId] == state then
            thaw(targetUserId)
        end
    end)
end)

-- Restore frozen characters if they die or respawn before the timer finishes.
local function observeCharacter(player)
    player.CharacterRemoving:Connect(function()
        thaw(player.UserId)
    end)
end

for _, player in ipairs(Players:GetPlayers()) do
    observeCharacter(player)
end
Players.PlayerAdded:Connect(observeCharacter)

Players.PlayerRemoving:Connect(function(player)
    lastRequest[player.UserId] = nil
    thaw(player.UserId)
end)
