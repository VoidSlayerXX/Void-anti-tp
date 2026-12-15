-- VoidHub V3: owner-controlled in-game announcements (place in ServerScriptService).
-- Uses an official server RemoteEvent; does not forge player carry requests.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local INTERVAL_SECONDS = 30
local ANNOUNCEMENT_TITLE = "VoidHub"
local ANNOUNCEMENT_TEXT = "Game announcement"
local EXTRA_ADMIN_USER_IDS = {
    -- [123456789] = true, -- for group-owned games, add your real Roblox UserId
}

local function ensureRemote(name)
    local existing = ReplicatedStorage:FindFirstChild(name)
    if existing then
        assert(existing:IsA("RemoteEvent"), name .. " must be a RemoteEvent")
        return existing
    end
    local remote = Instance.new("RemoteEvent")
    remote.Name = name
    remote.Parent = ReplicatedStorage
    return remote
end

local announcement = ensureRemote("VoidHubV3_Announcement")
local control = ensureRemote("VoidHubV3_AnnouncementControl")
local state = ensureRemote("VoidHubV3_AnnouncementState")

local enabled = false
local nextSendAt = math.huge

local function isAdmin(player)
    return EXTRA_ADMIN_USER_IDS[player.UserId] == true
        or (game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId)
end

local function sendState(player)
    state:FireClient(player, isAdmin(player), enabled)
end

local function broadcastState()
    for _, player in ipairs(Players:GetPlayers()) do
        sendState(player)
    end
end

control.OnServerEvent:Connect(function(player, action)
    if action == "state" then
        sendState(player)
        return
    end
    if action ~= "toggle" or not isAdmin(player) then
        return
    end
    enabled = not enabled
    nextSendAt = enabled and os.clock() or math.huge
    broadcastState()
end)

Players.PlayerAdded:Connect(function(player)
    task.defer(function()
        if player.Parent == Players then
            sendState(player)
        end
    end)
end)

task.spawn(function()
    while true do
        if enabled and os.clock() >= nextSendAt then
            announcement:FireAllClients(ANNOUNCEMENT_TITLE, ANNOUNCEMENT_TEXT)
            nextSendAt = os.clock() + INTERVAL_SECONDS
        end
        task.wait(0.25)
    end
end)
