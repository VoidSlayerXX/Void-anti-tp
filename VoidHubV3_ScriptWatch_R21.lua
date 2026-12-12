-- VoidHub V3 ScriptWatch R22 - evidence-focused detection; no fast-hit/skill/ordinary-command flags.
-- Native Monitor rows remain untouched; no compacting or overlaying existing sections.
local env=_G
pcall(function()
    if type(getgenv)=="function" and type(getgenv())=="table" then env=getgenv() end
end)
-- R9: standalone Script Watch section, attached to the REAL native V3 Monitor tab.
-- Runs independently of the optional ECLIPSE UX add-on and accepts renamed GUIs.
local function _voidHubScriptWatchR10()
    -- Re-executing R20 replaces a stale installation instead of
    -- silently returning with no visible change.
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
    scope.__VOIDHUB_V3_WATCH_R17_ACTIVE=true
    scope.__VOIDHUB_V3_WATCH_R18_ACTIVE=true
    scope.__VOIDHUB_V3_WATCH_R19_ACTIVE=true
    scope.__VOIDHUB_V3_WATCH_R20_ACTIVE=true
    scope.__VOIDHUB_V3_WATCH_R21_ACTIVE=true
    scope.__VOIDHUB_V3_WATCH_BUILD="R22"
    scope.__VOIDHUB_V3_WATCH_R9_ACTIVE=true
    print("[VOID HUB V3 WATCH R22] Evidence-focused scanner initializing")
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
    local hiddenHeaderLabels={}
    local nativeHighlights={}
    local clearNativeHighlights=function() end
    local scannerOn=true
    local combatOn=true
    local lastSample=0
    local lastDraw=0
    local statusGui
    local statusLabel
    -- No floating error toast. Only F9 console diagnostics.
    local function showDiagnostic(message)
        print("[VOID HUB V3 WATCH] "..tostring(message))
    end
    do
        local pg=localPlayer:FindFirstChildOfClass("PlayerGui")
        if pg then
            for _,name in ipairs({"V3ScriptWatchR10Status","V3ScriptWatchR9Status"}) do
                local old=pg:FindFirstChild(name)
                if old then old:Destroy() end
            end
        end
    end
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
        for node,alpha in pairs(hiddenHeaderLabels) do
            if node and node.Parent then
                pcall(function() node.TextTransparency=alpha end)
            end
        end
        if mountedTab and mountedTab.Parent then mountedTab:Destroy() end
        if mountedPage and mountedPage.Parent then mountedPage:Destroy() end
        scope.__VOIDHUB_V3_WATCH_R9_ACTIVE=nil
        scope.__VOIDHUB_V3_WATCH_R10_ACTIVE=nil
        scope.__VOIDHUB_V3_WATCH_R14_ACTIVE=nil
        scope.__VOIDHUB_V3_WATCH_R15_ACTIVE=nil
        scope.__VOIDHUB_V3_WATCH_R16_ACTIVE=nil
        scope.__VOIDHUB_V3_WATCH_R17_ACTIVE=nil
        scope.__VOIDHUB_V3_WATCH_R18_ACTIVE=nil
        scope.__VOIDHUB_V3_WATCH_R19_ACTIVE=nil
        scope.__VOIDHUB_V3_WATCH_R20_ACTIVE=nil
        scope.__VOIDHUB_V3_WATCH_R21_ACTIVE=nil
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
        if parent:IsA("GuiObject") then t.ZIndex=parent.ZIndex+1 end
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
    -- Header placement comes from the real SETTINGS tab, not a guessed x.
    -- The PRIVATE/CONTROL label, when readable, is left of Settings.
    local function findHeaderSlot(gui,main)
        local settings
        for _,node in ipairs(main:GetDescendants()) do
            if node:IsA("TextButton") and tabText(node)=="SETTINGS"
                and node.AbsoluteSize.X>35 and node.AbsoluteSize.Y>12 then
                if not settings or
                    node.AbsolutePosition.Y<settings.AbsolutePosition.Y then
                    settings=node
                end
            end
        end
        local best,bestScore=nil,-math.huge
        if not settings then return nil,nil end
        local sx,sy=settings.AbsolutePosition.X,settings.AbsolutePosition.Y
        local sw,sh=settings.AbsoluteSize.X,settings.AbsoluteSize.Y
        local expected=sx-sw-9
        for _,node in ipairs(gui:GetDescendants()) do
            if (node:IsA("TextLabel") or node:IsA("TextButton"))
                and node~=settings then
                local cap=norm(node.Text)
                local isBadge=cap:find("PRIVATE",1,true)
                    or cap:find("CONTROL",1,true)
                if isBadge and node.AbsoluteSize.X>=30 then
                    local nx,ny=node.AbsolutePosition.X,node.AbsolutePosition.Y
                    -- Strict header-relative bounds: never choose GUI title.
                    if nx>=sx-math.max(2.2*sw,160)
                        and nx<=sx-4 and math.abs(ny-sy)<=16 then
                        local score=120-math.abs(nx-expected)
                            +(cap:find("PRIVATE",1,true)
                                and cap:find("CONTROL",1,true) and 60 or 0)
                            -math.abs(node.AbsoluteSize.X-sw)*0.4
                        if score>bestScore then
                            best,bestScore=node,score
                        end
                    end
                end
            end
        end
        return best,settings
    end
    local function locateGui()
        local winner={score=-1}
        local roots={}
        local pg=localPlayer:FindFirstChildOfClass("PlayerGui")
        if pg then roots[#roots+1]=pg end
        pcall(function() roots[#roots+1]=game:GetService("CoreGui") end)
        pcall(function()
            if type(gethui)=="function" then
                local r=gethui()
                if r then roots[#roots+1]=r end
            end
        end)
        local seen={}
        for _,root in ipairs(roots) do
            local screens={}
            if root:IsA("ScreenGui") then screens[#screens+1]=root end
            for _,node in ipairs(root:GetDescendants()) do
                if node:IsA("ScreenGui") then screens[#screens+1]=node end
            end
            for _,gui in ipairs(screens) do
                if not seen[gui] then
                    seen[gui]=true
                    local monitor=gui:FindFirstChild("Abuse",true)
                        or gui:FindFirstChild("Monitor",true)
                    if monitor and not monitor:IsA("ScrollingFrame") then
                        monitor=nil
                    end
                    local heading=gui:FindFirstChild("AbuseHeading",true)
                        or gui:FindFirstChild("V175Intro",true)
                    if heading then
                        local p=heading.Parent
                        while p and p~=gui do
                            if p:IsA("ScrollingFrame") then
                                monitor=p
                                break
                            end
                            p=p.Parent
                        end
                    end
                    if not monitor then
                        for _,item in ipairs(gui:GetDescendants()) do
                            if item:IsA("TextLabel") and
                                (norm(item.Text)=="PLAYERMONITOR"
                                    or norm(item.Text)=="LIVESERVERPLAYERS") then
                                local p=item.Parent
                                while p and p~=gui do
                                    if p:IsA("ScrollingFrame") then
                                        monitor=p
                                        break
                                    end
                                    p=p.Parent
                                end
                            end
                            if monitor then break end
                        end
                    end
                    if monitor and monitor:IsA("ScrollingFrame") then
                        local main=gui:FindFirstChild("Main",true)
                        if not (main and main:IsA("GuiObject")) then
                            local p=monitor.Parent
                            while p and p~=gui do
                                if p:IsA("GuiObject") and
                                    p.AbsoluteSize.X>=monitor.AbsoluteSize.X then
                                    main=p
                                end
                                p=p.Parent
                            end
                        end
                        if main then
                            local tab
                            for _,item in ipairs(main:GetDescendants()) do
                                if item:IsA("TextButton") and
                                    tabText(item)=="MONITOR" then
                                    tab=item
                                    break
                                end
                            end
                            local slot,settings=findHeaderSlot(gui,main)
                            local score=(gui.Enabled and 25 or 0)
                                +(main.Visible and 15 or 0)
                                +(heading and 65 or 0)
                                +(tab and 15 or 0)
                                +(slot and 30 or 0)+(settings and 15 or 0)
                            if score>winner.score then
                                winner={score=score,gui=gui,main=main,
                                    content=monitor.Parent,monitor=monitor,
                                    tab=tab,slot=slot}
                            end
                        end
                    end
                end
            end
        end
        return winner.gui,winner.main,winner.content,winner.monitor,
            winner.tab,winner.slot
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
        if parent:IsA("GuiObject") then b.ZIndex=parent.ZIndex+1 end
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
                tpSteps={}, autoBlockTimes={}, lastBlockMatch=0,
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
    -- TP Walk needs repeated directional micro-teleports, not ordinary speed,
    -- one large ;goto / ;bring teleport, flight, or lagged running.
    local function motionSample(rec,char,root,hum,now)
        if rec.character~=char then
            rec.character=char
            rec.pos=nil
            rec.when=0
            rec.tpSteps={}
        end
        local pos=root.Position
        local dt=now-rec.when
        if rec.pos and dt>=0.045 and dt<=0.35
            and hum.Health>0 and not hum.Sit then
            local delta=pos-rec.pos
            local horizontal=Vector3.new(delta.X,0,delta.Z)
            local distance=horizontal.Magnitude
            local speed=distance/dt
            local vertical=math.abs(delta.Y)
            local physicsSpeed=0
            pcall(function()
                local v=root.AssemblyLinearVelocity
                physicsSpeed=Vector3.new(v.X,0,v.Z).Magnitude
            end)
            local looksLikeStep=distance>=6 and distance<=38
                and speed>math.max(130,hum.WalkSpeed*4)
                and physicsSpeed<speed*0.3 and vertical<14
            if looksLikeStep then
                rec.tpSteps[#rec.tpSteps+1]={
                    t=now,dir=horizontal.Unit
                }
            end
            while #rec.tpSteps>0 and now-rec.tpSteps[1].t>3.6 do
                table.remove(rec.tpSteps,1)
            end
            if #rec.tpSteps>=5
                and now-rec.tpSteps[1].t>=1.1 then
                local aligned=0
                for _,a in ipairs(rec.tpSteps) do
                    local count=0
                    for _,b in ipairs(rec.tpSteps) do
                        if a.dir:Dot(b.dir)>0.7 then count=count+1 end
                    end
                    aligned=math.max(aligned,count)
                end
                if aligned>=5 then
                    flag(rec,"tpWalk",
                        "POSSIBLE TP WALK | repeated directional micro-teleports",
                        57,now)
                    rec.tpSteps={}
                end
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
    -- Attack rate is useful context for damage correlation, NEVER an
    -- independent script warning: skilled players can attack very quickly.
    local function recordAttack(p,rec,t)
        rec.lastAttack=t
        rec.attacks[#rec.attacks+1]=t
        prune(rec.attacks,t,2)
    end
    -- Repeated precisely attack-synchronised block animations from multiple
    -- opponents can merit review. Blocks alone or being hard to kill do not.
    local function observeBlock(p,rec,now)
        local char=p.Character
        local root=char and char:FindFirstChild("HumanoidRootPart")
        if not root or now-(rec.lastBlockMatch or 0)<0.13 then return end
        local attackers={}
        for _,other in ipairs(Players:GetPlayers()) do
            if other~=p then
                local otherRec=records[other]
                local oc=other.Character
                local otherRoot=oc and oc:FindFirstChild("HumanoidRootPart")
                if otherRec and otherRoot and
                    (root.Position-otherRoot.Position).Magnitude<=13
                    and now-otherRec.lastAttack>=0
                    and now-otherRec.lastAttack<=0.18 then
                    attackers[#attackers+1]=other.UserId
                end
            end
        end
        if #attackers==0 then return end
        rec.lastBlockMatch=now
        local events=rec.autoBlockTimes
        events[#events+1]={t=now,attacker=attackers[1]}
        while #events>0 and events[1].t<now-7 do
            table.remove(events,1)
        end
        if #events<8 or now-events[1].t<2.0 then return end
        local ids={}
        for _,e in ipairs(events) do ids[e.attacker]=true end
        local distinct=0
        for _ in pairs(ids) do distinct=distinct+1 end
        if distinct>=2 then
            flag(rec,"autoBlock",
                "POSSIBLE AUTO BLOCK | repeated attack-synced blocks",
                55,now)
            rec.autoBlockTimes={}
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
        -- Neither fast attacks nor winning fights is Kill Aura evidence.
        -- Require independently observed damage from several victims,
        -- including multiple hits behind the attacker's facing direction.
        local duration=#events>=2 and
            (events[#events].t-events[1].t) or 0
        if duration>=1.3 and
            ((#events>=7 and victims>=2 and rearCount>=5) or
             (#events>=9 and victims>=3 and rearCount>=3)) then
            flag(rec,"killAura",
                "POSSIBLE KILL AURA | multi-target rear-angle damage",
                60,now)
            rec.damageEvents={}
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
        rec.autoBlockTimes={}
        rec.lastBlockMatch=0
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
                observeBlock(p,rec,now)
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

    -- Ordinary in-game commands are ignored. Only explicit Bring All and
    -- targeted Void commands are shown as LOW-confidence command indicators;
    -- a command seen in public chat is never proof of an exploit.
    local function observeChatCommand(p,message)
        if not (alive and scannerOn and p~=localPlayer) then return end
        local msg=string.lower(tostring(message or ""))
        msg=msg:match("^%s*(.-)%s*$") or ""
        local op,arg=msg:match("^[;%.:]%s*([%w_%-]+)%s*(.*)$")
        if not op then return end
        local command
        if op=="bringall" or op=="bring_all" or
            (op=="bring" and arg:match("^all%s*$")) then
            command="BRING ALL"
        elseif op=="void" and arg:match("^@?[%w_]+") then
            command="VOID TARGET"
        end
        if command then
            local rec=addRecord(p)
            flag(rec,"command"..command,
                "SPECIAL COMMAND | "..command.." (not proof)",22,os.clock())
        end
    end
    local function bindChatPlayer(p)
        if p==localPlayer then return end
        pcall(function()
            bind(p.Chatted,function(msg)
                observeChatCommand(p,msg)
            end)
        end)
    end
    for _,p in ipairs(Players:GetPlayers()) do bindChatPlayer(p) end
    bind(Players.PlayerAdded,bindChatPlayer)
    pcall(function()
        local textChat=game:GetService("TextChatService")
        bind(textChat.MessageReceived,function(msg)
            local source=msg.TextSource
            local p=source and Players:GetPlayerByUserId(source.UserId)
            if p then observeChatCommand(p,msg.Text) end
        end)
    end)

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
        holder.ZIndex=list.ZIndex+1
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
        status.Text=scannerOn and "Specific exploit-like patterns only (not proof)"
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
        if parent:IsA("GuiObject") then item.ZIndex=parent.ZIndex+1 end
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
    local function install(gui,main,content,monitor,monitorTab,headerSlot)
        if mountedGui==gui and mountedPage and mountedPage.Parent then return end
        mountedGui=gui;mountedMain=main;mountedContent=content
        nativeMonitor=monitor

        -- Clean up old R14 panel without changing player rows or native layout.
        local oldPanel=monitor:FindFirstChild("VoidHubScriptWatchSection")
        if oldPanel then oldPanel:Destroy() end
        local oldPage=content:FindFirstChild("ScriptWatch",true)
        if oldPage then oldPage:Destroy() end
        -- Old releases put a cloned SCRIPT WATCH button over the first
        -- player row. Remove ONLY those buttons, never player row Frames.
        for _,item in ipairs(main:GetDescendants()) do
            if (item.Name=="V3R9ScriptWatchTab"
                    or item.Name=="V3R15ScriptWatchTab"
                    or item.Name=="V3R16ScriptWatchTab"
                    or item.Name=="V3R17ScriptWatchHeader"
                    or item.Name=="V3R18ScriptWatchHeader"
                    or item.Name=="V3R20ScriptWatchHeader"
                    or item.Name=="V3R21ScriptWatchHeader"
                    or (item:IsA("TextButton")
                        and tabText(item)=="SCRIPTWATCH")) then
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
        frame.ZIndex=math.max(55,monitor.ZIndex+10)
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

        -- Use the PRIVATE / CONTROL header badge itself as the button host.
        -- This NEVER inserts a sixth tab into the five-column native row
        -- and NEVER alters player rows / whitelist layout dimensions.
        local tab=Instance.new("TextButton")
        tab.Name="V3R21ScriptWatchHeader"
        tab.Text="SCRIPT WATCH"
        tab.Font=Enum.Font.GothamBold
        tab.TextSize=10
        tab.TextColor3=Color3.fromRGB(225,241,255)
        tab.BackgroundColor3=Color3.fromRGB(28,41,62)
        tab.BorderSizePixel=0
        tab.AutoButtonColor=true
        tab.Active=true
        tab.Visible=true
        if headerSlot and headerSlot.Parent then
            -- Replace the actual PRIVATE / CONTROL badge in place; it is
            -- immediately left of Settings in the native header.
            hiddenHeaderLabels[headerSlot]=headerSlot.TextTransparency
            headerSlot.TextTransparency=1
            tab.AnchorPoint=headerSlot.AnchorPoint
            tab.Position=headerSlot.Position
            tab.Size=headerSlot.Size
            tab.ZIndex=headerSlot.ZIndex+3
            tab.Parent=headerSlot.Parent
        else
            local settings
            for _,node in ipairs(main:GetDescendants()) do
                if node:IsA("TextButton") and tabText(node)=="SETTINGS" then
                    if not settings or
                        node.AbsolutePosition.Y<settings.AbsolutePosition.Y then
                        settings=node
                    end
                end
            end
            if settings and settings.Parent then
                -- The previous calculation only subtracted Size.X.Offset;
                -- for scaled buttons this left Script Watch underneath Settings.
                -- Subtract BOTH UDim scale and offset plus a real gap.
                local factor=1.12
                local xs=settings.Size.X.Scale*factor
                local xo=settings.Size.X.Offset*factor
                tab.AnchorPoint=settings.AnchorPoint
                tab.Size=UDim2.new(xs,xo,
                    settings.Size.Y.Scale,settings.Size.Y.Offset)
                tab.Position=UDim2.new(
                    settings.Position.X.Scale-xs,
                    settings.Position.X.Offset-xo-12,
                    settings.Position.Y.Scale,
                    settings.Position.Y.Offset)
                tab.ZIndex=settings.ZIndex+3
                tab.Parent=settings.Parent
            else
                -- No guessed overlay over the logo: keep the button hidden
                -- until native header objects are available.
                tab.Visible=false
                tab.Size=UDim2.fromOffset(1,1)
                tab.Parent=main
                warn("[VOID HUB V3 WATCH R21] SETTINGS badge not found")
            end
            for _,node in ipairs(gui:GetDescendants()) do
                if node~=tab and
                    (node:IsA("TextLabel") or node:IsA("TextButton")) then
                    local cap=norm(node.Text)
                    if cap:find("PRIVATE",1,true)
                        or cap:find("CONTROL",1,true) then
                        local dy=math.abs(node.AbsolutePosition.Y
                            -tab.AbsolutePosition.Y)
                        local dx=math.abs(node.AbsolutePosition.X
                            -tab.AbsolutePosition.X)
                        if dx<=tab.AbsoluteSize.X+5 and dy<=19 then
                            hiddenHeaderLabels[node]=node.TextTransparency
                            node.TextTransparency=1
                        end
                    end
                end
            end
        end
        rounded(tab,7)
        local tabEdge=Instance.new("UIStroke")
        tabEdge.Color=accent(gui)
        tabEdge.Thickness=1
        tabEdge.Transparency=0.4
        tabEdge.Parent=tab
        mountedTab=tab
        local function syncNavScroll() end

        heading=makeCardLabel(frame,"SCRIPT WATCH  /  V3 R22",14,true)
        heading.Position=UDim2.fromOffset(12,8)
        heading.Size=UDim2.new(1,-22,0,21)
        subtitle=makeCardLabel(frame,"TP WALK  /  KILL AURA  /  AUTO BLOCK  /  MASS CMDS",10,false)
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
        list.ZIndex=frame.ZIndex+1
        rounded(list,7)
        foot=makeCardLabel(frame,"Fast hits, good skills and normal cmds are ignored. Alerts are not proof.",9,false)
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

        -- R21: native categories live under Main/Content and can be
        -- reopened by their own animations; hide all full-size page roots.
        local selected=false
        local nativeContent=monitor.Parent -- confirmed real V3 page container
        local nativePages={}
        local lastPageDiscovery=0
        local function isNativePage(node)
            if not node:IsA("GuiObject") or node==frame then return false end
            if node==monitor then return true end
            local name=norm(node.Name)
            if (knownTabs[name] or name=="ABUSE")
                and (node:IsA("ScrollingFrame") or node:IsA("Frame")) then
                return true
            end
            -- Only full page rectangles near the Monitor viewport qualify,
            -- not native cards, scrolllists, buttons or mini GUIs.
            if not (node:IsA("ScrollingFrame") or node:IsA("Frame")) then
                return false
            end
            if node:IsDescendantOf(frame) or frame:IsDescendantOf(node) then
                return false
            end
            local sz=node.AbsoluteSize
            local ref=monitor.AbsoluteSize
            if ref.X<100 or ref.Y<80 then return false end
            local pos=node.AbsolutePosition
            local origin=monitor.AbsolutePosition
            return sz.X>=ref.X*0.75 and sz.Y>=ref.Y*0.7
                and math.abs(pos.X-origin.X)<=35
                and math.abs(pos.Y-origin.Y)<=35
        end
        local function findRoot(node)
            local cursor=node
            while cursor and cursor.Parent~=nativeContent do
                if cursor==nativeContent then return nil end
                cursor=cursor.Parent
            end
            return cursor
        end
        local function collectPages()
            for _,node in ipairs(nativeContent:GetDescendants()) do
                if node~=frame and not node:IsDescendantOf(frame)
                    and isNativePage(node) then
                    local top=findRoot(node)
                    if top and top~=frame and top~=nativeContent and
                        top:IsA("GuiObject") then
                        nativePages[top]=true
                    end
                end
            end
            if monitor.Parent==nativeContent then nativePages[monitor]=true end
        end
        local function enforceExclusive()
            if not (alive and selected and frame.Parent) then return end
            local now=os.clock()
            if now-lastPageDiscovery>=0.7 then
                lastPageDiscovery=now
                collectPages()
            end
            for page in pairs(nativePages) do
                if page.Parent and page.Visible then page.Visible=false end
            end
            if not frame.Visible then frame.Visible=true end
        end
        local function showWatch()
            if not (alive and frame.Parent) then return end
            selected=true
            collectPages()
            lastPageDiscovery=os.clock()
            enforceExclusive()
            tab.BackgroundColor3=accent(gui)
            tab.BackgroundTransparency=0.08
            frame.CanvasPosition=Vector2.zero
            fitWatchPage()
            draw()
        end
        local function leaveWatch(targetName)
            if not selected then return end
            selected=false
            frame.Visible=false
            tab.BackgroundColor3=Color3.fromRGB(28,41,62)
            tab.BackgroundTransparency=0
            -- In a native page handler's first click, our suppression may
            -- have hidden its selected page. Restore only the clicked page.
            local name=({PVPTOOLS="Attack",VISUALS="Visual",
                VISUAL="Visual",DEFENSE="Defense",
                MOVEMENT="Movement",MONITOR="Abuse"})[targetName]
            if name then
                task.defer(function()
                    if selected or not nativeContent.Parent then return end
                    local page=nativeContent:FindFirstChild(name,true)
                    if page and page:IsA("GuiObject") then page.Visible=true end
                    if targetName=="MONITOR" and monitor.Parent then
                        monitor.Visible=true
                    end
                end)
            end
        end
        bind(tab.Activated,showWatch)
        bind(monitor:GetPropertyChangedSignal("Visible"),enforceExclusive)
        bind(nativeContent.DescendantAdded,function()
            if selected then task.defer(enforceExclusive) end
        end)
        bind(RunService.Heartbeat,enforceExclusive)
        local navNames={DEFENSE=true,ATTACK=true,PVPTOOLS=true,
            MOVEMENT=true,VISUAL=true,VISUALS=true,
            MONITOR=true,SETTINGS=true,HELP=true}
        for _,other in ipairs(main:GetDescendants()) do
            if other:IsA("TextButton") and other~=tab
                and navNames[tabText(other)] then
                bind(other.Activated,function() leaveWatch(tabText(other)) end)
            end
        end
        frame:SetAttribute("ScriptWatchModule","R22-EVIDENCE-ONLY")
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
        gui:SetAttribute("V3ScriptWatchBuild","R22")
        showDiagnostic("SCRIPT WATCH R22 READY  |  Evidence-only detection")
        task.delay(4,function()
            if statusGui and statusGui.Parent then statusGui:Destroy() end
        end)
        print("[VOID HUB V3 WATCH R22] Evidence-only detector / exclusive page")
        draw()
    end
    task.spawn(function()
        local attempts=0
        while alive do
            if not (mountedGui and mountedGui.Parent and mountedPage and mountedPage.Parent and mountedTab and mountedTab.Parent) then
                local ok,gui,main,content,monitor,monitorTab,headerSlot=pcall(locateGui)
                if ok and gui then
                    local installed,reason=pcall(install,gui,main,content,monitor,monitorTab,headerSlot)
                    if not installed then
                        warn("[VOID HUB V3 WATCH R17] Install error: "..tostring(reason))
                        showDiagnostic("SCRIPT WATCH R17  |  Install error - see F9")
                    end
                else
                    attempts=attempts+1
                    if attempts==25 then
                        warn("[VOID HUB V3 WATCH R17] Native Monitor page not yet located")
                        showDiagnostic("SCRIPT WATCH R18 | Waiting for native player monitor")
                    end
                end
            elseif os.clock()-lastSample>=0.08 then
                lastSample=os.clock()
                local ok,reason=pcall(sample)
                if not ok then warn("[VOID HUB V3 WATCH R17] Scanner: "..tostring(reason)) end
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
