-- VoidHubV3 Selected Upgrades R2 (2026-12-22)
-- One compact panel INSIDE the existing VoidHubV1 ScreenGui. No new ScreenGui.
-- Black/white styling, optional local visuals, local target selection, safe cleanup.
-- Never imports TFK admin listeners, mass remotes, or separate script windows.
do
    local Players = game:GetService("Players")
    local RunService = game:GetService("RunService")
    local UserInputService = game:GetService("UserInputService")
    local VirtualInputManager = game:GetService("VirtualInputManager")
    local HttpService = game:GetService("HttpService")
    local Stats = game:GetService("Stats")
    local player = Players.LocalPlayer
    if not player then return end

    local env = _G
    pcall(function()
        if type(getgenv) == "function" and type(getgenv()) == "table" then
            env = getgenv()
        end
    end)
    if type(env.__VOIDHUB_V3_SELECTED_CLEANUP) == "function" then
        pcall(env.__VOIDHUB_V3_SELECTED_CLEANUP)
    end

    local playerGui = player:WaitForChild("PlayerGui",10)
    local native = playerGui and playerGui:FindFirstChild("VoidHubV1")
    if not native then
        warn("[VOID V3 R2] Original VoidHubV1 GUI not found; no visual changes made")
        return
    end

    local alive = true
    local connections, rows, trackedPlayers, playerConnections = {}, {}, {}, {}
    local playerTags, playerBars, auraButtons = {}, {}, {}
    local configPath = "VoidHubV3_SelectedTargets.json"
    local whitelist, friends, keybinds = {}, {}, {}
    local targetId, targetName, searchText = nil, "", ""
    local showHealthbars, showTags, syncClicks, perfEnabled = false, true, false, true
    local guiScale = 1
    local selectedFeatureIndex, awaitingBind = 1, nil
    local panelOpen, activeTab = false, "TARGETS"
    local clickRate, clickRange = 12, 25
    local lastClick, lastUiUpdate, fpsFrames, fpsSeconds, measuredFps = 0, 0, 0, 0, 0
    local nativeScaled, nativeScaleObj, nativeScaleOriginal, createdNativeScale = nil, nil, 1, false

    local function connect(signal, callback, list)
        local conn = signal:Connect(callback)
        table.insert(list or connections,conn)
        return conn
    end
    local function clear(list)
        for _,c in ipairs(list) do pcall(function() c:Disconnect() end) end
        table.clear(list)
    end
    local function protected(p)
        return p and whitelist[tostring(p.UserId)] == true
    end
    local function friend(p)
        return p and friends[tostring(p.UserId)] == true
    end
    local function selected()
        return targetId and Players:GetPlayerByUserId(targetId) or nil
    end

    local bindings = {
        {id="panel",label="TARGETS panel",match=nil},
        {id="health",label="Healthbars",match=nil},
        {id="sync",label="Sync Click",match=nil},
        {id="rag",label="V3 Anti Ragdoll",match={"anti ragdoll","antiragdoll"}},
        {id="grab",label="V3 Anti Grab",match={"anti grab","antigrab"}},
        {id="block",label="V3 Auto Block",match={"auto block","autoblock"}},
        {id="slow",label="V3 No Slow",match={"no slow","noslow"}}
    }
    local reserved = {LeftControl=true,RightControl=true,V=true,E=true,K=true,Escape=true,Unknown=true}
    local function setGlobals()
        env.__VOIDHUB_V3_SELECTED_TARGET = targetName
        env.__VOIDHUB_V3_SELECTED_TARGET_USERID = targetId
        env.__VOIDHUB_V3_SELECTED_WHITELIST = whitelist
        env.__VOIDHUB_V3_SELECTED_FRIENDS = friends
    end
    local function save()
        setGlobals()
        if type(writefile) == "function" then
            pcall(function()
                writefile(configPath,HttpService:JSONEncode({
                    whitelist=whitelist, friends=friends, target=targetName,
                    targetUserId=targetId, healthbars=showHealthbars,
                    showTags=showTags, scale=guiScale, keybinds=keybinds
                }))
            end)
        end
    end
    if type(readfile) == "function" then
        pcall(function()
            local data = HttpService:JSONDecode(readfile(configPath))
            if type(data) ~= "table" then return end
            if type(data.whitelist) == "table" then
                for k,v in pairs(data.whitelist) do
                    if v == true then whitelist[tostring(k)] = true end
                end
            end
            if type(data.friends) == "table" then
                for k,v in pairs(data.friends) do
                    if v == true then friends[tostring(k)] = true end
                end
            end
            if type(data.target) == "string" then targetName = data.target end
            if type(data.targetUserId) == "number" then targetId = data.targetUserId end
            if type(data.healthbars) == "boolean" then showHealthbars=data.healthbars end
            if type(data.showTags) == "boolean" then showTags=data.showTags end
            if type(data.scale) == "number" then guiScale=math.clamp(data.scale,0.80,1.20) end
            if type(data.keybinds) == "table" then
                for _,b in ipairs(bindings) do
                    local val=data.keybinds[b.id]
                    if type(val) == "string" and Enum.KeyCode[val] and not reserved[val] then
                        keybinds[b.id]=val
                    end
                end
            end
        end)
    end
    setGlobals()

    local BG = Color3.fromRGB(20,20,22)
    local SURFACE = Color3.fromRGB(36,36,39)
    local WHITE = Color3.fromRGB(247,247,247)
    local DIM = Color3.fromRGB(187,187,187)
    local EDGE = Color3.fromRGB(86,86,88)
    local function corner(obj, radius)
        local c=Instance.new("UICorner")
        c.CornerRadius=UDim.new(0,radius or 5)
        c.Parent=obj
        return obj
    end
    local function button(parent,name,label,x,y,w,h)
        local b=Instance.new("TextButton")
        b.Name=name
        b.Text=label
        b.Font=Enum.Font.GothamSemibold
        b.TextSize=10
        b.TextColor3=WHITE
        b.BackgroundColor3=SURFACE
        b.BorderSizePixel=0
        b.AutoButtonColor=true
        b.Size=UDim2.fromOffset(w,h)
        b.Position=UDim2.fromOffset(x,y)
        b.ZIndex=154
        b.Parent=parent
        return corner(b)
    end
    local function label(parent,name,value,x,y,w,h)
        local t=Instance.new("TextLabel")
        t.Name=name
        t.Text=value
        t.Font=Enum.Font.Gotham
        t.TextSize=10
        t.TextColor3=DIM
        t.TextTruncate=Enum.TextTruncate.AtEnd
        t.TextXAlignment=Enum.TextXAlignment.Left
        t.BackgroundTransparency=1
        t.Size=UDim2.fromOffset(w,h)
        t.Position=UDim2.fromOffset(x,y)
        t.ZIndex=154
        t.Parent=parent
        return t
    end

    -- Use the original ScreenGui and replace only this add-on's old frame.
    local previous = native:FindFirstChild("VoidV3_SelectedUpgrades")
    if previous then previous:Destroy() end
    local overlay=Instance.new("Frame")
    overlay.Name="VoidV3_SelectedUpgrades"
    overlay.Size=UDim2.fromScale(1,1)
    overlay.BackgroundTransparency=1
    overlay.BorderSizePixel=0
    overlay.Active=false
    overlay.ZIndex=150
    overlay.Parent=native
    local launcher=button(overlay,"TargetsLauncher","TARGETS",0,0,81,23)
    launcher.Position=UDim2.new(1,-93,0,38)
    local panel=Instance.new("Frame")
    panel.Name="TargetsPanel"
    panel.AnchorPoint=Vector2.new(1,0)
    panel.Position=UDim2.new(1,-12,0,64)
    panel.Size=UDim2.fromOffset(242,352)
    panel.BackgroundColor3=BG
    panel.BorderSizePixel=0
    panel.Visible=false
    panel.ZIndex=152
    panel.Parent=overlay
    corner(panel,6)
    local outline=Instance.new("UIStroke")
    outline.Color=EDGE
    outline.Thickness=1
    outline.Parent=panel
    local title=label(panel,"PanelTitle","VOID V3  /  UPGRADES",9,6,194,19)
    title.TextColor3=WHITE
    title.Font=Enum.Font.GothamBold
    local exit=button(panel,"CloseTargets","X",212,5,22,21)
    local tabTargets=button(panel,"TabTargets","TARGETS",9,31,108,22)
    local tabTools=button(panel,"TabTools","SETTINGS",121,31,112,22)
    local targetsPage=Instance.new("Frame")
    targetsPage.Name="TargetsContents"
    targetsPage.BackgroundTransparency=1
    targetsPage.Size=UDim2.fromOffset(242,298)
    targetsPage.Position=UDim2.fromOffset(0,54)
    targetsPage.ZIndex=153
    targetsPage.Parent=panel
    local toolsPage=targetsPage:Clone()
    toolsPage:ClearAllChildren()
    toolsPage.Name="ToolsContents"
    toolsPage.Visible=false
    toolsPage.Parent=panel

    -- TARGETS page, fixed compact spacing.
    local search=Instance.new("TextBox")
    search.Name="SmartSearch"
    search.Size=UDim2.fromOffset(224,22)
    search.Position=UDim2.fromOffset(9,5)
    search.PlaceholderText="Search user / display name"
    search.Text=searchText
    search.ClearTextOnFocus=false
    search.Font=Enum.Font.Gotham
    search.TextSize=10
    search.TextColor3=WHITE
    search.PlaceholderColor3=DIM
    search.BackgroundColor3=SURFACE
    search.BorderSizePixel=0
    search.ZIndex=154
    search.Parent=targetsPage
    corner(search)
    local searchStatus=label(targetsPage,"SearchSummary","Search by exact name, prefix or fragment",10,29,224,14)
    local list=Instance.new("ScrollingFrame")
    list.Name="FilteredPlayers"
    list.Position=UDim2.fromOffset(9,45)
    list.Size=UDim2.fromOffset(224,114)
    list.BackgroundColor3=SURFACE
    list.BorderSizePixel=0
    list.ScrollBarThickness=3
    list.AutomaticCanvasSize=Enum.AutomaticSize.Y
    list.CanvasSize=UDim2.new()
    list.ZIndex=154
    list.Parent=targetsPage
    corner(list)
    local stacking=Instance.new("UIListLayout")
    stacking.SortOrder=Enum.SortOrder.LayoutOrder
    stacking.Padding=UDim.new(0,2)
    stacking.Parent=list
    local selectedLabel=label(targetsPage,"Selection","Selected: none",9,162,224,17)
    local protectButton=button(targetsPage,"ToggleProtected","WHITELIST",9,183,110,24)
    local friendButton=button(targetsPage,"ToggleFriend","FRIEND",123,183,110,24)
    local tagButton=button(targetsPage,"ToggleTags","TAGS: ON",9,212,110,24)
    local hpButton=button(targetsPage,"ToggleHealthbars","HP BARS: OFF",123,212,110,24)
    local syncButton=button(targetsPage,"SyncAuraClick","SYNC CLICK: OFF",9,241,224,24)
    local targetStatus=label(targetsPage,"TargetStatus","Local visuals only; sync uses native V3 Aura.",9,271,224,16)

    -- SETTINGS page, no separate GUI.
    label(toolsPage,"BindHeader","KEYBIND MANAGER  /  SELECT FEATURE",9,8,225,15)
    local featureButton=button(toolsPage,"BindFeature","FEATURE: TARGETS panel",9,29,224,23)
    local bindButton=button(toolsPage,"RecordBinding","SET KEY",9,56,110,23)
    local clearBindButton=button(toolsPage,"ClearBinding","CLEAR KEY",123,56,110,23)
    local bindStatus=label(toolsPage,"BindStatus","No key configured.",9,82,224,17)
    label(toolsPage,"ScaleHeader","ORIGINAL V3 GUI SCALE",9,107,224,15)
    local minus=button(toolsPage,"ScaleMinus","−",9,126,42,24)
    local scaleLabel=label(toolsPage,"ScaleValue","100%",61,127,68,23)
    scaleLabel.TextXAlignment=Enum.TextXAlignment.Center
    scaleLabel.TextSize=12
    scaleLabel.TextColor3=WHITE
    local plus=button(toolsPage,"ScalePlus","+",139,126,42,24)
    local reset=button(toolsPage,"ScaleReset","RESET",185,126,48,24)
    local scaleStatus=label(toolsPage,"ScaleStatus","Scales existing V3 window; add-on stays readable.",9,155,224,16)
    label(toolsPage,"PerformanceHeader","PERFORMANCE MONITOR",9,181,224,16)
    local perfText=label(toolsPage,"PerfLine","FPS: --  |  Memory: --",9,203,224,17)
    local perfDetails=label(toolsPage,"PerfDetails","Players: --  |  Tags: --  |  HP: --",9,224,224,17)
    local perfToggle=button(toolsPage,"TogglePerf","MONITOR: ON",9,248,224,24)
    local settingsStatus=label(toolsPage,"SettingsStatus","Reserved keys: Left Ctrl, V, E, K, Escape.",9,277,224,16)

    local function switchTab(name)
        activeTab=name
        targetsPage.Visible=name=="TARGETS"
        toolsPage.Visible=name=="SETTINGS"
        tabTargets.BackgroundColor3=activeTab=="TARGETS" and EDGE or SURFACE
        tabTools.BackgroundColor3=activeTab=="SETTINGS" and EDGE or SURFACE
    end
    local function setPanel(open)
        panelOpen=open and true or false
        panel.Visible=panelOpen
    end
    connect(launcher.Activated,function() setPanel(not panelOpen) end)
    connect(exit.Activated,function() setPanel(false) end)
    connect(tabTargets.Activated,function() switchTab("TARGETS") end)
    connect(tabTools.Activated,function() switchTab("SETTINGS") end)
    switchTab("TARGETS")

    local function findNativeWindow()
        local best, bestScore=nil,0
        for _,obj in ipairs(native:GetChildren()) do
            if obj:IsA("GuiObject") and obj~=overlay and obj.Visible then
                local count=0
                for _,child in ipairs(obj:GetDescendants()) do
                    if child:IsA("TextButton") and child~=launcher then count=count+1 end
                end
                if count>bestScore and count>=5 then best,bestScore=obj,count end
            end
        end
        return best
    end
    local function applyScale()
        if not nativeScaled or not nativeScaled.Parent then
            nativeScaled=findNativeWindow()
            if not nativeScaled then
                scaleStatus.Text="Original V3 window not found; size unchanged."
                return
            end
            nativeScaleObj=nativeScaled:FindFirstChildOfClass("UIScale")
            if nativeScaleObj then
                nativeScaleOriginal=nativeScaleObj.Scale
                createdNativeScale=false
            else
                nativeScaleObj=Instance.new("UIScale")
                nativeScaleObj.Name="VoidV3_OptionalScale"
                nativeScaleObj.Parent=nativeScaled
                nativeScaleOriginal=1
                createdNativeScale=true
            end
        end
        if nativeScaleObj and nativeScaleObj.Parent then
            nativeScaleObj.Scale=nativeScaleOriginal*guiScale
        end
        scaleLabel.Text=tostring(math.floor(guiScale*100+0.5)).."%"
        scaleStatus.Text="Original V3 window only; scale 80–120%."
    end
    connect(minus.Activated,function()
        guiScale=math.clamp(math.floor((guiScale-0.049)*20+0.5)/20,0.80,1.20)
        applyScale()
        save()
    end)
    connect(plus.Activated,function()
        guiScale=math.clamp(math.floor((guiScale+0.051)*20+0.5)/20,0.80,1.20)
        applyScale()
        save()
    end)
    connect(reset.Activated,function()
        guiScale=1
        applyScale()
        save()
    end)
    applyScale()

    local function distanceFromMe(p)
        local c=player.Character
        local myRoot=c and c:FindFirstChild("HumanoidRootPart")
        local other=p.Character
        local hisRoot=other and other:FindFirstChild("HumanoidRootPart")
        if not myRoot or not hisRoot then return math.huge end
        return (myRoot.Position-hisRoot.Position).Magnitude
    end
    local function scoreName(p,term)
        if term=="" then return 1 end
        local q=term:lower():gsub("%s+","")
        local uname=p.Name:lower():gsub("%s+","")
        local dname=p.DisplayName:lower():gsub("%s+","")
        if uname==q then return 5 end
        if dname==q then return 4 end
        if uname:sub(1,#q)==q then return 3 end
        if dname:sub(1,#q)==q then return 2 end
        if uname:find(q,1,true) or dname:find(q,1,true) then return 1 end
        return 0
    end
    local function renderStatus()
        local p=selected()
        selectedLabel.Text=p and ("Selected: "..p.Name) or "Selected: none"
        protectButton.Text=p and (protected(p) and "UNWHITELIST" or "WHITELIST") or "WHITELIST"
        friendButton.Text=p and (friend(p) and "REMOVE FRIEND" or "ADD FRIEND") or "FRIEND"
        tagButton.Text=showTags and "TAGS: ON" or "TAGS: OFF"
        hpButton.Text=showHealthbars and "HP BARS: ON" or "HP BARS: OFF"
        syncButton.Text=syncClicks and "SYNC CLICK: ON" or "SYNC CLICK: OFF"
    end
    local renderRows
    renderRows=function()
        clear(rows)
        for _,node in ipairs(list:GetChildren()) do
            if node:IsA("TextButton") then node:Destroy() end
        end
        local candidates={}
        for _,p in ipairs(Players:GetPlayers()) do
            if p~=player then
                local rank=scoreName(p,searchText)
                if rank>0 then
                    table.insert(candidates,{p=p,rank=rank,dist=distanceFromMe(p)})
                end
            end
        end
        table.sort(candidates,function(a,b)
            if a.rank~=b.rank then return a.rank>b.rank end
            if a.dist~=b.dist then return a.dist<b.dist end
            return a.p.Name:lower()<b.p.Name:lower()
        end)
        searchStatus.Text=#candidates==0 and "No players matched." or
            (tostring(#candidates).." matches • exact name first, nearest on ties")
        for i,entry in ipairs(candidates) do
            local p=entry.p
            local active=targetId==p.UserId
            local safe=protected(p)
            local text=(active and "› " or "")..(safe and "✓ " or "")..p.Name
            if p.DisplayName~=p.Name then text=text.." ("..p.DisplayName..")" end
            local row=button(list,"User_"..tostring(p.UserId),text,2,0,215,22)
            row.Size=UDim2.new(1,-7,0,22)
            row.LayoutOrder=i
            row.TextXAlignment=Enum.TextXAlignment.Left
            row.TextSize=10
            row.ZIndex=156
            if active then row.BackgroundColor3=EDGE end
            connect(row.Activated,function()
                if not alive then return end
                targetId,targetName=p.UserId,p.Name
                save()
                renderRows()
            end,rows)
        end
        renderStatus()
    end
    connect(search:GetPropertyChangedSignal("Text"),function()
        searchText=search.Text
        renderRows()
    end)

    local function removeVisual(p)
        local tag=playerTags[p]
        if tag then pcall(function() tag:Destroy() end) end
        playerTags[p]=nil
        local bar=playerBars[p]
        if bar then pcall(function() bar:Destroy() end) end
        playerBars[p]=nil
    end
    local function refreshVisual(p)
        if not alive or not p or p==player then return end
        local ch=p.Character
        local h=ch and ch:FindFirstChildOfClass("Humanoid")
        local head=ch and ch:FindFirstChild("Head")
        if not h or not head or h.Health<=0 or distanceFromMe(p)>130 then
            removeVisual(p)
            return
        end
        local tagText=nil
        if showTags then
            if protected(p) then tagText="✓ WHITELIST"
            elseif friend(p) then tagText="FRIEND"
            elseif targetId==p.UserId then tagText="TARGET"
            end
        end
        if tagText then
            local tag=playerTags[p]
            if tag and tag.Adornee~=head then tag:Destroy(); tag=nil; playerTags[p]=nil end
            if not tag then
                tag=Instance.new("BillboardGui")
                tag.Name="VoidV3_OverheadTag_R2"
                tag.Adornee=head
                tag.AlwaysOnTop=true
                tag.StudsOffset=Vector3.new(0,3.2,0)
                tag.Size=UDim2.fromOffset(124,20)
                tag.MaxDistance=130
                tag.Parent=head
                local txt=Instance.new("TextLabel")
                txt.Name="Caption"
                txt.BackgroundColor3=BG
                txt.BackgroundTransparency=0.2
                txt.Size=UDim2.fromScale(1,1)
                txt.TextColor3=WHITE
                txt.TextSize=10
                txt.Font=Enum.Font.GothamSemibold
                txt.Parent=tag
                corner(txt,4)
                playerTags[p]=tag
            end
            local txt=tag:FindFirstChild("Caption")
            if txt and txt.Text~=tagText then txt.Text=tagText end
        elseif playerTags[p] then
            playerTags[p]:Destroy()
            playerTags[p]=nil
        end
        -- Displayed overhead HP is local-only. Skip another script's named HealthbarESP.
        local rp=ch:FindFirstChild("HumanoidRootPart")
        local foreign=rp and rp:FindFirstChild("HealthbarESP")
        if showHealthbars and not foreign then
            local bar=playerBars[p]
            if bar and bar.Adornee~=head then bar:Destroy();bar=nil;playerBars[p]=nil end
            if not bar then
                bar=Instance.new("BillboardGui")
                bar.Name="VoidV3_Healthbar_R2"
                bar.Adornee=head
                bar.AlwaysOnTop=true
                bar.MaxDistance=130
                bar.Size=UDim2.fromOffset(118,30)
                bar.StudsOffset=Vector3.new(0,2.4,0)
                bar.Parent=head
                label(bar,"Health","-- / --",0,0,118,14).TextXAlignment=Enum.TextXAlignment.Center
                local bg=Instance.new("Frame")
                bg.Name="Meter"
                bg.Size=UDim2.fromOffset(118,7)
                bg.Position=UDim2.fromOffset(0,18)
                bg.BackgroundColor3=SURFACE
                bg.BorderSizePixel=0
                bg.Parent=bar
                corner(bg,3)
                local fill=Instance.new("Frame")
                fill.Name="Fill"
                fill.Size=UDim2.fromScale(1,1)
                fill.BackgroundColor3=WHITE
                fill.BorderSizePixel=0
                fill.Parent=bg
                corner(fill,3)
                playerBars[p]=bar
            end
            local count=bar:FindFirstChild("Health")
            local meter=bar:FindFirstChild("Meter")
            local fill=meter and meter:FindFirstChild("Fill")
            if count then
                count.Text=tostring(math.floor(math.max(0,h.Health)+0.5)).." / "..tostring(math.floor(math.max(1,h.MaxHealth)+0.5))
            end
            if fill then fill.Size=UDim2.new(math.clamp(h.Health/math.max(1,h.MaxHealth),0,1),0,1,0) end
        elseif playerBars[p] then
            playerBars[p]:Destroy()
            playerBars[p]=nil
        end
    end
    local function refreshAllVisuals()
        for _,p in ipairs(Players:GetPlayers()) do
            if p~=player then refreshVisual(p) end
        end
    end
    local function track(p)
        if p==player or trackedPlayers[p] then return end
        trackedPlayers[p]=true
        playerConnections[p]={}
        connect(p.CharacterAdded,function()
            task.delay(0.35,function()
                if alive and p.Parent then refreshVisual(p) end
            end)
        end,playerConnections[p])
        connect(p.CharacterRemoving,function() removeVisual(p) end,playerConnections[p])
        refreshVisual(p)
    end
    for _,p in ipairs(Players:GetPlayers()) do track(p) end
    connect(Players.PlayerAdded,function(p)
        track(p)
        if alive then renderRows() end
    end)
    connect(Players.PlayerRemoving,function(p)
        removeVisual(p)
        if playerConnections[p] then clear(playerConnections[p]);playerConnections[p]=nil end
        trackedPlayers[p]=nil
        if targetId==p.UserId then
            targetId=nil
            targetName=""
            save()
        end
        task.defer(function() if alive then renderRows() end end)
    end)
    connect(protectButton.Activated,function()
        local p=selected()
        if not p then return end
        local key=tostring(p.UserId)
        whitelist[key]=not whitelist[key] or nil
        if protected(p) and targetId==p.UserId then syncClicks=false end
        refreshVisual(p)
        save()
        renderRows()
    end)
    connect(friendButton.Activated,function()
        local p=selected()
        if not p then return end
        local key=tostring(p.UserId)
        friends[key]=not friends[key] or nil
        refreshVisual(p)
        save()
        renderRows()
    end)
    connect(tagButton.Activated,function()
        showTags=not showTags
        refreshAllVisuals()
        renderStatus()
        save()
    end)
    connect(hpButton.Activated,function()
        showHealthbars=not showHealthbars
        refreshAllVisuals()
        renderStatus()
        save()
    end)

    -- Existing V3 Aura is the only authority for the optional click synchronizer.
    local function nativeButtonMatches(b,needles)
        if not b:IsA("TextButton") or b:IsDescendantOf(overlay) then return false end
        local t=(b.Name.." "..b.Text):lower():gsub("[_%-%s]+"," ")
        for _,needle in ipairs(needles) do
            if t:find(needle,1,true) then return true end
        end
        return false
    end
    local function readOnOff(b)
        local s=b.Text:lower()
        local on=s:match("%f[%a]on%f[%A]") or s:match("%f[%a]enabled%f[%A]")
        local off=s:match("%f[%a]off%f[%A]") or s:match("%f[%a]disabled%f[%A]")
        if on and not off then return true end
        if off and not on then return false end
        local att=b:GetAttribute("Enabled")
        if type(att)=="boolean" then return att end
        return nil
    end
    local function trackAura(b)
        if not nativeButtonMatches(b,{"kill aura","killaura","pc aura"}) or auraButtons[b]~=nil then return end
        auraButtons[b]=readOnOff(b) or false
        connect(b:GetPropertyChangedSignal("Text"),function()
            local v=readOnOff(b)
            if v~=nil then auraButtons[b]=v end
        end)
        connect(b.Activated,function()
            local before=auraButtons[b]
            task.defer(function()
                if not alive then return end
                local v=readOnOff(b)
                auraButtons[b]=v==nil and not before or v
            end)
        end)
    end
    for _,b in ipairs(native:GetDescendants()) do trackAura(b) end
    connect(native.DescendantAdded,trackAura)
    local function auraEnabled()
        for b,v in pairs(auraButtons) do
            if b.Parent and v==true then return true end
        end
        return false
    end
    local function validTarget(p)
        if not p or p==player or protected(p) or friend(p) then return false end
        local ch=p.Character
        local h=ch and ch:FindFirstChildOfClass("Humanoid")
        return h and h.Health>0 and distanceFromMe(p)<=clickRange
    end
    local function clickTarget()
        local p=selected()
        if p then return validTarget(p) and p or nil end
        local closest,best=nil,clickRange
        for _,x in ipairs(Players:GetPlayers()) do
            if validTarget(x) then
                local d=distanceFromMe(x)
                if d<best then closest,best=x,d end
            end
        end
        return closest
    end
    local function click()
        if type(mouse1click)=="function" then return pcall(mouse1click) end
        local cam=workspace.CurrentCamera
        if not cam then return false end
        local size=cam.ViewportSize
        local x,y=math.floor(size.X/2),math.floor(size.Y/2)
        return pcall(function()
            VirtualInputManager:SendMouseButtonEvent(x,y,0,true,game,0)
            VirtualInputManager:SendMouseButtonEvent(x,y,0,false,game,0)
        end)
    end
    local clickWarned=false
    connect(syncButton.Activated,function()
        syncClicks=not syncClicks
        renderStatus()
    end)

    local function findFeatureButton(needles)
        local candidates={}
        for _,b in ipairs(native:GetDescendants()) do
            if nativeButtonMatches(b,needles) then table.insert(candidates,b) end
        end
        -- Multiple matches are ambiguous; refuse rather than toggle the wrong feature.
        if #candidates==1 then return candidates[1] end
        return nil
    end
    local function bindFeature()
        local b=bindings[selectedFeatureIndex]
        featureButton.Text="FEATURE: "..b.label
        bindButton.Text="SET KEY: "..(keybinds[b.id] or "NONE")
    end
    local function activateFeature(b)
        if b.id=="panel" then setPanel(not panelOpen)
        elseif b.id=="health" then
            showHealthbars=not showHealthbars
            refreshAllVisuals()
            renderStatus()
            save()
        elseif b.id=="sync" then
            syncClicks=not syncClicks
            renderStatus()
        elseif b.match then
            local nativeButton=findFeatureButton(b.match)
            if nativeButton then
                nativeButton:Activate()
            else
                settingsStatus.Text="Native "..b.label.." control missing/ambiguous."
            end
        end
    end
    connect(featureButton.Activated,function()
        selectedFeatureIndex=selectedFeatureIndex%#bindings+1
        awaitingBind=nil
        bindFeature()
        bindStatus.Text="Choose a key for the selected feature."
    end)
    connect(bindButton.Activated,function()
        awaitingBind=bindings[selectedFeatureIndex].id
        bindStatus.Text="Press one key... ESC cancels."
        bindButton.Text="PRESS KEY..."
    end)
    connect(clearBindButton.Activated,function()
        local b=bindings[selectedFeatureIndex]
        keybinds[b.id]=nil
        awaitingBind=nil
        bindStatus.Text="Key cleared for "..b.label.."."
        bindFeature()
        save()
    end)
    connect(UserInputService.InputBegan,function(input,processed)
        if not alive then return end
        local key=input.KeyCode
        local name=key.Name
        if awaitingBind then
            if key==Enum.KeyCode.Escape then
                awaitingBind=nil
                bindStatus.Text="Key assignment cancelled."
                bindFeature()
                return
            end
            if name=="Unknown" then return end
            if reserved[name] then
                bindStatus.Text="Reserved key. Choose another."
                return
            end
            for id,assigned in pairs(keybinds) do
                if assigned==name and id~=awaitingBind then
                    bindStatus.Text="Conflict: "..name.." already assigned."
                    return
                end
            end
            local id=awaitingBind
            keybinds[id]=name
            awaitingBind=nil
            bindStatus.Text="Saved: "..name
            bindFeature()
            save()
            return
        end
        if processed or UserInputService:GetFocusedTextBox() then return end
        for _,b in ipairs(bindings) do
            if keybinds[b.id]==name then
                activateFeature(b)
                return
            end
        end
    end)
    bindFeature()
    connect(perfToggle.Activated,function()
        perfEnabled=not perfEnabled
        perfToggle.Text=perfEnabled and "MONITOR: ON" or "MONITOR: OFF"
        if not perfEnabled then
            perfText.Text="Performance monitor paused."
            perfDetails.Text=""
        end
    end)

    -- One low-cost frame clock, one throttled visual update, and one bounded click worker.
    connect(RunService.RenderStepped,function(dt)
        if not alive then return end
        fpsFrames=fpsFrames+1
        fpsSeconds=fpsSeconds+dt
        if fpsSeconds>=1 then
            measuredFps=math.floor(fpsFrames/fpsSeconds+0.5)
            fpsSeconds=0
            fpsFrames=0
        end
    end)
    connect(RunService.Heartbeat,function()
        if not alive then return end
        local now=os.clock()
        if now-lastUiUpdate>=0.45 then
            lastUiUpdate=now
            refreshAllVisuals()
            if panel.Visible and activeTab=="TARGETS" then
                if syncClicks then
                    targetStatus.Text=(not auraEnabled() and "Enable native V3 Aura first.")
                        or (not clickTarget() and "No eligible player within 25 studs.")
                        or "Click sync: native Aura + target | 12 CPS cap"
                else
                    targetStatus.Text="Local visuals only; sync OFF by default."
                end
            end
            if perfEnabled and panel.Visible and activeTab=="SETTINGS" then
                local memory="--"
                pcall(function() memory=tostring(math.floor(Stats:GetTotalMemoryUsageMb()+0.5)) end)
                local tags,bars=0,0
                for _ in pairs(playerTags) do tags=tags+1 end
                for _ in pairs(playerBars) do bars=bars+1 end
                perfText.Text="FPS: "..tostring(measuredFps).."  |  Memory: "..memory.." MB"
                perfDetails.Text="Players: "..tostring(#Players:GetPlayers())
                    .."  |  Tags: "..tostring(tags).."  |  HP: "..tostring(bars)
            end
        end
        if not syncClicks or now-lastClick<1/clickRate then return end
        if UserInputService:GetFocusedTextBox() or not auraEnabled() then return end
        local character=player.Character
        local hum=character and character:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health<=0 or not clickTarget() then return end
        lastClick=now
        if not click() and not clickWarned then
            clickWarned=true
            syncClicks=false
            renderStatus()
            warn("[VOID V3 R2] Automated input not supported by this executor")
        end
    end)
    renderRows()
    refreshAllVisuals()

    local function cleanup()
        if not alive then return end
        alive=false
        syncClicks=false
        clear(rows)
        clear(connections)
        for p,listeners in pairs(playerConnections) do
            clear(listeners)
            playerConnections[p]=nil
        end
        for p in pairs(playerTags) do removeVisual(p) end
        for p in pairs(playerBars) do removeVisual(p) end
        if nativeScaleObj and nativeScaleObj.Parent then
            if createdNativeScale then nativeScaleObj:Destroy()
            else nativeScaleObj.Scale=nativeScaleOriginal end
        end
        if overlay.Parent then overlay:Destroy() end
        if env.__VOIDHUB_V3_SELECTED_CLEANUP==cleanup then
            env.__VOIDHUB_V3_SELECTED_CLEANUP=nil
        end
    end
    env.__VOIDHUB_V3_SELECTED_CLEANUP=cleanup
    connect(native.Destroying,cleanup)
    print("[VOID HUB V3 R2] Compact native-panel upgrades installed; 0 extra ScreenGuis")
end
