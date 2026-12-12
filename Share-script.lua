-- VOID HUB V2 | shared loader | V365 native Settings Head UI switch
-- V2 only. V3 is never loaded or modified here.
local base = "https://raw.githubusercontent.com/VoidSlayerXX/Void-anti-tp/"
local mainURL = base .. "main/VoidHubV2_Test.lua"
local fixedURL = base .. "ced6e44b47e47dc294c9fe2ad3495e314a8a74a5/VoidHubV2_Test.lua"

if type(loadstring) ~= "function" then
    warn("[VOID HUB V2] This executor does not provide loadstring.")
    return
end

-- V365: Native control inside the REAL V2 Settings panel, not a floating overlay.
-- This is injected through the shared loader so it also works on fallback builds.
local function startNativeHeadSwitch()
    task.spawn(function()
        local ok,err=pcall(function()
            local Players=game:GetService("Players")
            local me=Players.LocalPlayer
            if not me then return end
            local pg=me:WaitForChild("PlayerGui",20)
            if not pg then return end

            local env=nil
            pcall(function()
                if type(getgenv)=="function" then env=getgenv() end
            end)
            if type(env)=="table" then
                for _,key in ipairs({"__VOIDHUB_V365_HEAD_CLEANUP",
                    "__VOIDHUB_V364_HEAD_CLEANUP"}) do
                    if type(env[key])=="function" then pcall(env[key]) end
                end
            end
            local alive=true
            local connections={}
            local popupSeen=setmetatable({}, {__mode="k"})
            local current=type(env)=="table"
                and env.__VOIDHUB_V358_HEAD_UI_ENABLED or nil
            if type(current)~="boolean" and type(readfile)=="function" then
                local okRead,saved=pcall(readfile,"VoidHubV2_HeadUI.txt")
                if okRead and (saved=="ON" or saved=="OFF") then
                    current=saved=="ON"
                end
            end
            if type(current)~="boolean" then current=true end

            local panel=nil
            local screen=nil
            local toggle=nil
            local caption=nil
            local status=nil
            local oldStatusPosition=nil
            local oldStatusSize=nil
            local legacyCleanup=nil
            local function bind(signal,fn)
                local c=signal:Connect(fn)
                connections[#connections+1]=c
                return c
            end
            local function cleanOldFloating()
                if type(env)=="table" then
                    local fn=env.__VOIDHUB_V358_HEAD_UI_CLEANUP
                    if type(fn)=="function" and fn~=legacyCleanup then
                        legacyCleanup=fn
                        pcall(fn)
                    end
                end
                for _,child in ipairs(pg:GetChildren()) do
                    if child.Name=="VoidHubV2HeadSwitchV364"
                        or child.Name=="VoidHubV2HeadToggleOverlay" then
                        child:Destroy()
                    end
                end
            end
            local function enforcePopup(node)
                if not alive or not node:IsA("BillboardGui")
                    or node.Name~="VoidHubV255_HeadPlayerActions" then return end
                if not popupSeen[node] then
                    popupSeen[node]=true
                    bind(node:GetPropertyChangedSignal("Enabled"),function()
                        if alive and not current and node.Enabled then
                            node.Enabled=false
                        end
                    end)
                end
                if not current and node.Enabled then node.Enabled=false end
            end
            bind(pg.DescendantAdded,enforcePopup)
            for _,node in ipairs(pg:GetDescendants()) do
                if node:IsA("BillboardGui") then enforcePopup(node) end
            end

            local function repaint()
                if not toggle or not toggle.Parent then return end
                toggle.Text=current and "HEAD UI  ON" or "HEAD UI  OFF"
                local accent=screen and screen:GetAttribute("V188ThemeAccent")
                if typeof(accent)~="Color3" then
                    accent=Color3.fromRGB(112,165,221)
                end
                toggle.BackgroundColor3=current and accent
                    or Color3.fromRGB(50,60,75)
                toggle.TextColor3=current and Color3.fromRGB(12,19,28)
                    or Color3.fromRGB(242,246,252)
            end
            local function setState(value,persist)
                current=value==true
                if type(env)=="table" then
                    env.__VOIDHUB_V358_HEAD_UI_ENABLED=current
                end
                if screen and screen.Parent then
                    screen:SetAttribute("V358HeadUIEnabled",current)
                end
                if not current then
                    for popup in pairs(popupSeen) do
                        if popup.Parent then popup.Enabled=false end
                    end
                end
                if persist and type(writefile)=="function" then
                    pcall(writefile,"VoidHubV2_HeadUI.txt",
                        current and "ON" or "OFF")
                end
                if persist and status and status.Parent then
                    status.Text=current
                        and "Head menu enabled. Tap a player to open it."
                        or "Head menu hidden. Mini player UI stays enabled."
                end
                repaint()
            end

            local roots={pg}
            pcall(function() roots[#roots+1]=game:GetService("CoreGui") end)
            pcall(function()
                if type(gethui)=="function" then
                    local root=gethui()
                    if root then roots[#roots+1]=root end
                end
            end)
            local function locatePanel()
                for _,root in ipairs(roots) do
                    if root and root.Parent then
                        for _,node in ipairs(root:GetDescendants()) do
                            if node:IsA("Frame") and
                                node.Name=="V188ThemePanel" then
                                local main=node.Parent
                                local settings=main and
                                    main:FindFirstChild("V188ThemeSettings")
                                local gui=node:FindFirstAncestorOfClass("ScreenGui")
                                if settings and settings:IsA("GuiButton")
                                    and gui and main and main:IsA("GuiObject") then
                                    return node,gui
                                end
                            end
                        end
                    end
                end
            end
            local function forgetPanel()
                if toggle and toggle.Parent then toggle:Destroy() end
                if caption and caption.Parent then caption:Destroy() end
                if status and status.Parent and oldStatusPosition then
                    status.Position=oldStatusPosition
                    status.Size=oldStatusSize
                end
                panel,screen,toggle,caption,status=nil,nil,nil,nil,nil
                oldStatusPosition,oldStatusSize=nil,nil
            end
            local function install(p,g)
                forgetPanel()
                panel,screen=p,g
                -- This V188 panel has its name/color actions at y=445..482
                -- and its status originally begins at y=505. Make an
                -- entire native settings row without clipping or overlap.
                status=panel:FindFirstChild("Status")
                if status and status:IsA("TextLabel") then
                    oldStatusPosition=status.Position
                    oldStatusSize=status.Size
                    status.Position=UDim2.fromOffset(18,520)
                    status.Size=UDim2.fromOffset(463,25)
                    status.TextSize=10
                end
                local prior=panel:FindFirstChild("V365HeadMenuToggle")
                if prior then prior:Destroy() end
                local oldCaption=panel:FindFirstChild("V365HeadMenuCaption")
                if oldCaption then oldCaption:Destroy() end

                caption=Instance.new("TextLabel")
                caption.Name="V365HeadMenuCaption"
                caption.Size=UDim2.fromOffset(140,31)
                caption.Position=UDim2.fromOffset(18,486)
                caption.BackgroundTransparency=1
                caption.Text="PLAYER HEAD MENU"
                caption.TextXAlignment=Enum.TextXAlignment.Left
                caption.TextColor3=Color3.fromRGB(215,226,244)
                caption.Font=Enum.Font.GothamBold
                caption.TextSize=12
                caption.ZIndex=80
                caption.Parent=panel

                toggle=Instance.new("TextButton")
                toggle.Name="V365HeadMenuToggle"
                toggle.Size=UDim2.fromOffset(109,30)
                toggle.Position=UDim2.fromOffset(170,486)
                toggle.BorderSizePixel=0
                toggle.Font=Enum.Font.GothamBold
                toggle.TextSize=12
                toggle.AutoButtonColor=true
                toggle.Active=true
                toggle.ZIndex=80
                toggle.Parent=panel
                local corner=Instance.new("UICorner")
                corner.CornerRadius=UDim.new(0,8)
                corner.Parent=toggle
                local outline=Instance.new("UIStroke")
                outline.Color=Color3.fromRGB(145,174,210)
                outline.Thickness=1
                outline.Transparency=0.32
                outline.Parent=toggle
                bind(toggle.Activated,function()
                    setState(not current,true)
                    print("[VOID HUB V365] HEAD UI "..(current and "ON" or "OFF"))
                end)
                bind(g:GetAttributeChangedSignal("V188ThemeAccent"),repaint)
                setState(current,false)
                print("[VOID HUB V365] NATIVE HEAD UI SWITCH INSTALLED IN V2 SETTINGS")
            end

            local function cleanup()
                if not alive then return end
                alive=false
                forgetPanel()
                for _,c in ipairs(connections) do
                    pcall(function() c:Disconnect() end)
                end
            end
            if type(env)=="table" then
                env.__VOIDHUB_V365_HEAD_CLEANUP=cleanup
            end
            local nextWarning=0
            while alive do
                local success,why=pcall(function()
                    cleanOldFloating()
                    local p,g=locatePanel()
                    if p and (panel~=p or not toggle or not toggle.Parent) then
                        install(p,g)
                    elseif not p and panel then
                        forgetPanel()
                    end
                end)
                if not success and os.clock()>nextWarning then
                    nextWarning=os.clock()+5
                    warn("[VOID HUB V365] Settings insertion: "..tostring(why))
                end
                task.wait(1.5)
            end
        end)
        if not ok then
            warn("[VOID HUB V365] Head UI installer failed: "..tostring(err))
        end
    end)
end
-- V370: Native V2 Settings GUI Size control, 10% through 100%.
-- Every whitelisted user gets independent file/session settings.
-- The popup is unscaled so even a 10% GUI can be recovered.
local function startV370GuiSize()
    task.spawn(function()
        local ok,problem=pcall(function()
            local Players=game:GetService("Players")
            local UIS=game:GetService("UserInputService")
            local player=Players.LocalPlayer
            if not player then return end
            local pg=player:WaitForChild("PlayerGui",20)
            if not pg then return end
            local uid=tostring(player.UserId)
            local file="VoidHubV2_GuiSize_"..uid..".txt"
            local env
            pcall(function() if type(getgenv)=="function" then env=getgenv() end end)
            if type(env)=="table" and type(env.__VOIDHUB_V370_SCALE_CLEANUP)=="function" then
                pcall(env.__VOIDHUB_V370_SCALE_CLEANUP)
            end
            local stateKey="__VOIDHUB_V370_GUI_SIZE_"..uid
            local percent=type(env)=="table" and env[stateKey] or nil
            if type(percent)~="number" and type(readfile)=="function" then
                local success,v=pcall(readfile,file)
                if success then percent=tonumber(v) end
            end
            if type(percent)~="number" then
                percent=UIS.TouchEnabled and 65 or 100
            end
            percent=math.clamp(math.floor(percent+0.5),10,100)

            local alive=true
            local connections={}
            local panel,screen,root,scale,trigger,popup,emergency
            local bar,fill,thumb,readout
            local viewportKey=nil
            local dragInput=nil
            local dragging=false
            local function bind(signal,fn)
                local c=signal:Connect(fn)
                connections[#connections+1]=c
                return c
            end
            local function rounded(element,r)
                local corner=Instance.new("UICorner")
                corner.CornerRadius=UDim.new(0,r)
                corner.Parent=element
            end
            local function button(name,text,parent,pos,size,z)
                local b=Instance.new("TextButton")
                b.Name=name
                b.Text=text
                b.Font=Enum.Font.GothamBold
                b.TextSize=13
                b.TextColor3=Color3.fromRGB(237,245,255)
                b.BackgroundColor3=Color3.fromRGB(49,71,94)
                b.BorderSizePixel=0
                b.Position=pos
                b.Size=size
                b.ZIndex=z
                b.Active=true
                b.Parent=parent
                rounded(b,8)
                return b
            end
            local function roots()
                local t={pg}
                pcall(function() t[#t+1]=game:GetService("CoreGui") end)
                pcall(function()
                    if type(gethui)=="function" then
                        local h=gethui()
                        if h then t[#t+1]=h end
                    end
                end)
                return t
            end
            local function locate()
                for _,container in ipairs(roots()) do
                    if container and container.Parent then
                        for _,node in ipairs(container:GetDescendants()) do
                            if node:IsA("Frame") and node.Name=="V188ThemePanel" then
                                local settings=node.Parent and node.Parent:FindFirstChild("V188ThemeSettings")
                                local g=node:FindFirstAncestorOfClass("ScreenGui")
                                if g and settings and settings:IsA("GuiButton") then
                                    local m=g:FindFirstChild("Main")
                                    if not (m and m:IsA("GuiObject")) then
                                        m=g:FindFirstChild("Main",true)
                                    end
                                    if not (m and m:IsA("GuiObject")) then
                                        local a=node
                                        while a and a.Parent~=g do a=a.Parent end
                                        m=a
                                    end
                                    if m and m:IsA("GuiObject") then return node,g,m end
                                end
                            end
                        end
                    end
                end
            end
            local function getViewport()
                local camera=workspace.CurrentCamera
                local v=camera and camera.ViewportSize
                if not v or v.X<200 or v.Y<150 then
                    return Vector2.new(960,540)
                end
                return v
            end
            local function applyScale()
                if not (root and root.Parent and scale and scale.Parent) then return end
                local v=getViewport()
                local width=root.Size.X.Scale*v.X+root.Size.X.Offset
                local height=root.Size.Y.Scale*v.Y+root.Size.Y.Offset
                if width<100 then width=920 end
                if height<100 then height=600 end
                local fit=math.min(1,(v.X*0.92)/width,(v.Y*0.85)/height)
                scale.Scale=math.max(0.02,fit*percent/100)
                viewportKey=tostring(math.floor(v.X)).."/"..tostring(math.floor(v.Y))
            end
            local function draw()
                if trigger and trigger.Parent then trigger.Text="GUI SIZE: "..percent.."%" end
                if readout and readout.Parent then readout.Text=percent.."%  (10% - 100%)" end
                local alpha=(percent-10)/90
                if fill and fill.Parent then fill.Size=UDim2.new(alpha,0,1,0) end
                if thumb and thumb.Parent then thumb.Position=UDim2.new(alpha,0,0.5,0) end
                if emergency and emergency.Parent then emergency.Visible=percent<=35 end
            end
            local function setPercent(value,save)
                percent=math.clamp(math.floor(value+0.5),10,100)
                if save then
                    if type(env)=="table" then env[stateKey]=percent end
                    if type(writefile)=="function" then pcall(writefile,file,tostring(percent)) end
                end
                applyScale()
                draw()
            end
            local function popupToggle()
                if popup and popup.Parent then popup.Visible=not popup.Visible end
            end
            local function createPopup(g)
                if popup and popup.Parent then popup:Destroy() end
                local old=g:FindFirstChild("V370GuiSizePopup")
                if old then old:Destroy() end
                local p=Instance.new("Frame")
                p.Name="V370GuiSizePopup"
                p.AnchorPoint=Vector2.new(0.5,0.5)
                p.Position=UDim2.fromScale(0.5,0.5)
                p.Size=UDim2.fromOffset(330,190)
                p.BackgroundColor3=Color3.fromRGB(21,29,41)
                p.BorderSizePixel=0
                p.ZIndex=2000
                p.Visible=false
                p.Active=true
                p.Parent=g
                rounded(p,12)
                popup=p

                local title=Instance.new("TextLabel")
                title.Name="Title"
                title.Size=UDim2.fromOffset(235,29)
                title.Position=UDim2.fromOffset(17,10)
                title.BackgroundTransparency=1
                title.Text="V2  /  GUI SIZE"
                title.TextColor3=Color3.fromRGB(237,245,255)
                title.Font=Enum.Font.GothamBold
                title.TextXAlignment=Enum.TextXAlignment.Left
                title.TextSize=15
                title.ZIndex=2001
                title.Parent=p

                local close=button("Close","X",p,UDim2.fromOffset(281,11),UDim2.fromOffset(33,28),2002)
                bind(close.Activated,function() p.Visible=false end)

                readout=Instance.new("TextLabel")
                readout.Name="Value"
                readout.Position=UDim2.fromOffset(18,43)
                readout.Size=UDim2.fromOffset(294,25)
                readout.BackgroundTransparency=1
                readout.TextColor3=Color3.fromRGB(192,222,252)
                readout.Font=Enum.Font.GothamBold
                readout.TextSize=16
                readout.ZIndex=2001
                readout.Parent=p

                bar=Instance.new("Frame")
                bar.Name="SliderBar"
                bar.Position=UDim2.fromOffset(24,91)
                bar.Size=UDim2.fromOffset(282,10)
                bar.BackgroundColor3=Color3.fromRGB(75,85,103)
                bar.BorderSizePixel=0
                bar.ZIndex=2001
                bar.Active=true
                bar.Parent=p
                rounded(bar,6)

                fill=Instance.new("Frame")
                fill.Name="Fill"
                fill.BackgroundColor3=Color3.fromRGB(113,181,244)
                fill.BorderSizePixel=0
                fill.Size=UDim2.fromScale(0,1)
                fill.ZIndex=2002
                fill.Parent=bar
                rounded(fill,6)

                thumb=button("SliderHandle","",bar,UDim2.new(0,0,0.5,0),UDim2.fromOffset(24,26),2003)
                thumb.AnchorPoint=Vector2.new(0.5,0.5)
                thumb.BackgroundColor3=Color3.fromRGB(225,240,255)

                local function move(input)
                    if not bar or not bar.Parent or bar.AbsoluteSize.X<1 then return end
                    local f=math.clamp((input.Position.X-bar.AbsolutePosition.X)/bar.AbsoluteSize.X,0,1)
                    setPercent(10+90*f,true)
                end
                for _,target in ipairs({bar,thumb}) do
                    bind(target.InputBegan,function(input)
                        if input.UserInputType==Enum.UserInputType.Touch
                            or input.UserInputType==Enum.UserInputType.MouseButton1 then
                            dragging=true
                            dragInput=input
                            move(input)
                        end
                    end)
                end
                bind(UIS.InputChanged,function(input)
                    if not dragging then return end
                    if input.UserInputType==Enum.UserInputType.MouseMovement
                        or (input.UserInputType==Enum.UserInputType.Touch and input==dragInput) then
                        move(input)
                    end
                end)
                bind(UIS.InputEnded,function(input)
                    if input==dragInput or (dragging and input.UserInputType==Enum.UserInputType.MouseButton1) then
                        dragging=false
                        dragInput=nil
                    end
                end)

                local minus=button("Minus","- 5%",p,UDim2.fromOffset(21,126),UDim2.fromOffset(87,37),2002)
                local reset=button("Reset","RESET",p,UDim2.fromOffset(122,126),UDim2.fromOffset(86,37),2002)
                local plus=button("Plus","+ 5%",p,UDim2.fromOffset(222,126),UDim2.fromOffset(87,37),2002)
                bind(minus.Activated,function() setPercent(percent-5,true) end)
                bind(plus.Activated,function() setPercent(percent+5,true) end)
                bind(reset.Activated,function()
                    setPercent(UIS.TouchEnabled and 65 or 100,true)
                end)
                draw()
            end
            local function install(newPanel,newScreen,newRoot)
                if trigger and trigger.Parent then trigger:Destroy() end
                if emergency and emergency.Parent then emergency:Destroy() end
                if popup and popup.Parent then popup:Destroy() end
                panel,screen,root=newPanel,newScreen,newRoot
                scale=root:FindFirstChild("V370MainScale")
                if not (scale and scale:IsA("UIScale")) then
                    scale=Instance.new("UIScale")
                    scale.Name="V370MainScale"
                    scale.Parent=root
                end
                local old=panel:FindFirstChild("V370GuiSizeButton")
                if old then old:Destroy() end
                trigger=button("V370GuiSizeButton","GUI SIZE",panel,
                    UDim2.fromOffset(289,486),UDim2.fromOffset(192,30),85)
                trigger.TextSize=12
                bind(trigger.Activated,popupToggle)
                createPopup(screen)
                local oldEmergency=screen:FindFirstChild("V370RestoreSize")
                if oldEmergency then oldEmergency:Destroy() end
                emergency=button("V370RestoreSize","SIZE",screen,
                    UDim2.new(1,-75,0,48),UDim2.fromOffset(63,30),1995)
                bind(emergency.Activated,function()
                    if popup then popup.Visible=true end
                end)
                applyScale()
                draw()
                print("[VOID HUB V370] Real V2 Settings GUI size slider installed; "..percent.."%")
            end
            local function cleanup()
                alive=false
                if trigger and trigger.Parent then trigger:Destroy() end
                if popup and popup.Parent then popup:Destroy() end
                if emergency and emergency.Parent then emergency:Destroy() end
                for _,c in ipairs(connections) do
                    pcall(function() c:Disconnect() end)
                end
            end
            if type(env)=="table" then env.__VOIDHUB_V370_SCALE_CLEANUP=cleanup end
            local nextWarning=0
            while alive do
                local success,why=pcall(function()
                    local p,g,m
                    if panel and panel.Parent and screen and screen.Parent
                        and root and root.Parent and trigger and trigger.Parent
                        and scale and scale.Parent then
                        p,g,m=panel,screen,root
                    else
                        p,g,m=locate()
                    end
                    if p and g and m and (panel~=p or root~=m
                        or not trigger or not trigger.Parent
                        or not scale or not scale.Parent) then
                        install(p,g,m)
                    elseif p and g and m and scale then
                        local v=getViewport()
                        local key=tostring(math.floor(v.X)).."/"..tostring(math.floor(v.Y))
                        if key~=viewportKey then applyScale() end
                    elseif not p then
                        panel=nil
                    end
                end)
                if not success and os.clock()-nextWarning>5 then
                    nextWarning=os.clock()
                    warn("[VOID HUB V370] GUI Size installer: "..tostring(why))
                end
                task.wait(1.25)
            end
        end)
        if not ok then warn("[VOID HUB V370] GUI Size startup: "..tostring(problem)) end
    end)
end

-- Settings observer starts after compilation, before V2 execution.

-- V367: Delta/mobile-friendly loader diagnostics and fallback.
-- Keep all V2 GUI features and original V2 source unchanged.
local function fetchCompiled(url,label)
    local fetched,source=pcall(function()
        return game:HttpGet(url)
    end)
    if not fetched or type(source)~="string" or source=="" then
        warn("[VOID HUB V367] "..label.." HTTP failed: "..tostring(source))
        -- Some executor HTTP implementations reject cache-busting queries.
        local cleanURL=string.match(url,"^[^?]+")
        if cleanURL and cleanURL~=url then
            fetched,source=pcall(function()
                return game:HttpGet(cleanURL)
            end)
        end
    end
    if not fetched or type(source)~="string" or source=="" then
        warn("[VOID HUB V367] "..label.." download unavailable: "..tostring(source))
        return nil
    end

    local bytes=#source
    if bytes>1500000 then
        print("[VOID HUB V367] "..label.." large V2 package: "..tostring(bytes).." bytes")
    end
    -- A few executors throw during compilation instead of returning nil,error.
    local ok,compiled,why=pcall(loadstring,source)
    source=nil
    if not ok then
        warn("[VOID HUB V367] "..label.." compile exception: "..tostring(compiled))
        return nil
    end
    if type(compiled)~="function" then
        warn("[VOID HUB V367] "..label.." compile failed: "..tostring(why))
        return nil
    end
    print("[VOID HUB V367] Compiled "..label.." ("..tostring(bytes).." bytes)")
    return compiled
end

-- Autoexecute can start before Roblox has populated PlayerGui on mobile.
if not game:IsLoaded() then
    local started=os.clock()
    while not game:IsLoaded() and os.clock()-started<12 do
        task.wait(0.25)
    end
end

local nonce=tostring(os.time()).."-"..tostring(math.random(100000,999999))
local mainRequest=mainURL.."?v367="..nonce
local fallbackRequest=fixedURL.."?v367="..nonce
local run=fetchCompiled(mainRequest,"fresh main V2")
local usingFallback=false
if not run then
    warn("[VOID HUB V367] Main V2 could not compile; trying V355 fallback.")
    run=fetchCompiled(fallbackRequest,"V355 fallback")
    usingFallback=true
end
if not run then
    warn("[VOID HUB V367] V2 did not load: BOTH builds failed download/compile. Copy this console error to the script owner.")
    return
end

-- Start the Settings observer only after a build successfully compiles.
-- It must still start BEFORE run(), which can block in its own UI loop.
startNativeHeadSwitch()
startV370GuiSize()

local success,result=pcall(run)
if not success then
    warn("[VOID HUB V367] "..(usingFallback and "V355 fallback" or "Main V2").." runtime error: "..tostring(result))
    if usingFallback then
        warn("[VOID HUB V367] Both V2 builds failed. Do not keep re-executing without a rejoin.")
        return
    end
    -- One attempt only. Fallback is the older V355 snapshot, so newer
    -- whitelist changes/features may be missing from this backup.
    warn("[VOID HUB V367] Trying older V355 runtime fallback; it may not contain the newest V2 whitelist.")
    local fallback=fetchCompiled(fallbackRequest,"V355 runtime fallback")
    if not fallback then
        warn("[VOID HUB V367] Runtime fallback could not compile.")
        return
    end
    local fallbackOK,fallbackResult=pcall(fallback)
    if not fallbackOK then
        warn("[VOID HUB V367] Runtime fallback error: "..tostring(fallbackResult))
        return
    end
    return fallbackResult
end
return result
