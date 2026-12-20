-- VOID HUB V3 KILL BOT: SERVER COMPANION (Roblox Studio)
-- Install in ServerScriptService of an experience you OWN.
-- The creator account can use it; group-owned games must add authorized
-- UserIds to ADMINS below. Never trust the username supplied by a client.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local ADMINS={
    -- [123456789] = true, -- replace with your Roblox UserId for group games
}
local function isAdmin(player)
    if ADMINS[player.UserId]==true then return true end
    return game.CreatorType==Enum.CreatorType.User
        and player.UserId==game.CreatorId
end

local remote=RS:FindFirstChild("VoidHubV3KillBotRequest")
if remote and not remote:IsA("RemoteEvent") then
    warn("VoidHubV3KillBotRequest exists but is not a RemoteEvent.")
    return
end
if not remote then
    remote=Instance.new("RemoteEvent")
    remote.Name="VoidHubV3KillBotRequest"
    remote.Parent=RS
end

local last={}
local function reply(player,success,message)
    if player and player.Parent then
        remote:FireClient(player,success,message)
    end
end
remote.OnServerEvent:Connect(function(sender,username)
    if not isAdmin(sender) then
        reply(sender,false,"Denied: not a game owner/admin.")
        return
    end
    if type(username)~="string" or #username<3 or #username>20
        or not string.match(username,"^[%w_]+$") then
        reply(sender,false,"Invalid target username.")
        return
    end
    local now=os.clock()
    if now-(last[sender.UserId] or -100)>=0
        and now-(last[sender.UserId] or -100)<2 then
        reply(sender,false,"Wait 2 seconds between requests.")
        return
    end
    last[sender.UserId]=now
    local target=nil
    for _,other in ipairs(Players:GetPlayers()) do
        if string.lower(other.Name)==string.lower(username) then
            target=other
            break
        end
    end
    if not target or target==sender then
        reply(sender,false,"Target not found in this server.")
        return
    end
    local character=target.Character
    local humanoid=character and character:FindFirstChildOfClass("Humanoid")
    if not (character and humanoid and humanoid.Health>0) then
        reply(sender,false,"Target is not alive or has not spawned.")
        return
    end
    character:PivotTo(CFrame.new(0,50,0))
    humanoid.Health=0
    reply(sender,true,"@"..target.Name.." teleported to (0,50,0) and eliminated.")
end)
Players.PlayerRemoving:Connect(function(player)
    last[player.UserId]=nil
end)
