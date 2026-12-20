-- VOID HUB V3 KILL BOT R2: OWNER-AUTHORIZED PvP AUTO REPEAT
-- Install this Script in ServerScriptService of an experience you own.
-- Auto repeat only targets players who opted into this PvP mechanic:
-- your SERVER game logic must set player:SetAttribute("KillBotPvPOptIn", true)
-- after that player has explicitly joined the opted-in mode.
-- Set it false to cancel repeat immediately. Never trust a client-set flag.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")

local ADMINS={
    -- [123456789] = true, -- add your UserId for a group-owned experience
}
local function isAdmin(player)
    if not player or not player.Parent then return false end
    if ADMINS[player.UserId]==true then return true end
    return game.CreatorType==Enum.CreatorType.User
        and player.UserId==game.CreatorId
end

local remote=RS:FindFirstChild("VoidHubV3KillBotRequest")
if remote and not remote:IsA("RemoteEvent") then
    warn("[V3 KILL BOT] Name conflict with non-RemoteEvent")
    return
end
if not remote then
    remote=Instance.new("RemoteEvent")
    remote.Name="VoidHubV3KillBotRequest"
    remote.Parent=RS
end

local lastRequest={}
local repeatSessions={}
local MIN_REQUEST_GAP=2
local MIN_RESPAWN_GAP=3
local RESPAWN_DELAY=1.25
local TARGET_OPT_IN_ATTRIBUTE="KillBotPvPOptIn"

local function respond(player,success,message,action)
    if player and player.Parent then
        remote:FireClient(player,success,tostring(message),action)
    end
end
local function findPlayer(username)
    if type(username)~="string" or #username<3 or #username>20
        or not string.match(username,"^[%w_]+$") then return nil end
    for _,p in ipairs(Players:GetPlayers()) do
        if string.lower(p.Name)==string.lower(username) then return p end
    end
    return nil
end
local function eliminate(target,character)
    if target.Character~=character or not character then return false end
    local hum=character:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health<=0 then return false end
    character:PivotTo(CFrame.new(0,50,0))
    hum.Health=0
    return true
end
local function clearRepeat(ownerId,message,notify)
    local session=repeatSessions[ownerId]
    if not session then return false end
    repeatSessions[ownerId]=nil
    session.active=false
    for _,conn in ipairs(session.connections) do
        pcall(function() conn:Disconnect() end)
    end
    if notify then
        local owner=Players:GetPlayerByUserId(ownerId)
        respond(owner,true,message or "Auto Repeat stopped.","repeat_stopped")
    end
    return true
end

local function killOnRespawn(session,character)
    task.delay(RESPAWN_DELAY,function()
        local owner=Players:GetPlayerByUserId(session.ownerId)
        local target=Players:GetPlayerByUserId(session.targetId)
        if not session.active or repeatSessions[session.ownerId]~=session then return end
        if not isAdmin(owner) or not target then
            clearRepeat(session.ownerId,"Auto Repeat stopped (owner/target left).",true)
            return
        end
        if target:GetAttribute(TARGET_OPT_IN_ATTRIBUTE)~=true then
            clearRepeat(session.ownerId,"Auto Repeat stopped: target left opted-in PvP.",true)
            return
        end
        local delta=os.clock()-session.lastKill
        if delta<MIN_RESPAWN_GAP then
            task.wait(MIN_RESPAWN_GAP-delta)
            if not session.active or repeatSessions[session.ownerId]~=session
                or target:GetAttribute(TARGET_OPT_IN_ATTRIBUTE)~=true then return end
        end
        if eliminate(target,character) then
            session.lastKill=os.clock()
            respond(owner,true,"Auto Repeat: @"..target.Name..
                " eliminated on spawn. ON until stopped/opt-out.","repeat_hit")
        end
    end)
end

remote.OnServerEvent:Connect(function(sender,modeOrUsername,username)
    if not isAdmin(sender) then
        respond(sender,false,"Denied: this is for the game owner/admin only.")
        return
    end
    local mode=modeOrUsername
    if mode~="once" and mode~="repeat_on" and mode~="repeat_off" then
        username=modeOrUsername
        mode="once" -- compatibility with V3 R1's manual button
    end
    local id=sender.UserId
    if mode=="repeat_off" then
        clearRepeat(id,nil,false)
        respond(sender,true,"Auto Repeat: OFF.","repeat_off")
        return
    end

    local now=os.clock()
    if now-(lastRequest[id] or -math.huge)<MIN_REQUEST_GAP then
        respond(sender,false,"Wait 2 seconds between requests.",mode)
        return
    end
    lastRequest[id]=now

    local target=findPlayer(username)
    if not target or target==sender then
        respond(sender,false,"Target not found in this server.",mode)
        return
    end

    if mode=="once" then
        if eliminate(target,target.Character) then
            respond(sender,true,"@"..target.Name..
                " moved to (0,50,0) and eliminated.","once")
        else
            respond(sender,false,"Target is not alive or has not spawned.","once")
        end
        return
    end

    if mode=="repeat_on" then
        if target:GetAttribute(TARGET_OPT_IN_ATTRIBUTE)~=true then
            respond(sender,false,"Target must opt into your game's PvP repeat mode.",mode)
            return
        end
        clearRepeat(id,nil,false)
        local session={
            ownerId=id,
            targetId=target.UserId,
            active=true,
            lastKill=-math.huge,
            connections={},
        }
        repeatSessions[id]=session
        session.connections[#session.connections+1]=target.CharacterAdded:Connect(function(character)
            killOnRespawn(session,character)
        end)
        session.connections[#session.connections+1]=target:GetAttributeChangedSignal(TARGET_OPT_IN_ATTRIBUTE):Connect(function()
            if target:GetAttribute(TARGET_OPT_IN_ATTRIBUTE)~=true then
                clearRepeat(id,"Auto Repeat stopped: target opted out of PvP.",true)
            end
        end)
        respond(sender,true,"Auto Repeat: ON for @"..target.Name..
            " (opted-in PvP; repeats on respawn).","repeat_on")
        if target.Character then killOnRespawn(session,target.Character) end
    end
end)

Players.PlayerRemoving:Connect(function(player)
    local id=player.UserId
    clearRepeat(id,nil,false)
    lastRequest[id]=nil
    for ownerId,session in pairs(repeatSessions) do
        if session.targetId==id then
            clearRepeat(ownerId,"Auto Repeat stopped: target left this server.",true)
        end
    end
end)
