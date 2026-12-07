-- VoidHub V2 trusted carry-request auto-accept extension.
-- Runs on the client after VoidHub starts. This does NOT increase Freeze power.
-- Only responds to incoming requests from manually allowed Roblox User IDs.
-- No Heartbeat remote spam. Disabled until explicitly enabled in V2 Settings.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
if not player then return end

local env = _G
pcall(function()
    if type(getgenv) == "function" and type(getgenv()) == "table" then
        env = getgenv()
    end
end)
if type(env.__VOIDHUB_TRUSTED_ACCEPT_STOP) == "function" then
    pcall(env.__VOIDHUB_TRUSTED_ACCEPT_STOP)
end

local config = env.__VOIDHUB_TRUSTED_ACCEPT_CONFIG
if type(config) ~= "table" then
    config = {
        Enabled = false,
        AllowedUserIds = {},
        BlockedUserIds = {},
        CooldownSeconds = 0.5,
    }
    env.__VOIDHUB_TRUSTED_ACCEPT_CONFIG = config
end
config.AllowedUserIds = type(config.AllowedUserIds) == "table" and config.AllowedUserIds or {}
config.BlockedUserIds = type(config.BlockedUserIds) == "table" and config.BlockedUserIds or {}
config.CooldownSeconds = 0.5

local active = true
local connections = {}
local lastAccepted = {}
local card

local function connect(signal, callback)
    local connection = signal:Connect(callback)
    table.insert(connections, connection)
    return connection
end

local function stop()
    active = false
    config.Enabled = false
    for _, connection in ipairs(connections) do
        pcall(function() connection:Disconnect() end)
    end
    table.clear(connections)
    table.clear(lastAccepted)
    if card and card.Parent then card:Destroy() end
    card = nil
end
env.__VOIDHUB_TRUSTED_ACCEPT_STOP = stop

local sendRequestGui = ReplicatedStorage:FindFirstChild("SendRequestGui")
    or ReplicatedStorage:WaitForChild("SendRequestGui", 8)
local carryRequest = ReplicatedStorage:FindFirstChild("CarryRequest")
    or ReplicatedStorage:WaitForChild("CarryRequest", 8)

if not (sendRequestGui and sendRequestGui:IsA("RemoteEvent")
    and carryRequest and carryRequest:IsA("RemoteEvent")) then
    warn("[VOID HUB] Trusted Accept: carry-request remotes unavailable in this game")
    stop()
    return
end

connect(sendRequestGui.OnClientEvent, function(requester)
    if not active or not config.Enabled then return end
    if env.__VOIDHUB_AUTO_DECLINE_PLUS_ENABLED==true then
        config.Enabled=false
        return
    end
    if typeof(requester) ~= "Instance" or not requester:IsA("Player")
        or requester == player or requester.Parent ~= Players then return end
    if config.AllowedUserIds[requester.UserId] ~= true
        or config.BlockedUserIds[requester.UserId] == true then return end

    local now = os.clock()
    local previous = lastAccepted[requester.UserId]
    if previous and now - previous < config.CooldownSeconds then return end
    lastAccepted[requester.UserId] = now
    -- Exactly one response per permitted incoming request.
    carryRequest:FireServer(requester, 1, 0, 1, 0, 180, 0)
end)

connect(Players.PlayerRemoving, function(p)
    lastAccepted[p.UserId] = nil
end)

local function countAllowed()
    local total = 0
    for _, enabled in pairs(config.AllowedUserIds) do
        if enabled then total += 1 end
    end
    return total
end

local function idsToText()
    local ids = {}
    for id, enabled in pairs(config.AllowedUserIds) do
        if enabled and type(id) == "number" then
            table.insert(ids, tostring(id))
        end
    end
    table.sort(ids)
    return table.concat(ids, ", ")
end

local function parseIds(value)
    local allowed = {}
    local count = 0
    for token in tostring(value):gmatch("%d+") do
        local id = tonumber(token)
        if id and id > 0 and id ~= player.UserId and not allowed[id] and count < 30 then
            allowed[id] = true
            count += 1
        end
    end
    return allowed
end

local function selectedSettings()
    local roots = {}
    local pg = player:FindFirstChildOfClass("PlayerGui")
    if pg then table.insert(roots, pg) end
    pcall(function() table.insert(roots, game:GetService("CoreGui")) end)
    pcall(function()
        if type(gethui) == "function" then table.insert(roots, gethui()) end
    end)

    local best, score = nil, -1
    for _, root in ipairs(roots) do
        if root then
            for _, candidate in ipairs(root:GetDescendants()) do
                if candidate:IsA("ScreenGui") then
                    local name = candidate.Name:lower():gsub("[^%w]", "")
                    if name:find("voidhub", 1, true)
                        or candidate:GetAttribute("VoidHubRelease") then
                        local page
                        for _, node in ipairs(candidate:GetDescendants()) do
                            if node:IsA("ScrollingFrame")
                                and node.Name:lower():find("settings", 1, true) then
                                page = node
                                break
                            end
                        end
                        if page then
                            local s = (candidate.Enabled and 20 or 0)
                                + (page.Visible and 10 or 0)
                                + (name:find("voidhubv2", 1, true) and 5 or 0)
                            if s > score then
                                best, score = page, s
                            end
                        end
                    end
                end
            end
        end
    end
    return best
end

