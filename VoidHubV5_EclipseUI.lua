-- VOIDHUB V5 / ECLIPSE UI R1
-- Visual-only rework of the original V3 screens. Native callbacks remain on
-- original controls. No gameplay remotes or whitelist logic are modified.
local Players=game:GetService("Players")
local TweenService=game:GetService("TweenService")
local UIS=game:GetService("UserInputService")
local player=Players.LocalPlayer
if not player then return end
local playerGui=player:WaitForChild("PlayerGui")
local env=_G
pcall(function()
    if type(getgenv)=="function" and type(getgenv())=="table" then env=getgenv() end
end)
if type(env.__VOIDHUB_V5_UI_STOP)=="function" then
    pcall(env.__VOIDHUB_V5_UI_STOP)
end
local alive=true
local links={}
local watched=setmetatable({}, {__mode="k"})
local themed=setmetatable({}, {__mode="k"})
local detectedMain=nil
local sequence=0

local C={
    black=Color3.fromRGB(8,9,12),
    panel=Color3.fromRGB(16,17,22),
    layer=Color3.fromRGB(25,26,33),
    border=Color3.fromRGB(87,91,102),
    white=Color3.fromRGB(245,247,251),
    muted=Color3.fromRGB(172,176,186),
    success=Color3.fromRGB(190,230,208)
}
local function signal(source,callback)
    local connection=source:Connect(callback)
    links[#links+1]=connection
    return connection
end
local function rounded(node,r)
    if node:FindFirstChild("V5Corner") then return end
    local obj=Instance.new("UICorner")
    obj.Name="V5Corner"
    obj.CornerRadius=UDim.new(0,r or 9)
    obj.Parent=node
end
local function outlined(node,color,alpha)
    local st=node:FindFirstChild("V5Stroke")
    if not st then
        st=Instance.new("UIStroke")
        st.Name="V5Stroke"
        st.Thickness=1
        st.Parent=node
    end
    st.Color=color or C.border
    st.Transparency=alpha or 0.43
    return st
end
local function branding(input)
    if type(input)~="string" or #input>320 then return input end
    local s=input
    s=s:gsub("VOIDHUBV[234]","VOIDHUBV5")
    s=s:gsub("VoidHubV[234]","VoidHubV5")
    s=s:gsub("voidhubv[234]","voidhubv5")
    s=s:gsub("VOIDHUB V[234]","VOIDHUB V5")
    s=s:gsub("VoidHub V[234]","VoidHub V5")
    s=s:gsub("VOID HUB V[234]","VOID HUB V5")
    s=s:gsub("Void Hub V[234]","Void Hub V5")
    s=s:gsub("%f[%w]V%s*[234]%s*%.%s*0%f[%W]","V 5 . 0")
    s=s:gsub("%f[%w]V[234]%f[%W]","V5")
    return s
end
local function styleText(node)
    if not alive or not node.Parent then return end
    local ok,err=pcall(function()
        if node:IsA("TextLabel") or node:IsA("TextButton") or node:IsA("TextBox") then
            local t=branding(node.Text)
            if t~=node.Text then node.Text=t end
            if node:IsA("TextBox") then
                local placeholder=branding(node.PlaceholderText)
                if placeholder~=node.PlaceholderText then node.PlaceholderText=placeholder end
            end
        end
    end)
    if not ok then warn("[VOIDHUB V5 UI] Text style: "..tostring(err)) end
end
local function buttonStyle(node)
    if not node:IsA("TextButton") then return end
    node.Font=Enum.Font.GothamSemibold
    rounded(node,8)
    local text=node.Text:upper()
    local isOn=text:find("ON",1,true) and not text:find("OFF",1,true)
    local isMenu=text:find("DEFENSE",1,true) or text:find("ATTACK",1,true)
        or text:find("MOVEMENT",1,true) or text:find("VISUAL",1,true)
        or text:find("MONITOR",1,true) or text:find("SCRIPT WATCH",1,true)
        or text:find("SETTINGS",1,true)
    if isOn then
        node.BackgroundColor3=C.white
        node.TextColor3=C.black
    elseif isMenu then
        node.BackgroundColor3=C.layer
        node.TextColor3=C.white
    elseif text:find("OFF",1,true) then
        node.BackgroundColor3=C.layer
        node.TextColor3=C.muted
    end
end
local function styleNode(node)
    if not alive or not node.Parent then return end
    if (node:IsA("TextButton") or node:IsA("TextLabel") or node:IsA("TextBox"))
        and not watched[node] then
        watched[node]=true
        signal(node:GetPropertyChangedSignal("Text"),function()
            styleText(node)
        end)
        styleText(node)
        if node:IsA("TextButton") then buttonStyle(node) end
    end
    if node:IsA("TextLabel") then
        if node.Name=="Title" or node.Name=="V1SectionTitle" then
            node.Font=Enum.Font.GothamBold
            node.TextColor3=C.white
        end
    elseif node:IsA("ScrollingFrame") then
        node.ScrollBarImageColor3=C.muted
    elseif node:IsA("Frame") and node.Name~="Main"
        and node.Size.Y.Offset>=72 and node.Size.X.Offset>=120 then
        rounded(node,10)
    end
end
local function belongsToHub(gui)
    if not gui or not gui:IsA("ScreenGui") then return false end
    local n=gui.Name:lower()
    return n:find("voidhub",1,true)~=nil or n:find("whitelistintro",1,true)~=nil
end
local function isDenial(gui)
    local n=gui.Name:lower()
    if n:find("denied",1,true) or n:find("privateaccess",1,true) then return true end
    if not (n:find("whitelist",1,true) or n:find("intro",1,true)) then return false end
    for _,node in ipairs(gui:GetDescendants()) do
        if node:IsA("TextLabel") then
            local t=node.Text:lower()
            if t:find("access denied",1,true)
                or t:find("not whitelisted",1,true)
                or t:find("not authorized",1,true) then
                return true
            end
        end
    end
    return false
end
local overlay=nil
local progressFill=nil
local phase=nil
local subline=nil
local skipButton=nil
local overlayState="loading"
local function closeOverlay()
    if overlay and overlay.Parent then overlay:Destroy() end
    overlay=nil
end
local function setPhase(state)
    if not alive or not overlay or not overlay.Parent then return end
    overlayState=state
    if state=="verified" then
        phase.Text="ACCESS VERIFIED  /  VOIDHUB V5"
        phase.TextColor3=C.success
        subline.Text="Welcome @"..player.Name.."  •  Preparing control center"
    elseif state=="denied" then
        phase.Text="PRIVATE ACCESS REQUIRED"
        phase.TextColor3=C.white
        subline.Text="This account is not authorized. Request access from the script owner."
        skipButton.Text="CLOSE"
    else
        phase.Text="VERIFYING ACCESS  /  LOADING V5"
    end
end
local function makeOverlay()
    local old=playerGui:FindFirstChild("VoidHubV5Cinematic")
    if old then old:Destroy() end
    overlay=Instance.new("ScreenGui")
    overlay.Name="VoidHubV5Cinematic"
    overlay.DisplayOrder=2200
    overlay.IgnoreGuiInset=true
    overlay.ResetOnSpawn=false
    overlay.Parent=playerGui
    local bg=Instance.new("Frame")
    bg.Name="Backdrop"
    bg.Size=UDim2.fromScale(1,1)
    bg.BackgroundColor3=C.black
    bg.BorderSizePixel=0
    bg.Parent=overlay
    local gradient=Instance.new("UIGradient")
    gradient.Rotation=38
    gradient.Color=ColorSequence.new({
        ColorSequenceKeypoint.new(0,Color3.fromRGB(5,6,9)),
        ColorSequenceKeypoint.new(0.52,Color3.fromRGB(25,27,35)),
        ColorSequenceKeypoint.new(1,Color3.fromRGB(8,9,13))
    })
    gradient.Parent=bg
    local shell=Instance.new("Frame")
    shell.Name="V5EclipseAccessShell"
    shell.AnchorPoint=Vector2.new(0.5,0.5)
    shell.Position=UDim2.fromScale(0.5,0.5)
    shell.Size=UDim2.new(0.88,0,0,306)
    shell.BackgroundColor3=C.panel
    shell.BackgroundTransparency=0.02
    shell.BorderSizePixel=0
    shell.Parent=bg
    rounded(shell,16)
    outlined(shell,Color3.fromRGB(178,185,198),0.22)
    local constraint=Instance.new("UISizeConstraint")
    constraint.MinSize=Vector2.new(260,306)
    constraint.MaxSize=Vector2.new(580,306)
    constraint.Parent=shell
    local scale=Instance.new("UIScale")
    local camera=workspace.CurrentCamera
    local viewport=camera and camera.ViewportSize
    local targetScale=viewport and math.clamp((viewport.Y-20)/306,0.58,1) or 1
    scale.Scale=targetScale*0.94
    scale.Parent=shell
    TweenService:Create(scale,TweenInfo.new(0.45,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{Scale=targetScale}):Play()
    local function lbl(name,value,y,h,size,color,bold)
        local t=Instance.new("TextLabel")
        t.Name=name
        t.BackgroundTransparency=1
        t.Position=UDim2.new(0,24,0,y)
        t.Size=UDim2.new(1,-48,0,h)
        t.Text=value
        t.TextXAlignment=Enum.TextXAlignment.Left
        t.TextColor3=color or C.white
        t.TextSize=size
        t.TextWrapped=true
        t.Font=bold and Enum.Font.GothamBold or Enum.Font.Gotham
        t.Parent=shell
        return t
    end
    lbl("Eyebrow","V O I D H U B   /   PRIVATE EDITION",22,25,10,C.muted,true)
    lbl("Brand","VOIDHUB",60,62,41,C.white,true)
    lbl("Version","V 5 . 0    /    E C L I P S E",125,32,15,C.white,true)
    local divider=Instance.new("Frame")
    divider.Position=UDim2.new(0,24,0,177)
    divider.Size=UDim2.new(1,-48,0,1)
    divider.BorderSizePixel=0
    divider.BackgroundColor3=C.border
    divider.Parent=shell
    phase=lbl("Phase","VERIFYING ACCESS  /  LOADING V5",187,27,12,C.white,true)
    subline=lbl("Info","Secure session  •  @"..player.Name,217,22,10,C.muted,false)
    local track=Instance.new("Frame")
    track.Name="Track"
    track.Position=UDim2.new(0,24,0,254)
    track.Size=UDim2.new(1,-130,0,3)
    track.BackgroundColor3=Color3.fromRGB(55,58,66)
    track.BorderSizePixel=0
    track.Parent=shell
    rounded(track,3)
    progressFill=Instance.new("Frame")
    progressFill.Size=UDim2.fromScale(0,1)
    progressFill.BackgroundColor3=C.white
    progressFill.BorderSizePixel=0
    progressFill.Parent=track
    rounded(progressFill,3)
    TweenService:Create(progressFill,TweenInfo.new(3,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{Size=UDim2.fromScale(0.96,1)}):Play()
    skipButton=Instance.new("TextButton")
    skipButton.Name="DismissIntro"
    skipButton.Position=UDim2.new(1,-98,0,245)
    skipButton.Size=UDim2.fromOffset(74,27)
    skipButton.BackgroundColor3=C.layer
    skipButton.TextColor3=C.white
    skipButton.Font=Enum.Font.GothamBold
    skipButton.TextSize=10
    skipButton.Text="SKIP"
    skipButton.Parent=shell
    rounded(skipButton,7)
    signal(skipButton.Activated,closeOverlay)
end

local function showVerification()
    if not alive or overlayState=="denied" then return end
    if overlay and overlay.Parent then
        setPhase("verified")
        if progressFill then
            TweenService:Create(progressFill,
                TweenInfo.new(0.4,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),
                {Size=UDim2.fromScale(1,1)}):Play()
        end
        task.delay(0.85,function()
            if alive and overlayState=="verified" then closeOverlay() end
        end)
    end
end
-- Native Settings utility: same GUI, no independent window and no game remote spam.
local function installRejoin(gui)
    local main=gui:FindFirstChild("Main",true)
    local content=main and main:FindFirstChild("Content",true)
    local page=content and content:FindFirstChild("Settings",true)
    if not (page and page:IsA("ScrollingFrame")) then return end

    local card=page:FindFirstChild("VoidHubV5RejoinCard")
    if not card then
        card=Instance.new("Frame")
        card.Name="VoidHubV5RejoinCard"
        card.Size=UDim2.new(1,-18,0,90)
        card.BorderSizePixel=0
        card.BackgroundColor3=C.layer
        card.Parent=page
        rounded(card,9)
        outlined(card,C.border,0.28)
        card.LayoutOrder=99999

        local label=Instance.new("TextLabel")
        label.Name="V5SessionHeading"
        label.Text="V5  /  SESSION RECOVERY"
        label.Font=Enum.Font.GothamBold
        label.TextSize=12
        label.TextColor3=C.white
        label.TextXAlignment=Enum.TextXAlignment.Left
        label.BackgroundTransparency=1
        label.Position=UDim2.fromOffset(9,3)
        label.Size=UDim2.new(1,-18,0,26)
        label.Parent=card

        local button=Instance.new("TextButton")
        button.Name="V5RejoinExperience"
        button.Text="REJOIN EXPERIENCE"
        button.Font=Enum.Font.GothamBold
        button.TextSize=12
        button.BorderSizePixel=0
        button.BackgroundColor3=C.white
        button.TextColor3=C.black
        button.Position=UDim2.fromOffset(9,33)
        button.Size=UDim2.new(0.52,-13,0,33)
        button.Parent=card
        rounded(button,7)

        local hint=Instance.new("TextLabel")
        hint.Name="V5RejoinInfo"
        hint.Text="Server may change"
        hint.Font=Enum.Font.Gotham
        hint.TextSize=10
        hint.TextColor3=C.muted
        hint.BackgroundTransparency=1
        hint.TextXAlignment=Enum.TextXAlignment.Center
        hint.Position=UDim2.new(0.54,0,0,34)
        hint.Size=UDim2.new(0.44,-10,0,31)
        hint.Parent=card

        signal(button.Activated,function()
            if not alive then return end
            hint.Text="Rejoining..."
            task.spawn(function()
                local ok,err=pcall(function()
                    game:GetService("TeleportService"):Teleport(game.PlaceId,player)
                end)
                if not ok and hint.Parent then
                    hint.Text="Rejoin failed (F9)"
                    warn("[VOIDHUB V5] Rejoin failed: "..tostring(err))
                end
            end)
        end)
    end
    if page:FindFirstChildOfClass("UIListLayout") then
        page.AutomaticCanvasSize=Enum.AutomaticSize.Y
        return
    end
    local bottom=0
    for _,node in ipairs(page:GetChildren()) do
        if node~=card and node:IsA("GuiObject") and node.Visible
            and node.Position.Y.Scale==0 and node.Size.Y.Scale==0 then
            bottom=math.max(bottom,node.Position.Y.Offset+node.Size.Y.Offset)
        end
    end
    card.Position=UDim2.fromOffset(9,math.ceil(bottom+14))
    local needed=card.Position.Y.Offset+card.Size.Y.Offset+18
    if page.CanvasSize.Y.Offset<needed then
        page.CanvasSize=UDim2.new(page.CanvasSize.X.Scale,page.CanvasSize.X.Offset,0,needed)
    end
end

local function styleHub(gui)
    if not alive or not gui.Parent or not belongsToHub(gui) or gui==overlay then return end
    local main=gui:FindFirstChild("Main",true)
    if not (main and main:IsA("Frame")) then
        local denied=isDenial(gui)
        if denied then setPhase("denied") end
        for _,node in ipairs(gui:GetDescendants()) do
            styleText(node)
            if denied then
                if node:IsA("Frame") and node.BackgroundTransparency<0.9 then
                    node.BackgroundColor3=C.panel
                    if node.Size.Y.Offset>75 then
                        rounded(node,11)
                        outlined(node,C.border,0.34)
                    end
                elseif node:IsA("TextLabel") then
                    node.TextColor3=C.white
                    node.Font=Enum.Font.GothamSemibold
                elseif node:IsA("TextButton") then
                    node.BackgroundColor3=C.layer
                    node.TextColor3=C.white
                    rounded(node,8)
                end
            end
        end
        return
    end
    detectedMain=gui
    pcall(installRejoin,gui)
    main.BackgroundColor3=C.black
    main.BackgroundTransparency=0
    rounded(main,15)
    outlined(main,Color3.fromRGB(188,191,202),0.14)
    local grad=main:FindFirstChild("VoidHubV5EclipseGradient")
    if not grad then
        grad=Instance.new("UIGradient")
        grad.Name="VoidHubV5EclipseGradient"
        grad.Rotation=24
        grad.Parent=main
    end
    grad.Color=ColorSequence.new({
        ColorSequenceKeypoint.new(0,Color3.fromRGB(13,14,19)),
        ColorSequenceKeypoint.new(0.58,Color3.fromRGB(7,8,11)),
        ColorSequenceKeypoint.new(1,Color3.fromRGB(22,23,28))
    })
    for _,node in ipairs(main:GetDescendants()) do
        styleNode(node)
    end
    if not themed[gui] then
        themed[gui]=true
        signal(gui.DescendantAdded,function(node)
            if not alive then return end
            task.defer(function()
                if alive and node.Parent then styleNode(node) end
            end)
        end)
    end
    showVerification()
end
local function searchRoots()
    local roots={playerGui}
    pcall(function() roots[#roots+1]=game:GetService("CoreGui") end)
    pcall(function()
        if type(gethui)=="function" then
            local node=gethui()
            if node then roots[#roots+1]=node end
        end
    end)
    return roots
end
local function scan()
    for _,root in ipairs(searchRoots()) do
        if root then
            for _,node in ipairs(root:GetDescendants()) do
                if node:IsA("ScreenGui") and belongsToHub(node) and node~=overlay then
                    pcall(styleHub,node)
                end
            end
        end
    end
end
makeOverlay()
for _,root in ipairs(searchRoots()) do
    if root then
        signal(root.DescendantAdded,function(node)
            if not alive then return end
            if node:IsA("ScreenGui") then
                task.defer(function()
                    if alive and node.Parent then pcall(styleHub,node) end
                end)
            end
        end)
    end
end
-- Lightweight staggered reskin, not per-frame or expensive. The legacy
-- Nightfall UX creates controls asynchronously and may apply its theme later.
task.spawn(function()
    for _,delay in ipairs({0,0.5,1.2,2.5,4}) do
        if not alive then return end
        if delay>0 then task.wait(delay) end
        scan()
    end
end)
task.delay(13,function()
    if alive and overlayState=="loading" then
        phase.Text="STILL STARTING  /  CHECK ROBLOX F9"
        subline.Text="Core may be unavailable. Close this intro to view any game messages."
        skipButton.Text="CLOSE"
    end
end)
env.__VOIDHUB_V5_UI_STOP=function()
    if not alive then return end
    alive=false
    closeOverlay()
    for _,c in ipairs(links) do pcall(function() c:Disconnect() end) end
    table.clear(links)
end
print("[VOIDHUB V5 ECLIPSE] GUI skin and cinematic private intro ready.")
