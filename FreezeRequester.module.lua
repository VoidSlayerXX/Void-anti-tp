-- VoidHub safe Freeze request helper.
-- INSTALL: Put this ModuleScript in ReplicatedStorage inside Roblox Studio.
-- Require it from your own game's LocalScript when a target player is selected.
--
-- Example (in a GUI LocalScript):
-- local FreezeRequester = require(game.ReplicatedStorage:WaitForChild("FreezeRequester"))
-- freezeButton.Activated:Connect(function()
--     FreezeRequester.Request(selectedPlayer)
-- end)
--
-- The server decides whether to allow each request. This does NOT work
-- against players in a game whose server code you do not control.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local remote = ReplicatedStorage:WaitForChild("VoidFreezeRequest", 5)
assert(remote and remote:IsA("RemoteEvent"), "Install FreezeController.server.lua on the server")

local LOCAL_COOLDOWN = 0.15
local lastSent = -math.huge
local FreezeRequester = {}

function FreezeRequester.Request(targetPlayer)
    if typeof(targetPlayer) ~= "Instance"
        or not targetPlayer:IsA("Player")
        or targetPlayer == Players.LocalPlayer then
        return false, "Select another player"
    end

    local now = os.clock()
    if now - lastSent < LOCAL_COOLDOWN then
        return false, "Cooldown active"
    end
    lastSent = now

    remote:FireServer(targetPlayer.UserId)
    return true, "Request sent (server validation applies)"
end

return FreezeRequester
