-- VoidHub V3 cross-executor boot R4 + R10 Script Watch (Abuse monitor page).
-- This launcher uses supported HTTP APIs when available. It does not bypass
-- executor limitations or modify the underlying V3 Freeze/combat modules.
print("[VOID HUB V3 BOOT] Launcher started")
local url="https://raw.githubusercontent.com/VoidSlayerXX/Void-anti-tp/v3/VoidHubV3_Test.lua?rev=V3R4_SCRIPTWATCH_R10_20261212"

if type(loadstring)~="function" then
    warn("[VOID HUB V3 BOOT] Executor has no loadstring function")
    return
end

local env=_G
pcall(function()
    if type(getgenv)=="function" and type(getgenv())=="table" then env=getgenv() end
end)
local methods={}
local function add(name,fn)
    if type(fn)=="function" then
        methods[#methods+1]={name=name,run=fn}
    end
end
local requests={}
local function addRequest(name,fn)
    if type(fn)~="function" or requests[fn] then return end
    requests[fn]=true
    add(name,function()
        local r=fn({Url=url,Method="GET"})
        if type(r)~="table" then error("HTTP returned "..type(r)) end
        local status=tonumber(r.StatusCode or r.Status)
        if status and (status<200 or status>=300) then
            error("HTTP status "..tostring(status))
        end
        return r.Body or r.body
    end)
end
addRequest("request",env.request)
addRequest("http_request",env.http_request)
if type(env.syn)=="table" then addRequest("syn.request",env.syn.request) end
if type(env.http)=="table" then addRequest("http.request",env.http.request) end
addRequest("request_global",request)
addRequest("http_request_global",http_request)
add("game:HttpGet",function() return game:HttpGet(url) end)
if #methods==0 then
    warn("[VOID HUB V3 BOOT] No supported HTTP fetch method found")
    return
end

local source,used,lastError
for _,method in ipairs(methods) do
    local ok,result=pcall(method.run)
    if ok and type(result)=="string" and #result>10000 then
        source=result;used=method.name
        break
    end
    lastError=method.name..": "..tostring(result)
    warn("[VOID HUB V3 BOOT] Fetch failed: "..lastError)
end
if not source then
    warn("[VOID HUB V3 BOOT] Cannot download V3. Last failure: "..tostring(lastError))
    return
end
print("[VOID HUB V3 BOOT] Downloaded "..#source.." bytes using "..used)

-- Some executor implementations mishandle the optional chunk-name argument.
-- Compile with the universally supported single source-string argument.
-- Never confuse the loadstring compilation error with a runtime error.
local okCompile,run,compileError=pcall(loadstring,source)
if not okCompile then
    warn("[VOID HUB V3 BOOT R4] Compiler API failed: "..tostring(run))
    return
end
if type(run)~="function" then
    warn("[VOID HUB V3 BOOT R4] Source could not compile: "..tostring(compileError or run))
    return
end
print("[VOID HUB V3 BOOT R4] Compiled; starting V3 core")

-- R9: standalone Script Watch section, attached to the REAL native V3 Monitor tab.
-- Runs independently of the optional ECLIPSE UX add-on and accepts renamed GUIs.
local function _voidHubScriptWatchR9()
    local Players=game:GetService("Players")
    local RunService=game:GetService("RunService")
    local localPlayer=Players.LocalPlayer
    if not localPlayer then return end
    local scope=env
    if type(scope.__VOIDHUB_V3_WATCH_R9_CLEANUP)=="function" then
        pcall(scope.__VOIDHUB_V3_WATCH_R9_CLEANUP)
    end
    scope.__VOIDHUB_V3_WATCH_R9_ACTIVE=true
    print("[VOID HUB V3 WATCH R10] Scanner initializing; locating native Abuse/Monitor page")
    local alive=true
    local mountedGui, mountedMain, mountedContent, mountedPage, mountedTab
    local nativeTabs={}
    local connections={}
    local records={}
    local scannerOn=true
    local combatOn=true
    local lastSample=0
    local lastDraw=0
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
        if mountedTab and mountedTab.Parent then mountedTab:Destroy() end
        if mountedPage and mountedPage.Parent then mountedPage:Destroy() end
        scope.__VOIDHUB_V3_WATCH_R9_ACTIVE=nil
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
    local list,scanButton,combatButton,status,heading,subtitle,foot
    local rows={}
    local function draw()
        if not (list and list.Parent and mountedPage and mountedPage.Parent) then return end
        local a=accent(mountedGui)
        scanButton.Text=scannerOn and "SCAN  ON" or "SCAN  OFF"
        combatButton.Text=combatOn and "COMBAT  ON" or "COMBAT  OFF"
        scanButton.BackgroundColor3=scannerOn and a or Color3.fromRGB(36,47,64)
        combatButton.BackgroundColor3=combatOn and a or Color3.fromRGB(36,47,64)
        scanButton.TextColor3=scannerOn and Color3.fromRGB(10,21,34) or Color3.new(1,1,1)
        combatButton.TextColor3=combatOn and Color3.fromRGB(10,21,34) or Color3.new(1,1,1)
        local entries={}
        for p,rec in pairs(records) do
            entries[#entries+1]={p=p,rec=rec}
        end
        table.sort(entries,function(a1,b1)
            return a1.rec.score>b1.rec.score
        end)
        status.Text=scannerOn and ("ACTIVE  /  "..tostring(#entries)..
            " players observed  /  indications only")
            or "PAUSED  /  enable SCAN to observe players"
        local n=math.min(#entries,25)
        for i=1,n do
            local record=entries[i]
            local rec=record.rec
            local row=rows[i]
            if not row then
                row=text(list,"",11,false)
                row.Name="R9WatchResult"..i
                row.TextWrapped=true
                row.TextYAlignment=Enum.TextYAlignment.Center
                row.Size=UDim2.new(1,-12,0,45)
                row.Position=UDim2.fromOffset(6,(i-1)*49+4)
                rows[i]=row
            end
            local suspicious=rec.score>=18 and os.clock()-rec.lastFlag<80
            local tag=suspicious and (rec.score>=55 and "HIGH" or "POSSIBLE") or "NO SIGNAL"
            row.Text=string.format("%s (@%s)  |  %s  •  %.0f/100\n%s",
                record.p.DisplayName:sub(1,20),record.p.Name:sub(1,16),
                tag,rec.score, suspicious and rec.reason or "No unusual pattern observed")
            row.TextColor3=suspicious and Color3.fromRGB(255,211,148)
                or Color3.fromRGB(199,222,243)
            row.Visible=true
        end
        for i=n+1,#rows do rows[i].Visible=false end
        if n==0 then
            local empty=rows[1]
            if not empty then
                empty=text(list,"",11,false)
                empty.Size=UDim2.new(1,-12,0,45)
                rows[1]=empty
            end
            empty.Text=scannerOn and "No other players observed yet."
                or "Scanner paused. Click SCAN to start."
            empty.Position=UDim2.fromOffset(6,4)
            empty.Visible=true
        end
        list.CanvasSize=UDim2.fromOffset(0,math.max(65,n*49+10))
    end
    local function fitTabs(parent,tabs,monitorTab)
        table.sort(tabs,function(a,b)
            if a==mountedTab then return false end
            if b==mountedTab then return true end
            return a.AbsolutePosition.X<b.AbsolutePosition.X
        end)
        local layout=parent:FindFirstChildOfClass("UIListLayout")
        local grid=parent:FindFirstChildOfClass("UIGridLayout")
        if layout then
            layout.SortOrder=Enum.SortOrder.LayoutOrder
            for i,b in ipairs(tabs) do b.LayoutOrder=i end
        end
        local width=parent.AbsoluteSize.X
        local left=math.huge
        local right=0
        for _,b in ipairs(tabs) do
            if b~=mountedTab then
                local x=b.AbsolutePosition.X-parent.AbsolutePosition.X
                left=math.min(left,x)
                right=math.max(right,x+b.AbsoluteSize.X)
            end
        end
        if left==math.huge or right<=left then
            left=6;right=width-6
        end
        if width>0 then right=math.min(width-4,math.max(right,width-8)) end
        local total=right-left
        local gap=5
        local w=math.floor((total-(#tabs-1)*gap)/#tabs)
        if grid and w>=44 then
            grid.CellSize=UDim2.new(0,w,0,math.max(27,monitorTab.AbsoluteSize.Y))
            grid.CellPadding=UDim2.fromOffset(gap,0)
        elseif w>=44 then
            for i,b in ipairs(tabs) do
                if not layout then
                    b.Position=UDim2.new(0,math.floor(left+(i-1)*(w+gap)),
                        monitorTab.Position.Y.Scale,monitorTab.Position.Y.Offset)
                end
                b.Size=UDim2.new(0,w,0,math.max(27,monitorTab.AbsoluteSize.Y))
                b.TextSize=math.min(b.TextSize,10)
                b.TextScaled=false
            end
        else
            mountedTab.Position=UDim2.new(0,0,1,4)
            mountedTab.Size=monitorTab.Size
            parent.ClipsDescendants=false
        end
    end
    local function install(gui,main,content,monitor,monitorTab)
        if mountedGui==gui and mountedPage and mountedPage.Parent then return end
        mountedGui=gui;mountedMain=main;mountedContent=content
        local existing=content:FindFirstChild("ScriptWatch")
        if existing then existing:Destroy() end
        local navParent=monitorTab.Parent
        local oldNav=navParent:FindFirstChild("V3R9ScriptWatchTab")
        if oldNav then oldNav:Destroy() end
        local page=Instance.new("ScrollingFrame")
        page.Name="ScriptWatch"
        page.Position=monitor.Position
        page.Size=monitor.Size
        page.ZIndex=monitor.ZIndex+1
        page.BackgroundTransparency=1
        page.BorderSizePixel=0
        page.ScrollBarThickness=5
        page.ScrollBarImageColor3=accent(gui)
        page.CanvasSize=UDim2.fromOffset(0,420)
        page.Visible=false
        page.ClipsDescendants=true
        page.Parent=content
        mountedPage=page

        local card=Instance.new("Frame")
        card.Name="R9WatchSection"
        card.Position=UDim2.fromOffset(8,8)
        card.Size=UDim2.new(1,-20,0,380)
        card.BackgroundColor3=Color3.fromRGB(18,28,43)
        card.BorderSizePixel=0
        card.Parent=page
        rounded(card,11)
        local edge=Instance.new("UIStroke")
        edge.Color=accent(gui)
        edge.Thickness=1.3
        edge.Transparency=0.26
        edge.Parent=card

        heading=text(card,"SCRIPT WATCH  /  MOVEMENT + COMBAT",15,true)
        heading.Position=UDim2.fromOffset(13,9)
        heading.Size=UDim2.new(1,-26,0,26)
        subtitle=text(card,
            "Player movement and replicated animations; not proof of scripts.",11,false)
        subtitle.TextWrapped=true
        subtitle.Position=UDim2.fromOffset(13,37)
        subtitle.Size=UDim2.new(1,-26,0,36)
        scanButton=button(card,"SCAN  ON")
        scanButton.Position=UDim2.fromOffset(13,80)
        scanButton.Size=UDim2.new(0.5,-19,0,34)
        combatButton=button(card,"COMBAT  ON")
        combatButton.Position=UDim2.new(0.5,6,0,80)
        combatButton.Size=UDim2.new(0.5,-19,0,34)
        status=text(card,"Initializing scanner...",11,true)
        status.Position=UDim2.fromOffset(13,122)
        status.Size=UDim2.new(1,-26,0,26)
        list=Instance.new("ScrollingFrame")
        list.Name="R9SuspicionList"
        list.Position=UDim2.fromOffset(13,156)
        list.Size=UDim2.new(1,-26,1,-206)
        list.BackgroundColor3=Color3.fromRGB(10,18,30)
        list.BorderSizePixel=0
        list.ScrollBarThickness=4
        list.CanvasSize=UDim2.fromOffset(0,150)
        list.Parent=card
        rounded(list,8)
        foot=text(card,"Signals may reflect lag, admin commands or legitimate mechanics.",10,false)
        foot.Position=UDim2.new(0,13,1,-45)
        foot.Size=UDim2.new(1,-26,0,34)
        foot.TextWrapped=true
        bind(scanButton.Activated,function()
            scannerOn=not scannerOn
            if scannerOn then lastSample=0 end
            draw()
        end)
        bind(combatButton.Activated,function()
            combatOn=not combatOn
            draw()
        end)

        local nav=button(navParent,"SCRIPT WATCH")
        nav.Name="V3R9ScriptWatchTab"
        nav.Font=monitorTab.Font
        nav.ZIndex=monitorTab.ZIndex+1
        nav.Size=monitorTab.Size
        nav.Position=monitorTab.Position
        nav.BackgroundColor3=monitorTab.BackgroundColor3
        nav.TextColor3=monitorTab.TextColor3
        mountedTab=nav

        local tabs={}
        for _,child in ipairs(navParent:GetChildren()) do
            if child:IsA("TextButton") and
                (knownTabs[tabText(child)] or child==nav) then
                tabs[#tabs+1]=child
            end
        end
        fitTabs(navParent,tabs,monitorTab)

        bind(nav.Activated,function()
            if not alive or not page.Parent then return end
            for _,child in ipairs(content:GetChildren()) do
                if child:IsA("ScrollingFrame") and child~=page then
                    child.Visible=false
                end
            end
            page.Position=monitor.Position
            page.Size=monitor.Size
            page.Visible=true
            page.CanvasPosition=Vector2.zero
            nav.BackgroundColor3=accent(gui)
            nav.TextColor3=Color3.fromRGB(11,23,36)
            print("[VOID HUB V3 WATCH R9] SECTION OPEN")
            draw()
        end)
        for _,native in ipairs(tabs) do
            if native~=nav then
                bind(native.Activated,function()
                    page.Visible=false
                    nav.BackgroundColor3=monitorTab.BackgroundColor3
                    nav.TextColor3=monitorTab.TextColor3
                end)
            end
        end
        bind(gui:GetAttributeChangedSignal("V188ThemeAccent"),function()
            if alive and card.Parent then
                edge.Color=accent(gui)
                draw()
            end
        end)
        gui:SetAttribute("V3ScriptWatchBuild","R10")
        print("[VOID HUB V3 WATCH R10] DEDICATED TAB READY IN " .. gui.Name)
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
                        warn("[VOID HUB V3 WATCH R9] Install error: "..tostring(reason))
                    end
                else
                    attempts=attempts+1
                    if attempts==25 then
                        warn("[VOID HUB V3 WATCH R10] Could not find native MONITOR tab + Abuse page; check GUI structure")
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

local okWatch,watchErr=pcall(function() task.spawn(_voidHubScriptWatchR9) end)
if not okWatch then warn("[VOID HUB V3 WATCH R9] Boot failed: "..tostring(watchErr)) end
local success,result=pcall(run)
if not success then
    warn("[VOID HUB V3 BOOT R4] Core runtime failed: "..tostring(result))
    return
end
print("[VOID HUB V3 BOOT R4] Core returned successfully")
return result
