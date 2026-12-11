-- VoidHub V3 / NIGHTFALL UX R1
-- Cosmetic and layout-only. Never touches combat remotes, permissions, or movement.
-- Command Me is retired in the V3 startup; this also cleans up an older live instance.
local Players=game:GetService("Players")
local TweenService=game:GetService("TweenService")
local Stats=game:GetService("Stats")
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
local appliedGui=nil
local options={focus=false,contrast=false,cleanHead=false}
local saved=env.__VOIDHUB_V3_UX_OPTIONS
if type(saved)=="table" then
    for k in pairs(options) do options[k]=saved[k]==true end
end
local function save() env.__VOIDHUB_V3_UX_OPTIONS=options end
local function bind(signal,callback)
    local con=signal:Connect(callback)
    connections[#connections+1]=con
    return con
end
local function cleanup()
    alive=false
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
    local t=label(badge,"V3UXBuild","VOIDHUB   /   V3 NIGHTFALL",14,3,225,28,12)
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
        for _,name in ipairs({"Defense","Attack","Movement","Visual","Monitor","Settings"}) do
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
    shell.BackgroundColor3=Color3.fromRGB(10,16,26)
    shell.BackgroundTransparency=0.025
    corner(shell,14)
    stroke(shell,"V3UXHeadEdge",a,1.65,options.focus and 0.7 or 0.16)
    local initialStyle=not shell:GetAttribute("V3UXStyled")
    for _,node in ipairs(shell:GetChildren()) do
        if node:IsA("TextButton") then
            -- Paint only once: native on/off button states must retain their live colours.
            if initialStyle then
                node.BackgroundColor3=Color3.fromRGB(26,37,52)
                node.TextColor3=Color3.fromRGB(236,245,255)
                corner(node,8)
            end
        elseif node:IsA("TextLabel") then
            if node.Name=="DisplayName" then
                node.Font=Enum.Font.GothamBold
                node.TextColor3=Color3.fromRGB(245,250,255)
            elseif options.contrast then
                node.TextColor3=Color3.fromRGB(220,234,250)
            end
            if node.Name=="Feedback" or node.Name=="Protection" then
                node.Visible=not options.cleanHead
            end
        end
    end
    shell:SetAttribute("V3UXStyled",true)
end
local function findScroll(gui,name)
    for _,node in ipairs(gui:GetDescendants()) do
        if node:IsA("ScrollingFrame") and node.Name:lower():find(name:lower(),1,true) then
            return node
        end
    end
end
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
    card.Size=UDim2.new(1,-24,0,184)
    card.BackgroundColor3=Color3.fromRGB(19,27,39)
    card.BorderSizePixel=0
    card.Parent=settings
    corner(card,12)
    local a=color(gui)
    stroke(card,"V3UXCardEdge",a,1.4,0.25)
    local h=label(card,"V3UXTitle","NIGHTFALL   //   CONTROL CENTER",15,10,610,24,15)
    h.TextColor3=Color3.fromRGB(239,247,255)
    local sub=label(card,"V3UXCaption","Customise your HUD and check performance without touching combat.",15,36,680,22,11)
    sub.TextColor3=Color3.fromRGB(165,190,215)
    local focus=button(card,"V3UXFocus","FOCUS UI",15,68,148,38)
    local contrast=button(card,"V3UXContrast","CONTRAST",174,68,148,38)
    local head=button(card,"V3UXHeadClean","HEAD DETAILS",333,68,148,38)
    local perf=button(card,"V3UXPerf","CHECK MEMORY",492,68,166,38)
    local info=label(card,"V3UXStatus","V3 NIGHTFALL  •  Original functions preserved",15,123,645,39,11)
    info.TextWrapped=true
    info.TextColor3=Color3.fromRGB(179,206,235)
    local controls={focus,contrast,head,perf}
    local function paint()
        local accent=color(gui)
        for _,b in ipairs(controls) do
            b.BackgroundColor3=Color3.fromRGB(34,45,61)
            b.TextColor3=Color3.fromRGB(224,241,255)
        end
        for _,entry in ipairs({
            {control=focus,enabled=options.focus},
            {control=contrast,enabled=options.contrast},
            {control=head,enabled=options.cleanHead}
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
        info.Text=options.cleanHead and "Clean head UI: name, HP and actions; extra labels hidden."
            or "Full head UI: feedback and protection labels restored."
        gui:SetAttribute("V3UXRefresh",os.clock())
    end)
    bind(perf.Activated,function()
        local ok,mb=pcall(function() return Stats:GetTotalMemoryUsageMb() end)
        info.Text=ok and ("Client memory: "..tostring(math.floor(mb+0.5))..
            " MB. Use a fresh client to compare executor performance.")
            or "Memory reading unavailable in this client."
    end)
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
            settings.CanvasSize=UDim2.fromOffset(0,math.max(settings.CanvasSize.Y.Offset,bottom+210))
        end
    end
    position();task.delay(2,position)
    paint()
    bind(gui:GetAttributeChangedSignal("V188ThemeAccent"),paint)
    return card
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
    corner(main,14)
    stroke(main,"V3UXMainEdge",a,1.7,options.focus and 0.8 or 0.30)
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
        chip=label(main,"V3UXEditionChip","NIGHTFALL   •   V3.1",0,0,150,22,11)
        chip.Position=UDim2.new(0.5,-70,0,12)
        chip.TextXAlignment=Enum.TextXAlignment.Center
        chip.ZIndex=10
    end
    chip.TextColor3=a
    chip.Visible=not options.focus
    for _,page in ipairs(pageList(gui)) do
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
    gui:SetAttribute("V3UXBuild","NIGHTFALL-R1")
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
print("[VOID HUB V3 NIGHTFALL] UX R1 loaded; original combat/defense untouched, Command Me cleanup requested")
