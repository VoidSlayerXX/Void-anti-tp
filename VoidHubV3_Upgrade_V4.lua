-- VoidHub V3.4 V4 tools (client-side; existing V3 GUI and V2 untouched)
-- Modular: manual, bounded carry requests; defense recovery; monitor; mobile UI;
-- self-cleaning event listeners; diagnostics; and V4-only themes.
local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local UserInputService=game:GetService("UserInputService")
local LogService=game:GetService("LogService")
local TweenService=game:GetService("TweenService")
local me=Players.LocalPlayer
if not me then return end
local env=_G
pcall(function()
    if type(getgenv)=="function" and type(getgenv())=="table" then env=getgenv() end
end)
if type(env.__VOIDHUB_V3_V4_STOP)=="function" then pcall(env.__VOIDHUB_V3_V4_STOP) end
local connections,charConnections,overlays,objects={},{},{},{}
local active=true
local enabled={grab=false,ragdoll=false,labels=false}
local prefs=env.__VOIDHUB_V3_V4_PREFS or {theme="Dark",scale=1,accentSync=false}
env.__VOIDHUB_V3_V4_PREFS=prefs
if prefs.effects==nil then prefs.effects=true end
if prefs.lowPower==nil then prefs.lowPower=false end
local selected,tags,rows,lastSent={},{},{},{}
local rowConnections={}
local history={}
local counters={attempted=0,errors=0,skipped=0,recoveries=0}
local notifyRunning=false
local notifyGeneration=0
local lastBatch=-math.huge
local safeCFrame,safeAt,health,lastRecovery=nil,-math.huge,nil,-math.huge
local character,root,humanoid=nil,nil,nil
local fpsFrames,fpsTime,fps=0,os.clock(),0
local diagnostic="V4 loaded: no outgoing requests until you press SEND."
local record=function(message)
    diagnostic=tostring(message)
    history[#history+1]=diagnostic
    if #history>10 then table.remove(history,1) end
    print("[VOID HUB V4] "..diagnostic)
end
local function bind(signal,fn)
    local c=signal:Connect(fn)
    connections[#connections+1]=c
    return c
end
local function hexColor(r,g,b) return Color3.fromRGB(r,g,b) end
local themes={
    Dark={bg=hexColor(16,20,31),panel=hexColor(29,36,51),button=hexColor(47,61,85),text=hexColor(245,248,252),muted=hexColor(172,188,208),accent=hexColor(106,183,254)},
    Rose={bg=hexColor(28,17,30),panel=hexColor(51,31,53),button=hexColor(85,49,84),text=hexColor(255,243,251),muted=hexColor(221,184,205),accent=hexColor(251,124,185)},
    Mono={bg=hexColor(19,19,19),panel=hexColor(39,39,39),button=hexColor(65,65,65),text=hexColor(250,250,250),muted=hexColor(185,185,185),accent=hexColor(234,234,234)},
    Contrast={bg=hexColor(0,0,0),panel=hexColor(16,16,16),button=hexColor(45,45,45),text=hexColor(255,255,255),muted=hexColor(240,240,240),accent=hexColor(255,220,0)}
}
local themed={}
local function themeObject(obj,bgRole,textRole)
    themed[#themed+1]={obj,bgRole,textRole}
    return obj
end
local function applyTheme()
    local scheme=themes[prefs.theme] or themes.Dark
    for _,entry in ipairs(themed) do
        local obj,bgRole,textRole=entry[1],entry[2],entry[3]
        if obj and obj.Parent then
            if bgRole and obj:IsA("GuiObject") then obj.BackgroundColor3=scheme[bgRole] end
            if textRole and (obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox")) then
                obj.TextColor3=scheme[textRole]
            end
        end
    end
    if prefs.accentSync then
        for _,gui in ipairs(me.PlayerGui:GetChildren()) do
            if gui:IsA("ScreenGui") and gui~=objects.root and gui:GetAttribute("V3UXBuild") then
                pcall(function() gui:SetAttribute("V188ThemeAccent",scheme.accent) end)
            end
        end
    end
end
local function round(obj,r)
    local c=Instance.new("UICorner")
    c.CornerRadius=UDim.new(0,r or 8)
    c.Parent=obj
end
local function frame(parent,name,size,pos,role)
    local o=Instance.new("Frame")
    o.Name=name
    o.Size=size
    if pos then o.Position=pos end
    o.BorderSizePixel=0
    o.Parent=parent
    if role then themeObject(o,role,nil) end
    round(o,9)
    return o
end
local function label(parent,text,x,y,w,h,size,role)
    local o=Instance.new("TextLabel")
    o.Name="V4Label"
    o.Size=UDim2.fromOffset(w,h)
    o.Position=UDim2.fromOffset(x,y)
    o.BackgroundTransparency=1
    o.Font=Enum.Font.Gotham
    o.TextSize=size or 12
    o.TextWrapped=true
    o.TextXAlignment=Enum.TextXAlignment.Left
    o.TextYAlignment=Enum.TextYAlignment.Center
    o.Text=tostring(text)
    o.Parent=parent
    themeObject(o,nil,role or "text")
    return o
end
local function button(parent,name,x,y,w,h,callback)
    local b=Instance.new("TextButton")
    b.Name="V4_"..name
    b.Text=name
    b.Size=UDim2.fromOffset(w,h)
    b.Position=UDim2.fromOffset(x,y)
    b.BorderSizePixel=0
    b.Font=Enum.Font.GothamSemibold
    b.TextSize=11
    b.TextWrapped=true
    b.Parent=parent
    themeObject(b,"button","text")
    round(b,7)
    if callback then
        bind(b.Activated,function()
            if not active then return end
            local ok,err=pcall(callback)
            if not ok then
                counters.errors+=1
                record("Action "..name.." failed: "..tostring(err):sub(1,90))
            end
        end)
    end
    return b
end
local function input(parent,name,placeholder,x,y,w,h)
    local b=Instance.new("TextBox")
    b.Name=name
    b.Size=UDim2.fromOffset(w,h)
    b.Position=UDim2.fromOffset(x,y)
    b.PlaceholderText=placeholder
    b.PlaceholderColor3=hexColor(125,140,150)
    b.Text=""
    b.ClearTextOnFocus=false
    b.BorderSizePixel=0
    b.Font=Enum.Font.Gotham
    b.TextSize=12
    b.Parent=parent
    themeObject(b,"panel","text")
    round(b,7)
    return b
end
local parent=me:WaitForChild("PlayerGui",15)
if not parent then return end
local gui=Instance.new("ScreenGui")
gui.Name="VoidHubV3_Upgrade_V4"
gui.ResetOnSpawn=false
gui.DisplayOrder=72
gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
gui.Parent=parent
objects.root=gui
local launcher=button(gui,"V4",0,0,44,34,function() end)
launcher.Position=UDim2.new(1,-49,0.5,-18)
local shell=frame(gui,"V4Panel",UDim2.fromOffset(440,510),UDim2.fromScale(0.5,0.5),"bg")
shell.AnchorPoint=Vector2.new(0.5,0.5)
shell.Visible=false
shell.Active=true
local scale=Instance.new("UIScale")
scale.Parent=shell
local header=frame(shell,"Header",UDim2.new(1,-12,0,42),UDim2.fromOffset(6,6),"panel")
header.Active=true
local headerTitle=label(header,"VOIDHUB   V3.5  /  UPGRADE CENTER",11,5,320,31,13,"text")
headerTitle.Font=Enum.Font.GothamBold
local accentStripe=frame(header,"AccentStripe",UDim2.new(1,-12,0,3),UDim2.new(0,6,1,-4),"accent")
local effectTween=TweenService:Create(accentStripe,TweenInfo.new(1.6,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{BackgroundTransparency=0.7})
local function updateEffects()
    effectTween:Cancel()
    accentStripe.BackgroundTransparency=0
    if prefs.effects then effectTween:Play() end
end
button(header,"X",392,4,29,31,function() shell.Visible=false end)
local tabbar=frame(shell,"Tabs",UDim2.new(1,-12,0,42),UDim2.fromOffset(6,53),"panel")
local names={"Notify","Defense","Monitor","Walk","Mobile","Debug","Theme","Anim"}
local pages,tabButtons={},{}
local body=frame(shell,"Body",UDim2.new(1,-12,1,-106),UDim2.fromOffset(6,99),"bg")
body.ClipsDescendants=true
local function showTab(name)
    for k,page in pairs(pages) do page.Visible=(k==name) end
    for k,tab in pairs(tabButtons) do tab.BackgroundColor3=themes[prefs.theme].button end
    if tabButtons[name] then tabButtons[name].BackgroundColor3=themes[prefs.theme].accent end
end
for i,name in ipairs(names) do
    local tab=button(tabbar,name,3+(i-1)*52,5,50,32,function() showTab(name) end)
    tab.TextSize=10
    tabButtons[name]=tab
    local page=Instance.new("ScrollingFrame")
    page.Name="V4"..name.."Page"
    page.Size=UDim2.new(1,-6,1,-6)
    page.Position=UDim2.fromOffset(3,3)
    page.BorderSizePixel=0
    page.BackgroundTransparency=1
    page.ScrollBarThickness=4
    page.CanvasSize=UDim2.fromOffset(0,650)
    page.Visible=false
    page.Parent=body
    pages[name]=page
end
bind(launcher.Activated,function()
    shell.Visible=not shell.Visible
    if shell.Visible then showTab("Notify") end
end)
-- Touch + mouse dragging, native V3 layout left completely unchanged.
local dragging,startPos,startShell=false,nil,nil
bind(header.InputBegan,function(inputObj)
    if inputObj.UserInputType==Enum.UserInputType.Touch or inputObj.UserInputType==Enum.UserInputType.MouseButton1 then
        dragging=true;startPos=inputObj.Position;startShell=shell.Position
    end
end)
bind(header.InputEnded,function(inputObj)
    if inputObj.UserInputType==Enum.UserInputType.Touch or inputObj.UserInputType==Enum.UserInputType.MouseButton1 then dragging=false end
end)
bind(UserInputService.InputChanged,function(inputObj)
    if not dragging then return end
    if inputObj.UserInputType~=Enum.UserInputType.Touch and inputObj.UserInputType~=Enum.UserInputType.MouseMovement then return end
    if not startPos or not startShell then return end
    local d=inputObj.Position-startPos
    shell.Position=UDim2.new(startShell.X.Scale,startShell.X.Offset+d.X,startShell.Y.Scale,startShell.Y.Offset+d.Y)
end)
local function resize()
    local camera=workspace.CurrentCamera
    if not camera then return end
    local v=camera.ViewportSize
    local fit=math.min(1,v.X/468,v.Y/570)
    scale.Scale=math.clamp(fit*(tonumber(prefs.scale) or 1),0.45,1.25)
end
resize()
if workspace.CurrentCamera then bind(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"),resize) end
-- Notify V4: explicit, bounded, no automated repeat or Heartbeat request spam.
local np=pages.Notify
label(np,"SELECT PLAYERS IN MONITOR, THEN SEND A SINGLE BATCH",10,6,406,30,12,"text")
label(np,"Requests are attempts only. The server decides delivery.",10,35,406,27,11,"muted")
local msg=input(np,"CarryMessage","Optional carry message (max 64 chars)",10,69,404,31)
msg.Text="VoidHub Carry Request"
local notifyInfo=label(np,"0 selected | 0 attempted | 0 errors | 0 skipped",10,107,408,35,12,"text")
local notifyStatus=label(np,"Ready. No automatic requests.",10,151,408,70,12,"muted")
local function selectionCount()
    local n=0
    for id in pairs(selected) do
        local p=Players:GetPlayerByUserId(id)
        if p and p~=me then n+=1 else selected[id]=nil end
    end
    return n
end
local function updateNotify()
    notifyInfo.Text=string.format("%d selected | %d attempted | %d errors | %d skipped",
        selectionCount(),counters.attempted,counters.errors,counters.skipped)
    notifyStatus.Text=diagnostic
end
local function requestOnce(maxSend)
    if notifyRunning then record("A manual batch is already active.");updateNotify();return end
    local now=os.clock()
    if now-lastBatch<30 then record("Batch cooldown: "..math.ceil(30-(now-lastBatch)).."s.");updateNotify();return end
    local remote=ReplicatedStorage:FindFirstChild("RequestPrompt",true)
    if not remote or not remote:IsA("RemoteEvent") then
        counters.errors+=1;record("RequestPrompt RemoteEvent not found.");updateNotify();return
    end
    local targets={}
    for id in pairs(selected) do
        local p=Players:GetPlayerByUserId(id)
        if p and p~=me and p.Parent==Players then
            if now-(lastSent[id] or -math.huge)>=60 then targets[#targets+1]=p
            else counters.skipped+=1 end
        end
    end
    table.sort(targets,function(a,b) return a.Name<b.Name end)
    if #targets==0 then record("No eligible selected players (or recipient cooldown active).");updateNotify();return end
    notifyRunning=true
    notifyGeneration+=1
    local ticket=notifyGeneration
    lastBatch=now
    local total=math.min(maxSend,#targets)
    local message=tostring(msg.Text or ""):sub(1,64)
    if message=="" then message="VoidHub Carry Request" end
    record("Sending manual batch: up to "..total.." request(s); delivery unconfirmed.")
    updateNotify()
    task.spawn(function()
        local sent=0
        for i=1,total do
            if not active or ticket~=notifyGeneration then break end
            local target=targets[i]
            if target and target.Parent==Players then
                local ok,err=pcall(function()
                    remote:FireServer(70932517024004,message,target,0,0.75,-1.5,0,0,0)
                end)
                if ok then counters.attempted+=1;sent+=1;lastSent[target.UserId]=os.clock()
                else counters.errors+=1;record("Request call error: "..tostring(err):sub(1,80)) end
            end
            updateNotify()
            if i<total then task.wait(1.5) end
        end
        if active and ticket==notifyGeneration then
            notifyRunning=false
            record("Attempted "..sent.."/"..total.." request(s). Recipient delivery unconfirmed.")
            updateNotify()
        end
    end)
end
button(np,"SEND ONE",10,232,126,37,function() requestOnce(1) end)
button(np,"SEND SELECTED (MAX 5)",142,232,210,37,function() requestOnce(5) end)
button(np,"STOP",359,232,54,37,function()
    notifyGeneration+=1;notifyRunning=false;record("Manual batch cancelled.");updateNotify()
end)
label(np,"Limits: 5 per batch, 1.5s apart, 30s batch cooldown, 60s per player.",10,284,404,55,11,"muted")
np.CanvasSize=UDim2.fromOffset(0,370)
-- Defensive V4 fallback: no server remotes, no unbounded teleport loops.
local dp=pages.Defense
label(dp,"Optional local recovery. Existing V3 defense is not replaced.",10,4,407,38,12,"muted")
local defenseStatus=label(dp,"Anti-Grab OFF  |  Anti-Ragdoll OFF",10,98,406,31,12,"text")
local function updateDefense()
    defenseStatus.Text="Anti-Grab "..(enabled.grab and "ON" or "OFF")..
        "  |  Anti-Ragdoll "..(enabled.ragdoll and "ON" or "OFF")..
        "  |  recoveries "..counters.recoveries
end
local grabButton,ragButton
grabButton=button(dp,"ANTI-GRAB: OFF",10,49,195,39,function()
    enabled.grab=not enabled.grab
    grabButton.Text=enabled.grab and "ANTI-GRAB: ON" or "ANTI-GRAB: OFF"
    updateDefense()
end)
ragButton=button(dp,"ANTI-RAGDOLL: OFF",214,49,195,39,function()
    enabled.ragdoll=not enabled.ragdoll
    ragButton.Text=enabled.ragdoll and "ANTI-RAGDOLL: ON" or "ANTI-RAGDOLL: OFF"
    updateDefense()
end)
label(dp,"Recovers to a recent grounded position. Short local smooth return, without server spam.",10,148,400,58,12,"muted")
label(dp,"Maximum local correction: 25 studs. Cooldown: 1.4s. Doesn't override server restrictions.",10,215,403,62,12,"muted")
dp.CanvasSize=UDim2.fromOffset(0,315)
local recovering=false
local function tryRecover(kind)
    if not active or recovering or os.clock()-lastRecovery<1.4 then return end
    if kind=="grab" and not enabled.grab then return end
    if kind=="ragdoll" and not enabled.ragdoll then return end
    if not root or not humanoid or humanoid.Health<=0 or not safeCFrame or os.clock()-safeAt>2.3 then return end
    if root.Anchored or humanoid.Sit then return end
    local distance=(root.Position-safeCFrame.Position).Magnitude
    if distance>25 then record("Recovery skipped: unsafe distance "..math.floor(distance).." studs.");return end
    recovering=true
    lastRecovery=os.clock()
    local currentRoot=root
    local original=currentRoot.CFrame
    task.spawn(function()
        for i=1,5 do
            if not active or root~=currentRoot or not currentRoot.Parent then break end
            if kind=="grab" and not enabled.grab then break end
            if kind=="ragdoll" and not enabled.ragdoll then break end
            pcall(function() currentRoot.CFrame=original:Lerp(safeCFrame,i/5) end)
            task.wait(0.026)
        end
        if currentRoot.Parent and humanoid and humanoid.Parent then
            pcall(function() humanoid:ChangeState(Enum.HumanoidStateType.GettingUp) end)
        end
        counters.recoveries+=1
        updateDefense()
        recovering=false
    end)
end
-- V3.5 HITBACK: faithful TFK source behavior is damage detection only.
-- Optional Cyber Hub Hit TP performs a bounded local dodge, never remote attacks.
local hitMonitorEnabled=false
local hitTpEnabled=false
local hitCount=0
local hitLastDamage=0
local hitTpCount=0
local hitLastAt=-math.huge
local hitLastTp=-math.huge
local hitDelay=0.45
local hitTargetReturn=nil
local hitTicket=0
local hitStatus=label(dp,"HITBACK MONITOR: OFF | Hits: 0 | Last damage: 0",10,293,403,43,12,"text")
local hitTpStatus=label(dp,"HIT TP: OFF | Dodges: 0 | Returns after 0.45s",10,427,403,53,12,"muted")
local function updateHitStatus()
    hitStatus.Text=string.format("HITBACK MONITOR: %s | Hits: %d | Last damage: %.1f",
        hitMonitorEnabled and "ON" or "OFF",hitCount,hitLastDamage)
    hitTpStatus.Text=string.format("HIT TP: %s | Dodges: %d | Return: %.2fs",
        hitTpEnabled and "ON" or "OFF",hitTpCount,hitDelay)
end
local function nativeDefenseInControl()
    local movement=env.__VOIDHUB_V3_NATIVE_MOVEMENT_PAGE
    local nativeGui=movement and movement:FindFirstAncestorWhichIsA("ScreenGui")
    if nativeGui and (nativeGui:GetAttribute("VoidGodModeTeleportActive")==true
        or nativeGui:GetAttribute("AntiGrabRecovering")==true) then
        return true
    end
    -- V4 defensive recovery and TP Walk must not fight this local dodge.
    return recovering or enabled.grab or enabled.ragdoll
        or env.__VOIDHUB_V3_V4_WALK_ACTIVE==true
end
local function attemptHitTP()
    if not hitTpEnabled or nativeDefenseInControl() then return end
    local now=os.clock()
    if now-hitLastTp<1.5 then return end
    local char=me.Character
    local h=char and char:FindFirstChildOfClass("Humanoid")
    local r=char and char:FindFirstChild("HumanoidRootPart")
    if not h or not r or h.Health<=0 or h.PlatformStand or h.Sit or r.Anchored then return end
    local state=h:GetState()
    if state==Enum.HumanoidStateType.Ragdoll or state==Enum.HumanoidStateType.Physics then return end
    if not safeCFrame or now-safeAt>0.75 or
       (safeCFrame.Position-r.Position).Magnitude>14 then return end
    local checkpoint=safeCFrame
    local dodge=checkpoint.Position-checkpoint.LookVector*9+Vector3.new(0,3,0)
    local displacement=dodge-r.Position
    if displacement.Magnitude>16 then return end
    local rp=RaycastParams.new()
    rp.FilterType=Enum.RaycastFilterType.Exclude
    rp.FilterDescendantsInstances={char}
    local obstacle=workspace:Raycast(r.Position+Vector3.new(0,1,0),displacement,rp)
    if obstacle and obstacle.Instance and obstacle.Instance.CanCollide then
        record("Hit TP skipped: obstacle behind character.")
        return
    end
    hitLastTp=now
    hitTicket+=1
    local ticket=hitTicket
    local before=checkpoint
    local to=CFrame.new(dodge)*r.CFrame.Rotation
    local ok=pcall(function() r.CFrame=to end)
    if not ok then return end
    hitTpCount+=1
    hitTargetReturn=to.Position
    updateHitStatus()
    record("Hit TP dodge: local reposition after health loss; return pending.")
    task.delay(hitDelay,function()
        if not active or not hitTpEnabled or ticket~=hitTicket
            or char~=me.Character or not r.Parent or h.Health<=0 then return end
        if nativeDefenseInControl() then return end
        if (r.Position-to.Position).Magnitude>7 then return end
        if h.MoveDirection.Magnitude>0.12 then return end
        local back=before.Position-r.Position
        local block=workspace:Raycast(r.Position+Vector3.new(0,1,0),back,rp)
        if block and block.Instance and block.Instance.CanCollide then return end
        pcall(function() r.CFrame=before end)
        record("Hit TP returned to safe position.")
    end)
end
local function observeDamage(delta)
    if not hitMonitorEnabled and not hitTpEnabled then return end
    hitCount+=1
    hitLastDamage=delta
    hitLastAt=os.clock()
    updateHitStatus()
    if hitTpEnabled then attemptHitTP() end
end
local hitMonitorButton
hitMonitorButton=button(dp,"HITBACK MONITOR: OFF",10,338,195,39,function()
    hitMonitorEnabled=not hitMonitorEnabled
    hitMonitorButton.Text=hitMonitorEnabled and "HITBACK MONITOR: ON" or "HITBACK MONITOR: OFF"
    updateHitStatus()
end)
local hitTpButton
hitTpButton=button(dp,"HIT TP: OFF",213,338,196,39,function()
    hitTpEnabled=not hitTpEnabled
    hitTpButton.Text=hitTpEnabled and "HIT TP: ON" or "HIT TP: OFF"
    hitTicket+=1
    updateHitStatus()
    if hitTpEnabled then
        record("Hit TP enabled (damage-triggered, maximum 1 dodge/1.5s).")
    end
end)
button(dp,"RETURN 0.35s",10,393,128,31,function()
    hitDelay=0.35;updateHitStatus()
end)
button(dp,"RETURN 0.45s",145,393,126,31,function()
    hitDelay=0.45;updateHitStatus()
end)
button(dp,"RETURN 0.75s",278,393,131,31,function()
    hitDelay=0.75;updateHitStatus()
end)
label(dp,"HitBack from TFK records HP loss (it cannot identify an attacker). Hit TP is optional, skips during V4 recovery / God Mode movement and never fires remote requests.",10,493,404,80,11,"muted")
dp.CanvasSize=UDim2.fromOffset(0,605)
local function bindCharacter(char)
    for _,c in ipairs(charConnections) do pcall(function() c:Disconnect() end) end
    table.clear(charConnections)
    character=char
    root=char and char:FindFirstChild("HumanoidRootPart")
    humanoid=char and char:FindFirstChildOfClass("Humanoid")
    safeCFrame=nil
    safeAt=-math.huge
    if not root or not humanoid then return end
    charConnections[#charConnections+1]=humanoid:GetPropertyChangedSignal("PlatformStand"):Connect(function()
        if enabled.grab and humanoid.PlatformStand then tryRecover("grab") end
    end)
    local previousHealth=humanoid.Health
    charConnections[#charConnections+1]=humanoid.HealthChanged:Connect(function(newHealth)
        if not active or character~=me.Character then return end
        if newHealth<previousHealth then observeDamage(previousHealth-newHealth) end
        previousHealth=newHealth
    end)
    charConnections[#charConnections+1]=humanoid.StateChanged:Connect(function(_,newState)
        if enabled.ragdoll and (newState==Enum.HumanoidStateType.Ragdoll or
            newState==Enum.HumanoidStateType.FallingDown or
            newState==Enum.HumanoidStateType.Physics) then
            tryRecover("ragdoll")
        end
    end)
end
local function startCharacter(char)
    task.defer(function()
        local hr=char:WaitForChild("HumanoidRootPart",10)
        local hu=char:WaitForChild("Humanoid",10)
        if active and char==me.Character and hr and hu then bindCharacter(char) end
    end)
end
if me.Character then startCharacter(me.Character) end
bind(me.CharacterAdded,startCharacter)
local accumulator=0
bind(RunService.Heartbeat,function(dt)
    if not active or not (enabled.grab or enabled.ragdoll or hitTpEnabled) then return end
    accumulator+=math.min(dt,0.3)
    if accumulator<0.16 then return end
    accumulator=0
    if not root or not humanoid or humanoid.Health<=0 or recovering or humanoid.PlatformStand or humanoid.Sit then return end
    local state=humanoid:GetState()
    if state==Enum.HumanoidStateType.Ragdoll or state==Enum.HumanoidStateType.Physics
        or state==Enum.HumanoidStateType.FallingDown then return end
    if humanoid.FloorMaterial==Enum.Material.Air or root.Anchored
        or root.AssemblyLinearVelocity.Magnitude>65 then return end
    safeCFrame=root.CFrame
    safeAt=os.clock()
end)
-- Monitor V4: event-driven roster; 2s status sampling; optional capped overhead tags.
local mp=pages.Monitor
label(mp,"Select players here for the manual Notify batch.",10,4,410,27,12,"text")
local monitorStatus=label(mp,"No players selected.",10,34,405,31,11,"muted")
local playerList=Instance.new("ScrollingFrame")
playerList.Name="V4PlayerList"
playerList.Size=UDim2.fromOffset(401,272)
playerList.Position=UDim2.fromOffset(10,112)
playerList.ScrollBarThickness=4
playerList.BorderSizePixel=0
playerList.Parent=mp
themeObject(playerList,"panel",nil)
round(playerList,8)
local listLayout=Instance.new("UIListLayout")
listLayout.SortOrder=Enum.SortOrder.LayoutOrder
listLayout.Padding=UDim.new(0,3)
listLayout.Parent=playerList
bind(listLayout:GetPropertyChangedSignal("AbsoluteContentSize"),function()
    playerList.CanvasSize=UDim2.fromOffset(0,listLayout.AbsoluteContentSize.Y+8)
end)
local showLabels
showLabels=button(mp,"OVERHEAD LABELS: OFF",10,73,175,32,function()
    enabled.labels=not enabled.labels
    showLabels.Text=enabled.labels and "OVERHEAD LABELS: ON" or "OVERHEAD LABELS: OFF"
    if not enabled.labels then
        for id,overlay in pairs(overlays) do overlay:Destroy();overlays[id]=nil end
    end
end)
button(mp,"SELECT ALL",190,73,105,32,function()
    for _,p in ipairs(Players:GetPlayers()) do if p~=me then selected[p.UserId]=true end end
    for _,r in pairs(rows) do r.button.Text="✓ "..r.player.Name end
    updateNotify()
end)
button(mp,"CLEAR",300,73,108,32,function()
    table.clear(selected)
    for _,r in pairs(rows) do r.button.Text="☐ "..r.player.Name end
    updateNotify()
end)
label(mp,"Tap a player to select. Tag button cycles: none / friend / target.",10,394,402,40,11,"muted")
mp.CanvasSize=UDim2.fromOffset(0,450)
local function rebuildRows()
    for _,con in ipairs(rowConnections) do pcall(function() con:Disconnect() end) end
    table.clear(rowConnections)
    for id,r in pairs(rows) do
        if r.frame then r.frame:Destroy() end
        rows[id]=nil
    end
    local all=Players:GetPlayers()
    table.sort(all,function(a,b) return a.Name:lower()<b.Name:lower() end)
    local count=0
    for _,p in ipairs(all) do
        if p~=me and count<50 then
            count+=1
            local id=p.UserId
            local row=frame(playerList,"Player_"..id,UDim2.new(1,-10,0,49),nil,"bg")
            row.LayoutOrder=count
            local b=button(row,(selected[id] and "✓ " or "☐ ")..p.Name,4,6,176,26,nil)
            local tag=button(row,"TAG",186,6,61,26,nil)
            rowConnections[#rowConnections+1]=b.Activated:Connect(function()
                if not active then return end
                selected[id]=not selected[id] or nil
                updateNotify()
                if rows[id] then rows[id].button.Text=(selected[id] and "✓ " or "☐ ")..p.Name end
            end)
            rowConnections[#rowConnections+1]=tag.Activated:Connect(function()
                if not active then return end
                local old=tags[id]
                tags[id]=(old==nil and "friend") or (old=="friend" and "target") or nil
                if rows[id] then rows[id].tag.Text=tags[id] or "tag" end
            end)
            tag.Text=tags[id] or "tag"
            local info=label(row,"HP ? | distance ?",254,5,141,39,10,"muted")
            rows[id]={player=p,frame=row,button=b,tag=tag,info=info}
        end
    end
    updateNotify()
end
bind(Players.PlayerAdded,function() task.defer(rebuildRows) end)
bind(Players.PlayerRemoving,function(p)
    selected[p.UserId]=nil;tags[p.UserId]=nil
    if overlays[p.UserId] then overlays[p.UserId]:Destroy();overlays[p.UserId]=nil end
    task.defer(rebuildRows)
end)
rebuildRows()
local function updateMonitor()
    local myRoot=me.Character and me.Character:FindFirstChild("HumanoidRootPart")
    monitorStatus.Text=tostring(selectionCount()).." selected • "..tostring(#Players:GetPlayers()-1).." other player(s)"
    local shown=0
    for id,r in pairs(rows) do
        local p=r.player
        local char=p.Character
        local h=char and char:FindFirstChildOfClass("Humanoid")
        local rp=char and char:FindFirstChild("HumanoidRootPart")
        local hp=h and (math.floor(h.Health).."/"..math.floor(h.MaxHealth)) or "?"
        local dist=(rp and myRoot) and tostring(math.floor((rp.Position-myRoot.Position).Magnitude)).."st" or "?"
        r.info.Text="HP "..hp.."\n"..dist
        r.tag.Text=tags[id] or "tag"
        if enabled.labels and not prefs.lowPower and rp and shown<15 then
            shown+=1
            local overlay=overlays[id]
            if not overlay then
                overlay=Instance.new("BillboardGui")
                overlay.Name="VoidHubV4LocalLabel"
                overlay.Size=UDim2.fromOffset(135,30)
                overlay.StudsOffset=Vector3.new(0,3.1,0)
                overlay.AlwaysOnTop=true
                overlay.Parent=me.PlayerGui
                local t=label(overlay,"",0,0,135,30,11,"text")
                t.BackgroundTransparency=0.25
                overlay.Adornee=rp
                overlays[id]=overlay
            end
            overlay.Adornee=rp
            local t=overlay:FindFirstChild("V4Label")
            if t then t.Text=(tags[id] or p.DisplayName).." | "..hp.." HP" end
        elseif overlays[id] then
            overlays[id]:Destroy();overlays[id]=nil
        end
    end
end
-- Smooth TP Walk V4: Angelicious frame-time TranslateBy + Cyber Hub input movement.
-- Explicitly optional: avoids fighting the original V3 native TP Walk toggle.
local walk=pages.Walk
local walkActive=false
local walkExtra=tonumber(prefs.walkExtra) or 10
local walkConnection=nil
local walkVelocity=Vector3.zero
local lastWalkAt=nil
local lastRootPosition=nil
local walkPauseUntil=0
local nativeWalkButton=nil
label(walk,"SMOOTH TP WALK V4   /   FPS-INDEPENDENT",10,4,406,30,13,"text")
label(walk,"Adds smooth walking speed using MoveDirection and delta time. Works with keyboard and touch joystick.",10,39,408,54,12,"muted")
local walkSpeedLabel=label(walk,"Additional speed: +10 studs/sec",10,154,403,35,12,"text")
local walkStatus=label(walk,"OFF. Turn the original V3 TP Walk OFF before using this mode.",10,231,403,88,12,"muted")
local function nativeWalkEnabled()
    if nativeWalkButton and nativeWalkButton.Parent then
        return nativeWalkButton.Text:upper():find("TP WALK: ON",1,true)~=nil
    end
    nativeWalkButton=nil
    local roots={me:FindFirstChildOfClass("PlayerGui")}
    pcall(function() roots[#roots+1]=game:GetService("CoreGui") end)
    pcall(function() if type(gethui)=="function" then roots[#roots+1]=gethui() end end)
    for _,parentGui in ipairs(roots) do
        if parentGui then
            local node=parentGui:FindFirstChild("TPWalkToggle",true)
            if node and node:IsA("TextButton") then
                nativeWalkButton=node
                return node.Text:upper():find("TP WALK: ON",1,true)~=nil
            end
        end
    end
    return false
end
local walkButton
local function setWalk(value,reason)
    if value and nativeWalkEnabled() then
        walkStatus.Text="Native TP WALK is ON. Turn it OFF in V3 Movement first, to prevent conflicting movement."
        record("Smooth TP Walk not enabled: native V3 TP Walk is currently ON.")
        value=false
    end
    if walkActive==value then return end
    walkActive=value
    env.__VOIDHUB_V3_V4_WALK_ACTIVE=value
    walkButton.Text=value and "SMOOTH WALK: ON" or "SMOOTH WALK: OFF"
    walkVelocity=Vector3.zero
    lastRootPosition=nil
    lastWalkAt=nil
    if walkConnection then walkConnection:Disconnect();walkConnection=nil end
    if value then
        walkStatus.Text="ON. Moves with WASD/joystick. Stops during ragdoll, seating, recovery or large teleports."
        local cachedNativeCheck=0
        local sampledNative=false
        walkConnection=RunService.Heartbeat:Connect(function(delta)
            if not active or not walkActive then return end
            local now=os.clock()
            if now-cachedNativeCheck>=1 then
                cachedNativeCheck=now
                sampledNative=nativeWalkEnabled()
                if sampledNative then
                    setWalk(false)
                    walkStatus.Text="Disabled: original V3 TP Walk was enabled."
                    return
                end
            end
            local char=me.Character
            local h=char and char:FindFirstChildOfClass("Humanoid")
            local r=char and char:FindFirstChild("HumanoidRootPart")
            if not h or not r or h.Health<=0 or r.Anchored or h.Sit or h.PlatformStand then
                walkVelocity=Vector3.zero;lastRootPosition=nil;return
            end
            local state=h:GetState()
            if state==Enum.HumanoidStateType.Physics
                or state==Enum.HumanoidStateType.Ragdoll
                or state==Enum.HumanoidStateType.FallingDown then
                walkVelocity=Vector3.zero;lastRootPosition=nil;return
            end
            if lastRootPosition and (r.Position-lastRootPosition).Magnitude>32 then
                walkPauseUntil=now+0.4
                walkVelocity=Vector3.zero
            end
            lastRootPosition=r.Position
            if now<walkPauseUntil then return end
            -- Existing V3 teleport/counter features keep exclusive control.
            local v3=env.__VOIDHUB_V3_NATIVE_MOVEMENT_PAGE
            local screen=v3 and v3:FindFirstAncestorWhichIsA("ScreenGui")
            if screen and (screen:GetAttribute("VoidGodModeTeleportActive")==true
                or screen:GetAttribute("AntiGrabRecovering")==true) then
                walkVelocity=Vector3.zero
                return
            end
            local d=h.MoveDirection
            local horizontal=Vector3.new(d.X,0,d.Z)
            if horizontal.Magnitude<=0.05 then
                walkVelocity=Vector3.zero
                return
            end
            local direction=horizontal.Unit
            local dt=math.clamp(tonumber(delta) or 0,0,0.05)
            if dt<=0 then return end
            -- Smooth changes in heading; no long sliding after input stops.
            walkVelocity=walkVelocity:Lerp(direction,math.clamp(dt*18,0,1))
            if walkVelocity.Magnitude<0.025 then return end
            local displacement=walkVelocity.Unit*walkExtra*dt
            -- Do not force motion through walls or other physical obstacles.
            local params=RaycastParams.new()
            params.FilterType=Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances={char}
            local origin=r.Position+Vector3.new(0,1.25,0)
            local hit=workspace:Raycast(origin,displacement.Unit*(displacement.Magnitude+1.7),params)
            if hit and hit.Instance and hit.Instance.CanCollide then return end
            local moved,err=pcall(function() char:TranslateBy(displacement) end)
            if not moved then
                record("Smooth TP Walk step failed: "..tostring(err):sub(1,70))
                setWalk(false)
                return
            end
            lastRootPosition=r.Position
        end)
    else
        walkStatus.Text=reason or "OFF. Original V3 TP Walk is still available in Movement."
    end
    record("Smooth TP Walk V4 "..(value and "ON" or "OFF").."; +"..tostring(walkExtra).." studs/s.")
end
walkButton=button(walk,"SMOOTH WALK: OFF",10,102,401,40,function()
    setWalk(not walkActive)
end)
local function speedText()
    walkSpeedLabel.Text=string.format("Additional speed: +%.1f studs/sec (normal Roblox walk stays active)",walkExtra)
    prefs.walkExtra=walkExtra
end
button(walk,"SLOWER",10,194,129,36,function()
    walkExtra=math.max(2,walkExtra-2)
    speedText()
end)
button(walk,"DEFAULT",145,194,125,36,function()
    walkExtra=10
    speedText()
end)
button(walk,"FASTER",276,194,135,36,function()
    walkExtra=math.min(50,walkExtra+2)
    speedText()
end)
speedText()
label(walk,"Original V3 toggle and speed controls are unchanged. Keep them OFF while Smooth Walk is ON.",10,321,400,72,11,"muted")
walk.CanvasSize=UDim2.fromOffset(0,415)
bind(me.CharacterAdded,function()
    walkVelocity=Vector3.zero
    lastRootPosition=nil
    walkPauseUntil=os.clock()+0.8
end)
-- Mobile V4 scaling; no mutation of original V3 frames.
local mobile=pages.Mobile
label(mobile,"V4 panel only: preserves your native V3 dimensions.",10,4,405,36,12,"text")
local mobileStatus=label(mobile,"",10,61,402,31,12,"muted")
local function updateMobile()
    resize()
    local mode=UserInputService.TouchEnabled and "Touch" or "Keyboard / Mouse"
    mobileStatus.Text=mode.." • panel scale "..math.floor(scale.Scale*100).."%"
end
button(mobile,"SMALLER",10,110,127,36,function()
    prefs.scale=math.max(0.6,(prefs.scale or 1)-0.1);updateMobile()
end)
button(mobile,"RESET",144,110,122,36,function() prefs.scale=1;updateMobile() end)
button(mobile,"LARGER",274,110,133,36,function()
    prefs.scale=math.min(1.3,(prefs.scale or 1)+0.1);updateMobile()
end)
label(mobile,"Drag the V4 title bar with mouse or touch. The floating V4 button reopens this panel.",10,174,402,80,12,"muted")
mobile.CanvasSize=UDim2.fromOffset(0,310)
updateMobile()
-- Debug + optimizer: V4 uses one 2s sampler and managed connections, no busy loops.
local nextStatus=0
local debug=pages.Debug
local debugStatus=label(debug,"Starting diagnostics...",10,8,409,128,12,"text")
local debugLog=label(debug,"No errors yet.",10,159,406,211,11,"muted")
button(debug,"SELF TEST",10,381,122,36,function()
    local rp=ReplicatedStorage:FindFirstChild("RequestPrompt",true)
    record("Self test: V4 UI="..(gui.Parent and "OK" or "missing")..
        " | RequestPrompt="..((rp and rp:IsA("RemoteEvent")) and "found" or "unavailable")..
        " | Character="..(me.Character and "ready" or "missing"))
end)
button(debug,"CLEAR LOG",143,381,117,36,function()
    table.clear(history);diagnostic="Log cleared.";updateNotify()
end)
local powerButton
powerButton=button(debug,"LOW POWER: OFF",266,381,143,36,function()
    prefs.lowPower=not prefs.lowPower
    powerButton.Text=prefs.lowPower and "LOW POWER: ON" or "LOW POWER: OFF"
    nextStatus=0
    if prefs.lowPower then
        for id,overlay in pairs(overlays) do overlay:Destroy();overlays[id]=nil end
    end
end)
powerButton.Text=prefs.lowPower and "LOW POWER: ON" or "LOW POWER: OFF"
local debugGuide=label(debug,"Reports local attempts, not recipient delivery. No outbound telemetry or webhook.",10,429,399,56,11,"muted")
debug.CanvasSize=UDim2.fromOffset(0,505)
bind(LogService.MessageOut,function(message,kind)
    if not active or type(message)~="string" then return end
    if message:find("VOID HUB",1,true) and (kind==Enum.MessageType.MessageError or kind==Enum.MessageType.MessageWarning) then
        history[#history+1]=message:sub(1,145)
        if #history>10 then table.remove(history,1) end
    end
end)
bind(RunService.RenderStepped,function()
    if not prefs.lowPower then fpsFrames+=1 end
end)
-- TFK Animation Changer: R15 presets and original-id restoration.
-- No blanket stopping of Animator tracks: preserves existing Lock Emote tracks.
local animPage=pages.Anim
label(animPage,"ANIMATION CHANGER / TFK R15 PACKS",10,5,406,27,13,"text")
label(animPage,"Applies the original TFK walk/idle/run/jump/fall/climb/swim IDs. R15 only; original emote controls remain separate.",10,39,406,54,11,"muted")
local animSearch=input(animPage,"AnimationSearch","Search animation packs...",10,94,403,33)
local animStatus=label(animPage,"Ready. Choose a preset, or restore defaults.",10,130,408,46,12,"muted")
local animPacks={
 {"Astronaut","891621366","891633237","891636393","891636393","891627522","891617961","891609353","891639666","891663592"},
 {"Bubbly","910004836","910009958","910034870","910025107","910016857","910001910","909997997","910028158","910030921"},
 {"Cartoony","742637151","742638445","742640026","742638842","742637942","742636889","742639220","742639812","742638842"},
 {"Elder","845398858","845400520","845403856","845386501","845403127","845397899","845392038","845396048","845401742"},
 {"Knight","657557095","657568135","657552124","657564596","658409194","657595757","658360781","657600338","657560551"},
 {"Levitation","616006778","616008087","616013216","616010382","616008936","616005863","616003713","616011509","616012453"},
 {"Mage","707853694","707855907","707897309","707861613","707894699","707742142","707826056","707829716","707876443"},
 {"Ninja","656117400","656118341","656121766","656118852","656117878","656115606","656114359","656119721","656121397"},
 {"Pirate","750782230","750782770","750785693","750783738","750781874","750780242","750779899","750784579","750785176"},
 {"Robot","616088211","616089559","616095330","616090535","616087089","616086039","616092998","616094091","616087089"},
 {"Rthro","2510197830","2510197257","2510202577","2510198475","2510201162","2510195892","2510192778","2510199791","2510196951"},
 {"Stylish","616139451","616138447","616146177","616140816","616136790","616134815","616133594","616143378","616144772"},
 {"Superhero","616115533","616113536","616122287","616117076","616111295","616108001","616104706","616119360","616120861"},
 {"Toy","782847020","782845736","782843345","782842708","782841498","782846423","782843869","782844582","782845186"},
 {"Vampire","1083455352","1083450166","1083473930","1083462077","1083445855","1083443587","1083439238","1083464683","1083467779"},
 {"Werewolf","1083218792","1083214717","1083178339","1083216690","1083195517","1083189019","1083182000","1083222527","1083225406"},
 {"Zombie","616161997","616160636","616168032","616163682","616158929","616157476","616156119","616165109","616166655"}
}
local animSlotPaths={
 {{"idle","Animation1"},2},{{"idle","Animation2"},3},
 {{"walk","WalkAnim"},4},{{"run","RunAnim"},5},
 {{"jump","JumpAnim"},6},{{"fall","FallAnim"},7},
 {{"climb","ClimbAnim"},8},{{"swim","Swim"},9},
 {{"swimidle","SwimIdle"},10}
}
local animOriginal=setmetatable({}, {__mode="k"})
local animPacksByName={}
local animApplied=prefs.animPreset
for _,pack in ipairs(animPacks) do animPacksByName[pack[1]]=pack end
local function animateSlot(rootObj,path)
    local current=rootObj
    for _,part in ipairs(path) do
        current=current and current:FindFirstChild(part)
        if not current then return nil end
    end
    return current and current:IsA("Animation") and current or nil
end
local function animateRefresh(char,animRoot)
    if not active or not char or me.Character~=char or not animRoot or not animRoot.Parent then return end
    if animRoot.Enabled then
        -- TFK refreshes the Animate controller. No Animator:GetPlayingAnimationTracks():Stop().
        animRoot.Enabled=false
        task.delay(0.08,function()
            if active and char==me.Character and animRoot.Parent then animRoot.Enabled=true end
        end)
    end
end
local function restoreAnimationIDs(doRefresh)
    local count=0
    for animation,originalId in pairs(animOriginal) do
        if animation.Parent and animation.AnimationId~=originalId then
            local ok=pcall(function() animation.AnimationId=originalId end)
            if ok then count+=1 end
        end
        animOriginal[animation]=nil
    end
    local char=me.Character
    if doRefresh and char then animateRefresh(char,char:FindFirstChild("Animate")) end
    return count
end
local function applyAnimationPack(pack,quiet)
    local char=me.Character
    local humanoid=char and char:FindFirstChildOfClass("Humanoid")
    local animRoot=char and char:FindFirstChild("Animate")
    if not humanoid or not animRoot then
        animStatus.Text="Character or Animate controller not ready."
        return false
    end
    if humanoid.RigType~=Enum.HumanoidRigType.R15 then
        animStatus.Text="R15 avatar required; R6 left unchanged."
        return false
    end
    local count=0
    for _,spec in ipairs(animSlotPaths) do
        local slot=animateSlot(animRoot,spec[1])
        if slot then
            if animOriginal[slot]==nil then animOriginal[slot]=slot.AnimationId end
            local id="rbxassetid://"..pack[spec[2]]
            local ok=pcall(function() slot.AnimationId=id end)
            if ok then count+=1 end
        end
    end
    if count==0 then animStatus.Text="No compatible Animate slots were found.";return false end
    animApplied=pack[1]
    prefs.animPreset=animApplied
    animateRefresh(char,animRoot)
    animStatus.Text=string.format("%s applied to %d animation slots. Existing Lock Emote unchanged.",pack[1],count)
    if not quiet then record("Animation pack "..pack[1].." installed ("..count.." R15 slots).") end
    return true
end
button(animPage,"RESTORE DEFAULT",10,180,203,35,function()
    local total=restoreAnimationIDs(true)
    animApplied=nil;prefs.animPreset=nil
    animStatus.Text="Restored "..total.." original animation IDs."
    record("Animation Changer restored default IDs.")
end)
label(animPage,"Packs from your TFK HUB upload:",10,222,397,29,12,"muted")
local animRows={}
for _,pack in ipairs(animPacks) do
    local current=pack
    local btn=button(animPage,current[1],10,255,401,35,function()
        applyAnimationPack(current,false)
    end)
    animRows[#animRows+1]={name=current[1],button=btn}
end
local function filterAnimations()
    local q=string.lower(tostring(animSearch.Text or ""))
    local count=0
    for _,entry in ipairs(animRows) do
        local visible=entry.name:lower():find(q,1,true)~=nil
        entry.button.Visible=visible
        if visible then
            entry.button.Position=UDim2.fromOffset(10,255+count*43)
            count+=1
        end
    end
    animPage.CanvasSize=UDim2.fromOffset(0,math.max(310,265+count*43))
end
bind(animSearch:GetPropertyChangedSignal("Text"),filterAnimations)
filterAnimations()
if animApplied and animPacksByName[animApplied] then
    task.delay(0.5,function()
        if active then applyAnimationPack(animPacksByName[animApplied],true) end
    end)
end
bind(me.CharacterAdded,function(char)
    task.delay(0.9,function()
        if active and char==me.Character and animApplied and animPacksByName[animApplied] then
            applyAnimationPack(animPacksByName[animApplied],true)
        end
    end)
end)
-- V4-only theme/accent. Sync to native V3 requires explicit opt-in.
local tp=pages.Theme
label(tp,"Theme changes the V4 panel; native V3 layout stays intact.",10,4,403,41,12,"muted")
local themeButtons={}
for i,name in ipairs({"Dark","Rose","Mono","Contrast"}) do
    local b=button(tp,name,10+((i-1)%2)*202,58+math.floor((i-1)/2)*50,194,36,function()
        prefs.theme=name
        applyTheme()
        for key,tb in pairs(themeButtons) do tb.Text=(key==name and "✓ " or "")..key end
        showTab("Theme")
    end)
    themeButtons[name]=b
end
local effectsButton
effectsButton=button(tp,"VISUAL EFFECTS: ON",10,184,282,38,function()
    prefs.effects=not prefs.effects
    effectsButton.Text=prefs.effects and "VISUAL EFFECTS: ON" or "VISUAL EFFECTS: OFF"
    updateEffects()
end)
effectsButton.Text=prefs.effects and "VISUAL EFFECTS: ON" or "VISUAL EFFECTS: OFF"
local accentButton
accentButton=button(tp,"SYNC V3 ACCENT: OFF",10,231,282,38,function()
    prefs.accentSync=not prefs.accentSync
    accentButton.Text=prefs.accentSync and "SYNC V3 ACCENT: ON" or "SYNC V3 ACCENT: OFF"
    applyTheme()
end)
accentButton.Text=prefs.accentSync and "SYNC V3 ACCENT: ON" or "SYNC V3 ACCENT: OFF"
label(tp,"Syncing changes the V3 accent attribute, not card positions or sizes. Turn it off to keep native colors.",10,284,403,80,12,"muted")
tp.CanvasSize=UDim2.fromOffset(0,385)
for key,tb in pairs(themeButtons) do tb.Text=(key==prefs.theme and "✓ " or "")..key end
bind(RunService.Heartbeat,function()
    if not active or os.clock()<nextStatus then return end
    nextStatus=os.clock()+(prefs.lowPower and 5 or 2)
    local now=os.clock()
    fps=math.floor(fpsFrames/math.max(0.1,now-fpsTime)+0.5)
    fpsFrames=0;fpsTime=now
    local remote=ReplicatedStorage:FindFirstChild("RequestPrompt",true)
    local executor="Unknown"
    pcall(function() if type(identifyexecutor)=="function" then executor=tostring(identifyexecutor()) end end)
    debugStatus.Text=string.format("FPS: %d  |  Connections: %d\nExecutor: %s\nRequestPrompt: %s\nV4 recoveries: %d  |  Errors: %d\nNetwork: delivery cannot be confirmed locally.",
        fps,#connections+ #rowConnections,executor:sub(1,38),((remote and remote:IsA("RemoteEvent")) and "Found" or "Missing"),
        counters.recoveries,counters.errors)
    debugLog.Text=(#history==0 and "No errors or events yet." or table.concat(history,"\n"))
    updateMonitor()
    updateNotify()
end)
local function stop()
    if not active then return end
    active=false
    notifyGeneration+=1
    notifyRunning=false
    if walkConnection then walkConnection:Disconnect();walkConnection=nil end
    walkActive=false
    env.__VOIDHUB_V3_V4_WALK_ACTIVE=false
    for _,c in ipairs(charConnections) do pcall(function() c:Disconnect() end) end
    for _,c in ipairs(rowConnections) do pcall(function() c:Disconnect() end) end
    effectTween:Cancel()
    for _,c in ipairs(connections) do pcall(function() c:Disconnect() end) end
    for _,overlay in pairs(overlays) do pcall(function() overlay:Destroy() end) end
    if gui then pcall(function() gui:Destroy() end) end
    if env.__VOIDHUB_V3_V4_STOP==stop then env.__VOIDHUB_V3_V4_STOP=nil end
end
env.__VOIDHUB_V3_V4_STOP=stop
applyTheme()
updateEffects()
showTab("Notify")
record("V4 ready. Open the V4 button to access 8 upgrade areas.")
print("[VOID HUB V4] Ready: selected requests, grab/ragdoll local fallback, monitor, smooth TP Walk, mobile, diagnostics, theme, managed cleanup.")