local function addToSettings(page)
    if not active or not page or not page.Parent then return end
    if card and card.Parent == page then return end
    if card and card.Parent then card:Destroy() end

    local layout = page:FindFirstChildOfClass("UIListLayout")
    local maxOrder, bottom = 0, 10
    for _, child in ipairs(page:GetChildren()) do
        if child:IsA("GuiObject") then
            maxOrder = math.max(maxOrder, child.LayoutOrder)
            bottom = math.max(bottom, child.Position.Y.Offset + child.Size.Y.Offset + 12)
        end
    end

    card = Instance.new("Frame")
    card.Name = "VoidTrustedAcceptCard"
    card.Size = UDim2.new(1, -20, 0, 142)
    card.LayoutOrder = maxOrder + 20
    card.Position = UDim2.fromOffset(10, bottom)
    card.BorderSizePixel = 0
    card.BackgroundColor3 = Color3.fromRGB(29, 33, 43)
    card.Parent = page
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = card
    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(120, 130, 145)
    stroke.Transparency = 0.5
    stroke.Parent = card

    local title = Instance.new("TextLabel")
    title.Name = "TrustedAcceptTitle"
    title.BackgroundTransparency = 1
    title.Position = UDim2.fromOffset(12, 5)
    title.Size = UDim2.new(1, -92, 0, 26)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 13
    title.TextColor3 = Color3.new(1, 1, 1)
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Text = "TRUSTED AUTO ACCEPT"
    title.Parent = card

    local toggle = Instance.new("TextButton")
    toggle.Name = "TrustedAcceptToggle"
    toggle.Size = UDim2.fromOffset(69, 25)
    toggle.Position = UDim2.new(1, -80, 0, 6)
    toggle.Font = Enum.Font.GothamBold
    toggle.TextSize = 12
    toggle.TextColor3 = Color3.new(1, 1, 1)
    toggle.BorderSizePixel = 0
    toggle.Parent = card
    local toggleCorner = Instance.new("UICorner")
    toggleCorner.CornerRadius = UDim.new(0, 6)
    toggleCorner.Parent = toggle

    local prompt = Instance.new("TextLabel")
    prompt.Position = UDim2.fromOffset(12, 37)
    prompt.Size = UDim2.new(1, -24, 0, 18)
    prompt.BackgroundTransparency = 1
    prompt.Font = Enum.Font.Gotham
    prompt.TextSize = 11
    prompt.TextColor3 = Color3.fromRGB(184, 190, 203)
    prompt.TextXAlignment = Enum.TextXAlignment.Left
    prompt.Text = "Allowed Roblox User IDs (comma or space separated)"
    prompt.Parent = card

    local input = Instance.new("TextBox")
    input.Name = "TrustedUserIds"
    input.Size = UDim2.new(1, -24, 0, 30)
    input.Position = UDim2.fromOffset(12, 59)
    input.BackgroundColor3 = Color3.fromRGB(17, 20, 27)
    input.TextColor3 = Color3.new(1, 1, 1)
    input.PlaceholderText = "12345678, 87654321"
    input.TextSize = 12
    input.Font = Enum.Font.Gotham
    input.ClearTextOnFocus = false
    input.TextXAlignment = Enum.TextXAlignment.Left
    input.Text = idsToText()
    input.Parent = card
    local inputCorner = Instance.new("UICorner")
    inputCorner.CornerRadius = UDim.new(0, 5)
    inputCorner.Parent = input

    local status = Instance.new("TextLabel")
    status.Name = "TrustedAcceptStatus"
    status.Size = UDim2.new(1, -24, 0, 41)
    status.Position = UDim2.fromOffset(12, 96)
    status.BackgroundTransparency = 1
    status.Font = Enum.Font.Gotham
    status.TextSize = 11
    status.TextWrapped = true
    status.TextXAlignment = Enum.TextXAlignment.Left
    status.TextColor3 = Color3.fromRGB(172, 180, 196)
    status.Parent = card

    local function refresh(message)
        toggle.Text = config.Enabled and "ON" or "OFF"
        toggle.BackgroundColor3 = config.Enabled
            and Color3.fromRGB(34, 150, 100)
            or Color3.fromRGB(95, 99, 112)
        status.Text = message or ("Trusted users: " .. countAllowed()
            .. " | 0.5s cooldown | Incoming only, no spam")
    end

    connect(input.FocusLost, function()
        config.AllowedUserIds = parseIds(input.Text)
        input.Text = idsToText()
        if countAllowed() == 0 then config.Enabled = false end
        table.clear(lastAccepted)
        refresh()
    end)

    connect(toggle.Activated, function()
        if env.__VOIDHUB_AUTO_DECLINE_PLUS_ENABLED==true then
            config.Enabled=false
            refresh("Turn OFF Auto Decline+ before using Trusted Auto Accept")
            return
        end
        if not config.Enabled and countAllowed() == 0 then
            refresh("Enter at least one trusted Roblox User ID first")
            return
        end
        config.Enabled = not config.Enabled
        refresh()
    end)

    if not layout and page:IsA("ScrollingFrame") then
        page.CanvasSize = UDim2.new(0, 0, 0, bottom + 160)
    elseif layout and page:IsA("ScrollingFrame") then
        task.defer(function()
            if page.Parent and layout.Parent then
                page.CanvasSize = UDim2.new(0, 0, 0,
                    math.max(page.CanvasSize.Y.Offset, layout.AbsoluteContentSize.Y + 24))
            end
        end)
    end
    refresh()
    print("[VOID HUB] Trusted Auto Accept panel attached to V2 Settings")
end

task.spawn(function()
    for _ = 1, 100 do
        if not active then break end
        local page = selectedSettings()
        if page then
            local ok, err = pcall(addToSettings, page)
            if not ok then warn("[VOID HUB] Trusted Accept UI: " .. tostring(err)) end
        end
        task.wait(0.75)
    end
end)

print("[VOID HUB] Trusted Auto Accept loaded (OFF by default; request-only)")
