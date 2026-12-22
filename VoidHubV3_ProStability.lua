-- Void Hub V3 Pro Stability R2 (2026-12-22)
-- Non-invasive guard: uses existing VoidHubV1 GUI, never adds admin/chat commands.
-- Runs only while the corresponding existing GUI feature is enabled.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local player = Players.LocalPlayer
if not player then return end
local env = _G
pcall(function()
    if type(getgenv) == "function" and type(getgenv()) == "table" then env = getgenv() end
end)
if type(env.__VOIDHUB_V3_PRO_CLEANUP) == "function" then
    pcall(env.__VOIDHUB_V3_PRO_CLEANUP)
end
local alive, character, humanoid, root = true, nil, nil, nil
local connections = {}
local characterConnections = {}
local state = {rag = false, grab = false, void = false, slow = false}
local settings = {walkSpeed = 16, jumpPower = 50, escapeKey = "T", auraRange = 25}
local settingsName = "VoidHubV3_ProSettings.json"
if type(env.__VOIDHUB_V3_PRO_SETTINGS) == "table" then
    for k, v in pairs(settings) do
        if type(env.__VOIDHUB_V3_PRO_SETTINGS[k]) == type(v) then
            settings[k] = env.__VOIDHUB_V3_PRO_SETTINGS[k]
        end
    end
elseif type(readfile) == "function" then
    pcall(function()
        local t = HttpService:JSONDecode(readfile(settingsName))
        if type(t) == "table" then
            for k, v in pairs(settings) do
                if type(t[k]) == type(v) then settings[k] = t[k] end
            end
        end
    end)
end
local function validateSettings()
    settings.walkSpeed = math.clamp(tonumber(settings.walkSpeed) or 16, 8, 32)
    settings.jumpPower = math.clamp(tonumber(settings.jumpPower) or 50, 25, 90)
    settings.auraRange = math.clamp(tonumber(settings.auraRange) or 25, 5, 50)
    settings.escapeKey = tostring(settings.escapeKey or "T"):upper()
    if not Enum.KeyCode[settings.escapeKey] then settings.escapeKey = "T" end
end
validateSettings()
env.__VOIDHUB_V3_PRO_SETTINGS = settings
local function saveSettings()
    validateSettings()
    if type(writefile) == "function" then
        pcall(function() writefile(settingsName, HttpService:JSONEncode(settings)) end)
    end
end
local function bind(signal, fn, into)
    local con = signal:Connect(fn)
    table.insert(into or connections, con)
    return con
end
local function clear(list)
    for _, con in ipairs(list) do pcall(function() con:Disconnect() end) end
    table.clear(list)
end
local pg = player:WaitForChild("PlayerGui", 10)
if not pg then return end
local gui = pg:FindFirstChild("VoidHubV1")
local deadline = os.clock() + 10
while alive and (not gui or not gui.Parent) and os.clock() < deadline do
    task.wait(0.2)
    gui = pg:FindFirstChild("VoidHubV1")
end
if not gui or not gui.Parent then
    warn("[VOID HUB V3 PRO] Existing GUI not found; no changes made")
    return
end

local lastSafe, lastSafeAt = nil, -math.huge
local teleportOwner, ownerUntil, lastRecoveryAt = nil, -math.huge, -math.huge
local recentHits, lastHealth = {}, nil
local lastMotionAt, lastRefreshAt = 0, 0
local baseWalkSpeed = 16
local baseJumpPower = 50
local appliedWalk, appliedJump = false, false
-- Reduce repeated joint-tree scans on mobile while preserving fast state checks.
local lastJointCheckAt, lastJointResult = -math.huge, false
local function busyWithOriginal()
    return gui:GetAttribute("VoidGodModeTeleportActive") == true
        or gui:GetAttribute("VoidBotKillerActive") == true
        or gui:GetAttribute("AntiGrabRecovering") == true
end
local function healthy()
    return alive and character == player.Character
        and humanoid and humanoid.Parent and humanoid.Health > 0
        and root and root.Parent
end
local function releaseOwner(name)
    if teleportOwner == name then teleportOwner = nil end
    if gui.Parent and gui:GetAttribute("VoidProTeleportOwner") == name then
        gui:SetAttribute("VoidProTeleportOwner", nil)
    end
