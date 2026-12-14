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
local function nativeSectionOrder(page)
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
-- R18 MOVEMENT-STYLE PvP / Defense: fix native button overflow and exclude decorative bars.
-- R10-R16 were repeatedly re-positioning and resizing native toggle buttons,
-- input fields and small labels; this made them unreadable. Do not touch
-- button/input size, position, text, font, state or event connections.
-- Move only top-level section headers and cards, with at most two cards per
-- row when the original V2 layout placed them side by side.
local combatOriginal=setmetatable({}, {__mode="k"})
local combatOrdinal=0
local combatText=game:GetService("TextService")

local function combatSnapshot(obj)
    local prior=combatOriginal[obj]
    if prior then return prior end
    combatOrdinal+=1
    prior={
        order=combatOrdinal,
        x=obj.Position.X.Offset,
        y=obj.Position.Y.Offset,
        xScale=obj.Position.X.Scale,
        yScale=obj.Position.Y.Scale,
        width=obj.Size.X.Offset,
        widthScale=obj.Size.X.Scale,
        height=obj.Size.Y.Offset,
        heightScale=obj.Size.Y.Scale
    }
    combatOriginal[obj]=prior
    return prior
end

local function stabilizeCombatPages(page)
    if not alive or not page or not page.Parent then return end
    if page.Name~="Attack" and page.Name~="Defense" then return end
    if not page:IsA("ScrollingFrame") then return end
    local pageWidth=page.AbsoluteSize.X
    if pageWidth<220 then return end
    local usable=math.max(170,pageWidth-24)
    page.ClipsDescendants=true
    page.ScrollingEnabled=true
    page.ScrollingDirection=Enum.ScrollingDirection.Y

    local items={}
    local function isNativeSection(node)
        if not node:IsA("GuiObject") or not node.Visible then return false end
        if node.Name:sub(1,4)=="V3UX" then return false end
        local name=node.Name:lower()
        for _,excluded in ipairs({"quicknavigation","inactivenav",
            "overlay","backdrop","background","tooltip","help",
            "popup","scrim","floating"}) do
            if name:find(excluded,1,true) then return false end
        end
        if node.Position.Y.Scale~=0 or node.Size.Y.Scale~=0
            or node.Size.Y.Offset<1 then return false end
        if node.Size.Y.Offset>1400 and not combatOriginal[node] then
            return false
        end
        -- R18: don't relocate anonymous theme/progress stripes as cards.
        -- Only genuine title text or frames with labeled controls count.
        if node:IsA("Frame") then
            local meaningful=false
            for _,desc in ipairs(node:GetDescendants()) do
                if desc:IsA("GuiObject") and desc.Visible
                    and (desc:IsA("TextLabel") or desc:IsA("TextButton")
                        or desc:IsA("TextBox")) then
                    local title=tostring(desc.Text or "")
                    if desc:IsA("TextBox") then
                        title=title.." "..tostring(desc.PlaceholderText or "")
                    end
                    if title:match("%S") then meaningful=true;break end
                end
            end
            return meaningful
        end
        if node:IsA("TextLabel") then
            return node.Text:match("%S")~=nil
        end
        if node:IsA("TextButton") then
            return node.Text:match("%S")~=nil
        end
        if node:IsA("TextBox") then
            return (node.Text..node.PlaceholderText):match("%S")~=nil
        end
        return false
    end
    for _,node in ipairs(page:GetChildren()) do
        if isNativeSection(node) then
            items[#items+1]={node=node,native=combatSnapshot(node)}
        end
    end
    if #items==0 then return end
    table.sort(items,function(left,right)
        local a,b=left.native,right.native
        if math.abs(a.y-b.y)>3 then return a.y<b.y end
        if left.node.Name=="V1SectionTitle"
            and right.node.Name~="V1SectionTitle" then return true end
        if right.node.Name=="V1SectionTitle"
            and left.node.Name~="V1SectionTitle" then return false end
        if a.x~=b.x then return a.x<b.x end
        return a.order<b.order
    end)

    -- Only repair LONG informational text that otherwise crosses a card
    -- boundary. The movement-style controls themselves remain untouched.
    local function cardHeight(card,width)
        local original=combatSnapshot(card)
        local height=math.max(45,original.height)
        local buttons={}
        local descriptions={}
        for _,child in ipairs(card:GetChildren()) do
            if child:IsA("GuiObject") and child.Visible then
                local native=combatSnapshot(child)
                if child:IsA("TextButton") or child:IsA("TextBox")
                    or child:IsA("ImageButton") then
                    if native.yScale==0 and native.heightScale==0 then
                        buttons[#buttons+1]={x=native.x,y=native.y,
                            w=math.max(24,native.width),
                            h=math.max(16,native.height)}
                    end
                elseif child:IsA("TextLabel") and native.yScale==0
                    and native.heightScale==0 and #child.Text>=52 then
                    descriptions[#descriptions+1]={label=child,native=native}
                end
            end
        end
        table.sort(descriptions,function(a,b)
            if a.native.y~=b.native.y then
                return a.native.y<b.native.y
            end
            return a.native.order<b.native.order
        end)
        local previousTextBottom=0
        for _,entry in ipairs(descriptions) do
            local label,native=entry.label,entry.native
            local x=math.max(8,native.x)
            if x>width-90 then x=10 end
            local available=math.max(105,width-x-12)
            -- Measure description text at its original font size so it
            -- stays readable; no forced 10px fonts or giant buttons.
            local ok,measured=pcall(function()
                return combatText:GetTextSize(label.Text,
                    math.max(9,label.TextSize),label.Font,
                    Vector2.new(available,650))
            end)
            local textH=ok and measured.Y+5 or native.height
            textH=math.max(native.height,math.min(200,textH))
            local y=math.max(8,native.y,previousTextBottom+4)
            for _,button in ipairs(buttons) do
                local horizontal=x<button.x+button.w+4
                    and x+available>button.x-4
                local vertical=y<button.y+button.h+4
                    and y+textH>button.y-4
                if horizontal and vertical then
                    y=math.max(y,button.y+button.h+7)
                end
            end
            label.Position=UDim2.fromOffset(x,math.ceil(y))
            label.Size=UDim2.fromOffset(available,math.ceil(textH))
            label.TextWrapped=true
            label.TextTruncate=Enum.TextTruncate.None
            previousTextBottom=y+textH
            height=math.max(height,previousTextBottom+10)
        end
        local overflow={}
        for _,child in ipairs(card:GetChildren()) do
            if child:IsA("GuiObject") and child.Visible
                and child.Position.Y.Scale==0
                and child.Size.Y.Scale==0 then
                local initial=combatSnapshot(child)
                local isControl=(child:IsA("GuiButton") or child:IsA("TextBox"))
                local childWidth=initial.widthScale*width+initial.width
                local x=initial.xScale*width+initial.x
                    -child.AnchorPoint.X*childWidth
                local outOfBounds=isControl and (x<6 or
                    x+childWidth>width-10)
                if outOfBounds and initial.yScale==0 then
                    overflow[#overflow+1]={node=child,width=childWidth,
                        height=math.max(20,initial.height)}
                else
                    local bottom=child.Position.Y.Offset+child.Size.Y.Offset
                    if bottom>=0 and bottom<1100 then
                        height=math.max(height,bottom+10)
                    end
                end
            end
        end
        -- Keep all existing click handlers, fonts and sizes. Only buttons
        -- still outside a full-width card are placed on additional rows.
        for _,item in ipairs(overflow) do
            local child=item.node
            child.AnchorPoint=Vector2.new(0,0)
            child.Position=UDim2.fromOffset(10,math.ceil(height))
            height=height+item.height+10
        end
        return math.ceil(math.min(1800,height))
    end

    local listLayout=page:FindFirstChildOfClass("UIListLayout")
    if listLayout then
        -- When a native list already owns positions, do not fight it.
        for index,item in ipairs(items) do
            item.node.LayoutOrder=index*10
            if item.node:IsA("Frame") then
                local node=item.node
                local original=item.native
                local w=math.min(usable-8,math.max(170,
                    original.widthScale*pageWidth+original.width))
                node.Size=UDim2.fromOffset(w,cardHeight(node,w))
                node.ClipsDescendants=true
            end
        end
        listLayout.SortOrder=Enum.SortOrder.LayoutOrder
        page.CanvasSize=UDim2.fromOffset(0,
            math.ceil(math.max(page.AbsoluteSize.Y,
            listLayout.AbsoluteContentSize.Y+28)))
        page:SetAttribute("V3CombatLayout","R18-MOVEMENT-STYLE")
        return
    end

    -- R18: measure native buttons and text at the card's intended width.
    -- R17 incorrectly ignored X.Scale, so the right-side APPLY/BRING/JAIL
    -- buttons were clipped even though the parent looked wide enough.
    local function requiredCardWidth(card,nativeWidth)
        local needed=math.max(175,nativeWidth)
        local wide=false
        for _,child in ipairs(card:GetChildren()) do
            if child:IsA("GuiObject") and child.Visible
                and (child:IsA("GuiButton") or child:IsA("TextBox")
                     or (child:IsA("TextLabel") and child.Text:match("%S"))) then
                local origin=combatSnapshot(child)
                local width=math.max(1,origin.widthScale*nativeWidth+origin.width)
                local right=(origin.xScale*nativeWidth+origin.x)
                    +(1-child.AnchorPoint.X)*width
                local left=(origin.xScale*nativeWidth+origin.x)
                    -child.AnchorPoint.X*width
                if right>needed-12 or left<0 then
                    -- Full-width cards preserve the native control sizes
                    -- rather than squeezing two incompatible cards together.
                    wide=true
                end
                needed=math.max(needed,math.ceil(right+12))
            end
        end
        if wide or needed>=usable*0.73 then return usable end
        return math.min(usable,math.max(175,needed))
    end

    local cursorY=10
    local row={}
    local rowNativeY=nil
    local function flushRow()
        if #row==0 then return end
        local totalWidth=0
        for _,item in ipairs(row) do
            totalWidth=totalWidth+item.width
        end
        local gap=12
        local available=usable-gap*(#row-1)
        local scale=totalWidth>available and available/totalWidth or 1
        local x=10
        local maxHeight=0
        for _,item in ipairs(row) do
            local w=math.floor(item.width*scale)
            local node=item.node
            local h=cardHeight(node,w)
            node.AnchorPoint=Vector2.new(0,0)
            node.Position=UDim2.fromOffset(math.ceil(x),math.ceil(cursorY))
            node.Size=UDim2.fromOffset(w,h)
            node.ClipsDescendants=true
            x=x+w+gap
            maxHeight=math.max(maxHeight,h)
        end
        cursorY=cursorY+maxHeight+14
        row={}
        rowNativeY=nil
    end

    for _,item in ipairs(items) do
        local node,native=item.node,item.native
        if node:IsA("Frame") then
            local w=native.widthScale*pageWidth+native.width
            if w<110 then w=node.AbsoluteSize.X end
            w=requiredCardWidth(node,math.min(usable,math.max(165,w)))
            local full=w>=usable*0.70
            if #row>0 and (full or #row>=2
                or math.abs(native.y-rowNativeY)>36
                or row[1].width>=usable*0.70
                or row[1].width+w+12>usable) then
                flushRow()
            end
            row[#row+1]={node=node,width=w}
            if not rowNativeY then rowNativeY=native.y end
            if full then flushRow() end
        else
            flushRow()
            local h=math.max(6,native.height)
            node.AnchorPoint=Vector2.new(0,0)
            node.Position=UDim2.fromOffset(10,math.ceil(cursorY))
            if node.Name=="V1SectionTitle" then
                node.Size=UDim2.fromOffset(usable,h)
                cursorY=cursorY+h+7
            elseif node:IsA("TextLabel") then
                node.Size=UDim2.fromOffset(usable,h)
                cursorY=cursorY+h+5
            else
                -- Rare standalone native controls keep their V2 dimensions.
                cursorY=cursorY+h+9
            end
        end
    end
    flushRow()
    page.CanvasSize=UDim2.fromOffset(0,
        math.ceil(math.max(page.AbsoluteSize.Y,cursorY+14)))
    page:SetAttribute("V3CombatLayout","R18-MOVEMENT-STYLE")
end

-- Give every native category consistent rounded panels without touching callbacks,
-- canvas positions, toggle states, or original Settings colour preferences.
local function polishNativeCards(page,gui)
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
        if node.Name:sub(1,4)~="V3UX" then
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
    chip.Text="ECLIPSE   •   R18"
    chip.TextColor3=a
    chip.Visible=not options.focus
    for _,page in ipairs(pageList(gui)) do
        nativeSectionOrder(page)
        polishNativeCards(page,gui)
        stabilizeCombatPages(page)
        if not decorated[page] then
            decorated[page]=true
            bind(page.ChildAdded,function(node)
                if not alive or not node or node.Name:sub(1,4)=="V3UX" then return end
                task.delay(1,function()
                    if alive and page.Parent then
                        nativeSectionOrder(page)
                        stabilizeCombatPages(page)
                    end
                end)
            end)
            task.delay(3.0,function()
                if alive and page.Parent then
                    nativeSectionOrder(page)
                    if page.Name=="Attack" or page.Name=="Defense" then
                        -- Native positions untouched. Previous automatic
                        -- relocation made controls overlap and disappear.
                        stabilizeCombatPages(page)
                    else
                        settleSectionOverlaps(page)
                    end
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
    gui:SetAttribute("V3UXBuild","ECLIPSE-R18")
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
print("[VOID HUB V3 ECLIPSE] UX R18: native Script Watch section, responsive scanner, improved GUI, compact head, optional owned-game carry events")
