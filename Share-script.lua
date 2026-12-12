-- VOID HUB V2 | shared loader | V364 visible Head UI switch
-- V2 only. V3 is never loaded or modified here.
local base = "https://raw.githubusercontent.com/VoidSlayerXX/Void-anti-tp/"
local mainURL = base .. "main/VoidHubV2_Test.lua"
local fixedURL = base .. "ced6e44b47e47dc294c9fe2ad3495e314a8a74a5/VoidHubV2_Test.lua"

if type(loadstring) ~= "function" then
    warn("[VOID HUB V2] This executor does not provide loadstring.")
    return
end

-- Install the Head UI control independently of the legacy Settings finder.
-- The same button works even if V2 must use the V355 fallback build.
local function startVisibleHeadSwitch()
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
            if type(env)=="table" and
                type(env.__VOIDHUB_V364_HEAD_CLEANUP)=="function" then
                pcall(env.__VOIDHUB_V364_HEAD_CLEANUP)
            end
            local prior=pg:FindFirstChild("VoidHubV2HeadSwitchV364")
            if prior then prior:Destroy() end

            local alive=true
            local connections={}
            local popupSeen=setmetatable({}, {__mode="k"})
            local current=type(env)=="table"
                and env.__VOIDHUB_V358_HEAD_UI_ENABLED or nil
            if type(current)~="boolean" and type(readfile)=="function" then
                local success,saved=pcall(readfile,"VoidHubV2_HeadUI.txt")
                if success and (saved=="ON" or saved=="OFF") then
                    current=saved=="ON"
                end
            end
            if type(current)~="boolean" then current=true end

            local function bind(signal,fn)
                local c=signal:Connect(fn)
                connections[#connections+1]=c
                return c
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

            local overlay=Instance.new("ScreenGui")
            overlay.Name="VoidHubV2HeadSwitchV364"
            overlay.ResetOnSpawn=false
            overlay.IgnoreGuiInset=true
            overlay.DisplayOrder=20000
            overlay.Parent=pg
            local button=Instance.new("TextButton")
            button.Name="HeadUIOnOff"
            button.Size=UDim2.fromOffset(162,32)
            button.Position=UDim2.fromOffset(16,80)
            button.AnchorPoint=Vector2.new(0,0)
            button.BorderSizePixel=0
            button.Font=Enum.Font.GothamBold
            button.TextSize=12
            button.ZIndex=10
            button.AutoButtonColor=true
            button.Parent=overlay
            local corner=Instance.new("UICorner")
            corner.CornerRadius=UDim.new(0,8)
            corner.Parent=button
            local border=Instance.new("UIStroke")
            border.Thickness=1
            border.Transparency=0.25
            border.Color=Color3.fromRGB(139,170,215)
            border.Parent=button

            local gui=nil
            local function paint()
                if not alive or not button.Parent then return end
                button.Text=current and "HEAD UI: ON" or "HEAD UI: OFF"
                button.BackgroundColor3=current
                    and Color3.fromRGB(110,160,215)
                    or Color3.fromRGB(48,56,70)
                button.TextColor3=current
                    and Color3.fromRGB(12,20,30)
                    or Color3.fromRGB(241,244,250)
            end
            local function setState(value,persist)
                current=value==true
                if type(env)=="table" then
                    env.__VOIDHUB_V358_HEAD_UI_ENABLED=current
                end
                if gui and gui.Parent then
                    gui:SetAttribute("V358HeadUIEnabled",current)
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
                paint()
            end
            bind(button.Activated,function()
                setState(not current,true)
                print("[VOID HUB V364] HEAD UI "..(current and "ON" or "OFF"))
            end)
            setState(current,false)

            local oldCleanup=nil
            local function silenceLegacyControl()
                if type(env)=="table" then
                    local fn=env.__VOIDHUB_V358_HEAD_UI_CLEANUP
                    if type(fn)=="function" and fn~=oldCleanup then
                        oldCleanup=fn
                        pcall(fn)
                    end
                end
                for _,child in ipairs(pg:GetChildren()) do
                    if child.Name=="VoidHubV2HeadToggleOverlay" then
                        child:Destroy()
                    end
                end
            end
            local function isShown(node)
                if not node or not node.Parent then return false end
                local ancestor=node
                while ancestor do
                    if ancestor:IsA("GuiObject") and not ancestor.Visible then
                        return false
                    end
                    if ancestor:IsA("ScreenGui") and not ancestor.Enabled then
                        return false
                    end
                    ancestor=ancestor.Parent
                end
                return true
            end
            local roots={pg}
            pcall(function()
                roots[#roots+1]=game:GetService("CoreGui")
            end)
            pcall(function()
                if type(gethui)=="function" then
                    local root=gethui()
                    if root then roots[#roots+1]=root end
                end
            end)
            local function locateSettings()
                local panel,launcher,screen=nil,nil,nil
                for _,root in ipairs(roots) do
                    if root and root.Parent then
                        for _,node in ipairs(root:GetDescendants()) do
                            if node.Name=="V188ThemeSettings"
                                and node:IsA("GuiObject")
                                and node:FindFirstAncestorOfClass("ScreenGui") then
                                local candidate=node:FindFirstAncestorOfClass("ScreenGui")
                                if not launcher or isShown(node) then
                                    launcher=node
                                    screen=candidate
                                    panel=node.Parent:FindFirstChild("V188ThemePanel")
                                        or candidate:FindFirstChild("V188ThemePanel",true)
                                end
                                if isShown(node) then return panel,launcher,screen end
                            end
                        end
                    end
                end
                return panel,launcher,screen
            end
            local function refresh()
                if not alive or not overlay.Parent then return end
                silenceLegacyControl()
                local panel,launcher,screen=locateSettings()
                gui=screen
                if type(env)=="table" and
                    type(env.__VOIDHUB_V358_HEAD_UI_ENABLED)=="boolean"
                    and env.__VOIDHUB_V358_HEAD_UI_ENABLED~=current then
                    current=env.__VOIDHUB_V358_HEAD_UI_ENABLED
                    paint()
                end
                local x,y,show
                if panel and isShown(panel) then
                    local p=panel.AbsolutePosition
                    local s=panel.AbsoluteSize
                    x=p.X+s.X-174
                    y=p.Y+10
                    show=true
                elseif launcher and isShown(launcher) then
                    local p=launcher.AbsolutePosition
                    x=p.X-169
                    y=p.Y
                    show=true
                elseif launcher then
                    show=false
                else
                    -- Visible fallback while the GUI is being built. Never hidden
                    -- just because an old build renamed its Settings panel.
                    local camera=workspace.CurrentCamera
                    local width=camera and camera.ViewportSize.X or 900
                    x=width-180
                    y=73
                    show=true
                end
                button.Visible=show
                if show then
                    button.Position=UDim2.fromOffset(
                        math.max(8,math.floor(x)),
                        math.max(8,math.floor(y)))
                end
            end
            local function cleanup()
                if not alive then return end
                alive=false
                for _,c in ipairs(connections) do
                    pcall(function() c:Disconnect() end)
                end
                if overlay.Parent then overlay:Destroy() end
            end
            if type(env)=="table" then
                env.__VOIDHUB_V364_HEAD_CLEANUP=cleanup
            end
            print("[VOID HUB V364] Head UI ON/OFF switch launched independently")
            while alive and overlay.Parent do
                local success,why=pcall(refresh)
                if not success then
                    warn("[VOID HUB V364] Toggle positioning: "..tostring(why))
                end
                task.wait(0.8)
            end
        end)
        if not ok then
            warn("[VOID HUB V364] Head UI switch failed: "..tostring(err))
        end
    end)
end
startVisibleHeadSwitch()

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
    print("[VOID HUB V364] Compiled "..label.." ("..tostring(#source).." bytes)")
    return compiled
end

local nonce=tostring(os.time()).."-"..tostring(math.random(100000,999999))
local run=fetchCompiled(mainURL.."?v364="..nonce,"fresh main V2")
if not run then
    warn("[VOID HUB V364] Main V2 failed! Using older V355 fallback; F9 shows why.")
    run=fetchCompiled(fixedURL.."?v364="..nonce,"V355 fallback")
end
if not run then
    warn("[VOID HUB V364] Neither V2 source compiled.")
    return
end
local success,result=pcall(run)
if not success then
    warn("[VOID HUB V364] V2 runtime error: "..tostring(result))
    return
end
return result