end
local function recover(reason)
    if not healthy() or not lastSafe or busyWithOriginal() then return false end
    local now = os.clock()
    -- Do not recover from an old or invalid position or interrupt seated/anchored states.
    if now - lastSafeAt > 8 or root.Anchored or humanoid.SeatPart then return false end
    if teleportOwner or now - lastRecoveryAt < 0.55 then return false end
    if (root.Position - lastSafe.Position).Magnitude > 175 then return false end
    local destination = lastSafe
    local capturedRoot, capturedCharacter = root, character
    teleportOwner, ownerUntil, lastRecoveryAt = reason, now + 0.25, now
    gui:SetAttribute("VoidProTeleportOwner", reason)
    pcall(function()
        capturedRoot.AssemblyLinearVelocity = Vector3.zero
        capturedRoot.AssemblyAngularVelocity = Vector3.zero
        capturedRoot.CFrame = destination
    end)
    task.delay(0.15, function()
        if alive and player.Character == capturedCharacter and capturedRoot.Parent
            and not busyWithOriginal() then
            pcall(function()
                capturedRoot.CFrame = destination
                capturedRoot.AssemblyLinearVelocity = Vector3.zero
            end)
        end
        releaseOwner(reason)
    end)
    return true
end
local function jointRagdoll()
    if not character then return false end
    local now = os.clock()
    if now - lastJointCheckAt < 0.25 then return lastJointResult end
    local total, disabled = 0, 0
    for _, obj in ipairs(character:GetDescendants()) do
        if obj:IsA("Motor6D") then
            total += 1
            if not obj.Enabled then disabled += 1 end
        end
    end
    lastJointCheckAt = now
    lastJointResult = total >= 8 and disabled >= math.max(4, math.ceil(total * 0.55))
    return lastJointResult
end
local function isRagdoll()
    if not healthy() then return false end
    local current = humanoid:GetState()
    return humanoid.PlatformStand
        or current == Enum.HumanoidStateType.Ragdoll
        or current == Enum.HumanoidStateType.Physics
        or current == Enum.HumanoidStateType.FallingDown
        or jointRagdoll()
end
local function attach(newCharacter)
    clear(characterConnections)
    character, humanoid, root = newCharacter, nil, nil
    lastSafe, lastSafeAt = nil, -math.huge
    lastJointCheckAt, lastJointResult = -math.huge, false
    recentHits, lastHealth = {}, nil
    appliedWalk, appliedJump = false, false
    local h = newCharacter:FindFirstChildOfClass("Humanoid")
        or newCharacter:WaitForChild("Humanoid", 8)
    local r = newCharacter:FindFirstChild("HumanoidRootPart")
        or newCharacter:WaitForChild("HumanoidRootPart", 8)
    if not alive or player.Character ~= newCharacter or not h or not r then return end
    humanoid, root = h, r
    baseWalkSpeed = math.max(8, h.WalkSpeed)
    baseJumpPower = math.max(25, h.JumpPower)
    lastHealth = h.Health
    local function checkGrab()
        if not alive or not state.grab or not healthy() or busyWithOriginal() then return end
        if player:GetAttribute("Grabbed") == true or h.PlatformStand then
            pcall(function()
                h.PlatformStand = false
                h:ChangeState(Enum.HumanoidStateType.GettingUp)
            end)
            recover("AntiGrab")
        end
    end
    bind(player:GetAttributeChangedSignal("Grabbed"), checkGrab, characterConnections)
    bind(h:GetPropertyChangedSignal("PlatformStand"), checkGrab, characterConnections)
    bind(h.Died, function()
        -- Prevent respawn from inheriting stale recovery destinations.
        lastSafe, lastSafeAt = nil, -math.huge
        table.clear(recentHits)
        releaseOwner(teleportOwner)
    end, characterConnections)
    -- Immediate ragdoll state detection; existing recovery owner prevents conflicts.
    bind(h.StateChanged, function(_, newState)
        if not alive or not state.rag or not healthy() or busyWithOriginal() then return end
        if newState == Enum.HumanoidStateType.Ragdoll
            or newState == Enum.HumanoidStateType.Physics
            or newState == Enum.HumanoidStateType.FallingDown then
            pcall(function()
                h.PlatformStand = false
                h:ChangeState(Enum.HumanoidStateType.GettingUp)
            end)
            if os.clock() - lastSafeAt < 3 then recover("AntiRagdoll") end
        end
    end, characterConnections)
    bind(h:GetPropertyChangedSignal("PlatformStand"), function()
        if alive and state.rag and healthy() and h.PlatformStand
            and not busyWithOriginal() and os.clock() - lastSafeAt < 3 then
            recover("AntiRagdoll")
        end
    end, characterConnections)
    bind(h.HealthChanged, function(value)
        if not alive or player.Character ~= newCharacter then return end
        local now = os.clock()
        if lastHealth and value + 0.01 < lastHealth and value > 0 then
            table.insert(recentHits, now)
        end
        lastHealth = value
        while #recentHits > 0 and now - recentHits[1] > 1.5 do
            table.remove(recentHits, 1)
        end
        if state.rag and #recentHits >= 8 and isRagdoll() then
            pcall(function()
                h.PlatformStand = false
                h:ChangeState(Enum.HumanoidStateType.GettingUp)
            end)
            recover("AntiRagdoll")
            table.clear(recentHits)
        end
    end, characterConnections)
