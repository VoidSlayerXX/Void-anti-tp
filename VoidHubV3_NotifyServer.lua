-- VoidHub V3 Tester Notify server companion
-- Install this Script in ServerScriptService in a Roblox experience you own.
-- Recipients explicitly opt in using the companion LocalScript GUI.
-- No chat commands; no unverified RequestPrompt calls.
local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")

local OWNER_IDS={} -- For group-owned experiences add authorized UserIds here.
local INTERVAL=60
local CONSENT_SECONDS=600
local MAX_RECIPIENTS=20

local remote=ReplicatedStorage:FindFirstChild("VoidHubV3Notify")
if remote and not remote:IsA("RemoteEvent") then
    error("VoidHubV3Notify must be a RemoteEvent")
end
if not remote then
    remote=Instance.new("RemoteEvent")
    remote.Name="VoidHubV3Notify"
    remote.Parent=ReplicatedStorage
end

local consentExpiry={}
local lastSentAt={}

local function isSenderAuthorized(player)
    if OWNER_IDS[player.UserId] then return true end
    return game.CreatorType==Enum.CreatorType.User and player.UserId==game.CreatorId
end

remote.OnServerEvent:Connect(function(sender,action,value)
    if action=="SetConsent" then
        if value==true then
            consentExpiry[sender.UserId]=os.clock()+CONSENT_SECONDS
        else
            consentExpiry[sender.UserId]=nil
        end
        remote:FireClient(sender,"ConsentStatus",value==true)
        return
    end
    if action~="NotifyTesters" or not isSenderAuthorized(sender) then return end
    local now=os.clock()
    if lastSentAt[sender.UserId] and now-lastSentAt[sender.UserId]<INTERVAL then
        return
    end
    lastSentAt[sender.UserId]=now
    local sent=0
    for _,target in ipairs(Players:GetPlayers()) do
        if target~=sender and sent<MAX_RECIPIENTS then
            local untilTime=consentExpiry[target.UserId]
            if untilTime and untilTime>now then
                remote:FireClient(target,"Deliver",sender.DisplayName)
                sent+=1
            end
        end
    end
    remote:FireClient(sender,"Status",sent)
end)

Players.PlayerRemoving:Connect(function(player)
    consentExpiry[player.UserId]=nil
    lastSentAt[player.UserId]=nil
end)
