-- VoidHub V3: optional SERVER-SIDE opt-in reminder service.
-- Install as Script under ServerScriptService in a Roblox experience you own.
-- Never deploy with a client executor. This does NOT automate RequestPrompt.
-- Recipient opt-in and rate limits are enforced on the server.
local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")

local REMOTE_NAME="VoidHubOptInReminder"
local CONSENT_ATTRIBUTE="VoidHubOptInReminder"
local INTERVAL=60
local subscribed={}
local lastRecipient={}
local lastSender={}

local remote=ReplicatedStorage:FindFirstChild(REMOTE_NAME)
if not remote then
    remote=Instance.new("RemoteEvent")
    remote.Name=REMOTE_NAME
    remote.Parent=ReplicatedStorage
end
assert(remote:IsA("RemoteEvent"),
    "VoidHubOptInReminder must be a RemoteEvent")

local function canSend(sender)
    if RunService:IsStudio() then return true end
    return game.CreatorType==Enum.CreatorType.User
        and game.CreatorId==sender.UserId
end

local function setSubscribed(player,value)
    local on=value==true
    subscribed[player.UserId]=on or nil
    player:SetAttribute(CONSENT_ATTRIBUTE,on)
end

Players.PlayerAdded:Connect(function(player)
    setSubscribed(player,false)
end)
for _,player in ipairs(Players:GetPlayers()) do
    setSubscribed(player,false)
end
Players.PlayerRemoving:Connect(function(player)
    subscribed[player.UserId]=nil
    lastRecipient[player.UserId]=nil
    lastSender[player.UserId]=nil
end)

remote.OnServerEvent:Connect(function(sender,action,arg)
    if action=="ping" then
        -- Only the game server can acknowledge active delivery support.
        if canSend(sender) then
            remote:FireClient(sender,"service_ready")
        else
            remote:FireClient(sender,"service_denied")
        end
        return
    end
    if action=="subscribe" then
        if type(arg)=="boolean" then setSubscribed(sender,arg) end
        return
    end
    if action~="remind" or not canSend(sender) then return end
    if type(arg)~="number" then return end
    local target=Players:GetPlayerByUserId(arg)
    if not target or target==sender
        or not subscribed[target.UserId]
        or target:GetAttribute(CONSENT_ATTRIBUTE)~=true then return end
    local now=os.clock()
    if now-(lastRecipient[target.UserId] or -math.huge)<INTERVAL
        or now-(lastSender[sender.UserId] or -math.huge)<1 then return end
    lastRecipient[target.UserId]=now
    lastSender[sender.UserId]=now
    remote:FireClient(target,"reminder",sender.DisplayName)
    -- Server confirms forwarded messages; does not confirm display.
    if sender.Parent==Players then
        remote:FireClient(sender,"reminder_sent",target.UserId)
    end
end)