end
bind(player.CharacterAdded, function(newCharacter) task.defer(attach, newCharacter) end)
if player.Character then task.defer(attach, player.Character) end

-- Read the NATIVE GUI toggle text; do not add duplicate buttons or alter layout.
local watched = {}
local function classify(button)
    local label = (button.Name .. " " .. button.Text):lower():gsub("[_%-]", " ")
    if label:find("anti ragdoll", 1, true) or label:find("anti rag ", 1, true) then return "rag" end
    if label:find("anti grab", 1, true) then return "grab" end
    if label:find("anti void", 1, true) then return "void" end
    if label:find("no slow", 1, true) then return "slow" end
    return nil
end
local function updateToggle(button, key)
    if not alive then return end
    local previous = state[key]
    local text = button.Text:lower()
    local on = text:match("%f[%a]on%f[%A]") or text:match("%f[%a]enabled%f[%A]")
    local off = text:match("%f[%a]off%f[%A]") or text:match("%f[%a]disabled%f[%A]")
    if on then state[key] = true
    elseif off then state[key] = false
    elseif typeof(button:GetAttribute("Enabled")) == "boolean" then
        state[key] = button:GetAttribute("Enabled")
    end
    -- Only undo values the guard set itself. Leave other movement systems alone.
    if key == "slow" and previous and not state.slow and healthy() then
        if appliedWalk and humanoid.WalkSpeed == settings.walkSpeed then
            humanoid.WalkSpeed = baseWalkSpeed
        end
        if appliedJump and humanoid.UseJumpPower
            and humanoid.JumpPower == settings.jumpPower then
            humanoid.JumpPower = baseJumpPower
        end
        appliedWalk, appliedJump = false, false
    end
end
local function trackButton(button)
    if not button:IsA("TextButton") or watched[button] then return end
    local key = classify(button)
    if not key then return end
    watched[button] = true
    updateToggle(button, key)
    bind(button:GetPropertyChangedSignal("Text"), function()
        updateToggle(button, key)
    end)
    bind(button.Activated, function()
        task.defer(updateToggle, button, key)
    end)
end
for _, item in ipairs(gui:GetDescendants()) do trackButton(item) end
bind(gui.DescendantAdded, trackButton)

