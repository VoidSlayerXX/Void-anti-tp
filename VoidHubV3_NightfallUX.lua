-- V3 N10: dual request formats; existing native Notify UI preserved.
-- VoidHub V3 / ECLIPSE UX R9 FH2 (native Settings and Head UI toggle) (Native Script Watch section + responsive scanner): event-driven carry controls for owned experiences
-- Visual upgrade plus opt-in, cooldown-limited carry handling for games you own.
-- No continuous remote requests, mass targeting, or existing defense changes.
-- Command Me is retired in the V3 startup; this also cleans up an older live instance.
local Players=game:GetService("Players")
local TweenService=game:GetService("TweenService")
local Stats=game:GetService("Stats")
local RunService=game:GetService("RunService")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local me=Players.LocalPlayer
if not me then return end
local env=_G
pcall(function()
    if type(getgenv)=="function" and type(getgenv())=="table" then env=getgenv() end
end)
if type(env.__VOIDHUB_V3_UX_STOP)=="function" then
    pcall(env.__VOIDHUB_V3_UX_STOP)
end
if type(env.__VOIDHUB_V3_BOT_CLEANUP)=="function" then
    pcall(env.__VOIDHUB_V3_BOT_CLEANUP)
    env.__VOIDHUB_V3_BOT_CLEANUP=nil
end

local alive=true
local connections={}
local decorated=setmetatable({}, {__mode="k"})
local introDone=setmetatable({}, {__mode="k"})
local skinned=setmetatable({}, {__mode="k"})
local appliedGui=nil
local movementDockCleanup=nil
local options={focus=false,contrast=false,cleanHead=true,headUI=true,carryAccept=false,carryDecline=false,motionWatch=false,combatWatch=true}
local saved=env.__VOIDHUB_V3_UX_OPTIONS
if type(saved)=="table" then
    for k in pairs(options) do
        if saved[k]~=nil then options[k]=saved[k]==true end
    end
end
local function save() env.__VOIDHUB_V3_UX_OPTIONS=options end

-- V3 ECLIPSE R3: Auto Accept and Auto Decline share one request handler.
-- In owned experiences only, process a genuine incoming request at most once.
-- Never generate requests per Heartbeat or for every player in the server.
local carryLinks={}
local carryLast={}
local carryActive=false
local carryStats={accepted=0,declined=0,stopped=0,skipped=0}
local function carryOwnExperience()
    if RunService:IsStudio() then return true end
    return game.CreatorType==Enum.CreatorType.User
        and game.CreatorId==me.UserId
end
local function carryRemote(name)
    local remote=ReplicatedStorage:FindFirstChild(name)
    return remote and remote:IsA("RemoteEvent") and remote or nil
end
local function carryStop()
    carryActive=false
    for _,connection in ipairs(carryLinks) do
        pcall(function() connection:Disconnect() end)
    end
    table.clear(carryLinks)
    table.clear(carryLast)
end
local function carryAllow(requester,tag)
    if typeof(requester)~="Instance" or not requester:IsA("Player")
        or requester==me or requester.Parent~=Players then
        return false
    end
    local key=tostring(requester.UserId)..":"..tag
    local now=os.clock()
    if now-(carryLast[key] or -math.huge)<0.75 then
        carryStats.skipped+=1
        return false
    end
    carryLast[key]=now
    return true
end
local function carryStart()
    carryStop()
    if not (options.carryAccept or options.carryDecline) then
        return true,"OFF (no carry listeners)"
    end
    if not carryOwnExperience() then
        options.carryAccept=false
        options.carryDecline=false
        save()
        return false,"Only enabled in Studio or experiences owned by this account."
    end
    local incoming=carryRemote("SendRequestGui")
    local accepting=carryRemote("CarryRequest")
    local declining=carryRemote("DeclineRequest")
    local started=carryRemote("CarryStarted")
    local stopping=carryRemote("StopCarry")
    if not incoming then
        return false,"SendRequestGui RemoteEvent not found."
    end
    if options.carryAccept and not accepting then
        return false,"CarryRequest RemoteEvent not found."
    end
    if options.carryDecline and not declining then
        return false,"DeclineRequest RemoteEvent not found."
    end
    carryActive=true
    carryLinks[#carryLinks+1]=incoming.OnClientEvent:Connect(function(requester)
        if not carryActive then return end
        if options.carryAccept and accepting and carryAllow(requester,"accept") then
            local ok=pcall(function()
                -- Server must validate requester identity and consent.
                -- Match payload with the owned game's RemoteEvent contract.
                accepting:FireServer(requester,1,0,1,0,180,0)
            end)
            if ok then carryStats.accepted+=1 end
        elseif options.carryDecline and not options.carryAccept
            and declining and carryAllow(requester,"decline") then
            if pcall(function() declining:FireServer() end) then
                carryStats.declined+=1
            end
        end
    end)
    if started and stopping then
        carryLinks[#carryLinks+1]=started.OnClientEvent:Connect(function(requester)
            if carryActive and options.carryDecline and not options.carryAccept
                and carryAllow(requester,"stop") then
                if pcall(function() stopping:FireServer() end) then
                    carryStats.stopped+=1
                end
            end
        end)
    end
    return true,"Listening for incoming carry requests only."
end

