-- VoidDivine V1 | Defense Hub for Boys and Girls Highschool
-- Independent from VoidHubV3. Compact black-and-white V3-style GUI.
-- Anti Grab: local self-recovery prototype; never moves other players.
-- Auto Block: experimental! Unverified CombatService.RF.Block boolean signature.
-- No exploit concealment, anti-cheat hooks, webhook, or remote flooding.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
if not player then return end

local env = _G
pcall(function()
    if type(getgenv) == "function" and type(getgenv()) == "table" then
        env = getgenv()
    end
end)
if type(env.__VOIDDIVINE_V1_STOP) == "function" then
    pcall(env.__VOIDDIVINE_V1_STOP)
end

local alive = true
local options = {AntiGrab = false, AutoBlock = false}
local links = {}
local characterLinks = {}
local savedSafeCFrame
local lastCharacter
local grabLatched = false
local lastGrabAt = -math.huge
local grabRecovering = false
local blockBusy = false
local lastBlockAt = -math.huge
local lastHealth
local lastThreatAt = -math.huge
local safeTarget = Vector3.new(-11.7, 3.4, 484.5)
local selectedTab = "DEFENSE"
local statusText = "Ready - enable a defense feature"
local labels = {}

local function bind(signal, callback, list)
    local link = signal:Connect(callback)
    table.insert(list or links, link)
    return link
end
local function clear(list)
    for _, link in ipairs(list) do
        pcall(function() link:Disconnect() end)
    end
    table.clear(list)
end
local function hasFlag(obj, names)
    if not obj then return false end
    for _, name in ipairs(names) do
        if obj:GetAttribute(name) == true then return true end
        local child = obj:FindFirstChild(name)
        if child and (child:IsA("BoolValue") and child.Value
            or child:IsA("ObjectValue") and child.Value ~= nil) then
            return true
        end
    end
    return false
end
local incomingFlags = {
    "Grabbed", "IsGrabbed", "BeingGrabbed", "Carried",
    "IsCarried", "BeingCarried", "BeingHeld", "IsHeld", "Restrained"
}
local outgoingFlags = {
    "Carrying", "IsCarrying", "HoldingPlayer", "IsHolding",
    "GrabTarget", "CarryingTarget", "HeldPlayer"
}
local function isOutgoing(character, humanoid)
    return hasFlag(character, outgoingFlags)
        or hasFlag(humanoid, outgoingFlags)
        or hasFlag(player, outgoingFlags)
end
local function confirmedGrab(character, humanoid)
    if isOutgoing(character, humanoid) then return false end
    if hasFlag(character, incomingFlags)
        or hasFlag(humanoid, incomingFlags)
        or hasFlag(player, incomingFlags) then
        return true
    end
    -- A restraint state AND a named grab/carry weld must both be present.
    if humanoid.PlatformStand then
        for _, item in ipairs(character:GetDescendants()) do
            if item:IsA("WeldConstraint") or item:IsA("Weld") then
                local n = item.Name:lower()
                if n:find("grab", 1, true)
                    or n:find("carry", 1, true)
                    or n:find("hold", 1, true) then
                    return true
                end
            end
        end
    end
    return false
end

-- ---------------- V3-STYLE GUI ----------------
local playerGui = player:WaitForChild("PlayerGui")
local old = playerGui:FindFirstChild("VoidDivineV1")
if old then old:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "VoidDivineV1"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 150
gui.Parent = playerGui

local function round(obj, n)
    Instance.new("UICorner", obj).CornerRadius = UDim.new(0, n or 6)
end
local function text(parent, value, size, bold, align)
    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Text = value
    label.TextSize = size
    label.TextColor3 = Color3.fromRGB(240, 240, 240)
    label.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
    label.TextXAlignment = align or Enum.TextXAlignment.Left
    label.Parent = parent
    return label
end
local function button(parent, value)
    local b = Instance.new("TextButton")
    b.AutoButtonColor = true
    b.BackgroundColor3 = Color3.fromRGB(46, 46, 46)
    b.BorderSizePixel = 0
    b.Text = value
    b.Font = Enum.Font.GothamBold
    b.TextSize = 11
    b.TextColor3 = Color3.fromRGB(245, 245, 245)
    b.Parent = parent
    round(b, 5)
    return b
end
local main = Instance.new("Frame")
main.Name = "Hub"
main.Size = UDim2.fromOffset(345, 265)
main.Position = UDim2.new(0.5, -172, 0.3, 0)
main.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
main.BorderColor3 = Color3.fromRGB(101, 101, 101)
main.BorderSizePixel = 1
main.Active = true
main.Parent = gui
round(main, 9)

local header = Instance.new("Frame")
header.Name = "DragHeader"
header.Size = UDim2.new(1, 0, 0, 43)
header.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
header.BorderSizePixel = 0
header.Active = true
header.Parent = main
round(header, 9)

