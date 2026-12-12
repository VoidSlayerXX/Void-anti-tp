-- VoidHub V3 ScriptWatch R16 - reliable movement sampling + combat-pattern signals.
-- Native Monitor rows remain untouched; no compacting or overlaying existing sections.
local env=_G
pcall(function()
    if type(getgenv)=="function" and type(getgenv())=="table" then env=getgenv() end
end)
-- R9: standalone Script Watch section, attached to the REAL native V3 Monitor tab.
-- Runs independently of the optional ECLIPSE UX add-on and accepts renamed GUIs.
local function _voidHubScriptWatchR10()
    if env.__VOIDHUB_V3_WATCH_R16_ACTIVE then
        print("[VOID HUB V3 WATCH R16] Already installed")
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
    scope.__VOIDHUB_V3_WATCH_R14_ACTIVE=true -- block older R14 core startup
    scope.__VOIDHUB_V3_WATCH_R15_ACTIVE=true
    scope.__VOIDHUB_V3_WATCH_R16_ACTIVE=true
    scope.__VOIDHUB_V3_WATCH_BUILD="R16"
    scope.__VOIDHUB_V3_WATCH_R9_ACTIVE=true
    print("[VOID HUB V3 WATCH R10] Scanner initializing; locating native Abuse/Monitor page")
    local alive=true
    local mountedGui, mountedMain, mountedContent, mountedPage, mountedTab
    local nativeTabs={}
    local shifted,originalCanvas,nativeMonitor = {},nil,nil
    local nativeLayout,originalSortOrder,nativeLayoutOrders=nil,nil,{}
    local navScroll,navOldCanvas,navOldAuto=nil,nil,nil
    local connections={}
    local records={}
    -- The local player is a victim too; this is the best observable signal
    -- when a remote player's auto-attacks hit the user.
    local localVictim={humanoid=nil,lastHp=nil,connection=nil}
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
    showDiagnostic("SCRIPT WATCH R16  |  Finding native V3 tabs")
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
            if rec.damageConnection then pcall(function() rec.damageConnection:Disconnect() end) end
        end
        if localVictim.connection then
            pcall(function() localVictim.connection:Disconnect() end)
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
        if navScroll and navScroll.Parent then
            pcall(function() if navOldCanvas then navScroll.CanvasSize=navOldCanvas end end)
            pcall(function() if navOldAuto then navScroll.AutomaticCanvasSize=navOldAuto end end)
        end
        if mountedTab and mountedTab.Parent then mountedTab:Destroy() end
        if mountedPage and mountedPage.Parent then mountedPage:Destroy() end
        scope.__VOIDHUB_V3_WATCH_R9_ACTIVE=nil
        scope.__VOIDHUB_V3_WATCH_R10_ACTIVE=nil
        scope.__VOIDHUB_V3_WATCH_R14_ACTIVE=nil
        scope.__VOIDHUB_V3_WATCH_R15_ACTIVE=nil
        scope.__VOIDHUB_V3_WATCH_R16_ACTIVE=nil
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
    -- R16 scanner: fast, bounded movement snapshots + observable combat signals.
    -- Only replicated player behaviour is visible. This cannot read another
    -- client's private executors or reliably identify all exploit users.
    local function addRecord(p)
        local rec=records[p]
        if not rec then
            rec={
                score=0, reason="No unusual pattern", lastFlag=0,
                flagTimes={}, pos=nil, when=0, character=nil,
                speedStreak=0, airStreak=0, tpSteps={},
                attacks={}, blocks={}, damageEvents={}, lastAttack=0,
                humanoid=nil, animator=nil, animConnection=nil,
                damageConnection=nil, lastHp=nil
            }
            records[p]=rec
        end
        return rec
    end
    local function flag(rec,kind,why,points,now)
        if not scannerOn then return end
        rec.flagTimes=rec.flagTimes or {}
        if now-(rec.flagTimes[kind] or -100)<2.6 then return end
        rec.flagTimes[kind]=now
        rec.score=math.min(100,rec.score+points)
        rec.reason=why
        rec.lastFlag=now
    end
    local function prune(t,now,window)
        while #t>0 and t[1]<now-window do table.remove(t,1) end
        return #t
    end
    local function motionSample(rec,char,root,hum,now)
        if rec.character~=char then
            rec.character=char
            rec.pos=nil
            rec.when=0
            rec.tpSteps={}
            rec.speedStreak=0
            rec.airStreak=0
        end
        local pos=root.Position
        local dt=now-rec.when
        if rec.pos and dt>=0.045 and dt<=0.65
            and hum.Health>0 and not hum.Sit then
            local delta=pos-rec.pos
            local horizontal=Vector3.new(delta.X,0,delta.Z).Magnitude
            local speed=horizontal/dt
            local vertical=math.abs(delta.Y)
            local physicsSpeed=0
            pcall(function()
                local v=root.AssemblyLinearVelocity
                physicsSpeed=Vector3.new(v.X,0,v.Z).Magnitude
            end)
            -- An isolated huge move may be ;bring, ;goto or normal game TP.
            -- Repeated short jumps without matching physical movement are
            -- better TP-walk evidence than absolute speed alone.
            local snap=horizontal>=3.5 and horizontal<=110
                and speed>math.max(85,math.min(170,hum.WalkSpeed*2))
                and (physicsSpeed<speed*0.72 or speed>350)
            if snap then table.insert(rec.tpSteps,now) end
            local jumps=prune(rec.tpSteps,now,3.0)
            if jumps>=3 then
                flag(rec,"tpwalk","POSSIBLE TP WALK | repeated position jumps",39,now)
                -- Keep some evidence, but avoid unbounded memory.
                rec.tpSteps={now}
            end
            -- Differentiate continuous speed modification from abrupt jumps.
            if speed>78 and speed<1800 and vertical<35 then
                rec.speedStreak=rec.speedStreak+dt
                if rec.speedStreak>0.95 then
                    flag(rec,"speed","SPEED PATTERN | sustained fast movement",23,now)
                    rec.speedStreak=0.18
                end
            else
                rec.speedStreak=math.max(0,rec.speedStreak-dt*2)
            end
            local airborne=hum.FloorMaterial==Enum.Material.Air
            if airborne and vertical<1.2 and speed>16 then
                rec.airStreak=rec.airStreak+dt
                if rec.airStreak>3.0 then
                    flag(rec,"flight","FLIGHT PATTERN | prolonged horizontal hover",25,now)
                    rec.airStreak=0
                end
            else
                rec.airStreak=math.max(0,rec.airStreak-dt*2)
            end
        end
        rec.pos=pos
        rec.when=now
    end
    local function nearEnemy(p,distance)
        local char=p.Character
        local root=char and char:FindFirstChild("HumanoidRootPart")
        if not root then return false end
        for _,other in ipairs(Players:GetPlayers()) do
            if other~=p then
                local oc=other.Character
                local oroot=oc and oc:FindFirstChild("HumanoidRootPart")
                local oh=oc and oc:FindFirstChildOfClass("Humanoid")
                if oroot and oh and oh.Health>0 and
                    (root.Position-oroot.Position).Magnitude<distance then
                    return true
                end
            end
        end
        return false
    end
    local function recordAttack(p,rec,t)
        rec.lastAttack=t
        table.insert(rec.attacks,t)
        local count=prune(rec.attacks,t,2)
        -- Rapid attack animations alone are weak: require a nearby target.
        if count>=11 and nearEnemy(p,17) then
            flag(rec,"rapidCombat",
                "POSSIBLE KILL AURA | rapid attack bursts near players",
                count>=17 and 35 or 24,t)
            rec.attacks={t}
        end
    end
    local function observeDamage(victim,newHp,now)
        if not (alive and scannerOn and combatOn) then return end
        local victimRecord=victim==localPlayer and localVictim or records[victim]
        if not victimRecord or not victimRecord.humanoid then return end
        local oldHp=victimRecord.lastHp
        victimRecord.lastHp=newHp
        if type(oldHp)~="number" or newHp>=oldHp-0.08 or newHp<=0 then
            return
        end
        local victimChar=victim.Character
        local victimRoot=victimChar and victimChar:FindFirstChild("HumanoidRootPart")
        if not victimRoot then return end
        -- No server damage attribution is exposed here. Pick an attacker
        -- ONLY when their proximity is distinguishable from other players.
        local candidates={}
        for _,other in ipairs(Players:GetPlayers()) do
            if other~=victim then
                local char=other.Character
                local root=char and char:FindFirstChild("HumanoidRootPart")
                local hum=char and char:FindFirstChildOfClass("Humanoid")
                if root and hum and hum.Health>0 then
                    local distance=(victimRoot.Position-root.Position).Magnitude
                    if distance<=18 then
                        local record=other~=localPlayer and addRecord(other) or nil
                        local recentAttack=record and now-record.lastAttack<=0.72
                        candidates[#candidates+1]={
                            player=other,rec=record,root=root,dist=distance,
                            rank=distance-(recentAttack and 7 or 0)
                        }
                    end
                end
            end
        end
        table.sort(candidates,function(a,b) return a.rank<b.rank end)
        local chosen=candidates[1]
        if not chosen or not chosen.rec then return end
        if candidates[2] and candidates[2].rank-chosen.rank<7 then
            return -- ambiguous crowded fight: do not attribute the hit
        end
        local rec=chosen.rec
        local delta=victimRoot.Position-chosen.root.Position
        local rear=false
        if delta.Magnitude>0.1 then
            rear=chosen.root.CFrame.LookVector:Dot(delta.Unit)<-0.18
        end
        local events=rec.damageEvents
        events[#events+1]={t=now,v=victim.UserId,rear=rear}
        while #events>0 and events[1].t<now-3.2 do
            table.remove(events,1)
        end
        local distinct,rearCount={},0
        for _,event in ipairs(events) do
            distinct[event.v]=true
            if event.rear then rearCount=rearCount+1 end
        end
        local victims=0
        for _ in pairs(distinct) do victims=victims+1 end
        if #events>=4 and rearCount>=3 then
            flag(rec,"auraRear",
                "POSSIBLE KILL AURA | repeated damage behind attacker",39,now)
        elseif #events>=5 and victims>=2 and (rearCount>=2 or
                now-rec.lastAttack>0.9) then
            flag(rec,"auraMulti",
                "POSSIBLE KILL AURA | rapid multi-target damage",34,now)
        elseif #events>=8 and now-rec.lastAttack>0.9 then
            flag(rec,"auraDamage",
                "POSSIBLE KILL AURA | repeated damage with no visible swings",
                26,now)
        end
    end
    local function attachHumanoid(p,rec,hum)
        if rec.humanoid==hum then return end
        if rec.damageConnection then
            pcall(function() rec.damageConnection:Disconnect() end)
        end
        if rec.animConnection then
            pcall(function() rec.animConnection:Disconnect() end)
        end
        rec.humanoid=hum
        rec.animator=nil
        rec.lastHp=hum.Health
        rec.attacks={}
        rec.damageEvents={}
        rec.damageConnection=hum.HealthChanged:Connect(function(value)
            if not alive then return end
            local now=os.clock()
            -- Preserve health baseline even while the combat detector is off.
            if not scannerOn or not combatOn then
                rec.lastHp=value
                return
            end
            observeDamage(p,value,now)
        end)
    end
    local function attachAnimations(p,rec,hum)
        if not combatOn then return end
        local animator=hum:FindFirstChildOfClass("Animator")
        if not animator or rec.animator==animator then return end
        if rec.animConnection then
            pcall(function() rec.animConnection:Disconnect() end)
        end
        rec.animator=animator
        rec.animConnection=animator.AnimationPlayed:Connect(function(track)
            if not alive or not scannerOn or not combatOn then return end
            local labelText=""
            pcall(function()
                labelText=tostring(track.Name).." "..
                    tostring(track.Animation and track.Animation.Name or "")
            end)
            labelText=string.lower(labelText)
            local now=os.clock()
            if labelText:find("block",1,true)
                or labelText:find("parry",1,true)
                or labelText:find("guard",1,true) then
                table.insert(rec.blocks,now)
                if prune(rec.blocks,now,2)>=12 then
                    flag(rec,"blocks","BLOCK PATTERN | unusually rapid blocks",20,now)
                    rec.blocks={now}
                end
            elseif labelText:find("punch",1,true)
                or labelText:find("attack",1,true)
                or labelText:find("swing",1,true)
                or labelText:find("kick",1,true)
                or labelText:find("slash",1,true)
                or labelText:find("hit",1,true) then
                recordAttack(p,rec,now)
            end
        end)
    end
    local function sample()
        if not scannerOn then return end
        local now=os.clock()
        -- Also watch the user's own HealthChanged, without adding them to the
        -- Script Watch player list. Each respawn gets exactly one listener.
        local myChar=localPlayer.Character
        local myHum=myChar and myChar:FindFirstChildOfClass("Humanoid")
        if localVictim.humanoid~=myHum then
            if localVictim.connection then
                pcall(function() localVictim.connection:Disconnect() end)
            end
            localVictim.humanoid=myHum
            localVictim.lastHp=myHum and myHum.Health or nil
            localVictim.connection=nil
            if myHum then
                localVictim.connection=myHum.HealthChanged:Connect(function(value)
                    if not alive then return end
                    if not scannerOn or not combatOn then
                        localVictim.lastHp=value
                        return
                    end
                    observeDamage(localPlayer,value,os.clock())
                end)
            end
        end
        for _,p in ipairs(Players:GetPlayers()) do
            if p~=localPlayer then
                local rec=addRecord(p)
                local char=p.Character
                local root=char and char:FindFirstChild("HumanoidRootPart")
                local hum=char and char:FindFirstChildOfClass("Humanoid")
                if root and hum and hum.Health>0 then
                    motionSample(rec,char,root,hum,now)
                    attachHumanoid(p,rec,hum)
                    attachAnimations(p,rec,hum)
                    rec.score=math.max(0,rec.score-0.025)
                else
                    rec.pos=nil
                    rec.when=0
                    rec.speedStreak=0
                    rec.airStreak=0
                    rec.tpSteps={}
                end
            end
        end
        for p,rec in pairs(records) do
            if p.Parent~=Players then
                if rec.animConnection then
                    pcall(function() rec.animConnection:Disconnect() end)
                end
                if rec.damageConnection then
                    pcall(function() rec.damageConnection:Disconnect() end)
                end
                records[p]=nil
            end
        end
    end
    -- R15: own page and navigation entry; never resize native sections.
    local list,scanButton,combatButton,status,heading,subtitle,foot
    local trackedValue,reviewValue,modeValue,section,sectionStroke
    local rows={}
    local WATCH_HEIGHT=239
    local WATCH_GAP=16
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
        -- The outline + background signal is visible without covering
        -- player names, buttons, or monitor fields with extra labels.
        if h.badge then
            pcall(function() h.badge:Destroy() end)
            h.badge=nil
        end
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
        status.Text=scannerOn and "TP Walk + Kill Aura signals (not proof)"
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

        -- Clean up old R14 panel without changing player rows or native layout.
        local oldPanel=monitor:FindFirstChild("VoidHubScriptWatchSection")
        if oldPanel then oldPanel:Destroy() end
        local oldPage=content:FindFirstChild("ScriptWatch",true)
        if oldPage then oldPage:Destroy() end
        for _,item in ipairs(main:GetDescendants()) do
            if item.Name=="V3R9ScriptWatchTab" or item.Name=="V3R15ScriptWatchTab" or item.Name=="V3R16ScriptWatchTab" then
                item:Destroy()
            end
        end

        -- The Watch page uses the EXACT bounds of the real Monitor page, and
        -- therefore cannot overlap or compress Monitor / Defense / Attack.
        local frame=Instance.new("ScrollingFrame")
        frame.Name="ScriptWatch"
        frame.AnchorPoint=monitor.AnchorPoint
        frame.Position=monitor.Position
        frame.Size=monitor.Size
        frame.BackgroundColor3=Color3.fromRGB(15,24,39)
        frame.BackgroundTransparency=0
        frame.BorderSizePixel=0
        frame.ScrollBarThickness=3
        frame.ScrollingDirection=Enum.ScrollingDirection.Y
        frame.ScrollBarImageColor3=accent(gui)
        frame.CanvasSize=UDim2.fromOffset(0,350)
        frame.ClipsDescendants=true
        frame.ZIndex=monitor.ZIndex
        frame.Visible=false
        frame.Parent=monitor.Parent
        mountedPage=frame
        section=frame
        rounded(frame,9)
        local edge=Instance.new("UIStroke")
        edge.Thickness=1
        edge.Transparency=0.45
        edge.Color=accent(gui)
        edge.Parent=frame
        sectionStroke=edge

        -- Clone a real tab instead of squeezing the existing nav buttons.
        -- A cloned Roblox button keeps its normal dimensions and visual style.
        local parent=monitorTab.Parent
        local tab=monitorTab:Clone()
        tab.Name="V3R16ScriptWatchTab"
        tab.Visible=true
        tab.Size=monitorTab.Size
        tab.AutomaticSize=Enum.AutomaticSize.None
        tab.LayoutOrder=monitorTab.LayoutOrder+100
        local changed=false
        if norm(tab.Text)=="MONITOR" then tab.Text="SCRIPT WATCH";changed=true end
        for _,child in ipairs(tab:GetDescendants()) do
            if child:IsA("TextLabel") and norm(child.Text)=="MONITOR" then
                child.Text="SCRIPT WATCH"; changed=true
            end
        end
        if not changed then tab.Text="SCRIPT WATCH" end
        tab.Parent=parent
        mountedTab=tab

        local tabLayout=parent:FindFirstChildOfClass("UIListLayout")
        if tabLayout then
            local maxOrder=tab.LayoutOrder
            for _,other in ipairs(parent:GetChildren()) do
                if other:IsA("GuiObject") and other~=tab then
                    maxOrder=math.max(maxOrder,other.LayoutOrder)
                end
            end
            tab.LayoutOrder=maxOrder+1
        else
            local bottom=0
            for _,other in ipairs(parent:GetChildren()) do
                if other:IsA("GuiObject") and other~=tab and other.Visible then
                    local y=other.Position.Y.Offset+other.AbsoluteSize.Y
                    bottom=math.max(bottom,y)
                end
            end
            tab.Position=UDim2.new(monitorTab.Position.X.Scale,
                monitorTab.Position.X.Offset,0,math.ceil(bottom+5))
        end

        -- Scroll the TAB NAVIGATION if it is scrollable; do not reduce the
        -- size of any existing tab. The player list keeps its own scroller.
        local node=parent
        while node and node~=main do
            if node:IsA("ScrollingFrame") then
                navScroll=node
                navOldCanvas=node.CanvasSize
                navOldAuto=node.AutomaticCanvasSize
                break
            end
            node=node.Parent
        end
        local function syncNavScroll()
            if not (navScroll and navScroll.Parent and tab.Parent) then return end
            local bottom=tab.AbsolutePosition.Y-navScroll.AbsolutePosition.Y
                +navScroll.CanvasPosition.Y+tab.AbsoluteSize.Y+8
            for _,other in ipairs(parent:GetChildren()) do
                if other:IsA("GuiObject") and other.Visible then
                    bottom=math.max(bottom,
                        other.AbsolutePosition.Y-navScroll.AbsolutePosition.Y
                        +navScroll.CanvasPosition.Y+other.AbsoluteSize.Y+8)
                end
            end
            if navScroll.AutomaticCanvasSize==Enum.AutomaticSize.None then
                local target=math.ceil(math.max(navOldCanvas.Y.Offset,
                    bottom-navOldCanvas.Y.Scale*navScroll.AbsoluteSize.Y))
                navScroll.CanvasSize=UDim2.new(navOldCanvas.X.Scale,
                    navOldCanvas.X.Offset,navOldCanvas.Y.Scale,target)
            end
        end
        bind(tab:GetPropertyChangedSignal("AbsolutePosition"),syncNavScroll)
        bind(tab:GetPropertyChangedSignal("AbsoluteSize"),syncNavScroll)
        task.defer(syncNavScroll)

        heading=makeCardLabel(frame,"SCRIPT WATCH  /  V3 R16",14,true)
        heading.Position=UDim2.fromOffset(12,8)
        heading.Size=UDim2.new(1,-22,0,21)
        subtitle=makeCardLabel(frame,"MOVEMENT + COMBAT  |  PATTERN INDICATORS",10,false)
        subtitle.Position=UDim2.fromOffset(12,31)
        subtitle.Size=UDim2.new(1,-22,0,15)
        subtitle.TextColor3=Color3.fromRGB(149,176,207)
        local s1,box1=smallStat(frame,"TRACKED",0)
        local s2,box2=smallStat(frame,"REVIEW",1/3)
        local s3,box3=smallStat(frame,"STATUS",2/3)
        box1.Position=UDim2.new(0,11,0,54)
        box1.Size=UDim2.new(1/3,-14,0,42)
        box2.Position=UDim2.new(1/3,5,0,54)
        box2.Size=UDim2.new(1/3,-13,0,42)
        box3.Position=UDim2.new(2/3,0,0,54)
        box3.Size=UDim2.new(1/3,-11,0,42)
        trackedValue,reviewValue,modeValue=s1,s2,s3
        scanButton=button(frame,"SCAN  ●  ON")
        scanButton.Position=UDim2.fromOffset(11,103)
        scanButton.Size=UDim2.new(0.5,-16,0,31)
        combatButton=button(frame,"COMBAT  ●  ON")
        combatButton.Position=UDim2.new(0.5,5,0,103)
        combatButton.Size=UDim2.new(0.5,-16,0,31)
        status=makeCardLabel(frame,"Initializing...",10,false)
        status.Position=UDim2.fromOffset(12,141)
        status.Size=UDim2.new(1,-22,0,16)
        status.TextColor3=Color3.fromRGB(169,188,215)
        list=Instance.new("ScrollingFrame")
        list.Name="ScriptWatchPlayerList"
        list.Position=UDim2.fromOffset(11,166)
        list.Size=UDim2.new(1,-22,0,185)
        list.BackgroundColor3=Color3.fromRGB(10,17,29)
        list.BorderSizePixel=0
        list.ScrollBarThickness=4
        list.ScrollBarImageColor3=accent(gui)
        list.CanvasSize=UDim2.fromOffset(0,80)
        list.ClipsDescendants=true
        list.Parent=frame
        rounded(list,7)
        foot=makeCardLabel(frame,"Indicators aren't proof of scripts. Lag / game mechanics can look similar.",9,false)
        foot.Size=UDim2.new(1,-22,0,18)
        foot.TextColor3=Color3.fromRGB(139,157,182)
        local function fitWatchPage()
            if not (alive and frame.Parent) then return end
            local viewportH=math.max(0,frame.AbsoluteSize.Y)
            local listH=math.max(175,viewportH-209)
            list.Size=UDim2.new(1,-22,0,listH)
            foot.Position=UDim2.fromOffset(12,174+listH)
            local fullHeight=math.ceil(174+listH+27)
            frame.CanvasSize=UDim2.fromOffset(0,math.max(viewportH,fullHeight))
            syncNavScroll()
        end
        bind(frame:GetPropertyChangedSignal("AbsoluteSize"),fitWatchPage)
        task.defer(fitWatchPage)

        local selected=false
        local function showWatch()
            if not (alive and frame.Parent) then return end
            selected=true
            -- Hide ONLY sibling pages, never tab navigation or monitor children.
            for _,page in ipairs(monitor.Parent:GetChildren()) do
                if page:IsA("GuiObject") and page~=frame
                    and (page:IsA("ScrollingFrame")
                        or knownTabs[norm(page.Name)]
                        or norm(page.Name)=="ABUSE") then
                    page.Visible=false
                end
            end
            frame.Visible=true
            tab.BackgroundColor3=accent(gui)
            tab.BackgroundTransparency=0.08
            frame.CanvasPosition=Vector2.zero
            fitWatchPage()
            draw()
        end
        local function leaveWatch()
            if not selected then return end
            selected=false
            frame.Visible=false
            tab.BackgroundColor3=monitorTab.BackgroundColor3
            tab.BackgroundTransparency=monitorTab.BackgroundTransparency
        end
        bind(tab.Activated,function() task.defer(showWatch) end)
        -- All existing native nav buttons (including Settings/Help) close the
        -- separate page. Preserve their own pre-existing click handlers.
        for _,other in ipairs(parent:GetChildren()) do
            if other:IsA("TextButton") and other~=tab then
                bind(other.Activated,function() leaveWatch() end)
            end
        end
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
                frame.ScrollBarImageColor3=accent(gui)
                if selected then tab.BackgroundColor3=accent(gui) end
                draw()
            end
        end)
        gui:SetAttribute("V3ScriptWatchBuild","R16")
        showDiagnostic("SCRIPT WATCH R16 READY  |  Open SCRIPT WATCH tab")
        task.delay(4,function()
            if statusGui and statusGui.Parent then statusGui:Destroy() end
        end)
        print("[VOID HUB V3 WATCH R16] Standalone page + enhanced motion/combat detector")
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
                        warn("[VOID HUB V3 WATCH R16] Install error: "..tostring(reason))
                        showDiagnostic("SCRIPT WATCH R16  |  Install error - see F9")
                    end
                else
                    attempts=attempts+1
                    if attempts==25 then
                        warn("[VOID HUB V3 WATCH R15] Native MONITOR tab or page not found")
                        showDiagnostic("SCRIPT WATCH R15  |  Monitor tab not found - see F9")
                    end
                end
            elseif os.clock()-lastSample>=0.08 then
                lastSample=os.clock()
                local ok,reason=pcall(sample)
                if not ok then warn("[VOID HUB V3 WATCH R16] Scanner: "..tostring(reason)) end
            end
            if mountedPage and os.clock()-lastDraw>=1.15 then
                lastDraw=os.clock()
                pcall(draw)
            end
            task.wait(0.08)
        end
    end)
end

local okWatch,watchErr=pcall(_voidHubScriptWatchR10)
if not okWatch then warn("[VOID HUB V3 WATCH R16] Boot failed: "..tostring(watchErr)) end
