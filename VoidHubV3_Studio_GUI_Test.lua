-- VoidHub V3 - Studio GUI compatibility test
-- Safe, local UI prototype for Roblox Studio. Does NOT run exploit code,
-- invoke game remotes, or attempt to avoid an experience's anti-cheat.
-- Install as a LocalScript in StarterPlayer > StarterPlayerScripts.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local previous = playerGui:FindFirstChild("VoidHubV3_StudioGUI")
if previous then previous:Destroy() end

local DARK = {
    bg = Color3.fromRGB(22, 23, 27),
    surface = Color3.fromRGB(32, 33, 38),
    border = Color3.fromRGB(65, 66, 72),
    text = Color3.fromRGB(243, 244, 247),
    muted = Color3.fromRGB(176, 178, 185),
    button = Color3.fromRGB(42, 43, 49),
    accent = Color3.fromRGB(250, 250, 251),
    accentText = Color3.fromRGB(18, 19, 21)
}
local LIGHT = {
    bg = Color3.fromRGB(243, 244, 247),
    surface = Color3.fromRGB(255, 255, 255),
    border = Color3.fromRGB(212, 214, 220),
    text = Color3.fromRGB(28, 29, 32),
    muted = Color3.fromRGB(72, 74, 79),
    button = Color3.fromRGB(228, 230, 234),
    accent = Color3.fromRGB(28, 29, 32),
    accentText = Color3.fromRGB(250, 250, 251)
}
local theme = DARK
local themeHandlers = {}
local function themed(update)
    table.insert(themeHandlers, update)
    update(theme)
end
local function corner(parent, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius)
    c.Parent = parent
    return c
end
local function stroke(parent)
    local s = Instance.new("UIStroke")
    s.Thickness = 1
    s.Parent = parent
    themed(function(colors) s.Color = colors.border end)
    return s
end
local function label(parent, text, size, bold)
    local l = Instance.new("TextLabel")
    l.BackgroundTransparency = 1
    l.Text = text
    l.TextSize = size
    l.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.TextTruncate = Enum.TextTruncate.AtEnd
    l.Parent = parent
    themed(function(colors) l.TextColor3 = colors.text end)
    return l
end
local function makeButton(parent, text)
    local b = Instance.new("TextButton")
    b.AutoButtonColor = true
    b.Font = Enum.Font.GothamBold
    b.TextSize = 12
    b.Text = text
    b.Parent = parent
    corner(b, 6)
    themed(function(colors)
        b.BackgroundColor3 = colors.button
        b.TextColor3 = colors.text
    end)
    return b
end

local gui = Instance.new("ScreenGui")
gui.Name = "VoidHubV3_StudioGUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local main = Instance.new("Frame")
main.Name = "Main"
main.Size = UDim2.fromOffset(510, 362)
main.Position = UDim2.new(0.5, -255, 0.5, -181)
main.BorderSizePixel = 0
main.Active = true
main.ClipsDescendants = true
main.Parent = gui
corner(main, 10)
stroke(main)
themed(function(colors) main.BackgroundColor3 = colors.bg end)

local scale = Instance.new("UIScale")
scale.Parent = main
local function resizeForScreen()
    local cam = workspace.CurrentCamera
    if not cam then return end
    local view = cam.ViewportSize
    scale.Scale = math.clamp(math.min((view.X - 22) / 510, (view.Y - 32) / 362), 0.6, 1)
end
resizeForScreen()
if workspace.CurrentCamera then
    workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(resizeForScreen)
end

local header = Instance.new("Frame")
header.Name = "Header"
header.Size = UDim2.new(1, 0, 0, 48)
header.BorderSizePixel = 0
header.Parent = main
themed(function(colors) header.BackgroundColor3 = colors.surface end)

local title = label(header, "VOID HUB  V3", 18, true)
title.Position = UDim2.fromOffset(14, 7)
title.Size = UDim2.fromOffset(250, 22)
local subtitle = label(header, "VoidDivineX   |   Studio GUI Preview", 10, false)
subtitle.Position = UDim2.fromOffset(14, 29)
subtitle.Size = UDim2.fromOffset(300, 15)
themed(function(colors) subtitle.TextColor3 = colors.muted end)

local collapse = makeButton(header, "_")
collapse.Name = "Minimize"
collapse.Size = UDim2.fromOffset(28, 26)
collapse.Position = UDim2.new(1, -68, 0, 11)
local close = makeButton(header, "X")
close.Name = "Unload"
close.Size = UDim2.fromOffset(28, 26)
close.Position = UDim2.new(1, -36, 0, 11)

local tabs = Instance.new("Frame")
tabs.Name = "Tabs"
tabs.BackgroundTransparency = 1
tabs.Position = UDim2.fromOffset(12, 58)
tabs.Size = UDim2.new(1, -24, 0, 34)
tabs.Parent = main
local tabLayout = Instance.new("UIListLayout")
tabLayout.FillDirection = Enum.FillDirection.Horizontal
tabLayout.Padding = UDim.new(0, 6)
tabLayout.Parent = tabs

