-- VoidHub V3: TFK-derived .kill / .fix / .stop inside original Main > Defense.
-- Single explicitly selected controller. OFF on every execution. No hidden admins.
-- Uses the native Follow/Aura bridges, not duplicate combat event loops.
local Players=game:GetService("Players")
local TextChatService=game:GetService("TextChatService")
local RunService=game:GetService("RunService")
local me=Players.LocalPlayer
if not me then return end
local env=_G
pcall(function() if type(getgenv)=="function" then env=getgenv() end end)
if type(env)~="table" then env=_G end
if type(env.__VOIDHUB_V3_COMMANDS_R1_STOP)=="function" then
    pcall(env.__VOIDHUB_V3_COMMANDS_R1_STOP)
end
local alive=true
local enabled=false
local controllerId=nil
local controllerName=nil
local active=nil
local fixing=0
local mountedCard=nil
local parentFrame=nil
local originalHeight=nil
local gui=nil
local authBox=nil
local statusLabel=nil
local enabledButton=nil
local conn={}
local cardConn={}
local nextGuiScan=0
local mostRecentMessage=""
local mostRecentAt=-math.huge
local function hook(signal,cb,group)
    local link=signal:Connect(cb)
    local list=group or conn
    list[#list+1]=link
    return link
end
local function disconnect(list)
    for _,link in ipairs(list) do pcall(function() link:Disconnect() end) end
    table.clear(list)
end
local function status(message)
    if statusLabel and statusLabel.Parent then
        statusLabel.Text=tostring(message or (enabled and "Enabled" or "Disabled"))
    end
    if type(message)=="string" then print("[VOID HUB V3 COMMANDS] "..message) end
end
local function roots()
    local list={me:FindFirstChildOfClass("PlayerGui")}
    pcall(function() list[#list+1]=game:GetService("CoreGui") end)
    pcall(function() if type(gethui)=="function" then list[#list+1]=gethui() end end)
    return list
end
local function findNativeGui()
    for _,root in ipairs(roots()) do
        if root then
            for _,candidate in ipairs(root:GetDescendants()) do
                if candidate:IsA("ScreenGui") and candidate.Name:lower():find("voidhub",1,true)
                    and not candidate.Name:lower():find("intro",1,true)
                    and not candidate.Name:lower():find("v2",1,true)
                    and candidate:GetAttribute("V3NativeCombatLayout")==true
                    and candidate:FindFirstChild("Main",true) then
                    local content=candidate:FindFirstChild("Content",true)
                    local defense=content and content:FindFirstChild("Defense",true)
                    local hitback=defense and defense:FindFirstChild("V3UXNativeHitBackR1")
                    if hitback and hitback:IsA("Frame") then return candidate,hitback,defense end
                end
            end
        end
    end
    return nil
end
local function findBridge(name)
    return gui and gui.Parent and gui:FindFirstChild(name,true)
end
local function bridgeCall(name,command,target,token)
    local bridge=findBridge(name)
    if not bridge or not bridge:IsA("BindableFunction") then
        return false,name=="VoidHubV3_CommandAuraBridge"
            and "Native Kill Aura bridge unavailable; try re-executing V3."
            or "Native 4-stud Follow bridge unavailable; try re-executing V3."
    end
    local ok,done,reason=pcall(function() return bridge:Invoke(command,target,token) end)
    if not ok then return false,tostring(done) end
    if not done then return false,tostring(reason) end
    return true
end
local function stopKill(announce)
    fixing+=1
    local session=active
    active=nil
    if session then
        if session.aura then
            bridgeCall("VoidHubV3_CommandAuraBridge","stop",nil,session.token)
        end
        if session.follow then
            bridgeCall("VoidHubV3_CommandFollowBridge","stop",nil,session.token)
        end
        if announce then status("Stopped following/attacking "..session.target.Name) end
    elseif announce then
        status("No active .kill task.")
    end
    return session
end
local function findTarget(query)
    query=(query or ""):gsub("^%s+",""):gsub("%s+$",""):lower()
    if query=="" then return nil,"Use .kill <username>." end
    local exact,possible={},{}
    for _,other in ipairs(Players:GetPlayers()) do
        if other~=me then
            local username=other.Name:lower()
            local display=other.DisplayName:lower()
            if username==query then exact[#exact+1]=other
            elseif username:sub(1,#query)==query or display:sub(1,#query)==query then
                possible[#possible+1]=other
            end
        end
    end
    if #exact==1 then return exact[1] end
    if #possible==1 then return possible[1] end
    if #possible>1 then return nil,"Partial name matches multiple players; use full username." end
    return nil,"Player not found: "..query
end
local function startKill(target)
    stopKill(false)
    local token="V3_CMD_R1_"..tostring(os.clock()).."_"..tostring(me.UserId)
    local followOK,followWhy=bridgeCall("VoidHubV3_CommandFollowBridge","start",target,token)
    if not followOK then return false,followWhy end
    local auraOK,auraWhy=bridgeCall("VoidHubV3_CommandAuraBridge","start",target,token)
    if not auraOK then
        bridgeCall("VoidHubV3_CommandFollowBridge","stop",nil,token)
        return false,auraWhy
    end
    active={target=target,token=token,aura=true,follow=true}
    status(".kill active: "..target.Name.." | Native Follow + Aura")
    return true
end
local function safeReturn()
    local char=me.Character
    local root=char and char:FindFirstChild("HumanoidRootPart")
    if not root then status("Cannot return: character unavailable."); return end
    if gui and (gui:GetAttribute("VoidGodModeTeleportActive")==true
        or gui:GetAttribute("AntiGrabRecovering")==true) then
        status("Return skipped during God Mode / Anti-Grab recovery.")
        return
    end
    root.CFrame=CFrame.new(52,20,24)
    root.AssemblyLinearVelocity=Vector3.zero
end
local function handleCommand(sourceId,message)
    if not alive or not enabled or not controllerId or controllerId~=sourceId then return end
    local command,arg=(message or ""):lower():match("^%s*%.([%a]+)%s*(.-)%s*$")
    if command~="kill" and command~="stop" and command~="fix" then return end
    local signature=tostring(sourceId).."|"..message
    if signature==mostRecentMessage and os.clock()-mostRecentAt<0.7 then return end
    mostRecentMessage=signature
    mostRecentAt=os.clock()
    if command=="kill" then
        local target,why=findTarget(arg)
        if not target then status(why); return end
        local ok,reason=startKill(target)
        if not ok then status(".kill unavailable: "..tostring(reason)) end
    elseif command=="stop" then
        stopKill(true)
        safeReturn() -- Original TFK returned to 52,20,24; once, not a movement-lock loop.
    elseif command=="fix" then
        if not active then status("Nothing to .fix; no active .kill task."); return end
        local target=active.target
        stopKill(false)
        local resumeRevision=fixing
        safeReturn()
        status("Fixing bot; resuming in 1 second.")
        task.delay(1,function()
            if not alive or not enabled or fixing~=resumeRevision or not target.Parent then return end
            local ok,reason=startKill(target)
            if not ok then status(".fix resume failed: "..tostring(reason)) end
        end)
    end
end
hook(TextChatService.MessageReceived,function(incoming)
    if not enabled or not incoming or not incoming.TextSource then return end
    handleCommand(incoming.TextSource.UserId,incoming.Text)
end)
local controllerChat=nil
local function bindControllerChat()
    if controllerChat then controllerChat:Disconnect(); controllerChat=nil end
    if not controllerId then return end
    local who=Players:GetPlayerByUserId(controllerId)
    if who then
        controllerChat=who.Chatted:Connect(function(message)
            handleCommand(who.UserId,message)
        end)
    end
end
local function updateToggle()
    if enabledButton and enabledButton.Parent then
        enabledButton.Text=enabled and "GIVE COMMANDS: ON" or "GIVE COMMANDS: OFF"
        enabledButton.BackgroundColor3=enabled and Color3.fromRGB(118,186,253)
            or Color3.fromRGB(37,51,71)
        enabledButton.TextColor3=enabled and Color3.fromRGB(19,28,42)
            or Color3.fromRGB(236,244,254)
    end
end
local function toggle()
    if enabled then
        enabled=false
        stopKill(false)
        controllerId=nil
        controllerName=nil
        bindControllerChat()
        updateToggle()
        status("Commands OFF. Remote chat control disabled.")
        return
    end
    local name=authBox and authBox.Text:gsub("^%s+",""):gsub("%s+$","") or ""
    local who
    for _,other in ipairs(Players:GetPlayers()) do
        if other.Name:lower()==name:lower() and name~="" then who=other; break end
    end
    if not who then status("Enter an exact online Roblox username first."); return end
    controllerId=who.UserId
    controllerName=who.Name
    enabled=true
    bindControllerChat()
    updateToggle()
    status("Commands ON for "..who.Name.." only. .kill / .fix / .stop")
end
local function text(parent,name,value,pos,size,sizeText,color)
    local t=Instance.new("TextLabel")
    t.Name=name
    t.BackgroundTransparency=1
    t.Text=value
    t.Position=pos
    t.Size=size
    t.TextSize=sizeText or 11
    t.TextColor3=color or Color3.fromRGB(235,243,254)
    t.Font=Enum.Font.GothamSemibold
    t.TextWrapped=true
    t.TextXAlignment=Enum.TextXAlignment.Left
    t.Parent=parent
    return t
end
local function button(parent,name,value,pos,size,action)
    local b=Instance.new("TextButton")
    b.Name=name
    b.Text=value
    b.Position=pos
    b.Size=size
    b.TextSize=11
    b.TextWrapped=true
    b.Font=Enum.Font.GothamSemibold
    b.BorderSizePixel=0
    b.BackgroundColor3=Color3.fromRGB(37,51,71)
    b.TextColor3=Color3.fromRGB(235,243,254)
    b.Parent=parent
    Instance.new("UICorner",b).CornerRadius=UDim.new(0,6)
    hook(b.Activated,action,cardConn)
    return b
end
local function mount(nativeGui,host,page)
    gui=nativeGui
    parentFrame=host
    originalHeight=host.Size.Y.Offset
    if originalHeight<583 then return end
    if mountedCard and mountedCard.Parent then mountedCard:Destroy() end
    local h=host.Size.Y.Offset
    local extra=265
    local node=Instance.new("Frame")
    node.Name="V3TFKCommandsCardR1"
    node.BackgroundColor3=Color3.fromRGB(19,28,42)
    node.BorderSizePixel=0
    node.Position=UDim2.fromOffset(0,h+7)
    node.Size=UDim2.new(1,0,0,extra)
    node.Parent=host
    Instance.new("UICorner",node).CornerRadius=UDim.new(0,9)
    local edge=Instance.new("UIStroke")
    edge.Color=Color3.fromRGB(118,186,253)
    edge.Transparency=0.35
    edge.Parent=node
    text(node,"Heading","CHAT COMMANDS  /  TFK",UDim2.fromOffset(12,7),
        UDim2.new(1,-24,0,25),13)
    text(node,"ControllerLabel","Controller username (exact; can be yourself)",UDim2.fromOffset(12,35),
        UDim2.new(1,-24,0,23),11)
    authBox=Instance.new("TextBox")
    authBox.Name="TrustedControllerUsername"
    authBox.Position=UDim2.fromOffset(12,60)
    authBox.Size=UDim2.new(1,-24,0,33)
    authBox.BackgroundColor3=Color3.fromRGB(37,51,71)
    authBox.TextColor3=Color3.fromRGB(236,244,254)
    authBox.PlaceholderText="Enter online Roblox username"
    authBox.PlaceholderColor3=Color3.fromRGB(166,181,200)
    authBox.Text=""
    authBox.Font=Enum.Font.Gotham
    authBox.TextSize=12
    authBox.ClearTextOnFocus=false
    authBox.Parent=node
    Instance.new("UICorner",authBox).CornerRadius=UDim.new(0,6)
    enabledButton=button(node,"GiveCommandsToggle","GIVE COMMANDS: OFF",
        UDim2.fromOffset(12,101),UDim2.new(0.63,-16,0,32),toggle)
    button(node,"StopCommandsNow","STOP TASK",
        UDim2.new(0.63,4,0,101),UDim2.new(0.37,-16,0,32),function()
            stopKill(true)
        end)
    statusLabel=text(node,"ChatCommandStatus","Commands OFF. Explicit authorization required.",
        UDim2.fromOffset(12,141),UDim2.new(1,-24,0,39),11,Color3.fromRGB(172,192,212))
    text(node,"CommandGuide",
        ".kill <player>  —  follow 4 studs behind + native Kill Aura\n"..
        ".fix  —  return to 52,20,24 and resume after 1s\n"..
        ".stop  —  stop and return once\n"..
        "Only the selected controller is accepted. OFF after re-execute.",
        UDim2.fromOffset(12,186),UDim2.new(1,-24,0,74),11,Color3.fromRGB(172,192,212))
    host.Size=UDim2.new(host.Size.X.Scale,host.Size.X.Offset,0,h+extra+17)
    mountedCard=node
    updateToggle()
    local layout=page:FindFirstChildOfClass("UIListLayout")
    if layout then
        page.CanvasSize=UDim2.new(page.CanvasSize.X.Scale,page.CanvasSize.X.Offset,0,
            math.max(page.CanvasSize.Y.Offset,layout.AbsoluteContentSize.Y+26))
    else
        page.CanvasSize=UDim2.new(page.CanvasSize.X.Scale,page.CanvasSize.X.Offset,0,
            math.max(page.CanvasSize.Y.Offset,host.Position.Y.Offset+host.Size.Y.Offset+26))
    end
    status("Chat Commands installed inside original V3 Defense GUI.")
end
hook(Players.PlayerRemoving,function(player)
    if active and active.target==player then stopKill(true) end
    if controllerId and player.UserId==controllerId then
        enabled=false
        controllerId=nil
        controllerName=nil
        stopKill(false)
        bindControllerChat()
        updateToggle()
        status("Controller left the server. Commands OFF.")
    end
end)
hook(me.CharacterRemoving,function()
    if active then stopKill(false); status("Respawn: active command stopped.") end
end)
hook(RunService.Heartbeat,function()
    local now=os.clock()
    if now<nextGuiScan then return end
    nextGuiScan=now+1.6
    if mountedCard and (not mountedCard.Parent or not gui or not gui.Parent) then
        stopKill(false)
        enabled=false
        controllerId=nil
        controllerName=nil
        bindControllerChat()
        disconnect(cardConn)
        mountedCard=nil
        parentFrame=nil
        gui=nil
    end
    if not mountedCard then
        local found,frame,page=findNativeGui()
        if found and frame then mount(found,frame,page) end
    end
    if enabled and active and
        (not active.target.Parent or (active.target.Character
            and active.target.Character:FindFirstChildOfClass("Humanoid")
            and active.target.Character:FindFirstChildOfClass("Humanoid").Health<=0)) then
        stopKill(true)
    end
end)
local function stop()
    if not alive then return end
    alive=false
    enabled=false
    stopKill(false)
    controllerId=nil
    bindControllerChat()
    disconnect(cardConn)
    disconnect(conn)
    if mountedCard and mountedCard.Parent then mountedCard:Destroy() end
    if parentFrame and parentFrame.Parent and originalHeight and originalHeight>=583 then
        parentFrame.Size=UDim2.new(parentFrame.Size.X.Scale,parentFrame.Size.X.Offset,0,originalHeight)
    end
    mountedCard=nil
    if env.__VOIDHUB_V3_COMMANDS_R1_STOP==stop then
        env.__VOIDHUB_V3_COMMANDS_R1_STOP=nil
    end
end
env.__VOIDHUB_V3_COMMANDS_R1_STOP=stop
print("[VOID HUB V3 COMMANDS] .kill / .fix / .stop module loaded, waiting for Main > Defense")
