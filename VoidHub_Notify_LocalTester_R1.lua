-- VoidHub Notify Tester R1
-- Standalone local-only notification GUI. Does not send remote requests to other players.
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local player = Players.LocalPlayer
if not player then return end
local playerGui = player:WaitForChild("PlayerGui", 10)
if not playerGui then return end

local previous = playerGui:FindFirstChild("VoidHubNotifyTesterR1")
if previous then previous:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "VoidHubNotifyTesterR1"
gui.ResetOnSpawn = false
gui.DisplayOrder = 1000
gui.Parent = playerGui

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(295, 190)
panel.BackgroundColor3 = Color3.fromRGB(20, 21, 25)
panel.BorderSizePixel = 0
panel.Active = true
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 12)
local border = Instance.new("UIStroke")
border.Color = Color3.fromRGB(97, 99, 107)
border.Transparency = 0.35
border.Thickness = 1
border.Parent = panel

local function label(name, text, pos, size, fontSize)
    local object = Instance.new("TextLabel")
    object.Name = name
    object.BackgroundTransparency = 1
    object.Position = pos
    object.Size = size
    object.Text = text
    object.TextColor3 = Color3.fromRGB(244, 245, 248)
    object.Font = Enum.Font.GothamBold
    object.TextSize = fontSize
    object.TextXAlignment = Enum.TextXAlignment.Left
    object.Parent = panel
    return object
end

local function button(name, text, pos, size)
    local object = Instance.new("TextButton")
    object.Name = name
    object.Position = pos
    object.Size = size
    object.Text = text
    object.TextColor3 = Color3.fromRGB(15, 16, 19)
    object.BackgroundColor3 = Color3.fromRGB(240, 241, 243)
    object.Font = Enum.Font.GothamBold
    object.TextSize = 12
    object.BorderSizePixel = 0
    object.Parent = panel
    Instance.new("UICorner", object).CornerRadius = UDim.new(0, 7)
    return object
end

local header = label("DragHandle", "VOIDHUB  /  NOTIFY TESTER", UDim2.fromOffset(12, 7), UDim2.fromOffset(235, 31), 13)
header.Active = true
local close = button("Close", "X", UDim2.fromOffset(262, 10), UDim2.fromOffset(23, 23))
local description = label("Description", "Local notifications only - every 3 seconds", UDim2.fromOffset(12, 40), UDim2.fromOffset(270, 19), 10)
description.Font = Enum.Font.Gotham
description.TextColor3 = Color3.fromRGB(165, 169, 180)

local message = Instance.new("TextBox")
message.Name = "Message"
message.Position = UDim2.fromOffset(12, 68)
message.Size = UDim2.fromOffset(271, 31)
message.Text = "VoidHub tester notification"
message.PlaceholderText = "Enter a local notification message"
message.ClearTextOnFocus = false
message.TextSize = 12
message.Font = Enum.Font.Gotham
message.TextColor3 = Color3.fromRGB(255, 255, 255)
message.BackgroundColor3 = Color3.fromRGB(40, 42, 49)
message.BorderSizePixel = 0
message.Parent = panel
Instance.new("UICorner", message).CornerRadius = UDim.new(0, 7)

local toggle = button("Toggle", "NOTIFY: OFF", UDim2.fromOffset(12, 110), UDim2.fromOffset(169, 34))
local test = button("TestOnce", "TEST ONCE", UDim2.fromOffset(189, 110), UDim2.fromOffset(94, 34))
local status = label("Status", "OFF  -  idle", UDim2.fromOffset(12, 153), UDim2.fromOffset(270, 25), 11)
status.TextColor3 = Color3.fromRGB(165, 169, 180)

local alive = true
local active = false
local generation = 0
local inputConnection

local function update()
    if not alive then return end
    toggle.Text = active and "NOTIFY: ON" or "NOTIFY: OFF"
    toggle.BackgroundColor3 = active and Color3.fromRGB(185, 229, 202) or Color3.fromRGB(240, 241, 243)
    status.Text = active and "ON  -  local-only notifications" or "OFF  -  idle"
end

local function showLocal()
    if not alive then return end
    local body = message.Text
    if body == "" then body = "VoidHub tester notification" end
    local ok = pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = "VoidHub Notify Tester",
            Text = body:sub(1, 150),
            Duration = 2
        })
    end)
    if not ok and alive then
        status.Text = "Notification API unavailable (retry in-game)"
        warn("[VoidHub Notify Tester] Local notification API unavailable.")
    end
end

toggle.Activated:Connect(function()
    active = not active
    generation += 1
    local token = generation
    update()
    if active then
        task.spawn(function()
            while alive and active and token == generation and gui.Parent do
                showLocal()
                task.wait(3)
            end
        end)
    end
end)
test.Activated:Connect(showLocal)
close.Activated:Connect(function()
    active = false
    alive = false
    generation += 1
    if inputConnection then inputConnection:Disconnect() end
    gui:Destroy()
end)

local dragging = false
local dragStart
local originalPosition
header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        originalPosition = panel.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)
inputConnection = UserInputService.InputChanged:Connect(function(input)
    if not alive then return end
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        panel.Position = UDim2.new(
            originalPosition.X.Scale, originalPosition.X.Offset + delta.X,
            originalPosition.Y.Scale, originalPosition.Y.Offset + delta.Y
        )
    end
end)
update()
print("[VoidHub Notify Tester] Standalone local GUI loaded.")
