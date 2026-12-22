-- VOID HUB V2 | shared loader | V393 isolated V2 runtime, correct GUI detection
-- V2 only. V3 is never loaded or modified here.
local base = "https://raw.githubusercontent.com/VoidSlayerXX/Void-anti-tp/"
local mainURL = base .. "main/VoidHubV2_FastStart_V390.lua"
local fixedURL = base .. "main/VoidHubV2_Test.lua"

-- V393: Record UI that already existed before V2 launched.
-- V3 uses several of the same legacy GUI names; an old V3 screen alone
-- must never be counted as evidence that this V2 loader succeeded.
local _v393ExistingScreens=setmetatable({}, {__mode="k"})
do
    local function snapshot(root)
        if not root then return end
        pcall(function()
            for _,item in ipairs(root:GetDescendants()) do
                if item:IsA("ScreenGui") then
                    _v393ExistingScreens[item]=true
                end
            end
        end)
    end
    local player=game:GetService("Players").LocalPlayer
    snapshot(player and player:FindFirstChildOfClass("PlayerGui"))
    pcall(function() snapshot(game:GetService("CoreGui")) end)
    pcall(function()
        if type(gethui)=="function" then snapshot(gethui()) end
    end)
end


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
-- V384: detect the real V2 UI by the same theme controls used by the
-- V2 Settings observer, not only by an old ScreenGui name.
-- This is detection-only: no V2 features, whitelist, or V3 code are changed.
local function _v376GuiExists()
    local players=game:GetService("Players")
    local user=players.LocalPlayer
    local pg=user and user:FindFirstChildOfClass("PlayerGui")
    local function find(root)
        if not root then return false end
        local ok,found=pcall(function()
            -- A V3 GUI may have the same legacy name as V2. Count only
            -- screens created by this loader, not pre-existing V3 screens.
            for _,node in ipairs(root:GetDescendants()) do
                if node.Name=="VoidHubV2" or node.Name=="VoidHubV1" then
                    local screen=node:IsA("ScreenGui") and node
                        or node:FindFirstAncestorOfClass("ScreenGui")
                    if screen and not _v393ExistingScreens[screen] then
                        return true
                    end
                end
            end
            -- V2's own Settings installer identifies its active GUI
            -- using V188ThemePanel and sibling V188ThemeSettings.
            for _,node in ipairs(root:GetDescendants()) do
                if node:IsA("Frame") and node.Name=="V188ThemePanel" then
                    local main=node.Parent
                    local settings=main and main:FindFirstChild("V188ThemeSettings")
                    local screen=node:FindFirstAncestorOfClass("ScreenGui")
                    -- V385: Settings may appear after the rest of the main UI.
                    -- Treat a real V2 feature panel as a valid GUI too;
                    -- do not count the intro or loader's error popup.
                    if screen and not _v393ExistingScreens[screen]
                        and main and main:IsA("GuiObject") and
                        ((settings and settings:IsA("GuiButton"))
                        or screen:FindFirstChild("AttackKillAuraTest",true)
                        or screen:FindFirstChild("V1QuickNavigation_Movement",true)) then
                        return true
                    end
                end
            end
            return false
        end)
        return ok and found==true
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
-- V386: Non-invasive checkpoints around the packed V2 core.  This
-- changes only progress reporting and never changes access or feature logic.
-- The inner file is almost 2 MB and its cold start has several decode passes.
local function _v386AddCheckpoints(source,label)
    if type(source)~="string" or #source<1500000
        or not string.find(source,"local _v2CoreDecodeStarted=os.clock()",1,true) then
        return source
    end
    -- The old cache key stayed V369 across many source revisions. A saved
    -- prepared build could skip newer whitelist/UI fixes entirely. Bump only
    -- this exact build fingerprint; do not erase user files or feature saves.
    local oldKey="/V369"
    local oldAt=string.find(source,oldKey,1,true)
    if oldAt and not string.find(source,oldKey,oldAt+#oldKey,true) then
        source=string.sub(source,1,oldAt-1).."/V386"
            ..string.sub(source,oldAt+#oldKey)
        print("[VOID HUB V386] Old packed-core cache key invalidated; fresh current V2 build selected")
    end
    local points={
        {"local _v2CoreDecodeStarted=os.clock()","PASS 1: DECODE 2MB PACKAGE"},
        {"local _source=string.sub(table.concat(_out),1,1490614)","PASS 1: SOURCE ASSEMBLY"},
        {"local _v309Result=_fn()","PASS 2/3: RUNNING INNER CORE"}
    }
    local installed=0
    for _,entry in ipairs(points) do
        local anchor,stage=entry[1],entry[2]
        local first=string.find(source,anchor,1,true)
        if first and not string.find(source,anchor,first+#anchor,true) then
            local marker="pcall(function() local e=type(getgenv)=='function' "
                .."and getgenv() or _G; e.__VOIDHUB_V386_STAGE="
                ..string.format("%q",stage)
                .." end)\nprint("
                ..string.format("%q","[VOID HUB V386] "..stage)
                ..")\n"
            source=string.sub(source,1,first-1)..marker
                ..string.sub(source,first)
            installed=installed+1
        end
    end
    if installed>0 then
        print("[VOID HUB V386] "..label.." instrumented at "..installed.." startup checkpoints")
    else
        warn("[VOID HUB V386] Main code changed; no checkpoints installed")
    end
    return source
end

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


    -- V393: Do not compile an unexpected V3 payload at the V2 URL.
    -- Both allowed V2 files have an explicit V2 source header.
    local header=string.sub(source,1,420)
    if not (string.find(header,"VOID HUB V2 FAST START",1,true)
        or string.find(header,"VoidHubV2 V363",1,true))
        or string.find(header,"V3G29",1,true) then
        _v376ShowFailure("WRONG VERSION",
            "V2 loader received a file without a recognized V2 header: "..label)
        warn("[VOID HUB V393] Refusing non-V2 source for "..label)
        return nil
    end

    -- V374: The older V355 fallback predates several V2 script-access grants.
    -- Bring that fallback's authorization list in line with the live V2 build.
    -- This modifies only the fetched fallback text before compilation.
    if string.find(label,"fallback",1,true) then
        local old = [==[local updated="local SCRIPT_ACCESS_WHITELIST = {\n    [\"jemyynew0\"] = true,\n]======])"]==]
        local updated = [==[local updated="local SCRIPT_ACCESS_WHITELIST = {\n    [\"jemyynew0\"] = true,\n    [\"sunax111\"] = true,\n    [\"cloudctut\"] = true,\n    [\"rip_xettri\"] = true,\n    [\"suley596\"] = true,\n    [\"whost4y\"] = true,\n    [\"keylessdenim777\"] = true,\n    [\"mitsurii_678\"] = true,\n]======])"]==]
        local at,last=string.find(source,old,1,true)
        if at and not string.find(source,old,last+1,true) then
            source=string.sub(source,1,at-1)..updated..string.sub(source,last+1)
            print("[VOID HUB V374] Fallback access synchronized: WhosT4y and current V2 whitelist")
        else
            warn("[VOID HUB V374] Fallback whitelist patch unavailable; access may be outdated")
        end
    end

    source=_v386AddCheckpoints(source,label)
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

-- Fast boot: overlap the main download+compile with the existing
-- Roblox-loaded wait (up to 12s), without removing any access checks.
local _v2BootAt=os.clock()
local nonce=tostring(os.time()).."-"..tostring(math.random(100000,999999))
local mainRequest=mainURL.."?v367="..nonce
local fallbackRequest=fixedURL.."?v367="..nonce
local _v2PrefetchDone=false
local _v2PrefetchedRun=nil
task.spawn(function()
    local ok,result=pcall(fetchCompiled,mainRequest,"early main V2")
    if ok then
        _v2PrefetchedRun=result
    else
        warn("[VOID HUB V2 FAST BOOT] Early HTTP/compiler error: "..tostring(result))
    end
    _v2PrefetchDone=true
end)
-- Autoexecute can start before Roblox has populated PlayerGui on mobile.
if not game:IsLoaded() then
    local started=os.clock()
    while not game:IsLoaded() and os.clock()-started<12 do
        task.wait(0.25)
    end
end
resetSavedFreezeForThisLaunch()
while not _v2PrefetchDone do
    task.wait(0.05)
end
-- If early HTTP failed on a not-yet-loaded client, retry after readiness.
local run=_v2PrefetchedRun
if not run then
    run=fetchCompiled(mainRequest,"fresh main V2 after readiness")
end
print(string.format("[VOID HUB V2 FAST BOOT] Main fetch+compile complete at %.2fs",
    os.clock()-_v2BootAt))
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

-- V383: recovered two-touch autoclicker + mobile No Hit Anim; no mouse
-- V377: separate Mobile Kill Aura directly at the BOTTOM of V2's existing
-- Kill Aura card. The original desktop Kill Aura is never changed.
-- Install at loader level so cached V2 builds also receive the visible control.
local function startV2MobileAuraV377()
    local Players=game:GetService("Players")
    local UIS=game:GetService("UserInputService")
    local RunService=game:GetService("RunService")
    local player=Players.LocalPlayer
    if not player then return end
    local env
    pcall(function() if type(getgenv)=="function" then env=getgenv() end end)
    if type(env)=="table" and type(env.__VOIDHUB_V377_MOBILE_CLEANUP)=="function" then
        pcall(env.__VOIDHUB_V377_MOBILE_CLEANUP)
    end
    local live=true
    local connections={}
    local cleanupActions={}
    local installed=setmetatable({}, {__mode="k"})
    local mobile=UIS.TouchEnabled and not UIS.KeyboardEnabled
    local function bind(signal,callback)
        local conn=signal:Connect(callback)
        connections[#connections+1]=conn
        return conn
    end
    -- KA200: aim for 200 input attempts/s with a frame-budgeted scheduler; actual hit rate is server-limited.
    -- Numeric UserInputState values are mandatory for SendTouchEvent.
    local vim
    pcall(function() vim=game:GetService("VirtualInputManager") end)
    local lastScan,foundButton=0,nil
    local function punchButton()
        if foundButton and foundButton.Parent and foundButton.Visible
            and foundButton.Active and os.clock()-lastScan<1 then
            return foundButton
        end
        lastScan=os.clock()
        foundButton=nil
        local pg=player:FindFirstChildOfClass("PlayerGui")
        local camera=workspace.CurrentCamera
        if not pg or not camera then return nil end
        local bestScore=0
        for _,item in ipairs(pg:GetDescendants()) do
            if item:IsA("GuiButton") and item.Visible and item.Active
                and item.AbsoluteSize.X>=20 then
                local screen=item:FindFirstAncestorOfClass("ScreenGui")
                local valid=screen and screen.Enabled
                    and not screen.Name:lower():find("voidhub",1,true)
                if valid then
                    local s=item.Name:lower().." "
                        ..(item:IsA("TextButton") and item.Text:lower() or "")
                    for _,child in ipairs(item:GetDescendants()) do
                        if child:IsA("TextLabel") and child.Visible then
                            s=s.." "..child.Text:lower()
                        end
                    end
                    local score=0
                    if s:find("punch",1,true) or s:find("fist",1,true) then
                        score=9
                    elseif s:find("lightattack",1,true)
                        or s:find("basicattack",1,true)
                        or s:find("m1",1,true) then score=8
                    elseif s:find("attack",1,true)
                        or s:find("👊",1,true)
                        or s:find("🥊",1,true) then score=6 end
                    if item.AbsolutePosition.X>camera.ViewportSize.X*0.55 then
                        score+=1
                    end
                    if s:find("kill aura",1,true)
                        or s:find("settings",1,true) then score=0 end
                    if score>bestScore and score>=6 then
                        bestScore=score
                        foundButton=item
                    end
                end
            end
        end
        return foundButton
    end
    -- V383: recovered NewAuraMobile technique. Two independent touch IDs
    -- each cycle, begin/begin/end/end. No mouse input on mobile.
    local beginValue=0
    local endValue=2
    local touchCounter=67
    local function tap(x,y)
        if not vim then return false,"TOUCH API UNAVAILABLE" end
        x,y=math.floor(x),math.floor(y)
        touchCounter=touchCounter+1
        local firstTouchId=touchCounter
        touchCounter=touchCounter+1
        local secondTouchId=touchCounter
        local firstDown=false
        local secondDown=false
        local ok,err=pcall(function()
            vim:SendTouchEvent(firstTouchId,beginValue,x,y)
            firstDown=true
            vim:SendTouchEvent(secondTouchId,beginValue,x,y)
            secondDown=true
        end)
        if firstDown or secondDown then
            -- Each touch is released on a later scheduler tick; no per-tap wait
            -- blocks the input loop. Two touches stay paired, including on error.
            task.delay(0.008,function()
                if firstDown then
                    pcall(function() vim:SendTouchEvent(firstTouchId,endValue,x,y) end)
                end
                if secondDown then
                    pcall(function() vim:SendTouchEvent(secondTouchId,endValue,x,y) end)
                end
            end)
        end
        if ok and firstDown and secondDown then
            return true,"DUAL TOUCH AUTOCLICK"
        end
        -- Some executors only support one touch at a time. Keep the
        -- existing working V2 single-touch attack as a compatibility fallback.
        touchCounter=touchCounter+1
        local singleId=touchCounter
        local began,reason=pcall(function()
            vim:SendTouchEvent(singleId,beginValue,x,y)
        end)
        if not began then return false,"TOUCH BEGIN: "..tostring(reason or err) end
        task.delay(0.008,function()
            local ended,why=pcall(function()
                vim:SendTouchEvent(singleId,endValue,x,y)
            end)
            if not ended then warn("[VOID HUB V2 KA200] TOUCH END: "..tostring(why)) end
        end)
        return true,"SINGLE TOUCH FALLBACK"
    end
    local function autoClickOnce(targetRoot)
        if not targetRoot or not targetRoot.Parent then
            return false,"NO TARGET"
        end
        local camera=workspace.CurrentCamera
        if not camera then return false,"NO CAMERA" end
        local punch=punchButton()
        if punch then
            local center=punch.AbsolutePosition+punch.AbsoluteSize/2
            local ok,reason=tap(center.X,center.Y)
            if ok then return true,"PUNCH BUTTON AUTO TAP" end
            -- Some executors forbid synthetic touch, but permit activation.
            if type(firesignal)=="function"
                and pcall(function() firesignal(punch.Activated) end) then
                return true,"PUNCH ACTIVATED SIGNAL"
            end
            return false,reason
        end
        -- PC Aura hitbox/viewport-center strategy, adapted to touch.
        local viewport=camera.ViewportSize
        local ok,reason=tap(viewport.X*0.5,viewport.Y*0.5)
        if ok then return true,"CENTER TOUCH AUTOCLICK" end
        return false,reason
    end
    local function pcAutoClickOnce(targetRoot)
        if not targetRoot or not targetRoot.Parent then return false,"NO TARGET" end
        local camera=workspace.CurrentCamera
        if not camera then return false,"NO CAMERA" end
        local projected,visible=camera:WorldToViewportPoint(targetRoot.Position)
        if not visible then return false,"TARGET OUTSIDE VIEW" end
        if vim then
            local ok,reason=pcall(function()
                vim:SendMouseButtonEvent(math.floor(projected.X),math.floor(projected.Y),0,true,game,0)
                vim:SendMouseButtonEvent(math.floor(projected.X),math.floor(projected.Y),0,false,game,0)
            end)
            if ok then return true,"PC VIRTUAL MOUSE" end
        end
        if type(mouse1click)=="function" then
            local ok,reason=pcall(mouse1click)
            if ok then return true,"PC MOUSE CLICK" end
            return false,tostring(reason)
        end
        return false,"PC INPUT API UNAVAILABLE"
    end
    local function addToCard(pcToggle)
        if not live or not pcToggle or not pcToggle.Parent
            or installed[pcToggle] then return end
        installed[pcToggle]=true
        local card=pcToggle.Parent
        if card:FindFirstChild("VoidHubV2MobileKillAuraV377") then return end
        -- The earlier V374 experiment replaced the visible PC toggle on
        -- touch screens. Restore PC's control and hide that old duplicate.
        local older=card:FindFirstChild("MobileKillAuraToggle")
        if older and older:IsA("GuiObject") then
            older.Visible=false
            older.Active=false
        end
        -- On a phone, hide the original desktop switch: accidentally
        -- enabling PC Aura can still create an on-screen mouse cursor.
        -- Desktop users keep the original PC aura fully intact.
        pcToggle.Visible=not mobile
        if mobile then pcToggle.Active=false end
        local button=pcToggle:Clone()
        button.Name="VoidHubV2MobileKillAuraV377"
        button.Visible=true
        button.Active=mobile
        button.AutoButtonColor=mobile
        button.ZIndex=pcToggle.ZIndex
        if button:IsA("TextButton") then
            button.Text=mobile and "MOBILE KILL AURA: OFF [200]"
                or "MOBILE KILL AURA: MOBILE ONLY"
        end
        -- Clone only visuals, not original click connections. This new
        -- button has an independent OFF/ON state from PC Kill Aura.
        local layout=card:FindFirstChildOfClass("UIListLayout")
        local gap=8
        if mobile then
            -- The 200-CPS mobile button replaces the hidden desktop switch
            -- in the same visible location, not below the clipped card.
            button.AnchorPoint=pcToggle.AnchorPoint
            button.Position=pcToggle.Position
            button.Size=pcToggle.Size
        elseif layout then
            local highest=0
            for _,child in ipairs(card:GetChildren()) do
                if child:IsA("GuiObject") then
                    highest=math.max(highest,child.LayoutOrder)
                end
            end
            button.LayoutOrder=highest+100
        else
            local bottom=0
            for _,child in ipairs(card:GetChildren()) do
                if child:IsA("GuiObject") and child.Visible and child~=button then
                    local relative=child.AbsolutePosition.Y-card.AbsolutePosition.Y
                    if relative>=0 then
                        bottom=math.max(bottom,relative+child.AbsoluteSize.Y)
                    end
                end
            end
            local newY=math.ceil(bottom+gap)
            button.AnchorPoint=Vector2.new(0,0)
            button.Position=UDim2.new(pcToggle.Position.X.Scale,
                pcToggle.Position.X.Offset,0,newY)
        end
        button.Parent=card
        if mobile then print("[VOID HUB V2 MOBILE UI] Restored 200-CPS button at original Kill Aura toggle") end
        if not mobile and card.AutomaticSize==Enum.AutomaticSize.None then
            local addedHeight=math.max(button.AbsoluteSize.Y,32)+gap
            card.Size=UDim2.new(card.Size.X.Scale,card.Size.X.Offset,
                card.Size.Y.Scale,card.Size.Y.Offset+addedHeight)
        end
        -- KA200: use the existing mobile Aura design: 200 input attempts/s, 15-stud gate,
        -- 25-stud locally expanded HRP, then normal game input (no damage remote).
        local enabled=false
        local pcEnabled=false
        local active=true
        local last=0
        local mobileCps=200
        local combatTarget=nil
        local clickThread=nil
        local mobileRange=15
        local mobileHitboxSize=25
        local originals={}
        local trackedTarget=nil
        local blockedPunchAnimations={
            ["rbxassetid://78215114906302"]=true,
            ["rbxassetid://82990592496976"]=true,
            ["rbxassetid://118382180791352"]=true,
            ["rbxassetid://134836817604323"]=true,
            ["rbxassetid://140420997560896"]=true,
            ["rbxassetid://90109303183886"]=true,
            ["rbxassetid://72156524420062"]=true
        }
        local function restoreOne(other)
            local prev=originals[other]
            originals[other]=nil
            if not prev or not prev.root or not prev.root.Parent then return end
            pcall(function()
                local root=prev.root
                root.Size=prev.size
                root.Transparency=prev.transparency
                root.Color=prev.color
                root.Material=prev.material
                root.Shape=prev.shape
                root.CanCollide=prev.canCollide
            end)
        end
        local function restoreAll()
            for other in pairs(originals) do restoreOne(other) end
            trackedTarget=nil
        end
        local function enlarge(other)
            if trackedTarget and trackedTarget~=other then restoreOne(trackedTarget) end
            trackedTarget=other
            local character=other and other.Character
            local root=character and character:FindFirstChild("HumanoidRootPart")
            if not root then restoreOne(other);return nil end
            local old=originals[other]
            if old and old.root~=root then restoreOne(other);old=nil end
            if not old then
                originals[other]={
                    root=root,size=root.Size,
                    transparency=root.Transparency,color=root.Color,
                    material=root.Material,shape=root.Shape,
                    canCollide=root.CanCollide
                }
            end
            pcall(function()
                root.Size=Vector3.new(mobileHitboxSize,mobileHitboxSize,mobileHitboxSize)
                root.Transparency=1
                root.Color=Color3.fromRGB(255,100,100)
                root.Material=Enum.Material.Neon
                root.CanCollide=false
                root.Shape=Enum.PartType.Ball
            end)
            return root
        end
        -- V382: No Hit Animation for Mobile Aura. Unlike V379, suppression
        -- listens to Animator.AnimationPlayed immediately instead of catching
        -- individual punch IDs after they have already begun to render.
        -- Idle, walking, falling, jumping and existing emotes stay intact.
        local attackAnimConn=nil
        local boundAnimator=nil
        local preservedTracks=setmetatable({}, {__mode="k"})
        local noAnimationEnabled=true
        -- V384/V385: protect normal animation layers and smooth away only
        -- identified attack tracks. The old generic Action-priority fallback
        -- suppressed unrelated emotes/blocks and caused rigid avatar poses.
        local function isPunchAnimation(track)
            if not track or not track.Animation then return false end
            -- Never interfere with tracks already active when Aura was enabled.
            if preservedTracks[track] then return false end
            local animation=track.Animation
            local name=(tostring(animation.Name).." "..tostring(track.Name)):lower()
            -- Movement, blocking, emotes and explicit poses always win.
            for _,label in ipairs({"emote","dance","pose","block","parry",
                "guard","idle","walk","run","jump","fall","swim",
                "sit","climb","toolhold","equip","stun","ragdoll"}) do
                if name:find(label,1,true) then return false end
            end
            local id=tostring(animation.AnimationId or ""):lower():gsub("%s+","")
            if blockedPunchAnimations[id] then return true end
            if name:find("punch",1,true) or name:find("attack",1,true)
                or name:find("combat",1,true) or name:find("strike",1,true)
                or name:find("jab",1,true) or name:find("uppercut",1,true)
                or name:find("light_hit",1,true)
                or name:find("heavy_hit",1,true)
                or name=="m1" or name:find(" m1",1,true) then
                return true
            end
            -- Unknown Action-priority tracks must NOT be suppressed.
            return false
        end
        local function suppressAttack(track)
            if not live or not active or not enabled
                or not mobile or not noAnimationEnabled then return end
            if not isPunchAnimation(track) then return end
            -- Weight blend instead of instantaneous Stop(0): lets the game's
            -- idle/walk animation continue and prevents the stiff hit pose.
            pcall(function() track:AdjustWeight(0,0.08) end)
        end
        local function unbindAttackAnimations()
            if attackAnimConn then
                pcall(function() attackAnimConn:Disconnect() end)
                attackAnimConn=nil
            end
            boundAnimator=nil
            preservedTracks=setmetatable({}, {__mode="k"})
        end
        local function bindAttackAnimations()
            if not noAnimationEnabled or not enabled then return end
            local character=player.Character
            local hum=character and character:FindFirstChildOfClass("Humanoid")
            local animator=hum and hum:FindFirstChildOfClass("Animator")
            if not animator then return end
            if animator~=boundAnimator then
                unbindAttackAnimations()
                boundAnimator=animator
                for _,track in ipairs(animator:GetPlayingAnimationTracks()) do
                    -- Preserve tracks that were playing before Mobile Aura
                    -- enabled (notably Lock Emote). Explicit punch IDs/names
                    -- still get suppressed by isPunchAnimation below.
                    preservedTracks[track]=true
                end
                attackAnimConn=animator.AnimationPlayed:Connect(function(track)
                    suppressAttack(track)
                    -- Some games set priority just after calling Play().
                    task.defer(function() suppressAttack(track) end)
                end)
            end
            for _,track in ipairs(animator:GetPlayingAnimationTracks()) do
                suppressAttack(track)
            end
        end
        local function render()
            if button:IsA("TextButton") then
                button.Text=mobile and (enabled
                    and "MOBILE KILL AURA: ON [200]" or "MOBILE KILL AURA: OFF [200]")
                    or "MOBILE KILL AURA: MOBILE ONLY"
                button.BackgroundColor3=enabled
                    and Color3.fromRGB(32,114,89)
                    or pcToggle.BackgroundColor3
            end
        end
        render()
        -- Independent mobile autoclicker. The Heartbeat below ONLY tracks
        -- targets/hitboxes. This thread attempts one touch cycle every 1/100 s.
        local function stopAutoClicker()
            enabled=false
            pcEnabled=false
            combatTarget=nil
            unbindAttackAnimations()
            restoreAll()
            render()
        end
        local function startAutoClicker()
            if clickThread then return end
            clickThread=task.spawn(function()
                local inputBudget=0
                local lastClock=os.clock()
                local lastMethod=nil
                while live and active and button.Parent
                    and ((mobile and enabled) or (not mobile and pcEnabled)) do
                    local now=os.clock()
                    -- Accumulate input attempts by elapsed time. At ~60 FPS this
                    -- typically schedules 3-4 tries per frame (200 target/sec).
                    -- Maximum burst is bounded to avoid unbounded queue growth.
                    inputBudget=math.min(8,inputBudget+math.max(0,now-lastClock)*mobileCps)
                    lastClock=now
                    local attempts=math.floor(inputBudget)
                    inputBudget=inputBudget-attempts
                    local char=player.Character
                    local root=char and char:FindFirstChild("HumanoidRootPart")
                    local hum=char and char:FindFirstChildOfClass("Humanoid")
                    local target=combatTarget
                    local enemyRoot=target and target.Character
                        and target.Character:FindFirstChild("HumanoidRootPart")
                    local enemyHum=target and target.Character
                        and target.Character:FindFirstChildOfClass("Humanoid")
                    local valid=not UIS:GetFocusedTextBox()
                        and root and hum and hum.Health>0
                        and enemyRoot and enemyHum and enemyHum.Health>0
                        and (root.Position-enemyRoot.Position).Magnitude<=mobileRange
                    if valid then
                        for _=1,attempts do
                            local ok,method
                            if mobile then
                                ok,method=autoClickOnce(enemyRoot)
                            else
                                ok,method=pcAutoClickOnce(enemyRoot)
                            end
                            if not ok then
                                if os.clock()-(button:GetAttribute("KA200LastWarn") or 0)>6 then
                                    button:SetAttribute("KA200LastWarn",os.clock())
                                    warn("[VOID HUB V2 KA200] Input unavailable: "..tostring(method))
                                end
                                break
                            elseif method~=lastMethod then
                                lastMethod=method
                                print("[VOID HUB V2 KA200] "..tostring(method)
                                    .." | 200 CPS requested (actual hits unverified)")
                            end
                        end
                    else
                        inputBudget=0
                    end
                    task.wait()
                end
                clickThread=nil
            end)
        end
        bind(button.MouseButton1Click,function()
            if not live or not active or not mobile then return end
            if enabled then
                stopAutoClicker()
                print("[VOID HUB V383] Mobile touch autoclicker OFF")
            else
                enabled=true
                render()
                bindAttackAnimations()
                startAutoClicker()
                print("[VOID HUB V383] Mobile autoclicker ON; No Hit Animations active (movement preserved)")
            end
        end)
        -- The native PC toggle still owns ON/OFF and its original handler.
        -- Only mirror that state to a separate 200-CPS input attempt scheduler.
        if not mobile then
            local function syncPCAura()
                if not live or not active or not pcToggle.Parent then return end
                local label=tostring(pcToggle.Text):upper()
                if label:find("KILL AURA: ON",1,true) then
                    if not pcEnabled then
                        pcEnabled=true
                        startAutoClicker()
                        print("[VOID HUB V2 KA200] PC boost ON / 200 CPS target")
                    end
                elseif label:find("KILL AURA: OFF",1,true) then
                    if pcEnabled then
                        stopAutoClicker()
                        print("[VOID HUB V2 KA200] PC boost OFF")
                    end
                end
            end
            bind(pcToggle:GetPropertyChangedSignal("Text"),syncPCAura)
            task.defer(syncPCAura)
        end
        bind(RunService.Heartbeat,function()
            if not live or not active or not button.Parent or not card.Parent then
                stopAutoClicker()
                return
            end
            if not ((mobile and enabled) or (not mobile and pcEnabled)) then return end
            local now=os.clock()
            if now-last<0.05 then return end
            last=now
            if UIS:GetFocusedTextBox() then
                combatTarget=nil
                restoreAll()
                return
            end
            local character=player.Character
            local root=character and character:FindFirstChild("HumanoidRootPart")
            local hum=character and character:FindFirstChildOfClass("Humanoid")
            if not root or not hum or hum.Health<=0 then
                combatTarget=nil
                restoreAll()
                return
            end
            local nearest,nearestDist=nil,mobileRange
            for _,other in ipairs(Players:GetPlayers()) do
                if other~=player and other.Character then
                    local targetRoot=other.Character:FindFirstChild("HumanoidRootPart")
                    local targetHum=other.Character:FindFirstChildOfClass("Humanoid")
                    if targetRoot and targetHum and targetHum.Health>0 then
                        local dist=(targetRoot.Position-root.Position).Magnitude
                        if dist<=nearestDist then
                            nearest,nearestDist=other,dist
                        end
                    end
                end
            end
            if not nearest then
                combatTarget=nil
                if trackedTarget then restoreAll() end
                return
            end
            local targetRoot=enlarge(nearest)
            combatTarget=targetRoot and nearest or nil
            -- Rebind on respawn and suppress newly playing attack tracks.
            -- No more 150-ms delay that allowed punch-animation flicker.
            bindAttackAnimations()
        end)
        bind(card.AncestryChanged,function(_,parent)
            if not parent then
                active=false
                stopAutoClicker()
            end
        end)
        cleanupActions[#cleanupActions+1]=stopAutoClicker
        bind(player.CharacterRemoving,function()
            unbindAttackAnimations()
            combatTarget=nil
            restoreAll()
        end)
        bind(Players.PlayerRemoving,function(other) restoreOne(other) end)
        print("[VOID HUB V2 KA200] Mobile touch engine and PC 200-CPS input booster installed; server hits unverified")
    end
    local function isNativeAuraButton(item)
        if not item:IsA("TextButton") or item.Name=="VoidHubV2MobileKillAuraV377" then
            return false
        end
        if item.Name=="KillAuraToggle" or item.Name=="MobileKillAuraToggle" then
            return true
        end
        local label=tostring(item.Text):upper()
        return item.Parent and item.Parent.Name=="AttackKillAuraTest"
            and (label:find("KILL AURA:",1,true)
                or label:find("MOBILE AURA:",1,true))
    end
    local function scan(root)
        if not live or not root then return end
        for _,item in ipairs(root:GetDescendants()) do
            if isNativeAuraButton(item) then
                local screen=item:FindFirstAncestorOfClass("ScreenGui")
                if screen and screen.Name~="VoidHubV2LoadError" then
                    addToCard(item)
                end
            end
        end
    end
    local pg=player:WaitForChild("PlayerGui",15)
    if not pg then return end
    -- V2 may render in PlayerGui, CoreGui, or the executor's gethui().
    -- Watching only PlayerGui was why some executors showed no new control.
    local roots={pg}
    pcall(function()
        local cg=game:GetService("CoreGui")
        if cg then roots[#roots+1]=cg end
    end)
    pcall(function()
        if type(gethui)=="function" then
            local ui=gethui()
            if ui and ui~=pg then roots[#roots+1]=ui end
        end
    end)
    local function checkNew(item)
        if not live then return end
        if isNativeAuraButton(item) then
            task.defer(function() addToCard(item) end)
        end
    end
    for _,root in ipairs(roots) do
        pcall(function() bind(root.DescendantAdded,checkNew) end)
    end
    task.spawn(function()
        for i=1,80 do
            if not live then return end
            for _,root in ipairs(roots) do pcall(scan,root) end
            task.wait(0.5)
        end
    end)
    if type(env)=="table" then
        env.__VOIDHUB_V377_MOBILE_CLEANUP=function()
            live=false
            for _,fn in ipairs(cleanupActions) do pcall(fn) end
            for _,conn in ipairs(connections) do
                pcall(function() conn:Disconnect() end)
            end
        end
    end
end
task.spawn(function()
    print("[VOID HUB V2 KA200] 2026-12-19 input scheduler loaded for PC and mobile")
    local ok,err=pcall(startV2MobileAuraV377)
    if not ok then warn("[VOID HUB V377] Mobile aura installer: "..tostring(err)) end
end)

-- Start the Settings observer only after a build successfully compiles.
-- It must still start BEFORE run(), which can block in its own UI loop.
startNativeHeadSwitch()
restoreOriginalV2GuiSize()

-- V385: The 2 MB V2 core can exceed the old 24-second GUI timeout on
-- mobile executors. Watch for the real V2 UI without reporting a false
-- failure during a slow launch, and clear a stale warning if UI arrives late.
-- This does not bypass the V2 whitelist or alter V3.
local _v385CoreState="WAITING FOR MAIN CORE"
task.spawn(function()
    local reported=false
    for check=1,90 do
        task.wait(2)
        local ok,gui=pcall(_v376GuiExists)
        if ok and gui then
            local player=game:GetService("Players").LocalPlayer
            local pg=player and player:FindFirstChildOfClass("PlayerGui")
            local old=pg and pg:FindFirstChild("VoidHubV2LoadError")
            if old then old:Destroy() end
            if reported then
                print("[VOID HUB V385] V2 GUI appeared; obsolete load warning cleared.")
            end
            return
        end
        local elapsed=check*2
        local coreFinished=string.find(_v385CoreState,"RETURNED",1,true)
            or string.find(_v385CoreState,"FAILED",1,true)
        if not reported and (elapsed>=75 or (coreFinished and elapsed>=45)) then
            local player=game:GetService("Players").LocalPlayer
            local pg=player and player:FindFirstChildOfClass("PlayerGui")
            -- Keep any more specific download/runtime error already visible.
            if not (pg and pg:FindFirstChild("VoidHubV2LoadError")) then
                local username=player and player.Name or "unknown"
                local phase="NO CHECKPOINT REACHED"
                pcall(function()
                    local env=type(getgenv)=="function" and getgenv() or _G
                    phase=tostring(env.__VOIDHUB_V386_STAGE or phase)
                end)
                local blocker=""
                pcall(function()
                    if pg and pg:FindFirstChild("VoidHubAccessDenied") then
                        blocker="\nV2 reports access denied; check its own access screen."
                    elseif pg and pg:FindFirstChild("VoidHubStartupError") then
                        blocker="\nV2 has an internal startup error GUI; open that window."
                    end
                end)
                _v376ShowFailure("GUI NOT DETECTED",
                    "No V2 GUI after "..tostring(elapsed).."s. Roblox @"
                    ..tostring(username).."\nMain V2 state: "
                    ..tostring(_v385CoreState)
                    .."\nLast core stage: "..phase..blocker
                    .."\nSend the first red executor-console error to the V2 owner.")
                reported=true
            end
        end
    end
end)
-- V392: SUNAX111's reported "Incomplete statement" happens in the
-- generated inner V2 source, not the top-level loader. Run the existing
-- source-patch preflight in strict validation mode for this account.
-- This rejects invalid candidate edits instead of accepting the optimized
-- no-op preflight. V2-only; other players and V3 remain unchanged.
local function _v392ValidateSunaxV2()
    local player=game:GetService("Players").LocalPlayer
    if not player or string.lower(tostring(player.Name))~="sunax111" then return end
    local env=_G
    pcall(function()
        if type(getgenv)=="function" and type(getgenv())=="table" then
            env=getgenv()
        end
    end)
    env.__VOIDHUB_V2_SAFE_PREFLIGHT=true
    -- Discard stale prepared/compiled builds without touching user settings.
    env.__VOIDHUB_V2_ONLY_V314_COMPILED=nil
    env.__VOIDHUB_V2_ONLY_BUILD_CACHE=nil
    env.__VOIDHUB_V2_ONLY_COMPILER_REVISION=nil
    warn("[VOID HUB V392] SUNAX111: strict V2 source validation enabled; older build cache cleared")
end
_v392ValidateSunaxV2()
print(string.format("[VOID HUB V2 FAST BOOT] Executing main core at %.2fs",os.clock()-_v2BootAt))
_v385CoreState="RUNNING MAIN V2"
local success,result=pcall(run)
_v385CoreState=success and (usingFallback and "FALLBACK RETURNED" or "MAIN RETURNED")
    or ((usingFallback and "FALLBACK FAILED: " or "MAIN FAILED: ")..tostring(result))
if not success then
    _v376Record("RUNTIME "..(usingFallback and "fallback" or "main"),result)
    warn("[VOID HUB V367] "..(usingFallback and "V355 fallback" or "Main V2").." runtime error: "..tostring(result))
    if usingFallback then
        _v376ShowFailure("RUNTIME","V2 fallback failed. See error above.")
        return
    end
    -- V391: A broken inner V2 compiler can be specific to the newest
    -- package. Do not stop before trying the separate V355 V2-only fallback.
    -- The original error is kept in the console and shown if recovery fails.
    if string.find(tostring(result),"V2 package compilation failed",1,true) then
        warn("[VOID HUB V391] Latest V2 core has an inner syntax error; attempting the V2 fallback.")
    end
    -- One attempt only. Fallback is the older V355 snapshot, so newer
    -- whitelist changes/features may be missing from this backup.
    warn("[VOID HUB V367] Trying older V355 runtime fallback; it may not contain the newest V2 whitelist.")
    local fallback=fetchCompiled(fallbackRequest,"V355 runtime fallback")
    if not fallback then
        _v376ShowFailure("RUNTIME FALLBACK",
            "Main V2 failed: "..string.sub(tostring(result),1,320)
            .."\nV355 fallback could not download or compile.")
        return
    end
    _v385CoreState="RUNNING RUNTIME FALLBACK"
    local fallbackOK,fallbackResult=pcall(fallback)
    _v385CoreState=fallbackOK and "FALLBACK RETURNED"
        or ("FALLBACK FAILED: "..tostring(fallbackResult))
    if not fallbackOK then
        _v376ShowFailure("RUNTIME FALLBACK",
            "Main V2 failed: "..string.sub(tostring(result),1,190)
            .."\nFallback error: "..string.sub(tostring(fallbackResult),1,250))
        return
    end
    return fallbackResult
end
return result