local title = text(header, "VOID DIVINE", 16, true)
title.Position = UDim2.fromOffset(13, 5)
title.Size = UDim2.fromOffset(212, 22)
local version = text(header, "V1  |  DEFENSE HUB", 10, false)
version.TextColor3 = Color3.fromRGB(165, 165, 165)
version.Position = UDim2.fromOffset(14, 26)
version.Size = UDim2.fromOffset(215, 14)

local minimize = button(header, "-")
minimize.Size = UDim2.fromOffset(24, 24)
minimize.Position = UDim2.new(1, -56, 0, 9)
minimize.TextSize = 17
local unload = button(header, "X")
unload.Size = UDim2.fromOffset(24, 24)
unload.Position = UDim2.new(1, -28, 0, 9)

local nav = Instance.new("Frame")
nav.Size = UDim2.fromOffset(103, 166)
nav.Position = UDim2.fromOffset(9, 51)
nav.BackgroundColor3 = Color3.fromRGB(23, 23, 23)
nav.BorderSizePixel = 0
nav.Parent = main
round(nav, 6)
local navLayout = Instance.new("UIListLayout")
navLayout.Padding = UDim.new(0, 5)
navLayout.SortOrder = Enum.SortOrder.LayoutOrder
navLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
navLayout.VerticalAlignment = Enum.VerticalAlignment.Center
navLayout.Parent = nav
local tabButtons = {}
for i, tabName in ipairs({"PVP", "DEFENSE", "MOVEMENT", "VISUAL"}) do
    local b = button(nav, tabName)
    b.Name = tabName
    b.LayoutOrder = i
    b.Size = UDim2.fromOffset(91, 33)
    b.TextSize = 11
    tabButtons[tabName] = b
end

local content = Instance.new("Frame")
content.Size = UDim2.fromOffset(219, 166)
content.Position = UDim2.fromOffset(117, 51)
content.BackgroundColor3 = Color3.fromRGB(23, 23, 23)
content.BorderSizePixel = 0
content.Parent = main
round(content, 6)

local section = text(content, "DEFENSE", 11, true)
section.Size = UDim2.fromOffset(190, 17)
section.Position = UDim2.fromOffset(12, 10)
section.TextColor3 = Color3.fromRGB(195, 195, 195)

local featureHolder = Instance.new("Frame")
featureHolder.Size = UDim2.new(1, -18, 0, 106)
featureHolder.Position = UDim2.fromOffset(9, 32)
featureHolder.BackgroundTransparency = 1
featureHolder.Parent = content

local antiGrabBtn = button(featureHolder, "ANTI GRAB                         OFF")
antiGrabBtn.Name = "AntiGrab"
antiGrabBtn.Size = UDim2.new(1, 0, 0, 39)
antiGrabBtn.Position = UDim2.fromOffset(0, 0)
antiGrabBtn.TextXAlignment = Enum.TextXAlignment.Left
antiGrabBtn.TextSize = 12

local autoBlockBtn = button(featureHolder, "AUTO BLOCK                      OFF")
autoBlockBtn.Name = "AutoBlock"
autoBlockBtn.Size = UDim2.new(1, 0, 0, 39)
autoBlockBtn.Position = UDim2.fromOffset(0, 47)
autoBlockBtn.TextXAlignment = Enum.TextXAlignment.Left
autoBlockBtn.TextSize = 12

local emptyText = text(content, "No features in this section yet.", 12, false, Enum.TextXAlignment.Center)
emptyText.Size = UDim2.new(1, -18, 0, 60)
emptyText.Position = UDim2.fromOffset(9, 48)
emptyText.TextWrapped = true
emptyText.Visible = false

local info = text(main, "", 10, false)
info.Position = UDim2.fromOffset(13, 222)
info.Size = UDim2.new(1, -24, 0, 17)
info.TextColor3 = Color3.fromRGB(214, 214, 214)
info.TextTruncate = Enum.TextTruncate.AtEnd

local footer = text(main, "Left Ctrl = toggle   |   X = unload   |   target -11.7, 3.4, 484.5", 9, false)
footer.Position = UDim2.fromOffset(13, 242)
footer.Size = UDim2.new(1, -24, 0, 14)
footer.TextColor3 = Color3.fromRGB(143, 143, 143)

local mini = button(gui, "VD")
mini.Name = "MiniGUI"
mini.Size = UDim2.fromOffset(43, 37)
mini.Position = UDim2.new(0, 16, 0.4, 0)
mini.BackgroundColor3 = Color3.fromRGB(17, 17, 17)
mini.BorderColor3 = Color3.fromRGB(180, 180, 180)
mini.BorderSizePixel = 1
mini.TextSize = 13
mini.Visible = false

