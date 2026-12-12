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
                caption.Size=UDim2.fromOffset(262,31)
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
                toggle.Size=UDim2.fromOffset(176,30)
                toggle.Position=UDim2.fromOffset(305,486)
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
                task.wait(0.5)
            end
        end)
        if not ok then
            warn("[VOID HUB V365] Head UI installer failed: "..tostring(err))
        end
    end)
end
startNativeHeadSwitch()

local function fetchCompiled(url,label)
    local fetched,source=pcall(function()
        return game:HttpGet(url)
    end)
    if not fetched or type(source)~="string" or source=="" then
        warn("[VOID HUB V2] "..label.." download failed: "..tostring(source))
        return nil
    end
    local compiled,why=loadstring(source)
    if type(compiled)~="function" then
        warn("[VOID HUB V2] "..label.." compile failed: "..tostring(why))
        return nil
    end
    print("[VOID HUB V365] Compiled "..label.." ("..tostring(#source).." bytes)")
    return compiled
end

local nonce=tostring(os.time()).."-"..tostring(math.random(100000,999999))
local run=fetchCompiled(mainURL.."?v365="..nonce,"fresh main V2")
if not run then
    warn("[VOID HUB V365] Main V2 failed! Using older V355 fallback; F9 shows why.")
    run=fetchCompiled(fixedURL.."?v365="..nonce,"V355 fallback")
end
if not run then
    warn("[VOID HUB V365] Neither V2 source compiled.")
    return
end
local success,result=pcall(run)
if not success then
    warn("[VOID HUB V365] V2 runtime error: "..tostring(result))
    return
end
return result