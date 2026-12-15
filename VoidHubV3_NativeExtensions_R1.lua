-- VoidHub V3.5: three improvements INSIDE the existing native V3 Main GUI.
-- No ScreenGui, new tab, separate panel, mass requests or external modules.
-- Defense: TFK HitBack damage monitor + optional Cyber Hub Hit TP (safe local dodge).
-- Visual: 17 searchable original TFK R15 animation packs, restore originals.
-- Monitor: passive Freeze GUI event statistics (no FireServer calls).
local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local me=Players.LocalPlayer
if not me then return end
local env=_G
pcall(function()
    if type(getgenv)=="function" and type(getgenv())=="table" then env=getgenv() end
end)
if type(env.__VOIDHUB_V3_NATIVE_R1_STOP)=="function" then
    pcall(env.__VOIDHUB_V3_NATIVE_R1_STOP)
end
local alive=true
local connections={}
local characterLinks={}
local remoteLinks={}
local panelLinks={}
local mounted={}
local currentGui=nil
local accent=Color3.fromRGB(118,186,253)
local bg=Color3.fromRGB(19,28,42)
local tint=Color3.fromRGB(37,51,71)
local white=Color3.fromRGB(236,244,254)
local grey=Color3.fromRGB(172,192,212)
local function link(signal,fn,bucket)
    local connection=signal:Connect(fn)
    local list=bucket or connections
    list[#list+1]=connection
    return connection
end
local function disconnect(list)
    for _,conn in ipairs(list) do pcall(function() conn:Disconnect() end) end
    table.clear(list)
end
local function uiText(parent,name,value,x,y,width,height,size,color)
    local obj=Instance.new("TextLabel")
    obj.Name=name
    obj.BackgroundTransparency=1
    obj.Position=UDim2.fromOffset(x,y)
    obj.Size=UDim2.new(1,-width,0,height)
    obj.Font=Enum.Font.GothamSemibold
    obj.TextSize=size or 11
    obj.TextColor3=color or white
    obj.TextXAlignment=Enum.TextXAlignment.Left
    obj.TextYAlignment=Enum.TextYAlignment.Center
    obj.TextWrapped=true
    obj.Text=value
    obj.Parent=parent
    return obj
end
local function uiButton(parent,name,title,pos,size,fn)
    local obj=Instance.new("TextButton")
    obj.Name=name
    obj.Size=size
    obj.Position=pos
    obj.BorderSizePixel=0
    obj.BackgroundColor3=tint
    obj.TextColor3=white
    obj.TextSize=11
    obj.Font=Enum.Font.GothamSemibold
    obj.TextWrapped=true
    obj.Text=title
    obj.Parent=parent
    local round=Instance.new("UICorner")
    round.CornerRadius=UDim.new(0,7)
    round.Parent=obj
    if fn then link(obj.Activated,function()
        if not alive then return end
        local ok,err=pcall(fn)
        if not ok then warn("[VOID HUB V3.5 NATIVE] Button failed: "..tostring(err)) end
    end,panelLinks) end
    return obj
end
local function card(page,name,height,title)
    if not page then return nil end
    local old=page:FindFirstChild(name)
    if old then old:Destroy() end
    local frame=Instance.new("Frame")
    frame.Name=name
    frame.Size=UDim2.new(1,-18,0,height)
    frame.Position=UDim2.fromOffset(9,0)
    frame.BackgroundColor3=bg
    frame.BorderSizePixel=0
    frame.LayoutOrder=1000000
    frame.Parent=page
    local rounded=Instance.new("UICorner")
    rounded.CornerRadius=UDim.new(0,10)
    rounded.Parent=frame
    local stroke=Instance.new("UIStroke")
    stroke.Name="NativeV35Stroke"
    stroke.Color=accent
    stroke.Thickness=1
    stroke.Transparency=0.35
    stroke.Parent=frame
    local head=uiText(frame,name.."Header",title,12,8,28,26,13,white)
    head.Font=Enum.Font.GothamBold
    return frame
end
local function getGui()
    local roots={me:FindFirstChildOfClass("PlayerGui")}
    pcall(function() roots[#roots+1]=game:GetService("CoreGui") end)
    pcall(function() if type(gethui)=="function" then roots[#roots+1]=gethui() end end)
    for _,root in ipairs(roots) do
        if root then
            for _,node in ipairs(root:GetDescendants()) do
                if node:IsA("ScreenGui") and node.Name:lower():find("voidhub",1,true)
                    and not node.Name:lower():find("intro",1,true)
                    and not node.Name:lower():find("v2",1,true)
                    and node:GetAttribute("V3NativeCombatLayout")==true
                    and node:FindFirstChild("Main",true) then
                    local content=node:FindFirstChild("Content",true)
                    if content and content:FindFirstChild("Defense",true)
                        and content:FindFirstChild("Visual",true)
                        and content:FindFirstChild("Monitor",true) then
                        return node,content
                    end
                end
            end
        end
    end
    return nil,nil
end
local function layoutNative(page,section)
    if not page or not page.Parent or not section or not section.Parent then return end
    local layout=page:FindFirstChildOfClass("UIListLayout")
    if layout then
        section.LayoutOrder=1000000
        page.CanvasSize=UDim2.new(0,0,0,
            math.max(page.CanvasSize.Y.Offset,layout.AbsoluteContentSize.Y+22))
        return
    end
    local bottom=12
    for _,node in ipairs(page:GetChildren()) do
        if node~=section and node.Name~="V3N20NotifyAllDock"
            and node:IsA("GuiObject") and node.Visible
            and node.Position.Y.Scale==0 then
            local h=(node.Size.Y.Scale==0 and node.Size.Y.Offset) or node.AbsoluteSize.Y
            if h>0 and h<1300 then
                bottom=math.max(bottom,node.Position.Y.Offset+h+12)
            end
        end
    end
    local nextY=math.ceil(bottom)
    if section.Position.Y.Offset~=nextY then
        section.Position=UDim2.fromOffset(9,nextY)
    end
    local total=nextY+section.Size.Y.Offset+22
    if page.CanvasSize.Y.Offset<total then
        page.CanvasSize=UDim2.new(page.CanvasSize.X.Scale,page.CanvasSize.X.Offset,0,total)
    end
end
local nativeRecoveryBusy=false
local function nativeTeleportBusy(gui)
    if not gui then return true end
    if gui:GetAttribute("VoidGodModeTeleportActive")==true
        or gui:GetAttribute("AntiGrabRecovering")==true
        or env.__VOIDHUB_V3_V4_WALK_ACTIVE==true
        or nativeRecoveryBusy then
        return true
    end
    local native=gui:FindFirstChild("TPWalkToggle",true)
    if native and native:IsA("TextButton")
        and native.Text:upper():find("TP WALK: ON",1,true) then return true end
    -- Only an ACTIVE God Mode teleport owns movement. Leaving its toggle ON
    -- at rest must not disable Anti-Grab or Anti-Ragdoll recovery.
    -- The VoidGodModeTeleportActive attribute is checked above.
    return false
end
-- Part 1: HitBack really is a health-loss monitor in the provided TFK source.
local nativeRecoveryHits=0
local nativeRecoveryLast=-math.huge
local nativeDefenseStates={grab=false,ragdoll=false}
local nativeDefenseControls={}
local nativeRecoveryInfo=nil
local nativeLastPos=nil
local nativeLastPosAt=0
local nativeButtonsScannedAt=-math.huge
local nativePriorityHold=0
local hitbackOn=false
local hitTPOn=false
local hitCount=0
local hitLoss=0
local dodgeCount=0
local lastDodge=-math.huge
local lastGrounded=nil
local lastGroundedAt=-math.huge
local previousHealth=nil
local hitDelay=0.45
local hitGeneration=0
local hitStatus=nil
local tpStatus=nil
local hbBtn,tpBtn=nil,nil
local function drawHitStatus()
    if hitStatus and hitStatus.Parent then
        hitStatus.Text=string.format("HitBack: %s  |  Hits observed: %d  |  Last HP loss: %.1f",
            hitbackOn and "ON" or "OFF",hitCount,hitLoss)
    end
    if tpStatus and tpStatus.Parent then
        tpStatus.Text=string.format("Hit TP: %s  |  Dodges: %d  |  Return: %.2fs",
            hitTPOn and "ON" or "OFF",dodgeCount,hitDelay)
    end
end
local function attemptDodge()
    if not alive or not hitTPOn or nativeTeleportBusy(currentGui)
        or os.clock()-lastDodge<1.5 then return end
    local char=me.Character
    local hum=char and char:FindFirstChildOfClass("Humanoid")
    local root=char and char:FindFirstChild("HumanoidRootPart")
    local checkpoint=lastGrounded
    if not char or not hum or not root or hum.Health<=0 or hum.PlatformStand
        or hum.Sit or root.Anchored or not checkpoint
        or os.clock()-lastGroundedAt>0.9 then return end
    local target=checkpoint.Position-checkpoint.LookVector*9+Vector3.new(0,3,0)
    local displacement=target-root.Position
    if displacement.Magnitude>16 then return end
    local ray=RaycastParams.new()
    ray.FilterType=Enum.RaycastFilterType.Exclude
    ray.FilterDescendantsInstances={char}
    local obstacle=workspace:Raycast(root.Position+Vector3.new(0,1.2,0),displacement,ray)
    if obstacle and obstacle.Instance and obstacle.Instance.CanCollide then return end
    local destination=CFrame.new(target)*root.CFrame.Rotation
    local moved=pcall(function() root.CFrame=destination end)
    if not moved then return end
    lastDodge=os.clock()
    dodgeCount+=1
    hitGeneration+=1
    local myGeneration=hitGeneration
    drawHitStatus()
    task.delay(hitDelay,function()
        if not alive or not hitTPOn or hitGeneration~=myGeneration
            or char~=me.Character or not root.Parent or hum.Health<=0
            or nativeTeleportBusy(currentGui) or hum.MoveDirection.Magnitude>0.1
            or (root.Position-destination.Position).Magnitude>7 then return end
        local back=checkpoint.Position-root.Position
        local wall=workspace:Raycast(root.Position+Vector3.new(0,1.2,0),back,ray)
        if wall and wall.Instance and wall.Instance.CanCollide then return end
        pcall(function() root.CFrame=checkpoint end)
    end)
end
-- Native Anti-Grab / Anti-Ragdoll V4 upgrades attach to ORIGINAL Defense toggles.
-- No duplicate ON/OFF buttons, no new ScreenGui, no remote calls.
local function reportNativeDefense()
    if nativeRecoveryInfo and nativeRecoveryInfo.Parent then
        local a=nativeDefenseControls.grab
        local b=nativeDefenseControls.ragdoll
        nativeRecoveryInfo.Text=string.format(
            "ANTI-GRAB V4: %s  |  ANTI-RAGDOLL V4: %s\nRecoveries: %d  |  Using existing Defense ON/OFF buttons",
            not a and "NOT FOUND" or (nativeDefenseStates.grab and "ON" or "OFF"),
            not b and "NOT FOUND" or (nativeDefenseStates.ragdoll and "ON" or "OFF"),
            nativeRecoveryHits)
    end
    if currentGui then
        currentGui:SetAttribute("V35AntiGrabBridgeEnabled",nativeDefenseStates.grab)
        currentGui:SetAttribute("V35AntiRagdollBridgeEnabled",nativeDefenseStates.ragdoll)
    end
end
local function readState(button)
    if not button or not button.Parent then return false end
    local text=(button.Text or ""):upper()
    local off=text:find("DISABLED",1,true) or text:find("OFF",1,true)
    local on=text:find("ENABLED",1,true) or text:find("ON",1,true)
    if off and on then return nil end
    if off then return false end
    if on then return true end
    -- Some native buttons don't render a state; follow their clicks in that case.
    return nil
end
local function getNativeToggle(page,kind)
    for _,btn in ipairs(page:GetDescendants()) do
        if btn:IsA("TextButton")
            and not btn:FindFirstAncestor("V3UXNativeHitBackR1") then
            local name=(btn.Name or ""):lower():gsub("[^%w]","")
            local caption=(btn.Text or ""):lower():gsub("[^%w]","")
            local wanted=(kind=="grab") and "antigrab" or "antiragdoll"
            if name:find(wanted,1,true) or caption:find(wanted,1,true) then
                return btn
            end
        end
    end
    return nil
end
local nativeSwitchConnections={}
local function syncNativeDefenseButtons(page)
    if not page or not page.Parent then return end
    for _,kind in ipairs({"grab","ragdoll"}) do
        local btn=nativeDefenseControls[kind]
        if not btn or not btn.Parent then
            if nativeSwitchConnections[kind] then
                for _,con in ipairs(nativeSwitchConnections[kind]) do
                    pcall(function() con:Disconnect() end)
                end
                nativeSwitchConnections[kind]=nil
            end
            btn=getNativeToggle(page,kind)
            nativeDefenseControls[kind]=btn
            nativeDefenseStates[kind]=false
            if btn then
                local group={}
                group[#group+1]=btn:GetPropertyChangedSignal("Text"):Connect(function()
                    if not alive then return end
                    local state=readState(btn)
                    if state~=nil then nativeDefenseStates[kind]=state end
                    reportNativeDefense()
                end)
                group[#group+1]=btn.Activated:Connect(function()
                    if not alive then return end
                    -- Native callback runs first in most builds. Defer so we read
                    -- its updated state and don't replace its original callback.
                    local previous=nativeDefenseStates[kind]
                    task.defer(function()
                        if not alive or not btn.Parent then return end
                        local nextState=readState(btn)
                        nativeDefenseStates[kind]=nextState~=nil and nextState or not previous
                        reportNativeDefense()
                    end)
                end)
                nativeSwitchConnections[kind]=group
                print("[VOID HUB V3.6 DEFENSE] Bound original "..kind.." ON/OFF: "..btn.Name)
            end
        end
        local visual=readState(btn)
        if visual~=nil then nativeDefenseStates[kind]=visual end
    end
    reportNativeDefense()
end
local function positionBlocked(char,from,dest)
    local travel=dest-from
    if travel.Magnitude<0.15 then return false end
    local ray=RaycastParams.new()
    ray.FilterType=Enum.RaycastFilterType.Exclude
    ray.FilterDescendantsInstances={char}
    local obstruction=workspace:Raycast(from+Vector3.new(0,1.2,0),travel,ray)
    return obstruction and obstruction.Instance and obstruction.Instance.CanCollide or false
end
local function nativeRecoveryTry(kind)
    if not alive or not nativeDefenseStates[kind] or nativeRecoveryBusy
        or os.clock()-nativeRecoveryLast<1.45
        or os.clock()<nativePriorityHold
        or nativeTeleportBusy(currentGui) then return end
    local char=me.Character
    local hum=char and char:FindFirstChildOfClass("Humanoid")
    local root=char and char:FindFirstChild("HumanoidRootPart")
    local safe=lastGrounded
    if not char or not root or not hum or hum.Health<=0 or root.Anchored
        or hum.Sit or not safe or os.clock()-lastGroundedAt>1.5 then return end
    local distance=(root.Position-safe.Position).Magnitude
    if distance>25 then
        return -- deliberately do not drag a player from an intentional teleport
    end
    local dir=hum.MoveDirection
    local walk=Vector3.new(dir.X,0,dir.Z)
    local stepOffset=Vector3.zero
    if walk.Magnitude>0.1 then
        stepOffset=walk.Unit*math.min(2.5,hum.WalkSpeed*0.1)
    end
    local goal=safe.Position+stepOffset
    if positionBlocked(char,root.Position,goal) then return end
    nativeRecoveryBusy=true
    nativeRecoveryLast=os.clock()
    hitGeneration+=1 -- stop an outstanding Hit TP return while recovering
    if currentGui then currentGui:SetAttribute("V35NativeDefenseRecovering",true) end
    local initial=root.CFrame
    local target=CFrame.new(goal)*initial.Rotation
    task.spawn(function()
        for i=1,5 do
            if not alive or me.Character~=char or not root.Parent or not nativeDefenseStates[kind]
                or root.Anchored or hum.Sit or hum.Health<=0 then break end
            if currentGui and (currentGui:GetAttribute("VoidGodModeTeleportActive")==true
                or currentGui:GetAttribute("AntiGrabRecovering")==true) then break end
            pcall(function() root.CFrame=initial:Lerp(target,i/5) end)
            task.wait(0.027)
        end
        if alive and me.Character==char and hum.Parent then
            pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end)
        end
        nativeRecoveryBusy=false
        nativeRecoveryHits+=1
        if currentGui then currentGui:SetAttribute("V35NativeDefenseRecovering",false) end
        reportNativeDefense()
    end)
end
local function onCharacter(char)
    disconnect(characterLinks)
    previousHealth=nil
    nativeLastPos=nil
    nativeLastPosAt=0
    lastGrounded=nil
    lastGroundedAt=-math.huge
    local hum=char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid",8)
    local root=char:FindFirstChild("HumanoidRootPart") or char:WaitForChild("HumanoidRootPart",8)
    if not alive or me.Character~=char or not hum or not root then return end
    previousHealth=hum.Health
    link(hum.StateChanged,function(_,state)
        if state==Enum.HumanoidStateType.Ragdoll or state==Enum.HumanoidStateType.FallingDown then
            nativeRecoveryTry("ragdoll")
        elseif state==Enum.HumanoidStateType.Physics and hum.PlatformStand then
            nativeRecoveryTry(nativeDefenseStates.grab and "grab" or "ragdoll")
        end
    end,characterLinks)
    link(hum:GetPropertyChangedSignal("PlatformStand"),function()
        if hum.PlatformStand then nativeRecoveryTry("grab") end
    end,characterLinks)
    link(hum.HealthChanged,function(value)
        if not alive or me.Character~=char then return end
        local before=previousHealth or value
        previousHealth=value
        if value<before then
            if hitbackOn or hitTPOn then
                hitCount+=1
                hitLoss=math.max(0,before-value)
                drawHitStatus()
            end
            if hitTPOn then attemptDodge() end
        end
    end,characterLinks)
end
link(me.CharacterAdded,function(char)
    task.defer(onCharacter,char)
end)
if me.Character then task.defer(onCharacter,me.Character) end
local sampleGrounded=0
link(RunService.Heartbeat,function(dt)
    if not alive or not (hitTPOn or nativeDefenseStates.grab or nativeDefenseStates.ragdoll) then return end
    sampleGrounded+=math.min(dt,0.25)
    if sampleGrounded<0.12 then return end
    sampleGrounded=0
    local char=me.Character
    local hum=char and char:FindFirstChildOfClass("Humanoid")
    local root=char and char:FindFirstChild("HumanoidRootPart")
    if not hum or not root or hum.Health<=0 or hum.PlatformStand
        or hum.Sit or root.Anchored
        or hum.FloorMaterial==Enum.Material.Air
        or nativeTeleportBusy(currentGui)
        or root.AssemblyLinearVelocity.Magnitude>70 then return end
    local state=hum:GetState()
    if state==Enum.HumanoidStateType.Ragdoll
        or state==Enum.HumanoidStateType.FallingDown
        or state==Enum.HumanoidStateType.Physics then return end
    local now=os.clock()
    if nativeDefenseStates.grab and nativeLastPos and now-nativeLastPosAt<0.3
        and (root.Position-nativeLastPos).Magnitude>14 then
        nativeRecoveryTry("grab")
    end
    nativeLastPos=root.Position
    nativeLastPosAt=now
    lastGrounded=root.CFrame
    lastGroundedAt=now
end)
-- TFK-style proximity shield.  It is a client-local visual bubble, plus a
-- cooldown-limited carry/teleport repel attempt if the game allows it.
-- Never promise invulnerability; skip while native movement recovery is busy.
local tfkShieldOn=false
local tfkShieldRadius=15
local tfkShieldPush=4
local tfkShieldBubble=nil
local tfkShieldLastTarget={}
local tfkShieldNextCheck=0
local tfkShieldNextAttempt=0
local tfkShieldBusy=false
local tfkShieldButton=nil
local tfkShieldStatus=nil
local function tfkShieldInfo(message)
    if tfkShieldStatus and tfkShieldStatus.Parent then
        tfkShieldStatus.Text=message or ("Radius: "..tfkShieldRadius.." studs  |  Push: "..tfkShieldPush.." studs")
    end
end
local function tfkShieldClearBubble()
    if tfkShieldBubble then pcall(function() tfkShieldBubble:Destroy() end) end
    tfkShieldBubble=nil
end
local function tfkShieldBubbleAt(root)
    if tfkShieldBubble and tfkShieldBubble.Parent~=root then tfkShieldClearBubble() end
    if not tfkShieldBubble then
        local bubble=Instance.new("Part")
        bubble.Name="V3TFKRepelShield"
        bubble.Shape=Enum.PartType.Ball
        bubble.Anchored=true
        bubble.CanCollide=false
        bubble.CanTouch=false
        bubble.CanQuery=false
        bubble.Material=Enum.Material.ForceField
        bubble.Color=accent
        bubble.Transparency=0.82
        bubble.Parent=root
        tfkShieldBubble=bubble
    end
    tfkShieldBubble.Size=Vector3.new(tfkShieldRadius*2,tfkShieldRadius*2,tfkShieldRadius*2)
    tfkShieldBubble.CFrame=root.CFrame
end
local function tfkShieldSet(on)
    tfkShieldOn=not not on
    if not tfkShieldOn then tfkShieldClearBubble() end
    if tfkShieldButton and tfkShieldButton.Parent then
        tfkShieldButton.Text=tfkShieldOn and "TFK FORCE FIELD: ON" or "TFK FORCE FIELD: OFF"
        tfkShieldButton.BackgroundColor3=tfkShieldOn and accent or tint
        tfkShieldButton.TextColor3=tfkShieldOn and bg or white
    end
    tfkShieldInfo(tfkShieldOn and ("ACTIVE | "..tfkShieldRadius.." studs | Push +"..tfkShieldPush) or
        ("OFF | "..tfkShieldRadius.." studs | Push +"..tfkShieldPush))
end
link(RunService.Heartbeat,function()
    if not alive or not tfkShieldOn then return end
    local char=me.Character
    local root=char and char:FindFirstChild("HumanoidRootPart")
    if not root then tfkShieldClearBubble(); return end
    tfkShieldBubbleAt(root)
    local now=os.clock()
    if tfkShieldBusy or now<tfkShieldNextCheck or now<tfkShieldNextAttempt then return end
    tfkShieldNextCheck=now+0.20
    if nativeTeleportBusy(currentGui) then return end
    local chosen,nearest=nil,math.huge
    for _,other in ipairs(Players:GetPlayers()) do
        if other~=me and other.Character
            and not (me.Team and other.Team==me.Team)
            and now-(tfkShieldLastTarget[other.UserId] or -math.huge)>=2.5 then
            local otherRoot=other.Character:FindFirstChild("HumanoidRootPart")
            local otherHum=other.Character:FindFirstChildOfClass("Humanoid")
            if otherRoot and otherHum and otherHum.Health>0 then
                local distance=(otherRoot.Position-root.Position).Magnitude
                if distance<=tfkShieldRadius and distance<nearest then
                    nearest=distance
                    chosen=other
                end
            end
        end
    end
    if not chosen then return end
    tfkShieldLastTarget[chosen.UserId]=now
    tfkShieldNextAttempt=now+0.75
    tfkShieldBusy=true
    task.spawn(function()
        local success,reason=pcall(function()
            local carry=ReplicatedStorage:FindFirstChild("CarryRequest")
            local events=ReplicatedStorage:FindFirstChild("EventInviteSystem")
            local event=events and events:FindFirstChild("EventTeleportEvent")
            local stopCarry=ReplicatedStorage:FindFirstChild("StopCarry")
            if not (carry and event and stopCarry) then
                tfkShieldInfo("Shield visible; game repel remotes unavailable.")
                return
            end
            if not alive or not tfkShieldOn or me.Character~=char
                or nativeTeleportBusy(currentGui) then return end
            local original=root.CFrame
            local desired=root.Position+root.CFrame.LookVector*(tfkShieldRadius+tfkShieldPush)
            local offset=Vector3.new(53.5,4,118.2)-desired
            carry:FireServer(chosen,offset.X,offset.Y,offset.Z,0,0,0)
            task.wait(0.05)
            if not alive or not tfkShieldOn then return end
            event:FireServer()
            task.wait(0.05)
            stopCarry:FireServer()
            -- TFK restored the owner's pivot on every frame, causing jitter.
            -- Restore only when the event actually displaced the owner.
            if alive and tfkShieldOn and root.Parent
                and me.Character==char and not nativeTeleportBusy(currentGui)
                and (root.Position-original.Position).Magnitude>15 then
                root.CFrame=original
                root.AssemblyLinearVelocity=Vector3.new(0,-1,0)
            end
        end)
        if not success then
            warn("[VOID HUB V3 TFK SHIELD] "..tostring(reason))
            tfkShieldInfo("Repel attempt failed; shield still visible.")
        end
        tfkShieldBusy=false
    end)
end,connections)

local function mountDefense(page)
    local frame=card(page,"V3UXNativeHitBackR1",583,"DEFENSE V4  /  HITBACK + HIT TP")
    hitStatus=uiText(frame,"HitBackStatus","HitBack: OFF",12,39,24,43,11,grey)
    hbBtn=uiButton(frame,"HitBackToggle","HITBACK MONITOR: OFF",
        UDim2.new(0,12,0,92),UDim2.new(0.5,-17,0,36),function()
            hitbackOn=not hitbackOn
            hbBtn.Text=hitbackOn and "HITBACK MONITOR: ON" or "HITBACK MONITOR: OFF"
            drawHitStatus()
        end)
    tpBtn=uiButton(frame,"HitTPToggle","HIT TP: OFF",
        UDim2.new(0.5,5,0,92),UDim2.new(0.5,-17,0,36),function()
            hitTPOn=not hitTPOn
            hitGeneration+=1
            tpBtn.Text=hitTPOn and "HIT TP: ON" or "HIT TP: OFF"
            drawHitStatus()
        end)
    tpStatus=uiText(frame,"HitTPStatus","Hit TP: OFF",12,137,24,41,11,grey)
    local options={{"0.35s",0.35},{"0.45s",0.45},{"0.75s",0.75}}
    for i,opt in ipairs(options) do
        uiButton(frame,"HitDelay"..i,"RETURN "..opt[1],
            UDim2.new((i-1)/3,12+(i==1 and 0 or -3),0,185),
            UDim2.new(1/3,-16,0,30),function()
                hitDelay=opt[2]
                drawHitStatus()
            end)
    end
    uiText(frame,"HitHelp",
        "TFK HitBack counts damage; it does not attack. Hit TP is optional, 1 dodge/1.5s, skipped during God Mode, Anti-Grab recovery and TP Walk.",
        12,226,25,58,10,grey)
    nativeRecoveryInfo=uiText(frame,"NativeDefenseV4Status",
        "ANTI-GRAB V4: OFF | ANTI-RAGDOLL V4: OFF",12,292,24,47,11,grey)
    reportNativeDefense()
    drawHitStatus()
    uiText(frame,"TFKShieldHeader","FORCE FIELD  /  TFK PROXIMITY SHIELD",12,348,24,26,12,white)
    tfkShieldButton=uiButton(frame,"V3TFKShieldToggle","TFK FORCE FIELD: OFF",
        UDim2.fromOffset(12,378),UDim2.new(1,-24,0,34),function()
            tfkShieldSet(not tfkShieldOn)
        end)
    uiButton(frame,"V3TFKRadiusDown","RADIUS  -5",
        UDim2.new(0,12,0,422),UDim2.new(0.5,-17,0,30),function()
            tfkShieldRadius=math.clamp(tfkShieldRadius-5,5,50)
            tfkShieldSet(tfkShieldOn)
        end)
    uiButton(frame,"V3TFKRadiusUp","RADIUS  +5",
        UDim2.new(0.5,5,0,422),UDim2.new(0.5,-17,0,30),function()
            tfkShieldRadius=math.clamp(tfkShieldRadius+5,5,50)
            tfkShieldSet(tfkShieldOn)
        end)
    uiButton(frame,"V3TFKPushDown","PUSH  -1",
        UDim2.new(0,12,0,461),UDim2.new(0.5,-17,0,30),function()
            tfkShieldPush=math.clamp(tfkShieldPush-1,1,20)
            tfkShieldSet(tfkShieldOn)
        end)
    uiButton(frame,"V3TFKPushUp","PUSH  +1",
        UDim2.new(0.5,5,0,461),UDim2.new(0.5,-17,0,30),function()
            tfkShieldPush=math.clamp(tfkShieldPush+1,1,20)
            tfkShieldSet(tfkShieldOn)
        end)
    tfkShieldStatus=uiText(frame,"V3TFKShieldStatus","OFF | 15 studs | Push +4",
        12,502,24,20,11,grey)
    uiText(frame,"V3TFKShieldHint",
        "Visible radius + cooldown-limited proximity repel attempts. Not guaranteed server protection. Pauses during God Mode, TP Walk and recoveries.",
        12,526,24,49,10,grey)
    tfkShieldSet(false)
    return frame
end
-- Part 2: exact original TFK R15 animation preset IDs. No external loader.
local packs={
    {"Astronaut","891621366","891633237","891636393","891636393","891627522","891617961","891609353","891639666","891663592"},
    {"Bubbly","910004836","910009958","910034870","910025107","910016857","910001910","909997997","910028158","910030921"},
    {"Cartoony","742637151","742638445","742640026","742638842","742637942","742637544","742636889","742639220","742639812"},
    {"Elder","845398858","845400520","845403856","845386501","845403127","845397899","845392038","845396048","845401742"},
    {"Knight","657557095","657568135","657552124","657564596","658409194","657595757","658360781","657600338","657560551"},
    {"Levitation","616006778","616008087","616013216","616010382","616008936","616005863","616003713","616011509","616012453"},
    {"Mage","707853694","707855907","707897309","707861613","707894699","707742142","707826056","707829716","707876443"},
    {"Ninja","656117400","656118341","656121766","656118852","656117878","656115606","656114359","656119721","656121397"},
    {"Pirate","750782230","750782770","750785693","750783738","750781874","750780242","750779899","750784579","750785176"},
    {"Robot","616088211","616089559","616095330","616091570","616090535","616087089","616086039","616092998","616094091"},
    {"Rthro","2510197830","2510197257","2510202577","2510198475","2510201162","2510195892","2510192778","2510199791","2510196951"},
    {"Stylish","616139451","616138447","616140816","616136790","616134815","616133594","616143378","616144772"},
    {"Superhero","616115533","616113536","616122287","616117076","616111295","616108001","616104706","616119360","616120861"},
    {"Toy","782847020","782845736","782843345","782842708","782841498","782846423","782843869","782844582","782845186"},
    {"Vampire","1083455352","1083450166","1083473930","1083462077","1083445855","1083443587","1083439238","1083464683","1083467779"},
    {"Werewolf","1083218792","1083214717","1083178339","1083216690","1083195517","1083189019","1083182000","1083222527","1083225406"},
    {"Zombie","616161997","616160636","616168032","616163682","616158929","616157476","616156119","616165109","616166655"}
}
local slots={
    {{"idle","Animation1"},2},{{"idle","Animation2"},3},
    {{"walk","WalkAnim"},4},{{"run","RunAnim"},5},
    {{"jump","JumpAnim"},6},{{"fall","FallAnim"},7},
    {{"climb","ClimbAnim"},8},{{"swim","Swim"},9},
    {{"swimidle","SwimIdle"},10}
}
local originalIDs=setmetatable({}, {__mode="k"})
local animationStatus=nil
local selectedPreset=nil
local function getSlot(animate,path)
    local part=animate
    for _,name in ipairs(path) do
        part=part and part:FindFirstChild(name)
        if not part then return nil end
    end
    return part and part:IsA("Animation") and part or nil
end
local function applyPack(pack)
    local character=me.Character
    local hum=character and character:FindFirstChildOfClass("Humanoid")
    local animate=character and character:FindFirstChild("Animate")
    if not hum or not animate then
        if animationStatus then animationStatus.Text="Missing character/Animate controller." end
        return
    end
    if hum.RigType~=Enum.HumanoidRigType.R15 then
        if animationStatus then animationStatus.Text="R15 avatar required; R6 remains unchanged." end
        return
    end
    local changed=0
    for _,spec in ipairs(slots) do
        local item=getSlot(animate,spec[1])
        if item then
            if originalIDs[item]==nil then originalIDs[item]=item.AnimationId end
            local ok=pcall(function() item.AnimationId="rbxassetid://"..pack[spec[2]] end)
            if ok then changed+=1 end
        end
    end
    if changed>0 then selectedPreset=pack
        if animationStatus then
            animationStatus.Text=pack[1].." set in "..changed.." R15 slots. Changes show on next animation cycle."
        end
    else
        if animationStatus then animationStatus.Text="No compatible animation slots." end
    end
end
local function restorePacks()
    local n=0
    for item,id in pairs(originalIDs) do
        if item and item.Parent then
            if pcall(function() item.AnimationId=id end) then n+=1 end
        end
        originalIDs[item]=nil
    end
    selectedPreset=nil
    if animationStatus then animationStatus.Text="Restored "..n.." original animation slots." end
end
link(me.CharacterAdded,function(char)
    task.delay(1,function()
        if alive and selectedPreset and me.Character==char then applyPack(selectedPreset) end
    end)
end)
local function mountAnimations(page)
    local frame=card(page,"V3UXNativeAnimationsR1",430,"ANIMATION CHANGER / TFK PACKS")
    uiText(frame,"AnimCaption",
        "17 original R15 packs. Existing Lock Emote is preserved. Tap Apply, then move to see the new cycle.",
        12,35,24,50,11,grey)
    local search=Instance.new("TextBox")
    search.Name="V3UXNativeAnimationSearch"
    search.PlaceholderText="Search pack name..."
    search.Text=""
    search.ClearTextOnFocus=false
    search.Size=UDim2.new(1,-24,0,32)
    search.Position=UDim2.fromOffset(12,89)
    search.BackgroundColor3=tint
    search.TextColor3=white
    search.PlaceholderColor3=grey
    search.TextSize=12
    search.Font=Enum.Font.Gotham
    search.Parent=frame
    local searchCorner=Instance.new("UICorner")
    searchCorner.CornerRadius=UDim.new(0,7)
    searchCorner.Parent=search
    animationStatus=uiText(frame,"AnimStatus",
        "No animation preset selected.",12,130,24,43,11,grey)
    uiButton(frame,"RestoreAnimations","RESTORE ORIGINAL ANIMATIONS",
        UDim2.fromOffset(12,179),UDim2.new(1,-24,0,32),restorePacks)
    local scroll=Instance.new("ScrollingFrame")
    scroll.Name="V3UXNativeAnimationList"
    scroll.Size=UDim2.new(1,-24,0,195)
    scroll.Position=UDim2.fromOffset(12,221)
    scroll.BackgroundColor3=Color3.fromRGB(14,20,32)
    scroll.BorderSizePixel=0
    scroll.ScrollBarThickness=4
    scroll.ScrollBarImageColor3=accent
    scroll.CanvasSize=UDim2.fromOffset(0,0)
    scroll.Parent=frame
    local layout=Instance.new("UIListLayout")
    layout.Padding=UDim.new(0,5)
    layout.SortOrder=Enum.SortOrder.LayoutOrder
    layout.Parent=scroll
    local rows={}
    for i,pack in ipairs(packs) do
        local selected=pack
        local row=Instance.new("Frame")
        row.Name="Preset"..i
        row.LayoutOrder=i
        row.Size=UDim2.new(1,-6,0,36)
        row.BackgroundColor3=bg
        row.BorderSizePixel=0
        row.Parent=scroll
        local text=uiText(row,"Name",pack[1],8,0,108,36,11,white)
        uiButton(row,"Apply"..i,"APPLY",
            UDim2.new(1,-74,0,4),UDim2.fromOffset(65,28),
            function() applyPack(selected) end)
        rows[#rows+1]={name=pack[1],row=row}
    end
    link(search:GetPropertyChangedSignal("Text"),function()
        local term=search.Text:lower()
        for _,entry in ipairs(rows) do
            entry.row.Visible=entry.name:lower():find(term,1,true)~=nil
        end
    end,panelLinks)
    local function fit()
        scroll.CanvasSize=UDim2.fromOffset(0,layout.AbsoluteContentSize.Y+8)
    end
    link(layout:GetPropertyChangedSignal("AbsoluteContentSize"),fit,panelLinks)
    fit()
    return frame
end
-- Part 3: TFK Freeze GUI counters, revised to be passive and honest.
-- Only locally observed incoming events/GUIs are counted; no FireServer.
local observed={requests=0,carries=0,guis=0,prompts=0}
local remoteWatches={}
local eventCounters=nil
local availableEvents=nil
local function showStats()
    if eventCounters and eventCounters.Parent then
        eventCounters.Text=string.format(
            "Requests: %d   |   Carries: %d\nRequest GUIs: %d   |   Prompt events: %d",
            observed.requests,observed.carries,observed.guis,observed.prompts)
    end
    if availableEvents and availableEvents.Parent then
        local n=0
        for _ in pairs(remoteWatches) do n+=1 end
        availableEvents.Text="Observed RemoteEvents: "..n.."/3  (local-only counters)"
    end
end
local function watchRemote(remote)
    if not alive or not remote or not remote:IsA("RemoteEvent")
        or remoteWatches[remote] then return end
    local name=remote.Name
    if name~="SendRequestGui" and name~="CarryStarted"
        and name~="TogglePrompts" then return end
    remoteWatches[remote]=true
    link(remote.OnClientEvent,function()
        if not alive then return end
        if name=="SendRequestGui" then observed.requests+=1
        elseif name=="CarryStarted" then observed.carries+=1
        elseif name=="TogglePrompts" then observed.prompts+=1 end
        showStats()
    end,remoteLinks)
    showStats()
end
for _,node in ipairs(ReplicatedStorage:GetDescendants()) do watchRemote(node) end
link(ReplicatedStorage.DescendantAdded,watchRemote)
local lastRequestGuiTime=-math.huge
local function isRequestGui(obj)
    if not obj or not (obj:IsA("ScreenGui") or obj:IsA("Frame")) then return false end
    local name=obj.Name:lower()
    if name:find("voidhub",1,true) then return false end
    return name:find("carry",1,true) or name:find("request",1,true)
        or name:find("prompt",1,true)
end
local playerGui=me:FindFirstChildOfClass("PlayerGui")
if playerGui then
    link(playerGui.DescendantAdded,function(obj)
        if alive and isRequestGui(obj) and os.clock()-lastRequestGuiTime>0.6 then
            lastRequestGuiTime=os.clock()
            observed.guis+=1
            showStats()
        end
    end)
end
local function mountStats(page)
    local frame=card(page,"V3UXNativeFreezeStatsR1",193,"FREEZE GUI / PASSIVE STATISTICS")
    uiText(frame,"StatsHint",
        "Based on TFK Freeze counters. Tracks events visible to your client only.",
        12,36,24,47,11,grey)
    eventCounters=uiText(frame,"StatsNumbers",
        "Requests: 0   |   Carries: 0\nRequest GUIs: 0   |   Prompt events: 0",
        12,84,24,58,12,white)
    availableEvents=uiText(frame,"StatsEventAvailability",
        "Checking RemoteEvents...",12,151,24,27,10,grey)
    uiButton(frame,"ResetStats","RESET COUNTERS",
        UDim2.new(1,-147,0,39),UDim2.fromOffset(134,32),function()
            observed={requests=0,carries=0,guis=0,prompts=0}
            showStats()
        end)
    showStats()
    return frame
end
-- Single-GUI migration of V4 Smooth TP Walk from the retired V4 side panel.
local walkOn=false
local walkExtra=10
local walkVelocity=Vector3.zero
local walkConn=nil
local walkWidget=nil
local walkSpeedLabel=nil
local walkButton=nil
local lastWalkPosition=nil
local pauseWalkUntil=0
local lastNativeCheck=0
local function originalWalkOn(gui)
    local btn=gui and gui:FindFirstChild("TPWalkToggle",true)
    return btn and btn:IsA("TextButton")
        and btn.Text:upper():find("TP WALK: ON",1,true)~=nil
end
local function changeWalk(on)
    if on and originalWalkOn(currentGui) then
        if walkWidget then walkWidget.Text="Turn original TP WALK OFF first." end
        return
    end
    if walkConn then walkConn:Disconnect();walkConn=nil end
    walkOn=on
    env.__VOIDHUB_V3_NATIVE_WALK_ACTIVE=on
    walkVelocity=Vector3.zero
    lastWalkPosition=nil
    if walkButton and walkButton.Parent then
        walkButton.Text=on and "SMOOTH TP WALK: ON" or "SMOOTH TP WALK: OFF"
    end
    if walkWidget and walkWidget.Parent then
        walkWidget.Text=on and "Smooth Walk ON (joystick / WASD). Native V3 TP Walk stays OFF."
            or "Smooth Walk OFF. Native TP Walk remains available above."
    end
    if not on then return end
    walkConn=RunService.Heartbeat:Connect(function(delta)
        if not alive or not walkOn then return end
        local now=os.clock()
        if now-lastNativeCheck>1 then
            lastNativeCheck=now
            if originalWalkOn(currentGui) then
                changeWalk(false)
                if walkWidget then walkWidget.Text="Paused: original TP Walk switched ON." end
                return
            end
        end
        local char=me.Character
        local hum=char and char:FindFirstChildOfClass("Humanoid")
        local root=char and char:FindFirstChild("HumanoidRootPart")
        if not char or not hum or not root or hum.Health<=0 or hum.Sit
            or hum.PlatformStand or root.Anchored
            or nativeRecoveryBusy or
            (currentGui and (currentGui:GetAttribute("VoidGodModeTeleportActive")==true
                or currentGui:GetAttribute("AntiGrabRecovering")==true)) then
            walkVelocity=Vector3.zero
            lastWalkPosition=nil
            return
        end
        local state=hum:GetState()
        if state==Enum.HumanoidStateType.Ragdoll
            or state==Enum.HumanoidStateType.FallingDown
            or state==Enum.HumanoidStateType.Physics then
            walkVelocity=Vector3.zero
            lastWalkPosition=nil
            return
        end
        if lastWalkPosition and (root.Position-lastWalkPosition).Magnitude>30 then
            pauseWalkUntil=now+0.35
            walkVelocity=Vector3.zero
        end
        lastWalkPosition=root.Position
        if now<pauseWalkUntil then return end
        local motion=hum.MoveDirection
        local horizontal=Vector3.new(motion.X,0,motion.Z)
        if horizontal.Magnitude<=0.05 then
            walkVelocity=Vector3.zero
            return
        end
        local dt=math.clamp(delta,0,0.05)
        if dt<=0 then return end
        walkVelocity=walkVelocity:Lerp(horizontal.Unit,math.clamp(dt*18,0,1))
        if walkVelocity.Magnitude<0.02 then return end
        local translation=walkVelocity.Unit*walkExtra*dt
        local ray=RaycastParams.new()
        ray.FilterType=Enum.RaycastFilterType.Exclude
        ray.FilterDescendantsInstances={char}
        local obstruction=workspace:Raycast(
            root.Position+Vector3.new(0,1.25,0),
            translation.Unit*(translation.Magnitude+1.6),ray)
        if obstruction and obstruction.Instance and obstruction.Instance.CanCollide then return end
        local ok,err=pcall(function() char:TranslateBy(translation) end)
        if not ok then
            warn("[VOID HUB V3.6 WALK] "..tostring(err))
            changeWalk(false)
            return
        end
        lastWalkPosition=root.Position
    end)
end
local function mountMovement(page)
    local frame=card(page,"V3UXNativeSmoothWalkV4",208,"SMOOTH TP WALK V4 / MAIN GUI")
    uiText(frame,"WalkDescription",
        "FPS-independent extra walking speed, keyboard + mobile joystick. Disable native TP Walk before enabling.",
        12,36,24,51,11,grey)
    walkButton=uiButton(frame,"V4SmoothWalkToggle","SMOOTH TP WALK: OFF",
        UDim2.new(0,12,0,93),UDim2.new(1,-24,0,33),function()
            changeWalk(not walkOn)
        end)
    walkSpeedLabel=uiText(frame,"WalkSpeed","Additional speed: +10 studs/sec",
        12,129,24,27,11,white)
    local speeds={{"SLOWER",-2},{"DEFAULT",0},{"FASTER",2}}
    for i,entry in ipairs(speeds) do
        local option=entry
        uiButton(frame,"WalkSpeed"..i,option[1],
            UDim2.new((i-1)/3,12,0,160),UDim2.new(1/3,-16,0,29),function()
                walkExtra=option[2]==0 and 10 or math.clamp(walkExtra+option[2],2,50)
                walkSpeedLabel.Text="Additional speed: +"..walkExtra.." studs/sec"
            end)
    end
    walkWidget=uiText(frame,"WalkStatus","Smooth Walk OFF.",12,188,24,20,10,grey)
    return frame
end
local function installInMain(gui,content)
    if not alive then return end
    if currentGui==gui and mounted[gui] then return end
    currentGui=gui
    local valid=content:FindFirstChild("Defense",true)
    local visual=content:FindFirstChild("Visual",true)
    local monitor=content:FindFirstChild("Monitor",true)
    local movement=content:FindFirstChild("Movement",true)
    if not (valid and visual and monitor and movement
        and valid:IsA("ScrollingFrame") and visual:IsA("ScrollingFrame")
        and monitor:IsA("ScrollingFrame") and movement:IsA("ScrollingFrame")) then return end
    local owned={
        {page=valid,card=mountDefense(valid)},
        {page=visual,card=mountAnimations(visual)},
        {page=monitor,card=mountStats(monitor)},
        {page=movement,card=mountMovement(movement)}
    }
    mounted[gui]=owned
    syncNativeDefenseButtons(valid)
    for _,entry in ipairs(owned) do layoutNative(entry.page,entry.card) end
    print("[VOID HUB V3.6 NATIVE] INSTALLED MAIN GUI: upgraded Anti-Grab/Anti-Ragdoll + HitBack/HitTP + TFK Force Field in Defense; Animation in Visual; Freeze stats in Monitor; Smooth TP Walk in Movement. ONE GUI.")
end
local nextLayout=0
task.spawn(function()
    while alive do
        local ok,err=pcall(function()
            local gui,content
            if currentGui and currentGui.Parent and mounted[currentGui] then
                gui=currentGui
            else
                gui,content=getGui()
            end
            if gui then
                if content then installInMain(gui,content) end
                if os.clock()>=nextLayout then
                    nextLayout=os.clock()+3
                    local defensePage=gui:FindFirstChild("Defense",true)
                    if defensePage then syncNativeDefenseButtons(defensePage) end
                    local owned=mounted[gui]
                    if owned then
                        for _,entry in ipairs(owned) do
                            layoutNative(entry.page,entry.card)
                        end
                    end
                end
            end
        end)
        if not ok then warn("[VOID HUB V3.5 NATIVE] Attach error: "..tostring(err)) end
        task.wait(currentGui and currentGui.Parent and 3 or 1.5)
    end
end)
local function stop()
    if not alive then return end
    alive=false
    tfkShieldSet(false)
    tfkShieldClearBubble()
    hitGeneration+=1
    changeWalk(false)
    nativeRecoveryBusy=false
    if currentGui then currentGui:SetAttribute("V35NativeDefenseRecovering",false) end
    for _,group in pairs(nativeSwitchConnections) do
        for _,co in ipairs(group) do pcall(function() co:Disconnect() end) end
    end
    restorePacks()
    disconnect(characterLinks)
    disconnect(remoteLinks)
    disconnect(panelLinks)
    disconnect(connections)
    for _,owned in pairs(mounted) do
        for _,entry in ipairs(owned) do
            if entry.card and entry.card.Parent then entry.card:Destroy() end
        end
    end
    if env.__VOIDHUB_V3_NATIVE_R1_STOP==stop then
        env.__VOIDHUB_V3_NATIVE_R1_STOP=nil
    end
end
env.__VOIDHUB_V3_NATIVE_R1_STOP=stop
print("[VOID HUB V3.5 NATIVE] Module loaded; waiting for existing main GUI (no new ScreenGui).")
