-- VOID HUB V3: three optional local UI features for a reversible test.
-- Only: smart player search, overhead healthbars, manual friend/target tags.
-- No combat, teleport, remote-event firing, keybinds, extra ScreenGui or startup spam.
do
    local Players = game:GetService("Players")
    local HttpService = game:GetService("HttpService")
    local me = Players.LocalPlayer
    if not me then return end
    local playerGui = me:WaitForChild("PlayerGui", 10)
    local native = playerGui and playerGui:FindFirstChild("VoidHubV1")
    if not native then
        warn("[VOID V3 VISUALS] Original V3 GUI unavailable; nothing changed")
        return
    end

    local env = _G
    pcall(function()
        if type(getgenv) == "function" and type(getgenv()) == "table" then
            env = getgenv()
        end
    end)
    if type(env.__VOIDHUB_V3_SELECTED_CLEANUP) == "function" then
        pcall(env.__VOIDHUB_V3_SELECTED_CLEANUP)
    end
    if type(env.__VOIDHUB_V3_THREE_VISUALS_CLEANUP) == "function" then
        pcall(env.__VOIDHUB_V3_THREE_VISUALS_CLEANUP)
    end
    local prior = native:FindFirstChild("VoidV3_ThreeVisuals_Test")
    if prior then prior:Destroy() end

    local alive = true
    local connections, rowConnections, playerConnections = {}, {}, {}
    local healthConnections, visuals = {}, {}
    local friends = {}
    local selectedId, searchText = nil, ""
    -- Visuals deliberately start OFF each execution so each can be tested separately.
    local tagsEnabled, healthEnabled, panelOpen = false, false, false
    local settingsFile = "VoidHubV3_ThreeVisuals_Test.json"

    local function bind(signal, fn, bucket)
        local connection = signal:Connect(fn)
        table.insert(bucket or connections, connection)
        return connection
    end
    local function disconnectAll(bucket)
        if not bucket then return end
        for _,connection in ipairs(bucket) do
            pcall(function() connection:Disconnect() end)
        end
        table.clear(bucket)
    end
    if type(readfile) == "function" then
        pcall(function()
            local data = HttpService:JSONDecode(readfile(settingsFile))
            if type(data) == "table" and type(data.friends) == "table" then
                for id,value in pairs(data.friends) do
                    if value == true then friends[tostring(id)] = true end
                end
            end
        end)
    end
    local function saveFriends()
        if type(writefile) ~= "function" then return end
        pcall(function()
            writefile(settingsFile, HttpService:JSONEncode({friends=friends}))
        end)
    end

    local BG = Color3.fromRGB(20,20,22)
    local SURFACE = Color3.fromRGB(36,36,39)
    local TEXT = Color3.fromRGB(247,247,247)
    local SUB = Color3.fromRGB(190,190,190)
    local EDGE = Color3.fromRGB(86,86,88)

    local function round(obj,px)
        local c=Instance.new("UICorner")
        c.CornerRadius=UDim.new(0,px or 5)
        c.Parent=obj
    end
    local function addButton(parent,name,caption,x,y,w,h)
        local b=Instance.new("TextButton")
        b.Name=name
        b.Text=caption
        b.Font=Enum.Font.GothamSemibold
        b.TextSize=10
        b.TextColor3=TEXT
        b.BackgroundColor3=SURFACE
        b.BorderSizePixel=0
        b.Size=UDim2.fromOffset(w,h)
        b.Position=UDim2.fromOffset(x,y)
        b.ZIndex=176
        b.Parent=parent
        round(b,5)
        return b
    end
    local function addLabel(parent,name,caption,x,y,w,h)
        local l=Instance.new("TextLabel")
        l.Name=name
        l.Text=caption
        l.Font=Enum.Font.Gotham
        l.TextSize=10
        l.TextColor3=SUB
        l.TextXAlignment=Enum.TextXAlignment.Left
        l.TextTruncate=Enum.TextTruncate.AtEnd
        l.BackgroundTransparency=1
        l.Size=UDim2.fromOffset(w,h)
        l.Position=UDim2.fromOffset(x,y)
        l.ZIndex=176
        l.Parent=parent
        return l
    end

    local overlay=Instance.new("Frame")
    overlay.Name="VoidV3_ThreeVisuals_Test"
    overlay.Size=UDim2.fromScale(1,1)
    overlay.BackgroundTransparency=1
    overlay.BorderSizePixel=0
    overlay.Active=false
    overlay.Parent=native
    local launcher=addButton(overlay,"OpenTargets","TARGETS",0,0,80,23)
    launcher.Position=UDim2.new(1,-92,0,38)
    local panel=Instance.new("Frame")
    panel.Name="TargetsPanel"
    panel.AnchorPoint=Vector2.new(1,0)
    panel.Position=UDim2.new(1,-12,0,64)
    panel.Size=UDim2.fromOffset(242,292)
    panel.BackgroundColor3=BG
    panel.BorderSizePixel=0
    panel.ZIndex=174
    panel.Visible=false
    panel.Parent=overlay
    round(panel,6)
    local outline=Instance.new("UIStroke")
    outline.Color=EDGE
    outline.Thickness=1
    outline.Parent=panel
    local header=addLabel(panel,"Title","VOID V3 / TARGETS + TAGS",9,7,196,16)
    header.Font=Enum.Font.GothamBold
    header.TextColor3=TEXT
    local close=addButton(panel,"Close","X",212,5,22,21)
    local search=Instance.new("TextBox")
    search.Name="SmartTargetSearch"
    search.Position=UDim2.fromOffset(9,33)
    search.Size=UDim2.fromOffset(224,25)
    search.PlaceholderText="Search username or display name"
    search.Text=""
    search.ClearTextOnFocus=false
    search.Font=Enum.Font.Gotham
    search.TextSize=11
    search.TextColor3=TEXT
    search.PlaceholderColor3=SUB
    search.BackgroundColor3=SURFACE
    search.BorderSizePixel=0
    search.ZIndex=176
    search.Parent=panel
    round(search,5)
    local summary=addLabel(panel,"Summary","Search players (exact match first)",9,61,224,15)
    local roster=Instance.new("ScrollingFrame")
    roster.Name="PlayerResults"
    roster.Position=UDim2.fromOffset(9,79)
    roster.Size=UDim2.fromOffset(224,99)
    roster.ScrollBarThickness=3
    roster.BackgroundColor3=SURFACE
    roster.BorderSizePixel=0
    roster.AutomaticCanvasSize=Enum.AutomaticSize.Y
    roster.CanvasSize=UDim2.new()
    roster.ZIndex=175
    roster.Parent=panel
    round(roster,5)
    local layout=Instance.new("UIListLayout")
    layout.SortOrder=Enum.SortOrder.LayoutOrder
    layout.Padding=UDim.new(0,2)
    layout.Parent=roster

    local selection=addLabel(panel,"Selected","Selected: nobody",9,181,224,17)
    local friendToggle=addButton(panel,"FriendTag","TAG AS FRIEND",9,201,224,24)
    local tagsToggle=addButton(panel,"TagsToggle","TAGS: OFF",9,230,110,24)
    local hpToggle=addButton(panel,"HealthToggle","HP BARS: OFF",123,230,110,24)
    local status=addLabel(panel,"Status","Local visuals only. No combat changes.",9,263,224,16)

    local function selectedPlayer()
        if not selectedId then return nil end
        return Players:GetPlayerByUserId(selectedId)
    end
    local function isFriend(p)
        return friends[tostring(p.UserId)] == true
    end
    local function clearVisual(p)
        local v=visuals[p]
        if not v then return end
        if v.tag then pcall(function() v.tag:Destroy() end) end
        if v.bar then pcall(function() v.bar:Destroy() end) end
        visuals[p]=nil
    end
    local function refreshVisual(p)
        if not alive or p==me then return end
        local character=p.Character
        local head=character and character:FindFirstChild("Head")
        local human=character and character:FindFirstChildOfClass("Humanoid")
        if not head or not human or human.Health<=0 then
            clearVisual(p)
            return
        end
        local v=visuals[p] or {}
        visuals[p]=v
        local caption=nil
        if tagsEnabled then
            if selectedId==p.UserId then
                caption=isFriend(p) and "TARGET / FRIEND" or "TARGET"
            elseif isFriend(p) then
                caption="FRIEND"
            end
        end
        if v.tag and v.tag.Adornee~=head then v.tag:Destroy();v.tag=nil end
        if not caption and v.tag then v.tag:Destroy();v.tag=nil end
        if caption and not v.tag then
            local tag=Instance.new("BillboardGui")
            tag.Name="VoidV3_ThreeVisualsTag"
            tag.Size=UDim2.fromOffset(124,20)
            tag.StudsOffset=Vector3.new(0,3.25,0)
            tag.Adornee=head
            tag.AlwaysOnTop=true
            tag.MaxDistance=130
            tag.Parent=head
            local text=Instance.new("TextLabel")
            text.Name="Caption"
            text.Size=UDim2.fromScale(1,1)
            text.BackgroundColor3=BG
            text.BackgroundTransparency=0.2
            text.BorderSizePixel=0
            text.Font=Enum.Font.GothamSemibold
            text.TextSize=10
            text.TextColor3=TEXT
            text.Parent=tag
            round(text,4)
            v.tag=tag
        end
        if caption and v.tag then
            local captionLabel=v.tag:FindFirstChild("Caption")
            if captionLabel then captionLabel.Text=caption end
        end
        if v.bar and v.bar.Adornee~=head then v.bar:Destroy();v.bar=nil end
        if not healthEnabled and v.bar then v.bar:Destroy();v.bar=nil end
        if healthEnabled and not v.bar then
            local bar=Instance.new("BillboardGui")
            bar.Name="VoidV3_ThreeVisualsHealth"
            bar.Size=UDim2.fromOffset(118,29)
            bar.StudsOffset=Vector3.new(0,2.45,0)
            bar.Adornee=head
            bar.AlwaysOnTop=true
            bar.MaxDistance=130
            bar.Parent=head
            local amount=addLabel(bar,"Amount","",0,0,118,14)
            amount.TextXAlignment=Enum.TextXAlignment.Center
            local bg=Instance.new("Frame")
            bg.Name="Meter"
            bg.Size=UDim2.fromOffset(118,7)
            bg.Position=UDim2.fromOffset(0,18)
            bg.BackgroundColor3=SURFACE
            bg.BorderSizePixel=0
            bg.Parent=bar
            round(bg,3)
            local fill=Instance.new("Frame")
            fill.Name="Fill"
            fill.Size=UDim2.fromScale(1,1)
            fill.BackgroundColor3=TEXT
            fill.BorderSizePixel=0
            fill.Parent=bg
            round(fill,3)
            v.bar=bar
        end
        if v.bar then
            local amount=v.bar:FindFirstChild("Amount")
            local meter=v.bar:FindFirstChild("Meter")
            local fill=meter and meter:FindFirstChild("Fill")
            if amount then
                amount.Text=tostring(math.floor(human.Health+0.5)).." / "..tostring(math.floor(human.MaxHealth+0.5))
            end
            if fill then
                fill.Size=UDim2.new(math.clamp(human.Health/math.max(1,human.MaxHealth),0,1),0,1,0)
            end
        end
    end
    local function refreshAll()
        for _,p in ipairs(Players:GetPlayers()) do
            if p~=me then refreshVisual(p) end
        end
    end
    local function score(p,term)
        if term=="" then return 1 end
        local q=term:lower():gsub("%s+","")
        local name=p.Name:lower():gsub("%s+","")
        local display=p.DisplayName:lower():gsub("%s+","")
        if name==q then return 5 end
        if display==q then return 4 end
        if name:sub(1,#q)==q then return 3 end
        if display:sub(1,#q)==q then return 2 end
        if name:find(q,1,true) or display:find(q,1,true) then return 1 end
        return 0
    end
    local function distance(p)
        local myRoot=me.Character and me.Character:FindFirstChild("HumanoidRootPart")
        local otherRoot=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
        if not myRoot or not otherRoot then return math.huge end
        return (myRoot.Position-otherRoot.Position).Magnitude
    end
    local function renderStatus()
        local target=selectedPlayer()
        selection.Text=target and ("Selected: "..target.Name) or "Selected: nobody"
        friendToggle.Text=target and (isFriend(target) and "REMOVE FRIEND TAG" or "TAG AS FRIEND") or "TAG AS FRIEND"
        tagsToggle.Text=tagsEnabled and "TAGS: ON" or "TAGS: OFF"
        hpToggle.Text=healthEnabled and "HP BARS: ON" or "HP BARS: OFF"
    end
    local renderRows
    renderRows=function()
        if not alive then return end
        disconnectAll(rowConnections)
        for _,obj in ipairs(roster:GetChildren()) do
            if obj:IsA("TextButton") then obj:Destroy() end
        end
        local choices={}
        for _,p in ipairs(Players:GetPlayers()) do
            if p~=me then
                local rank=score(p,searchText)
                if rank>0 then
                    table.insert(choices,{p=p,rank=rank,dist=distance(p)})
                end
            end
        end
        table.sort(choices,function(a,b)
            if a.rank~=b.rank then return a.rank>b.rank end
            if a.dist~=b.dist then return a.dist<b.dist end
            return a.p.Name:lower()<b.p.Name:lower()
        end)
        summary.Text=(#choices==0) and "No players matched" or (tostring(#choices).." players matched")
        for i,entry in ipairs(choices) do
            local p=entry.p
            local name=(selectedId==p.UserId and "> " or "")..p.Name
            if p.DisplayName~=p.Name then name=name.." ("..p.DisplayName..")" end
            local b=addButton(roster,"P"..p.UserId,name,2,0,214,22)
            b.Size=UDim2.new(1,-7,0,22)
            b.LayoutOrder=i
            b.TextXAlignment=Enum.TextXAlignment.Left
            b.ZIndex=177
            if selectedId==p.UserId then b.BackgroundColor3=EDGE end
            bind(b.Activated,function()
                selectedId=p.UserId
                refreshAll()
                renderRows()
            end,rowConnections)
        end
        renderStatus()
    end
    local function track(p)
        if p==me or playerConnections[p] then return end
        local bucket={}
        playerConnections[p]=bucket
        local function attach(character)
            disconnectAll(healthConnections[p])
            local hum=character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid",5)
            character:WaitForChild("Head",5)
            if not alive or p.Character~=character then return end
            if hum then
                local healthBucket={}
                healthConnections[p]=healthBucket
                bind(hum.HealthChanged,function() refreshVisual(p) end,healthBucket)
                bind(hum:GetPropertyChangedSignal("MaxHealth"),function() refreshVisual(p) end,healthBucket)
            end
            refreshVisual(p)
        end
        bind(p.CharacterAdded,function(ch) task.defer(attach,ch) end,bucket)
        bind(p.CharacterRemoving,function()
            disconnectAll(healthConnections[p])
            clearVisual(p)
        end,bucket)
        if p.Character then task.defer(attach,p.Character) end
    end
    for _,p in ipairs(Players:GetPlayers()) do track(p) end
    bind(Players.PlayerAdded,function(p)
        track(p)
        renderRows()
    end)
    bind(Players.PlayerRemoving,function(p)
        clearVisual(p)
        disconnectAll(healthConnections[p])
        disconnectAll(playerConnections[p])
        healthConnections[p],playerConnections[p]=nil,nil
        if selectedId==p.UserId then selectedId=nil end
        task.defer(renderRows)
    end)
    bind(search:GetPropertyChangedSignal("Text"),function()
        searchText=search.Text
        renderRows()
    end)
    bind(launcher.Activated,function()
        panelOpen=not panelOpen
        panel.Visible=panelOpen
    end)
    bind(close.Activated,function()
        panelOpen=false
        panel.Visible=false
    end)
    bind(friendToggle.Activated,function()
        local p=selectedPlayer()
        if not p then return end
        local key=tostring(p.UserId)
        friends[key]=not friends[key] or nil
        saveFriends()
        refreshVisual(p)
        renderRows()
    end)
    bind(tagsToggle.Activated,function()
        tagsEnabled=not tagsEnabled
        refreshAll()
        renderStatus()
    end)
    bind(hpToggle.Activated,function()
        healthEnabled=not healthEnabled
        refreshAll()
        renderStatus()
    end)

    local function cleanup()
        if not alive then return end
        alive=false
        disconnectAll(rowConnections)
        disconnectAll(connections)
        for _,bucket in pairs(playerConnections) do disconnectAll(bucket) end
        for _,bucket in pairs(healthConnections) do disconnectAll(bucket) end
        for p in pairs(visuals) do clearVisual(p) end
        if overlay and overlay.Parent then overlay:Destroy() end
        if env.__VOIDHUB_V3_THREE_VISUALS_CLEANUP==cleanup then
            env.__VOIDHUB_V3_THREE_VISUALS_CLEANUP=nil
        end
    end
    env.__VOIDHUB_V3_THREE_VISUALS_CLEANUP=cleanup
    bind(native.Destroying,cleanup)
    renderRows()
    print("[VOID V3 VISUALS] Search, manual friend/target tags and HP toggles loaded; all gameplay features unchanged")
end