local function bind(signal,callback)
    local con=signal:Connect(callback)
    connections[#connections+1]=con
    return con
end
local function cleanup()
    alive=false
    if type(movementDockCleanup)=="function" then
        pcall(movementDockCleanup)
        movementDockCleanup=nil
    end
    carryStop()
    for _,con in ipairs(connections) do
        pcall(function() con:Disconnect() end)
    end
    table.clear(connections)
    -- Newly created UI elements are owned by the GUI and removed when it unloads.
end
env.__VOIDHUB_V3_UX_STOP=cleanup
local function color(gui)
    local a=gui:GetAttribute("V188ThemeAccent")
    if typeof(a)=="Color3" then return a end
    return Color3.fromRGB(149,202,255)
end
local function light(rgb)
    return rgb.R*0.2126+rgb.G*0.7152+rgb.B*0.0722>0.5
end
local function foreground(bg)
    return light(bg) and Color3.fromRGB(22,28,38)
        or Color3.fromRGB(241,247,255)
end
local function corner(obj,n)
    local c=obj:FindFirstChildOfClass("UICorner")
    if not c then c=Instance.new("UICorner");c.Parent=obj end
    c.CornerRadius=UDim.new(0,n or 11)
    return c
end
local function stroke(obj,name,accent,thickness,transparency)
    local s=obj:FindFirstChild(name)
    if not (s and s:IsA("UIStroke")) then
        s=Instance.new("UIStroke")
        s.Name=name
        s.Parent=obj
    end
    s.Color=accent
    s.Thickness=thickness or 1
    s.Transparency=transparency or 0.5
    return s
end
local function label(parent,name,text,x,y,w,h,size)
    local l=Instance.new("TextLabel")
    l.Name=name;l.BackgroundTransparency=1
    l.Position=UDim2.fromOffset(x,y)
    l.Size=UDim2.fromOffset(w,h)
    l.Text=text;l.Font=Enum.Font.GothamSemibold
    l.TextSize=size or 12;l.TextXAlignment=Enum.TextXAlignment.Left
    l.TextTruncate=Enum.TextTruncate.AtEnd
    l.Parent=parent
    return l
end
local function button(parent,name,caption,x,y,w,h)
    local b=Instance.new("TextButton")
    b.Name=name;b.Text=caption;b.Font=Enum.Font.GothamBold
    b.TextSize=11;b.AutoButtonColor=true
    b.Size=UDim2.fromOffset(w,h)
    b.Position=UDim2.fromOffset(x,y)
    b.BorderSizePixel=0
    b.Parent=parent;corner(b,8)
    return b
end
local function collectRoots()
    local roots,seen={},{}
    local function add(node)
        if node and not seen[node] then seen[node]=true;roots[#roots+1]=node end
    end
    add(me:FindFirstChildOfClass("PlayerGui"))
    pcall(function() add(game:GetService("CoreGui")) end)
    pcall(function() if type(gethui)=="function" then add(gethui()) end end)
    return roots
end
local function isV3Hub(node)
    if not node:IsA("ScreenGui") then return false end
    local name=node.Name:lower():gsub("[^%w]","")
    if not name:find("voidhub",1,true) then return false end
    if name:find("intro",1,true) then return false end
    return node:FindFirstChild("Main",true)~=nil
end
local function isIntro(gui)
    if not gui:IsA("ScreenGui") then return false end
    local n=gui.Name:lower():gsub("[^%w]","")
    return n:find("voidhub",1,true)~=nil and n:find("intro",1,true)~=nil
        or n:find("whitelistintro",1,true)~=nil
        or n:find("privateintro",1,true)~=nil
end
local function decorateIntro(gui)
    if not alive or introDone[gui] or not gui.Parent then return end
    introDone[gui]=true
    local previous=gui:FindFirstChild("V3UXIntroIdentity")
    if previous then previous:Destroy() end
    local main=gui:FindFirstChild("Blackout",true)
    if main and main:IsA("GuiObject") then
        main.BackgroundColor3=Color3.fromRGB(5,8,15)
    end
    local badge=Instance.new("Frame")
    badge.Name="V3UXIntroIdentity"
    badge.AnchorPoint=Vector2.new(1,1)
    badge.Position=UDim2.new(1,-32,1,-28)
    badge.Size=UDim2.fromOffset(250,34)
    badge.BackgroundColor3=Color3.fromRGB(12,19,30)
    badge.BackgroundTransparency=0.12
    badge.BorderSizePixel=0
    badge.Active=false
    badge.ZIndex=200
    badge.Parent=gui
    corner(badge,9)
    stroke(badge,"V3UXIntroStroke",Color3.fromRGB(159,209,255),1,0.28)
    local t=label(badge,"V3UXBuild","VOIDHUB   /   V3 ECLIPSE",14,3,225,28,12)
    t.TextColor3=Color3.fromRGB(229,241,255)
    t.ZIndex=201
    for _,d in ipairs(gui:GetDescendants()) do
        if d:IsA("TextLabel") and (d.Name=="Version" or d.Name=="Edition") then
            d.TextColor3=Color3.fromRGB(185,220,255)
        end
    end
end
local function pageList(gui)
    local content=gui:FindFirstChild("Content",true)
    local pages={}
    if content then
        for _,name in ipairs({"Defense","Attack","Movement","Visual","Monitor","ScriptWatch","Settings"}) do
            local p=content:FindFirstChild(name,true)
            if p and p:IsA("ScrollingFrame") then pages[#pages+1]=p end
        end
    end
    return pages
end
-- R19: the packed V3 GUI reuses V2's original Attack and Defense
-- controls. ECLIPSE's post-load heading reordering, card styling and
-- offset repair were fighting those native positions and causing broken UI.
-- Preserve the native V2 geometry and styling for both combat pages.
local function isNativeCombatPage(page)
    return page and (page.Name=="Attack" or page.Name=="Defense")
        and page:IsA("ScrollingFrame")
end
local function isInsideNativeCombatPage(node)
    local p=node
    while p do
        if isNativeCombatPage(p) then return true end
        p=p.Parent
    end
    return false
end
local function nativeSectionOrder(page)
    if isNativeCombatPage(page) then return end
    if not alive or not page or not page.Parent then return end
    local headings={}
    for _,node in ipairs(page:GetChildren()) do
        if node:IsA("TextLabel") and node.Name=="V1SectionTitle" then
            headings[#headings+1]=node
        end
    end
    table.sort(headings,function(a,b) return a.Position.Y.Offset<b.Position.Y.Offset end)
    for i,h in ipairs(headings) do
        local raw=h.Text:gsub("^%s*%d+[%s%p]*",""):gsub("^%s+","")
        if raw~="" and raw:len()<100 then
            h.Text=string.format("%02d   %s",i,raw)
        end
        h.Font=Enum.Font.GothamBold
        h.TextSize=13
        h.LayoutOrder=i*10
    end
    local lay=page:FindFirstChildOfClass("UIListLayout")
    if lay then
        local nodes={}
        for _,node in ipairs(page:GetChildren()) do
            if node:IsA("GuiObject") and node.Name:sub(1,4)~="V3UX" then
                nodes[#nodes+1]=node
            end
        end
        table.sort(nodes,function(a,b)
            if a.Position.Y.Offset==b.Position.Y.Offset then
                return a.LayoutOrder<b.LayoutOrder
            end
            return a.Position.Y.Offset<b.Position.Y.Offset
        end)
        for i,node in ipairs(nodes) do node.LayoutOrder=i*10 end
        lay.SortOrder=Enum.SortOrder.LayoutOrder
    end
end
local function settleSectionOverlaps(page)
    if isNativeCombatPage(page) then return end
    if not alive or not page or not page.Parent or page:FindFirstChildOfClass("UIListLayout") then return end
    if page.Name=="Movement" then return end -- Native V3 Movement organizer owns these offsets.
    local headings={}
    for _,node in ipairs(page:GetChildren()) do
        if node:IsA("TextLabel") and node.Name=="V1SectionTitle"
            and node.Position.Y.Scale==0 then
            headings[#headings+1]=node
        end
    end
    table.sort(headings,function(a,b) return a.Position.Y.Offset<b.Position.Y.Offset end)
    if #headings<2 then return end
    local moves=0
    for i=1,#headings-1 do
        local here,nextHead=headings[i],headings[i+1]
        local y=here.Position.Y.Offset
        local nextY=nextHead.Position.Y.Offset
        local bottom=y+math.max(25,here.Size.Y.Offset)
        for _,node in ipairs(page:GetChildren()) do
            if node:IsA("GuiObject") and node~=here and node~=nextHead
                and node.Position.Y.Scale==0 and node.Visible
                and node.Name:sub(1,4)~="V3UX"
                and not node.Name:find("QuickNavigation",1,true)
                and not node.Name:find("InactiveNav",1,true) then
                local top=node.Position.Y.Offset
                if top>=y and top<nextY then
                    bottom=math.max(bottom,top+math.max(node.AbsoluteSize.Y,node.Size.Y.Offset))
                end
            end
        end
        local shift=math.ceil(bottom+14-nextY)
        if shift>3 and shift<300 and moves<8 then
            for _,node in ipairs(page:GetChildren()) do
                if node:IsA("GuiObject") and node.Position.Y.Scale==0
                    and node.Position.Y.Offset>=nextY
                    and node.Name:sub(1,4)~="V3UX"
                    and not node.Name:find("QuickNavigation",1,true)
                    and not node.Name:find("InactiveNav",1,true) then
                    local pos=node.Position
                    node.Position=UDim2.new(pos.X.Scale,pos.X.Offset,0,pos.Y.Offset+shift)
                end
            end
            page.CanvasSize=UDim2.new(page.CanvasSize.X.Scale,page.CanvasSize.X.Offset,
                page.CanvasSize.Y.Scale,page.CanvasSize.Y.Offset+shift)
            moves+=1
        end
    end
    if moves>0 then print("[VOID HUB V3 NIGHTFALL] Repaired "..moves.." section gaps in "..page.Name) end
end
-- Give every native category consistent rounded panels without touching callbacks,
-- canvas positions, toggle states, or original Settings colour preferences.
local function polishNativeCards(page,gui)
    if isNativeCombatPage(page) then return end
    local a=color(gui)
    local changed=0
    for _,node in ipairs(page:GetChildren()) do
        if node:IsA("Frame") and node.Name:sub(1,4)~="V3UX"
            and not node.Name:find("QuickNavigation",1,true)
            and not node.Name:find("InactiveNav",1,true)
            and node.Size.Y.Offset>=70
            and (node.Size.X.Offset>=340 or node.Size.X.Scale>=0.60) then
            corner(node,11)
            stroke(node,"V3UXNativeCardEdge",a,1.1,options.focus and 0.93 or 0.77)
            changed+=1
            if changed>=75 then break end
        end
    end
end

-- ECLIPSE R2: visibly re-skin the real V3 screen and native controls, not
-- merely the border. Keep native button callbacks, layout coordinates and
-- all user-custom colour setting mechanisms intact.
local function styleV3Scene(gui,main)
    if not main or not main.Parent then return end
    local accent=color(gui)
    if skinned[main] == accent then return end
    skinned[main]=accent
    main.BackgroundColor3=Color3.fromRGB(9,13,24)
    main.BackgroundTransparency=0
    corner(main,17)
    stroke(main,"V3UXMainEdge",accent,1.9,0.10)
    local gradient=main:FindFirstChild("V3UXEclipseGradient")
    if not gradient then
        gradient=Instance.new("UIGradient")
        gradient.Name="V3UXEclipseGradient"
        gradient.Rotation=126
        gradient.Parent=main
    end
    gradient.Color=ColorSequence.new({
        ColorSequenceKeypoint.new(0,Color3.fromRGB(9,13,24)),
        ColorSequenceKeypoint.new(0.5,Color3.fromRGB(21,26,44)),
        ColorSequenceKeypoint.new(1,Color3.fromRGB(7,10,18))
    })
    local top=main:FindFirstChild("V3UXLightBeam")
    if not top then
        top=Instance.new("Frame")
        top.Name="V3UXLightBeam"
        top.Position=UDim2.new(0,10,0,2)
        top.Size=UDim2.new(1,-20,0,3)
        top.BorderSizePixel=0
        top.BackgroundColor3=accent
        top.BackgroundTransparency=0.08
        top.ZIndex=10
        top.Active=false
        top.Parent=main
        corner(top,3)
        local beam=Instance.new("UIGradient")
        beam.Color=ColorSequence.new({
            ColorSequenceKeypoint.new(0,Color3.fromRGB(110,95,230)),
            ColorSequenceKeypoint.new(0.5,Color3.fromRGB(95,214,255)),
            ColorSequenceKeypoint.new(1,Color3.fromRGB(196,114,255))
        })
        beam.Parent=top
    end
    -- Only revisit existing nodes on a theme or new GUI install: no per-frame UI work.
    for _,node in ipairs(main:GetDescendants()) do
        if node.Name:sub(1,4)~="V3UX"
            and not isInsideNativeCombatPage(node) then
            if node:IsA("ScrollingFrame") then
                node.ScrollBarImageColor3=accent
                if node.BackgroundTransparency<0.95 then
                    node.BackgroundColor3=Color3.fromRGB(13,18,30)
                end
                corner(node,12)
            elseif node:IsA("Frame") and node.Parent and
                (node.Parent:IsA("ScrollingFrame") or node.Parent.Name=="Content")
                and node.Size.Y.Offset>=64 and node.Size.X.Offset>=150 then
                node.BackgroundColor3=Color3.fromRGB(21,28,43)
                corner(node,12)
                stroke(node,"V3UXPanelEdge",accent,0.85,0.78)
                local g=node:FindFirstChild("V3UXPanelGradient")
                if not g then
                    g=Instance.new("UIGradient")
                    g.Name="V3UXPanelGradient"
                    g.Rotation=90
                    g.Parent=node
                end
                g.Color=ColorSequence.new(Color3.fromRGB(24,34,52),Color3.fromRGB(14,19,31))
            elseif node:IsA("TextLabel") and node.Name=="V1SectionTitle" then
                node.Font=Enum.Font.GothamBold
                node.TextColor3=accent
                node.TextSize=14
            elseif node:IsA("TextButton") then
                local caption=node.Text:upper():gsub("%s+","")
                local navigation=(node.Name:lower():find("tab",1,true)~=nil)
                    or caption=="DEFENSE" or caption=="ATTACK"
                    or caption=="MOVEMENT" or caption=="VISUAL"
                    or caption=="MONITOR" or caption=="SETTINGS"
                if navigation and node.Size.Y.Offset>=20 then
                    corner(node,9)
                    node.Font=Enum.Font.GothamBold
                    node.BackgroundColor3=Color3.fromRGB(29,40,60)
                    node.TextColor3=Color3.fromRGB(232,244,255)
                    stroke(node,"V3UXNavStroke",accent,1,0.54)
                elseif node.Size.Y.Offset>=26 and node.Size.Y.Offset<=56 then
                    -- Individual actions stay in place and retain their state colours.
                    corner(node,8)
                end
            end
        end
    end
end

local function styleDock(dock,gui)
    if not dock or not dock.Parent then return end
    local a=color(gui)
    local base=Color3.fromRGB(13,20,30)
    dock.BackgroundColor3=base
    dock.BackgroundTransparency=0.035
    corner(dock,12)
    stroke(dock,"V3UXDockEdge",a,1.4,options.focus and 0.76 or 0.25)
    for _,node in ipairs(dock:GetDescendants()) do
        if node:IsA("TextButton") then
            corner(node,8)
        elseif node:IsA("TextLabel") and node.Name=="DisplayName" then
            node.Font=Enum.Font.GothamBold
            node.TextColor3=options.contrast and Color3.new(1,1,1) or Color3.fromRGB(222,238,255)
        end
    end
end
local function styleHead(popup,gui)
    if not popup or not popup.Parent then return end
    local shell=popup:FindFirstChild("VoidV255HeadMenu",true)
    if not (shell and shell:IsA("Frame")) then return end
    local a=color(gui)
    -- The extra ALL row was part of the old 270px layout.
    -- Remove only the 3 head actions; keep personal Freeze, Gymban, Safe,
    -- Void, Locker, Jail, Friend and Close bound to their native callbacks.
    for _,name in ipairs({"V270BringAll","V270LockerAll","V270JailAll"}) do
        local b=shell:FindFirstChild(name)
        if b and b:IsA("TextButton") then
            b.Visible=false
            b.Active=false
            b.Selectable=false
        end
    end
    popup.Size=UDim2.fromOffset(326,220)
    shell.Size=UDim2.fromOffset(326,220)
    shell.BackgroundColor3=Color3.fromRGB(11,16,28)
    shell.BackgroundTransparency=0.015
    corner(shell,15)
    stroke(shell,"V3UXHeadEdge",a,1.6,0.12)
    local feedback=shell:FindFirstChild("Feedback")
    if feedback and feedback:IsA("TextLabel") then
        feedback.Position=UDim2.fromOffset(12,188)
        feedback.Size=UDim2.fromOffset(300,22)
        feedback.TextSize=10
        feedback.Visible=not options.cleanHead
    end
    local protection=shell:FindFirstChild("Protection")
    if protection then protection.Visible=not options.cleanHead end
    local divider=shell:FindFirstChild("V3UXHeadDivider")
    if not divider then
        divider=Instance.new("Frame")
        divider.Name="V3UXHeadDivider"
        divider.Position=UDim2.fromOffset(12,87)
        divider.Size=UDim2.fromOffset(302,1)
        divider.BorderSizePixel=0
        divider.Active=false
        divider.Parent=shell
    end
    divider.BackgroundColor3=a
    divider.BackgroundTransparency=0.55
    for _,node in ipairs(shell:GetChildren()) do
        if node:IsA("TextButton") and node.Visible then
            corner(node,9)
            if not node:GetAttribute("V3UXStyled") then
                node.BackgroundColor3=Color3.fromRGB(31,43,64)
                node.TextColor3=Color3.fromRGB(242,247,255)
                node.Font=Enum.Font.GothamBold
                node:SetAttribute("V3UXStyled",true)
            end
            stroke(node,"V3UXActionEdge",a,0.8,0.77)
        elseif node:IsA("TextLabel") then
            if node.Name=="DisplayName" then
                node.Font=Enum.Font.GothamBold
                node.TextColor3=Color3.fromRGB(247,251,255)
                node.TextSize=16
            elseif node.Name=="Info" then
                node.TextColor3=Color3.fromRGB(153,215,247)
            elseif options.contrast then
                node.TextColor3=Color3.fromRGB(217,234,250)
            end
        end
    end
    shell:SetAttribute("V3UXStyled",true)
    popup:SetAttribute("V3UXCompact","ECLIPSE-R2")
end
local function findScroll(gui,name)
    -- Find the real category page before searching nested child ScrollingFrames.
    local main=gui:FindFirstChild("Main",true)
    local content=main and main:FindFirstChild("Content")
    if content then
        for _,node in ipairs(content:GetChildren()) do
            if node:IsA("ScrollingFrame") and node.Name:lower()==name:lower() then
                return node
            end
        end
    end
    for _,node in ipairs(gui:GetDescendants()) do
        if node:IsA("ScrollingFrame") and node.Name:lower():find(name:lower(),1,true) then
            return node
        end
    end
end

-- V3 passive movement watch: observations, not proof of scripts.
-- Never reads executor state, fires remotes or interferes with player movement.
local motion={records={},panel=nil,lines=nil,lastDraw=0}
local function motionFlag(rec,key,points,now)
    if now-(rec.cooldowns[key] or -math.huge)<7 then return end
    rec.cooldowns[key]=now
    rec.score=math.min(100,rec.score+points)
    rec.reason=key
    rec.lastSeen=now
end
local function motionPrune(queue,now,window)
    local cut=now-window
    while #queue>0 and queue[1]<cut do table.remove(queue,1) end
    return #queue
end
local function motionClearRecord(rec)
    if rec and rec.animationLink then
        pcall(function() rec.animationLink:Disconnect() end)
        rec.animationLink=nil
    end
end
local function motionReset()
    for _,rec in pairs(motion.records) do motionClearRecord(rec) end
    table.clear(motion.records)
end
-- The client cannot read another player's executor or private input.
-- Combat events below observe only replicated animation playback / block states.
local function motionAnimationKind(track)
    local textValue=""
    local ok=pcall(function()
        textValue=tostring(track.Name or "").." "..tostring(track.Animation and track.Animation.Name or "")
    end)
    if not ok then return "unknown" end
    local n=textValue:lower()
    if n:find("block",1,true) or n:find("guard",1,true)
        or n:find("parry",1,true) or n:find("shield",1,true)
        or n:find("defend",1,true) then return "block" end
    if n:find("punch",1,true) or n:find("attack",1,true)
        or n:find("swing",1,true) or n:find("slash",1,true)
        or n:find("strike",1,true) or n:find("kick",1,true)
        or n:find("jab",1,true) or n:find("melee",1,true)
        or n:find("m1",1,true) then return "attack" end
    if n:find("emote",1,true) or n:find("dance",1,true)
        or n:find("wave",1,true) or n:find("idle",1,true)
        or n:find("walk",1,true) or n:find("run",1,true)
        or n:find("sit",1,true) then return "other" end
    local priority=track.Priority
    if priority==Enum.AnimationPriority.Action
        or priority==Enum.AnimationPriority.Action2
        or priority==Enum.AnimationPriority.Action3
        or priority==Enum.AnimationPriority.Action4 then return "action" end
    return "other"
end
local function motionBlockingState(character,hum)
    -- Only values actually replicated by a game are observable.
    for _,node in ipairs({character,hum}) do
        for _,key in ipairs({"Blocking","IsBlocking","Guarding","IsGuarding"}) do
            if node:GetAttribute(key)==true then return true end
            local flag=node:FindFirstChild(key)
            if flag and flag:IsA("BoolValue") and flag.Value then return true end
        end
    end
    return false
end
local function motionBlockEvent(rec,now)
    local incoming=rec.incomingAttackAt or 0
    local delay=now-incoming
    -- Require repeated reactive timing, never one normal well-timed block.
    if delay>=0 and delay<=0.45
        and incoming>(rec.lastReactionAttackAt or 0) then
        rec.lastReactionAttackAt=incoming
        rec.blockReactions[#rec.blockReactions+1]=now
        if motionPrune(rec.blockReactions,now,14)>=5 then
            motionFlag(rec,"Repeated timed blocks (possible Auto Block)",24,now)
        end
    end
end
local function motionObserveAnimation(player,rec,track)
    if not alive or not options.motionWatch or not options.combatWatch
        or player.Character~=rec.character then return end
    local now=os.clock()
    local kind=motionAnimationKind(track)
    if kind=="block" then
        rec.blockSeen=rec.blockSeen+1
        motionBlockEvent(rec,now)
        return
    end
    if kind~="attack" and kind~="action" then return end
    local root=rec.character:FindFirstChild("HumanoidRootPart")
    if not root then return end
    local nearest=nil
    local nearestDist=12
    local nearbyCount=0
    for _,other in ipairs(Players:GetPlayers()) do
        if other~=player then
            local otherChar=other.Character
            local otherRoot=otherChar and otherChar:FindFirstChild("HumanoidRootPart")
            local otherHum=otherChar and otherChar:FindFirstChildOfClass("Humanoid")
            if otherRoot and otherHum and otherHum.Health>0 then
                local dist=(otherRoot.Position-root.Position).Magnitude
                if dist<=12 then
                    nearbyCount=nearbyCount+1
                    if dist<nearestDist then
                        nearest=other;nearestDist=dist
                    end
                end
            end
        end
    end
    if kind=="action" then
        -- Generic Action priority alone does NOT prove it was an attack.
        if nearbyCount>0 then
            rec.unknownActions[#rec.unknownActions+1]=now
            if motionPrune(rec.unknownActions,now,1.8)>=13 then
                motionFlag(rec,"Very rapid unclassified actions",9,now)
            end
        end
        return
    end
    rec.attackSeen=rec.attackSeen+1
    rec.attacks[#rec.attacks+1]=now
    local rate=motionPrune(rec.attacks,now,1.5)
    if nearest then
        local victim=motion.records[nearest]
        if victim and victim.character==nearest.Character then
            victim.incomingAttackAt=now
        end
    end
    -- High-frequency, named attack animations near several other players:
    -- a *pattern* sometimes seen with Kill Aura, not confirmation of hits.
    if rate>=9 and nearbyCount>=2 then
        motionFlag(rec,"Rapid multi-player attacks (Kill Aura-like)",26,now)
    elseif rate>=8 and nearbyCount>=1 then
        motionFlag(rec,"Unusually rapid attack animations",16,now)
    end
end
local function motionSample()
    if not options.motionWatch then return end
    local now=os.clock()
    local present={}
    for _,p in ipairs(Players:GetPlayers()) do
        if p~=me then
            present[p]=true
            local char=p.Character
            local root=char and char:FindFirstChild("HumanoidRootPart")
            local hum=char and char:FindFirstChildOfClass("Humanoid")
            if root and hum and hum.Health>0 then
                local rec=motion.records[p]
                if not rec or rec.character~=char then
                    motionClearRecord(rec)
                    rec={character=char,score=0,reason="None",lastSeen=0,
                        cooldowns={},steps=0,air=0,pos=nil,when=nil,
                        lastHealth=hum.Health,hitStart=nil,hitUntil=0,postHitFast=0,
                        teleportUntil=0,animator=nil,animationLink=nil,
                        attacks={},unknownActions={},blockReactions={},
                        incomingAttackAt=0,lastReactionAttackAt=0,
                        blocking=false,attackSeen=0,blockSeen=0}
                    motion.records[p]=rec
                end
                -- Attach once per character, not once per frame.
                -- AnimationPlayed is event-driven and has no remote traffic.
                local animator=hum:FindFirstChildOfClass("Animator")
                if options.combatWatch and animator and rec.animator~=animator then
                    motionClearRecord(rec)
                    rec.animator=animator
                    rec.animationLink=bind(animator.AnimationPlayed,function(track)
                        local ok,reason=pcall(motionObserveAnimation,p,rec,track)
                        if not ok then warn("[VOID HUB V3 COMBAT] "..tostring(reason)) end
                    end)
                end
                if options.combatWatch then
                    local isBlocking=motionBlockingState(char,hum)
                    if isBlocking and not rec.blocking then
                        motionBlockEvent(rec,now)
                    end
                    rec.blocking=isBlocking
                end
                -- Health monitoring remains ONLY for the previously requested
                -- post-hit speed check; combat flags above never require damage.

                -- Damage can also come from the map, so this is never proof of a fight.
                if rec.lastHealth and hum.Health < rec.lastHealth-0.25 then
                    if now>(rec.hitUntil or 0) then
                        rec.hitStart=now
                        rec.postHitFast=0
                    end
                    rec.hitUntil=now+3
                end
                rec.lastHealth=hum.Health
                if rec.pos then
                    local dt=now-(rec.when or now)
                    if dt>=0.2 and dt<=0.9 then
                        local delta=root.Position-rec.pos
                        local horizontal=Vector3.new(delta.X,0,delta.Z).Magnitude
                        local speed=horizontal/dt
                        local v=root.AssemblyLinearVelocity
                        local velocity=Vector3.new(v.X,0,v.Z).Magnitude
                        local state=hum:GetState()
                        local excluded=hum.Sit or state==Enum.HumanoidStateType.Seated
                            or state==Enum.HumanoidStateType.Swimming
                            or state==Enum.HumanoidStateType.Climbing
                            or state==Enum.HumanoidStateType.Dead
                        if not excluded then
                            -- One-off ;goto / ;bring / map teleports are expected gameplay.
                            -- Ignore large jumps instead of awarding suspicion points.
                            local sustainedFastCandidate=horizontal>120
                                and math.abs(delta.Y)<60
                                and (velocity>120 or hum.WalkSpeed>70)
                            if horizontal>120 or math.abs(delta.Y)>85 then
                                -- Large single-step jumps are safe to ignore.
                                -- High continuous WalkSpeed or velocity can still be
                                -- evaluated by the post-hit speed test below.
                                if not sustainedFastCandidate then
                                    rec.teleportUntil=now+1.25
                                end
                                rec.steps=0
                            elseif now>(rec.teleportUntil or 0) then
                                if horizontal>12 and horizontal<90 and speed>42
                                    and speed>velocity*1.65+16 then
                                    rec.steps=rec.steps+1
                                else
                                    rec.steps=math.max(0,rec.steps-1)
                                end
                                if rec.steps>=3 then
                                    motionFlag(rec,"TP Walk-like steps",24,now)
                                    rec.steps=0
                                end
                            end
                            -- Only flag speed if it persists AFTER observed damage.
                            -- Ignore a single knockback burst or a one-off teleport.
                            local afterHit=rec.hitStart and now-rec.hitStart>=0.2
                                and now<=(rec.hitUntil or 0)
                            local movementLikeSpeed=(horizontal<120
                                or velocity>70 or hum.WalkSpeed>70)
                            local fastAfterHit=speed>72 and horizontal>10
                                and movementLikeSpeed and math.abs(v.Y)<40
                            if afterHit and fastAfterHit
                                and now>(rec.teleportUntil or 0) then
                                rec.postHitFast=rec.postHitFast+dt
                            else
                                rec.postHitFast=0
                            end
                            if rec.postHitFast>=1.05 then
                                motionFlag(rec,"Speed persisted after damage",30,now)
                                -- A new health drop is needed for another speed warning.
                                rec.postHitFast=0
                                rec.hitStart=nil
                                rec.hitUntil=0
                            end
                            local params=RaycastParams.new()
                            params.FilterType=Enum.RaycastFilterType.Exclude
                            params.FilterDescendantsInstances={char}
                            local floor=workspace:Raycast(root.Position,Vector3.new(0,-12,0),params)
                            local floating=not floor and math.abs(delta.Y)/dt<8
                                and horizontal>2
                                and state~=Enum.HumanoidStateType.Jumping
                            rec.air=floating and (rec.air+dt) or math.max(0,rec.air-dt*2)
                            if rec.air>=3 then
                                motionFlag(rec,"Flight-like movement",22,now)
                                rec.air=0
                            end
                        else
                            rec.steps=0;rec.air=0;rec.postHitFast=0
                        end
                        rec.score=math.max(0,rec.score-dt*0.18)
                    else
                        rec.steps=0;rec.air=0;rec.postHitFast=0
                    end
                end
                rec.pos=root.Position
                rec.when=now
            else
                motionClearRecord(motion.records[p])
                motion.records[p]=nil
            end
        end
    end
    for p,rec in pairs(motion.records) do
        if not present[p] then
            motionClearRecord(rec)
            motion.records[p]=nil
        end
    end
end
local function motionDraw()
    local panel=motion.panel
    if not (panel and panel.Parent and motion.lines and motion.lines.Parent) then return end
    local lines=motion.lines
    for _,child in ipairs(lines:GetChildren()) do
        if child:IsA("TextLabel") then child:Destroy() end
    end
    local results={}
    if options.motionWatch then
        for p,rec in pairs(motion.records) do
            results[#results+1]={name=p.DisplayName,username=p.Name,score=rec.score,
                reason=rec.reason,at=rec.lastSeen}
        end
        table.sort(results,function(a,b) return a.score>b.score end)
    end
    local count=math.min(#results,18)
    if count==0 then
        local msg=label(lines,"V3UXMotionEmpty",
            options.motionWatch and "Scanning... no players sampled yet."
                or "Scanner is off. Enable to observe player movement.",
            8,4,540,24,12)
        msg.TextColor3=Color3.fromRGB(174,195,217)
    else
        for i=1,count do
            local r=results[i]
            local recent=r.at>0 and os.clock()-r.at<90 and r.score>=15
            local state=recent and (r.score>=55 and "HIGH" or "POSSIBLE") or "NO SIGNAL"
            local reason=recent and r.reason or "No suspicious pattern observed"
            local row=label(lines,"V3UXMotionRow"..i,
                string.format("%s (@%s)  |  %s (%.0f/100)  |  %s",
                    r.name:sub(1,16),r.username:sub(1,16),state,r.score,reason),
                8,(i-1)*27+2,100,24,11)
            row.Size=UDim2.new(1,-16,0,24)
            row.TextTruncate=Enum.TextTruncate.AtEnd
            row.TextColor3=recent and (r.score>=55
                and Color3.fromRGB(255,156,150) or Color3.fromRGB(255,215,155))
                or Color3.fromRGB(174,195,217)
        end
    end
    lines.CanvasSize=UDim2.fromOffset(0,math.max(26,count*27+8))
end
local function monitorAddon(gui)
    -- Dedicated Script Watch is owned exclusively by the R10 core module.
    if true then return end
    local page=findScroll(gui,"ScriptWatch") or findScroll(gui,"monitor")
    if not page then return end
    local old=page:FindFirstChild("V3UXMotionWatch")
    if old and decorated[old] then
        motion.panel=old
        motion.lines=old:FindFirstChild("V3UXMotionLines")
        return
    end
    if old then old:Destroy() end
    local card=Instance.new("Frame")
    card.Name="V3UXMotionWatch"
    card.Size=UDim2.new(1,-24,0,352)
    card.BackgroundColor3=Color3.fromRGB(18,27,40)
    card.BorderSizePixel=0
    card.Parent=page
    card.LayoutOrder=-100000 -- first and only full-width card on the dedicated page
    corner(card,12)
    stroke(card,"V3UXMotionEdge",color(gui),1.4,0.25)
    decorated[card]=true
    local heading=label(card,"V3UXMotionTitle","SCRIPT WATCH  /  PLAYER DETECTOR",12,11,100,25,14)
    heading.Size=UDim2.new(1,-24,0,25)
    heading.TextColor3=Color3.fromRGB(236,246,255)
    local toggle=button(card,"V3UXMotionToggle","SCAN: OFF",12,42,100,34)
    toggle.Size=UDim2.new(0.5,-18,0,34)
    local combatToggle=button(card,"V3UXCombatToggle","COMBAT: ON",0,42,100,34)
    combatToggle.Position=UDim2.new(0.5,6,0,42)
    combatToggle.Size=UDim2.new(0.5,-18,0,34)
    local note=label(card,"V3UXMotionNote",
        "Movement and replicated combat patterns; no HP needed for combat.",
        12,87,100,32,11)
    note.Size=UDim2.new(1,-24,0,32)
    note.TextWrapped=true
    note.TextColor3=Color3.fromRGB(174,199,228)
    local scroller=Instance.new("ScrollingFrame")
    scroller.Name="V3UXMotionLines"
    scroller.Position=UDim2.fromOffset(12,120)
    scroller.Size=UDim2.new(1,-24,0,166)
    scroller.CanvasSize=UDim2.fromOffset(0,0)
    scroller.ScrollBarThickness=4
    scroller.BackgroundColor3=Color3.fromRGB(10,17,28)
    scroller.BorderSizePixel=0
    scroller.Parent=card;corner(scroller,8)
    local foot=label(card,"V3UXMotionFoot",
        "Suspicion only. Attack/block animations may not replicate; legitimate combos and lag can look similar. No automatic targeting.",
        12,298,100,42,10)
    foot.Size=UDim2.new(1,-24,0,44)
    foot.TextWrapped=true
    foot.TextColor3=Color3.fromRGB(158,185,212)
    local function paint()
        local a=color(gui)
        toggle.Text=options.motionWatch and "SCAN: ON" or "SCAN: OFF"
        combatToggle.Text=options.combatWatch and "COMBAT: ON" or "COMBAT: OFF"
        combatToggle.BackgroundColor3=options.combatWatch and a or Color3.fromRGB(42,55,73)
        combatToggle.TextColor3=options.combatWatch and foreground(a) or Color3.fromRGB(238,246,255)
        toggle.BackgroundColor3=options.motionWatch and a or Color3.fromRGB(42,55,73)
        toggle.TextColor3=options.motionWatch and foreground(a) or Color3.fromRGB(238,246,255)
        stroke(card,"V3UXMotionEdge",a,1.3,0.25)
    end
    bind(toggle.Activated,function()
        options.motionWatch=not options.motionWatch
        save()
        if not options.motionWatch then motionReset() end
        paint();motionDraw()
    end)
    bind(combatToggle.Activated,function()
        options.combatWatch=not options.combatWatch
        save()
        if not options.combatWatch then
            for _,rec in pairs(motion.records) do
                motionClearRecord(rec)
                rec.animator=nil
                rec.blocking=false
            end
        end
        paint();motionDraw()
    end)
    local function position()
        if not page.Parent or not card.Parent then return end
        local layout=page:FindFirstChildOfClass("UIListLayout")
        if layout then
            card.LayoutOrder=-100000
            page.CanvasSize=UDim2.fromOffset(0,
                math.max(page.CanvasSize.Y.Offset,layout.AbsoluteContentSize.Y+25))
        else
            local bottom=30
            for _,node in ipairs(page:GetChildren()) do
                if node~=card and node:IsA("GuiObject") then
                    bottom=math.max(bottom,node.Position.Y.Offset+
                        math.max(node.AbsoluteSize.Y,node.Size.Y.Offset)+15)
                end
            end
            card.Position=UDim2.fromOffset(9,math.ceil(bottom))
            page.CanvasSize=UDim2.fromOffset(0,
                math.max(page.CanvasSize.Y.Offset,bottom+385))
        end
    end
    motion.panel=card
    motion.lines=scroller
    paint();position();motionDraw()
    task.delay(2,position)
    bind(gui:GetAttributeChangedSignal("V188ThemeAccent"),paint)
end
task.spawn(function()
    while alive do
        if options.motionWatch then
            local ok,err=pcall(motionSample)
            if not ok then warn("[VOID HUB V3 MOTION] "..tostring(err)) end
        end
        if os.clock()-motion.lastDraw>1 then
            motion.lastDraw=os.clock()
            pcall(motionDraw)
        end
        task.wait(0.35)
    end
end)

local function settingsAddon(gui,main)
    local settings=findScroll(gui,"settings")
    if not settings then return end
    local old=settings:FindFirstChild("V3UXControlCenter")
    if old and decorated[old] then return old end
    -- Re-execution disconnects the old button callbacks. Rebuild their card
    -- rather than leaving a visible but unresponsive Settings section behind.
    if old then old:Destroy() end
    local card=Instance.new("Frame")
    card.Name="V3UXControlCenter"
    decorated[card]=true
    card.Size=UDim2.new(1,-24,0,334)
    card.BackgroundColor3=Color3.fromRGB(19,27,39)
    card.BorderSizePixel=0
    card.Parent=settings
    corner(card,12)
    local a=color(gui)
    stroke(card,"V3UXCardEdge",a,1.4,0.25)
    local h=label(card,"V3UXTitle","ECLIPSE   //   CONTROL CENTER",15,10,610,24,15)
    h.TextColor3=Color3.fromRGB(239,247,255)
    local sub=label(card,"V3UXCaption","New interface • Clean player HUD • Memory monitor • Your V3 functions stay intact.",15,36,680,22,11)
    sub.TextColor3=Color3.fromRGB(165,190,215)
    local focus=button(card,"V3UXFocus","FOCUS UI",15,68,148,38)
    local contrast=button(card,"V3UXContrast","CONTRAST",174,68,148,38)
    local head=button(card,"V3UXHeadClean","HEAD DETAILS",333,68,148,38)
    local perf=button(card,"V3UXPerf","CHECK MEMORY",492,68,166,38)
    local info=label(card,"V3UXStatus","ECLIPSE R2  •  Native V3 actions preserved",15,123,645,39,11)
    info.TextWrapped=true
    info.TextColor3=Color3.fromRGB(179,206,235)
    local carryHeading=label(card,"V3UXCarryHeading",
        "CARRY REQUESTS  //  EVENT MODE  (OWNED EXPERIENCES)",15,165,610,22,12)
    carryHeading.TextColor3=Color3.fromRGB(177,218,255)
    local acceptButton=button(card,"V3UXCarryAccept","AUTO ACCEPT: OFF",15,194,210,36)
    local declineButton=button(card,"V3UXCarryDecline","AUTO DECLINE: OFF",236,194,210,36)
    local carryNote=label(card,"V3UXCarryNote",
        "Disabled until you opt in. No heartbeat spam.",15,234,630,30,11)
    carryNote.TextColor3=Color3.fromRGB(165,190,215)
    carryNote.TextWrapped=true
    -- V3 FH1: real overhead Head UI control, not the cosmetic HEAD DETAILS option.
    local headEnable=button(card,"V3UXHeadEnabled","HEAD UI: ON",15,278,206,36)
    local headHint=label(card,"V3UXHeadUIHint",
        "ON = selected player menu above their head. OFF = normal mini/docked UI.",236,275,425,38,11)
    headHint.TextWrapped=true
    headHint.Size=UDim2.fromOffset(430,42)
    headHint.TextColor3=Color3.fromRGB(166,202,237)
    local controls={focus,contrast,head,perf,acceptButton,declineButton,headEnable}
    gui:SetAttribute("V3HeadUIEnabled",options.headUI)
    local function paint()
        local accent=color(gui)
        for _,b in ipairs(controls) do
            b.BackgroundColor3=Color3.fromRGB(34,45,61)
            b.TextColor3=Color3.fromRGB(224,241,255)
        end
        for _,entry in ipairs({
            {control=focus,enabled=options.focus},
            {control=contrast,enabled=options.contrast},
            {control=head,enabled=options.cleanHead},
            {control=headEnable,enabled=options.headUI},
            {control=acceptButton,enabled=options.carryAccept},
            {control=declineButton,enabled=options.carryDecline}
        }) do
            if entry.enabled then
                entry.control.BackgroundColor3=accent
                entry.control.TextColor3=light(accent)
                    and Color3.fromRGB(9,15,24) or Color3.new(1,1,1)
            end
        end
        focus.Text=options.focus and "FOCUS: ON" or "FOCUS: OFF"
        contrast.Text=options.contrast and "CONTRAST: ON" or "CONTRAST: OFF"
        head.Text=options.cleanHead and "HEAD: CLEAN" or "HEAD: FULL"
        headEnable.Text=options.headUI and "HEAD UI: ON" or "HEAD UI: OFF"
        acceptButton.Text=options.carryAccept and "AUTO ACCEPT: ON" or "AUTO ACCEPT: OFF"
        declineButton.Text=options.carryDecline and "AUTO DECLINE: ON" or "AUTO DECLINE: OFF"
        card.BackgroundColor3=main.BackgroundColor3:Lerp(accent,0.07)
        stroke(card,"V3UXCardEdge",accent,1.3,0.25)
    end
    bind(focus.Activated,function()
        options.focus=not options.focus;save();paint()
        info.Text=options.focus and "Focus mode on: quieter chrome; functions stay visible."
            or "Focus mode off: full Nightfall chrome."
        gui:SetAttribute("V3UXRefresh",os.clock())
    end)
    bind(contrast.Activated,function()
        options.contrast=not options.contrast;save();paint()
        info.Text="Contrast preference updated for player panels."
        gui:SetAttribute("V3UXRefresh",os.clock())
    end)
    bind(head.Activated,function()
        options.cleanHead=not options.cleanHead;save();paint()
        info.Text=options.cleanHead and "Compact head menu: ALL buttons removed; individual actions still available."
            or "Compact head menu: extra labels restored, no ALL buttons."
        gui:SetAttribute("V3UXRefresh",os.clock())
    end)
    bind(headEnable.Activated,function()
        options.headUI=not options.headUI
        save()
        gui:SetAttribute("V3HeadUIEnabled",options.headUI)
        if not options.headUI then
            local popup=me.PlayerGui:FindFirstChild("VoidHubV255_HeadPlayerActions")
            if popup and popup:IsA("BillboardGui") then
                popup.Enabled=false
                popup.Adornee=nil
            end
        end
        paint()
        info.Text=options.headUI
            and "Head UI ON: select a player to display their overhead menu."
            or "Head UI OFF: use the dock / mini player controls."
    end)
    bind(perf.Activated,function()
        local ok,mb=pcall(function() return Stats:GetTotalMemoryUsageMb() end)
        info.Text=ok and ("Client memory: "..tostring(math.floor(mb+0.5))..
            " MB. Use a fresh client to compare executor performance.")
            or "Memory reading unavailable in this client."
    end)
    local function setCarryState(field)
        options[field]=not options[field]
        -- Only one response action should run per incoming request.
        if options[field] then
            if field=="carryAccept" then options.carryDecline=false
            else options.carryAccept=false end
        end
        save()
        local ok,message=carryStart()
        carryNote.Text=message
        if not ok then
            options.carryAccept=false;options.carryDecline=false;save()
        end
        paint()
    end
    bind(acceptButton.Activated,function() setCarryState("carryAccept") end)
    bind(declineButton.Activated,function() setCarryState("carryDecline") end)
    if options.carryAccept or options.carryDecline then
        local ok,message=carryStart()
        carryNote.Text=message
        if not ok then paint() end
    end
    local function position()
        if not card.Parent then return end
        local layout=settings:FindFirstChildOfClass("UIListLayout")
        if layout then
            local high=0
            for _,node in ipairs(settings:GetChildren()) do
                if node~=card and node:IsA("GuiObject") then
                    high=math.max(high,node.LayoutOrder)
                end
            end
            card.LayoutOrder=high+50
            layout.SortOrder=Enum.SortOrder.LayoutOrder
            task.defer(function()
                if card.Parent then
                    settings.CanvasSize=UDim2.fromOffset(0,
                        math.max(settings.CanvasSize.Y.Offset,
                        layout.AbsoluteContentSize.Y+28))
                end
            end)
        else
            local bottom=50
            for _,node in ipairs(settings:GetChildren()) do
                if node~=card and node:IsA("GuiObject") then
                    bottom=math.max(bottom,node.Position.Y.Offset+
                        math.max(node.AbsoluteSize.Y,node.Size.Y.Offset)+12)
                end
            end
            card.Position=UDim2.fromOffset(9,math.ceil(bottom))
            settings.CanvasSize=UDim2.fromOffset(0,math.max(settings.CanvasSize.Y.Offset,bottom+320))
        end
    end
    position();task.delay(2,position)
    paint()
    bind(gui:GetAttributeChangedSignal("V188ThemeAccent"),paint)
    return card
end
-- ECLIPSE R8: real seventh category, not a floating overlay or hidden Monitor card.
-- V3 native navigation is kept and Script Watch uses the same Content viewport.
local function scriptWatchSection(gui,main)
    -- Do not create the old R8 tab; R10 installs the real standalone section.
    if true then return nil end
    local content=main:FindFirstChild("Content")
    local monitorPage=content and content:FindFirstChild("Monitor")
    if not (content and monitorPage and monitorPage:IsA("ScrollingFrame")) then
        warn("[VOID HUB V3 ECLIPSE R8] Native Monitor page not found")
        return nil
    end
    -- Move old R7 overlay out of the way on re-execution.
    local oldJump=main:FindFirstChild("V3UXWatchJump")
    if oldJump then oldJump:Destroy() end
    local legacy=monitorPage:FindFirstChild("V3UXMotionWatch")
    if legacy then legacy:Destroy() end

    local page=content:FindFirstChild("ScriptWatch")
    if not (page and page:IsA("ScrollingFrame")) then
        if page then page:Destroy() end
        page=Instance.new("ScrollingFrame")
        page.Name="ScriptWatch"
        page.BackgroundTransparency=1
        page.BorderSizePixel=0
        page.ScrollBarThickness=5
        page.ScrollBarImageColor3=color(gui)
        page.ScrollingDirection=Enum.ScrollingDirection.Y
        page.CanvasSize=UDim2.fromOffset(0,410)
        page.Visible=false
        page.Parent=content
    end
    page.Position=monitorPage.Position
    page.Size=monitorPage.Size
    page.ZIndex=monitorPage.ZIndex
    page.ClipsDescendants=true
    page.ScrollBarImageColor3=color(gui)
    page.CanvasSize=UDim2.fromOffset(0,410)

    -- Match the real Monitor tab instead of guessing sidebar coordinates.
    local monitorTab
    for _,node in ipairs(main:GetDescendants()) do
        if node:IsA("TextButton") and node.Name~="V3UXScriptWatchTab" then
            local caption=(node.Text or ""):upper():gsub("[^%w]","")
            if caption=="MONITOR" and node~=oldJump then
                monitorTab=node
                break
            end
        end
    end
    if not monitorTab then
        warn("[VOID HUB V3 ECLIPSE R8] Native Monitor tab missing; Script Watch is available inside Monitor")
        page:Destroy()
        return nil
    end

    local parent=monitorTab.Parent
    local nav=parent:FindFirstChild("V3UXScriptWatchTab")
    if not (nav and nav:IsA("TextButton") and decorated[nav]) then
        if nav then nav:Destroy() end
        nav=monitorTab:Clone()
        nav.Name="V3UXScriptWatchTab"
        nav.Text="SCRIPT WATCH"
        nav.TextScaled=false
        nav.TextSize=math.min(11,math.max(9,monitorTab.TextSize))
        nav.ZIndex=math.max(monitorTab.ZIndex,15)
        for _,child in ipairs(nav:GetDescendants()) do
            if child:IsA("TextLabel") and child.Text:upper():find("MONITOR",1,true) then
                child.Text="SCRIPT WATCH"
                child.TextSize=math.min(child.TextSize,11)
            end
        end
        nav.Parent=parent
        decorated[nav]=true
        bind(nav.Activated,function()
            if not alive or not page.Parent then return end
            for _,native in ipairs(pageList(gui)) do native.Visible=(native==page) end
            page.Visible=true
            page.CanvasPosition=Vector2.zero
            -- Native quick-navigation overlays are siblings of the category pages.
            -- Hide them only while Script Watch is selected.
            for _,panel in ipairs(content:GetChildren()) do
                if panel:IsA("GuiObject")
                    and panel.Name:find("V1QuickNavigation_",1,true) then
                    panel.Visible=false
                end
            end
            gui:SetAttribute("V3UXActiveSection","ScriptWatch")
            nav.BackgroundColor3=color(gui)
            nav.TextColor3=foreground(color(gui))
            print("[VOID HUB V3 ECLIPSE R8] Script Watch SECTION open")
        end)
        -- When using an existing category tab, return to the original V3 page.
        for _,node in ipairs(parent:GetChildren()) do
            if node:IsA("TextButton") and node~=nav then
                local caption=(node.Text or ""):upper():gsub("[^%w]","")
                if caption=="DEFENSE" or caption=="ATTACK" or caption=="MOVEMENT"
                    or caption=="VISUAL" or caption=="MONITOR" or caption=="SETTINGS" then
                    bind(node.Activated,function()
                        page.Visible=false
                        -- Let native V3 switch its own quick-navigation and sections.
                        gui:SetAttribute("V3UXActiveSection",caption)
                    end)
                end
            end
        end
    end
    nav.Text="SCRIPT WATCH"
    nav.BackgroundColor3=(page.Visible and color(gui)) or monitorTab.BackgroundColor3
    nav.TextColor3=(page.Visible and foreground(color(gui))) or monitorTab.TextColor3
    local navStroke=nav:FindFirstChild("V3UXNavStroke")
    if navStroke and navStroke:IsA("UIStroke") then navStroke.Color=color(gui) end

    local tabs={}
    local valid={DEFENSE=true,ATTACK=true,MOVEMENT=true,VISUAL=true,MONITOR=true,SETTINGS=true,SCRIPTWATCH=true}
    for _,node in ipairs(parent:GetChildren()) do
        if node:IsA("TextButton") then
            local caption=(node.Text or ""):upper():gsub("[^%w]","")
            if valid[caption] then tabs[#tabs+1]=node end
        end
    end
    table.sort(tabs,function(a,b)
        return a.LayoutOrder==b.LayoutOrder
            and a.Position.X.Offset<b.Position.X.Offset
            or a.LayoutOrder<b.LayoutOrder
    end)
    local monitorIndex=table.find(tabs,monitorTab)
    if monitorIndex then
        local navIndex=table.find(tabs,nav)
        if navIndex then table.remove(tabs,navIndex) end
        monitorIndex=table.find(tabs,monitorTab)
        table.insert(tabs,math.min(#tabs+1,monitorIndex+1),nav)
    end
    local layout=parent:FindFirstChildOfClass("UIListLayout")
    local grid=parent:FindFirstChildOfClass("UIGridLayout")
    if layout then
        for i,tab in ipairs(tabs) do tab.LayoutOrder=i end
        if layout.FillDirection==Enum.FillDirection.Horizontal then
            local width=parent.AbsoluteSize.X
            if width<=0 then width=parent.Size.X.Offset end
            local usable=width-12-math.max(0,#tabs-1)*3
            if usable>0 then
                for _,tab in ipairs(tabs) do
                    tab.Size=UDim2.new(0,math.floor(usable/#tabs),tab.Size.Y.Scale,tab.Size.Y.Offset)
                end
            end
        else
            local height=parent.AbsoluteSize.Y
            if height<=0 then height=parent.Size.Y.Offset end
            local usable=height-8-math.max(0,#tabs-1)*3
            local row=math.floor(usable/#tabs)
            if row>=25 then
                for _,tab in ipairs(tabs) do
                    tab.Size=UDim2.new(tab.Size.X.Scale,tab.Size.X.Offset,0,row)
                end
            elseif parent:IsA("ScrollingFrame") then
                parent.CanvasSize=UDim2.new(0,0,0,layout.AbsoluteContentSize.Y+12)
            else
                parent.ClipsDescendants=false
            end
        end
    elseif grid then
        local width=parent.AbsoluteSize.X
        if width>0 then grid.CellSize=UDim2.fromOffset(
            math.max(55,math.floor((width-18)/#tabs)),
            math.max(26,monitorTab.AbsoluteSize.Y)) end
        nav.LayoutOrder=monitorTab.LayoutOrder+1
    else
        -- Native top tabs are absolute-positioned: shrink the row to seven
        -- equal cells, so Settings and the new section do not overlap.
        local width=parent.AbsoluteSize.X
        if width<=0 then width=parent.Size.X.Offset end
        local left=math.huge
        for _,tab in ipairs(tabs) do
            left=math.min(left,tab.Position.X.Offset)
        end
        if left==math.huge then left=6 end
        local available=width-left-8
        if available>100 and #tabs>=6 then
            local cell=available/#tabs
            for i,tab in ipairs(tabs) do
                tab.Position=UDim2.new(0,math.floor(left+(i-1)*cell+2),
                    monitorTab.Position.Y.Scale,monitorTab.Position.Y.Offset)
                tab.Size=UDim2.new(0,math.max(45,math.floor(cell-4)),
                    monitorTab.Size.Y.Scale,monitorTab.Size.Y.Offset)
                tab.TextSize=math.min(tab.TextSize,11)
            end
        else
            nav.Position=monitorTab.Position+UDim2.fromOffset(0,monitorTab.AbsoluteSize.Y+4)
            nav.Size=monitorTab.Size
        end
    end
    print("[VOID HUB V3 ECLIPSE R8] Native Script Watch tab installed")
    return page
end

-- V3 FH2: Put the REAL Head UI switch inside the hub's native SETTINGS
-- panel. Many V3 builds use V188ThemePanel, not a Settings ScrollingFrame.
local function nativeHeadSettingsAddon(gui,main)
    local panel=main:FindFirstChild("V188ThemePanel")
        or gui:FindFirstChild("V188ThemePanel",true)
    if not panel or not panel:IsA("Frame") then return end
    if decorated[panel] and panel:FindFirstChild("V3FH2HeadToggle") then return end
    decorated[panel]=true
    local prevToggle=panel:FindFirstChild("V3FH2HeadToggle")
    if prevToggle then prevToggle:Destroy() end
    local prevLabel=panel:FindFirstChild("V3FH2HeadLabel")
    if prevLabel then prevLabel:Destroy() end

    local status=panel:FindFirstChild("Status")
    if status and status:IsA("TextLabel") then
        status.Position=UDim2.fromOffset(18,522)
        status.Size=UDim2.fromOffset(463,25)
        status.TextSize=10
    end
    local heading=Instance.new("TextLabel")
    heading.Name="V3FH2HeadLabel"
    heading.Text="PLAYER HEAD UI"
    heading.BackgroundTransparency=1
    heading.Position=UDim2.fromOffset(18,486)
    heading.Size=UDim2.fromOffset(272,32)
    heading.TextXAlignment=Enum.TextXAlignment.Left
    heading.Font=Enum.Font.GothamBold
    heading.TextSize=12
    heading.TextColor3=Color3.fromRGB(225,236,248)
    heading.ZIndex=85
    heading.Parent=panel

    local toggle=Instance.new("TextButton")
    toggle.Name="V3FH2HeadToggle"
    toggle.Position=UDim2.fromOffset(302,486)
    toggle.Size=UDim2.fromOffset(178,32)
    toggle.BorderSizePixel=0
    toggle.TextSize=12
    toggle.Font=Enum.Font.GothamBold
    toggle.AutoButtonColor=true
    toggle.ZIndex=86
    toggle.Parent=panel
    corner(toggle,8)
    local outline=Instance.new("UIStroke")
    outline.Thickness=1
    outline.Transparency=0.3
    outline.Parent=toggle

    local function repaint()
        if not alive or not toggle.Parent then return end
        local accent=color(gui)
        toggle.Text=options.headUI and "HEAD UI: ON" or "HEAD UI: OFF"
        toggle.BackgroundColor3=options.headUI and accent
            or Color3.fromRGB(46,56,70)
        toggle.TextColor3=options.headUI and
            (light(accent) and Color3.fromRGB(12,21,30)
                or Color3.fromRGB(245,247,251))
            or Color3.fromRGB(245,247,251)
        outline.Color=accent
    end
    local function setEnabled(value)
        options.headUI=value==true
        save()
        gui:SetAttribute("V3HeadUIEnabled",options.headUI)
        if not options.headUI then
            local popup=me.PlayerGui:FindFirstChild("VoidHubV255_HeadPlayerActions")
            if popup and popup:IsA("BillboardGui") then
                popup.Enabled=false
                popup.Adornee=nil
            end
        end
        repaint()
    end
    bind(toggle.Activated,function() setEnabled(not options.headUI) end)
    bind(gui:GetAttributeChangedSignal("V188ThemeAccent"),repaint)
    bind(gui:GetAttributeChangedSignal("V3HeadUIEnabled"),function()
        local value=gui:GetAttribute("V3HeadUIEnabled")
        if typeof(value)=="boolean" then options.headUI=value;repaint() end
    end)
    gui:SetAttribute("V3HeadUIEnabled",options.headUI)
    repaint()
    print("[VOID HUB V3 FH2] Head UI toggle installed inside native Settings")
end

-- N9: place Invisible/Notify strictly AFTER native Lock Emote.
-- Unlike the N7 floating toolbar, this card scrolls WITH Movement and
-- never covers No Slow, TP Walk, Follow, Orbit or Lock Emote controls.
-- Only this add-on's frame position and Movement CanvasSize are changed.
local movementDockGui=nil
local movementDockFrame=nil
local function installMovementDock(gui,main)
    local content=gui:FindFirstChild("Content",true)
    local movement=content and content:FindFirstChild("Movement",true)
    if not movement or not movement:IsA("ScrollingFrame") then return end
    if movementDockGui==gui and movementDockFrame
        and movementDockFrame.Parent then return end
    if type(movementDockCleanup)=="function" then
        pcall(movementDockCleanup)
        movementDockCleanup=nil
    end
    local former=env.__VOIDHUB_V3_NOTIFY_SAFE_CLEANUP
    if type(former)=="function" then
        pcall(former)
        env.__VOIDHUB_V3_NOTIFY_SAFE_CLEANUP=nil
    end
    -- N7 replaces the invisible end-of-scroll cards, not native controls.
    for _,name in ipairs({"V3InvisibleMovementCard","V3NotifyMovementCard"}) do
        local old=movement:FindFirstChild(name)
        if old then pcall(function() old:Destroy() end) end
    end
    local links={}
    local enabled=true
    local notifyArmed=false
    local startNotifyAllBatch=nil -- initialized after callbacks are installed
    -- V3 C1: selected-recipient carry requests use the PAZ format.
    -- Requests remain manual/cooldown-limited; no automatic request flood.
    local requestMode="recovered"
    local carryMessage="VoidHub Carry Request"
    local allRunning=false
    local allTicket=0
    local lastAll=-math.huge
    local lastAttempt=-math.huge
    local perRecipient={}
    local repeatEnabled=false
    local repeatToken=0
    local dock=Instance.new("Frame")
    dock.Name="V3MovementUtilityDockN8"
    dock.Size=UDim2.fromOffset(302,78)
    dock.BackgroundColor3=Color3.fromRGB(14,20,32)
    dock.BackgroundTransparency=0.08
    dock.BorderSizePixel=0
    dock.ClipsDescendants=true
    dock.ZIndex=8
    dock.Parent=movement
    local cr=Instance.new("UICorner")
    cr.CornerRadius=UDim.new(0,8)
    cr.Parent=dock
    local edge=Instance.new("UIStroke")
    edge.Name="V3UtilityEdge"
    edge.Color=Color3.fromRGB(98,143,183)
    edge.Transparency=0.48
    edge.Parent=dock
    local caption=Instance.new("TextLabel")
    caption.Name="V3MovementUtilityTitle"
    caption.BackgroundTransparency=1
    caption.Position=UDim2.fromOffset(10,7)
    caption.Size=UDim2.new(1,-20,0,22)
    caption.Font=Enum.Font.GothamBold
    caption.TextSize=12
    caption.TextXAlignment=Enum.TextXAlignment.Left
    caption.TextColor3=Color3.fromRGB(175,210,243)
    caption.Text="06   NOTIFY / OPT-IN LOOP"
    caption.ZIndex=9
    caption.Parent=dock
    local function connect(signal,fn)
        local c=signal:Connect(fn)
        links[#links+1]=c
        return c
    end
    local function compactButton(name,title)
        local obj=Instance.new("TextButton")
        obj.Name=name
        obj.Font=Enum.Font.GothamSemibold
        obj.TextSize=11
        obj.TextTruncate=Enum.TextTruncate.AtEnd
        obj.Text=title
        obj.AutoButtonColor=true
        obj.BorderSizePixel=0
        obj.Size=UDim2.fromOffset(138,28)
        obj.ZIndex=57
        obj.Parent=dock
        local rounded=Instance.new("UICorner")
        rounded.CornerRadius=UDim.new(0,6)
        rounded.Parent=obj
        return obj
    end
    local notify=compactButton("NotifyToggle","NOTIFY: OFF")
    local function paint(button,on)
        button.BackgroundColor3=on and Color3.fromRGB(235,239,246)
            or Color3.fromRGB(55,59,69)
        button.TextColor3=on and Color3.fromRGB(28,34,47)
            or Color3.fromRGB(243,245,249)
    end
    paint(notify,false)
    local popup=Instance.new("Frame")
    popup.Name="NotifyRecipientPanel"
    popup.Size=UDim2.fromOffset(302,146)
    popup.Position=UDim2.fromOffset(0,76)
    popup.BorderSizePixel=0
    popup.BackgroundColor3=Color3.fromRGB(18,24,36)
    popup.Visible=false
    popup.ZIndex=59
    popup.Parent=dock
    local popupCorner=Instance.new("UICorner")
    popupCorner.CornerRadius=UDim.new(0,7)
    popupCorner.Parent=popup
    local username=Instance.new("TextBox")
    username.Name="NotifyUsername"
    username.Size=UDim2.fromOffset(184,29)
    username.Position=UDim2.fromOffset(7,10)
    username.Text=""
    username.PlaceholderText="Player username"
    username.ClearTextOnFocus=false
    username.Font=Enum.Font.Gotham
    username.TextSize=12
    username.TextColor3=Color3.fromRGB(29,33,43)
    username.PlaceholderColor3=Color3.fromRGB(106,110,119)
    username.BackgroundColor3=Color3.fromRGB(235,239,246)
    username.BorderSizePixel=0
    username.ZIndex=61
    username.Parent=popup
    local inputCorner=Instance.new("UICorner")
    inputCorner.CornerRadius=UDim.new(0,6)
    inputCorner.Parent=username
    local send=Instance.new("TextButton")
    send.Name="NotifySendOnce"
    send.Position=UDim2.fromOffset(197,10)
    send.Size=UDim2.fromOffset(98,29)
    send.Text="SEND ONCE"
    send.Font=Enum.Font.GothamSemibold
    send.TextSize=11
    send.TextColor3=Color3.fromRGB(242,244,249)
    send.BackgroundColor3=Color3.fromRGB(55,72,92)
    send.BorderSizePixel=0
    send.ZIndex=61
    send.Parent=popup
    local sendCorner=Instance.new("UICorner")
    sendCorner.CornerRadius=UDim.new(0,6)
    sendCorner.Parent=send
    -- V3 C1: PAZ carry-request format is the only outgoing Notify format.
    -- Whether a pop-up appears remains subject to server-side validation.
    local mode=Instance.new("TextButton")
    mode.Name="NotifyRequestMode"
    mode.Position=UDim2.fromOffset(7,44)
    mode.Size=UDim2.fromOffset(288,27)
    mode.Text="MODE: CARRY REQUEST"
    mode.Font=Enum.Font.GothamSemibold
    mode.TextSize=11
    mode.TextColor3=Color3.fromRGB(225,233,244)
    mode.BackgroundColor3=Color3.fromRGB(42,52,70)
    mode.BorderSizePixel=0
    mode.AutoButtonColor=true
    mode.ZIndex=61
    mode.Parent=popup
    local modeCorner=Instance.new("UICorner")
    modeCorner.CornerRadius=UDim.new(0,6)
    modeCorner.Parent=mode
    -- V3 N11: notify all rate-limited, no repeated notification flooding.
    local sendAll=Instance.new("TextButton")
    sendAll.Name="NotifySendAllOnce"
    sendAll.Position=UDim2.fromOffset(7,78)
    sendAll.Size=UDim2.fromOffset(288,27)
    sendAll.Text="SEND ALL ONCE (RATE LIMITED)"
    sendAll.Font=Enum.Font.GothamSemibold
    sendAll.TextSize=11
    sendAll.TextColor3=Color3.fromRGB(243,246,251)
    sendAll.BackgroundColor3=Color3.fromRGB(55,72,92)
    sendAll.BorderSizePixel=0
    sendAll.AutoButtonColor=true
    sendAll.ZIndex=61
    sendAll.Parent=popup
    local sendAllCorner=Instance.new("UICorner")
    sendAllCorner.CornerRadius=UDim.new(0,6)
    sendAllCorner.Parent=sendAll
    -- V3 N14: opt-in repeating reminders, using a separate server-verified
    -- event rather than repeatedly firing the game's RequestPrompt.
    local function addOptInButton(name,title,x)
        local btn=Instance.new("TextButton")
        btn.Name=name
        btn.Text=title
        btn.Font=Enum.Font.GothamSemibold
        btn.TextSize=10
        btn.TextColor3=Color3.fromRGB(243,246,251)
        btn.BackgroundColor3=Color3.fromRGB(55,72,92)
        btn.BorderSizePixel=0
        btn.Position=UDim2.fromOffset(x,111)
        btn.Size=UDim2.fromOffset(142,27)
        btn.AutoButtonColor=true
        btn.ZIndex=61
        btn.Parent=popup
        local rounded=Instance.new("UICorner")
        rounded.CornerRadius=UDim.new(0,6)
        rounded.Parent=btn
        return btn
    end
    local repeatOptIn=addOptInButton("V3RepeatOptIn","REPEAT 60S: OFF",7)
    -- V3 N18: existing Movement Notify uses a single action button and
    -- the target username box; the old request/send/mode controls are hidden.
    username.Parent=dock
    username.Position=UDim2.fromOffset(9,35)
    popup.Visible=false
    send.Visible=false
    mode.Visible=false
    sendAll.Visible=false
    repeatOptIn.Visible=false
    notify.Text="NOTIFY LOOP: OFF"
    print("[VOID HUB V3 NOTIFY N18] One-button opt-in recipient loop installed.")
    -- The native Movement organizer may finish adding Lock Emote AFTER
    -- Nightfall initializes. Re-measure native direct children and keep
    -- this utility card LAST, without moving any existing Movement item.
    -- N9: position strictly AFTER the native Lock Emote card. Before N9
    -- the utility's own previous Y offset could feed back into the native
    -- Movement/Emote bottom calculation and create an enormous blank gap.
    local layout=movement:FindFirstChildOfClass("UIListLayout")
    local adjusting=false
    local function reflow()
        if not enabled or not movement.Parent or not dock.Parent then return end
        if adjusting then return end
        local pageWidth=movement.AbsoluteSize.X
        if pageWidth<170 then return end
        -- N13: keep Notify accessible if Lock Emote has not loaded yet.
        -- Compute the bottom of the LAST native Movement group, excluding
        -- older add-ons and the Notify dock to avoid self-growing blank gaps.
        local emote=movement:FindFirstChild("V314LockEmote")
        local hasEmote=emote and emote:IsA("GuiObject")
            and emote.Parent==movement and emote.Visible
        local fallbackBottom=100
        local fallbackOrder=0
        if not hasEmote then
            local lastHeadingY=nil
            for _,item in ipairs(movement:GetChildren()) do
                if item:IsA("TextLabel") and item.Name=="V1SectionTitle"
                    and item.Visible and item.Position.Y.Scale==0 then
                    lastHeadingY=math.max(lastHeadingY or -math.huge,
                        item.Position.Y.Offset)
                end
            end
            if lastHeadingY then fallbackBottom=lastHeadingY+25 end
            for _,item in ipairs(movement:GetChildren()) do
                if item~=dock and item:IsA("GuiObject")
                    and item.Name~="V3InvisibleMovementCard"
                    and item.Name~="V3NotifyMovementCard"
                    and item.Name~="V3MovementUtilityDockN7" then
                    fallbackOrder=math.max(fallbackOrder,item.LayoutOrder)
                    if item.Visible and item.Position.Y.Scale==0 then
                        local height=item.Size.Y.Scale==0
                            and item.Size.Y.Offset or item.AbsoluteSize.Y
                        if height>0 and height<=650
                            and (not lastHeadingY
                                or item.Position.Y.Offset>=lastHeadingY-2) then
                            fallbackBottom=math.max(fallbackBottom,
                                item.Position.Y.Offset+height)
                        end
                    end
                end
            end
        end
        adjusting=true
        local ok,reason=pcall(function()
            local w=math.floor(math.max(190,pageWidth-24))
            local h=113
            dock.Size=UDim2.fromOffset(w,h)
            username.Parent=dock
            username.Position=UDim2.fromOffset(9,34)
            username.Size=UDim2.fromOffset(w-18,29)
            notify.Position=UDim2.fromOffset(9,72)
            notify.Size=UDim2.fromOffset(w-18,29)
            popup.Visible=false
            send.Visible=false
            mode.Visible=false
            sendAll.Visible=false
            repeatOptIn.Visible=false
            if layout then
                -- Keep the new card AFTER Lock Emote, without modifying
                -- any native card LayoutOrder or position.
                dock.LayoutOrder=hasEmote and emote.LayoutOrder+10
                    or fallbackOrder+10
                layout.SortOrder=Enum.SortOrder.LayoutOrder
            else
                -- Keep the preferred Emote anchor when available; otherwise
                -- position after the final native Movement group.
                local bottom=fallbackBottom
                if hasEmote then
                    local emoteY=emote.Position.Y.Offset+
                        emote.Position.Y.Scale*movement.AbsoluteSize.Y
                    bottom=emoteY+
                        math.max(emote.Size.Y.Offset,emote.AbsoluteSize.Y)
                end
                local destY=math.ceil(bottom+18)
                if dock.Position.Y.Scale~=0 or
                    dock.Position.Y.Offset~=destY then
                    dock.Position=UDim2.fromOffset(10,destY)
                end
            end
            dock.Visible=true
            movement.ScrollingEnabled=true
            -- Recalculate the TRUE content extent, including emote and
            -- utility. Allow shrinking old inflated CanvasSize from N8.
            local extent
            if layout then
                extent=layout.AbsoluteContentSize.Y+22
            else
                extent=dock.Position.Y.Offset+h+24
            end
            extent=math.ceil(math.max(movement.AbsoluteSize.Y,extent))
            if movement.CanvasSize.Y.Scale~=0
                or math.abs(movement.CanvasSize.Y.Offset-extent)>1 then
                movement.CanvasSize=UDim2.new(
                    movement.CanvasSize.X.Scale,
                    movement.CanvasSize.X.Offset,0,extent)
            end
            movement:SetAttribute("V3MovementExtras",
                hasEmote and "N9-AFTER-EMOTE" or "N13-NOTIFY-FALLBACK")
        end)
        adjusting=false
        if not ok then
            warn("[VOID HUB V3 MOVEMENT N9] Emote anchor: "..tostring(reason))
        end
    end
    local pending=false
    local function queueReflow()
        if not enabled or pending then return end
        pending=true
        task.defer(function()
            pending=false
            if enabled then reflow() end
        end)
    end
    -- The previously pasted opt-in helper had a 0.01s spin and no
    -- consent or server implementation. Replace it with a guarded
    -- 60s supervisor; the server performs real consent/rate checks.
    local function reminderRemote()
        local event=ReplicatedStorage:FindFirstChild("VoidHubOptInReminder")
        if event and event:IsA("RemoteEvent") then return event end
        return nil
    end
    local serviceReady=false
    local acknowledgedCount=0
    local localTestMode=false
    local localTestCount=0
    local function paintOptIn()
        -- One-button mode: reflect the actual supervisor state on Notify.
        notifyArmed=repeatEnabled
        notify.Text=repeatEnabled and "NOTIFY LOOP: ON" or "NOTIFY LOOP: OFF"
        paint(notify,repeatEnabled)
        if not repeatEnabled then
            repeatOptIn.Text="REPEAT 60S: OFF"
        elseif localTestMode then
            repeatOptIn.Text="LOCAL TEST 1S: "..localTestCount
        elseif not serviceReady then
            -- The server has not acknowledged delivery support yet.
            repeatOptIn.Text="REPEAT: CONNECTING"
        else
            repeatOptIn.Text="REPEAT ON | SENT "..acknowledgedCount
        end
        paint(repeatOptIn,repeatEnabled)
    end
    local function startOptInReminders()
        repeatToken+=1
        local thisRun=repeatToken
        task.spawn(function()
            while enabled and notifyArmed and repeatEnabled
                and thisRun==repeatToken do
                local event=reminderRemote()
                if not event then
                    repeatEnabled=false
                    paintOptIn()
                    warn("[VOID HUB V3 N16] No server reminder service. Requests cannot be delivered.")
                    return
                end
                if not serviceReady then
                    local ok,reason=pcall(function()
                        event:FireServer("ping")
                    end)
                    if not ok then
                        warn("[VOID HUB V3 N16] Server handshake failed: "..tostring(reason))
                    end
                    for second=1,5 do
                        if not enabled or not notifyArmed or not repeatEnabled
                            or thisRun~=repeatToken then return end
                        if serviceReady then break end
                        task.wait(1)
                    end
                    if not serviceReady then
                        repeatEnabled=false
                        paintOptIn()
                        warn("[VOID HUB V3 N16] No server acknowledgment. Repeat disabled; no delivery was verified.")
                        return
                    end
                end
                -- Re-check the one selected recipient on every round.
                -- Never sweep all players or resend to non-opted-in players.
                local selected=username.Text:lower():gsub("^%s+",""):gsub("%s+$","")
                local target=nil
                for _,other in ipairs(Players:GetPlayers()) do
                    if other~=me and other.Name:lower()==selected then
                        target=other;break
                    end
                end
                if not target or target:GetAttribute("VoidHubOptInReminder")~=true then
                    repeatEnabled=false
                    paintOptIn()
                    warn("[VOID HUB V3 N18] Target left or withdrew opt-in; reminder cycle stopped.")
                    return
                end
                local ok,why=pcall(function()
                    event:FireServer("remind",target.UserId)
                end)
                if not ok then
                    repeatEnabled=false
                    paintOptIn()
                    warn("[VOID HUB V3 N18] Reminder attempt failed: "..tostring(why))
                    return
                end
                print("[VOID HUB V3 N18] Opt-in reminder attempted for @"
                    ..target.Name.."; server-verified count "..acknowledgedCount)
                -- Revisit the same opted-in recipients in later rounds.
                for second=1,60 do
                    if not enabled or not notifyArmed or not repeatEnabled
                        or thisRun~=repeatToken then return end
                    task.wait(1)
                end
            end
        end)
    end
    -- Fast mode is a local-only diagnostic. It never calls FireServer
    -- and never creates a RequestPrompt to another player.
    local function startLocalRepeatTest()
        repeatToken+=1
        local ticket=repeatToken
        local selected=username.Text:lower():gsub("^%s+",""):gsub("%s+$","")
        local target=nil
        if selected~="" then
            for _,candidate in ipairs(Players:GetPlayers()) do
                if candidate.Name:lower()==selected then
                    target=candidate
                    break
                end
            end
            if not target then
                repeatOptIn.Text="TEST: USER NOT FOUND"
                paint(repeatOptIn,false)
                warn("[VOID HUB V3 N17] Local test username is not in this server.")
                return
            end
        else
            target=me -- Safe default if no username is entered.
        end
        localTestMode=true
        localTestCount=0
        repeatEnabled=true
        serviceReady=false
        paintOptIn()
        task.spawn(function()
            while enabled and notifyArmed and repeatEnabled
                and localTestMode and ticket==repeatToken do
                if target.Parent~=Players then
                    warn("[VOID HUB V3 N17] Local test target left the server.")
                    break
                end
                localTestCount+=1
                paintOptIn()
                -- Count one simulated pass; no RemoteEvent is fired.
                task.wait(1)
            end
            if enabled and localTestMode and ticket==repeatToken then
                repeatEnabled=false
                localTestMode=false
                paintOptIn()
            end
        end)
        print("[VOID HUB V3 N17] Started 1-second LOCAL-ONLY simulation for @"
            ..target.Name.."; no requests will be sent.")
    end
    local receiver=reminderRemote()
    if receiver then
        connect(receiver.OnClientEvent,function(action,value)
            if not enabled then return end
            if action=="service_ready" then
                serviceReady=true
                paintOptIn()
                return
            elseif action=="service_denied" then
                repeatEnabled=false
                repeatToken+=1
                serviceReady=false
                paintOptIn()
                repeatOptIn.Text="REPEAT: NO PERMISSION"
                warn("[VOID HUB V3 N16] Server rejected this sender. Only the place owner or Studio test can send.")
                return
            elseif action=="reminder_sent" then
                if repeatEnabled and serviceReady then
                    acknowledgedCount+=1
                    paintOptIn()
                    print("[VOID HUB V3 N16] Server forwarded reminder to user ID "..tostring(value))
                end
                return
            end
            if action~="reminder"
                or me:GetAttribute("VoidHubOptInReminder")~=true then return end
            pcall(function()
                game:GetService("StarterGui"):SetCore("SendNotification",{
                    Title="VoidHub V3 reminder",
                    Text="Reminder from "..tostring(value),
                    Duration=4
                })
            end)
        end)
    end
    connect(repeatOptIn.Activated,function()
        if not enabled then return end
        if repeatEnabled then
            repeatEnabled=false
            repeatToken+=1
            localTestMode=false
            localTestCount=0
            serviceReady=false
            paintOptIn()
            return
        end
        if not notifyArmed then
            warn("[VOID HUB V3 N16] Turn NOTIFY ON first.")
            return
        end
        if not reminderRemote() then
            startLocalRepeatTest()
            return
        end
        localTestMode=false
        repeatEnabled=true
        acknowledgedCount=0
        serviceReady=false
        paintOptIn()
        startOptInReminders()
    end)
    paintOptIn()
    connect(notify.Activated,function()
        if not enabled then return end
        if repeatEnabled then
            repeatEnabled=false
            notifyArmed=false
            repeatToken+=1
            localTestMode=false
            serviceReady=false
            paintOptIn()
            print("[VOID HUB V3 N18] Opt-in reminder cycle OFF.")
            return
        end
        local selected=username.Text:lower():gsub("^%s+",""):gsub("%s+$","")
        local recipient=nil
        for _,candidate in ipairs(Players:GetPlayers()) do
            if candidate~=me and candidate.Name:lower()==selected then
                recipient=candidate;break
            end
        end
        if not recipient then
            warn("[VOID HUB V3 N18] Enter the exact username of a player in your server.")
            notify.Text="ENTER EXACT USERNAME"
            task.delay(1.8,function() if enabled and not repeatEnabled then paintOptIn() end end)
            return
        end
        if recipient:GetAttribute("VoidHubOptInReminder")~=true then
            warn("[VOID HUB V3 N18] Recipient must opt in before reminders are sent.")
            notify.Text="PLAYER NOT OPTED IN"
            task.delay(1.8,function() if enabled and not repeatEnabled then paintOptIn() end end)
            return
        end
        if not reminderRemote() then
            warn("[VOID HUB V3 N18] Server reminder service missing. No popup loop can run.")
            notify.Text="SERVER REMINDER UNAVAILABLE"
            task.delay(2,function() if enabled and not repeatEnabled then paintOptIn() end end)
            return
        end
        acknowledgedCount=0
        serviceReady=false
        localTestMode=false
        notifyArmed=true
        repeatEnabled=true
        paintOptIn()
        startOptInReminders()
        print("[VOID HUB V3 N18] Single-target opt-in reminder supervisor ON for @"..recipient.Name)
    end)
    connect(mode.Activated,function()
        if enabled and notifyArmed then
            print("[VOID HUB V3 NOTIFY C1] PAZ carry request format active; one-shot sends only")
        end
    end)
    connect(send.Activated,function()
        if not enabled or not notifyArmed or allRunning then return end
        local value=username.Text:lower():gsub("^%s+",""):gsub("%s+$","")
        local target=nil
        for _,other in ipairs(Players:GetPlayers()) do
            if other~=me and other.Name:lower()==value then
                target=other;break
            end
        end
        if not target then
            warn("[VOID HUB V3 MOVEMENT N7] Enter an exact player username in this server.")
            return
        end
        local now=os.clock()
        if now-lastAttempt<30 then
            warn("[VOID HUB V3 MOVEMENT N7] Global cooldown: "..math.ceil(30-(now-lastAttempt)).."s")
            return
        end
        if now-(perRecipient[target.UserId] or -math.huge)<0.1 then
            warn("[VOID HUB V3 MOVEMENT N7] Player cooldown: 0.1 seconds.")
            return
        end
        local remote=ReplicatedStorage:FindFirstChild("RequestPrompt",true)
        if not remote or not remote:IsA("RemoteEvent") then
            warn("[VOID HUB V3 MOVEMENT N7] RequestPrompt remote unavailable.")
            return
        end
        -- PAZ carry-request payload, sent only on a direct user action.
        local selectedMode=requestMode
        local ok,reason=pcall(function()
            remote:FireServer(70932517024004,carryMessage,target,
                0,0.75,-1.5,0,0,0)
        end)
        if ok then
            lastAttempt=now
            perRecipient[target.UserId]=now
            print("[VOID HUB V3 NOTIFY N10] "..selectedMode
                .." request attempted to @"..target.Name
                .."; recipient delivery unconfirmed.")
            send.Text="ATTEMPTED"
            task.delay(1,function()
                if enabled and send.Parent then send.Text="SEND ONCE" end
            end)
        else
            warn("[VOID HUB V3 NOTIFY N10] "
                ..selectedMode.." request failed: "..tostring(reason))
        end
    end)
    -- One request per other player, spaced out, never an automatic loop.
    -- Each recipient retains the existing 0.1s cooldown and the entire
    -- all-player batch has a separate 30s cooldown.
    startNotifyAllBatch=function()
        if not enabled or not notifyArmed or allRunning then return end
        local now=os.clock()
        if now-lastAttempt<0.1 then
            warn("[VOID HUB V3 NOTIFY N11] Wait for global cooldown.")
            return
        end
        if now-lastAll<30 then
            warn("[VOID HUB V3 NOTIFY N11] All-player batch cooldown active.")
            return
        end
        local remote=ReplicatedStorage:FindFirstChild("RequestPrompt",true)
        if not remote or not remote:IsA("RemoteEvent") then
            warn("[VOID HUB V3 NOTIFY N11] RequestPrompt remote unavailable.")
            return
        end
        local recipients={}
        for _,other in ipairs(Players:GetPlayers()) do
            if other~=me and other.Parent==Players
                and now-(perRecipient[other.UserId] or -math.huge)>=0.1 then
                recipients[#recipients+1]=other
            end
        end
        if #recipients==0 then
            warn("[VOID HUB V3 NOTIFY N11] No eligible recipients.")
            return
        end
        allRunning=true
        allTicket+=1
        local ticket=allTicket
        local chosenMode=requestMode
        lastAll=now
        lastAttempt=now
        sendAll.Text="SENDING 0/"..#recipients
        task.spawn(function()
            local attempted=0
            for _,target in ipairs(recipients) do
                if not enabled or not notifyArmed
                    or not allRunning or ticket~=allTicket then break end
                if target.Parent==Players then
                    local ok,why=pcall(function()
                        remote:FireServer(70932517024004,carryMessage,
                            target,0,0.75,-1.5,0,0,0)
                    end)
                    if ok then
                        perRecipient[target.UserId]=os.clock()
                        attempted+=1
                    else
                        warn("[VOID HUB V3 NOTIFY N11] Request error @"
                            ..target.Name..": "..tostring(why))
                    end
                end
                if enabled and sendAll.Parent and ticket==allTicket then
                    sendAll.Text="ATTEMPTED "..attempted.."/"..#recipients
                end
                task.wait(1) -- 1 second between recipients, not continuous spam.
            end
            if enabled and ticket==allTicket then
                allRunning=false
                if sendAll.Parent then sendAll.Text="SEND ALL ONCE (RATE LIMITED)" end
                print("[VOID HUB V3 NOTIFY N11] "
                    ..attempted.." requests attempted; delivery unconfirmed.")
            end
        end)
    end
    connect(sendAll.Activated,function()
        if type(startNotifyAllBatch)=="function" then startNotifyAllBatch() end
    end)
    connect(movement.ChildAdded,function(child)
        if child~=dock and child:IsA("GuiObject") then
            task.delay(0.25,queueReflow)
        end
    end)
    connect(movement:GetPropertyChangedSignal("AbsoluteSize"),queueReflow)
    connect(movement:GetPropertyChangedSignal("CanvasSize"),queueReflow)
    -- If the packed native Movement organizer shifts a section after we
    -- mount, put only our card back below the final native item.
    connect(dock:GetPropertyChangedSignal("Position"),queueReflow)
    if layout then
        connect(layout:GetPropertyChangedSignal("AbsoluteContentSize"),queueReflow)
    end
    -- Delayed native Lock Emote/Movement sections can arrive after startup.
    task.defer(queueReflow)
    task.delay(2,queueReflow)
    task.delay(6,queueReflow)
    movementDockGui=gui
    movementDockFrame=dock
    movementDockCleanup=function()
        enabled=false
        allTicket+=1
        allRunning=false
        repeatEnabled=false
        repeatToken+=1
        localTestMode=false
        for _,c in ipairs(links) do pcall(function() c:Disconnect() end) end
        if dock and dock.Parent then pcall(function() dock:Destroy() end) end
        movementDockGui=nil
        movementDockFrame=nil
    end
    movement:SetAttribute("V3MovementExtras","N9-WAITING-FOR-EMOTE")
    print("[VOID HUB V3 MOVEMENT N9] Utility follows native Lock Emote with stable spacing.")
end

local function install(gui)
    if not alive or not gui or not gui.Parent then return end
    local main=gui:FindFirstChild("Main",true)
    if not (main and main:IsA("GuiObject")) then return end
    if appliedGui~=gui then
        appliedGui=gui
        decorated=setmetatable({}, {__mode="k"})
        print("[VOID HUB V3 NIGHTFALL] Applying refreshed V3 UI to "..gui.Name)
    end
    local a=color(gui)
    styleV3Scene(gui,main)
    local rail=main:FindFirstChild("V3UXSideRail")
    if not rail then
        rail=Instance.new("Frame")
        rail.Name="V3UXSideRail"
        rail.Position=UDim2.new(0,0,0,74)
        rail.Size=UDim2.new(0,3,1,-80)
        rail.BorderSizePixel=0
        rail.BackgroundTransparency=0.15
        rail.Active=false
        rail.ZIndex=3
        rail.Parent=main
        corner(rail,3)
    end
    rail.BackgroundColor3=a
    rail.Visible=not options.focus
    local chip=main:FindFirstChild("V3UXEditionChip")
    if not chip then
        chip=label(main,"V3UXEditionChip","ECLIPSE   •   V3.3",0,0,150,22,11)
        chip.Position=UDim2.new(0.5,-70,0,12)
        chip.TextXAlignment=Enum.TextXAlignment.Center
        chip.ZIndex=10
    end
    chip.Text="ECLIPSE   •   R22"
    chip.TextColor3=a
    chip.Visible=not options.focus
    for _,page in ipairs(pageList(gui)) do
        -- N7: Movement controls are a fixed, visible compact dock.
        -- The scroll-to-bottom N3-N6 installers are retired here.
        if page.Name=="Movement" then
            env.__VOIDHUB_V3_NATIVE_MOVEMENT_PAGE=page
            installMovementDock(gui,main)
        end
        nativeSectionOrder(page)
        polishNativeCards(page,gui)
        if not decorated[page] then
            decorated[page]=true
            bind(page.ChildAdded,function(node)
                if not alive or not node or node.Name:sub(1,4)=="V3UX" then return end
                task.delay(1,function()
                    if alive and page.Parent then
                        nativeSectionOrder(page)
                    end
                end)
            end)
            task.delay(3.0,function()
                if alive and page.Parent then
                    nativeSectionOrder(page)
                    settleSectionOverlaps(page)
                end
            end)
        end
    end
    settingsAddon(gui,main)
    nativeHeadSettingsAddon(gui,main)
    local scriptPage=scriptWatchSection(gui,main)
    monitorAddon(gui)
    if scriptPage and not decorated[scriptPage] then
        decorated[scriptPage]=true
        bind(scriptPage:GetPropertyChangedSignal("Size"),function()
            if alive and scriptPage.Parent then scriptPage.CanvasSize=UDim2.fromOffset(0,410) end
        end)
    end
    local dock=main:FindFirstChild("VoidHubV117_DockedPlayerProfile",true)
    if dock then styleDock(dock,gui) end
    for _,root in ipairs(collectRoots()) do
        local popup=root:FindFirstChild("VoidHubV255_HeadPlayerActions",true)
        if popup then styleHead(popup,gui) end
    end
    if not decorated[gui] then
        decorated[gui]=true
        bind(gui:GetAttributeChangedSignal("V188ThemeAccent"),function()
            if alive then task.defer(install,gui) end
        end)
        bind(gui:GetAttributeChangedSignal("V3UXRefresh"),function()
            if alive then task.defer(install,gui) end
        end)
        bind(gui.DescendantAdded,function(node)
            if node.Name=="VoidHubV117_DockedPlayerProfile"
                or node.Name=="VoidHubV255_HeadPlayerActions" then
                task.delay(0.1,function()
                    if alive then install(gui) end
                end)
            end
        end)
    end
    gui:SetAttribute("V3UXBuild","NATIVE-COMBAT-R22")
    gui:SetAttribute("V3NativeCombatLayout",true)
end
local function sweep()
    if not alive then return end
    local best=nil
    local score=-1
    local function consider(node)
        if not node:IsA("ScreenGui") then return end
        if isIntro(node) then decorateIntro(node) end
        if isV3Hub(node) then
            local main=node:FindFirstChild("Main",true)
            local n=(main.Visible and 10 or 0)+(node.Enabled and 5 or 0)
            if n>score then score=n;best=node end
        end
    end
    for _,root in ipairs(collectRoots()) do
        consider(root)
        for _,node in ipairs(root:GetChildren()) do
            consider(node)
            if not node:IsA("ScreenGui") then
                for _,child in ipairs(node:GetChildren()) do consider(child) end
            end
        end
    end
    if best then install(best) end
end
task.spawn(function()
    while alive do
        local ok,err=pcall(sweep)
        if not ok then
            warn("[VOID HUB V3 NIGHTFALL] GUI refresh: "..tostring(err))
        end
        task.wait(appliedGui and 2.5 or 0.5)
    end
end)
print("[VOID HUB V3 ECLIPSE] UX R22 (native combat + stable Movement bottom): native Script Watch section, responsive scanner, improved GUI, compact head, optional owned-game carry events")
