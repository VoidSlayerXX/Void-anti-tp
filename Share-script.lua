-- VOID HUB V2 | shared loader | V365 native Settings Head UI switch
-- V2 only. V3 is never loaded or modified here.
local base = "https://raw.githubusercontent.com/VoidSlayerXX/Void-anti-tp/"
local mainURL = base .. "main/VoidHubV2_Test.lua"
local fixedURL = base .. "ced6e44b47e47dc294c9fe2ad3495e314a8a74a5/VoidHubV2_Test.lua"

-- V376: Main Share-script.lua shows Delta/mobile startup failures in the game.
-- No extra loader, no second V2 launch, and no changes to V3 or whitelist.
local _v376Issues={}
local function _v376Record(stage,reason)
    local entry=tostring(stage)..": "..string.sub(tostring(reason),1,220)
    _v376Issues[#_v376Issues+1]=entry
    if #_v376Issues>5 then table.remove(_v376Issues,1) end
end
local function _v376ShowFailure(stage,reason)
    _v376Record(stage,reason)
    warn("[VOID HUB V376] "..tostring(stage).." - "..tostring(reason))
    local ok,why=pcall(function()
        local players=game:GetService("Players")
        local user=players.LocalPlayer
        if not user then return end
        local pg=user:FindFirstChildOfClass("PlayerGui")
            or user:WaitForChild("PlayerGui",8)
        if not pg then return end
        local existing=pg:FindFirstChild("VoidHubV2LoadError")
        if existing then existing:Destroy() end
        local screen=Instance.new("ScreenGui")
        screen.Name="VoidHubV2LoadError"
        screen.ResetOnSpawn=false
        screen.DisplayOrder=999
        screen.Parent=pg
        local panel=Instance.new("Frame")
        panel.AnchorPoint=Vector2.new(0.5,0)
        panel.Position=UDim2.new(0.5,0,0,12)
        panel.Size=UDim2.new(0.92,0,0,252)
        panel.BackgroundColor3=Color3.fromRGB(22,23,29)
        panel.BorderSizePixel=0
        panel.Parent=screen
        local limit=Instance.new("UISizeConstraint")
        limit.MaxSize=Vector2.new(440,260)
        limit.Parent=panel
        local corner=Instance.new("UICorner")
        corner.CornerRadius=UDim.new(0,10)
        corner.Parent=panel
        local title=Instance.new("TextLabel")
        title.BackgroundTransparency=1
        title.Size=UDim2.new(1,-54,0,37)
        title.Position=UDim2.fromOffset(12,2)
        title.Font=Enum.Font.GothamBold
        title.TextSize=15
        title.TextColor3=Color3.new(1,1,1)
        title.TextXAlignment=Enum.TextXAlignment.Left
        title.Text="VOID HUB V2  /  LOADING ERROR"
        title.Parent=panel
        local close=Instance.new("TextButton")
        close.Position=UDim2.new(1,-40,0,5)
        close.Size=UDim2.fromOffset(30,29)
        close.Text="X"
        close.Font=Enum.Font.GothamBold
        close.TextColor3=Color3.new(1,1,1)
        close.TextSize=16
        close.BackgroundColor3=Color3.fromRGB(65,65,76)
        close.Parent=panel
        close.Activated:Connect(function() screen:Destroy() end)
        local text=Instance.new("TextBox")
        text.Position=UDim2.fromOffset(12,43)
        text.Size=UDim2.new(1,-24,1,-89)
        text.TextWrapped=true
        text.TextXAlignment=Enum.TextXAlignment.Left
        text.TextYAlignment=Enum.TextYAlignment.Top
        text.TextEditable=false
        text.ClearTextOnFocus=false
        text.MultiLine=true
        text.Font=Enum.Font.Code
        text.TextSize=13
        text.TextColor3=Color3.fromRGB(245,245,245)
        text.BackgroundColor3=Color3.fromRGB(33,34,40)
        text.Text="Roblox @"..tostring(user.Name).." (display: "
            ..tostring(user.DisplayName)..")\n\n"
            ..table.concat(_v376Issues,"\n")
            .."\n\nSend screenshot to the V2 owner."
        text.Parent=panel
        local copy=Instance.new("TextButton")
        copy.Position=UDim2.new(0,12,1,-37)
        copy.Size=UDim2.new(1,-24,0,28)
        copy.Text="COPY ERROR / SEND SCREENSHOT"
        copy.Font=Enum.Font.GothamBold
        copy.TextSize=12
        copy.TextColor3=Color3.new(1,1,1)
        copy.BackgroundColor3=Color3.fromRGB(66,68,83)
        copy.Parent=panel
        copy.Activated:Connect(function()
            if type(setclipboard)=="function" then
                local copied=pcall(setclipboard,text.Text)
                copy.Text=copied and "COPIED" or "SEND SCREENSHOT"
            else
                copy.Text="SEND SCREENSHOT"
            end
        end)
    end)
    if not ok then
        warn("[VOID HUB V376] Error display unavailable: "..tostring(why))
    end
end
local function _v376GuiExists()
    local players=game:GetService("Players")
    local user=players.LocalPlayer
    local pg=user and user:FindFirstChildOfClass("PlayerGui")
    local function find(root)
        if not root then return false end
        return root:FindFirstChild("VoidHubV2",true)~=nil
            or root:FindFirstChild("VoidHubV1",true)~=nil
    end
    if find(pg) then return true end
    local ok,core=pcall(function() return game:GetService("CoreGui") end)
    if ok and find(core) then return true end
    if type(gethui)=="function" then
        local safe,ui=pcall(gethui)
        if safe and find(ui) then return true end
    end
    return false
end

if type(loadstring) ~= "function" then
    _v376ShowFailure("EXECUTOR","Delta does not provide loadstring")
    return
end

-- V375: Visible account-name diagnostic for WhosT4y V2 loading reports.
-- This does not bypass or replace the existing access whitelist.
do
    local player = game:GetService("Players").LocalPlayer
    if player then
        local username = string.lower(player.Name or "")
        local displayName = string.lower(player.DisplayName or "")
        print("[VOID HUB V375] Roblox account @"..tostring(player.Name)
            .." (display: "..tostring(player.DisplayName)..")")
        if username == "whost4y" then
            print("[VOID HUB V375] WhosT4y username confirmed; debugging V2 startup")
        elseif displayName == "whost4y" then
            warn("[VOID HUB V375] WhosT4y is only the DISPLAY NAME. Use actual Roblox @username for access.")
        end
    else
        warn("[VOID HUB V375] LocalPlayer unavailable at startup")
    end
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
-- V372: V2 original full-size layout restore. The V370 resize experiment
-- added a UIScale to the live Main. Prior cleanup ran BEFORE that Main existed.
-- Watch the real V2 GUI after creation/re-execution, remove only V370 controls.
local function restoreOriginalV2GuiSize()
    task.spawn(function()
        local env
        pcall(function()
            if type(getgenv)=="function" then env=getgenv() end
        end)
        if type(env)=="table" then
            local prev=env.__VOIDHUB_V372_SIZE_RESTORE_CLEANUP
            if type(prev)=="function" then pcall(prev) end
            local old=env.__VOIDHUB_V370_SCALE_CLEANUP
            if type(old)=="function" then pcall(old) end
            env.__VOIDHUB_V370_SCALE_CLEANUP=nil
        end

        local alive=true
        local user=game:GetService("Players").LocalPlayer
        if user then
            local uid=tostring(user.UserId)
            if type(env)=="table" then
                env["__VOIDHUB_V370_GUI_SIZE_"..uid]=100
            end
            if type(writefile)=="function" then
                pcall(writefile,"VoidHubV2_GuiSize_"..uid..".txt","100")
            end
        end

        local fixed=setmetatable({}, {__mode="k"})
        local function repair(container)
            if not container or not container.Parent then return end
            for _,obj in ipairs(container:GetDescendants()) do
                if obj:IsA("Frame") and obj.Name=="V188ThemePanel" then
                    local gui=obj:FindFirstAncestorOfClass("ScreenGui")
                    if gui and gui.Parent then
                        local root=gui:FindFirstChild("Main")
                        if not (root and root:IsA("GuiObject")) then
                            root=gui:FindFirstChild("Main",true)
                        end
                        if not (root and root:IsA("GuiObject")) then
                            local node=obj
                            while node and node.Parent~=gui do node=node.Parent end
                            root=node
                        end
                        if root and root:IsA("GuiObject") then
                            local oldScale=root:FindFirstChild("V370MainScale")
                            if oldScale then oldScale:Destroy() end
                            if not fixed[root] then
                                fixed[root]=true
                                print("[VOID HUB V372] Original big V2 GUI restored: "..gui.Name)
                            end
                        end
                        for _,name in ipairs({"V370GuiSizePopup","V370RestoreSize"}) do
                            local old=gui:FindFirstChild(name)
                            if old then old:Destroy() end
                        end
                        local button=obj:FindFirstChild("V370GuiSizeButton")
                        if button then button:Destroy() end
                    end
                end
            end
        end

        if type(env)=="table" then
            env.__VOIDHUB_V372_SIZE_RESTORE_CLEANUP=function() alive=false end
        end
        print("[VOID HUB V372] Full-size V2 GUI watchdog active (V3 untouched)")
        while alive do
            local ok,why=pcall(function()
                if user then repair(user:FindFirstChildOfClass("PlayerGui")) end
                repair(game:GetService("CoreGui"))
                if type(gethui)=="function" then
                    local okRoot,uiRoot=pcall(gethui)
                    if okRoot then repair(uiRoot) end
                end
            end)
            if not ok then warn("[VOID HUB V372] Size restore: "..tostring(why)) end
            task.wait(0.8)
        end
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


    -- V374: The older V355 fallback predates several V2 script-access grants.
    -- Bring that fallback's authorization list in line with the live V2 build.
    -- This modifies only the fetched fallback text before compilation.
    if string.find(label,"fallback",1,true) then
        local old = [==[local updated="local SCRIPT_ACCESS_WHITELIST = {\n    [\"jemyynew0\"] = true,\n]======])"]==]
        local updated = [==[local updated="local SCRIPT_ACCESS_WHITELIST = {\n    [\"jemyynew0\"] = true,\n    [\"sunax111\"] = true,\n    [\"cloudctut\"] = true,\n    [\"rip_xettri\"] = true,\n    [\"suley596\"] = true,\n    [\"whost4y\"] = true,\n    [\"keylessdenim777\"] = true,\n]======])"]==]
        local at,last=string.find(source,old,1,true)
        if at and not string.find(source,old,last+1,true) then
            source=string.sub(source,1,at-1)..updated..string.sub(source,last+1)
            print("[VOID HUB V374] Fallback access synchronized: WhosT4y and current V2 whitelist")
        else
            warn("[VOID HUB V374] Fallback whitelist patch unavailable; access may be outdated")
        end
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


-- V377/V3-FR1: Freeze must ALWAYS boot OFF, regardless of saved ON state.
-- Only the legacy Freeze/AutoAcceptRequests toggle is reset; other settings
-- and other saved controls retain their existing persistence behavior.
local function resetSavedFreezeForThisLaunch()
    local players=game:GetService("Players")
    local user=players.LocalPlayer
    if not user then
        warn("[VOID HUB FREEZE RESET] LocalPlayer unavailable")
        return
    end

    local needle="/OriginalAccept/AutoAcceptRequestsToggle"
    local function disableFreezeToggle(saved)
        if type(saved)~="table" or type(saved.toggles)~="table" then return false end
        local changed=false
        for id,value in pairs(saved.toggles) do
            if type(id)=="string" and string.find(id,needle,1,true) then
                if value~=false then changed=true end
                saved.toggles[id]=false
            end
        end
        return changed
    end

    -- Cached settings are sometimes retained across unload/re-execute.
    local environments={_G}
    if type(getgenv)=="function" then
        local ok,env=pcall(getgenv)
        if ok and type(env)=="table" and env~=_G then
            environments[#environments+1]=env
        end
    end
    for _,env in ipairs(environments) do
        if type(env)=="table" then
            disableFreezeToggle(env.__VOIDHUB_SAVE_V2_TEST)
            disableFreezeToggle(env.__VOIDHUB_SAVE_V3_TEST)
        end
    end

    -- Disk persistence may survive Roblox leaving or executor restarts.
    if type(readfile)=="function" and type(writefile)=="function" then
        local http=game:GetService("HttpService")
        local names={
            "VoidHubV2_Test_Settings_"..tostring(user.UserId)..".json",
            "VoidHubV3_Test_Settings_"..tostring(user.UserId)..".json"
        }
        for _,path in ipairs(names) do
            local ok,raw=pcall(readfile,path)
            if ok and type(raw)=="string" and #raw<100000 then
                local decoded,saved=pcall(function() return http:JSONDecode(raw) end)
                if decoded and disableFreezeToggle(saved) then
                    local serialized,encoded=pcall(function()
                        return http:JSONEncode(saved)
                    end)
                    if serialized then
                        local written,err=pcall(writefile,path,encoded)
                        if not written then
                            warn("[VOID HUB FREEZE RESET] Could not update Freeze save: "..tostring(err))
                        end
                    end
                end
            end
        end
    end

    print("[VOID HUB FREEZE RESET] Freeze OFF for this launch; other toggles unchanged")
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
resetSavedFreezeForThisLaunch()
local run=fetchCompiled(mainRequest,"fresh main V2")
local usingFallback=false
if not run then
    warn("[VOID HUB V367] Main V2 could not compile; trying V355 fallback.")
    run=fetchCompiled(fallbackRequest,"V355 fallback")
    usingFallback=true
end
if not run then
    _v376ShowFailure("DOWNLOAD/COMPILE","Main V2 and fallback both failed. Check executor console.")
    return
end

-- Start the Settings observer only after a build successfully compiles.
-- It must still start BEFORE run(), which can block in its own UI loop.
startNativeHeadSwitch()
restoreOriginalV2GuiSize()

-- A silent whitelist kick or empty GUI leaves no visible explanation on mobile.
task.delay(24,function()
    local ok,gui=pcall(_v376GuiExists)
    if ok and not gui then
        local player=game:GetService("Players").LocalPlayer
        local username=player and player.Name or "unknown"
        _v376ShowFailure("GUI NOT DETECTED",
            "No V2 GUI was found. Roblox username: @"..tostring(username)
            ..". Check your executor console or screenshot this message.")
    end
end)
local success,result=pcall(run)
if not success then
    _v376Record("RUNTIME "..(usingFallback and "fallback" or "main"),result)
    warn("[VOID HUB V367] "..(usingFallback and "V355 fallback" or "Main V2").." runtime error: "..tostring(result))
    if usingFallback then
        _v376ShowFailure("RUNTIME","V2 fallback failed. See error above.")
        return
    end
    -- One attempt only. Fallback is the older V355 snapshot, so newer
    -- whitelist changes/features may be missing from this backup.
    warn("[VOID HUB V367] Trying older V355 runtime fallback; it may not contain the newest V2 whitelist.")
    local fallback=fetchCompiled(fallbackRequest,"V355 runtime fallback")
    if not fallback then
        _v376ShowFailure("RUNTIME FALLBACK","Fallback could not compile.")
        return
    end
    local fallbackOK,fallbackResult=pcall(fallback)
    if not fallbackOK then
        _v376ShowFailure("RUNTIME FALLBACK",fallbackResult)
        return
    end
    return fallbackResult
end
return result