local function setStatus(value)
    if not alive then return end
    statusText = value
    info.Text = "STATUS: " .. value
end
local function refresh()
    for tabName, b in pairs(tabButtons) do
        b.BackgroundColor3 = tabName == selectedTab
            and Color3.fromRGB(215, 215, 215) or Color3.fromRGB(43, 43, 43)
        b.TextColor3 = tabName == selectedTab
            and Color3.fromRGB(10, 10, 10) or Color3.fromRGB(240, 240, 240)
    end
    section.Text = selectedTab
    featureHolder.Visible = selectedTab == "DEFENSE"
    emptyText.Visible = selectedTab ~= "DEFENSE"
    for key, b in pairs({AntiGrab = antiGrabBtn, AutoBlock = autoBlockBtn}) do
        local on = options[key]
        b.Text = (key == "AntiGrab" and "  ANTI GRAB" or "  AUTO BLOCK")
            .. (on and "                    ON" or "                   OFF")
        b.BackgroundColor3 = on
            and Color3.fromRGB(216, 216, 216) or Color3.fromRGB(53, 53, 53)
        b.TextColor3 = on
            and Color3.fromRGB(18, 18, 18) or Color3.fromRGB(245, 245, 245)
    end
    setStatus(statusText)
end
for tabName, b in pairs(tabButtons) do
    bind(b.Activated, function()
        selectedTab = tabName
        refresh()
    end)
end

local function showMain(show)
    main.Visible = show
    mini.Visible = not show
end
bind(minimize.Activated, function() showMain(false) end)
bind(mini.Activated, function() showMain(true) end)
bind(UserInputService.InputBegan, function(input, processed)
    if not processed and input.KeyCode == Enum.KeyCode.LeftControl then
        showMain(not main.Visible)
    end
end)

-- Drag header, including touch devices.
local dragging = false
local dragInput, dragStart, mainStart
bind(header.InputBegan, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragInput = input
        dragStart = input.Position
        mainStart = main.Position
    end
end)
bind(UserInputService.InputChanged, function(input)
    if not dragging or not dragStart or not mainStart then return end
    if input.UserInputType == Enum.UserInputType.MouseMovement
        or input == dragInput then
        local delta = input.Position - dragStart
        main.Position = UDim2.new(
            mainStart.X.Scale, mainStart.X.Offset + delta.X,
            mainStart.Y.Scale, mainStart.Y.Offset + delta.Y
        )
    end
end)
bind(UserInputService.InputEnded, function(input)
    if input == dragInput
        or input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = false
        dragInput = nil
    end
end)

local function stop()
    if not alive then return end
    alive = false
    options.AntiGrab = false
    options.AutoBlock = false
    clear(characterLinks)
    clear(links)
    if gui.Parent then gui:Destroy() end
    if env.__VOIDDIVINE_V1_STOP == stop then
        env.__VOIDDIVINE_V1_STOP = nil
    end
end
env.__VOIDDIVINE_V1_STOP = stop
bind(unload.Activated, stop)
bind(gui.Destroying, stop)

-- ---------------- ANTI GRAB ----------------
local function onCharacter(character)
    clear(characterLinks)
    lastCharacter = character
    savedSafeCFrame = nil
    grabLatched = false
    grabRecovering = false
    lastHealth = nil
    local hum = character:WaitForChild("Humanoid", 8)
    if not hum then return end
    lastHealth = hum.Health
    bind(hum.HealthChanged, function(health)
        if lastHealth and health < lastHealth - 0.25 then
            -- A hit can precede a combo. Auto Block is triggered only if a
            -- nearby player is present, never from self-inflicted damage alone.
            lastThreatAt = os.clock()
        end
        lastHealth = health
    end, characterLinks)
end
bind(player.CharacterAdded, onCharacter)
if player.Character then task.defer(onCharacter, player.Character) end

bind(antiGrabBtn.Activated, function()
    options.AntiGrab = not options.AntiGrab
    if not options.AntiGrab then grabLatched = false end
    setStatus(options.AntiGrab
        and "Anti Grab armed (incoming grabs only)" or "Anti Grab disabled")
    refresh()
end)

local function returnAfterGrab(character, destination)
    grabRecovering = true
    setStatus("Grab signal found - restoring safe position")
    local ok, err = pcall(function()
        -- We can only attempt to move our own character.
        character:PivotTo(CFrame.new(safeTarget))
        task.wait(0.18)
        if alive and options.AntiGrab and player.Character == character then
            character:PivotTo(destination)
        end
    end)
    if alive then
        setStatus(ok and "Return attempted; server can correct it"
            or ("Recovery error: " .. tostring(err)))
    end
    grabRecovering = false
end

