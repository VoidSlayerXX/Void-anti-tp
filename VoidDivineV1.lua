-- VoidDivine V1 | Anti Grab (client-side prototype)
-- Standalone black/white GUI. No remotes, executor hiding or anti-cheat bypass.
-- Target position supplied by the user: X -11.7, Y 3.4, Z 484.5
-- If the server owns grab state, it may reject/correct a local teleport.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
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

local running = true
local enabled = false
local connections = {}
local currentCharacter = nil
local savedSafeCFrame = nil
local grabLatched = false
local lastTriggeredAt = -math.huge
local targetPosition = Vector3.new(-11.7, 3.4, 484.5)
local cooldownSeconds = 2.5
local transitSeconds = 0.18
local statusText = nil
local toggleButton = nil

local function bind(signal, callback)
    local connection = signal:Connect(callback)
    connections[#connections + 1] = connection
    return connection
end

local playerGui = player:WaitForChild("PlayerGui")
local old = playerGui:FindFirstChild("VoidDivineV1")
if old then old:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "VoidDivineV1"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.DisplayOrder = 120
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local main = Instance.new("Frame")
main.Name = "Main"
main.Size = UDim2.fromOffset(286, 155)
main.Position = UDim2.new(0.5, -143, 0.25, 0)
main.BackgroundColor3 = Color3.fromRGB(17, 17, 17)
main.BorderColor3 = Color3.fromRGB(80, 80, 80)
main.BorderSizePixel = 1
main.Active = true
main.Parent = gui
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 8)

local title = Instance.new("TextLabel")
title.Name = "Title"
title.Size = UDim2.new(1, -44, 0, 33)
title.Position = UDim2.fromOffset(12, 0)
title.BackgroundTransparency = 1
title.Text = "VOID DIVINE  V1"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 15
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = main

local close = Instance.new("TextButton")
close.Size = UDim2.fromOffset(29, 26)
close.Position = UDim2.new(1, -35, 0, 4)
close.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
close.Text = "X"
close.TextColor3 = Color3.new(1, 1, 1)
close.Font = Enum.Font.GothamBold
close.TextSize = 14
close.Parent = main
Instance.new("UICorner", close).CornerRadius = UDim.new(0, 5)

local separator = Instance.new("Frame")
separator.Size = UDim2.new(1, -20, 0, 1)
separator.Position = UDim2.fromOffset(10, 35)
separator.BackgroundColor3 = Color3.fromRGB(84, 84, 84)
separator.BorderSizePixel = 0
separator.Parent = main

toggleButton = Instance.new("TextButton")
toggleButton.Name = "AntiGrab"
toggleButton.Size = UDim2.new(1, -24, 0, 39)
toggleButton.Position = UDim2.fromOffset(12, 47)
toggleButton.BackgroundColor3 = Color3.fromRGB(48, 48, 48)
toggleButton.Text = "Anti Grab    OFF"
toggleButton.TextColor3 = Color3.new(1, 1, 1)
toggleButton.Font = Enum.Font.GothamBold
toggleButton.TextSize = 14
toggleButton.Parent = main
Instance.new("UICorner", toggleButton).CornerRadius = UDim.new(0, 5)

statusText = Instance.new("TextLabel")
statusText.Name = "Status"
statusText.Size = UDim2.new(1, -20, 0, 35)
statusText.Position = UDim2.fromOffset(10, 93)
statusText.BackgroundTransparency = 1
statusText.Text = "Status: OFF"
statusText.TextWrapped = true
statusText.TextColor3 = Color3.fromRGB(215, 215, 215)
statusText.Font = Enum.Font.Gotham
statusText.TextSize = 11
statusText.TextXAlignment = Enum.TextXAlignment.Center
statusText.Parent = main

local coordinateText = Instance.new("TextLabel")
coordinateText.Size = UDim2.new(1, -20, 0, 17)
coordinateText.Position = UDim2.fromOffset(10, 130)
coordinateText.BackgroundTransparency = 1
coordinateText.Text = "Target: -11.7, 3.4, 484.5"
coordinateText.TextColor3 = Color3.fromRGB(165, 165, 165)
coordinateText.Font = Enum.Font.Gotham
coordinateText.TextSize = 10
coordinateText.Parent = main

local function status(s)
    if running and statusText and statusText.Parent then
        statusText.Text = "Status: " .. s
    end
end

