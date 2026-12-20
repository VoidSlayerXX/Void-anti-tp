-- VoidHub V3 cross-executor boot R4 + FH2 rigid Follow / native Head UI + R22 Script Watch.
-- This launcher uses supported HTTP APIs when available. It does not bypass
-- executor limitations or modify the underlying V3 Freeze/combat modules.
local _v3StartupTime=os.clock()
print("[VOID HUB V3 FH2] Loader started: rigid 4-stud Follow + Head UI ON/OFF")
print("[VOID HUB V3 AUTO BLOCK R2] Loading updated 0.10s refresh engine; verify Defense status [R2]")
local url="https://raw.githubusercontent.com/VoidSlayerXX/Void-anti-tp/v3/VoidHubV3_Test.lua?rev=V3R13_AUTOBLOCK_R2_20261221_"..tostring(os.time()).."_"..tostring(math.random(100000,999999))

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
print(string.format("[VOID HUB V3 FAST BOOT] Download complete at %.2fs",os.clock()-_v3StartupTime))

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
print(string.format("[VOID HUB V3 FAST BOOT] Launcher compiled at %.2fs",os.clock()-_v3StartupTime))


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

-- Start the R22 Script Watch; native tab placement remains unchanged.
-- The V3 core also loads the module, but its shared active flag prevents duplicates.
local function preloadWatchR22()
    local watchUrl="https://raw.githubusercontent.com/VoidSlayerXX/Void-anti-tp/v3/VoidHubV3_ScriptWatch_R21.lua?ui=R22_EVIDENCE_ONLY_20261212"
    local body
    local candidates={}
    local function addCandidate(fn)
        if type(fn)=="function" then candidates[#candidates+1]=fn end
    end
    addCandidate(env.request)
    addCandidate(env.http_request)
    if type(env.syn)=="table" then addCandidate(env.syn.request) end
    if type(env.http)=="table" then addCandidate(env.http.request) end
    addCandidate(request)
    addCandidate(http_request)
    for _,fn in ipairs(candidates) do
        if type(fn)=="function" then
            local ok,r=pcall(fn,{Url=watchUrl,Method="GET"})
            if ok and type(r)=="table" then
                local code=tonumber(r.StatusCode or r.Status)
                local content=r.Body or r.body
                if (not code or (code>=200 and code<300))
                    and type(content)=="string" and #content>10000 then
                    body=content
                    break
                end
            end
        end
    end
    if not body then
        local ok,r=pcall(function() return game:HttpGet(watchUrl) end)
        if ok and type(r)=="string" and #r>10000 then body=r end
    end
    if not body then
        warn("[VOID HUB V3 WATCH R22] Preload unavailable; core will retry")
        return
    end
    local ok,fn=pcall(loadstring,body)
    if ok and type(fn)=="function" then
        local started,err=pcall(fn)
        if not started then warn("[VOID HUB V3 WATCH R22] Start error: "..tostring(err)) end
    else
        warn("[VOID HUB V3 WATCH R22] Module failed to compile")
    end
end
-- V3: fully remove the retired Notify add-on. This also shuts down an
-- already-loaded copy on re-execute and restores its native prompt states.
-- The original packed V3 GUI, Freeze, whitelist and all other modules stay intact.
local function removeRetiredNotify()
    local cleanup=env.__VOIDHUB_V3_CONSENT_CLEANUP
    if type(cleanup)=="function" then
        local ok,err=pcall(cleanup)
        if not ok then warn("[VOID HUB V3] Old Notify cleanup failed: "..tostring(err)) end
    end
    local user=game:GetService("Players").LocalPlayer
    local roots={}
    if user then
        local pg=user:FindFirstChildOfClass("PlayerGui")
        if pg then roots[#roots+1]=pg end
    end
    pcall(function() roots[#roots+1]=game:GetService("CoreGui") end)
    if type(gethui)=="function" then
        pcall(function()
            local root=gethui()
            if root then roots[#roots+1]=root end
        end)
    end
    for _,root in ipairs(roots) do
        for _,obj in ipairs(root:GetDescendants()) do
            if obj.Name=="V3ConsentRequestsCard" and obj:IsA("Frame") then
                obj:Destroy()
            end
        end
    end
    print("[VOID HUB V3] Retired Notify card removed; no Notify module loading")
end

-- V3 N1: controlled, manual RequestPrompt panel.
-- This is NOT the recovered SpamNotify broadcast loop: it never iterates
-- recipients automatically and never sends repeated requests in a timer.
-- Retired Notify installer removed; cleanup stays active.
pcall(removeRetiredNotify)
-- N7: the native Nightfall UI module owns the visible Movement dock.
-- Disable the older N3-N6 bottom-of-scroll card installer so it cannot
-- create duplicate controls or reset the native Movement canvas.
local oldMovementCleanup=env.__VOIDHUB_V3_NOTIFY_SAFE_CLEANUP
if type(oldMovementCleanup)=="function" then
    pcall(oldMovementCleanup)
end
env.__VOIDHUB_V3_NOTIFY_SAFE_CLEANUP=nil
env.__VOIDHUB_V3_MOVEMENT_EXTRAS_INSTALLER=nil
-- Fast boot: the V3 core already starts R22 in a background task.
-- A delayed fallback avoids a second, blocking download before the GUI.
task.delay(8,function()
    if env.__VOIDHUB_V3_WATCH_R21_ACTIVE then return end
    warn("[VOID HUB V3 FAST BOOT] Script Watch not active; starting fallback")
    pcall(preloadWatchR22)
end)
resetSavedFreezeForThisLaunch()
-- V3 V384: mobile-only NewAura dual-touch autoclicker in the native Kill Aura card.
-- The PC Aura engine remains unchanged, and no mouse events are sent on mobile.
local function startV3MobileAuraV384()
    local Players=game:GetService("Players")
    local UIS=game:GetService("UserInputService")
    local RunService=game:GetService("RunService")
    local player=Players.LocalPlayer
    if not player then return end
    local env
    pcall(function() if type(getgenv)=="function" then env=getgenv() end end)
    if type(env)=="table" and type(env.__VOIDHUB_V3_V384_MOBILE_CLEANUP)=="function" then
        pcall(env.__VOIDHUB_V3_V384_MOBILE_CLEANUP)
    end
    local live=true
    local connections={}
    local cleanupActions={}
    local installed=setmetatable({}, {__mode="k"})
    local mobile=UIS.TouchEnabled and not UIS.KeyboardEnabled
    -- Keep the original PC 400-CPS Aura separate. On desktop the
    -- mobile-only control is visible but cannot start touch input.
    local function bind(signal,callback)
        local conn=signal:Connect(callback)
        connections[#connections+1]=conn
        return conn
    end
    -- V381: mobile touch autoclicker, configured for a 200 CPS target (no mouse).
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
            if not ended then warn("[VOID HUB V3 KA200] TOUCH END: "..tostring(why)) end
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
        local attack=card:FindFirstAncestorOfClass("ScrollingFrame")
        if not attack or attack.Name~="Attack" then
            warn("[VOID HUB V3] Mobile Aura: native PvP tab not found; no GUI changed")
            return
        end
        -- V3 M4: NEVER resize or insert controls into the native Kill Aura
        -- card. The layout was restored after several overlapping patches.
        -- The separate card below all native sections is safe on PC/mobile.
        if attack:FindFirstChild("V3MobileAuraSection") then return end
        if mobile then
            local older=card:FindFirstChild("MobileKillAuraToggle")
            if older and older:IsA("GuiObject") then
                older.Visible=false
                older.Active=false
            end
            pcToggle.Visible=false
            pcToggle.Active=false
        end
        local mobileCard=Instance.new("Frame")
        mobileCard.Name="V3MobileAuraSection"
        mobileCard.Size=UDim2.new(1,-20,0,108)
        mobileCard.Position=UDim2.fromOffset(10,0)
        mobileCard.BackgroundColor3=Color3.fromRGB(19,26,38)
        mobileCard.BorderSizePixel=0
        mobileCard.ClipsDescendants=true
        mobileCard.Parent=attack
        local border=Instance.new("UIStroke")
        border.Color=Color3.fromRGB(98,141,173)
        border.Transparency=0.48
        border.Thickness=1
        border.Parent=mobileCard
        local corner=Instance.new("UICorner")
        corner.CornerRadius=UDim.new(0,9)
        corner.Parent=mobileCard
        local title=Instance.new("TextLabel")
        title.Name="MobileAuraTitle"
        title.BackgroundTransparency=1
        title.Size=UDim2.new(1,-20,0,25)
        title.Position=UDim2.fromOffset(10,8)
        title.Font=Enum.Font.GothamBold
        title.TextSize=12
        title.TextXAlignment=Enum.TextXAlignment.Left
        title.TextColor3=Color3.fromRGB(176,210,243)
        title.Text=mobile and "MOBILE KILL AURA / TOUCH" or "MOBILE KILL AURA / MOBILE ONLY"
        title.Parent=mobileCard
        local button=pcToggle:Clone()
        button.Name="VoidHubV3MobileKillAuraV384"
        button.Visible=true
        button.Active=mobile
        button.AutoButtonColor=mobile
        button.AnchorPoint=Vector2.new(0,0)
        button.Position=UDim2.fromOffset(10,37)
        button.Size=UDim2.fromOffset(168,30)
        button.LayoutOrder=5
        button.ZIndex=pcToggle.ZIndex+1
        if button:IsA("TextButton") then
            button.Text=mobile and "MOBILE KILL AURA: OFF [200]"
                or "MOBILE KILL AURA: MOBILE ONLY"
            button.TextSize=11
            button.TextTruncate=Enum.TextTruncate.AtEnd
        end
        button.Parent=mobileCard
        -- Restore an immediately visible 200-CPS mobile toggle IN the original
        -- Kill Aura card as well. No resizing or moving existing native cards.
        local inlineMobile=nil
        if mobile then
            local stale=card:FindFirstChild("VoidHubV3MobileInline200")
            if stale then stale:Destroy() end
            inlineMobile=pcToggle:Clone()
            inlineMobile.Name="VoidHubV3MobileInline200"
            inlineMobile.Visible=true
            inlineMobile.Active=true
            inlineMobile.AutoButtonColor=true
            inlineMobile.Position=pcToggle.Position
            inlineMobile.Size=pcToggle.Size
            inlineMobile.AnchorPoint=pcToggle.AnchorPoint
            inlineMobile.ZIndex=pcToggle.ZIndex+2
            inlineMobile.Text="MOBILE KILL AURA: OFF [200]"
            inlineMobile.Parent=card
            print("[VOID HUB V3 MOBILE UI] Restored 200-CPS button inside original Kill Aura card")
        end
        local info=Instance.new("TextLabel")
        info.Name="MobileAuraInfo"
        info.BackgroundTransparency=1
        info.Position=UDim2.fromOffset(10,73)
        info.Size=UDim2.new(1,-20,0,25)
        info.Font=Enum.Font.Gotham
        info.TextColor3=Color3.fromRGB(154,166,186)
        info.TextXAlignment=Enum.TextXAlignment.Left
        info.TextSize=11
        info.TextWrapped=true
        info.Text=mobile and "Dual-touch auto click • 200 CPS target (device-limited)"
            or "Mobile touch only; PC Kill Aura is separate"
        info.Parent=mobileCard

        local function placeMobileAura()
            if not live or not mobileCard.Parent or not attack.Parent then return end
            local layout=attack:FindFirstChildOfClass("UIListLayout")
            local maximumOrder,lowest=0,0
            for _,other in ipairs(attack:GetChildren()) do
                if other~=mobileCard and other:IsA("GuiObject") then
                    maximumOrder=math.max(maximumOrder,other.LayoutOrder)
                    if other.Visible and other.Position.Y.Scale==0
                        and other.Size.Y.Scale==0 and other.Size.Y.Offset>0
                        and other.Size.Y.Offset<950 then
                        local label=other.Name:lower()
                        local decoration=label:find("background",1,true)
                            or label:find("overlay",1,true)
                            or label:find("divider",1,true)
                        if not decoration then
                            lowest=math.max(lowest,
                                other.Position.Y.Offset+other.Size.Y.Offset)
                        end
                    end
                end
            end
            mobileCard.LayoutOrder=maximumOrder+100
            mobileCard.Position=UDim2.fromOffset(10,math.ceil(lowest+20))
            local bottom=lowest+mobileCard.Size.Y.Offset+46
            if layout then
                bottom=math.max(bottom,layout.AbsoluteContentSize.Y+32)
            end
            if bottom>attack.CanvasSize.Y.Offset then
                attack.CanvasSize=UDim2.new(attack.CanvasSize.X.Scale,
                    attack.CanvasSize.X.Offset,attack.CanvasSize.Y.Scale,
                    math.ceil(bottom))
            end
        end
        task.defer(placeMobileAura)
        task.delay(2,placeMobileAura)
        task.delay(5,placeMobileAura)
        bind(attack.ChildAdded,function(obj)
            if obj~=mobileCard and obj:IsA("GuiObject") then
                task.delay(0.35,placeMobileAura)
            end
        end)
        cleanupActions[#cleanupActions+1]=function()
            if mobileCard and mobileCard.Parent then mobileCard:Destroy() end
            if inlineMobile and inlineMobile.Parent then inlineMobile:Destroy() end
        end
        -- V379: use the uploaded PC Aura design: 200 CPS target, 15-stud gate,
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
            if inlineMobile and inlineMobile.Parent then
                inlineMobile.Text=button.Text
                inlineMobile.BackgroundColor3=button.BackgroundColor3
            end
        end
        render()
        -- Independent mobile autoclicker. The Heartbeat below ONLY tracks
        -- targets/hitboxes. This thread aims for 200 taps/s; effective rate depends on engine scheduling.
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
                                    warn("[VOID HUB V3 KA200] Input unavailable: "..tostring(method))
                                end
                                break
                            elseif method~=lastMethod then
                                lastMethod=method
                                print("[VOID HUB V3 KA200] "..tostring(method)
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
        local function toggleMobile200()
            if not live or not active or not mobile then return end
            if enabled then
                stopAutoClicker()
                print("[VOID HUB V3 V384] Mobile touch autoclicker OFF")
            else
                enabled=true
                render()
                bindAttackAnimations()
                startAutoClicker()
                print("[VOID HUB V3 V384] Mobile autoclicker ON; No Hit Animations active (movement preserved)")
            end
        end
        bind(button.MouseButton1Click,toggleMobile200)
        if inlineMobile then bind(inlineMobile.MouseButton1Click,toggleMobile200) end
        -- The native PC toggle still owns ON/OFF and its original handler.
        -- Only mirror that state to a separate 200-CPS input attempt scheduler.
        -- PC native Kill Aura keeps its own 400-CPS target; no duplicate PC input loop.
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
        print("[VOID HUB V3 KA200] Mobile touch module ready; native PC Aura targets 400 CPS (hits unverified)")
    end
    local function isNativeAuraButton(item)
        if not item:IsA("TextButton") then return false end
        if item.Name=="VoidHubV3MobileKillAuraV384"
            or item.Name=="VoidHubV3MobileInline200" then return false end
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
                if screen and screen.Name~="VoidHubV3LoadError" then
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
    -- V3 R5: respond to newly created UI and button text changes instead of
    -- scanning every UI descendant 80 times over 40 seconds during startup.
    local textWatched=setmetatable({}, {__mode="k"})
    local function checkNew(item)
        if not live or not item:IsA("TextButton")
            or item.Name=="VoidHubV3MobileKillAuraV384"
            or item.Name=="VoidHubV3MobileInline200" then return end
        local function checkText()
            if not live or not item.Parent then return end
            if isNativeAuraButton(item) then
                task.defer(function()
                    if live and item.Parent then addToCard(item) end
                end)
            end
        end
        if not textWatched[item] then
            textWatched[item]=true
            bind(item:GetPropertyChangedSignal("Text"),checkText)
        end
        checkText()
    end
    for _,root in ipairs(roots) do
        pcall(function() bind(root.DescendantAdded,checkNew) end)
    end
    task.spawn(function()
        -- Cover existing buttons and late initialization, without constant scans.
        for _,delay in ipairs({0,1,2,4,8,16}) do
            if not live then return end
            if delay>0 then task.wait(delay) end
            for _,root in ipairs(roots) do pcall(scan,root) end
        end
    end)
    if type(env)=="table" then
        env.__VOIDHUB_V3_V384_MOBILE_CLEANUP=function()
            live=false
            for _,fn in ipairs(cleanupActions) do pcall(fn) end
            for _,conn in ipairs(connections) do
                pcall(function() conn:Disconnect() end)
            end
        end
    end
end

task.spawn(function()
    print("[VOID HUB V3 KA200] 2026-12-19 input scheduler loaded for PC and mobile")
    local ok,err=pcall(startV3MobileAuraV384)
    if not ok then warn("[VOID HUB V3 V384] Mobile Aura installer: "..tostring(err)) end
end)

-- V3 I2: restore original LOCAL avatar appearance when Invisible is turned OFF.
-- This only watches Invisible controls; no movement, camera, server calls, or Notify edits.
local function startV3InvisibleRestoreI2()
    local Players=game:GetService("Players")
    local me=Players.LocalPlayer
    if not me then return end
    local env2=_G
    pcall(function()
        if type(getgenv)=="function" and type(getgenv())=="table" then env2=getgenv() end
    end)
    if type(env2.__VOIDHUB_V3_I2_RESTORE_CLEANUP)=="function" then
        pcall(env2.__VOIDHUB_V3_I2_RESTORE_CLEANUP)
    end
    local alive=true
    local connections={}
    local watched=setmetatable({}, {__mode="k"})
    local originals=setmetatable({}, {__mode="k"})
    local snapshotCharacter=nil
    local invisOn=false
    local function bind(signal,fn)
        local conn=signal:Connect(fn)
        connections[#connections+1]=conn
        return conn
    end
    local function record(obj)
        if not obj.Parent or originals[obj] then return end
        if obj:IsA("BasePart") then
            originals[obj]={kind="part",transparency=obj.Transparency,
                modifier=obj.LocalTransparencyModifier}
        elseif obj:IsA("Decal") or obj:IsA("Texture") then
            originals[obj]={kind="detail",transparency=obj.Transparency}
        end
    end
    local function snapshot()
        local character=me.Character
        if not character then return end
        if character~=snapshotCharacter then
            originals=setmetatable({}, {__mode="k"})
            snapshotCharacter=character
        end
        for _,obj in ipairs(character:GetDescendants()) do pcall(record,obj) end
        print("[VOID HUB V3 I2] Avatar visibility baseline captured")
    end
    local function restore()
        if not alive or invisOn then return end
        for obj,old in pairs(originals) do
            if obj and obj.Parent then
                pcall(function()
                    if old.kind=="part" then
                        obj.Transparency=old.transparency
                        obj.LocalTransparencyModifier=old.modifier
                    else
                        obj.Transparency=old.transparency
                    end
                end)
            end
        end
    end
    local function queueRestore()
        restore()
        -- The original GUI callback may finish changing visibility after
        -- the button text changes. Restore again after its deferred work.
        for _,delay in ipairs({0.05,0.20,0.60,1.5}) do
            task.delay(delay,function()
                if alive and not invisOn then restore() end
            end)
        end
        print("[VOID HUB V3 I2] Invisible OFF -> original avatar visibility restored")
    end
    local function readState(button)
        local label=tostring(button.Text):lower()
        if label:find("%f[%a]off%f[%A]") then return false end
        if label:find("%f[%a]on%f[%A]") then return true end
        return nil
    end
    local function isInvisibleControl(button)
        if not button:IsA("TextButton") then return false end
        local desc=(tostring(button.Name).." "..tostring(button.Text)):lower()
        if desc:find("invis",1,true) then return true end
        local parent=button.Parent
        if parent and tostring(parent.Name):lower():find("invis",1,true) then
            return true
        end
        if parent then
            local buttonCount=0
            local hasInvisibleLabel=false
            for _,sibling in ipairs(parent:GetChildren()) do
                if sibling:IsA("TextButton") then buttonCount+=1 end
                if sibling:IsA("TextLabel") and
                    tostring(sibling.Text):lower():find("invis",1,true) then
                    hasInvisibleLabel=true
                end
            end
            return buttonCount==1 and hasInvisibleLabel
        end
        return false
    end
    local function watch(button)
        if not alive or watched[button] or not isInvisibleControl(button) then return end
        watched[button]=true
        local initial=readState(button)
        if initial==true then invisOn=true
        elseif initial==false and not snapshotCharacter then snapshot() end
        bind(button.InputBegan,function(input)
            if not alive then return end
            local t=input.UserInputType
            if t==Enum.UserInputType.MouseButton1 or t==Enum.UserInputType.Touch then
                local state=readState(button)
                if state==false or (state==nil and not invisOn) then snapshot() end
            end
        end)
        bind(button:GetPropertyChangedSignal("Text"),function()
            local state=readState(button)
            if state~=nil then
                local wasOn=invisOn
                invisOn=state
                if not state and (wasOn or snapshotCharacter) then queueRestore() end
            end
        end)
        bind(button.Activated,function()
            task.defer(function()
                if not alive then return end
                local state=readState(button)
                if state==nil then
                    invisOn=not invisOn
                    if not invisOn then queueRestore() end
                elseif state~=invisOn then
                    invisOn=state
                    if not state then queueRestore() end
                end
            end)
        end)
        print("[VOID HUB V3 I2] Watching Invisible control: "..button:GetFullName())
    end
    local roots={}
    local pg=me:FindFirstChildOfClass("PlayerGui") or me:WaitForChild("PlayerGui",12)
    if pg then roots[#roots+1]=pg end
    pcall(function()
        local cg=game:GetService("CoreGui")
        if cg then roots[#roots+1]=cg end
    end)
    pcall(function()
        if type(gethui)=="function" then
            local hui=gethui()
            if hui then roots[#roots+1]=hui end
        end
    end)
    local function tryWatch(obj)
        if alive and obj:IsA("TextButton") then pcall(watch,obj) end
    end
    for _,root in ipairs(roots) do
        pcall(function() bind(root.DescendantAdded,tryWatch) end)
    end
    bind(me.CharacterAdded,function()
        snapshotCharacter=nil
        originals=setmetatable({}, {__mode="k"})
    end)
    task.spawn(function()
        -- V3 R5: initial + short fallback scans. DescendantAdded handles late UI.
        for _,delay in ipairs({0,1,3,8}) do
            if not alive then return end
            if delay>0 then task.wait(delay) end
            for _,root in ipairs(roots) do
                pcall(function()
                    for _,obj in ipairs(root:GetDescendants()) do tryWatch(obj) end
                end)
            end
        end
    end)
    env2.__VOIDHUB_V3_I2_RESTORE_CLEANUP=function()
        if not alive then return end
        invisOn=false
        restore()
        alive=false
        for _,conn in ipairs(connections) do pcall(function() conn:Disconnect() end) end
    end
end

task.spawn(function()
    local ok,err=pcall(startV3InvisibleRestoreI2)
    if not ok then warn("[VOID HUB V3 I2] Invisible restore installer: "..tostring(err)) end
end)

-- V3 N36: native Movement Notify control requests notifications for testers
-- who have explicitly enabled the in-game receiver GUI. Server verifies consent.
task.spawn(function()
    print("[VOID HUB V3 NOTIFY N36] GUI-consent tester loop ON/OFF button.")
    local Players=game:GetService("Players")
    local plr=Players.LocalPlayer
    if not plr then return end
    local scope=env or _G
    if type(scope.__VOIDHUB_V3_N20_STOP)=="function" then
        pcall(scope.__VOIDHUB_V3_N20_STOP)
    end
    local alive=true
    local armed=false
    local gui=nil
    local movement=nil
    local dock=nil
    local toggle=nil
    local status=nil
    local buttonConn=nil
    -- N33: follow the SAME live GUI theme as Lock Emote and native buttons.
    -- Do not rely on a fixed dark blue card or invert a random toggle's colors.
    local nativeOffBg=Color3.fromRGB(47,48,54)
    local nativeOffText=Color3.fromRGB(245,246,249)
    local nativeOnBg=Color3.fromRGB(245,246,249)
    local nativeOnText=Color3.fromRGB(19,21,26)
    local function copyMovementPalette()
        if not gui or not gui.Parent or not dock or not dock.Parent then return end
        local main=gui:FindFirstChild("Main",true)
        local bg=(main and main:IsA("GuiObject")) and main.BackgroundColor3
            or Color3.fromRGB(22,23,27)
        local light=(bg.R*0.22+bg.G*0.70+bg.B*0.08)>0.48
        local fg=light and Color3.fromRGB(28,29,32)
            or Color3.fromRGB(243,244,247)
        local accent=gui:GetAttribute("V188ThemeAccent")
        if typeof(accent)~="Color3" then accent=fg end
        local edge=gui:GetAttribute("V188ThemeEdge")
        if typeof(edge)~="Color3" then edge=accent end
        local bright=(accent.R*0.2126+accent.G*0.7152+accent.B*0.0722)>0.54
        local onFg=bright and Color3.fromRGB(18,19,21)
            or Color3.fromRGB(250,250,251)
        nativeOffBg=bg:Lerp(fg,light and 0.12 or 0.19)
        nativeOffText=fg
        nativeOnBg=accent
        nativeOnText=onFg
        dock.BackgroundColor3=bg:Lerp(accent,light and 0.055 or 0.085)
        local stroke=dock:FindFirstChildOfClass("UIStroke")
        if stroke then stroke.Color=edge end
        local header=dock:FindFirstChild("NativeNotifyTitle")
        if header and header:IsA("TextLabel") then header.TextColor3=fg end
        if status and status.Parent then
            status.TextColor3=light and Color3.fromRGB(72,74,79)
                or Color3.fromRGB(176,178,185)
        end
        local sample=movement and movement:FindFirstChild("TPWalkToggle",true)
        if not (sample and sample:IsA("TextButton")) then
            for _,item in ipairs(movement and movement:GetDescendants() or {}) do
                if item:IsA("TextButton") and item~=toggle
                    and not item:IsDescendantOf(dock)
                    and item.Text:lower():find("off",1,true) then
                    sample=item
                    break
                end
            end
        end
        if sample and sample:IsA("TextButton") and toggle and toggle.Parent then
            toggle.Font=sample.Font
            toggle.TextSize=sample.TextSize
            toggle.BackgroundTransparency=sample.BackgroundTransparency
        end
    end
    local function update()
        if not alive then return end
        if toggle and toggle.Parent then
            toggle.Text=armed and "NOTIFY: ON" or "NOTIFY: OFF"
            toggle.BackgroundColor3=armed and nativeOnBg or nativeOffBg
            toggle.TextColor3=armed and nativeOnText or nativeOffText
        end
        if status and status.Parent then
            status.Text=armed and "ON • TESTERS (60S)" or "OFF • TESTER REQUESTS"
        end
        if gui and gui.Parent then
            gui:SetAttribute("V3NotifyN20Running",armed)
        end
    end
    -- Re-executing V3 and repeated button taps must never stack loops.
    -- Requests only go through the owner's server-side opt-in gate.
    local loopGeneration=0
    local function off()
        armed=false
        loopGeneration+=1
        update()
        print("[VOID HUB V3 NOTIFY N36] Tester requests OFF")
    end
    local function start()
        if not alive or armed then return end
        local remote=game:GetService("ReplicatedStorage"):FindFirstChild("VoidHubV3Notify")
        if not remote or not remote:IsA("RemoteEvent") then
            warn("[VOID HUB V3 NOTIFY N36] No owner-installed VoidHubV3Notify server companion; no requests sent")
            if status and status.Parent then
                status.Text="SERVER COMPANION NOT INSTALLED"
            end
            return
        end
        armed=true
        loopGeneration+=1
        local generation=loopGeneration
        update()
        task.spawn(function()
            while alive and armed and loopGeneration==generation do
                if remote.Parent then
                    local ok,err=pcall(function()
                        remote:FireServer("NotifyTesters")
                    end)
                    if not ok then warn("[VOID HUB V3 NOTIFY N36] Request failed: "..tostring(err)) end
                else
                    off()
                    break
                end
                task.wait(60)
            end
        end)
        print("[VOID HUB V3 NOTIFY N36] Tester notification loop ON (server checks consent and rate limits)")
    end
    local function stop()
        if not alive then return end
        off()
        alive=false
        if buttonConn then pcall(function() buttonConn:Disconnect() end) end
        if gui and gui.Parent then gui:SetAttribute("V3NotifyN20Owned",false) end
        if dock and dock.Parent then dock:Destroy() end
        if scope.__VOIDHUB_V3_N20_STOP==stop then scope.__VOIDHUB_V3_N20_STOP=nil end
    end
    scope.__VOIDHUB_V3_N20_STOP=stop
    local weakSearches=0
    local function findV3()
        weakSearches+=1
        local fallback={}
        local seenGui={}
        local roots={plr:FindFirstChildOfClass("PlayerGui")}
        pcall(function()
            local cg=game:GetService("CoreGui")
            if cg then roots[#roots+1]=cg end
        end)
        pcall(function()
            if type(gethui)=="function" then
                local ui=gethui()
                if ui then roots[#roots+1]=ui end
            end
        end)
        for _,root in ipairs(roots) do
            if root then
                local ok,desc=pcall(function() return root:GetDescendants() end)
                if ok then
                    for _,node in ipairs(desc) do
                        if node:IsA("ScreenGui") and node.Parent then
                            local main=node:FindFirstChild("Main",true)
                            local content=node:FindFirstChild("Content",true)
                            local p=content and content:FindFirstChild("Movement",true)
                            local defense=content and content:FindFirstChild("Defense",true)
                            local attack=content and content:FindFirstChild("Attack",true)
                            -- Monitor can mount after the native Movement page.
                            if main and p and p:IsA("ScrollingFrame")
                                and (defense or attack) then
                                if node:GetAttribute("V3NativeCombatLayout")==true then
                                    return node,p
                                end
                                -- Some executors initialize the native V3 main GUI
                                -- but its Nightfall build marker arrives late.
                                -- Fallback ONLY if exactly one visible hub exists.
                                local name=node.Name:lower()
                                local visible=(not main:IsA("GuiObject") or main.Visible)
                                if name:find("voidhub",1,true)
                                    and not name:find("intro",1,true)
                                    and node.Enabled and visible and not seenGui[node] then
                                    seenGui[node]=true
                                    fallback[#fallback+1]={gui=node,page=p}
                                end
                            end
                        end
                    end
                end
            end
        end
        if weakSearches>=8 and #fallback==1 then
            print("[VOID HUB V3 NOTIFY N20] Native marker delayed; using uniquely visible VoidHub Main GUI.")
            return fallback[1].gui,fallback[1].page
        end
        return nil,nil
    end
    local function restyle()
        if not alive or not dock or not dock.Parent or not movement then return end
        local layout=movement:FindFirstChildOfClass("UIListLayout")
        dock.Size=UDim2.new(1,-18,0,79)
        if layout then
            dock.LayoutOrder=1000001
            local needed=layout.AbsoluteContentSize.Y+20
            if movement.CanvasSize.Y.Offset<needed then
                movement.CanvasSize=UDim2.fromOffset(0,needed)
            end
        else
            -- N33: anchor AFTER the final REAL native Movement control,
            -- including commands/cards added after Lock Emote. The old
            -- LockEmote/SmoothWalk-only anchor could cover later buttons.
            -- Ignore old Notify copies, full-page overlays and giant spacers:
            -- this prevents the previously reported 3-row blank gap.
            local bottom=nil
            local knownTail=0
            local excluded={
                V3N20NotifyAllDock=true,
                V3MovementUtilityDockN8=true,
                V3MovementUtilityDockN7=true,
                V3NotifyMovementCard=true,
                V3InvisibleMovementCard=true
            }
            for _,name in ipairs({"V314LockEmote","V3UXNativeSmoothWalkV4"}) do
                local card=movement:FindFirstChild(name)
                if card and card:IsA("GuiObject") and card.Visible
                    and card.Position.Y.Scale==0 then
                    local height=card.Size.Y.Scale==0
                        and card.Size.Y.Offset or card.AbsoluteSize.Y
                    if height>0 and height<=450 then
                        knownTail=math.max(knownTail,card.Position.Y.Offset+height)
                    end
                end
            end
            -- Include actual native buttons/cards after that tail, but not
            -- arbitrary distant placeholders that inflate scroll height.
            local lastTitle=0
            for _,node in ipairs(movement:GetChildren()) do
                if node:IsA("TextLabel") and node.Name=="V1SectionTitle"
                    and node.Visible and node.Position.Y.Scale==0 then
                    lastTitle=math.max(lastTitle,node.Position.Y.Offset+29)
                end
            end
            local baseline=math.max(100,knownTail,lastTitle)
            bottom=baseline
            for _,node in ipairs(movement:GetChildren()) do
                if node~=dock and node:IsA("GuiObject")
                    and node.Visible and not excluded[node.Name]
                    and node.Position.Y.Scale==0 then
                    local y=node.Position.Y.Offset
                    local height=node.Size.Y.Scale==0
                        and node.Size.Y.Offset or node.AbsoluteSize.Y
                    if height>0 and height<=350
                        and y>=baseline-120
                        and y<=baseline+380 then
                        bottom=math.max(bottom,y+height)
                    end
                end
            end
            dock.Position=UDim2.fromOffset(9,math.ceil(bottom+12))
            -- Never shrink native scroll height; the native emote/layout
            -- installer may still be adding its own final sections.
            local required=math.ceil(dock.Position.Y.Offset+79+22)
            if movement.CanvasSize.Y.Offset<required then
                movement.CanvasSize=UDim2.new(
                    movement.CanvasSize.X.Scale,movement.CanvasSize.X.Offset,
                    0,required)
            end
        end
        toggle.Position=UDim2.fromOffset(8,29)
        toggle.Size=UDim2.new(1,-16,0,31)
        copyMovementPalette()
        update()
    end
    local function install(nativeGui,page)
        gui=nativeGui
        movement=page
        gui:SetAttribute("V3NotifyN20Owned",true)
        -- The old Nightfall dock is replaced, not duplicated.
        local prior=scope.__VOIDHUB_V3_N19_DOCK_CLEANUP
        if type(prior)=="function" then pcall(prior) end
        for _,name in ipairs({
            "V3MovementUtilityDockN8","V3MovementUtilityDockN7",
            "V3NotifyMovementCard","V3N20NotifyAllDock"
        }) do
            local obj=page:FindFirstChild(name)
            if obj then pcall(function() obj:Destroy() end) end
        end
        local frame=Instance.new("Frame")
        frame.Name="V3N20NotifyAllDock"
        frame.BackgroundColor3=Color3.fromRGB(22,23,27)
        frame.BorderSizePixel=0
        frame.ZIndex=1
        -- Native card border, recolored with GUI theme on each restyle.
        local edge=Instance.new("UIStroke")
        edge.Name="NotifyThemeStroke"
        edge.Thickness=1
        edge.Transparency=0.46
        edge.Parent=frame
        frame.Size=UDim2.new(1,-18,0,79)
        frame.Parent=page
        local round=Instance.new("UICorner")
        round.CornerRadius=UDim.new(0,8)
        round.Parent=frame
        local header=Instance.new("TextLabel")
        header.Name="NativeNotifyTitle"
        header.BackgroundTransparency=1
        header.Position=UDim2.fromOffset(8,3)
        header.Size=UDim2.new(1,-16,0,24)
        header.Text="06   NOTIFY"
        header.TextColor3=Color3.fromRGB(243,244,247)
        header.TextSize=11
        header.Font=Enum.Font.GothamBold
        header.TextXAlignment=Enum.TextXAlignment.Left
        header.Parent=frame
        local button=Instance.new("TextButton")
        button.Name="NotifyToggle"
        button.Font=Enum.Font.GothamBold
        button.TextSize=12
        button.Text="NOTIFY: OFF"
        button.BorderSizePixel=0
        button.Parent=frame
        local corner=Instance.new("UICorner")
        corner.CornerRadius=UDim.new(0,7)
        corner.Parent=button
        local info=Instance.new("TextLabel")
        info.Name="NativeNotifyInfo"
        info.BackgroundTransparency=1
        info.TextColor3=Color3.fromRGB(176,178,185)
        info.Font=Enum.Font.Gotham
        info.TextSize=10
        info.TextXAlignment=Enum.TextXAlignment.Left
        info.TextTruncate=Enum.TextTruncate.AtEnd
        info.Position=UDim2.new(0,8,1,-17)
        info.Size=UDim2.new(1,-16,0,15)
        info.Parent=frame
        dock=frame;toggle=button;status=info
        buttonConn=button.Activated:Connect(function()
            if armed then off() else start() end
        end)
        restyle()
        gui:SetAttribute("V3NotifyN20Installed",true)
        print("[VOID HUB V3 NOTIFY N36] Installed opted-in tester loop toggle.")
    end
    task.spawn(function()
        local lastLayout=0
        local searchAttempts=0
        while alive do
            if dock and dock.Parent and gui and gui.Parent and movement and movement.Parent then
                if os.clock()-lastLayout>2 then
                    lastLayout=os.clock()
                    pcall(restyle)
                end
            else
                if armed then off() end
                local found,page=findV3()
                if found then
                    local ok,err=pcall(install,found,page)
                    if not ok then warn("[VOID HUB V3 NOTIFY N20] Install error: "..tostring(err)) end
                else
                    searchAttempts+=1
                    if searchAttempts==12 then
                        warn("[VOID HUB V3 NOTIFY N24] Still looking for native V3 Main/Movement. No separate GUI created.")
                    end
                end
            end
            task.wait(1)
        end
    end)
    print("[VOID HUB V3 NOTIFY N36] Server-validated tester loop installer ready.")
end)

-- V3 KILL BOT R1: add a username field and server-authorized button
-- INSIDE the original V3 Attack tab. Requires owner-installed server code.
-- Separate async addon: a failure cannot interrupt V3 startup or V3 features.
task.defer(function()
    local url="https://raw.githubusercontent.com/VoidSlayerXX/Void-anti-tp/v3/VoidHubV3_KillBot_R1.lua?rev=V3_KILLBOT_R2_AUTO_REPEAT_20261220_"
        ..tostring(os.time()).."_"..tostring(math.random(10000,99999))
    local source
    local candidates={env.request,env.http_request}
    if type(env.syn)=="table" then candidates[#candidates+1]=env.syn.request end
    if type(env.http)=="table" then candidates[#candidates+1]=env.http.request end
    for _,method in ipairs(candidates) do
        if type(method)=="function" then
            local ok,response=pcall(method,{Url=url,Method="GET"})
            if ok and type(response)=="table" then
                local code=tonumber(response.StatusCode or response.Status)
                local content=response.Body or response.body
                if (not code or (code>=200 and code<300))
                    and type(content)=="string" and #content>1000 then
                    source=content
                    break
                end
            end
        end
    end
    if not source then
        local ok,response=pcall(function() return game:HttpGet(url) end)
        if ok and type(response)=="string" and #response>1000 then
            source=response
        end
    end
    if not source then
        warn("[VOID HUB V3 KILL BOT] Addon download unavailable; existing V3 continues.")
        return
    end
    local runner,errorText=loadstring(source)
    if type(runner)~="function" then
        warn("[VOID HUB V3 KILL BOT] Addon compile failed: "..tostring(errorText))
        return
    end
    local ok,why=pcall(runner)
    if not ok then
        warn("[VOID HUB V3 KILL BOT] Addon startup failed: "..tostring(why))
    else
        print("[VOID HUB V3 KILL BOT] Native Attack tab add-on initialized.")
    end
end)

print(string.format("[VOID HUB V3 FAST BOOT] Executing main core at %.2fs",os.clock()-_v3StartupTime))
local success,result=pcall(run)
-- The core may initialize auxiliary modules concurrently. Repair any stale
-- watcher which replaced the new detector while the core was starting.
if not env.__VOIDHUB_V3_WATCH_R21_ACTIVE then
    -- Delayed fallback is already scheduled; do not block core completion.
    print("[VOID HUB V3 FAST BOOT] Script Watch initialization pending")
end
if not success then
    warn("[VOID HUB V3 BOOT R4] Core runtime failed: "..tostring(result))
    return
end
print("[VOID HUB V3 BOOT R4] Core returned successfully")
print(string.format("[VOID HUB V3 FAST BOOT] Core returned at %.2fs (GUI may initialize independently)",os.clock()-_v3StartupTime))
-- V3.6: retire second V4 ScreenGui. Any previous V4 instance is stopped.
-- The safe movement/defense upgrades now live in native V3 sections.
task.defer(function()
    local v4=env.__VOIDHUB_V3_V4_STOP
    if type(v4)=="function" then
        local ok,err=pcall(v4)
        if not ok then warn("[VOID HUB V3.6] Could not stop old V4 panel: "..tostring(err)) end
    end
    local pg=game:GetService("Players").LocalPlayer
    pg=pg and pg:FindFirstChildOfClass("PlayerGui")
    if pg then
        local old=pg:FindFirstChild("VoidHubV3_Upgrade_V4")
        if old and old:IsA("ScreenGui") then
            old:Destroy()
        end
    end
    print("[VOID HUB V3.6] Single-GUI mode; extra V4 panel disabled.")
end)
-- V3.5: main-GUI-only extension; no extra ScreenGui or tabs.
-- Runs independently from optional V4 tools so one failing cannot hide the other.
task.defer(function()
    local nativeURL="https://raw.githubusercontent.com/VoidSlayerXX/Void-anti-tp/v3/VoidHubV3_NativeExtensions_R1.lua?rev=V3R13_ANTIRAGDOLL_FAST8_20261220"
    local source,reason=nil,nil
    local readers={env.request,env.http_request}
    if type(env.syn)=="table" then readers[#readers+1]=env.syn.request end
    if type(env.http)=="table" then readers[#readers+1]=env.http.request end
    for _,fn in ipairs(readers) do
        if type(fn)=="function" then
            local ok,r=pcall(fn,{Url=nativeURL,Method="GET"})
            if ok and type(r)=="table" then
                local status=tonumber(r.StatusCode or r.Status)
                local body=r.Body or r.body
                if (not status or (status>=200 and status<300))
                    and type(body)=="string" and #body>2000 then
                    source=body
                    break
                end
            end
        end
    end
    if not source then
        local ok,r=pcall(function() return game:HttpGet(nativeURL) end)
        if ok and type(r)=="string" and #r>2000 then source=r
        else reason=tostring(r) end
    end
    if not source then
        warn("[VOID HUB V3.5 NATIVE] Download failed: "..tostring(reason))
        return
    end
    local runAddon,err=loadstring(source)
    if type(runAddon)~="function" then
        warn("[VOID HUB V3.5 NATIVE] Compile failed: "..tostring(err))
        return
    end
    local ok,why=pcall(runAddon)
    if not ok then warn("[VOID HUB V3.5 NATIVE] Start failed: "..tostring(why))
    else print("[VOID HUB V3.5 NATIVE] Module started; controls appear INSIDE Defense, Visual, Monitor.") end
end)
-- V3 Commands R1: authorized TFK-style chat controls INSIDE native Defense.
-- Starts OFF. It waits for the existing TFK shield / native HitBack section.
task.defer(function()
    local url="https://raw.githubusercontent.com/VoidSlayerXX/Void-anti-tp/v3/VoidHubV3_ChatCommands_R1.lua?rev=V3_AUTH_CHAT_COMMANDS_R1_20261216"
    local source,reason=nil,nil
    local readers={env.request,env.http_request}
    if type(env.syn)=="table" then readers[#readers+1]=env.syn.request end
    if type(env.http)=="table" then readers[#readers+1]=env.http.request end
    for _,fn in ipairs(readers) do
        if type(fn)=="function" then
            local ok,r=pcall(fn,{Url=url,Method="GET"})
            if ok and type(r)=="table" then
                local code=tonumber(r.StatusCode or r.Status)
                local body=r.Body or r.body
                if (not code or (code>=200 and code<300))
                    and type(body)=="string" and #body>3000 then
                    source=body
                    break
                end
            end
        end
    end
    if not source then
        local ok,r=pcall(function() return game:HttpGet(url) end)
        if ok and type(r)=="string" and #r>3000 then source=r
        else reason=tostring(r) end
    end
    if not source then
        warn("[VOID HUB V3 COMMANDS] Download failed: "..tostring(reason))
        return
    end
    local execute,compileErr=loadstring(source)
    if type(execute)~="function" then
        warn("[VOID HUB V3 COMMANDS] Compile failed: "..tostring(compileErr))
        return
    end
    local ok,err=pcall(execute)
    if not ok then warn("[VOID HUB V3 COMMANDS] Startup failed: "..tostring(err))
    else print("[VOID HUB V3 COMMANDS] Loaded, waiting for native Defense.") end
end)
return result