-- ---------------- AUTO BLOCK ----------------
-- The discovered game remote is NOT the same as V3's RF.y.
-- Its boolean argument signature is an informed guess, not verified.
local function findBlockRemote()
    local oldPackages = ReplicatedStorage:FindFirstChild("OldPackages")
    local knit = oldPackages and oldPackages:FindFirstChild("Knit")
    local services = knit and knit:FindFirstChild("Services")
    local combat = services and services:FindFirstChild("CombatService")
    local rf = combat and combat:FindFirstChild("RF")
    local result = rf and rf:FindFirstChild("Block")
    return result and result:IsA("RemoteFunction") and result or nil
end

bind(autoBlockBtn.Activated, function()
    options.AutoBlock = not options.AutoBlock
    if options.AutoBlock then
        setStatus(findBlockRemote()
            and "Auto Block armed (experimental)"
            or "Block remote not found in this game")
    else
        setStatus("Auto Block disabled")
    end
    refresh()
end)

local attackWords = {"punch", "attack", "jab", "swing", "strike", "hit", "combo", "kick"}
local attackFlags = {"Attacking", "IsAttacking", "Punching", "Swinging", "InCombat"}
local function playingAttack(hum)
    local anim = hum:FindFirstChildOfClass("Animator")
    if not anim then return false end
    local ok, tracks = pcall(function() return anim:GetPlayingAnimationTracks() end)
    if not ok then return false end
    for _, track in ipairs(tracks) do
        if track.IsPlaying then
            local name = tostring(track.Name):lower()
            for _, word in ipairs(attackWords) do
                if name:find(word, 1, true) then return true end
            end
        end
    end
    return false
end
local function nearbyThreat(character, radius, requireAttack)
    local root = character:FindFirstChild("HumanoidRootPart")
    if not root then return false end
    for _, other in ipairs(Players:GetPlayers()) do
        if other ~= player and other.Character then
            local c = other.Character
            local otherHum = c:FindFirstChildOfClass("Humanoid")
            local otherRoot = c:FindFirstChild("HumanoidRootPart")
            if otherHum and otherRoot and otherHum.Health > 0
                and (otherRoot.Position - root.Position).Magnitude <= radius then
                if not requireAttack
                    or hasFlag(c, attackFlags)
                    or hasFlag(otherHum, attackFlags)
                    or playingAttack(otherHum) then
                    return true
                end
            end
        end
    end
    return false
end

local function attemptBlock()
    if blockBusy or not alive or not options.AutoBlock then return end
    if os.clock() - lastBlockAt < 1.5 then return end
    local remote = findBlockRemote()
    if not remote then
        setStatus("Auto Block: remote unavailable")
        return
    end
    lastBlockAt = os.clock()
    blockBusy = true
    task.spawn(function()
        local ok, err = pcall(function()
            remote:InvokeServer(true)
        end)
        if not ok then
            setStatus("Block call error: " .. tostring(err))
        else
            setStatus("Block request sent (not verified)")
        end
        task.wait(0.5)
        -- We only send a matching release for a successful initial request.
        if ok and alive then
            local releaseOk, releaseError = pcall(function()
                remote:InvokeServer(false)
            end)
            if not releaseOk then
                setStatus("Block release error: " .. tostring(releaseError))
            end
        end
        blockBusy = false
    end)
end

-- A single, slow cooperative loop for both features.
-- No unconditional block spam; a block request requires evidence of a
-- nearby attacker or a recent hit with another player in close range.
task.spawn(function()
    while alive do
        task.wait(0.15)
        local character = player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if character and humanoid and root and humanoid.Health > 0 then
            local outgoing = isOutgoing(character, humanoid)
            local held = confirmedGrab(character, humanoid)

            if options.AntiGrab and held then
                if not grabLatched and not grabRecovering and savedSafeCFrame
                    and os.clock() - lastGrabAt >= 2.5 then
                    grabLatched = true
                    lastGrabAt = os.clock()
                    task.spawn(returnAfterGrab, character, savedSafeCFrame)
                end
            elseif not held then
                grabLatched = false
                if not outgoing and not grabRecovering
                    and not humanoid.PlatformStand and not humanoid.Sit
                    and humanoid.FloorMaterial ~= Enum.Material.Air
                    and root.Position.Y > -100 then
                    savedSafeCFrame = character:GetPivot()
                end
            end

            if options.AutoBlock and not held and not outgoing
                and not grabRecovering and not humanoid.Sit then
                if nearbyThreat(character, 9, true)
                    or (os.clock() - lastThreatAt <= 0.45
                        and nearbyThreat(character, 11, false)) then
                    attemptBlock()
                end
            end
        end
    end
end)

refresh()
print("[VOID DIVINE V1] V3-style GUI loaded. Anti Grab / Auto Block OFF.")