local content = Instance.new("ScrollingFrame")
content.Name = "Content"
content.Position = UDim2.fromOffset(12, 101)
content.Size = UDim2.new(1, -24, 1, -146)
content.BorderSizePixel = 0
content.ScrollBarThickness = 3
content.AutomaticCanvasSize = Enum.AutomaticSize.Y
content.CanvasSize = UDim2.fromOffset(0, 0)
content.Parent = main
corner(content, 7)
themed(function(colors)
    content.BackgroundColor3 = colors.surface
    content.ScrollBarImageColor3 = colors.muted
end)
local cardLayout = Instance.new("UIListLayout")
cardLayout.Padding = UDim.new(0, 6)
cardLayout.SortOrder = Enum.SortOrder.LayoutOrder
cardLayout.Parent = content
local cardPadding = Instance.new("UIPadding")
cardPadding.PaddingTop = UDim.new(0, 8)
cardPadding.PaddingBottom = UDim.new(0, 8)
cardPadding.PaddingLeft = UDim.new(0, 8)
cardPadding.PaddingRight = UDim.new(0, 8)
cardPadding.Parent = content

local footer = label(main, "UI ONLY - no gameplay or executor functions are running.", 10, false)
footer.Position = UDim2.new(0, 14, 1, -34)
footer.Size = UDim2.new(1, -28, 0, 22)
themed(function(colors) footer.TextColor3 = colors.muted end)

local data = {
    PVP = {"Kill Aura", "Orbit", "Follow", "Bring", "Freeze"},
    Defense = {"Anti-Grab", "Auto Block", "Anti-Ragdoll", "God Mode", "Anti-Farm", "Auto-Decline", "Death-TP"},
    Movement = {"No Slow", "Walk Speed", "Jump Recovery", "Lock Emote"},
    Visual = {"Player Labels", "Healthbars", "Friend / Target Tags", "GUI Scale"}
}
local order = {"PVP", "Defense", "Movement", "Visual"}
local tabButtons = {}
local activeTab = "Defense"

local function showTab(name)
    activeTab = name
    for _, item in ipairs(content:GetChildren()) do
        if item:IsA("Frame") then item:Destroy() end
    end
    for _, itemName in ipairs(data[name]) do
        local card = Instance.new("Frame")
        card.Name = itemName:gsub("[^%w]", "")
        card.Size = UDim2.new(1, -4, 0, 35)
        card.BorderSizePixel = 0
        card.Parent = content
        corner(card, 6)
        stroke(card)
        themed(function(colors)
            if card.Parent then card.BackgroundColor3 = colors.bg end
        end)
        local nameLabel = label(card, itemName, 12, true)
        nameLabel.Position = UDim2.fromOffset(11, 0)
        nameLabel.Size = UDim2.new(1, -119, 1, 0)
        local preview = label(card, "UI ONLY", 10, true)
        preview.TextXAlignment = Enum.TextXAlignment.Right
        preview.Position = UDim2.new(1, -105, 0, 0)
        preview.Size = UDim2.fromOffset(92, 35)
        themed(function(colors)
            if preview.Parent then preview.TextColor3 = colors.muted end
        end)
    end
    for tabName, b in pairs(tabButtons) do
        themed(function(colors)
            if not b.Parent then return end
            local selected = (tabName == activeTab)
            b.BackgroundColor3 = selected and colors.accent or colors.button
            b.TextColor3 = selected and colors.accentText or colors.text
        end)
    end
end
for _, tabName in ipairs(order) do
    local b = makeButton(tabs, tabName)
    b.Name = tabName
    b.Size = UDim2.new(0.25, -5, 1, 0)
    tabButtons[tabName] = b
    b.MouseButton1Click:Connect(function() showTab(tabName) end)
end
showTab(activeTab)

local minimized = false
collapse.MouseButton1Click:Connect(function()
    minimized = not minimized
    tabs.Visible = not minimized
    content.Visible = not minimized
    footer.Visible = not minimized
    main.Size = minimized and UDim2.fromOffset(510, 48) or UDim2.fromOffset(510, 362)
    collapse.Text = minimized and "+" or "_"
end)
close.MouseButton1Click:Connect(function() gui:Destroy() end)

-- Drag using mouse or touch. Never captures keyboard controls used by Roblox.
local dragging = false
local startInput = nil
local startPosition = nil
header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        startInput = input.Position
        startPosition = main.Position
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if not dragging or not startInput or not startPosition then return end
    if input.UserInputType ~= Enum.UserInputType.MouseMovement
        and input.UserInputType ~= Enum.UserInputType.Touch then return end
    local delta = input.Position - startInput
    main.Position = UDim2.new(
        startPosition.X.Scale, startPosition.X.Offset + delta.X,
        startPosition.Y.Scale, startPosition.Y.Offset + delta.Y
    )
end)

-- Left Control toggles the preview, as requested for the original V3 GUI.
UserInputService.InputBegan:Connect(function(input, processed)
    if processed or not gui.Parent then return end
    if input.KeyCode == Enum.KeyCode.LeftControl then
        main.Visible = not main.Visible
    end
end)

print("[VoidHub V3 Studio] UI preview loaded; no exploit functions initialized")
