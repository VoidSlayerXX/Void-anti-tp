-- VoidHub V4 / Self Defense: Anti Farm + God Mode controls.
-- Native V4 local event-driven hit recovery, NO V3 loader or second GUI.
-- Self-only movement, bounded by HP loss; server authority may reject it.
local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local player=Players.LocalPlayer
local env=_G
pcall(function() if type(getgenv)=="function" and type(getgenv())=="table" then env=getgenv() end end)
if type(env)~="table" then env=_G end
if type(env.__VOIDHUB_V4_SELF_DEFENSE_STOP)=="function" then
    pcall(env.__VOIDHUB_V4_SELF_DEFENSE_STOP)
end
local alive=true
local farmOn=false
local godOn=false
local connections={}
local lastKnownHP=nil
local lastSafe=nil
local lastRoot=nil
local lastSample=0
local lastFarmAt=-math.huge
local lastGodAt=-math.huge
local dodges=0
local farmReturns=0
local pendingGod=false
local function connect(signal,fn)
    local c=signal:Connect(fn)
    connections[#connections+1]=c
    return c
end
local function current()
    local character=player.Character
    local root=character and character:FindFirstChild("HumanoidRootPart")
    local humanoid=character and character:FindFirstChildOfClass("Humanoid")
    return character,root,humanoid
end
local function busy(character,root,humanoid)
    if not character or not root or not humanoid or humanoid.Health<=0 then return true end
    if humanoid.SeatPart then return true end
    if root.Anchored or humanoid.PlatformStand then return true end
    if os.clock()-(lastGodAt or -math.huge)<0.16 then return true end
    local gui=player:FindFirstChildOfClass("PlayerGui")
        and player.PlayerGui:FindFirstChild("VoidHubV4Main")
    if gui and (gui:GetAttribute("VoidGodModeTeleportActive")==true
        or gui:GetAttribute("AntiGrabRecovering")==true) then return true end
    return false
end
local function healthChanged(health)
    local character,root,humanoid=current()
    if not alive or not character or not root or not humanoid then return end
    local previous=lastKnownHP
    lastKnownHP=health
    if not previous or health>=previous-0.05 or health<=0 then return end
    local now=os.clock()
    local baseline=lastSafe
    if farmOn and baseline and not busy(character,root,humanoid)
        and now-lastFarmAt>=1.3
        and (root.Position-baseline.Position).Magnitude>=15 then
        lastFarmAt=now
        local recovered=pcall(function()
            root.CFrame=baseline
            root.AssemblyLinearVelocity=Vector3.zero
        end)
        if recovered then farmReturns+=1 end
        return
    end
    if godOn and not pendingGod and now-lastGodAt>=1.0
        and not busy(character,root,humanoid) then
        pendingGod=true
        lastGodAt=now
        local at=root.CFrame
        local gui=player:FindFirstChildOfClass("PlayerGui")
            and player.PlayerGui:FindFirstChild("VoidHubV4Main")
        if gui then gui:SetAttribute("VoidGodModeTeleportActive",true) end
        local ok=pcall(function()
            root.CFrame=at*CFrame.new(0,-20,0)
            root.AssemblyLinearVelocity=Vector3.zero
        end)
        if ok then dodges+=1 end
        task.delay(0.14,function()
            if alive and player.Character==character and root.Parent then
                pcall(function()
                    root.CFrame=at
                    root.AssemblyLinearVelocity=Vector3.zero
                end)
            end
            if gui and gui.Parent then gui:SetAttribute("VoidGodModeTeleportActive",false) end
            pendingGod=false
        end)
    end
end
local function attach(character)
    lastKnownHP=nil
    lastSafe=nil
    lastRoot=nil
    local humanoid=character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid",5)
    if not humanoid then return end
    lastKnownHP=humanoid.Health
    connect(humanoid.HealthChanged,healthChanged)
end
connect(player.CharacterAdded,attach)
if player.Character then attach(player.Character) end
connect(RunService.Heartbeat,function()
    if not alive or not (godOn or farmOn) then return end
    local now=os.clock()
    if now-lastSample<0.12 then return end
    lastSample=now
    local character,root,humanoid=current()
    if not busy(character,root,humanoid) then
        if lastRoot~=root then lastRoot=root; lastSafe=root.CFrame end
        if not pendingGod then
            lastSafe=root.CFrame
        end
    end
end)
local api={}
function api.SetAntiFarm(on)
    farmOn=on==true
    return farmOn
end
function api.SetGodMode(on)
    godOn=on==true
    return godOn
end
function api.Status()
    return {farm=farmOn,god=godOn,returns=farmReturns,dodges=dodges}
end
function api.Stop()
    if not alive then return end
    alive=false
    farmOn=false
    godOn=false
    for _,c in ipairs(connections) do pcall(function() c:Disconnect() end) end
    table.clear(connections)
    local gui=player:FindFirstChildOfClass("PlayerGui")
      and player.PlayerGui:FindFirstChild("VoidHubV4Main")
    if gui and gui.Parent then gui:SetAttribute("VoidGodModeTeleportActive",false) end
    if env.__VOIDHUB_V4_SELF_DEFENSE_STOP==api.Stop then
      env.__VOIDHUB_V4_SELF_DEFENSE_STOP=nil
    end
end
env.__VOIDHUB_V4_SELF_DEFENSE_STOP=api.Stop
return api