-- Drag title/header using mouse or touch.
local dragging, dragStart, frameStart = false, nil, nil
bind(title.InputBegan, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        frameStart = main.Position
    end
end)
bind(UserInputService.InputChanged, function(input)
    if not dragging or not dragStart or not frameStart then return end
    if input.UserInputType ~= Enum.UserInputType.MouseMovement
        and input.UserInputType ~= Enum.UserInputType.Touch then return end
    local delta = input.Position - dragStart
    main.Position = UDim2.new(
        frameStart.X.Scale, frameStart.X.Offset + delta.X,
        frameStart.Y.Scale, frameStart.Y.Offset + delta.Y
    )
end)
bind(UserInputService.InputEnded, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)

local trueFlags = {
    "Grabbed", "IsGrabbed", "BeingGrabbed", "Carried", "IsCarried",
    "BeingCarried", "BeingHeld", "IsHeld", "Restrained"
}
local outgoingFlags = {
    "Carrying", "IsCarrying", "HoldingPlayer", "IsHolding",
    "GrabTarget", "CarryingTarget", "HeldPlayer"
}
local function hasTruthyFlag(obj, names)
    if not obj then return false end
    for _, name in ipairs(names) do
        local attr = obj:GetAttribute(name)
        if attr == true then return true end
        local child = obj:FindFirstChild(name)
        if child and (child:IsA("BoolValue") and child.Value == true
            or child:IsA("ObjectValue") and child.Value ~= nil) then
            return true
        end
    end
    return false
end

local function isOutbound(character, humanoid)
    return hasTruthyFlag(character, outgoingFlags)
        or hasTruthyFlag(humanoid, outgoingFlags)
        or hasTruthyFlag(player, outgoingFlags)
end

-- Only use restraint signals on our character; never force other players' positions.
-- PlatformStand by itself is not proof of a grab (ragdoll can also set it).
local function isGrabbed(character, humanoid)
    if isOutbound(character, humanoid) then return false end
    if hasTruthyFlag(character, trueFlags)
        or hasTruthyFlag(humanoid, trueFlags)
        or hasTruthyFlag(player, trueFlags) then
        return true
    end
    -- Conservative fallback for games that create a named carry weld.
    -- A namelike match alone is not enough: require a restraint state.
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

local function resetCharacter(character)
    currentCharacter = character
    savedSafeCFrame = nil
    grabLatched = false
    status(enabled and "Watching for a confirmed grab" or "OFF")
end
bind(player.CharacterAdded, resetCharacter)
if player.Character then resetCharacter(player.Character) end

local function stop()
    if not running then return end
    running = false
    enabled = false
    for _, connection in ipairs(connections) do
        pcall(function() connection:Disconnect() end)
    end
    table.clear(connections)
    if gui and gui.Parent then gui:Destroy() end
    if env.__VOIDDIVINE_V1_STOP == stop then
        env.__VOIDDIVINE_V1_STOP = nil
    end
end
env.__VOIDDIVINE_V1_STOP = stop
bind(close.Activated, stop)

bind(toggleButton.Activated, function()
    enabled = not enabled
    toggleButton.Text = enabled and "Anti Grab    ON" or "Anti Grab    OFF"
    toggleButton.BackgroundColor3 = enabled
        and Color3.fromRGB(95, 95, 95) or Color3.fromRGB(48, 48, 48)
    if not enabled then grabLatched = false end
    status(enabled and "Watching for a confirmed grab" or "OFF")
end)

task.spawn(function()
    while running do
        task.wait(0.12)
        if not enabled then continue end
        local character = player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if not character or not humanoid or not root or humanoid.Health <= 0 then
            status("Waiting for character")
            continue
        end
        if currentCharacter ~= character then resetCharacter(character) end

        local held = isGrabbed(character, humanoid)
        if held then
            if not grabLatched and savedSafeCFrame
                and os.clock() - lastTriggeredAt >= cooldownSeconds then
                grabLatched = true
                lastTriggeredAt = os.clock()
                local returnCFrame = savedSafeCFrame
                status("Grab signal found; trying local recovery")
                local ok, err = pcall(function()
                    character:PivotTo(CFrame.new(targetPosition))
                    task.wait(transitSeconds)
                    if running and enabled and player.Character == character then
                        character:PivotTo(returnCFrame)
                    end
                end)
                if not ok then
                    status("Recovery error: " .. tostring(err))
                else
                    status("Return attempted; server may correct position")
                end
            end
        else
            grabLatched = false
            -- Keep a real pre-grab position. Do not save during a carry,
            -- jump, ragdoll, seated state or any freefall.
            if not isOutbound(character, humanoid)
                and not humanoid.PlatformStand
                and not humanoid.Sit
                and humanoid.FloorMaterial ~= Enum.Material.Air
                and root.Position.Y > -100 then
                savedSafeCFrame = character:GetPivot()
            end
        end
    end
end)

print("[VOID DIVINE V1] GUI loaded. Anti Grab OFF by default.")
