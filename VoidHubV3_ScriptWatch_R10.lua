-- VoidHub V3 ScriptWatch R14 - bottom of Monitor, race-safe update, visible version, compatible R10 URL.
-- Uses the actual native GUI layout (Monitor is the Abuse page internally).
local env=_G
pcall(function()
    if type(getgenv)=="function" and type(getgenv())=="table" then env=getgenv() end
end)
-- R9: standalone Script Watch section, attached to the REAL native V3 Monitor tab.
-- Runs independently of the optional ECLIPSE UX add-on and accepts renamed GUIs.
local function _voidHubScriptWatchR10()
    if env.__VOIDHUB_V3_WATCH_R14_ACTIVE and env.__VOIDHUB_V3_WATCH_R10_ACTIVE then
        print("[VOID HUB V3 WATCH R14] Already installed")
        return
    end
    local Players=game:GetService("Players")
    local RunService=game:GetService("RunService")
    local localPlayer=Players.LocalPlayer
    if not localPlayer then return end
    local scope=env
    if type(scope.__VOIDHUB_V3_WATCH_R9_CLEANUP)=="function" then
        pcall(scope.__VOIDHUB_V3_WATCH_R9_CLEANUP)
    end
    scope.__VOIDHUB_V3_WATCH_R10_ACTIVE=true
    scope.__VOIDHUB_V3_WATCH_R14_ACTIVE=true
    -- Keep legacy R11 marker to block cached legacy installers until core R14 loads.
    scope.__VOIDHUB_V3_WATCH_BUILD="R11"
    scope.__VOIDHUB_V3_WATCH_R9_ACTIVE=true
    print("[VOID HUB V3 WATCH R10] Scanner initializing; locating native Abuse/Monitor page")
    local alive=true
    local mountedGui, mountedMain, mountedContent, mountedPage, mountedTab
    local nativeTabs={}
    local shifted,originalCanvas,nativeMonitor = {},nil,nil
    local connections={}
    local records={}
    local nativeHighlights={}
    local clearNativeHighlights=function() end
    local scannerOn=true
    local combatOn=true
    local lastSample=0
    local lastDraw=0
    local statusGui
    local statusLabel
    local function showDiagnostic(message)
        local pg=localPlayer:FindFirstChildOfClass("PlayerGui")
        if not pg then return end
        if not statusGui or not statusGui.Parent then
            local old=pg:FindFirstChild("V3ScriptWatchR10Status")
            if old then old:Destroy() end
            statusGui=Instance.new("ScreenGui")
            statusGui.Name="V3ScriptWatchR10Status"
            statusGui.ResetOnSpawn=false
            statusGui.IgnoreGuiInset=true
            statusGui.DisplayOrder=1001
            statusGui.Parent=pg
            local panel=Instance.new("Frame")
            panel.AnchorPoint=Vector2.new(1,1)
            panel.Position=UDim2.new(1,-12,1,-14)
            panel.Size=UDim2.fromOffset(365,36)
            panel.BackgroundColor3=Color3.fromRGB(16,27,44)
            panel.BorderSizePixel=0
            panel.Parent=statusGui
            local corner=Instance.new("UICorner")
            corner.CornerRadius=UDim.new(0,8)
            corner.Parent=panel
            statusLabel=Instance.new("TextLabel")
            statusLabel.BackgroundTransparency=1
            statusLabel.Position=UDim2.fromOffset(8,0)
            statusLabel.Size=UDim2.new(1,-14,1,0)
            statusLabel.Font=Enum.Font.GothamBold
            statusLabel.TextSize=11
            statusLabel.TextColor3=Color3.fromRGB(210,231,255)
            statusLabel.TextXAlignment=Enum.TextXAlignment.Left
            statusLabel.Parent=panel
        end
        if statusLabel then statusLabel.Text=message end
    end
    showDiagnostic("SCRIPT WATCH R14 LOADED  |  Locating native V3 GUI")
    local function bind(signal,fn)
        local ok,con=pcall(function() return signal:Connect(fn) end)
        if ok and con then connections[#connections+1]=con end
        return con
    end
    local function cleanup()
        alive=false
        for _,con in ipairs(connections) do pcall(function() con:Disconnect() end) end
        for _,rec in pairs(records) do
            if rec.animConnection then pcall(function() rec.animConnection:Disconnect() end) end
        end
        clearNativeHighlights()
        if nativeLayout and nativeLayout.Parent and originalSortOrder then
            pcall(function() nativeLayout.SortOrder=originalSortOrder end)
        end
        for node,order in pairs(nativeLayoutOrders) do
            if node and node.Parent then pcall(function() node.LayoutOrder=order end) end
        end
        for node,oldPos in pairs(shifted) do
            if node and node.Parent then pcall(function() node.Position=oldPos end) end
        end
        if nativeMonitor and nativeMonitor.Parent and originalCanvas then
            pcall(function() nativeMonitor.CanvasSize=originalCanvas end)
        end
        if mountedTab and mountedTab.Parent then mountedTab:Destroy() end
        if mountedPage and mountedPage.Parent then mountedPage:Destroy() end
        scope.__VOIDHUB_V3_WATCH_R9_ACTIVE=nil
        scope.__VOIDHUB_V3_WATCH_R10_ACTIVE=nil
        scope.__VOIDHUB_V3_WATCH_R14_ACTIVE=nil
        scope.__VOIDHUB_V3_WATCH_BUILD=nil
        if statusGui and statusGui.Parent then statusGui:Destroy() end
    end
    scope.__VOIDHUB_V3_WATCH_R9_CLEANUP=cleanup
    local function accent(gui)
        local c=gui:GetAttribute("V188ThemeAccent")
        return typeof(c)=="Color3" and c or Color3.fromRGB(105,180,255)
    end
    local function rounded(obj,r)
        local c=Instance.new("UICorner")
        c.CornerRadius=UDim.new(0,r or 9)
        c.Parent=obj
    end
    local function text(parent,caption,size,weight)
        local t=Instance.new("TextLabel")
        t.BackgroundTransparency=1
        t.Font=weight and Enum.Font.GothamBold or Enum.Font.Gotham
        t.Text=caption
        t.TextSize=size or 12
        t.TextColor3=Color3.fromRGB(225,237,252)
        t.TextXAlignment=Enum.TextXAlignment.Left
        t.TextYAlignment=Enum.TextYAlignment.Center
        t.TextTruncate=Enum.TextTruncate.AtEnd
        t.Parent=parent
        return t
    end
    local function norm(s)
        return string.upper(tostring(s or "")):gsub("[^%w]","")
    end
    local function tabText(node)
        local direct=norm(node.Text)
        if direct~="" then return direct end
        for _,child in ipairs(node:GetDescendants()) do
            if child:IsA("TextLabel") then
                local n=norm(child.Text)
                if n~="" then return n end
            end
        end
        return ""
    end
    local knownTabs={DEFENSE=true,ATTACK=true,PVPTOOLS=true,MOVEMENT=true,
        VISUAL=true,VISUALS=true,MONITOR=true}
    local function locateGui()
        local bestGui,bestMain,bestContent,bestMonitor,bestTab,bestScore
        bestScore=-1
        local roots={}
        local pg=localPlayer:FindFirstChildOfClass("PlayerGui")
        if pg then roots[#roots+1]=pg end
        pcall(function() roots[#roots+1]=game:GetService("CoreGui") end)
        pcall(function()
            if type(gethui)=="function" then
                local hui=gethui()
                if hui then roots[#roots+1]=hui end
            end
        end)
        for _,root in ipairs(roots) do
            local screens={}
            if root:IsA("ScreenGui") then screens[#screens+1]=root end
            for _,n in ipairs(root:GetChildren()) do
                if n:IsA("ScreenGui") then screens[#screens+1]=n
                else
                    for _,nested in ipairs(n:GetChildren()) do
                        if nested:IsA("ScreenGui") then screens[#screens+1]=nested end
                    end
                end
            end
            for _,gui in ipairs(screens) do
                -- Structural detection: the GUI can be renamed VoidHonored, etc.
                local main=gui:FindFirstChild("Main",true)
                local content=main and main:FindFirstChild("Content",true)
                -- The visible MONITOR tab owns the internal Abuse page in V3.
                local monitor=content and (content:FindFirstChild("Abuse",true)
                    or content:FindFirstChild("Monitor",true))
                if main and content and monitor and monitor:IsA("ScrollingFrame") then
                    local mtab
                    for _,item in ipairs(main:GetDescendants()) do
                        if item:IsA("TextButton") and tabText(item)=="MONITOR" then
                            mtab=item
                            break
                        end
                    end
                    if mtab then
                        local score=(gui.Enabled and 30 or 0)
                            +(main.Visible and 20 or 0)
                        if mtab.Visible then score=score+5 end
                        if score>bestScore then
                            bestScore=score
                            bestGui,bestMain,bestContent,bestMonitor,bestTab=
                                gui,main,content,monitor,mtab
                        end
                    end
                end
            end
        end
        return bestGui,bestMain,bestContent,bestMonitor,bestTab
    end
    local function button(parent,caption)
        local b=Instance.new("TextButton")
        b.Font=Enum.Font.GothamBold
        b.Text=caption
        b.TextSize=11
        b.AutoButtonColor=true
        b.BackgroundColor3=Color3.fromRGB(33,46,67)
        b.TextColor3=Color3.fromRGB(228,240,255)
        b.BorderSizePixel=0
        b.Parent=parent
        rounded(b,8)
        return b
    end
    local function addRecord(p)
        local rec=records[p]
        if not rec then
            rec={score=0,reason="No suspicious pattern",lastFlag=0,
                pos=nil,when=0,speedStreak=0,airStreak=0,
                attacks={},blocks={},animator=nil,animConnection=nil,lastEvent=0}
            records[p]=rec
        end
        return rec
    end
    local function flag(rec,why,score,now)
        if now-rec.lastFlag<3 then return end
        rec.score=math.min(100,rec.score+score)
        rec.reason=why
        rec.lastFlag=now
    end
    local function prune(t,now,window)
        while #t>0 and t[1]<now-window do table.remove(t,1) end
        return #t
    end
    local function sample()
        if not scannerOn then return end
        local now=os.clock()
        for _,p in ipairs(Players:GetPlayers()) do
            if p~=localPlayer then
                local rec=addRecord(p)
                local char=p.Character
                local root=char and char:FindFirstChild("HumanoidRootPart")
                local hum=char and char:FindFirstChildOfClass("Humanoid")
                if root and hum and hum.Health>0 then
                    local pos=root.Position
                    local dt=now-rec.when
                    if rec.pos and dt>0.12 and dt<1.3 then
                        local delta=pos-rec.pos
                        local speed=Vector3.new(delta.X,0,delta.Z).Magnitude/dt
                        -- Ignore teleports / admin commands: look for sustained speed.
                        if speed>75 and speed<400 and not hum.Sit then
                            rec.speedStreak=rec.speedStreak+dt
                            if rec.speedStreak>1.1 then
                                flag(rec,"Sustained speed pattern",24,now)
                                rec.speedStreak=0
                            end
                        else
                            rec.speedStreak=math.max(0,rec.speedStreak-dt*2)
                        end
                        local air=hum.FloorMaterial==Enum.Material.Air
                        if air and math.abs(delta.Y)<1.5 and speed>18 then
                            rec.airStreak=rec.airStreak+dt
                            if rec.airStreak>3 then
                                flag(rec,"Possible flight / hover",22,now)
                                rec.airStreak=0
                            end
                        else
                            rec.airStreak=0
                        end
                    end
                    rec.pos=pos;rec.when=now
                    if combatOn then
                        local animator=hum:FindFirstChildOfClass("Animator")
                        if animator and rec.animator~=animator then
                            if rec.animConnection then
                                pcall(function() rec.animConnection:Disconnect() end)
                            end
                            rec.animator=animator
                            rec.animConnection=bind(animator.AnimationPlayed,function(track)
                                if not alive or not combatOn or not scannerOn then return end
                                local labelText=""
                                pcall(function()
                                    labelText=tostring(track.Name).." "..
                                        tostring(track.Animation and track.Animation.Name or "")
                                end)
                                labelText=labelText:lower()
                                local t=os.clock()
                                if labelText:find("block",1,true)
                                    or labelText:find("parry",1,true)
                                    or labelText:find("guard",1,true) then
                                    table.insert(rec.blocks,t)
                                    if prune(rec.blocks,t,2)>=10 then
                                        flag(rec,"Repeated rapid blocks",26,t)
                                        rec.blocks={}
                                    end
                                elseif labelText:find("punch",1,true)
                                    or labelText:find("attack",1,true)
                                    or labelText:find("swing",1,true)
                                    or labelText:find("kick",1,true)
                                    or labelText:find("slash",1,true) then
                                    table.insert(rec.attacks,t)
                                    if prune(rec.attacks,t,2)>=14 then
                                        flag(rec,"Rapid repeated attacks",26,t)
                                        rec.attacks={}
                                    end
                                end
                            end)
                        end
                    end
                    rec.score=math.max(0,rec.score-0.06)
                else
                    rec.pos=nil;rec.when=now;rec.speedStreak=0;rec.airStreak=0
                end
            end
        end
        for p,rec in pairs(records) do
            if p.Parent~=Players then
                if rec.animConnection then pcall(function() rec.animConnection:Disconnect() end) end
                records[p]=nil
            end
        end
    end
    -- R11: embed a compact native section inside MONITOR. Do not add a top tab.
    local list,scanButton,combatButton,status,heading,subtitle,foot
    local trackedValue,reviewValue,modeValue,section,sectionStroke
    local rows={}
    local WATCH_HEIGHT=239
    local WATCH_GAP=16
    local nativeLayout,originalSortOrder
    local nativeLayoutOrders={}
    local function repositionWatch() end
    shifted={}
    originalCanvas=nil
    nativeMonitor=nil
    local function makeCardLabel(parent,label,size,isBold)
        local obj=text(parent,label,size,isBold)
        obj.TextTruncate=Enum.TextTruncate.AtEnd
        return obj
    end
    local function setAccent()
        if not (section and section.Parent and mountedGui) then return end
        local a=accent(mountedGui)
        if sectionStroke then sectionStroke.Color=a end
    end
    local function newResultRow(i)
        local holder=Instance.new("Frame")
        holder.Name="WatchPlayer"..i
        holder.BackgroundColor3=Color3.fromRGB(22,33,50)
        holder.BorderSizePixel=0
        holder.Size=UDim2.new(1,-9,0,45)
        holder.Position=UDim2.fromOffset(4,4+(i-1)*49)
        holder.Parent=list
        rounded(holder,6)
        local name=makeCardLabel(holder,"",11,true)
        name.Position=UDim2.fromOffset(9,3)
        name.Size=UDim2.new(1,-175,0,19)
        local level=makeCardLabel(holder,"NO SIGNAL",9,true)
        level.Position=UDim2.new(1,-146,0,4)
        level.Size=UDim2.fromOffset(94,16)
        level.TextXAlignment=Enum.TextXAlignment.Right
        local score=makeCardLabel(holder,"0/100",9,true)
        score.Position=UDim2.new(1,-49,0,4)
        score.Size=UDim2.fromOffset(43,16)
        score.TextXAlignment=Enum.TextXAlignment.Right
        local detail=makeCardLabel(holder,"No unusual activity observed",10,false)
        detail.Position=UDim2.fromOffset(9,23)
        detail.Size=UDim2.new(1,-20,0,16)
        detail.TextColor3=Color3.fromRGB(147,166,192)
        return {holder=holder,name=name,level=level,score=score,detail=detail}
    end

    -- Only mark actual native player rows, not the scanner list or Monitor page.
    local function findNativeRow(player)
        if not (nativeMonitor and nativeMonitor.Parent and section) then return nil end
        local u=norm(player.Name)
        local d=norm(player.DisplayName)
        local minWidth=math.max(120,nativeMonitor.AbsoluteSize.X*0.52)
        for _,obj in ipairs(nativeMonitor:GetDescendants()) do
            if (obj:IsA("TextLabel") or obj:IsA("TextButton"))
                and not obj:IsDescendantOf(section) then
                local raw=tostring(obj.Text or "")
                local v=norm(raw)
                if v~="" and (v==u or v==d or raw:find("@"..player.Name,1,true)) then
                    local parent=obj.Parent
                    for _=1,7 do
                        if not parent or parent==nativeMonitor then break end
                        if (parent:IsA("Frame") or parent:IsA("TextButton"))
                            and parent.AbsoluteSize.X>=minWidth
                            and parent.AbsoluteSize.Y>=24
                            and parent.AbsoluteSize.Y<=76
                            and not parent:IsDescendantOf(section) then
                            return parent
                        end
                        parent=parent.Parent
                    end
                end
            end
        end
        return nil
    end
    local function unmark(row)
        local h=nativeHighlights[row]
        if not h then return end
        if row and row.Parent then
            pcall(function()
                row.BackgroundColor3=h.color
                row.BackgroundTransparency=h.alpha
            end)
        end
        if h.stroke then pcall(function() h.stroke:Destroy() end) end
        if h.badge then pcall(function() h.badge:Destroy() end) end
        nativeHighlights[row]=nil
    end
    clearNativeHighlights=function()
        for row in pairs(nativeHighlights) do unmark(row) end
    end
    local function mark(row,isHigh)
        if not row or not row.Parent then return end
        local h=nativeHighlights[row]
        if not h then
            h={color=row.BackgroundColor3,alpha=row.BackgroundTransparency}
            nativeHighlights[row]=h
        end
        local tint=isHigh and Color3.fromRGB(255,105,110)
            or Color3.fromRGB(255,201,105)
        row.BackgroundColor3=isHigh and Color3.fromRGB(58,30,38)
            or Color3.fromRGB(55,46,32)
        row.BackgroundTransparency=0.05
        if not (h.stroke and h.stroke.Parent) then
            h.stroke=Instance.new("UIStroke")
            h.stroke.Name="V3ScriptWatchFlagStroke"
            h.stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
            h.stroke.Thickness=1.8
            h.stroke.Parent=row
        end
        h.stroke.Color=tint
        h.stroke.Enabled=true
        if not (h.badge and h.badge.Parent) then
            h.badge=Instance.new("TextLabel")
            h.badge.Name="V3ScriptWatchFlagLabel"
            h.badge.BackgroundTransparency=1
            h.badge.Font=Enum.Font.GothamBold
            h.badge.TextSize=9
            h.badge.TextXAlignment=Enum.TextXAlignment.Right
            h.badge.Position=UDim2.new(1,-184,0,6)
            h.badge.Size=UDim2.fromOffset(72,17)
            h.badge.ZIndex=row.ZIndex+2
            h.badge.Parent=row
        end
        h.badge.Text=isHigh and "HIGH SIGNAL" or "REVIEW"
        h.badge.TextColor3=tint
    end
    local function syncNativeHighlights(entries,now)
        local wanted={}
        if scannerOn then
            for _,item in ipairs(entries) do
                local rec=item.rec
                if rec.score>=18 and now-rec.lastFlag<80 then
                    local row=findNativeRow(item.p)
                    if row then
                        wanted[row]=rec.score>=55 and "HIGH" or "REVIEW"
                    end
                end
            end
        end
        for row in pairs(nativeHighlights) do
            if not wanted[row] then unmark(row) end
        end
        for row,level in pairs(wanted) do
            mark(row,level=="HIGH")
        end
    end
    local function draw()
        if not (list and list.Parent and mountedPage and mountedPage.Parent) then return end
        local a=accent(mountedGui)
        setAccent()
        scanButton.Text=scannerOn and "SCAN  ●  ON" or "SCAN  ○  OFF"
        combatButton.Text=combatOn and "COMBAT  ●  ON" or "COMBAT  ○  OFF"
        scanButton.BackgroundColor3=scannerOn and a or Color3.fromRGB(40,53,73)
        combatButton.BackgroundColor3=combatOn and a or Color3.fromRGB(40,53,73)
        scanButton.TextColor3=scannerOn and Color3.fromRGB(10,22,34) or Color3.fromRGB(220,232,250)
        combatButton.TextColor3=combatOn and Color3.fromRGB(10,22,34) or Color3.fromRGB(220,232,250)
        local entries,reviewed={},0
        local now=os.clock()
        for p,rec in pairs(records) do
            entries[#entries+1]={p=p,rec=rec}
            if rec.score>=18 and now-rec.lastFlag<80 then reviewed=reviewed+1 end
        end
        table.sort(entries,function(x,y)
            if x.rec.score==y.rec.score then return x.p.Name<y.p.Name end
            return x.rec.score>y.rec.score
        end)
        trackedValue.Text=tostring(#entries)
        reviewValue.Text=tostring(reviewed)
        modeValue.Text=scannerOn and "LIVE" or "PAUSED"
        modeValue.TextColor3=scannerOn and Color3.fromRGB(122,228,178) or Color3.fromRGB(255,198,119)
        status.Text=scannerOn and "Monitoring movement + replicated combat animations"
            or "Scanner paused. Enable SCAN to resume."
        local n=math.min(#entries,25)
        for i=1,n do
            local item=entries[i]
            local rec=item.rec
            local row=rows[i]
            if not row then
                row=newResultRow(i)
                rows[i]=row
            end
            local marked=scannerOn and rec.score>=18 and now-rec.lastFlag<80
            local high=marked and rec.score>=55
            row.name.Text=item.p.DisplayName:sub(1,19).."  @"..item.p.Name:sub(1,13)
            row.level.Text=high and "HIGH SIGNAL" or (marked and "REVIEW" or "NO SIGNAL")
            row.level.TextColor3=high and Color3.fromRGB(255,157,155)
                or (marked and Color3.fromRGB(255,210,138) or Color3.fromRGB(134,219,181))
            row.score.Text=string.format("%.0f/100",rec.score)
            row.score.TextColor3=Color3.fromRGB(199,218,241)
            row.detail.Text=marked and rec.reason or "No unusual pattern observed"
            row.holder.BackgroundColor3=marked and
                (high and Color3.fromRGB(54,30,40) or Color3.fromRGB(53,45,32))
                or Color3.fromRGB(22,33,50)
            row.holder.BackgroundTransparency=0
            row.holder.Visible=true
        end
        for i=n+1,#rows do rows[i].holder.Visible=false end
        if n==0 then
            local row=rows[1]
            if not row then row=newResultRow(1);rows[1]=row end
            row.name.Text="NO PLAYERS TO DISPLAY"
            row.level.Text=""
            row.score.Text=""
            row.detail.Text=scannerOn and "Waiting for other players..." or "Scanner is paused."
            row.holder.Visible=true
        end
        list.CanvasSize=UDim2.fromOffset(0,math.max(52,n*49+8))
        repositionWatch()
        syncNativeHighlights(entries,now)
    end
    local function smallStat(parent,title,x)
        local item=Instance.new("Frame")
        item.BackgroundColor3=Color3.fromRGB(25,38,57)
        item.BorderSizePixel=0
        item.Position=UDim2.new(x,0,0,50)
        item.Size=UDim2.new(1/3,-5,0,36)
        item.Parent=parent
        rounded(item,6)
        local name=makeCardLabel(item,title,9,false)
        name.TextColor3=Color3.fromRGB(144,167,191)
        name.Position=UDim2.fromOffset(9,3)
        name.Size=UDim2.new(1,-15,0,13)
        local val=makeCardLabel(item,"--",13,true)
        val.Position=UDim2.fromOffset(9,15)
        val.Size=UDim2.new(1,-15,0,17)
        return val,item
    end
    local function install(gui,main,content,monitor,monitorTab)
        if mountedGui==gui and mountedPage and mountedPage.Parent then return end
        mountedGui=gui;mountedMain=main;mountedContent=content
        nativeMonitor=monitor
        -- Remove legacy floating pages/tabs left by older releases.
        local legacy=content:FindFirstChild("ScriptWatch")
        if legacy then legacy:Destroy() end
        for _,obj in ipairs(main:GetDescendants()) do
            if obj.Name=="V3R9ScriptWatchTab" then obj:Destroy() end
        end
        local frame=Instance.new("Frame")
        frame.Name="VoidHubScriptWatchSection"
        frame.BackgroundColor3=Color3.fromRGB(15,24,39)
        frame.BorderSizePixel=0
        frame.Position=UDim2.fromOffset(6,5)
        frame.Size=UDim2.new(1,-16,0,WATCH_HEIGHT)
        frame.LayoutOrder=2147483647
        frame.ZIndex=monitor.ZIndex+2
        frame.Parent=monitor
        rounded(frame,10)
        section=frame
        mountedPage=frame
        local edge=Instance.new("UIStroke")
        edge.Thickness=1.1
        edge.Transparency=0.35
        edge.Color=accent(gui)
        edge.Parent=frame
        sectionStroke=edge

        -- R13: leave every original Monitor item in place. Put the watch panel
        -- after the final native player row and extend the scrolling canvas.
        originalCanvas=monitor.CanvasSize
        nativeLayout=monitor:FindFirstChildOfClass("UIListLayout")
        if nativeLayout then
            originalSortOrder=nativeLayout.SortOrder
            if nativeLayout.SortOrder~=Enum.SortOrder.LayoutOrder then
                -- Retain native visual order when changing sorting to LayoutOrder.
                local siblings={}
                for _,child in ipairs(monitor:GetChildren()) do
                    if child:IsA("GuiObject") and child~=frame then
                        siblings[#siblings+1]=child
                    end
                end
                table.sort(siblings,function(a,b)
                    return a.AbsolutePosition.Y<b.AbsolutePosition.Y
                end)
                for i,node in ipairs(siblings) do
                    nativeLayoutOrders[node]=node.LayoutOrder
                    node.LayoutOrder=i
                end
                nativeLayout.SortOrder=Enum.SortOrder.LayoutOrder
            end
        end
        local lastBottom=0
        repositionWatch=function()
            if not (alive and frame.Parent and monitor.Parent) then return end
            local wantedY
            if nativeLayout then
                -- LayoutOrder handles placement, but CanvasSize still needs room.
                wantedY=math.max(0,frame.AbsolutePosition.Y-monitor.AbsolutePosition.Y
                    +monitor.CanvasPosition.Y)
            else
                local top=monitor.AbsolutePosition.Y-monitor.CanvasPosition.Y
                local furthest=0
                -- Native content can grow when players join. Measuring descendants
                -- ensures the watch sits below every player row rather than covering it.
                for _,node in ipairs(monitor:GetDescendants()) do
                    if node:IsA("GuiObject") and node.Visible
                        and node~=frame and not node:IsDescendantOf(frame)
                        and node.AbsoluteSize.Y>0 then
                        local y=node.AbsolutePosition.Y-top+node.AbsoluteSize.Y
                        if y>0 and y<30000 then
                            furthest=math.max(furthest,y)
                        end
                    end
                end
                -- Recompute instead of accumulating stale positions when player rows leave.
                lastBottom=furthest
                wantedY=math.ceil(math.max(0,lastBottom)+WATCH_GAP)
                if math.abs(frame.Position.Y.Offset-wantedY)>1 then
                    frame.Position=UDim2.fromOffset(6,wantedY)
                end
            end
            local lower=math.ceil(wantedY+WATCH_HEIGHT+18)
            if monitor.AutomaticCanvasSize==Enum.AutomaticSize.None then
                local c=monitor.CanvasSize
                local base=originalCanvas or c
                local minOffset=lower-base.Y.Scale*monitor.AbsoluteSize.Y
                local goal=math.max(base.Y.Offset,minOffset)
                if c.Y.Offset<goal-1 or c.Y.Scale~=base.Y.Scale then
                    monitor.CanvasSize=UDim2.new(
                        base.X.Scale,base.X.Offset,base.Y.Scale,goal)
                end
            end
        end
        task.defer(repositionWatch)

        heading=makeCardLabel(frame,"SCRIPT WATCH  •  R14 / BOTTOM",13,true)
        heading.Position=UDim2.fromOffset(12,7)
        heading.Size=UDim2.new(1,-22,0,18)
        subtitle=makeCardLabel(frame,"MOVEMENT + COMBAT  •  PATTERN INDICATORS ONLY",9,false)
        subtitle.Position=UDim2.fromOffset(12,24)
        subtitle.Size=UDim2.new(1,-22,0,13)
        subtitle.TextColor3=Color3.fromRGB(149,176,207)
        local s1,box1=smallStat(frame,"TRACKED",0)
        local s2,box2=smallStat(frame,"REVIEW",1/3)
        local s3,box3=smallStat(frame,"STATUS",2/3)
        box1.Position=UDim2.new(0,11,0,41)
        box1.Size=UDim2.new(1/3,-14,0,34)
        box2.Position=UDim2.new(1/3,5,0,41)
        box2.Size=UDim2.new(1/3,-13,0,34)
        box3.Position=UDim2.new(2/3,0,0,41)
        box3.Size=UDim2.new(1/3,-11,0,34)
        trackedValue,reviewValue,modeValue=s1,s2,s3
        scanButton=button(frame,"SCAN  ●  ON")
        scanButton.Position=UDim2.fromOffset(11,81)
        scanButton.Size=UDim2.new(0.5,-16,0,26)
        combatButton=button(frame,"COMBAT  ●  ON")
        combatButton.Position=UDim2.new(0.5,5,0,81)
        combatButton.Size=UDim2.new(0.5,-16,0,26)
        status=makeCardLabel(frame,"Initializing...",10,false)
        status.Position=UDim2.fromOffset(12,109)
        status.Size=UDim2.new(1,-22,0,15)
        status.TextColor3=Color3.fromRGB(169,188,215)
        list=Instance.new("ScrollingFrame")
        list.Name="ScriptWatchPlayerList"
        list.Position=UDim2.fromOffset(11,128)
        list.Size=UDim2.new(1,-22,0,90)
        list.BackgroundColor3=Color3.fromRGB(10,17,29)
        list.BorderSizePixel=0
        list.ScrollBarThickness=3
        list.ScrollBarImageColor3=accent(gui)
        list.CanvasSize=UDim2.fromOffset(0,80)
        list.ClipsDescendants=true
        list.Parent=frame
        rounded(list,7)
        foot=makeCardLabel(frame,"Indicators are not proof of scripts. Lag and game mechanics may trigger them.",9,false)
        foot.Position=UDim2.fromOffset(12,221)
        foot.Size=UDim2.new(1,-22,0,14)
        foot.TextColor3=Color3.fromRGB(139,157,182)
        bind(scanButton.Activated,function()
            scannerOn=not scannerOn
            if scannerOn then lastSample=0 end
            draw()
        end)
        bind(combatButton.Activated,function()
            combatOn=not combatOn
            draw()
        end)
        bind(gui:GetAttributeChangedSignal("V188ThemeAccent"),function()
            if alive and frame.Parent then
                list.ScrollBarImageColor3=accent(gui)
                draw()
            end
        end)
        gui:SetAttribute("V3ScriptWatchBuild","R14")
        showDiagnostic("SCRIPT WATCH R14 READY  |  MONITOR: scroll to the bottom")
        task.delay(4,function()
            if statusGui and statusGui.Parent then statusGui:Destroy() end
        end)
        print("[VOID HUB V3 WATCH R14] Script Watch LAST in native MONITOR, version label visible")
        draw()
    end
    task.spawn(function()
        local attempts=0
        while alive do
            if not (mountedGui and mountedGui.Parent and mountedPage and mountedPage.Parent) then
                local ok,gui,main,content,monitor,monitorTab=pcall(locateGui)
                if ok and gui then
                    local installed,reason=pcall(install,gui,main,content,monitor,monitorTab)
                    if not installed then
                        warn("[VOID HUB V3 WATCH R10] Install error: "..tostring(reason))
                        showDiagnostic("SCRIPT WATCH R14  |  Install error - see F9")
                    end
                else
                    attempts=attempts+1
                    if attempts==25 then
                        warn("[VOID HUB V3 WATCH R10] Could not find native MONITOR tab + Abuse page; check GUI structure")
                        showDiagnostic("SCRIPT WATCH R10  |  Monitor page not found - see F9")
                    end
                end
            elseif os.clock()-lastSample>=0.40 then
                lastSample=os.clock()
                local ok,reason=pcall(sample)
                if not ok then warn("[VOID HUB V3 WATCH R9] Scanner: "..tostring(reason)) end
            end
            if mountedPage and os.clock()-lastDraw>=1.15 then
                lastDraw=os.clock()
                pcall(draw)
            end
            task.wait(0.40)
        end
    end)
end

local okWatch,watchErr=pcall(_voidHubScriptWatchR10)
if not okWatch then warn("[VOID HUB V3 WATCH R9] Boot failed: "..tostring(watchErr)) end