-- One cooperative worker for recovery + No Slow; no high-frequency remote spam.
bind(RunService.Heartbeat, function()
    if not healthy() then return end
    local now = os.clock()
    if now - lastMotionAt < 0.12 then return end
    lastMotionAt = now
    if busyWithOriginal() or teleportOwner then return end
    local rag = (state.rag or state.grab) and isRagdoll()
    if state.grab and player:GetAttribute("Grabbed") == true then
        recover("AntiGrab")
    elseif state.rag and rag then
        pcall(function()
            humanoid.PlatformStand = false
            humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
        end)
        if now - lastSafeAt < 3 then recover("AntiRagdoll") end
    elseif state.void and lastSafe then
        local falling = humanoid:GetState() == Enum.HumanoidStateType.Freefall
        local tooLow = root.Position.Y < (workspace.FallenPartsDestroyHeight + 28)
        local drop = root.Position.Y < lastSafe.Position.Y - 22
        if tooLow or (falling and drop and root.AssemblyLinearVelocity.Y < -35) then
            recover("AntiVoid")
        end
    end
    if state.slow and now - lastRefreshAt >= 0.18 then
        lastRefreshAt = now
        if not humanoid.Sit and not humanoid.PlatformStand then
            if humanoid.WalkSpeed < settings.walkSpeed then
                humanoid.WalkSpeed = settings.walkSpeed
                appliedWalk = true
            end
            if humanoid.UseJumpPower and humanoid.JumpPower < settings.jumpPower then
                humanoid.JumpPower = settings.jumpPower
                appliedJump = true
            end
        end
    end
    local grounded = humanoid.FloorMaterial ~= Enum.Material.Air
        and not humanoid.Sit and not humanoid.PlatformStand
        and not rag and player:GetAttribute("Grabbed") ~= true
        and root.AssemblyLinearVelocity.Magnitude < 65
    if grounded and now - lastRecoveryAt >= 0.65 then
        lastSafe, lastSafeAt = root.CFrame, now
        gui:SetAttribute("VoidProLastSafeCFrame", lastSafe)
    end
end)

-- Keep one configurable shortcut on the ORIGINAL Bot Escape button.
bind(UserInputService.InputBegan, function(input, processed)
    if processed or UserInputService:GetFocusedTextBox() then return end
    if input.KeyCode ~= Enum.KeyCode[settings.escapeKey] then return end
    if not gui.Parent then return end
    local button = gui:FindFirstChild("BotKillerRun", true)
    if button and button:IsA("TextButton") then button:Activate() end
end)
local function cleanup()
    if not alive then return end
    if healthy() then
        if appliedWalk and humanoid.WalkSpeed == settings.walkSpeed then
            humanoid.WalkSpeed = baseWalkSpeed
        end
        if appliedJump and humanoid.UseJumpPower
            and humanoid.JumpPower == settings.jumpPower then
            humanoid.JumpPower = baseJumpPower
        end
    end
    alive = false
    state = {rag = false, grab = false, void = false, slow = false}
    clear(characterConnections)
    clear(connections)
    releaseOwner(teleportOwner)
    if env.__VOIDHUB_V3_PRO_CLEANUP == cleanup then
        env.__VOIDHUB_V3_PRO_CLEANUP = nil
    end
end
env.__VOIDHUB_V3_PRO_CLEANUP = cleanup
bind(gui.Destroying, cleanup)
saveSettings()
print("[VOID HUB V3 PRO] Native GUI guard installed; no new panel or admin commands")

-- V3 SELECTED R2: compact native-GUI upgrades loaded after the stable core.
-- Preserves original GUI / loader; cannot run without the normal V3 GUI.
task.defer(function()
    local ok, why = pcall(function()
        local url = "https://raw.githubusercontent.com/VoidSlayerXX/Void-anti-tp/main/VoidHubV3_SelectedUpgrades.lua?v=20261222-r2"
        local source
        local good, value = pcall(function() return game:HttpGet(url) end)
        if good and type(value) == "string" and #value > 10000 then
            source = value
        else
            local fetch = env.request or env.http_request
            if type(fetch) ~= "function" and type(env.syn) == "table" then fetch = env.syn.request end
            if type(fetch) ~= "function" and type(env.http) == "table" then fetch = env.http.request end
            if type(fetch) ~= "function" then error("No supported HTTP method for selected upgrades") end
            local response = fetch({Url = url, Method = "GET"})
            if type(response) ~= "table" then error("Selected upgrades HTTP request failed") end
            local code = tonumber(response.StatusCode or response.Status)
            if code and (code < 200 or code >= 300) then error("HTTP " .. tostring(code)) end
            source = response.Body or response.body
        end
        if type(source) ~= "string" or #source < 10000 then error("Selected upgrades source incomplete") end
        local fn, compileError = loadstring(source)
        if type(fn) ~= "function" then error("Selected upgrades compile: " .. tostring(compileError)) end
        fn()
    end)
    if not ok then warn("[VOID HUB V3 SELECTED] " .. tostring(why)) end
end)
