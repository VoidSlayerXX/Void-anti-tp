-- VoidHub V3 COMPACT experimental builder (v1).
-- Loads predecoded V3 core bytes; no Base85 payload or runtime decode loop.
-- All V3 feature patching and original behavior are retained.
-- Not verified in Roblox. Do not replace existing V3 production loader.

local _env
pcall(function()
    if type(getgenv)=="function" then _env=getgenv() end
end)
-- V3 VISUAL BRANDING ONLY.
-- Internal V2 object names, compilation caches, whitelist rules and modules stay untouched.
local function _voidHubV3VisualBranding()
    local ok, err = pcall(function()
        local Players = game:GetService("Players")
        local player = Players.LocalPlayer
        if not player then return end

        if type(_env) == "table"
            and type(_env.__VOIDHUB_V3_BRAND_STOP) == "function" then
            pcall(_env.__VOIDHUB_V3_BRAND_STOP)
        end

        local active = true
        local watched = setmetatable({}, {__mode = "k"})
        local links = {}

        local function bind(signal, callback)
            local connection = signal:Connect(callback)
            links[#links + 1] = connection
            return connection
        end

        local function belongsToHub(node)
            local parent = node
            for _ = 1, 12 do
                if not parent then break end
                local name = string.lower(parent.Name or "")
                if string.find(name, "voidhub", 1, true)
                    or string.find(name, "void_hub", 1, true)
                    or string.find(name, "void hub", 1, true)
                    or string.find(name, "whitelistintro", 1, true)
                    or string.find(name, "privateintro", 1, true) then
                    return true
                end
                if parent:IsA("ScreenGui") then break end
                parent = parent.Parent
            end
            return false
        end

        local function visualV3(current, node)
            if type(current) ~= "string" or #current > 280 then return current end
            local changed = current
            changed = changed:gsub("VOIDHUBV2", "VOIDHUBV3")
            changed = changed:gsub("VoidHubV2", "VoidHubV3")
            changed = changed:gsub("voidhubv2", "voidhubv3")
            changed = changed:gsub("VOIDHUB V2", "VOIDHUB V3")
            changed = changed:gsub("VoidHub V2", "VoidHub V3")
            changed = changed:gsub("VOID HUB V2", "VOID HUB V3")
            changed = changed:gsub("Void Hub V2", "Void Hub V3")
            changed = changed:gsub("OBSIDIAN V2", "OBSIDIAN V3")
            if belongsToHub(node) then
                -- A standalone version only: never turn V255 or V26 into V3.
                changed = changed:gsub("%f[%w]V2%f[%W]", "V3")
            end
            -- Never show the V3 version twice, including when an old
            -- V2 header appends its own suffix after a title has been styled.
            if node.Name=="Title" and belongsToHub(node) then
                local clean=changed
                local trimmed=clean:gsub("%s+[Vv][23]%s*$","")
                if trimmed~=clean then
                    clean=trimmed
                    while true do
                        local nextText=clean:gsub("%s+[Vv][23]%s*$","")
                        if nextText==clean then break end
                        clean=nextText
                    end
                    changed=clean.." V3"
                end
            end
            -- The cinematic startup intro uses spaced glyphs: "V 2 . 0".
            -- Update only its Version text, not gameplay numeric values.
            if node.Name=="Version" then
                local root=node
                while root and not root:IsA("ScreenGui") do root=root.Parent end
                if root and (root.Name=="VoidHubV2_Intro" or root.Name=="VoidHubV3_Intro") then
                    changed=changed:gsub("^%s*V%s*2%s*%.%s*0%s*$","V 3 . 0")
                    changed=changed:gsub("^%s*2%s*%.%s*0%s*$","3.0")
                end
            end
            return changed
        end

        local function track(node)
            if not active or watched[node] then return end
            if not (node:IsA("TextLabel") or node:IsA("TextButton")) then return end
            watched[node] = true
            local function apply()
                if not active or not node.Parent then return end
                local old = node.Text
                local new = visualV3(old, node)
                if new ~= old then node.Text = new end
            end
            bind(node:GetPropertyChangedSignal("Text"), apply)
            apply()
        end

        local seenRoots = setmetatable({}, {__mode = "k"})
        local function watchRoot(root)
            if not root or seenRoots[root] then return end
            seenRoots[root] = true
            bind(root.DescendantAdded, track)
            for _, node in ipairs(root:GetDescendants()) do track(node) end
        end

        watchRoot(game:GetService("CoreGui"))
        watchRoot(player:FindFirstChildOfClass("PlayerGui"))
        pcall(function()
            if type(gethui) == "function" then watchRoot(gethui()) end
        end)
        bind(player.ChildAdded, function(child)
            if child:IsA("PlayerGui") then watchRoot(child) end
        end)

        if type(_env) == "table" then
            _env.__VOIDHUB_V3_BRAND_STOP = function()
                active = false
                for _, link in ipairs(links) do
                    pcall(function() link:Disconnect() end)
                end
            end
        end
        print("[VOID HUB V3] Visual GUI, startup and private-access branding enabled")
    end)
    if not ok then warn("[VOID HUB V3] Branding unavailable: "..tostring(err)) end
end
_voidHubV3VisualBranding()

if type(_env)=="table" then
    -- Do not write decoded core into an executor readfile cache.
    _env.__VOIDHUB_V2_NO_DISK_CACHE=true
    -- Reuse only this release. Start UI hooks before the core's entry point.
    -- Only V337 compiled code may be reused. Previous releases incorrectly
    -- accepted the V324 token and returned before the new GUI was installed.
    local priorRevision=_env.__VOIDHUB_V2_COMPILER_REVISION
    -- Rebuild the packed core once when this Follow bridge is first introduced.
    if _env.__VOIDHUB_V3_COMMAND_FOLLOW_V1~=true
        or _env.__VOIDHUB_V3_COMMAND_AURA_V1~=true then
        _env.__VOIDHUB_V2_V314_COMPILED=nil
        _env.__VOIDHUB_V2_BUILD_CACHE=nil
    end
    if priorRevision~="V3G26" then
        _env.__VOIDHUB_V2_V314_COMPILED=nil
        _env.__VOIDHUB_V2_BUILD_CACHE=nil
        print("[VOID HUB V337] STALE CACHE CLEARED: "..tostring(priorRevision))
    end
    if _env.__VOIDHUB_V2_COMPILER_REVISION=="V3G26"
        and _env.__VOIDHUB_V3_COMMAND_FOLLOW_V1==true
        and _env.__VOIDHUB_V3_COMMAND_AURA_V1==true
        and type(_env.__VOIDHUB_V2_V314_COMPILED)=="function" then
        print("[VOID HUB V337] REUSING V337 CORE; refreshing GUI")
        -- The cached V3 fast-path skips normal add-on boots. Reload the
        -- V3-only M3 decline guard here too, replacing any older R6 instance.
        task.defer(function()
            local ok, reason = pcall(function()
                local url = "https://raw.githubusercontent.com/VoidSlayerXX/Void-anti-tp/v3/VoidHubV3_AutoDecline_M3.lua"
                local nonce = tostring(os.time()) .. "-" .. tostring(math.random(100000, 999999))
                local source = game:HttpGet(url .. "?m3=cache-" .. nonce)
                if type(source) ~= "string" or #source < 1000 then
                    error("M3 Auto Decline source missing")
                end
                local init, compileError = loadstring(source)
                if type(init) ~= "function" then
                    error("M3 Auto Decline compile failed: " .. tostring(compileError))
                end
                init()
            end)
            if not ok then
                warn("[VOID HUB V3 M3] Cached startup failed: " .. tostring(reason))
            end
        end)
        -- V3 Command Bot must also boot when the compiled V3 GUI is reused.
        -- The normal end-of-file startup is skipped by this early return.
        task.defer(function()
            local ok, why = pcall(function()
                local url = "https://raw.githubusercontent.com/VoidSlayerXX/Void-anti-tp/v3/VoidHubV3_CommandBot.lua"
                local nonce = tostring(os.time()) .. "-" .. tostring(math.random(100000, 999999))
                local source = game:HttpGet(url .. "?bot=cache-" .. nonce)
                if type(source) ~= "string" or #source < 1000 then
                    error("Command Bot download failed or incomplete")
                end
                local init, syntaxError = loadstring(source)
                if type(init) ~= "function" then
                    error("Command Bot compile failed: " .. tostring(syntaxError))
                end
                init()
            end)
            if not ok then
                warn("[VOID HUB V3 BOT] Cached GUI startup failed: " .. tostring(why))
            end
        end)
        for _,key in ipairs({
            "__VOIDHUB_V314_UI_BOOT",
            "__VOIDHUB_V308_ANIMATION_BOOT",
            "__VOIDHUB_V309_THEME_BOOT"
        }) do
            local startup=_env[key]
            if type(startup)=="function" then task.defer(startup) end
        end
        return _env.__VOIDHUB_V2_V314_COMPILED()
    end
end
local _compactCoreUrl = "https://raw.githubusercontent.com/VoidSlayerXX/Void-anti-tp/v3/VoidHubV3_Compact_CoreData.txt"
local _compactOk, _source = pcall(function()
    return game:HttpGet(_compactCoreUrl .. "?v3compact=1")
end)
if not _compactOk or type(_source) ~= "string" then
    error("[VOID HUB V3 COMPACT] Core download failed: " .. tostring(_source))
end
if #_source ~= 1490614 then
    error("[VOID HUB V3 COMPACT] Core bytes incomplete; received " .. tostring(#_source) .. " expected 1490614")
end
print("[VOID HUB V3 COMPACT] Predecoded core verified; compiling V3 modules...")

-- V3-only presentation correction in the decoded source, before nested compilation.
-- Exact, unique visual replacements. Does not alter gameplay or whitelist checks.
do
    local function replaceV3SourceOnce(old, replacement, label)
        local first=string.find(_source,old,1,true)
        if not first or string.find(_source,old,first+#old,true) then
            warn("[VOID HUB V3] Source branding anchor not unique: "..label)
            return
        end
        _source=string.sub(_source,1,first-1)
            ..replacement..string.sub(_source,first+#old)
        print("[VOID HUB V3] Updated "..label)
    end
    replaceV3SourceOnce(
        [====[if label~="" and not string.find(label,"%s+[Vv]2%s*$") then
                title.Text=label.." V2"
            end]====],
        [====[if label~="" then
                -- V3: remove any old or duplicated version suffixes first.
                local clean=label
                while true do
                    local nextLabel=clean:gsub("%s+[Vv][23]%s*$","")
                    if nextLabel==clean then break end
                    clean=nextLabel
                end
                title.Text=clean.." V3"
            end]====],
        "single V3 GUI title"
    )
    replaceV3SourceOnce(
        [====[UDim2.fromOffset(75,22),"V 2 . 0",]====],
        [====[UDim2.fromOffset(75,22),"V 3 . 0",]====],
        "futuristic intro 3.0"
    )
    replaceV3SourceOnce(
        [====["VOIDHUBV2   /   PRIVATE ACCESS"]====],
        [====["VOIDHUBV3   /   PRIVATE ACCESS"]====],
        "whitelist intro V3 label"
    )
end


-- V3 Command Me Follow bridge: connect .kill to Movement > Follow (4 studs).
-- The packed core, other actions, and the normal Follow button remain unchanged.
do
    local anchor='local _fn,_err\nif type(_cacheEntry)=="table"'
    local start=string.find(_source,anchor,1,true)
    if start and not string.find(_source,anchor,start+#anchor,true) then
        local patch=[==========[
-- Add a bridge only to the decoded native Follow implementation.
do
    local coreAnchor=[====[
    bindGlobal(RunService.Heartbeat, function(dt)
        if not enabled or not alive then return end
        elapsed += math.min(math.max(dt, 0), 0.1)
        if elapsed < UPDATE_INTERVAL then return end
    ]====]
    local where=string.find(_body,coreAnchor,1,true)
    if where and not string.find(_body,coreAnchor,where+#coreAnchor,true) then
        local followBridge=[========[
    -- Allow the V3 Command Me module to reuse this exact 4-stud Follow worker.
    do
        local bridge=Instance.new("BindableFunction")
        bridge.Name="VoidHubV3_CommandFollowBridge"
        bridge.Parent=Gui
        local controllingToken=nil
        local previousFollow=nil
        bridge.OnInvoke=function(operation, targetPlayer, token)
            if not alive or not Gui.Parent then
                return false, "Native Follow is unavailable."
            end
            if operation=="start" then
                if controllingToken~=nil then
                    return false, "Native Follow is busy with another command."
                end
                if typeof(targetPlayer)~="Instance"
                    or not targetPlayer:IsA("Player")
                    or targetPlayer==Player or targetPlayer.Parent~=Players then
                    return false, "Target is no longer in the server."
                end
                previousFollow={
                    enabled=enabled,
                    target=target,
                    targetUserId=targetUserId,
                    targetLabel=targetLabel,
                    inputText=nameBox.Text
                }
                controllingToken=token
                target=targetPlayer
                targetUserId=targetPlayer.UserId
                targetLabel=targetPlayer.Name
                nameBox.Text=targetPlayer.Name
                enabled=true
                elapsed=UPDATE_INTERVAL
                render()
                updateFollow()
                return true
            elseif operation=="stop" then
                if controllingToken==nil or controllingToken~=token then
                    return false, "Command Me does not own this Follow session."
                end
                controllingToken=nil
                local prior=previousFollow
                previousFollow=nil
                if prior and prior.enabled then
                    enabled=true
                    target=prior.target
                    targetUserId=prior.targetUserId
                    targetLabel=prior.targetLabel
                    nameBox.Text=prior.inputText
                    elapsed=UPDATE_INTERVAL
                    render()
                    updateFollow()
                else
                    stopFollow()
                    if prior then nameBox.Text=prior.inputText end
                end
                return true
            end
            return false, "Unknown native Follow action."
        end
        pcall(function()
            local state=_G
            if type(getgenv)=="function" then state=getgenv() end
            if type(state)=="table" then
                state.__VOIDHUB_V3_COMMAND_FOLLOW_V1=true
            end
        end)
    end

        ]========]
        _body=string.sub(_body,1,where-1)..followBridge
            ..string.sub(_body,where)
    else
        warn("[VOID HUB V3 BOT] Native 4-stud Follow bridge anchor missing/ambiguous.")
    end
end
        ]==========]
        -- Outer code is packed; install the Follow patch inside the inner decoded core.
        local nestedInstaller =
            "do\n"
            .."    local marker='local _body = table.concat(_decoded)'\n"
            .."    local at=string.find(_source,marker,1,true)\n"
            .."    if at and not string.find(_source,marker,at+#marker,true) then\n"
            .."        local pos=at+#marker-1\n"
            .."        _source=string.sub(_source,1,pos)..'\\n'.."
            ..string.format("%q",patch).."..string.sub(_source,pos+1)\n"
            .."    else warn('[VOID HUB V3 BOT] Packed inner Follow anchor missing/ambiguous') end\n"
            .."end\n"
        _source=string.sub(_source,1,start-1)..nestedInstaller..string.sub(_source,start)
    else
        warn("[VOID HUB V3 BOT] Native Follow bridge loader anchor unavailable.")
    end
end


-- V3G26: expose native Kill Aura to the authorized Command Me .kill worker.
-- The native GUI's normal toggle and server-validated combat stay unchanged.
do
    local auraPatch=[==========[
-- V3G26 native Aura exact-target bridge, applied after unpacking.
do
    local heading="-- ATTACK: KILL AURA (360 SCAN / OPTIONAL PC AURA / NO AVATAR TURN)"
    local a=string.find(_body,heading,1,true)
    local b=a and (string.find(_body,"\n-- DEFENSE:",a+#heading,true)
        or string.find(_body,"\n-- ATTACK:",a+#heading,true))
    if a and b and not string.find(_body,heading,a+#heading,true) then
        local section=string.sub(_body,a,b-1)
        local function editOnce(old,new,label)
            local x,y=string.find(section,old,1,true)
            if not x or string.find(section,old,y+1,true) then
                warn("[VOID HUB V3G26 KILL] Missing/ambiguous Aura anchor: "..label)
                return false
            end
            section=string.sub(section,1,x-1)..new..string.sub(section,y+1)
            return true
        end
        local ok=editOnce(
            "        local enabled, alive, clicking = false, true, false",
            "        local enabled, alive, clicking = false, true, false\n"
            .."        local commandAuraTarget, commandAuraToken, previousCommandAura = nil, nil, nil",
            "native Aura state"
        )
        if ok then
            ok=editOnce(
                "                if other ~= Player and other.Parent == Players\n"
                .."                    and not inPlayerList(State.Whitelist, other) then",
                "                if other ~= Player and other.Parent == Players\n"
                .."                    and ((commandAuraTarget ~= nil and other == commandAuraTarget)\n"
                .."                    or (commandAuraTarget == nil and not inPlayerList(State.Whitelist, other))) then",
                "single command target (manual Aura protection retained)"
            )
        end
        if ok then
            local bridgeCode=[========[
        -- Command Me controls the existing native Aura worker, not a second click loop.
        do
            local bridge=Instance.new("BindableFunction")
            bridge.Name="VoidHubV3_CommandAuraBridge"
            bridge.Parent=Gui
            bridge.OnInvoke=function(operation, targetPlayer, token)
                if not alive or not Gui.Parent then
                    return false, "Native Kill Aura has unloaded."
                end
                if operation=="start" then
                    if commandAuraToken~=nil then
                        return false, "Native Kill Aura is busy with another command."
                    end
                    if typeof(targetPlayer)~="Instance"
                        or not targetPlayer:IsA("Player")
                        or targetPlayer==Player or targetPlayer.Parent~=Players then
                        return false, "Target is no longer in this server."
                    end
                    -- Native PC Aura needs VIM, but LEGACY is allowed if supported.
                    local selectedMode=inputMode
                    if selectedMode=="PC" and not vim then
                        if type(mouse1click)=="function"
                            or (type(mouse1press)=="function" and type(mouse1release)=="function") then
                            selectedMode="LEGACY"
                        else
                            return false, "PC Aura requires VirtualInputManager or legacy mouse input."
                        end
                    end
                    readSettings()
                    previousCommandAura={
                        enabled=enabled, radius=radius, hitSpeed=hitSpeed,
                        mode=inputMode, rangeText=rangeBox.Text,
                        intervalText=intervalBox.Text
                    }
                    commandAuraToken=token
                    commandAuraTarget=targetPlayer
                    inputMode=selectedMode
                    radius=15
                    -- Command-only requested click rate. The native input worker
                    -- and Roblox's frame/server validation still bound actual hits.
                    hitSpeed=10000
                    rangeBox.Text=tostring(radius)
                    intervalBox.Text="10000"
                    enabled=true
                    scannedAt=0
                    nextClickAt=0
                    liveAura.state.active=true
                    render()
                    setStatus("COMMAND KILL: native Aura targets "..targetPlayer.Name.." only.")
                    return true
                elseif operation=="stop" then
                    if commandAuraToken==nil or commandAuraToken~=token then
                        return false, "Command Me does not own this Aura session."
                    end
                    commandAuraTarget=nil
                    commandAuraToken=nil
                    restorePCHitbox()
                    local saved=previousCommandAura
                    previousCommandAura=nil
                    if saved then
                        enabled=saved.enabled
                        radius=saved.radius
                        hitSpeed=saved.hitSpeed
                        inputMode=saved.mode
                        rangeBox.Text=saved.rangeText
                        intervalBox.Text=saved.intervalText
                    else
                        enabled=false
                    end
                    scannedAt=0
                    nextClickAt=0
                    liveAura.state.active=enabled
                    liveAura.state.clicking=false
                    liveAura.state.hasTarget=false
                    liveAura.state.targetName=nil
                    liveAura.state.hitboxExpanded=false
                    render()
                    setStatus(enabled and "Manual Kill Aura resumed."
                        or "Command KILL finished. Native Aura OFF.")
                    return true
                end
                return false, "Unknown native Kill Aura action."
            end
            pcall(function()
                local state=_G
                if type(getgenv)=="function" then state=getgenv() end
                if type(state)=="table" then
                    state.__VOIDHUB_V3_COMMAND_AURA_V1=true
                end
            end)
        end

            ]========]
            ok=editOnce(
                "        rangeBox.FocusLost:Connect(readSettings)",
                bridgeCode.."        rangeBox.FocusLost:Connect(readSettings)",
                "native Kill Aura lifecycle"
            )
        end
        if ok then
            _body=string.sub(_body,1,a-1)..section..string.sub(_body,b)
            print("[VOID HUB V3G26 KILL] Native exact-target Aura bridge installed.")
        else
            warn("[VOID HUB V3G26 KILL] Aura bridge skipped; native Aura unchanged.")
        end
    else
        warn("[VOID HUB V3G26 KILL] Aura section not found; native Aura unchanged.")
    end
end
    ]==========]
    -- Install the Aura patch at the same nested decoded-core boundary.
    local nestedInstaller =
        "do\n"
        .."    local marker='local _body = table.concat(_decoded)'\n"
        .."    local at=string.find(_source,marker,1,true)\n"
        .."    if at and not string.find(_source,marker,at+#marker,true) then\n"
        .."        local pos=at+#marker-1\n"
        .."        _source=string.sub(_source,1,pos)..'\\n'.."
        ..string.format("%q",auraPatch).."..string.sub(_source,pos+1)\n"
        .."    else warn('[VOID HUB V3 BOT] Packed inner Aura anchor missing/ambiguous') end\n"
        .."end\n"
    local outerMarker='local _fn,_err\nif type(_cacheEntry)=="table"'
    local at=string.find(_source,outerMarker,1,true)
    if at and not string.find(_source,outerMarker,at+#outerMarker,true) then
        _source=string.sub(_source,1,at-1)..nestedInstaller..string.sub(_source,at)
    else
        warn("[VOID HUB V3 BOT] Outer Aura installer anchor missing/ambiguous.")
    end
end

-- V296 G-action animation fix. This patches the decoded in-memory build,
-- preserving the existing protected repository payload and original loader.
do
    local function replaceOnce(old,new,label)
        local a,b=string.find(_source,old,1,true)
        if not a or string.find(_source,old,b+1,true) then
            warn("[VOID HUB V296] Missing/ambiguous "..label)
            return false
        end
        _source=string.sub(_source,1,a-1)..new..string.sub(_source,b+1)
        return true
    end
    replaceOnce(
        "local _cacheKey = table.concat(_cacheIdentity, \"/\")..\"/V295\"",
        "local _cacheKey = table.concat(_cacheIdentity, \"/\")..\"/V353\"",
        "fresh V296 cache")
    replaceOnce(
        "        local lastPunchAt=-math.huge\n        local lastScan=-math.huge",
        "        local lastPunchAt=-math.huge\n        local lastGAt=-math.huge\n        local gProtected=setmetatable({}, {__mode=\"k\"})\n        local lastScan=-math.huge",
        "G grace state")
    replaceOnce(
        "            if gui:GetAttribute(\"V295ManualFActive\")==true then return end\n            local yes,id,label=eligible(track)",
        "            if gProtected[track] or gui:GetAttribute(\"V295ManualFActive\")==true then return end\n            if UIS:IsKeyDown(Enum.KeyCode.G)\n                or os.clock()-lastGAt<2.0 then\n                gProtected[track]=true\n                local prior=hidden[track]\n                if prior then\n                    pcall(function() if track.IsPlaying then track:AdjustWeight(prior,0.08) end end)\n                    hidden[track]=nil\n                end\n                return\n            end\n            local yes,id,label=eligible(track)",
        "preserve G track")
    replaceOnce(
        "                or input.KeyCode==Enum.KeyCode.G then\n                lastPunchAt=os.clock()",
        "                or input.KeyCode==Enum.KeyCode.G then\n                lastPunchAt=os.clock()\n                if input.KeyCode==Enum.KeyCode.G then lastGAt=os.clock() end",
        "G press timestamp")
    replaceOnce(
        "            if gui:GetAttribute(\"V295ManualFActive\")==true then\n                for track,weight in pairs(hidden) do",
        "            if gui:GetAttribute(\"V295ManualFActive\")==true\n                or UIS:IsKeyDown(Enum.KeyCode.G)\n                or os.clock()-lastGAt<2.0 then\n                for track,weight in pairs(hidden) do",
        "restore hidden tracks while G")
    replaceOnce(
        "manualPoseUntil = os.clock() + MANUAL_G_GRACE",
        "manualPoseUntil = os.clock() + math.max(MANUAL_G_GRACE, 2.0)",
        "Auto Block G grace start")
    replaceOnce(
        "manualPoseUntil = math.max(manualPoseUntil, os.clock() + MANUAL_G_GRACE)",
        "manualPoseUntil = math.max(manualPoseUntil, os.clock() + math.max(MANUAL_G_GRACE, 2.0))",
        "Auto Block G grace end")
    replaceOnce(
        "            manualGDown = true\n            manualPoseUntil = os.clock() + math.max(MANUAL_G_GRACE, 2.0)\n            syntheticPoseUntil = -math.huge\n            pauseAutoFor(MANUAL_G_GRACE)",
        "            manualGDown = true\n            manualPoseUntil = os.clock() + math.max(MANUAL_G_GRACE, 2.0)\n            syntheticPoseUntil = -math.huge\n            pauseAutoFor(math.max(MANUAL_G_GRACE, 2.0))",
        "keep Auto Block paused after pressing G")
    replaceOnce(
        "            manualGDown = false\n            manualPoseUntil = math.max(manualPoseUntil, os.clock() + math.max(MANUAL_G_GRACE, 2.0))\n            pauseAutoFor(MANUAL_G_GRACE)",
        "            manualGDown = false\n            manualPoseUntil = math.max(manualPoseUntil, os.clock() + math.max(MANUAL_G_GRACE, 2.0))\n            pauseAutoFor(math.max(MANUAL_G_GRACE, 2.0))",
        "keep Auto Block paused after releasing G")
    local anchor='local _fn,_err\nif type(_cacheEntry)=="table"'
    local a=string.find(_source,anchor,1,true)
    if a and not string.find(_source,anchor,a+#anchor,true) then
        local laterPatch=[========[
-- V297: protect genuine G animation tracks from the No Hit filter for their lifetime.
do
    local first="-- ATTACK: NO HIT ANIMS (V131) - INCLUDE G-KEY ACTION ANIMATIONS"
    local last="local releasePCAuraHitbox = nil"
    local a=string.find(_body,first,1,true)
    local b=a and string.find(_body,last,a+#first,true)
    if a and b then
        local section=string.sub(_body,a,b-1)
        local signature="local function inspectTrack("
        local x,y=string.find(section,signature,1,true)
        local lineEnd=x and string.find(section,"\n",y+1,true)
        local trackArg=lineEnd and string.sub(section,y+1,lineEnd-1):match("^%s*([%a_][%w_]*)")
        if lineEnd and trackArg and not string.find(section,signature,y+1,true) then
            local condition="UIS:IsKeyDown(Enum.KeyCode.G)"
            local decl=string.find(section,"local gActionWindowUntil",1,true)
            if decl and decl<x then
                condition=condition.." or os.clock()<=gActionWindowUntil"
            end
            local gate="        if __v297GAnimationTracks["..trackArg.."] then return end\n"
                .."        if "..condition.." then\n"
                .."            __v297GAnimationTracks["..trackArg.."]=true\n"
                .."            return\n"
                .."        end\n"
            section=string.sub(section,1,x-1)
                .."local __v297GAnimationTracks=setmetatable({}, {__mode=\"k\"})\n"
                ..string.sub(section,x,lineEnd)..gate
                ..string.sub(section,lineEnd+1)
            local candidate=string.sub(_body,1,a-1)..section..string.sub(_body,b)
            local fn,err=loadstring(candidate)
            if type(fn)=="function" then
                _body=candidate
                print("[VOID HUB V296] No Hit filter preserves G animations")
            else
                warn("[VOID HUB V296] No Hit G patch rejected: "..tostring(err))
            end
        else
            warn("[VOID HUB V296] No Hit inspectTrack signature unavailable")
        end
    else
        warn("[VOID HUB V296] No Hit source boundaries unavailable")
    end
end
]========]
        -- Install the No Hit patch inside the unpacked core, not inside this
        -- outer builder (where the compile marker appears many times in strings).
        local installer =
            "do\n"
            .."    local mark=\"local _compiled, _compileErr = loadstring(_body)\"\n"
            .."    local pos=string.find(_source,mark,1,true)\n"
            .."    if pos and not string.find(_source,mark,pos+#mark,true) then\n"
            .."        _source=string.sub(_source,1,pos-1).."..string.format("%q",laterPatch).."..string.sub(_source,pos)\n"
            .."        print(\"[VOID HUB V298] G animation exception installed in core\")\n"
            .."    else warn(\"[VOID HUB V298] Inner compile marker unavailable\") end\n"
            .."end\n"
        _source=string.sub(_source,1,a-1)..installer..string.sub(_source,a)
    else
        warn("[VOID HUB V298] Outer compiler anchor unavailable")
    end
end


-- V301: AFK-resume protection. Rebase the Anti-TP checkpoint only on
-- genuine player movement after a long idle period. Other defenses untouched.
do
    local nestedInstaller=[========[
do
    local mark="local _compiled, _compileErr = loadstring(_body)"
    local pos=string.find(_source,mark,1,true)
    if pos and not string.find(_source,mark,pos+#mark,true) then
        local antiTpPatch=[==========[
-- V301: Auto Block yields to real combat. Never hold a simulated
-- F across player attacks or suppress unidentified fighting animations.
do
    local first="-- DEFENSE: AUTO BLOCK V187 - HELD REAL F BLOCK (NO FAKE HP)"
    local last="-- Duplicate Defense Autodecline panel removed in V56."
    local a=string.find(_body,first,1,true)
    local b=a and string.find(_body,last,a+#first,true)
    if not a or not b or string.find(_body,first,a+#first,true) then
        warn("[VOID HUB V301] Auto Block boundaries unavailable; retained existing core")
    else
        local part=string.sub(_body,a,b-1)
        local original=part
        local ok=true
        local function change(old,new,label)
            local x,y=string.find(part,old,1,true)
            if not x or string.find(part,old,(y or 0)+1,true) then
                warn("[VOID HUB V301] Missing/ambiguous "..label)
                ok=false
            else
                part=string.sub(part,1,x-1)..new..string.sub(part,y+1)
            end
        end
        change("local AUTO_F_REARM_SECONDS = 0.10",
               "local AUTO_F_REARM_SECONDS = 0.45",
               "rearm cooldown")
        change("local PUNCH_GRACE_SECONDS = 0.35",
               "local PUNCH_GRACE_SECONDS = 1.0",
               "combat grace")
        change("local MANUAL_G_GRACE = 0.55",
               "local MANUAL_G_GRACE = 1.25",
               "G animation grace")
        -- No guessing via action priority or freshly-created tracks:
        -- only explicit blocking poses may be hidden.
        local x=string.find(part,"    local function isAutomaticFTrack(track)",1,true)
        local y=x and string.find(part,"    local function fadeAutoBlockTrack(track)",x+1,true)
        if x and y and not string.find(part,"    local function isAutomaticFTrack(track)",x+1,true) then
            part=string.sub(part,1,x-1)
                .."    local function isAutomaticFTrack(track)\n"
                .."        return track ~= nil and isExactBlockAnimation(track)\n"
                .."    end\n\n"
                ..string.sub(part,y)
        else
            ok=false
            warn("[VOID HUB V301] Block track boundaries unavailable")
        end
        change(
            "        if ok then\n            blockHoldStarted = os.clock()\n        else",
            "        if ok then\n"
            .."            blockHoldStarted = os.clock()\n"
            .."            -- Release the automatic F shortly after pressing it;\n"
            .."            -- do not lock normal G / attack inputs for the encounter.\n"
            .."            task.delay(0.065, function()\n"
            .."                if alive and keyDown and not manualFDown\n"
            .."                    and keyOwnerRevision == ownerRevision then\n"
            .."                    releaseF(false, ownerRevision)\n"
            .."                end\n"
            .."            end)\n"
            .."        else",
            "bounded F tap")
        if ok then
            local candidate=string.sub(_body,1,a-1)..part..string.sub(_body,b)
            local compiled,reason=loadstring(candidate)
            if type(compiled)=="function" then
                _body=candidate
                print("[VOID HUB V301] Combat-first Auto Block installed")
            else
                warn("[VOID HUB V301] Auto Block compile rejected; old core retained: "..tostring(reason))
            end
        else
            warn("[VOID HUB V301] Auto Block signature mismatch; old core retained")
        end
    end
end
]==========]
        _source=string.sub(_source,1,pos-1)..antiTpPatch..string.sub(_source,pos)
    else
        warn("[VOID HUB V301] Anti-TP compiler anchor unavailable")
    end
end
]========]
    local anchor='local _fn,_err\nif type(_cacheEntry)=="table"'
    local at=string.find(_source,anchor,1,true)
    if at and not string.find(_source,anchor,at+#anchor,true) then
        _source=string.sub(_source,1,at-1)..nestedInstaller..string.sub(_source,at)
    else
        warn("[VOID HUB V301] Outer builder anchor unavailable")
    end
end

-- V302: install on decoded builder after V301.
do
 local anchor="local _fn,_err\nif type(_cacheEntry)==\"table\""
 local at=string.find(_source,anchor,1,true)
 if at and not string.find(_source,anchor,at+#anchor,true) then
  local installer="-- V302: patch the final decoded GUI body, not the packed V2 payload.\ndo\n local anchor=\"local _compiled, _compileErr = loadstring(_body)\"\n local at=string.find(_source,anchor,1,true)\n if at and not string.find(_source,anchor,at+#anchor,true) then\n  local patch=\"\\n-- V302: independent Anti-Grab, free movement and Counter TP checkpoint fix.\\ndo\\n    local function patchFeature(first,last,modify,label)\\n        local a=string.find(_body,first,1,true)\\n        local b=a and string.find(_body,last,a+#first,true)\\n        if not a or not b or string.find(_body,first,a+#first,true) then\\n            warn(\\\"[VOID HUB V302] Missing \\\"..label..\\\" boundary\\\")\\n            return\\n        end\\n        local part=string.sub(_body,a,b-1)\\n        local ok,updated=pcall(modify,part)\\n        if not ok or type(updated)~=\\\"string\\\" or updated==part then\\n            warn(\\\"[VOID HUB V302] No \\\"..label..\\\" change: \\\"..tostring(updated))\\n            return\\n        end\\n        local candidate=string.sub(_body,1,a-1)..updated..string.sub(_body,b)\\n        local fn,err=loadstring(candidate)\\n        if type(fn)==\\\"function\\\" then\\n            _body=candidate\\n            print(\\\"[VOID HUB V302] \\\"..label..\\\" compiled and installed\\\")\\n        else\\n            warn(\\\"[VOID HUB V302] \\\"..label..\\\" patch rejected: \\\"..tostring(err))\\n        end\\n    end\\n    local function once(part,old,new,label)\\n        local a,b=string.find(part,old,1,true)\\n        if not a or string.find(part,old,(b or 0)+1,true) then\\n            warn(\\\"[VOID HUB V302] \\\"..label..\\\" signature unavailable\\\")\\n            return part\\n        end\\n        return string.sub(part,1,a-1)..new..string.sub(part,b+1)\\n    end\\n    local function replaceFunction(part,first,last,new,label)\\n        local a=string.find(part,first,1,true)\\n        local b=a and string.find(part,last,a+#first,true)\\n        if not a or not b or string.find(part,first,a+#first,true) then\\n            warn(\\\"[VOID HUB V302] \\\"..label..\\\" function unavailable\\\")\\n            return part\\n        end\\n        return string.sub(part,1,a-1)..new..\\\"\\\\n\\\"..string.sub(part,b)\\n    end\\n    patchFeature(\\\"    -- Anti Grab V181:\\\",\\\"-- DEFENSE: ANTI TP\\\",function(part)\\n        part=replaceFunction(part,\\n            \\\"    local function attemptReturn(c, destination)\\\",\\n            \\\"    local function clearReturnLock()\\\",\\n[===[\\n    local function attemptReturn(c, destination)\\n        local active,hum,root=getParts()\\n        if active~=c or not root or not destination then return false end\\n        local atClassroom=\\n            (root.Position-CLASSROOM_TARGET_POS).Magnitude<32\\n            and (destination.Position-CLASSROOM_TARGET_POS).Magnitude>55\\n            and Gui:GetAttribute(\\\"AntiRagdollClassroomTripActive\\\")~=true\\n        local atSky=(root.Position-destination.Position).Magnitude>85\\n            and math.abs(root.Position.Y-destination.Position.Y)>55\\n            and Gui:GetAttribute(\\\"AntiRagdollClassroomTripActive\\\")~=true\\n        if not atClassroom and not atSky then return false end\\n        local ok,err=pcall(function()\\n            releaseMovement(hum,root)\\n            c:PivotTo(CFrame.new(destination.Position)*root.CFrame.Rotation)\\n        end)\\n        if not ok then warn(\\\"[VOID HUB V302] Rescue: \\\"..tostring(err)) end\\n        -- Never zero momentum or repeatedly snap ordinary movement.\\n        return ok\\n    end\\n]===],\\\"AntiGrab targeted safety return\\\")\\n        part=replaceFunction(part,\\n            \\\"    local function enforceReturnLock()\\\",\\n            \\\"    local function isLocked(\\\",\\n[===[\\n    local function enforceReturnLock()\\n        if not returnCFrame then return end\\n        local now=os.clock()\\n        if now>=returnUntil or not alive or not enabled\\n            or DeathTPIsEscaping or isManualGrabWindow()\\n            or Player.Character~=returnCharacter\\n            or returnSequence~=sequence or isOwnOutgoingBringWindow()\\n            or isOwnCounterTPWindow() then\\n            clearReturnLock()\\n            busy=false\\n            return\\n        end\\n        local c,h,r=getParts()\\n        if c~=returnCharacter or not h or not r then\\n            clearReturnLock()\\n            busy=false\\n            return\\n        end\\n        -- Monitor only. Never pin the CFrame to an old saved position.\\n        local state=h:GetState()\\n        if not h.PlatformStand and not h.Sit and not r.Anchored\\n            and state~=Enum.HumanoidStateType.Physics\\n            and state~=Enum.HumanoidStateType.Ragdoll then\\n            busy=false\\n            Gui:SetAttribute(\\\"AntiGrabRecovering\\\",false)\\n            if h.MoveDirection.Magnitude>0.02\\n                or now-lastFreshGrabAt>0.18 then\\n                clearReturnLock()\\n            end\\n        end\\n    end\\n]===],\\\"AntiGrab read-only return observer\\\")\\n        part=once(part,\\n            \\\"or (busy and not continuing)\\\\n            or (continuing and not freshGrab)\\\",\\n            \\\"or (busy and not continuing and not freshGrab)\\\\n            or (continuing and not freshGrab)\\\",\\n            \\\"fresh-grab independent rearm\\\")\\n        part=once(part,\\n            \\\"            busy = false\\\\n            Gui:SetAttribute(\\\\\\\"AntiGrabRecovering\\\\\\\", false)\\\\n        end\\\\n        -- If the hostile grab\\\",\\n            \\\"            busy = false\\\\n            Gui:SetAttribute(\\\\\\\"AntiGrabRecovering\\\\\\\", false)\\\\n            clearReturnLock()\\\\n        end\\\\n        -- If the hostile grab\\\",\\n            \\\"AntiGrab unlock after release\\\")\\n        part=once(part,\\n            \\\"if not alive or not enabled or DeathTPIsEscaping\\\\n            or isManualGrabWindow() or isOwnCounterTPWindow() then return end\\\",\\n            \\\"if not alive or not enabled or DeathTPIsEscaping\\\\n            or isManualGrabWindow() then return end\\\",\\n            \\\"CounterTP coexistence on incoming carry\\\")\\n        part=once(part,\\n            \\\"                    if isOwnOutgoingBringWindow() or isOwnCounterTPWindow() then return end\\\\n                    lastIncomingCarryAt\\\",\\n            \\\"                    if isOwnOutgoingBringWindow() then return end\\\\n                    lastIncomingCarryAt\\\",\\n            \\\"PlatformStand event rearm\\\")\\n        part=once(part,\\n            \\\"                reactToPlatformStand(humanoid.PlatformStand)\\\\n            end)\\\",\\n[===[\\n                reactToPlatformStand(humanoid.PlatformStand)\\n                if humanoid.PlatformStand then\\n                    task.defer(function()\\n                        if alive and enabled and Player.Character==character\\n                            and humanoid.Parent and humanoid.PlatformStand then\\n                            cancelIncomingGrab(true)\\n                            pcall(function() releaseMovement(humanoid,root) end)\\n                            busy=false\\n                        end\\n                    end)\\n                end\\n            end)\\n]===],\\\"reliable release on each real hold\\\")\\n        part=once(part,\\n            \\\"            or isOwnCounterTPWindow() then\\\\n            return false\\\\n        end\\\\n        if not confirmedIncomingGrab\\\",\\n[===[\\n            then\\n            return false\\n        end\\n        if isOwnCounterTPWindow() then\\n            local _,heldH,heldR=getParts()\\n            if not (confirmedIncomingGrab and heldH and heldR\\n                and (heldH.PlatformStand or heldH.Sit or heldR.Anchored)) then\\n                return false\\n            end\\n        end\\n        if not confirmedIncomingGrab\\n]===],\\\"confirmed incoming hold during CounterTP\\\")\\n        return part\\n    end,\\\"Anti-Grab movement and rearm\\\")\\n    patchFeature(\\n        \\\"-- DEFENSE: COUNTER TP (TARGETED CARRY/EVENT, NO BUBBLE)\\\",\\n        \\\"-- VOID HUB V1 / UNIFIED COMMAND CENTER LAYOUT\\\",function(part)\\n            part=once(part,\\n                \\\"            local now = os.clock()\\\\n            if not targetReachedClassroom and targetWasAway\\\",\\n[===[\\n            local now = os.clock()\\n            -- Keep the self-return location current during legitimate walking.\\n            if root.Parent and hum.Health>0\\n                and hum.MoveDirection.Magnitude>0.05\\n                and not hum.PlatformStand and not hum.Sit\\n                and not root.Anchored\\n                and (root.Position-CLASSROOM_POSITION).Magnitude>55 then\\n                originalCFrame=root.CFrame\\n            end\\n            if not targetReachedClassroom and targetWasAway\\n]===],\\\"CounterTP moving checkpoint\\\")\\n            part=once(part,\\\"                if selfCorrections < 5\\\",\\n                \\\"                if selfCorrections < 1\\\",\\\"CounterTP one-shot safety return\\\")\\n            part=once(part,\\n                \\\"                        root.AssemblyLinearVelocity = Vector3.zero\\\\n                        root.AssemblyAngularVelocity = Vector3.zero\\\",\\n                \\\"                        -- Keep movement physics; do not freeze input momentum.\\\",\\n                \\\"CounterTP keep movement velocity\\\")\\n            return part\\n        end,\\\"Counter TP movement freedom\\\")\\nend\\n\"\n  _source=string.sub(_source,1,at-1)..patch..string.sub(_source,at)\n  print(\"[VOID HUB V302] Final decoded core patch staged\")\n else warn(\"[VOID HUB V302] Final core marker not found\") end\nend\n"
  _source=string.sub(_source,1,at-1)..installer..string.sub(_source,at)
 else warn("[VOID HUB V302] Intermediate builder marker not found") end
end



-- V303: preserve G action animations when the player jumps.
do
    local marker='local _fn,_err\nif type(_cacheEntry)=="table"'
    local at=string.find(_source,marker,1,true)
    if at and not string.find(_source,marker,at+#marker,true) then
        local installer="\n-- V303: insert G-jump fix inside the final decoded GUI body.\ndo\n    local marker=\"local _compiled, _compileErr = loadstring(_body)\"\n    local at=string.find(_source,marker,1,true)\n    if at and not string.find(_source,marker,at+#marker,true) then\n        local patch=\"\\n-- V303: G/jump animation continuity and No Hit protection.\\ndo\\n    local base=_body\\n    local serviceMark='local TweenService = game:GetService(\\\"TweenService\\\")'\\n    local at=string.find(base,serviceMark,1,true)\\n    if at and not string.find(base,serviceMark,at+#serviceMark,true) then\\n        local bodyInsert=\\\"\\\\n-- V303: keep the genuine G action visible through jump/fall transitions.\\\\n-- Only short-lived action tracks that start after the user's real G press qualify.\\\\n-- No automatic keypresses, no replay, and no locomotion track modifications.\\\\ndo\\\\n    local p = game:GetService(\\\\\\\"Players\\\\\\\").LocalPlayer\\\\n    local u = game:GetService(\\\\\\\"UserInputService\\\\\\\")\\\\n    local r = game:GetService(\\\\\\\"RunService\\\\\\\")\\\\n    if p then\\\\n        local env\\\\n        pcall(function() if type(getgenv)==\\\\\\\"function\\\\\\\" then env=getgenv() end end)\\\\n        if type(env)==\\\\\\\"table\\\\\\\" and type(env.__VOIDHUB_V303_G_CLEANUP)==\\\\\\\"function\\\\\\\" then\\\\n            pcall(env.__VOIDHUB_V303_G_CLEANUP)\\\\n        end\\\\n        local protected=setmetatable({}, {__mode=\\\\\\\"k\\\\\\\"})\\\\n        local animator, playingConn, charConn, inputConn, preConn\\\\n        local gWindowUntil=-math.huge\\\\n        local actionFloor=Enum.AnimationPriority.Action.Value\\\\n        local highPriority=Enum.AnimationPriority.Action4\\\\n        local function isGAction(track)\\\\n            if not track then return false end\\\\n            local ok,priority=pcall(function() return track.Priority end)\\\\n            if not ok or priority.Value<actionFloor then return false end\\\\n            local label=\\\\\\\"\\\\\\\"\\\\n            pcall(function()\\\\n                label=(tostring(track.Name)..\\\\\\\" \\\\\\\"..tostring(track.Animation and track.Animation.Name or \\\\\\\"\\\\\\\")):lower()\\\\n            end)\\\\n            for _,word in ipairs({\\\\\\\"walk\\\\\\\",\\\\\\\"run\\\\\\\",\\\\\\\"idle\\\\\\\",\\\\\\\"jump\\\\\\\",\\\\\\\"fall\\\\\\\",\\\\\\\"climb\\\\\\\",\\\\\\\"swim\\\\\\\",\\\\\\\"sit\\\\\\\",\\\\\\\"emote\\\\\\\",\\\\\\\"dance\\\\\\\",\\\\\\\"equip\\\\\\\",\\\\\\\"block\\\\\\\",\\\\\\\"parry\\\\\\\",\\\\\\\"guard\\\\\\\"}) do\\\\n                if label:find(word,1,true) then return false end\\\\n            end\\\\n            return true\\\\n        end\\\\n        local function protect(track)\\\\n            if not isGAction(track) or protected[track] then return end\\\\n            local ok,original=pcall(function() return track.Priority end)\\\\n            if not ok then return end\\\\n            protected[track]={priority=original,deadline=os.clock()+2.0}\\\\n        end\\\\n        local function attach(char)\\\\n            if playingConn then playingConn:Disconnect(); playingConn=nil end\\\\n            animator=nil\\\\n            if not char then return end\\\\n            local hum=char:FindFirstChildOfClass(\\\\\\\"Humanoid\\\\\\\") or char:WaitForChild(\\\\\\\"Humanoid\\\\\\\",8)\\\\n            if not hum or p.Character~=char then return end\\\\n            local a=hum:FindFirstChildOfClass(\\\\\\\"Animator\\\\\\\") or hum:WaitForChild(\\\\\\\"Animator\\\\\\\",8)\\\\n            if not a or p.Character~=char then return end\\\\n            animator=a\\\\n            playingConn=a.AnimationPlayed:Connect(function(track)\\\\n                if os.clock()<=gWindowUntil then protect(track) end\\\\n            end)\\\\n        end\\\\n        inputConn=u.InputBegan:Connect(function(input,processed)\\\\n            if input.KeyCode~=Enum.KeyCode.G or u:GetFocusedTextBox() then return end\\\\n            gWindowUntil=os.clock()+0.75\\\\n            local current=animator\\\\n            if not current then return end\\\\n            local existing={}\\\\n            pcall(function()\\\\n                for _,track in ipairs(current:GetPlayingAnimationTracks()) do existing[track]=true end\\\\n            end)\\\\n            task.delay(0.045,function()\\\\n                if current~=animator or os.clock()>gWindowUntil then return end\\\\n                pcall(function()\\\\n                    for _,track in ipairs(current:GetPlayingAnimationTracks()) do\\\\n                        if not existing[track] then protect(track) end\\\\n                    end\\\\n                end)\\\\n            end)\\\\n        end)\\\\n        preConn=r.PreAnimation:Connect(function()\\\\n            if not next(protected) then return end\\\\n            local now=os.clock()\\\\n            local char=p.Character\\\\n            local hum=char and char:FindFirstChildOfClass(\\\\\\\"Humanoid\\\\\\\")\\\\n            local airborne=hum and hum.FloorMaterial==Enum.Material.Air\\\\n            for track,entry in pairs(protected) do\\\\n                local ok,playing=pcall(function() return track.IsPlaying end)\\\\n                if now>entry.deadline or not ok or not playing then\\\\n                    pcall(function()\\\\n                        if track.Priority==highPriority then track.Priority=entry.priority end\\\\n                    end)\\\\n                    protected[track]=nil\\\\n                elseif airborne then\\\\n                    pcall(function()\\\\n                        if track.Priority.Value<highPriority.Value then\\\\n                            track.Priority=highPriority\\\\n                        end\\\\n                        if track.WeightTarget<0.50 then track:AdjustWeight(1,0.04) end\\\\n                    end)\\\\n                end\\\\n            end\\\\n        end)\\\\n        charConn=p.CharacterAdded:Connect(function(char) task.spawn(attach,char) end)\\\\n        if p.Character then task.spawn(attach,p.Character) end\\\\n        local function cleanup()\\\\n            for _,conn in ipairs({playingConn,charConn,inputConn,preConn}) do\\\\n                if conn then pcall(function() conn:Disconnect() end) end\\\\n            end\\\\n            for track,entry in pairs(protected) do\\\\n                pcall(function()\\\\n                    if track.Priority==highPriority then track.Priority=entry.priority end\\\\n                end)\\\\n            end\\\\n            table.clear(protected)\\\\n        end\\\\n        if type(env)==\\\\\\\"table\\\\\\\" then env.__VOIDHUB_V303_G_CLEANUP=cleanup end\\\\n    end\\\\nend\\\\n\\\"\\n        local nextBody=string.sub(base,1,at+#serviceMark-1)\\n            ..\\\"\\\\n\\\"..bodyInsert..string.sub(base,at+#serviceMark)\\n        local fn,err=loadstring(nextBody)\\n        if type(fn)==\\\"function\\\" then\\n            _body=nextBody\\n            print(\\\"[VOID HUB V303] G jump continuity hook installed\\\")\\n        else\\n            warn(\\\"[VOID HUB V303] G continuity compile failed; old core kept: \\\"..tostring(err))\\n        end\\n    else\\n        warn(\\\"[VOID HUB V303] Core service boundary not found\\\")\\n    end\\nend\\ndo\\n    local first=\\\"-- ATTACK: NO HIT ANIMS (V131) - INCLUDE G-KEY ACTION ANIMATIONS\\\"\\n    local last=\\\"local releasePCAuraHitbox = nil\\\"\\n    local a=string.find(_body,first,1,true)\\n    local b=a and string.find(_body,last,a+#first,true)\\n    if a and b then\\n        local part=string.sub(_body,a,b-1)\\n        local old=\\\"            local success = pcall(function() track:Stop(0) end)\\\"\\n        local x,y=string.find(part,old,1,true)\\n        if x and not string.find(part,old,y+1,true) then\\n            local before=[==[\\n            -- Let actual G actions survive jumps, including the transition\\n            -- shortly after G-up; never classify these as No Hit punches.\\n            local now=os.clock()\\n            if UIS:IsKeyDown(Enum.KeyCode.G)\\n                or now<=gActionWindowUntil then return end\\n            local character=Player.Character\\n            local hum=character and character:FindFirstChildOfClass(\\\"Humanoid\\\")\\n            if hum and hum.FloorMaterial==Enum.Material.Air\\n                and gActionWindowUntil>0\\n                and now<=gActionWindowUntil+1.35 then return end\\n]==]\\n            part=string.sub(part,1,x-1)..before..string.sub(part,x)\\n            local candidate=string.sub(_body,1,a-1)..part..string.sub(_body,b)\\n            local fn,err=loadstring(candidate)\\n            if type(fn)==\\\"function\\\" then\\n                _body=candidate\\n                print(\\\"[VOID HUB V303] No Hit yields to G while airborne\\\")\\n            else\\n                warn(\\\"[VOID HUB V303] No Hit jump patch compile failed: \\\"..tostring(err))\\n            end\\n        else\\n            warn(\\\"[VOID HUB V303] No Hit animation stop signature changed\\\")\\n        end\\n    else\\n        warn(\\\"[VOID HUB V303] No Hit section unavailable\\\")\\n    end\\nend\\n\"\n        _source=string.sub(_source,1,at-1)..patch..string.sub(_source,at)\n        print(\"[VOID HUB V303] G-jump patch staged\")\n    else\n        warn(\"[VOID HUB V303] Inner compile marker unavailable\")\n    end\nend\n"
        _source=string.sub(_source,1,at-1)..installer..string.sub(_source,at)
        print("[VOID HUB V303] G-jump installer staged")
    else
        warn("[VOID HUB V303] Intermediate builder anchor unavailable")
    end
end


-- V305: Clear old F/animation state on death before TP Walk resumes.
do
    local marker='local _fn,_err\nif type(_cacheEntry)=="table"'
    local at=string.find(_source,marker,1,true)
    if at and not string.find(_source,marker,at+#marker,true) then
        local installer="do\n    local mark=\"local _compiled, _compileErr = loadstring(_body)\"\n    local pos=string.find(_source,mark,1,true)\n    if pos and not string.find(_source,mark,pos+#mark,true) then\n        local patch=\"\\n-- V305: Auto Block death/respawn animation reset (including TP Walk).\\n-- Preserve physical F/G and TP Walk movement; no default Animate rewriting.\\ndo\\n    local first=\\\"-- DEFENSE: AUTO BLOCK V187 - HELD REAL F BLOCK (NO FAKE HP)\\\"\\n    local last=\\\"-- Duplicate Defense Autodecline panel removed in V56.\\\"\\n    local a=string.find(_body,first,1,true)\\n    local b=a and string.find(_body,last,a+#first,true)\\n    if not a or not b or string.find(_body,first,a+#first,true) then\\n        warn(\\\"[VOID HUB V305] Auto Block boundaries unavailable; existing code retained\\\")\\n    else\\n        local part=string.sub(_body,a,b-1)\\n        local ok=true\\n        local function change(label,old,new)\\n            local x,y=string.find(part,old,1,true)\\n            if not x or string.find(part,old,(y or 0)+1,true) then\\n                warn(\\\"[VOID HUB V305] Missing/ambiguous \\\"..label)\\n                ok=false\\n                return\\n            end\\n            part=string.sub(part,1,x-1)..new..string.sub(part,y+1)\\n        end\\n\\n        change(\\\"new-character state reset\\\",\\n[==[        disconnectCharacter()\\n        local humanoid = character:FindFirstChildOfClass(\\\"Humanoid\\\")]==],\\n[==[        disconnectCharacter()\\n        -- Never reuse previously identified F tracks/IDs after respawn.\\n        table.clear(learnedAutomaticFIds)\\n        lastDetectedFId = nil\\n        lastPunchInput = -math.huge\\n        manualPauseUntil = os.clock() + 0.50\\n        local humanoid = character:FindFirstChildOfClass(\\\"Humanoid\\\")]==])\\n\\n        change(\\\"wait briefly for new Animate script\\\",\\n[==[            local animate = character:FindFirstChild(\\\"Animate\\\")]==],\\n[==[            -- TP Walk can start immediately after respawn. Ensure the new\\n            -- avatar Animate script is available before classifying tracks.\\n            local animate = character:FindFirstChild(\\\"Animate\\\")\\n                or character:WaitForChild(\\\"Animate\\\", 2)]==])\\n\\n        change(\\\"never fade old-character animations\\\",\\n[==[        return alive and enabled and activeAnimator ~= nil\\n            and (keyDown or now <= syntheticPoseUntil)]==],\\n[==[        return alive and enabled and activeAnimator ~= nil\\n            and Player.Character ~= nil\\n            and activeAnimator.Parent == Player.Character:FindFirstChildOfClass(\\\"Humanoid\\\")\\n            and (keyDown or now <= syntheticPoseUntil)]==])\\n\\n        change(\\\"full death cleanup and graceful respawn\\\",\\n[==[        table.insert(characterConnections, humanoid.Died:Connect(function()\\n            if not alive or thisGeneration ~= generation then return end\\n            releaseF(true)\\n            note = \\\"ON. Waiting for respawn; F will be requested again.\\\"\\n            render()\\n        end))]==],\\n[==[        table.insert(characterConnections, humanoid.Died:Connect(function()\\n            if not alive or thisGeneration ~= generation then return end\\n            -- A dead avatar must not keep virtual F, suppressed animation\\n            -- weights or a stale Animator linked to the next character.\\n            generation += 1\\n            tapRevision += 1\\n            tapActive = false\\n            nextTapAction = math.huge\\n            releaseF(true)\\n            manualFDown, manualGDown = false, false\\n            manualInheritedSynthetic = false\\n            Gui:SetAttribute(\\\"V295ManualFActive\\\", false)\\n            syntheticPoseUntil, manualPoseUntil = -math.huge, -math.huge\\n            disconnectCharacter()\\n            table.clear(learnedAutomaticFIds)\\n            lastDetectedFId = nil\\n            note = \\\"ON. Waiting for respawn; animation state reset.\\\"\\n            render()\\n        end))]==])\\n\\n        change(\\\"safe delayed rearm\\\",\\n[==[        task.delay(1.25, function()\\n            if alive and enabled and thisGeneration == generation\\n                and Player.Character == character then\\n                startTapLoop()\\n            end\\n        end)]==],\\n[==[        task.delay(1.75, function()\\n            if alive and enabled and thisGeneration == generation\\n                and Player.Character == character and humanoid.Health > 0 then\\n                startTapLoop()\\n            end\\n        end)]==])\\n\\n        if ok then\\n            local candidate=string.sub(_body,1,a-1)..part..string.sub(_body,b)\\n            local fn,err=loadstring(candidate)\\n            if type(fn)==\\\"function\\\" then\\n                _body=candidate\\n                print(\\\"[VOID HUB V305] Auto Block respawn animation reset installed\\\")\\n            else\\n                warn(\\\"[VOID HUB V305] Core compile failed; old core retained: \\\"..tostring(err))\\n            end\\n        else\\n            warn(\\\"[VOID HUB V305] Auto Block signatures changed; old core retained\\\")\\n        end\\n    end\\nend\\n\"\n        _source=string.sub(_source,1,pos-1)..patch..string.sub(_source,pos)\n        print(\"[VOID HUB V305] Auto Block respawn patch staged\")\n    else\n        warn(\"[VOID HUB V305] Core compiler boundary unavailable\")\n    end\nend\n"
        _source=string.sub(_source,1,at-1)..installer..string.sub(_source,at)
        print("[VOID HUB V305] Respawn patch installer staged")
    else
        warn("[VOID HUB V305] Builder compile boundary unavailable")
    end
end



-- V306: Keep user-selected emotes through hit/Counter TP interruptions.
-- Does not alter Counter TP targets, self-return, combat inputs, or Animate.
do
    local Players = game:GetService("Players")
    local RS = game:GetService("RunService")
    local UIS = game:GetService("UserInputService")
    local player = Players.LocalPlayer
    if player then
        local env
        pcall(function()
            if type(getgenv) == "function" then env = getgenv() end
        end)
        if type(env) == "table"
            and type(env.__VOIDHUB_V306_EMOTE_CLEANUP) == "function" then
            pcall(env.__VOIDHUB_V306_EMOTE_CLEANUP)
        end

        local alive = true
        local globalConnections, characterConnections = {}, {}
        local humanoid, animator, root, active
        local lastHealth, lastRootPosition, lastSample = nil, nil, 0
        local lastInputAt, lastImpactAt, lastWarpAt = -math.huge, -math.huge, -math.huge
        local nextScanAt = 0
        local knownEmotes = {
            ["507770239"]=true, ["507770453"]=true, ["507770818"]=true,
            ["507770677"]=true, ["507771019"]=true, ["507771955"]=true,
            ["507772104"]=true, ["507776043"]=true, ["507776720"]=true,
            ["507776879"]=true, ["507777268"]=true, ["507777451"]=true,
            ["507777623"]=true, ["128777973"]=true, ["128853357"]=true,
            ["182435998"]=true, ["182491037"]=true,
        }
        local emoteWords = {
            "emote","dance","wave","cheer","laugh","floss","groove",
            "shuffle","salute","pose","boogie","robot","clap","point",
            "celebrate","disco","hiphop","headbang","twirl","strut",
        }
        local excludedWords = {
            "walk","run","idle","jump","fall","climb","swim","punch","kick",
            "hit","attack","slash","swing","guard","block","parry","grab",
            "ragdoll","equip","weapon","sprint","stun","combat",
        }
        local function disconnect(list)
            for _, connection in ipairs(list) do
                pcall(function() connection:Disconnect() end)
            end
            table.clear(list)
        end
        local function qualifies(track)
            if not track then return false end
            local name, id, priority, looped, length = "", "", -1, false, 0
            local ok = pcall(function()
                local animation = track.Animation
                name = (tostring(track.Name) .. " "
                    .. tostring(animation and animation.Name or "")):lower()
                id = tostring(animation and animation.AnimationId or ""):match("(%d+)$") or ""
                priority = track.Priority.Value
                looped = track.Looped
                length = track.Length
            end)
            if not ok then return false end
            for _, word in ipairs(excludedWords) do
                if name:find(word,1,true) then return false end
            end
            if knownEmotes[id] then return true end
            for _, word in ipairs(emoteWords) do
                if name:find(word,1,true) then return true end
            end
            -- Some avatar-shop emotes have only a generic "Animation" name.
            -- Accept sustained looping actions but never ordinary locomotion.
            -- Unknown action tracks are not emotes: never replay combat/movement.
            return false
        end
        local queueResume
        local function watch(track)
            if not qualifies(track) then return end
            if active and active.track == track then return end
            if active and active.stopped then
                active.stopped:Disconnect()
            end
            active = {
                track=track, character=player.Character, animator=animator,
                lastSeen=os.clock(), startedAt=os.clock(), position=0, length=0, looped=false,
                attempts=0, windowStart=0, pending=false,
            }
            local entry = active
            entry.stopped = track.Stopped:Connect(function()
                if alive and active == entry then
                    queueResume(entry)
                end
            end)
        end
        local function eligibleToResume(entry)
            local now = os.clock()
            if not alive or active ~= entry or player.Character ~= entry.character
                or animator ~= entry.animator or not humanoid
                or humanoid.Health <= 0 then return false end
            -- A two-leg Counter TP can interrupt the track on the first trip,
            -- then take longer than the old 0.85s expiry to return.
            local interruptedAt=math.max(lastImpactAt,lastWarpAt)
            if now - entry.lastSeen > 3.25 or now - interruptedAt > 3.25
                or humanoid.MoveDirection.Magnitude > 0.05 or humanoid.Sit then
                return false
            end
            -- Ignore the input that STARTED an emote; later deliberate movement,
            -- attack or cancel keys should still be allowed to end it.
            if lastInputAt > entry.startedAt + 0.18
                and now - lastInputAt < 0.60 then return false end
            if not entry.looped and entry.length > 0
                and entry.position >= entry.length - 0.28 then return false end
            -- Do not restart an emote at its natural end or after manual cancel.
            return true
        end
        local function restore(entry)
            if not eligibleToResume(entry) then return end
            local track = entry.track
            local ok, playing = pcall(function() return track.IsPlaying end)
            if not ok or playing then return end
            local now = os.clock()
            if now - entry.windowStart > 1.5 then
                entry.windowStart, entry.attempts = now, 0
            end
            if entry.attempts >= 3 then return end
            entry.attempts += 1
            local position = entry.position
            pcall(function()
                track:Play(0.08, 1, 1)
                if position > 0 and track.Length > position then
                    track.TimePosition = position
                end
            end)
        end
        queueResume = function(entry)
            if entry.pending then return end
            entry.pending = true
            task.delay(0.10,function()
                entry.pending = false
                restore(entry)
                -- A game hit/state transition may cancel the first recovery.
                task.delay(0.22,function() restore(entry) end)
            end)
        end

        local function attach(character)
            disconnect(characterConnections)
            if active and active.stopped then active.stopped:Disconnect() end
            active, humanoid, animator, root = nil, nil, nil, nil
            lastHealth, lastRootPosition = nil, nil
            if not character or not alive then return end
            local h = character:FindFirstChildOfClass("Humanoid")
                or character:WaitForChild("Humanoid", 8)
            if not alive or player.Character ~= character or not h then return end
            local a = h:FindFirstChildOfClass("Animator")
                or h:WaitForChild("Animator", 8)
            if not alive or player.Character ~= character or not a then return end
            humanoid, animator = h, a
            root = character:FindFirstChild("HumanoidRootPart")
            lastHealth = h.Health
            lastRootPosition = root and root.Position
            lastSample = os.clock()
            table.insert(characterConnections,a.AnimationPlayed:Connect(watch))
            table.insert(characterConnections,h.HealthChanged:Connect(function(health)
                if lastHealth and health < lastHealth-0.05 then
                    lastImpactAt = os.clock()
                end
                lastHealth = health
            end))
            table.insert(characterConnections,h.StateChanged:Connect(function(_,newState)
                if newState == Enum.HumanoidStateType.FallingDown
                    or newState == Enum.HumanoidStateType.Physics
                    or newState == Enum.HumanoidStateType.PlatformStanding
                    or newState == Enum.HumanoidStateType.Ragdoll then
                    lastImpactAt = os.clock()
                end
            end))
            pcall(function()
                for _, track in ipairs(a:GetPlayingAnimationTracks()) do
                    watch(track)
                end
            end)
        end
        local manualKeys = {
            [Enum.KeyCode.W]=true,[Enum.KeyCode.A]=true,
            [Enum.KeyCode.S]=true,[Enum.KeyCode.D]=true,
            [Enum.KeyCode.Space]=true,[Enum.KeyCode.F]=true,
            [Enum.KeyCode.G]=true,[Enum.KeyCode.Escape]=true,
            [Enum.KeyCode.Slash]=true,
        }
        table.insert(globalConnections,UIS.InputBegan:Connect(function(input)
            if manualKeys[input.KeyCode]
                or input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.MouseButton2
                or input.UserInputType == Enum.UserInputType.Touch then
                lastInputAt = os.clock()
            end
        end))
        table.insert(globalConnections,RS.Heartbeat:Connect(function()
            local now = os.clock()
            if not alive or now < nextScanAt then return end
            nextScanAt = now + 0.07
            if root and root.Parent then
                local position = root.Position
                if lastRootPosition and now-lastSample < 0.22
                    and (position-lastRootPosition).Magnitude > 9 then
                    lastImpactAt = now
                    lastWarpAt = now
                end
                lastRootPosition, lastSample = position, now
            end
            if not animator or not animator.Parent then return end
            pcall(function()
                for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
                    if active and track == active.track then
                        active.lastSeen = now
                        active.position = track.TimePosition
                        active.length = track.Length
                        active.looped = track.Looped
                    elseif qualifies(track) then
                        watch(track)
                    end
                end
            end)
            if active and not active.pending then
                local ok, playing = pcall(function() return active.track.IsPlaying end)
                if ok and not playing and eligibleToResume(active) then
                    queueResume(active)
                end
            end
        end))
        table.insert(globalConnections,player.CharacterAdded:Connect(function(character)
            task.spawn(attach,character)
        end))
        if player.Character then task.spawn(attach,player.Character) end
        local function cleanup()
            alive = false
            disconnect(globalConnections)
            disconnect(characterConnections)
            if active and active.stopped then
                pcall(function() active.stopped:Disconnect() end)
            end
            active = nil
        end
        if type(env) == "table" then
            env.__VOIDHUB_V306_EMOTE_CLEANUP = cleanup
        end
        print("[VOID HUB V306] Emote interruption guard installed")
    end
end



-- V307: repeated Anti-Grab detection (Counter TP OFF/ON).
do
    local marker="local _fn,_err\nif type(_cacheEntry)==\"table\""
    local at=string.find(_source,marker,1,true)
    if at and not string.find(_source,marker,at+#marker,true) then
        local installer="\n-- V307: install into final decoded GUI after older feature patches.\ndo\n    local marker=\"local _compiled, _compileErr = loadstring(_body)\"\n    local at=string.find(_source,marker,1,true)\n    if at and not string.find(_source,marker,at+#marker,true) then\n        local patch=\"\\n-- V307: Re-arm Anti Grab across repeated real grabs with Counter TP either ON or OFF.\\ndo\\n    local startTag=\\\"    -- Anti Grab V181:\\\"\\n    local endTag=\\\"-- DEFENSE: ANTI TP\\\"\\n    local a=string.find(_body,startTag,1,true)\\n    local b=a and string.find(_body,endTag,a+#startTag,true)\\n    if not a or not b or string.find(_body,startTag,a+#startTag,true) then\\n        warn(\\\"[VOID HUB V307] Anti Grab section not found; core left unchanged\\\")\\n    else\\n        local originalPart=string.sub(_body,a,b-1)\\n        local part=originalPart\\n        local valid=true\\n        local changed=0\\n        local function once(label,before,after)\\n            local x,y=string.find(part,before,1,true)\\n            if not x or string.find(part,before,(y or 0)+1,true) then\\n                valid=false\\n                warn(\\\"[VOID HUB V307] Missing/ambiguous signature: \\\"..label)\\n                return\\n            end\\n            part=string.sub(part,1,x-1)..after..string.sub(part,y+1)\\n            changed+=1\\n        end\\n        -- The previous full Heartbeat exit lost real follow-up grabs\\n        -- whenever Counter TP was handling another player's hit.\\n        once(\\\"heartbeat coexistence\\\",\\n[==[    bindGlobal(RunService.Heartbeat, function(dt)\\n        enforceReturnLock()\\n        if not alive or not enabled then return end\\n        if isOwnOutgoingBringWindow() or isOwnCounterTPWindow() then return end]==],\\n[==[    bindGlobal(RunService.Heartbeat, function(dt)\\n        enforceReturnLock()\\n        if not alive or not enabled then return end\\n        -- Keep local grab detection active while Counter TP is processing.\\n        -- Remote handoffs below still wait for its actual ownership window.\\n        if isOwnOutgoingBringWindow() then return end]==])\\n\\n        -- Do not discard a genuine new event during a Counter TP handoff:\\n        -- queue the incident and let its worker wait for the owner to clear.\\n        once(\\\"allow counter window queue\\\",\\n[==[    local function queueClassroomCounter(character, root, incidentSource, ...)\\n        if isOwnOutgoingBringWindow() or isOwnCounterTPWindow() then return end]==],\\n[==[    local function queueClassroomCounter(character, root, incidentSource, ...)\\n        if isOwnOutgoingBringWindow() then return end]==])\\n\\n        -- The old \\\"incidentActive\\\" could remain true after the first few\\n        -- grabs, especially where a stale grab joint outlived the release.\\n        -- A new PlatformStand edge or new CarryStarted is distinct evidence.\\n        once(\\\"separate fresh grab edges\\\",\\n[==[        if classroomIncidentActive then return end\\n        if classroomLastQueuedPlayer == target]==],\\n[==[        if classroomIncidentActive then\\n            local distinctEdge = incidentSource == \\\"platform\\\"\\n                or incidentSource == \\\"newcarry\\\"\\n            if not distinctEdge or now - classroomLastQueuedAt < 0.22 then\\n                return\\n            end\\n            classroomIncidentActive = false\\n            classroomIncidentFreeSince = nil\\n        end\\n        if classroomLastQueuedPlayer == target]==])\\n\\n        once(\\\"CarryStarted fresh-edge marker\\\",\\n[==[            queueClassroomCounter(c, r, \\\"confirmed\\\", ...)\\n            reactToPlatformStand(true)]==],\\n[==[            queueClassroomCounter(c, r, \\\"newcarry\\\", ...)\\n            reactToPlatformStand(true)]==])\\n\\n        -- Do not wait for moving-carry evidence (which is repeatedly\\n        -- extended by the tracker) to expire before rearming. A brief\\n        -- physical release is enough; stale welds have a bounded fallback.\\n        once(\\\"physical release based rearm\\\",\\n[==[        if classroomIncidentActive then\\n            local stillHeld = isLocked(h, r, now)\\n                or linkedIncomingCarrier(r) ~= nil\\n            if not stillHeld and now - lastIncomingCarryAt > 0.20 then\\n                classroomIncidentFreeSince = classroomIncidentFreeSince or now\\n                if now - classroomIncidentFreeSince >= 0.15 then\\n                    classroomIncidentActive = false\\n                    classroomIncidentFreeSince = nil\\n                end\\n            else\\n                classroomIncidentFreeSince = nil\\n            end\\n        end]==],\\n[==[        if classroomIncidentActive then\\n            local state=h:GetState()\\n            local hardHeld=h.PlatformStand or h.Sit or r.Anchored\\n                or state==Enum.HumanoidStateType.Physics\\n                or state==Enum.HumanoidStateType.Ragdoll\\n            local linked=linkedIncomingCarrier(r)~=nil\\n            if not hardHeld and not linked then\\n                classroomIncidentFreeSince=classroomIncidentFreeSince or now\\n                if now-classroomIncidentFreeSince>=0.12 then\\n                    classroomIncidentActive=false\\n                    classroomIncidentFreeSince=nil\\n                end\\n            elseif not hardHeld and now-classroomLastQueuedAt>1.50 then\\n                -- The carrier joint can linger after a completed release.\\n                -- Never leave the defense permanently disarmed by that.\\n                classroomIncidentActive=false\\n                classroomIncidentFreeSince=nil\\n            else\\n                classroomIncidentFreeSince=nil\\n            end\\n        end]==])\\n\\n        -- Pending hits are not themselves teleport ownership. Do not let\\n        -- a stale CounterTPHitPending flag block all later Anti-Grab jobs.\\n        once(\\\"stale hit pending never blocks queue\\\",\\n[==[                elseif Gui:GetAttribute(\\\"CounterTPHitPending\\\") == true then\\n                    -- Yield only the classroom REMOTE queue while CounterTP]==],\\n[==[                elseif Gui:GetAttribute(\\\"CounterTPHitPending\\\") == true\\n                    and isOwnCounterTPWindow() then\\n                    -- Yield only the classroom REMOTE queue while CounterTP]==])\\n\\n        -- A short 0.75-second expiry loses grabs that legitimately wait\\n        -- for a previous Counter TP handoff or multiple quick attacks.\\n        once(\\\"bounded overlapping queue lifetime\\\",\\n            \\\"local COUNTER_MAX_AGE = 0.75\\\",\\n            \\\"local COUNTER_MAX_AGE = 2.50\\\")\\n\\n        if valid and changed==7 then\\n            local candidate=string.sub(_body,1,a-1)..part..string.sub(_body,b)\\n            local compiled,why=loadstring(candidate)\\n            if type(compiled)==\\\"function\\\" then\\n                _body=candidate\\n                print(\\\"[VOID HUB V307] Anti-Grab repeated incident + Counter TP coexistence installed\\\")\\n            else\\n                warn(\\\"[VOID HUB V307] Syntax validation failed, keeping old core: \\\"..tostring(why))\\n            end\\n        else\\n            warn(\\\"[VOID HUB V307] Signatures changed, old Anti-Grab core retained\\\")\\n        end\\n    end\\nend\\n\"\n        _source=string.sub(_source,1,at-1)..patch..string.sub(_source,at)\n        print(\"[VOID HUB V307] Repeated Anti-Grab fix staged\")\n    else\n        warn(\"[VOID HUB V307] Final core compiler boundary unavailable\")\n    end\nend\n"
        _source=string.sub(_source,1,at-1)..installer..string.sub(_source,at)
        print("[VOID HUB V307] Anti-Grab installer staged")
    else
        warn("[VOID HUB V307] Intermediate builder anchor unavailable")
    end
end


-- V308: apply after V307, not before existing fixes.
do
    local anchor="local _fn,_err\nif type(_cacheEntry)==\"table\""
    local at=string.find(_source,anchor,1,true)
    if at and not string.find(_source,anchor,at+#anchor,true) then
        local installer=[========[
do
    local anchor="local _compiled, _compileErr = loadstring(_body)"
    local at=string.find(_source,anchor,1,true)
    if at and not string.find(_source,anchor,at+#anchor,true) then
        local code=[==========[

-- V308: conservative teleport recovery and bounded module responsiveness.
do
    local function modify(name,first,last,edit)
        local a=string.find(_body,first,1,true)
        local b=a and string.find(_body,last,a+#first,true)
        if not a or not b then warn("[V308] Missing section: "..name);return end
        local part=string.sub(_body,a,b-1)
        local revised,n=edit(part)
        if not n or n==0 then warn("[V308] No edits for "..name);return end
        local nextBody=string.sub(_body,1,a-1)..revised..string.sub(_body,b)
        local f,err=loadstring(nextBody)
        if f then _body=nextBody;print("[V308] Updated "..name)
        else warn("[V308] "..name.." syntax rejected: "..tostring(err)) end
    end
    local function swap(s,old,new)
        local a,b=string.find(s,old,1,true)
        if not a or string.find(s,old,b+1,true) then return s,0 end
        return string.sub(s,1,a-1)..new..string.sub(s,b+1),1
    end
    local function constant(s,name,value)
        local pat="(local%s+"..name.."%s*=%s*)[%d%.]+"
        return string.gsub(s,pat,"%1"..value,1)
    end
    modify("Anti TP","-- DEFENSE: ANTI TP (SELF ONLY)","-- Anti Void supplied by the user",function(s)
        local total=0;local x,n
        x,n=swap(s,"    local function beginReturn(c, destination, distance)\n        lastRescue = os.clock()","    local function beginReturn(c, destination, distance)\n        local h,r=getParts(c)\n        if not h or not r or not destination then return end\n        local nearClass=(r.Position-CLASSROOM_TARGET_POS).Magnitude<=36\n            and (destination.Position-CLASSROOM_TARGET_POS).Magnitude>65\n        local state=h:GetState()\n        local confirmed=nearClass or r.Anchored or h.PlatformStand\n            or (h.Sit and not h.SeatPart)\n            or state==Enum.HumanoidStateType.Physics\n            or state==Enum.HumanoidStateType.Ragdoll\n        if not confirmed then\n            rescueRevision+=1\n            rescueUntil=0\n            savedPivot=c:GetPivot()\n            savedAt=os.clock()\n            return\n        end\n        lastRescue = os.clock()")
        if n>0 then s=x;total+=n end
        x,n=swap(s,"        local allowedDrift = nearClass and 8 or 7","        if h.MoveDirection.Magnitude>0.10 and not nearClass then\n            rescueRevision+=1\n            rescueUntil=0\n            savedPivot=c:GetPivot()\n            savedAt=now\n            return\n        end\n        local allowedDrift = nearClass and 8 or 7")
        if n>0 then s=x;total+=n end
        return s,total
    end)
    modify("Auto Decline","local function StartAutoDecline()",
        "local function StopAutoDecline()",function(s)
        local total=0;local x,n
        for _,pair in ipairs({
            {"RECOVER_WINDOW","5.2"},{"MAX_RECOVERY_CHAIN_SECONDS","7.0"},
            {"MIN_REJECT_INTERVAL","0.035"}
        }) do
            x,n=constant(s,pair[1],pair[2])
            if n>0 then s=x;total+=n end
        end
        return s,total
    end)
    modify("Auto Decline Requests","local function StartAutoDeclineRequests()",
        "local function StopAutoDeclineRequests()",function(s)
        return swap(s,"    local function undoForcedSnap(now, character, root, previousPivot)","    local function undoForcedSnap(now, character, root, previousPivot)\n        if incomingCharacter~=character or now-lastIncomingAt>1.60 then\n            return false\n        end")
    end)
    modify("Freeze", "-- BEGIN FREEZE(3).TXT ORIGINAL FUNCTIONS",
        "local function StopAutoSendAccept()",function(s)
        local total=0;local x,n
        for _,pair in ipairs({
            {"FREEZE_BATCH_INTERVAL","0.035"},
            {"FREEZE_MAX_REQUESTS_PER_BATCH","4"},
            {"FREEZE_V6_X10_BURST","4"},
            {"FREEZE_REQUEST_BURST_CREDITS","4"}
        }) do
            x,n=constant(s,pair[1],pair[2])
            if n>0 then s=x;total+=n end
        end
        return s,total
    end)
end

]==========]
        _source=string.sub(_source,1,at-1)..code..string.sub(_source,at)
        print("[V308] Final-body patch installer staged")
    else
        warn("[V308] Final compiler boundary missing")
    end
end

]========]
        _source=string.sub(_source,1,at-1)..installer..string.sub(_source,at)
        local oldKey='local _cacheKey = table.concat(_cacheIdentity, "/").."/V295"'
        local newKey='local _cacheKey = table.concat(_cacheIdentity, "/").."/V310"'
        local k=string.find(_source,oldKey,1,true)
        if k then
            _source=string.sub(_source,1,k-1)..newKey
                ..string.sub(_source,k+#oldKey)
        end
        _source=string.gsub(_source,"VoidHubV2_V295_ready%.lua",
            "VoidHubV2_V310_ready.lua")
        _source=string.gsub(_source,"-- VOID HUB V295 PREPARED",
            "-- VOID HUB V310 PREPARED")
    else
        warn("[V308] Intermediate compiler boundary missing")
    end
end


-- V310: compatibility patch to final decoded GUI body (after V308).
do
    local anchor="local _fn,_err\nif type(_cacheEntry)==\"table\""
    local at=string.find(_source,anchor,1,true)
    if at and not string.find(_source,anchor,at+#anchor,true) then
        local installer=[========[
do
    local marker="local _compiled, _compileErr = loadstring(_body)"
    local at=string.find(_source,marker,1,true)
    if at and not string.find(_source,marker,at+#marker,true) then
        local patch=[==========[
-- V310: isolate the synthetic F pose, never stop walk/emote animation tracks.
do
    local first="-- DEFENSE: AUTO BLOCK V187 - HELD REAL F BLOCK (NO FAKE HP)"
    local last="-- Duplicate Defense Autodecline panel removed in V56."
    local a=string.find(_body,first,1,true)
    local b=a and string.find(_body,last,a+#first,true)
    if a and b and not string.find(_body,first,a+#first,true) then
        local part=string.sub(_body,a,b-1)
        local valid=true
        local function between(label,startMark,endMark,replacement)
            local x=string.find(part,startMark,1,true)
            local y=x and string.find(part,endMark,x+#startMark,true)
            if not x or not y or string.find(part,startMark,x+#startMark,true) then
                valid=false;warn("[V310] Missing "..label);return
            end
            part=string.sub(part,1,x-1)..replacement..string.sub(part,y)
        end
        local function insertBefore(label,mark,replacement)
            local x=string.find(part,mark,1,true)
            if not x or string.find(part,mark,x+#mark,true) then
                valid=false;warn("[V310] Missing "..label);return
            end
            part=string.sub(part,1,x-1)..replacement..string.sub(part,x)
        end
        between("block-only classifier","    local function isExactBlockAnimation(track)",
            "    local function isPunching()",
[==[    local function isExactBlockAnimation(track)
        if not track then return false end
        local name,id=trackInfo(track)
        if id:match("(%d+)$")==BLOCK_ANIMATION_ID then return true end
        local trackName=""
        pcall(function() trackName=tostring(track.Name):lower() end)
        local label=(name.." "..trackName):lower()
        for _,word in ipairs({"walk","run","idle","jump","fall","climb",
            "swim","dance","emote","cheer","wave","punch","attack",
            "slash","swing","kick","grab","carry"}) do
            if label:find(word,1,true) then return false end
        end
        return label:find("%f[%a]block%f[%A]")~=nil
            or label:find("%f[%a]blocking%f[%A]")~=nil
            or label:find("guardpose",1,true)~=nil
            or label:find("guardidle",1,true)~=nil
            or label:find("guardhold",1,true)~=nil
    end

]==])
        between("safe block fade","    local function fadeAutoBlockTrack(track)",
            "    local function considerAnimation(track)",
[==[    local function fadeAutoBlockTrack(track)
        -- An animation Stop() can destroy a user emote or locomotion state.
        -- Fade the verified synthetic F pose only; let natural tracks run.
        if not shouldHideBlockPose() or not isAutomaticFTrack(track) then return end
        pcall(function()
            if not track.IsPlaying then return end
            if suppressedTracks[track]==nil then
                local original=track.WeightTarget
                suppressedTracks[track]=type(original)=="number"
                    and original>0.01 and original or 1
                hiddenTrackCount+=1
            end
            if track.WeightTarget>0.025 then
                track:AdjustWeight(0,0.08)
            end
        end)
    end

]==])
        insertBefore("emote detector","    local function pressF(ownerRevision)",
[==[    local function isUserEmotePlaying()
        if not activeAnimator then return false end
        local known={
            ["507770239"]=true,["507770453"]=true,["507770818"]=true,
            ["507770677"]=true,["507771019"]=true,["507771955"]=true,
            ["507772104"]=true,["507776043"]=true,["507776720"]=true,
        }
        local ok,result=pcall(function()
            for _,track in ipairs(activeAnimator:GetPlayingAnimationTracks()) do
                if track.IsPlaying then
                    local name,id=trackInfo(track)
                    local label=name.." "..tostring(track.Name):lower()
                    if known[id:match("(%d+)$") or ""] then return true end
                    for _,word in ipairs({"emote","dance","wave","cheer",
                        "laugh","floss","groove","salute","pose",
                        "boogie","shuffle","celebrate"}) do
                        if label:find(word,1,true) then return true end
                    end
                end
            end
            return false
        end)
        return ok and result or false
    end

]==])
        insertBefore("emote pause","        -- Snapshot tracks active BEFORE we press F.",
[==[        -- Do not synthesize F while a user-selected emote is playing.
        if isUserEmotePlaying() then return false,"emote" end

]==])
        if valid then
            local candidate=string.sub(_body,1,a-1)..part..string.sub(_body,b)
            local fn,why=loadstring(candidate)
            if type(fn)=="function" then
                _body=candidate
                print("[VOID HUB V310] Animation-safe Auto Block installed")
            else
                warn("[VOID HUB V310] Auto Block syntax rejected: "..tostring(why))
            end
        end
    else warn("[VOID HUB V310] Auto Block boundary unavailable") end
end
-- V310: keep eight distinct damage events, with a rearmed chain window.
do
    local first="-- ANTI RAGDOLL V22"
    local last="-- DEFENSE: AUTO BLOCK V187"
    local a=string.find(_body,first,1,true)
    local b=a and string.find(_body,last,a+#first,true)
    if a and b and not string.find(_body,first,a+#first,true) then
        local part=string.sub(_body,a,b-1)
        local revised,n=string.gsub(part,"local%s+HIT_THRESHOLD%s*=%s*%d+",
            "local HIT_THRESHOLD = 8",1)
        local revised2,n2=string.gsub(revised,"local%s+HIT_CHAIN_TIMEOUT%s*=%s*[%d%.]+",
            "local HIT_CHAIN_TIMEOUT = 14.0",1)
        if n==1 and n2==1
            and string.find(revised2,'requestClassroomRecovery(c,h,r,mine,"eight hits")',1,true) then
            local candidate=string.sub(_body,1,a-1)..revised2..string.sub(_body,b)
            local fn,why=loadstring(candidate)
            if type(fn)=="function" then
                _body=candidate
                print("[VOID HUB V310] Anti Ragdoll 8-hit count preserved, chain rearmed")
            else warn("[VOID HUB V310] Ragdoll compile rejected: "..tostring(why)) end
        else warn("[VOID HUB V310] Ragdoll signature changed, original retained") end
    else warn("[VOID HUB V310] Ragdoll boundary unavailable") end
end
]==========]
        _source=string.sub(_source,1,at-1)..patch..string.sub(_source,at)
        print("[VOID HUB V310] Final body guards staged")
    else warn("[VOID HUB V310] Final body compiler unavailable") end
end
]========]
        _source=string.sub(_source,1,at-1)..installer..string.sub(_source,at)
        for _,version in ipairs({"/V307","/V309","/V295"}) do
            local old='local _cacheKey = table.concat(_cacheIdentity, "/").."'..version..'"'
            local x=string.find(_source,old,1,true)
            if x then
                local new='local _cacheKey = table.concat(_cacheIdentity, "/").."/V310"'
                _source=string.sub(_source,1,x-1)..new..string.sub(_source,x+#old)
                break
            end
        end
    else warn("[VOID HUB V310] Intermediate builder unavailable") end
end


-- V311: standalone Anti Grab event/release fix. Applied after V310.
do
    local anchor = "local _fn,_err\nif type(_cacheEntry)==\"table\""
    local at = string.find(_source,anchor,1,true)
    if at and not string.find(_source,anchor,at + #anchor,true) then
        local installer = [=========[
do
    local marker = "local _compiled, _compileErr = loadstring(_body)"
    local at = string.find(_source,marker,1,true)
    if at and not string.find(_source,marker,at+#marker,true) then
        local fix = [=======[
-- V311: independent Anti Grab responsiveness; never fire an untargeted teleport.
do
    local first = "    -- Anti Grab V181:"
    local last = "-- DEFENSE: ANTI TP"
    local a = string.find(_body,first,1,true)
    local b = a and string.find(_body,last,a+#first,true)
    if not a or not b or string.find(_body,first,a+#first,true) then
        warn("[VOID HUB V311] Anti Grab section missing; previous core kept")
    else
        local section = string.sub(_body,a,b-1)
        local valid = true
        local function replaceAll(before,after)
            local parts, nextAt, changed = {},1,0
            while true do
                local x,y=string.find(section,before,nextAt,true)
                if not x then break end
                parts[#parts+1]=string.sub(section,nextAt,x-1)
                parts[#parts+1]=after
                nextAt=y+1
                changed+=1
            end
            parts[#parts+1]=string.sub(section,nextAt)
            if changed>0 then section=table.concat(parts) end
            return changed
        end
        local function once(name,before,after)
            local x,y=string.find(section,before,1,true)
            if not x or string.find(section,before,(y or 0)+1,true) then
                valid=false
                warn("[VOID HUB V311] Missing/ambiguous "..name)
            else
                section=string.sub(section,1,x-1)..after..string.sub(section,y+1)
            end
        end
        -- Counter TP may have left its old ownership window active while OFF.
        -- Preserve the gate only when Counter TP is ACTUALLY ON.
        local n=replaceAll("isOwnCounterTPWindow()",
            '(Gui:GetAttribute("CounterTPEnabled")==true and isOwnCounterTPWindow())')
        if n<4 then valid=false;warn("[VOID HUB V311] Counter guards changed") end
        -- Similarly ignore a stale Bring All flag when no outgoing Bring exists.
        once("BringAll state",
            'if Gui:GetAttribute("BringAllQueueActive") == true then return true end',
            'if Gui:GetAttribute("BringAllQueueActive") == true'
                ..' and (SharedTeleportOwner == "Bring"'
                ..' or Gui:GetAttribute("OutgoingBringActive") == true)'
                ..' then return true end')
        -- Some live game versions nest these remotes under a folder.
        once("incoming remote lookup",
            'local remote = ReplicatedStorage:FindFirstChild(name)',
            'local remote = ReplicatedStorage:FindFirstChild(name)'
                ..' or ReplicatedStorage:FindFirstChild(name,true)')
        once("release throttle",
            'local carrySignals, incomingSignals, releaseSignals, linkedSignals = 0, 0, 0, 0',
            'local carrySignals, incomingSignals, releaseSignals, linkedSignals = 0, 0, 0, 0'
                ..'\n    local lastProactiveCarryReleaseAt = -math.huge')
        -- CarryStarted may precede the physics lock. Attempt self-release
        -- immediately; separately verify the attacker before any counter TP.
        once("early CarryStarted release",
            '        local eventArgs = table.pack(...)',
            '        if now - lastProactiveCarryReleaseAt >= 0.12 then\n'
                ..'            lastProactiveCarryReleaseAt = now\n'
                ..'            cancelIncomingGrab(true)\n'
                ..'        end\n'
                ..'        local eventArgs = table.pack(...)')
        -- Additional bounded checks for slower replication on moving grabs.
        local probes=replaceAll(
            '{0, 0.016, 0.04, 0.08, 0.15}',
            '{0, 0.016, 0.04, 0.08, 0.15, 0.28, 0.45}')
        if probes==0 then print("[VOID HUB V311] Existing delay probes retained") end
        if valid then
            local candidate=string.sub(_body,1,a-1)..section..string.sub(_body,b)
            local compiled,why=loadstring(candidate)
            if type(compiled)=="function" then
                _body=candidate
                print("[VOID HUB V311] ANTI GRAB READY: standalone release,"
                    .." fresh CarryStarted, nested remotes; guards="..n)
            else
                warn("[VOID HUB V311] Anti Grab syntax failed; previous core kept: "
                    ..tostring(why))
            end
        else
            warn("[VOID HUB V311] Anti Grab patch not applied; no partial edits")
        end
    end
end
]=======]
        _source=string.sub(_source,1,at-1)..fix..string.sub(_source,at)
        print("[VOID HUB V311] Final-body Anti Grab fix staged")
    else
        warn("[VOID HUB V311] Final-body compiler missing")
    end
end
]=========]
        _source=string.sub(_source,1,at-1)..installer..string.sub(_source,at)
        -- Update compiled builder cache BEFORE it can reuse a prior V310 build.
        local keyMark='local _cacheEntry = type(_cacheEnv) == "table"'
        local k=string.find(_source,keyMark,1,true)
        if k and not string.find(_source,keyMark,k+#keyMark,true) then
            _source=string.sub(_source,1,k-1)
                ..'_cacheKey=_cacheKey.."/V313"\n'
                ..string.sub(_source,k)
        else
            warn("[VOID HUB V311] Cache identity marker missing")
        end
        print("[VOID HUB V311] Standalone Anti Grab installer staged")
    else
        warn("[VOID HUB V311] Intermediate builder anchor missing")
    end
end


-- V312: allow independent, VERIFIED incoming Anti Grab while CounterTP
-- owns an outgoing handoff. Avoid turning this into a hit/area trigger.
do
    local anchor="local _fn,_err\nif type(_cacheEntry)==\"table\""
    local at=string.find(_source,anchor,1,true)
    if at and not string.find(_source,anchor,at+#anchor,true) then
        local installer=[=========[
do
    local marker="local _compiled, _compileErr = loadstring(_body)"
    local at=string.find(_source,marker,1,true)
    if at and not string.find(_source,marker,at+#marker,true) then
        local patch=[==========[
-- V312: Counter TP may be ON without masking a genuinely verified grab.
do
    local first="    -- Anti Grab V181:"
    local last="-- DEFENSE: ANTI TP"
    local a=string.find(_body,first,1,true)
    local b=a and string.find(_body,last,a+#first,true)
    if not a or not b or string.find(_body,first,a+#first,true) then
        warn("[VOID HUB V312] Anti Grab markers unavailable, previous core kept")
    else
        local part=string.sub(_body,a,b-1)
        local old='(Gui:GetAttribute("CounterTPEnabled")==true and isOwnCounterTPWindow())'
        -- Only a verified incoming carrier or a live own-grab recovery can
        -- override Counter TP ownership. Regular hits still respect its window.
        local replacement=[==[(Gui:GetAttribute("CounterTPEnabled")==true
            and isOwnCounterTPWindow()
            and not (Gui:GetAttribute("AntiGrabClassroomPending")==true
                or Gui:GetAttribute("AntiGrabRecovering")==true
                or (Gui:GetAttribute("AntiGrabVerifiedCarrierUserId")~=nil
                    and os.clock() < (tonumber(Gui:GetAttribute(
                        "AntiGrabVerifiedHoldUntil")) or 0))))]==]
        local count=0
        local parts={}
        local from=1
        while true do
            local x,y=string.find(part,old,from,true)
            if not x then break end
            parts[#parts+1]=string.sub(part,from,x-1)
            parts[#parts+1]=replacement
            from=y+1
            count+=1
        end
        parts[#parts+1]=string.sub(part,from)
        local changed=table.concat(parts)
        -- CarryStarted is an independent event. A short throttle allows each
        -- fresh grab to release, even during Counter TP burst exchanges.
        local changedThrottle,throttles=string.gsub(changed,
            "if now %- lastProactiveCarryReleaseAt >= 0%.12 then",
            "if now - lastProactiveCarryReleaseAt >= 0.06 then",1)
        if throttles==1 then changed=changedThrottle end
        if count>=4 then
            local candidate=string.sub(_body,1,a-1)..changed..string.sub(_body,b)
            local fn,why=loadstring(candidate)
            if type(fn)=="function" then
                _body=candidate
                print("[VOID HUB V312] Anti Grab/Counter TP coexistence updated; gates="
                    ..tostring(count))
            else
                warn("[VOID HUB V312] Anti Grab compile rejected: "..tostring(why))
            end
        else
            warn("[VOID HUB V312] Anti Grab signatures changed; original retained ("
                ..tostring(count)..")")
        end
    end
end
]==========]
        _source=string.sub(_source,1,at-1)..patch..string.sub(_source,at)
        print("[VOID HUB V312] Verified grab priority patch staged")
    else
        warn("[VOID HUB V312] Final GUI compiler boundary unavailable")
    end
end
]=========]
        _source=string.sub(_source,1,at-1)..installer..string.sub(_source,at)
        print("[VOID HUB V312] Anti Grab/Counter TP installer staged")
    else
        warn("[VOID HUB V312] Intermediate builder boundary unavailable")
    end
end


-- V313: isolate incoming grab evidence from Counter TP's outgoing window.
-- Only a verified incoming CarryStarted + locally held victim can bypass
-- the CounterTP ownership guard. Plain movement/teleport/Physics cannot.
do
    local anchor="local _fn,_err\nif type(_cacheEntry)==\"table\""
    local at=string.find(_source,anchor,1,true)
    if at and not string.find(_source,anchor,at+#anchor,true) then
        local installer=[=========[
do
    local marker="local _compiled, _compileErr = loadstring(_body)"
    local at=string.find(_source,marker,1,true)
    if at and not string.find(_source,marker,at+#marker,true) then
        local patch=[==========[
-- V313: decouple confirmed incoming grab signals and Counter TP.
do
    local first="    -- Anti Grab V181:"
    local last="-- DEFENSE: ANTI TP"
    local a=string.find(_body,first,1,true)
    local b=a and string.find(_body,last,a+#first,true)
    if not a or not b or string.find(_body,first,a+#first,true) then
        warn("[VOID HUB V313] Anti Grab section unavailable; V312 retained")
    else
        local segment=string.sub(_body,a,b-1)
        local valid=true
        local function once(label,before,after)
            local x,y=string.find(segment,before,1,true)
            if not x or string.find(segment,before,(y or 0)+1,true) then
                valid=false
                warn("[VOID HUB V313] Missing or ambiguous: "..label)
                return
            end
            segment=string.sub(segment,1,x-1)..after..string.sub(segment,y+1)
        end
        local function replaceAll(before,after)
            local result,from,count={},1,0
            while true do
                local x,y=string.find(segment,before,from,true)
                if not x then break end
                result[#result+1]=string.sub(segment,from,x-1)
                result[#result+1]=after
                from=y+1
                count+=1
            end
            result[#result+1]=string.sub(segment,from)
            if count>0 then segment=table.concat(result) end
            return count
        end
        local function replaceBetween(label,beginMark,endMark,newText)
            local x=string.find(segment,beginMark,1,true)
            local y=x and string.find(segment,endMark,x+#beginMark,true)
            if not x or not y or string.find(segment,beginMark,x+#beginMark,true) then
                valid=false
                warn("[VOID HUB V313] Missing function boundary: "..label)
            else
                segment=string.sub(segment,1,x-1)..newText..string.sub(segment,y)
            end
        end
        -- Only a CarryStarted payload that survives outgoing echo filtering
        -- can produce a temporary independent incoming-carrier signal.
        once("grab evidence state",
            "    local alive = true\n",
[===[    local alive = true
    local independentIncomingCarryUntil = -math.huge
    local function hasIndependentIncomingCarry()
        local now=os.clock()
        if now<independentIncomingCarryUntil then return true end
        local carrier=Gui:GetAttribute("AntiGrabVerifiedCarrierUserId")
        local holdUntil=tonumber(Gui:GetAttribute(
            "AntiGrabVerifiedHoldUntil")) or -math.huge
        return typeof(carrier)=="number" and now<holdUntil
    end
]===])
        local guards=replaceAll(
            "and isOwnCounterTPWindow()\n            and not (Gui:GetAttribute(",
            "and isOwnCounterTPWindow()\n            and not hasIndependentIncomingCarry()\n            and not (Gui:GetAttribute(")
        if guards<4 then
            valid=false
            warn("[VOID HUB V313] V312 Counter TP guards changed: "..guards)
        end
        -- Evaluate incoming CarryStarted even when Counter TP is ON.
        -- Leave the owned-request and outgoing target filters in place.
        replaceBetween("incoming event entry",
            "    local function onIncomingCarryEvent(eventName, ...)",
            "        -- The game's CarryStarted callback",
[===[    local function onIncomingCarryEvent(eventName, ...)
        if not alive or not enabled or DeathTPIsEscaping
            or isManualGrabWindow() then return end
        if eventName=="SendRequestGui" and isOwnCounterTPWindow() then return end
]===])
        local eventBegin="    local function onIncomingCarryEvent(eventName, ...)"
        local eventEnd="    local function disconnectGrabListeners()"
        local e=string.find(segment,eventBegin,1,true)
        local f=e and string.find(segment,eventEnd,e+#eventBegin,true)
        if not e or not f then
            valid=false
            warn("[VOID HUB V313] CarryStarted validation range missing")
        else
            local pre=string.sub(segment,1,e-1)
            local event=string.sub(segment,e,f-1)
            local post=string.sub(segment,f)
            local before="        lastIncomingCarryAt = now\n        movingCarryEvidenceUntil = now + 0.65"
            local after=[===[        -- A raw PlatformStand change alone is not incoming evidence.
        if heldState and not onlyOwnForcefieldJoint(r) then
            independentIncomingCarryUntil=now+1.0
        end
        lastIncomingCarryAt = now
        movingCarryEvidenceUntil = now + 0.65]===]
            local x,y=string.find(event,before,1,true)
            if not x or string.find(event,before,(y or 0)+1,true) then
                valid=false
                warn("[VOID HUB V313] Independent event evidence anchor missing")
            else
                event=string.sub(event,1,x-1)..after..string.sub(event,y+1)
                segment=pre..event..post
            end
        end
        -- StopCarry and DeclineRequest may move into nested remote folders.
        once("StopCarry nested lookup",
            '        local stop = ReplicatedStorage:FindFirstChild("StopCarry")',
            '        local stop = ReplicatedStorage:FindFirstChild("StopCarry")'
                ..'\n            or ReplicatedStorage:FindFirstChild("StopCarry",true)')
        once("DeclineRequest nested lookup",
            '        local decline = ReplicatedStorage:FindFirstChild("DeclineRequest")',
            '        local decline = ReplicatedStorage:FindFirstChild("DeclineRequest")'
                ..'\n            or ReplicatedStorage:FindFirstChild("DeclineRequest",true)')
        once("respawn reset",
            '        lastIncomingCarryAt = -math.huge\n        Gui:SetAttribute("AntiGrabRecentlyHeldUntil", 0)',
            '        lastIncomingCarryAt = -math.huge\n'
                ..'        independentIncomingCarryUntil = -math.huge\n'
                ..'        Gui:SetAttribute("AntiGrabRecentlyHeldUntil", 0)')
        if valid then
            local candidate=string.sub(_body,1,a-1)..segment..string.sub(_body,b)
            local compiled,why=loadstring(candidate)
            if type(compiled)=="function" then
                _body=candidate
                print("[VOID HUB V313] Incoming grab isolated from Counter TP; guards="
                    ..guards)
            else
                warn("[VOID HUB V313] Compile rejected; V312 retained: "..tostring(why))
            end
        else
            warn("[VOID HUB V313] No partial changes; V312 retained")
        end
    end
end
]==========]
        _source=string.sub(_source,1,at-1)..patch..string.sub(_source,at)
        print("[VOID HUB V313] Isolation installer staged")
    else
        warn("[VOID HUB V313] Final-body compiler boundary missing")
    end
end
]=========]
        _source=string.sub(_source,1,at-1)..installer..string.sub(_source,at)
        print("[VOID HUB V313] Independent incoming grab installer staged")
    else
        warn("[VOID HUB V313] Intermediate builder boundary missing")
    end
end


-- V337: Anti Farm whitelist hit attribution + no speculative teleport.
-- Patch only the existing verified Counter TP build; no parallel sender.
do
    local function replaceOne(label,old,new)
        local a,b=string.find(_source,old,1,true)
        if not a or string.find(_source,old,b+1,true) then
            warn("[VOID HUB V337] Anti Farm "..label.." anchor unavailable")
            return false
        end
        _source=string.sub(_source,1,a-1)..new..string.sub(_source,b+1)
        return true
    end
    local protectedOK=replaceOne("whitelist hit gate",
[==[
            -- V249: never send to a protected player, even if identified.
            if target and inPlayerList(State.Whitelist,target) then
                return
            end
]==],
[==[
            -- V337: a whitelisted attacker may be countered only when
            -- our real HP fell and their close-range strike is identified.
            -- Being whitelisted is NOT evidence of an attack by itself.
            if target and inPlayerList(State.Whitelist,target) then
                if not actualDamage or not nearby(target,root) then return end
                if reason~="attacker tag"
                    and reason~="recent attack correlated with my hit"
                    and reason~="verified recent style/damage" then
                    local striking=false
                    local fists=recentV5Fists[target]
                    if fists then
                        for _,e in ipairs(fists) do
                            if e.character==target.Character
                                and now-e.at>=-0.10 and now-e.at<=1.45 then
                                striking=true
                                break
                            end
                        end
                    end
                    local history=recentUnknownAnimations[target]
                    if not striking and history then
                        for _,e in ipairs(history) do
                            local name=tostring(e.name or ""):lower()
                            local strike=name:find("punch",1,true)
                                or name:find("jab",1,true)
                                or name:find("swing",1,true)
                                or name:find("slash",1,true)
                                or name:find("attack",1,true)
                                or name:find("kick",1,true)
                                or name:find("strike",1,true)
                                or name:find("combo",1,true)
                                or name:find("melee",1,true)
                                or name:find("barrage",1,true)
                                or name:find("hook",1,true)
                                or name:find("uppercut",1,true)
                                or name:find("roundhouse",1,true)
                                or name:find("elbow",1,true)
                                or name:find("knee",1,true)
                                or name:find("stomp",1,true)
                                or name:find("smash",1,true)
                                or name:find("slam",1,true)
                                or name:find("lunge",1,true)
                                or name:find("finisher",1,true)
                                or name:find("sweep",1,true)
                                or name:find("pummel",1,true)
                                or name:find("m1",1,true)
                                or name:find("m2",1,true)
                                or name:find("lightattack",1,true)
                                or name:find("heavyattack",1,true)
                                or name:find("groundpound",1,true)
                                or name:find("thrust",1,true)
                                or name:find("blade",1,true)
                                or name:find("brawl",1,true)
                            local passive=name:find("idle",1,true)
                                or name:find("walk",1,true)
                                or name:find("run",1,true)
                                or name:find("emote",1,true)
                                or name:find("dance",1,true)
                                or name:find("block",1,true)
                                or name:find("parry",1,true)
                            local known=e.id==V5_FIST_ID
                                or V7_STYLE_CANDIDATES[e.id]~=nil
                            local window=e.id=="106489754681774"
                                and 2.50 or 1.45
                            if e.character==target.Character
                                and now-e.at>=-0.10 and now-e.at<=window
                                and (known or (strike and not passive)) then
                                striking=true
                                break
                            end
                        end
                    end
                    if not striking then return end
                end
            end
]==])
    local realDamageOK=replaceOne("damage-only counter gate",
[==[
            -- V287_WHITELIST_ATTRIBUTION: nearby whitelisted players are
            -- not automatically blamed for damage from an unwhitelisted attacker.
            -- Earlier V249 handles competing attack-animation evidence.
            -- Do not send animation-only guesses with no recent local HP hit.
            if target and reason~="attacker tag" then
                if not actualDamage
                    and (not lastDamageAt
                        or now-lastDamageAt<0
                        or now-lastDamageAt>0.22) then
                    return
                end
            end
]==],
[==[
            -- V337 / V287_WHITELIST_ATTRIBUTION: ignore stale hit reactions,
            -- animations, proximity pings and old HP-event echoes.
            -- The counter remote may run ONLY for an actual local HP loss.
            -- This also prevents speculative self void/return handoffs.
            if not actualDamage then return end
]==])
    if protectedOK and realDamageOK then
        print("[VOID HUB V337] ANTI FARM: confirmed HP hit only; close whitelisted attacker eligible")
    else
        warn("[VOID HUB V337] Anti Farm patch incomplete; review F9")
    end
end

-- V341: the F-pose visual filter belonged to the old synthetic-F Auto Block.
-- Do not schedule it when using V26 CombatService.RF.y blocking.
do
    local changed, count = string.gsub(
        _source, "task%.defer%(_v293InstallBlockVisual%)",
        "-- V341: old synthetic-F visual suppressor disabled"
    )
    if count < 2 then
        warn("[VOID HUB V341] Expected both legacy F-filter startup calls; found " .. tostring(count))
    end
    _source = changed
end

-- V341: retain ALL V337 functionality, swap only Auto Block with uploaded V26 code.
do
    local insert = [========[-- V341: insert final Auto Block replacement AFTER the historical core patches.
do
    local insert = [======[-- V341: replace old Auto Block after ALL V2 core patches.
do
    local startTag = "-- DEFENSE: AUTO BLOCK V187 - HELD REAL F BLOCK (NO FAKE HP)"
    local endTag = "-- Duplicate Defense Autodecline panel removed in V56."
    local first = string.find(_body, startTag, 1, true)
    local last = first and string.find(_body, endTag, first + #startTag, true)
    local selected = "V187 markers"
    -- V348: Older core revisions sometimes change/remove the V187 heading.
    -- Resolve the one actual Auto Block card instead of aborting the GUI.
    if not first or not last or last <= first or last-first > 90000 then
        first, last = nil, nil
        local cardSig = 'makeFeatureCard(DefensePage, "Auto Block", 448)'
        local cardAt = string.find(_body, cardSig, 1, true)
        if cardAt and not string.find(_body, cardSig, cardAt+#cardSig, true) then
            local genericHead = "-- DEFENSE: AUTO BLOCK"
            local cursor, head = 1, nil
            while true do
                local hit = string.find(_body, genericHead, cursor, true)
                if not hit or hit >= cardAt then break end
                head = hit
                cursor = hit+#genericHead
            end
            if head and cardAt-head < 4000 then
                first = head
            else
                local separator = "-- ====================================================================="
                cursor, head = 1, nil
                while true do
                    local hit = string.find(_body, separator, cursor, true)
                    if not hit or hit >= cardAt then break end
                    head = hit
                    cursor = hit+#separator
                end
                if head and cardAt-head < 4000 then first = head end
            end
            last = string.find(_body, endTag, cardAt+#cardSig, true)
                or string.find(_body,
                    "-- Verify that every requested tool is on the Defense tab.",
                    cardAt+#cardSig, true)
            if not first or not last or last<=cardAt
                or last-cardAt>75000 then
                first, last = nil, nil
            else
                selected = "unique DefenseAutoBlock card"
            end
        end
    end
    local replacement = [=====[-- V341 AUTO BLOCK: V26 remote method, replacing synthetic F.
-- V3 toggle memory: preserve only the user's ON/OFF choices across executions.
-- getgenv() is the primary same-session store; optional JSON file persists across rejoins.
local V3Preferences
local V3PreferencesFile = "VoidHubV3_toggle_settings.json"
do
    local env = _G
    pcall(function()
        if type(getgenv) == "function" then
            local shared = getgenv()
            if type(shared) == "table" then env = shared end
        end
    end)
    if type(env.__VOIDHUB_V3_TOGGLE_STATES) ~= "table" then
        local saved = {}
        if type(readfile) == "function" then
            pcall(function()
                local raw = readfile(V3PreferencesFile)
                if type(raw) == "string" and #raw > 0 then
                    local decoded = game:GetService("HttpService"):JSONDecode(raw)
                    if type(decoded) == "table" then
                        saved.autoBlock = decoded.autoBlock == true
                        saved.godMode = decoded.godMode == true
                    end
                end
            end)
        end
        env.__VOIDHUB_V3_TOGGLE_STATES = saved
    end
    V3Preferences = env.__VOIDHUB_V3_TOGGLE_STATES
end
local function saveV3Preferences()
    if type(writefile) == "function" then
        pcall(function()
            writefile(V3PreferencesFile, game:GetService("HttpService"):JSONEncode({
                autoBlock = V3Preferences.autoBlock == true,
                godMode = V3Preferences.godMode == true,
            }))
        end)
    end
end

-- Uses the same CombatService.RF.y RemoteFunction as uploaded V26.
do
    local RS = game:GetService("ReplicatedStorage")
    local card = makeFeatureCard(DefensePage, "Auto Block", 448)
    card.Name = "DefenseAutoBlock"
    card.Position = UDim2.fromOffset(0, 448)
    card.Size = UDim2.fromOffset(880, 152)

    local enabled = false
    local alive = true
    local loopToken = 0
    local reportedAt = -math.huge

    local toggle = Instance.new("TextButton")
    toggle.Name = "AutoBlockToggle"
    toggle.Position = UDim2.fromOffset(16, 44)
    toggle.Size = UDim2.fromOffset(220, 34)
    toggle.Font = Enum.Font.GothamBold
    toggle.TextSize = 12
    toggle.AutoButtonColor = false
    toggle.Text = "AUTO BLOCK: OFF"
    corner(toggle, 8)
    toggle.Parent = card
    animateToggle(toggle, false)

    local status = Instance.new("TextLabel")
    status.Name = "AutoBlockStatus"
    status.BackgroundTransparency = 1
    status.Position = UDim2.fromOffset(250, 44)
    status.Size = UDim2.fromOffset(607, 66)
    status.Font = Enum.Font.Gotham
    status.TextSize = 12
    status.TextColor3 = Color3.fromRGB(180, 185, 200)
    status.TextWrapped = true
    status.TextXAlignment = Enum.TextXAlignment.Left
    status.TextYAlignment = Enum.TextYAlignment.Center
    status.Text = "V26 CombatService RF.y block. No simulated F or animation suppression."
    status.Parent = card

    local function fireBlock(on)
        local ok, err = pcall(function()
            -- Exact remote and argument from the uploaded V26 Auto Block.
            local remote = RS.Packages.Knit.Services.CombatService.RF.y
            remote:InvokeServer(on and true or false)
        end)
        if not ok and os.clock() - reportedAt > 3 then
            reportedAt = os.clock()
            warn("[VOID HUB V341 Auto Block] Remote call failed: " .. tostring(err))
            status.Text = "Block request failed. Check F9: " .. tostring(err)
        elseif ok then
            status.Text = enabled
                and "V26 remote block active; refreshing once per second."
                or "V26 remote block OFF. Manual F and G remain unchanged."
        end
        return ok
    end

    local function setEnabled(on)
        if not alive then return end
        enabled = on == true
        toggle.Text = enabled and "AUTO BLOCK: ON" or "AUTO BLOCK: OFF"
        animateToggle(toggle, enabled)
        loopToken += 1
        local myToken = loopToken
        if enabled then
            task.spawn(function()
                fireBlock(true)
                while alive and enabled and myToken == loopToken do
                    task.wait(1)
                    if not alive or not enabled or myToken ~= loopToken then break end
                    fireBlock(true)
                end
            end)
        else
            task.spawn(function() fireBlock(false) end)
        end
    end

    -- V3F9: re-arm real block after respawn without changing the remote cadence.
    local respawnBlockConnection = game:GetService("Players").LocalPlayer.CharacterAdded:Connect(function()
        if not alive or not enabled then return end
        local generation = loopToken
        for _, delaySeconds in ipairs({0.25, 0.9}) do
            task.delay(delaySeconds, function()
                if alive and enabled and generation == loopToken then
                    fireBlock(true)
                end
            end)
        end
    end)

    toggle.Activated:Connect(function()
        setEnabled(not enabled)
        V3Preferences.autoBlock = enabled
        saveV3Preferences()
    end)
    -- Restore the previous choice when this V3 GUI is built again.
    if V3Preferences.autoBlock == true then setEnabled(true) end
    Gui.Destroying:Connect(function()
        if respawnBlockConnection then respawnBlockConnection:Disconnect() end
        alive = false
        enabled = false
        loopToken += 1
        pcall(function()
            RS.Packages.Knit.Services.CombatService.RF.y:InvokeServer(false)
        end)
    end)
end

-- V3G15: GOD MODE (Defense) - hit-triggered sky target/return with walking preserved
-- alternation until no fresh damage has been recorded for one second.
-- Client-side movement only; cannot undo server-authoritative damage.
do
    local GM_Player = game:GetService("Players").LocalPlayer
    local GM_Run = game:GetService("RunService")
    local GM_Input = game:GetService("UserInputService")
    local GM_Timeout = 1.0
    -- V3G15: Issue sky hops at the END of Heartbeat, after walking physics.
    -- V3G15 returned during the SAME frame's Heartbeat before the engine
    -- could send the changed position to the network. Keep the sky position
    -- through the replication boundary, then restore before rendering/physics.
    -- Server-side game rules may still reject client-driven movement.
    local GM_MinHopInterval = 0.10
    local GM_HoldSeconds = 0.075 -- leave the teleport active through several simulation/network frames
    local GM_TargetPosition = Vector3.new(1, 400, 0) -- God Mode sky target destination
    -- Target is 1,400,0; game-side movement and server corrections may still apply.
    -- Restore on PreRender/PreSimulation of the following frame, so the
    -- network has an opportunity to see each outward hop.

    -- V3G5: Position this after the entire native Defense panel (including
    -- Anti Void and Death TP). The native page may use fixed offsets, not
    -- LayoutOrder, so respect both layout modes and measured bounds.
    local gmCard = makeFeatureCard(DefensePage, "God Mode", 615)
    gmCard.Name = "DefenseGodMode"
    gmCard.Size = UDim2.fromOffset(880, 158)
    local function gmReflow()
        if not gmCard.Parent then return end
        local layout = DefensePage:FindFirstChildOfClass("UIListLayout")
        if layout then
            local maxOrder = 0
            for _, child in ipairs(DefensePage:GetChildren()) do
                if child ~= gmCard and child:IsA("GuiObject") then
                    maxOrder = math.max(maxOrder, child.LayoutOrder)
                end
            end
            gmCard.LayoutOrder = maxOrder + 10
            if DefensePage:IsA("ScrollingFrame") then
                local required = layout.AbsoluteContentSize.Y + 24
                if DefensePage.CanvasSize.Y.Offset < required then
                    DefensePage.CanvasSize = UDim2.fromOffset(0, required)
                end
            end
        else
            local bottom = 615
            local scrollY = DefensePage:IsA("ScrollingFrame")
                and DefensePage.CanvasPosition.Y or 0
            for _, child in ipairs(DefensePage:GetChildren()) do
                if child ~= gmCard and child:IsA("GuiObject")
                    and child.Size.Y.Offset >= 40
                    and child.Size.Y.Offset <= 350 then
                    local explicitY = child.Position.Y.Offset
                        + child.Position.Y.Scale * DefensePage.AbsoluteSize.Y
                    local topY = explicitY
                    if child.AbsoluteSize.Y > 0 then
                        topY = math.max(topY,
                            child.AbsolutePosition.Y
                            - DefensePage.AbsolutePosition.Y + scrollY)
                    end
                    bottom = math.max(bottom, topY
                        + math.max(child.Size.Y.Offset, child.AbsoluteSize.Y) + 16)
                end
            end
            bottom = math.ceil(bottom)
            if gmCard.Position.Y.Offset ~= bottom then
                gmCard.Position = UDim2.fromOffset(0, bottom)
            end
            if DefensePage:IsA("ScrollingFrame") then
                local required = bottom + gmCard.Size.Y.Offset + 24
                if DefensePage.CanvasSize.Y.Offset < required then
                    DefensePage.CanvasSize = UDim2.fromOffset(0, required)
                end
            end
        end
    end
    -- Re-evaluate after the GUI has measured its children, or if another
    -- native Defense control is inserted later.
    local gmLayoutConnection = DefensePage.ChildAdded:Connect(function(child)
        if child ~= gmCard then task.defer(gmReflow) end
    end)
    gmReflow()
    task.defer(gmReflow)
    task.delay(0.25, gmReflow)

    local gmToggle = Instance.new("TextButton")
    gmToggle.Name = "GodModeToggle"
    gmToggle.Position = UDim2.fromOffset(16, 44)
    gmToggle.Size = UDim2.fromOffset(220, 34)
    gmToggle.Font = Enum.Font.GothamBold
    gmToggle.TextSize = 12
    gmToggle.Text = "GOD MODE: OFF"
    gmToggle.AutoButtonColor = false
    corner(gmToggle, 8)
    gmToggle.Parent = gmCard

    -- V3G27: manual Force can start or stop the cycle independently.
    local gmManualToggle = Instance.new("TextButton")
    gmManualToggle.Name = "GodModeForceToggle"
    gmManualToggle.Position = UDim2.fromOffset(246, 44)
    gmManualToggle.Size = UDim2.fromOffset(220, 34)
    gmManualToggle.Font = Enum.Font.GothamBold
    gmManualToggle.TextSize = 12
    gmManualToggle.Text = "FORCE: OFF"
    gmManualToggle.AutoButtonColor = false
    corner(gmManualToggle, 8)
    gmManualToggle.Parent = gmCard

    local gmStatus = Instance.new("TextLabel")
    gmStatus.Name = "GodModeStatus"
    gmStatus.BackgroundTransparency = 1
    gmStatus.Position = UDim2.fromOffset(16, 88)
    gmStatus.Size = UDim2.fromOffset(838, 57)
    gmStatus.Font = Enum.Font.Gotham
    gmStatus.TextSize = 12
    gmStatus.TextColor3 = Color3.fromRGB(180, 185, 200)
    gmStatus.TextXAlignment = Enum.TextXAlignment.Left
    gmStatus.TextYAlignment = Enum.TextYAlignment.Center
    gmStatus.TextWrapped = true
    gmStatus.Text = "OFF. V3G27: automatic hit trigger + manual Force; camera follows ground."
    gmStatus.Parent = gmCard

    local gmEnabled = V3Preferences.godMode == true
    local gmManualActive = false
    gmToggle.Text = gmEnabled and "GOD MODE: ON" or "GOD MODE: OFF"
    if gmEnabled then
        gmStatus.Text = "READY V3G27. Auto on hit; Force manually runs until OFF."
    end
    local gmAlive = true
    local gmRunning = false
    local gmPhase = "home"
    local gmHome,gmSafe = nil,nil
    local gmLastHit = -math.huge
    local gmLastEnemyStrike = -math.huge
    local gmNextStrikeScan = 0
    local gmLastHopAt = -math.huge
    local gmAwayAt = -math.huge
    local gmViewHome,gmViewFocus = nil,nil
    local gmCameraProxy = nil
    local gmPreviousCameraSubject = nil
    local gmHopCount = 0
    local gmWalkStep = Vector3.zero
    local gmReturnVelocity = Vector3.zero
    local gmReturnAngularVelocity = Vector3.zero
    local gmHits = 0
    local gmCharacter,gmHumanoid,gmRoot = nil,nil,nil
    local gmHealthConnection,gmDeathConnection = nil,nil
    local gmLastHealth = 0

    -- V3G5: Match Settings > GUI color as it changes, just like the
    -- other chrome and the Lock Emote card. Do not use a fixed white toggle.
    local function gmPaintTheme()
        if not gmAlive or not gmCard.Parent then return end
        local main = Gui:FindFirstChild("Main", true)
        local bg = main and main:IsA("GuiObject")
            and main.BackgroundColor3 or Color3.fromRGB(22, 23, 27)
        local light = (bg.R * 0.22 + bg.G * 0.70 + bg.B * 0.08) > 0.48
        local fg = light and Color3.fromRGB(28, 29, 32)
            or Color3.fromRGB(243, 244, 247)
        local accent = Gui:GetAttribute("V188ThemeAccent")
        if typeof(accent) ~= "Color3" then accent = fg end
        local edge = Gui:GetAttribute("V188ThemeEdge")
        if typeof(edge) ~= "Color3" then edge = accent end
        local bright = (accent.R * 0.2126 + accent.G * 0.7152
            + accent.B * 0.0722) > 0.54
        local onAccent = bright and Color3.fromRGB(18, 19, 21)
            or Color3.fromRGB(250, 250, 251)
        gmCard.BackgroundColor3 = bg:Lerp(accent, light and 0.055 or 0.085)
        local border = gmCard:FindFirstChildOfClass("UIStroke")
        if border then border.Color = edge end
        local bar = gmCard:FindFirstChild("ChromeAccentLine")
        if bar and bar:IsA("GuiObject") then
            bar.BackgroundColor3 = accent
        end
        for _, label in ipairs(gmCard:GetChildren()) do
            if label:IsA("TextLabel") and label ~= gmStatus then
                label.TextColor3 = fg
            end
        end
        gmStatus.TextColor3 = light and Color3.fromRGB(72, 74, 79)
            or Color3.fromRGB(176, 178, 185)
        gmToggle.BackgroundColor3 = gmEnabled and accent
            or bg:Lerp(fg, light and 0.12 or 0.19)
        gmToggle.TextColor3 = gmEnabled and onAccent or fg
        gmManualToggle.BackgroundColor3 = gmManualActive and accent
            or bg:Lerp(fg, light and 0.12 or 0.19)
        gmManualToggle.TextColor3 = gmManualActive and onAccent or fg
    end
    local function gmRefreshTheme()
        task.defer(gmPaintTheme)
    end
    local gmThemeConnection = Gui:GetAttributeChangedSignal(
        "V188ThemeAccent"):Connect(gmRefreshTheme)
    local gmEdgeConnection = Gui:GetAttributeChangedSignal(
        "V188ThemeEdge"):Connect(gmRefreshTheme)
    local gmMain = Gui:FindFirstChild("Main", true)
    local gmBackgroundConnection = gmMain
        and gmMain:GetPropertyChangedSignal(
            "BackgroundColor3"):Connect(gmRefreshTheme)
    gmPaintTheme()

    local function gmBelowHome()
        return gmHome and (CFrame.new(GM_TargetPosition) * gmHome.Rotation)
    end

    -- Approximate the walking that would have happened during a sky pulse.
    -- The previous version always returned to a fixed position, making WASD
    -- movement stutter for the entire hold interval.
    local function gmMovementDelta()
        if not gmHumanoid or gmHumanoid.Health <= 0 then return Vector3.zero end
        local elapsed = math.clamp(os.clock() - gmAwayAt, 0, GM_HoldSeconds + 0.03)
        local currentWalk = gmHumanoid.MoveDirection * gmHumanoid.WalkSpeed
        local averageWalk = (gmWalkStep + currentWalk) * 0.5
        return Vector3.new(averageWalk.X, 0, averageWalk.Z) * elapsed
    end

    -- Keep the local camera on a grounded follow target while the
    -- avatar sky-hops. This only affects our view, not replicated motion.
    local function gmReleaseCamera()
        local cam = workspace.CurrentCamera
        if cam and gmCameraProxy and cam.CameraSubject == gmCameraProxy then
            local subject = gmHumanoid and gmHumanoid.Parent and gmHumanoid
                or gmPreviousCameraSubject
            if subject and subject.Parent then
                pcall(function() cam.CameraSubject = subject end)
            end
        end
        gmPreviousCameraSubject = nil
        if gmCameraProxy then
            pcall(function() gmCameraProxy:Destroy() end)
            gmCameraProxy = nil
        end
    end

    local function gmUpdateCameraProxy()
        if not gmRunning or not gmRoot or not gmRoot.Parent then return end
        local cam = workspace.CurrentCamera
        if not cam then return end
        if not gmCameraProxy or not gmCameraProxy.Parent then
            local part = Instance.new("Part")
            part.Name = "VoidHubV3LocalCameraTarget"
            part.Anchored = true
            part.Size = Vector3.new(0.2, 0.2, 0.2)
            part.Transparency = 1
            part.CanCollide = false
            part.CanTouch = false
            part.CanQuery = false
            part.CastShadow = false
            part.Parent = workspace
            gmCameraProxy = part
            gmPreviousCameraSubject = cam.CameraSubject
        end
        local pos = gmRoot.Position
        if gmPhase == "below" and gmHome then
            pos = gmHome.Position + gmMovementDelta()
        end
        gmCameraProxy.CFrame = CFrame.new(pos + Vector3.new(0, 1.65, 0))
        if cam.CameraSubject ~= gmCameraProxy then
            local subject = cam.CameraSubject
            if subject == gmHumanoid or subject == gmPreviousCameraSubject
                or subject == nil then
                pcall(function() cam.CameraSubject = gmCameraProxy end)
            end
        end
    end

    -- Restore after the short post-physics pulse, before camera render.
    -- Keep post-simulation movement and velocity instead of rewinding it.
    local function gmRestoreHome(force)
        if gmPhase ~= "below" then return end
        if not force and os.clock() - gmAwayAt < GM_HoldSeconds then return end
        if gmHome and gmCharacter == GM_Player.Character
            and gmRoot and gmRoot.Parent
            and gmHumanoid and gmHumanoid.Health > 0 then
            pcall(function()
                -- Ground movement was already simulated before the pulse.
                -- Restore the exact post-simulation frame to avoid fighting
                -- the Humanoid motor or double-applying WASD movement.
                gmRoot.CFrame = CFrame.new(gmHome.Position + gmMovementDelta()) * gmHome.Rotation
                gmRoot.AssemblyLinearVelocity = gmReturnVelocity
                gmRoot.AssemblyAngularVelocity = gmReturnAngularVelocity
            end)
        end
        gmPhase = "home"
        gmViewHome,gmViewFocus = nil,nil
    end

    local function gmStop(message)
        gmRestoreHome(true)
        gmRunning = false
        gmManualActive = false
        gmManualToggle.Text = "FORCE: OFF"
        gmReleaseCamera()
        gmPhase = "home"
        gmHome = nil
        gmLastHit = -math.huge
        gmLastEnemyStrike = -math.huge
        gmNextStrikeScan = 0
        gmLastHopAt = -math.huge
        gmHopCount = 0
        gmWalkStep = Vector3.zero
        Gui:SetAttribute("VoidGodModeTeleportActive", false)
        if gmAlive then
            gmStatus.Text = message or (gmEnabled
                and "READY. Waiting for a hit."
                or "OFF. God Mode is disabled.")
        end
    end

    -- Run the outbound hop in Heartbeat, after normal movement and physics.
    -- Restore on the next PreRender/PreSimulation, not in this Heartbeat.
    local function gmHopDown(simDt)
        if not gmRunning or not gmCharacter
            or gmCharacter ~= GM_Player.Character
            or not gmHumanoid or gmHumanoid.Health <= 0
            or not gmRoot or not gmRoot.Parent then
            gmStop("Stopped: character changed or died.")
            return
        end
        if gmPhase == "below" then return end
        local now = os.clock()
        if not gmManualActive and now - math.max(gmLastHit, gmLastEnemyStrike) >= GM_Timeout then
            gmStop("READY. No recent damage or enemy strike; cycle stopped.")
            return
        end
        if now - gmLastHopAt < GM_MinHopInterval then return end
        gmLastHopAt = now
        gmHopCount += 1
        if gmHopCount % 5 == 0 then
            gmStatus.Text = "ACTIVE V3G15 | hits: " .. tostring(gmHits)
                .. " | hops: " .. tostring(gmHopCount)
                .. " | target (1,400,0); walking preserved."
        end
        gmHome = gmRoot.CFrame
        -- Snapshot the character's walking velocity for the time away.
        -- This compensates only movement missed while in the sky, not the
        -- physics step that was already simulated before the hop.
        gmWalkStep = gmHumanoid.MoveDirection * gmHumanoid.WalkSpeed
        gmReturnVelocity = gmRoot.AssemblyLinearVelocity
        gmReturnAngularVelocity = gmRoot.AssemblyAngularVelocity
        -- V3G15: remember the world-space camera BEFORE moving the physical avatar.
        -- A post-camera render correction keeps the viewport at the original scene.
        local activeCamera = workspace.CurrentCamera
        if activeCamera then
            gmViewHome = activeCamera.CFrame
            gmViewFocus = activeCamera.Focus
        else
            gmViewHome,gmViewFocus = nil,nil
        end
        Gui:SetAttribute("VoidGodModeTeleportActive", true)
        if type(AntiTPIntentionalTeleportUntil) == "number" then
            AntiTPIntentionalTeleportUntil = math.max(
                AntiTPIntentionalTeleportUntil, now + 0.35)
        end
        gmPhase = "below"
        gmAwayAt = now
        local ok,err = pcall(function()
            -- Do not zero velocity on every hop; this was contributing to
            -- movement lock when repeated every simulation frame.
            gmRoot.CFrame = gmBelowHome()
            if gmHopCount == 1 then
                local observed = gmRoot.Position
                print("[VOID HUB V3G15] First local sky hop: "..tostring(observed)
                    .." | desired: "..tostring(GM_TargetPosition))
                gmStatus.Text = "HIT DETECTED / TP ISSUED. Local: "
                    ..tostring(observed).." | desired: (1,400,0)."
            end
        end)
        if not ok then
            gmStop("God Mode TP failed: "..tostring(err))
        end
    end

    -- The HP-loss detector matches Anti Farm's confirmed-hit trigger.
    -- A second close-range animation detector handles likely blocked hits.
    local function gmRegisterHit(reason)
        if not gmAlive or not gmEnabled or not gmHumanoid
            or gmHumanoid.Health <= 0 or not gmRoot or not gmRoot.Parent
            or gmCharacter ~= GM_Player.Character then return end
        local now = os.clock()
        if now - gmLastHit < 0.008 then
            gmLastHit = now
            return
        end
        gmLastHit = now
        gmHits += 1
        if not gmRunning then
            gmHome = gmRoot.CFrame
            gmRunning = true
            gmPhase = "home"
            Gui:SetAttribute("VoidGodModeTeleportActive", true)
        end
        if gmRunning then
            -- Let the next Heartbeat finish a normal physics/walking step
            -- before the first hop; a mid-animation TP interrupted inputs.
            gmStatus.Text = "ACTIVE V3G15: (1,400,0) / " .. tostring(gmHopCount) .. " hops. "
                .. tostring(reason or "hit") .. " ("
                .. tostring(gmHits) .. "); stops 1s after last hit."
        end
    end

    local function gmAttach(character)
        if gmHealthConnection then gmHealthConnection:Disconnect() end
        if gmDeathConnection then gmDeathConnection:Disconnect() end
        gmStop(gmEnabled and "READY. Waiting for damage." or "OFF. God Mode is disabled.")
        gmCharacter = character
        gmHumanoid = character:FindFirstChildOfClass("Humanoid")
            or character:WaitForChild("Humanoid", 5)
        gmRoot = character:FindFirstChild("HumanoidRootPart")
            or character:WaitForChild("HumanoidRootPart", 5)
        gmSafe = gmRoot and gmRoot.CFrame or nil
        gmLastHealth = gmHumanoid and gmHumanoid.Health or 0
        if not gmHumanoid then return end
        gmHealthConnection = gmHumanoid.HealthChanged:Connect(function(health)
            local damaged = health < gmLastHealth - 0.001
            gmLastHealth = health
            if damaged and health > 0 then gmRegisterHit("HP hit") end
        end)
        gmDeathConnection = gmHumanoid.Died:Connect(function()
            gmStop("Stopped: server registered your death. No invulnerability.")
        end)
    end

    -- V3G15: Enemy swing evidence may CONTINUE an already damage-confirmed
    -- defensive cycle, never start it. Own punches, Block F and G are ignored.
    -- Swing animation names vary by game; this is only a best-effort fallback.
    local gmAttackWords = {
        "attack", "punch", "jab", "hook", "kick", "strike", "swing",
        "uppercut", "melee", "combo", "barrage", "slash", "smash",
        "m1", "m2", "finisher", "brawl"
    }
    local function gmLooksLikeAttack(track)
        if not track or not track.IsPlaying then return false end
        local name = string.lower(tostring(track.Name or ""))
        for _,passive in ipairs({"idle","walk","run","dance","emote",
            "block","parry","hold","equip","stance"}) do
            if string.find(name, passive, 1, true) then return false end
        end
        for _,word in ipairs(gmAttackWords) do
            if string.find(name, word, 1, true) then return true end
        end
        local priority = track.Priority
        local action = priority == Enum.AnimationPriority.Action
            or priority == Enum.AnimationPriority.Action2
            or priority == Enum.AnimationPriority.Action3
            or priority == Enum.AnimationPriority.Action4
        return name == "animation" and action and not track.Looped
            and track.Length > 0.12 and track.Length <= 1.8
    end
    local function gmScanEnemyStrikes(now)
        if not gmRunning or not gmRoot or now < gmNextStrikeScan then return end
        gmNextStrikeScan = now + 0.09
        local here = (gmPhase == "below" and gmHome and gmHome.Position)
            or gmRoot.Position
        for _,other in ipairs(game:GetService("Players"):GetPlayers()) do
            if other ~= GM_Player and other.Character then
                local c = other.Character
                local r = c:FindFirstChild("HumanoidRootPart")
                if r and (r.Position - here).Magnitude <= 14 then
                    local h = c:FindFirstChildOfClass("Humanoid")
                    if h and h.Health > 0 then
                        local anim = h:FindFirstChildOfClass("Animator")
                        if anim then
                            local ok,tracks = pcall(function()
                                return anim:GetPlayingAnimationTracks()
                            end)
                            if ok and tracks then
                                for _,track in ipairs(tracks) do
                                    if gmLooksLikeAttack(track) then
                                        gmLastEnemyStrike = now
                                        return
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    -- V3G15: Only real HP loss STARTS God Mode; opponent swings may extend it.
    -- Enemy proximity / animations cannot prove an incoming hit and falsely
    -- fired when we punched, blocked, or used G. Blocking that prevents damage
    -- won't start the hop (no reliable confirmed hit signal in that case).

    local gmCharacterConnection = GM_Player.CharacterAdded:Connect(function(character)
        if gmAlive then task.defer(gmAttach, character) end
    end)
    if GM_Player.Character then task.defer(gmAttach, GM_Player.Character) end

    -- V3G15: outbound teleport must be the LAST action in Heartbeat.
    -- Restoring in that very Heartbeat used to cancel the network update.
    -- The guards run at the next rendering/physics boundary, allowing
    -- normal walking to resume on the ground.
    local gmPreSimulationConnection = GM_Run.PreSimulation:Connect(function()
        if gmPhase == "below" then gmRestoreHome() end
    end)
    local gmPostSimulationConnection = GM_Run.PostSimulation:Connect(function()
        if gmPhase == "below" then gmRestoreHome() end
    end)
    print("[VOID HUB V3G27] God Mode manual Force + grounded local camera installed")
    local gmHeartbeatConnection = GM_Run.Heartbeat:Connect(function(deltaTime)
        if gmPhase == "below" then gmRestoreHome() end
        if not gmAlive or not gmEnabled then return end
        local now = os.clock()
        -- Catch missed HealthChanged updates without treating our own attacks as hits.
        if gmHumanoid and gmCharacter == GM_Player.Character then
            local health = gmHumanoid.Health
            if health < gmLastHealth - 0.001 and health > 0 then
                gmRegisterHit("HP poll")
            end
            gmLastHealth = health
        end
        if gmRunning then
            gmScanEnemyStrikes(now)
            if not gmManualActive and now - math.max(gmLastHit, gmLastEnemyStrike) >= GM_Timeout then
                gmStop("READY. No recent damage or enemy strike for 1 second.")
                return
            end
            -- Move only after the previous frame's restoration and
            -- after this frame's simulation. Nothing restores us
            -- again in this Heartbeat.
            gmHopDown(deltaTime)
        elseif gmRoot and gmRoot.Parent and gmHumanoid
            and gmHumanoid.Health > 0 then
            gmSafe = gmRoot.CFrame
        end
    end)
    local gmPreRenderConnection = GM_Run.PreRender:Connect(function()
        if gmPhase == "below" then gmRestoreHome() end
    end)
    -- V3G28: While CameraSubject tracks a local proxy instead of the
    -- real Humanoid, default Shift Lock may not rotate the avatar.
    -- Align ONLY yaw with the live camera when mouse is center-locked.
    -- No translation, AutoRotate changes or movement-input overrides.
    local function gmSyncShiftLockFacing()
        if not gmAlive or not gmEnabled or not gmRunning
            or not gmHumanoid or gmHumanoid.Health <= 0
            or not gmRoot or not gmRoot.Parent
            or GM_Input.MouseBehavior ~= Enum.MouseBehavior.LockCenter then
            return
        end
        local camera = workspace.CurrentCamera
        if not camera then return end
        local look = camera.CFrame.LookVector
        local horizontal = Vector3.new(look.X, 0, look.Z)
        if horizontal.Magnitude < 0.01 then return end
        local direction = horizontal.Unit
        local rotation = CFrame.lookAt(Vector3.zero, direction).Rotation

        -- The sky-return code otherwise reapplies a stale heading.
        if gmPhase == "below" and gmHome then
            gmHome = CFrame.new(gmHome.Position) * rotation
        end
        local current = gmRoot.CFrame.LookVector
        local flat = Vector3.new(current.X, 0, current.Z)
        if flat.Magnitude > 0.01
            and flat.Unit:Dot(direction) > 0.9999 then return end
        -- Preserve current position and velocity; change facing only.
        gmRoot.CFrame = CFrame.new(gmRoot.Position) * rotation
    end

    -- V3G27: update local grounded follow target before Roblox camera.
    local gmCameraStepName = "VoidHubV3G27Camera_" .. tostring(Gui)
    GM_Run:BindToRenderStep(gmCameraStepName,
        Enum.RenderPriority.Camera.Value - 1, function()
            if gmAlive and gmEnabled and gmRunning then
                gmUpdateCameraProxy()
            end
        end)
    local gmShiftLockStepName = "VoidHubV3G28ShiftLock_" .. tostring(Gui)
    GM_Run:BindToRenderStep(gmShiftLockStepName,
        Enum.RenderPriority.Camera.Value + 1, gmSyncShiftLockFacing)

    gmManualToggle.Activated:Connect(function()
        if not gmAlive then return end
        if gmManualActive then
            gmStop("READY. Force OFF; auto mode waits for incoming damage.")
        else
            if not gmEnabled then
                gmEnabled = true
                V3Preferences.godMode = true
                saveV3Preferences()
                gmToggle.Text = "GOD MODE: ON"
            end
            if not gmRoot or not gmRoot.Parent
                or not gmHumanoid or gmHumanoid.Health <= 0 then
                gmStatus.Text = "FORCE unavailable: character is not ready."
                return
            end
            gmManualActive = true
            gmManualToggle.Text = "FORCE: ON"
            gmRunning = true
            gmPhase = "home"
            gmHome = gmRoot.CFrame
            gmLastHopAt = -math.huge
            gmLastHit = os.clock()
            Gui:SetAttribute("VoidGodModeTeleportActive", true)
            gmStatus.Text = "FORCE ON. Runs continuously until FORCE OFF."
            gmUpdateCameraProxy()
        end
        gmPaintTheme()
    end)

    gmToggle.Activated:Connect(function()
        if not gmAlive then return end
        gmEnabled = not gmEnabled
        V3Preferences.godMode = gmEnabled
        saveV3Preferences()
        gmToggle.Text = gmEnabled and "GOD MODE: ON" or "GOD MODE: OFF"
        gmPaintTheme()
        if gmEnabled then
            if gmRoot and gmRoot.Parent then gmSafe = gmRoot.CFrame end
            gmStatus.Text = "READY V3G27. Auto on hit; Force manually runs until OFF."
        else
            gmStop("OFF. God Mode is disabled.")
        end
        gmPaintTheme()
    end)

    Gui.Destroying:Connect(function()
        gmEnabled = false
        gmStop("OFF.")
        gmAlive = false
        if gmHealthConnection then gmHealthConnection:Disconnect() end
        if gmDeathConnection then gmDeathConnection:Disconnect() end
        if gmPreSimulationConnection then gmPreSimulationConnection:Disconnect() end
        if gmPostSimulationConnection then gmPostSimulationConnection:Disconnect() end
        if gmHeartbeatConnection then gmHeartbeatConnection:Disconnect() end
        if gmPreRenderConnection then gmPreRenderConnection:Disconnect() end
        pcall(function() GM_Run:UnbindFromRenderStep(gmCameraStepName) end)
        pcall(function() GM_Run:UnbindFromRenderStep(gmShiftLockStepName) end)
        if gmCharacterConnection then gmCharacterConnection:Disconnect() end
        if gmLayoutConnection then gmLayoutConnection:Disconnect() end
        if gmThemeConnection then gmThemeConnection:Disconnect() end
        if gmEdgeConnection then gmEdgeConnection:Disconnect() end
        if gmBackgroundConnection then gmBackgroundConnection:Disconnect() end
    end)
end
]=====]
    if first and last and last>first then
        local candidate = string.sub(_body,1,first-1)
            .. replacement .. string.sub(_body,last)
        local compiled, why = loadstring(candidate)
        if type(compiled) == "function" then
            _body = candidate
            print("[VOID HUB V348] V26 Auto Block installed using "..selected)
        else
            warn("[VOID HUB V348] Auto Block replacement rejected; original retained: "
                ..tostring(why))
        end
    else
        -- Never crash Anti Farm / movement / GUI because an optional
        -- module's source markers changed. Keep its original code intact.
        warn("[VOID HUB V348] Auto Block header/card not safely identifiable; "
            .."original module retained without partial replacement")
    end
end
]======]
    -- V341: V186 replaced the direct loadstring compiler with a cached compiler.
    -- Anchor to that real, expanded compiler block instead of the old string,
    -- which appears repeatedly inside patch templates.
    local needle = "local _compiled, _compileErr\nif type(_v2CoreCache)==\"table\"\n    and type(_v2CoreCache.compiledCore)==\"function\""
    local at = string.find(_source,needle,1,true)
    if not at or string.find(_source,needle,at+#needle,true) then
        error("[VOID HUB V341] Cached core compiler boundary missing or ambiguous")
    end
    _source = string.sub(_source,1,at-1) .. insert .. "\n" .. string.sub(_source,at)
end
]========]
    local needle = "local _fn,_err\nif type(_cacheEntry)"
    local at = string.find(_source,needle,1,true)
    if not at or string.find(_source,needle,at+1,true) then
        error("[VOID HUB V341] Outer compiler anchor missing or ambiguous")
    end
    _source = string.sub(_source,1,at-1) .. insert .. "\n" .. string.sub(_source,at)
end


-- V341: ANTI FARM INSTA override only. Keep Gymban's 400 height intact.
-- V213 installs the private Counter TP -> INSTA gateway; V247 adds the
-- target protection check. Both templates must use the same sky height.
do
    local old="return tryBringSequence(target,true,400,nil,true)"
    local replacement="return tryBringSequence(target,true,-10000000,nil,true)"
    local changes, cursor=0, 1
    while true do
        local a,b=string.find(_source,old,cursor,true)
        if not a then break end
        _source=string.sub(_source,1,a-1)..replacement..string.sub(_source,b+1)
        changes+=1
        cursor=a+#replacement
    end
    if changes~=3 then
        error("[VOID HUB V341] Counter INSTA templates expected 3, found "
            ..tostring(changes).."; refusing partial update")
    end
    local labelOld=" (1,400,0); server result unverified."
    local labelNew=" (1,-10000000,0); server result unverified."
    local at=string.find(_source,labelOld,1,true)
    if at and not string.find(_source,labelOld,at+#labelOld,true) then
        _source=string.sub(_source,1,at-1)..labelNew
            ..string.sub(_source,at+#labelOld)
    else
        warn("[VOID HUB V341] Counter status text unavailable; teleport setting applied")
    end
    print("[VOID HUB V341] Anti Farm INSTA Y = -10000000; Gymban 400 unchanged")
end


-- V344: stabilize Anti Farm return and reject ambiguous whitelist attribution.
do
    local needle="local _fn,_err\nif type(_cacheEntry)"
    local at=string.find(_source,needle,1,true)
    if not at or string.find(_source,needle,at+#needle,true) then
        error("[VOID HUB V344] Outer-builder compiler anchor missing/ambiguous")
    end
    local patch=[========[-- V344: stage final Anti Farm return fix after V341 and all legacy core edits.
do
    local needle="local _compiled, _compileErr\nif type(_v2CoreCache)==\"table\"\n    and type(_v2CoreCache.compiledCore)==\"function\""
    local at=string.find(_source,needle,1,true)
    if not at or string.find(_source,needle,at+#needle,true) then
        error("[VOID HUB V344] Final body compiler anchor missing/ambiguous")
    end
    local patch=[======[
-- V344: final-body Anti Farm return and whitelist attribution safety.
do
    local function replaceUnique(old, new, label)
        local a,b=string.find(_body,old,1,true)
        if not a or string.find(_body,old,b+1,true) then
            warn("[VOID HUB V353] "..label.." differs; keeping the existing implementation")
            return false
        end
        _body=string.sub(_body,1,a-1)..new..string.sub(_body,b+1)
        return true
    end
    -- V353: identify the real return watcher before the persistent V193 observer.
    -- Older updates can change its parameter list, spacing, or indentation.
    local returnEnd="    -- V193: ONE persistent GYMBAN Heartbeat observer."
    local last=string.find(_body,returnEnd,1,true)
    if last and string.find(_body,returnEnd,last+#returnEnd,true) then last=nil end
    local first,signatureEnd=nil,nil
    if last then
        local cursor=1
        while true do
            local a,b=string.find(_body,
                "local%s+function%s+startBringReturnHold%s*%b()",cursor)
            if not a or a>=last then break end
            if last-a<=25000 then first,signatureEnd=a,b end
            cursor=b+1
        end
    end
    if first and signatureEnd and last then
        local signature=string.sub(_body,first,signatureEnd)
        if not string.find(signature,"counterMode",1,true) then
            local modified,count=string.gsub(signature,
                "%)(%s*)$",", counterMode)%1",1)
            if count==1 then
                _body=string.sub(_body,1,first-1)..modified
                    ..string.sub(_body,signatureEnd+1)
                last=last+#modified-#signature
            end
        end
        local part=string.sub(_body,first,last-1)
    -- Other legitimate stop calls can exist in this function; do not
    -- use them as a unique insertion anchor. Insert after its signature.
    local lineEnd=string.find(part,"\n",1,true)
    if not lineEnd then
        error("[VOID HUB V344] Return watcher signature has no body")
    end
    local branch=[====[
        -- V344 Anti Farm only: one controlled Heartbeat recovery per hit.
        -- Manual INSTA and Gymban retain their existing return behavior.
        if counterMode then
            stopBringReturnHold()
            if not savedCFrame or not ownCharacter
                or ownCharacter ~= Player.Character then return end
            local generation = bringReturnGeneration
            local started=os.clock()
            local previous=savedCFrame.Position
            local previousAt=started
            local corrections=0
            local easingFrom=nil
            local easingAt=0
            local completedAt=nil
            -- V3G16: let the return destination follow active WASD movement.
            local walkOffset=Vector3.zero
            local lastWalkSampleAt=started
            local function monitor()
                local now=os.clock()
                if generation~=bringReturnGeneration then return end
                if now-started>4.75 or not Gui.Parent or shuttingDown
                    or Player.Character~=ownCharacter or DeathTPIsEscaping
                    or Gui:GetAttribute("VoidGodModeTeleportActive")==true
                    or isManualGrabWindow()
                    or Gui:GetAttribute("AntiGrabRecovering")==true
                    or (SharedTeleportOwner~=nil
                        and SharedTeleportOwner~="Bring") then
                    stopBringReturnHold()
                    return
                end
                local root=ownCharacter:FindFirstChild("HumanoidRootPart")
                local hum=ownCharacter:FindFirstChildOfClass("Humanoid")
                if not root or not hum or hum.Health<=0 then
                    stopBringReturnHold()
                    return
                end
                if root.Anchored or hum.Sit or hum.PlatformStand then
                    previous=root.Position
                    previousAt=now
                    return
                end
                local pos=root.Position
                local dt=math.max(0,now-previousAt)
                local walking=hum.MoveDirection.Magnitude>0.03
                local walkDt=math.clamp(now-lastWalkSampleAt,0,0.10)
                if walking then
                    local d=hum.MoveDirection
                    walkOffset+=Vector3.new(d.X,0,d.Z)*hum.WalkSpeed*walkDt
                end
                lastWalkSampleAt=now
                local returnPosition=savedCFrame.Position+walkOffset
                local distance=(pos-returnPosition).Magnitude
                local step=(pos-previous).Magnitude
                local movement=pages["Movement"]
                local tpCard=movement and movement:FindFirstChild("TP Walk")
                local tpToggle=tpCard and tpCard:FindFirstChild("TPWalkToggle")
                local extra=tpToggle and tpToggle.Text=="TP WALK: ON"
                    and hum.MoveDirection.Magnitude>0.03 and 500 or 0
                local threshold=math.max(30,(math.max(16,hum.WalkSpeed)+extra)*dt+18)
                local suspicious=dt<0.35 and distance>=35 and step>=threshold
                local classroom=(savedCFrame.Position-EVENT_CFRAME.Position).Magnitude>80
                    and (pos-EVENT_CFRAME.Position).Magnitude<70
                local void=(savedCFrame.Position.Y-pos.Y)>65
                    or (pos.Y<workspace.FallenPartsDestroyHeight+65
                        and savedCFrame.Position.Y>workspace.FallenPartsDestroyHeight+100)
                local abrupt=suspicious and (classroom or void
                    or distance>=90)
                -- Catch delayed server snaps even if displacement spans frames.
                -- Ignore intentional TP Walk movement; manual teleport owners
                -- are already excluded above.
                local delayedSnap=distance>=45 and (classroom or void or distance>=200)
                    and extra==0 and now-started>=0.08
                if corrections<5 and not easingFrom and (abrupt or delayedSnap) then
                    corrections+=1
                    print("[VOID HUB V3F9] Anti Farm return correction "
                        .. tostring(corrections) .. "; distance="
                        .. string.format("%.1f",distance) .. " studs")
                    completedAt=nil
                    AntiTPIntentionalTeleportUntil=math.max(
                        AntiTPIntentionalTeleportUntil,now+0.30)
                    if distance>110 or walking then
                        -- A huge void trip cannot safely be tweened through
                        -- millions of studs. Restore once, not every frame.
                        root.CFrame=CFrame.new(returnPosition)*root.CFrame.Rotation
                        -- Do not kill running velocity on an Anti Farm return.
                        if walking then
                            local d=hum.MoveDirection
                            local v=root.AssemblyLinearVelocity
                            root.AssemblyLinearVelocity=Vector3.new(
                                d.X*hum.WalkSpeed,v.Y,d.Z*hum.WalkSpeed)
                        end
                        completedAt=now
                        bringReturnCorrections+=1
                    else
                        easingFrom=root.CFrame
                        easingAt=now
                    end
                end
                -- A newly pressed movement key cancels the slow easing lock.
                if easingFrom and walking then
                    root.CFrame=CFrame.new(returnPosition)*root.CFrame.Rotation
                    easingFrom=nil
                    completedAt=now
                end
                if easingFrom then
                    local t=math.clamp((now-easingAt)/0.18,0,1)
                    local eased=t*t*(3-2*t)
                    local p=easingFrom.Position:Lerp(returnPosition,eased)
                    root.CFrame=CFrame.new(p)*root.CFrame.Rotation
                    if t>=1 then
                        easingFrom=nil
                        completedAt=now
                        -- Keep movement velocity instead of setting it to zero.
                        bringReturnCorrections+=1
                    end
                end
                -- Continue watching after the first correction for late server snaps.
                if completedAt and now-completedAt>=0.65
                    and now-started>=3.5 then
                    stopBringReturnHold()
                    return
                end
                previous=root.Position
                previousAt=now
            end
            bringReturnConnection=RunService.Heartbeat:Connect(monitor)
            monitor() -- recover on the same tick if already displaced
            return
        end
]====]
    part=string.sub(part,1,lineEnd)..branch.."\n"..string.sub(part,lineEnd+1)
    _body=string.sub(_body,1,first-1)..part..string.sub(_body,last)
    else
        warn("[VOID HUB V353] Watcher section changed; preserving current return monitor")
    end

    -- V3F9: a real tiny health loss can qualify as first damage;
    -- a completely blocked hit still has no damage attribution.
    replaceUnique(
        "            local actualDamage = (damage or 0) > 0.01",
        "            local actualDamage = (damage or 0) > 0.001",
        "small confirmed HP-loss classification")

    replaceUnique(
        "startBringReturnHold(savedCFrame, Player.Character, 1.45, true)",
        "startBringReturnHold(savedCFrame, Player.Character, counterMode and 1.15 or 1.45, true, counterMode)",
        "Anti Farm return call")

    -- A whitelist player being in attack range at the moment of HP loss
    -- is not attribution. Require an explicit damage tag, or unique recent
    -- attack evidence belonging to the same player and no competing attacker.
    replaceUnique(
        "            if target and inPlayerList(State.Whitelist,target) then\n                if not actualDamage or not nearby(target,root) then return end",
        [====[
            if target and inPlayerList(State.Whitelist,target) then
                if not actualDamage or not nearby(target,root) then return end
                if reason~="attacker tag" then
                    local identified=0
                    for _,other in ipairs(Players:GetPlayers()) do
                        if other~=Player and nearby(other,root) then
                            local fresh=false
                            for _,e in ipairs(recentV5Fists[other] or {}) do
                                if e.character==other.Character
                                    and now-e.at>=-0.10
                                    and now-e.at<=0.95 then
                                    fresh=true
                                    break
                                end
                            end
                            if not fresh then
                                for _,e in ipairs(recentUnknownAnimations[other] or {}) do
                                    local name=tostring(e.name or ""):lower()
                                    local attack=name:find("punch",1,true)
                                        or name:find("jab",1,true)
                                        or name:find("swing",1,true)
                                        or name:find("slash",1,true)
                                        or name:find("attack",1,true)
                                        or name:find("kick",1,true)
                                        or name:find("strike",1,true)
                                        or name:find("combo",1,true)
                                        or name:find("melee",1,true)
                                        or name:find("barrage",1,true)
                                        or name:find("hook",1,true)
                                        or name:find("uppercut",1,true)
                                        or name:find("roundhouse",1,true)
                                        or name:find("elbow",1,true)
                                        or name:find("knee",1,true)
                                        or name:find("stomp",1,true)
                                        or name:find("smash",1,true)
                                        or name:find("slam",1,true)
                                        or name:find("lunge",1,true)
                                        or name:find("finisher",1,true)
                                        or name:find("sweep",1,true)
                                        or name:find("pummel",1,true)
                                        or name:find("m1",1,true)
                                        or name:find("m2",1,true)
                                        or name:find("lightattack",1,true)
                                        or name:find("heavyattack",1,true)
                                        or name:find("groundpound",1,true)
                                        or name:find("thrust",1,true)
                                        or name:find("blade",1,true)
                                        or name:find("brawl",1,true)
                                    local passive=name:find("idle",1,true)
                                        or name:find("walk",1,true)
                                        or name:find("run",1,true)
                                        or name:find("emote",1,true)
                                        or name:find("dance",1,true)
                                        or name:find("block",1,true)
                                        or name:find("parry",1,true)
                                    local known=e.id==V5_FIST_ID
                                        or V7_STYLE_CANDIDATES[e.id]~=nil
                                    if e.character==other.Character
                                        and now-e.at>=-0.10
                                        and now-e.at<=0.95
                                        and (known or (attack and not passive)) then
                                        fresh=true
                                        break
                                    end
                                end
                            end
                            if fresh then
                                if other~=target then return end
                                identified+=1
                            end
                        end
                    end
                    if identified~=1 then return end
                end]====],
        "whitelist hit attribution")

    -- V348: V207's optional tracking counters are not always installed.
    -- Patch the actual HealthChanged -> hit("Damage", ...) condition instead
    -- of assuming an exact counter layout. Keep whitelist attribution intact.
    do
        local original="if damage > 0.01 then"
        local threshold="if damage > 0.001 then"
        local found={}
        local cursor=1
        while true do
            local at=string.find(_body,original,cursor,true)
            if not at then break end
            -- Only consider the real Damage-event branch, not other modules.
            local context=string.sub(_body,at,math.min(#_body,at+260))
            if string.find(context,'hit("Damage",',1,true) then
                found[#found+1]=at
            end
            cursor=at+#original
        end
        if #found==1 then
            local at=found[1]
            _body=string.sub(_body,1,at-1)..threshold
                ..string.sub(_body,at+#original)
            print("[VOID HUB V348] 0.001 HP Damage trigger ready")
        elseif string.find(_body,threshold,1,true) then
            print("[VOID HUB V348] Damage threshold already installed")
        else
            -- The legacy >0.01 HP Damage trigger already catches 0.1/0.5.
            -- Do not crash the entire hub when an earlier optional patch
            -- changed, failed, or removed the instrumentation.
            warn("[VOID HUB V348] Damage trigger layout differs; retaining existing HP listener")
        end
    end

    print("[VOID HUB V344] Anti Farm Heartbeat return + whitelist attribution guard installed")
end
]======]
    _source=string.sub(_source,1,at-1)..patch.."\n"..string.sub(_source,at)
end
]========]
    _source=string.sub(_source,1,at-1)..patch.."\n"..string.sub(_source,at)
end


-- V353: Grant Jemyynew0 SCRIPT ACCESS at the actual V184 whitelist
-- replacement literal. Do not search for the old compiler signature:
-- it appears repeatedly inside historical installer strings.
do
    local anchor="local SCRIPT_ACCESS_WHITELIST = {]======])"
    local updated="local SCRIPT_ACCESS_WHITELIST = {\n    [\"jemyynew0\"] = true,\n]======])"
    local at,last=string.find(_source,anchor,1,true)
    if not at or string.find(_source,anchor,last+1,true) then
        error("[VOID HUB V353] Unique script access injection point missing")
    end
    _source=string.sub(_source,1,at-1)..updated..string.sub(_source,last+1)
    print("[VOID HUB V353] SCRIPT ACCESS: Jemyynew0 installed")
end


-- V353: Anti Grab first-attempt / repeated-grab fast physical-joint release.
-- Install AFTER V313 and V344, inside the final decoded GUI, not the obfuscated payload.
do
    local anchor="local _fn,_err\nif type(_cacheEntry)==\"table\""
    local at=string.find(_source,anchor,1,true)
    if at and not string.find(_source,anchor,at+#anchor,true) then
        local installer=[=========[
do
    local marker="local _compiled, _compileErr = loadstring(_body)"
    local at=string.find(_source,marker,1,true)
    if at and not string.find(_source,marker,at+#marker,true) then
        local patch=[=======[
-- V353: detect a real incoming grab joint on EVERY heartbeat, including the
-- first contact. Do not confuse outgoing Counter TP / manual G with a grab.
do
    local first="    -- Anti Grab V181:"
    local last="-- DEFENSE: ANTI TP"
    local a=string.find(_body,first,1,true)
    local b=a and string.find(_body,last,a+#first,true)
    if not a or not b or string.find(_body,first,a+#first,true) then
        warn("[VOID HUB V353] Anti Grab section unavailable; previous version retained")
    else
        local segment=string.sub(_body,a,b-1)
        local old=[===[    bindGlobal(RunService.Heartbeat, function(dt)
        enforceReturnLock()
        if not alive or not enabled then return end]===]
        local new=[===[    -- A fresh incoming weld can replicate BEFORE CarryStarted or PlatformStand.
    -- Keep this watcher active on the first attempt and every subsequent grab.
    -- V3G26: check real physical grab links while moving or jumping.
    local v357LastConnectionScan=-math.huge
    local function v357ConnectedCarrier(c,r)
        local function fromPart(part)
            if not part or not part:IsA("BasePart") or part:IsDescendantOf(c) then return nil end
            local model=part:FindFirstAncestorOfClass("Model")
            local other=model and Players:GetPlayerFromCharacter(model)
            if other and other~=Player and other.Parent==Players then return other end
        end
        local function scan(part)
            local ok,parts=pcall(function() return part:GetConnectedParts(true) end)
            if not ok or type(parts)~="table" then return nil end
            for _,otherPart in ipairs(parts) do
                local other=fromPart(otherPart)
                if other then return other end
            end
        end
        local carrier=scan(r)
        if carrier then return carrier end
        for _,part in ipairs(c:GetChildren()) do
            if part:IsA("BasePart") and part~=r then
                carrier=scan(part)
                if carrier then return carrier end
            end
        end
        return nil
    end
    local v353LastReleaseAt=-math.huge
    bindGlobal(RunService.Heartbeat, function(dt)
        enforceReturnLock()
        if not alive or not enabled then return end
        do
            local c,h,r=getParts()
            if c and c==currentCharacter and h and r
                and not DeathTPIsEscaping
                and not isOwnOutgoingBringWindow() then
                local carrier=linkedIncomingCarrier(r)
                if not carrier then
                    local scanNow=os.clock()
                    if scanNow-v357LastConnectionScan>=0.035 then
                        v357LastConnectionScan=scanNow
                        carrier=v357ConnectedCarrier(c,r)
                    end
                end
                if carrier and carrier~=Player and carrier.Parent==Players then
                    local now=os.clock()
                    local outbound=tonumber(Gui:GetAttribute("CounterTPOutgoingTargetUserId"))
                    local manualUntil=tonumber(Gui:GetAttribute(
                        "ManualGOutboundUntil_"..tostring(carrier.UserId))) or -math.huge
                    if outbound~=carrier.UserId and now>=manualUntil then
                        lastIncomingCarryAt=now
                        movingCarryEvidenceUntil=now+0.65
                        -- Immediately release a real physical lock on this
                        -- Heartbeat, without waiting for the remote throttle.
                        local state=h:GetState()
                        if h.PlatformStand or h.Sit or r.Anchored
                            or state==Enum.HumanoidStateType.Physics
                            or state==Enum.HumanoidStateType.Ragdoll then
                            pcall(function() releaseMovement(h,r) end)
                        end
                        if now-v353LastReleaseAt>=0.05 then
                            v353LastReleaseAt=now
                            -- Verified actual incoming carrier: not a nearby player/hit.
                            Gui:SetAttribute("AntiGrabVerifiedCarrierUserId",carrier.UserId)
                            Gui:SetAttribute("AntiGrabVerifiedHoldUntil",now+0.55)
                            pcall(function() releaseMovement(h,r) end)
                            if not isOwnCounterTPWindow() then
                                -- Avoid cancelling our own outgoing remote exchange.
                                pcall(function() cancelIncomingGrab(true) end)
                            end
                        end
                    end
                end
            end
        end]===]
        local x,y=string.find(segment,old,1,true)
        local valid=x~=nil and string.find(segment,old,(y or 0)+1,true)==nil
        if valid then
            segment=string.sub(segment,1,x-1)..new..string.sub(segment,y+1)
            local needle="if now - lastProactiveCarryReleaseAt >= 0.06 then"
            local v,w=string.find(segment,needle,1,true)
            if v and not string.find(segment,needle,w+1,true) then
                segment=string.sub(segment,1,v-1)
                    .."if now - lastProactiveCarryReleaseAt >= 0.035 then"
                    ..string.sub(segment,w+1)
            end
            local candidate=string.sub(_body,1,a-1)..segment..string.sub(_body,b)
            local fn,why=loadstring(candidate)
            if type(fn)=="function" then
                _body=candidate
                print("[VOID HUB V353] Anti Grab fast first-contact + continuous joint defense installed")
            else
                warn("[VOID HUB V353] Compile check rejected patch: "..tostring(why))
            end
        else
            warn("[VOID HUB V353] Heartbeat signature not unique; V353 protection retained")
        end
    end
end
]=======]
        _source=string.sub(_source,1,at-1)..patch..string.sub(_source,at)
        print("[VOID HUB V353] Final-body Anti Grab patch staged")
    else
        warn("[VOID HUB V353] Final-body compiler boundary missing")
    end
end
]=========]
        _source=string.sub(_source,1,at-1)..installer..string.sub(_source,at)
        print("[VOID HUB V353] Anti Grab fast-watch installer staged")
    else
        warn("[VOID HUB V353] Intermediate builder compiler boundary missing")
    end
end

-- V356: bounded GUI-triggered Freeze four-request burst; retain all V355 modules.
do
    local mark='local _fn,_err\nif type(_cacheEntry)=="table"'
    local at=string.find(_source,mark,1,true)
    if at and not string.find(_source,mark,at+#mark,true) then
        _source=string.sub(_source,1,at-1).."-- V356: insert bounded Freeze burst patch at final core compilation stage.\ndo\n    local mark=\"local _compiled, _compileErr = loadstring(_body)\"\n    local at=string.find(_source,mark,1,true)\n    if at and not string.find(_source,mark,at+#mark,true) then\n        _source=string.sub(_source,1,at-1)..\"\\n-- V356: bounded extra Freeze requests only for existing eligible GUI request targets.\\n-- Baseline Freeze batching, Anti Grab, Anti Farm, and Auto Decline are unchanged.\\ndo\\n    local first = \\\"local function StartAutoSendAccept()\\\"\\n    local last = \\\"local function StopAutoSendAccept()\\\"\\n    local a = string.find(_body, first, 1, true)\\n    local b = a and string.find(_body, last, a+#first, true)\\n    if a and b and not string.find(_body, first, a+#first, true) then\\n        local section = string.sub(_body,a,b-1)\\n        local function once(old,new)\\n            local i,j=string.find(section,old,1,true)\\n            if not i or string.find(section,old,j+1,true) then return false end\\n            section=string.sub(section,1,i-1)..new..string.sub(section,j+1)\\n            return true\\n        end\\n        local ok = once(\\n            \\\"    local function queueFreezePriority(...)\\\",\\n            [==[    -- Event-triggered four-request burst; at most once per target in\\n    -- four seconds and two burst targets per second globally.\\n    local v356Pending=setmetatable({}, {__mode=\\\"k\\\"})\\n    local v356LastByTarget=setmetatable({}, {__mode=\\\"k\\\"})\\n    local v356LastGlobal=-math.huge\\n    local function queueFreezePriority(...)]==])\\n        ok=once(\\n            \\\"    local function sendFreezeRequest(target)\\\",\\n            [==[    local function queueFreezeEventBurst(...)\\n        local now=os.clock()\\n        for i=1,select(\\\"#\\\",...) do\\n            local candidate=playerFromIncoming(select(i,...))\\n            if candidate and isReadyFreezeTarget(candidate) then\\n                v356Pending[candidate]=now+0.4\\n            end\\n        end\\n        queueFreezePriority(...)\\n    end\\n\\n    local function sendFreezeRequest(target)]==]) and ok\\n        ok=once(\\n            \\\"        local ok, err = pcall(function()\\\\n            CarryRequest:FireServer(target, 1, 0, 1, 0, 180, 0)\\\\n        end)\\\",\\n            [==[        local v356Count=1\\n        if v356Pending[target] and now<=v356Pending[target]\\n            and now-v356LastGlobal>=0.5\\n            and now-(v356LastByTarget[target] or -math.huge)>=8.0 then\\n            v356Count=4\\n            v356Pending[target]=nil\\n            v356LastByTarget[target]=now\\n            v356LastGlobal=now\\n        end\\n        local ok, err = pcall(function()\\n            for attempt=1,v356Count do\\n                CarryRequest:FireServer(target, 1, 0, 1, 0, 180, 0)\\n            end\\n        end)]==]) and ok\\n        ok=once(\\n            \\\"SendRequestGui.OnClientEvent:Connect(queueFreezePriority)\\\",\\n            \\\"SendRequestGui.OnClientEvent:Connect(queueFreezeEventBurst)\\\") and ok\\n        if ok then\\n            local candidate=string.sub(_body,1,a-1)..section..string.sub(_body,b)\\n            local fn,why=loadstring(candidate)\\n            if type(fn)==\\\"function\\\" then\\n                _body=candidate\\n                print(\\\"[VOID HUB V356] Freeze request-event 4-burst integrated (4s target / 0.5s global cooldown)\\\")\\n            else\\n                warn(\\\"[VOID HUB V356] Freeze compilation rejected; original retained: \\\"..tostring(why))\\n            end\\n        else\\n            warn(\\\"[VOID HUB V356] Freeze handler anchors changed; original retained\\\")\\n        end\\n    else\\n        warn(\\\"[VOID HUB V356] Freeze function not found; original retained\\\")\\n    end\\nend\\n\"..string.sub(_source,at)\n        print(\"[VOID HUB V356] Freeze burst body patch staged\")\n    else\n        warn(\"[VOID HUB V356] Core compiler anchor unavailable; original retained\")\n    end\nend\n"..string.sub(_source,at)
        print("[VOID HUB V356] Freeze 4-burst installer staged")
    else
        warn("[VOID HUB V356] Intermediate compiler anchor unavailable; V355 retained")
    end
end

-- V3 ONLY: merge classic Freeze V6 with V3 V356 while leaving V2 untouched.
do
    local oldKey='local _cacheKey = table.concat(_cacheIdentity, "/").."/V353"'
    local legacyKey='local _cacheKey = table.concat(_cacheIdentity, "/").."/V295"'
    local newKey='local _cacheKey = table.concat(_cacheIdentity, "/").."/V3G26"'
    local key=string.find(_source,oldKey,1,true) and oldKey or legacyKey
    local pos=string.find(_source,key,1,true)
    if pos and not string.find(_source,key,pos+#key,true) then
        _source=string.sub(_source,1,pos-1)..newKey..string.sub(_source,pos+#key)
        print("[VOID HUB V3 FREEZE] V3F9 build cache isolated")
    else
        warn("[VOID HUB V3 FREEZE] Cache version marker unchanged")
    end
    local mark='local _fn,_err\nif type(_cacheEntry)=="table"'
    local at=string.find(_source,mark,1,true)
    if at and not string.find(_source,mark,at+#mark,true) then
        _source=string.sub(_source,1,at-1).."-- V3 Freeze V6: final-body compiler stage (after V356 patch).\ndo\n    local mark=\"local _compiled, _compileErr = loadstring(_body)\"\n    local at=string.find(_source,mark,1,true)\n    if at and not string.find(_source,mark,at+#mark,true) then\n        _source=string.sub(_source,1,at-1)..\"\\n-- V3 FREEZE V6 HYBRID: merge classic V6 sustained priority/credits\\n-- with V3's existing V356 incoming-request event burst; keep whitelist and GUI.\\ndo\\n    local first=\\\"local function StartAutoSendAccept()\\\"\\n    local last=\\\"\\\\nlocal function StopAutoSendAccept()\\\"\\n    local a=string.find(_body,first,1,true)\\n    local b=a and string.find(_body,last,a+#first,true)\\n    if not a or not b or string.find(_body,first,a+#first,true) then\\n        warn(\\\"[VOID HUB V3 FREEZE] Freeze function missing/ambiguous; existing module preserved\\\")\\n    else\\n        local section=string.sub(_body,a,b-1)\\n        local settings={\\n            {\\\"FREEZE_REQUEST_RATE_PER_SECOND\\\",\\\"10\\\",true},\\n            {\\\"FREEZE_REQUEST_BURST_CREDITS\\\",\\\"30\\\",true},\\n            {\\\"FREEZE_V6_X10_BURST\\\",\\\"20\\\",true},\\n            {\\\"FREEZE_BATCH_INTERVAL\\\",\\\"0\\\",true},\\n            {\\\"FREEZE_MAX_REQUESTS_PER_BATCH\\\",\\\"4\\\",true},\\n            {\\\"PROXIMITY_PRIORITY_RADIUS\\\",\\\"1000\\\",false},\\n            {\\\"PRIORITY_REQUEUE_GAP\\\",\\\"0.03\\\",false},\\n            {\\\"PROXIMITY_REQUEUE_GAP\\\",\\\"0.06\\\",false},\\n            {\\\"FREEZE_PRIORITY_CANDIDATES_PER_HEARTBEAT\\\",\\\"12\\\",false}\\n        }\\n        local matched=0\\n        local required=0\\n        for _,item in ipairs(settings) do\\n            local name,value,essential=item[1],item[2],item[3]\\n            local pattern=\\\"(local%s+\\\"..name..\\\"%s*=%s*)[^\\\\n]+\\\"\\n            local count=0\\n            local result=string.gsub(section,pattern,function(prefix)\\n                count=count+1\\n                return prefix..value\\n            end)\\n            if count==1 then\\n                section=result\\n                matched=matched+1\\n                if essential then required=required+1 end\\n            elseif essential then\\n                warn(\\\"[VOID HUB V3 FREEZE] Required V6 setting unavailable: \\\"..name)\\n            end\\n        end\\n        if required==5 then\\n            local candidate=string.sub(_body,1,a-1)..section..string.sub(_body,b)\\n            local compiled,why=loadstring(candidate)\\n            if type(compiled)==\\\"function\\\" then\\n                _body=candidate\\n                print(\\\"[VOID HUB V3 FREEZE] V6 HYBRID installed: 10/s configured budget, 4 requests/batch, V6 credits 30, multiplier 20; V356 event burst preserved (\\\"..matched..\\\" settings)\\\")\\n            else\\n                warn(\\\"[VOID HUB V3 FREEZE] Compile failed, prior Freeze preserved: \\\"..tostring(why))\\n            end\\n        else\\n            warn(\\\"[VOID HUB V3 FREEZE] Incomplete V6 anchors, prior Freeze preserved\\\")\\n        end\\n    end\\nend\\n\"..string.sub(_source,at)\n        print(\"[VOID HUB V3 FREEZE] Hybrid installer staged in final core\")\n    else\n        warn(\"[VOID HUB V3 FREEZE] Final core boundary unavailable; prior Freeze preserved\")\n    end\nend\n"..string.sub(_source,at)
        print("[VOID HUB V3 FREEZE] V6 hybrid source staged")
    else
        warn("[VOID HUB V3 FREEZE] Intermediate core boundary unavailable; prior Freeze preserved")
    end
end

-- V3G26: safe Freeze queue / priority tuning, V2 untouched.
do
    local mark="local _fn,_err\nif type(_cacheEntry)==\"table\""
    local at=string.find(_source,mark,1,true)
    if at and not string.find(_source,mark,at+#mark,true) then
        local installer=[=========[
do
    local mark="local _compiled, _compileErr = loadstring(_body)"
    local at=string.find(_source,mark,1,true)
    if at and not string.find(_source,mark,at+#mark,true) then
        local patch=[=======[
-- V3G26: V3 Freeze queue and proximity prioritization (unchanged remote budget).
do
    local first="local function StartAutoSendAccept()"
    local last="local function StopAutoSendAccept()"
    local a=string.find(_body,first,1,true)
    local b=a and string.find(_body,last,a+#first,true)
    if a and b and not string.find(_body,first,a+#first,true) then
        local section=string.sub(_body,a,b-1)
        local changes={
            {"local MAX_PRIORITY_QUEUE = 64", "local MAX_PRIORITY_QUEUE = 72"},
            {"local PROXIMITY_PRIORITY_RADIUS = 24", "local PROXIMITY_PRIORITY_RADIUS = 32"},
            {"local PRIORITY_REQUEUE_GAP = 0.08", "local PRIORITY_REQUEUE_GAP = 0.04"},
            {"local PROXIMITY_REQUEUE_GAP = 0.22", "local PROXIMITY_REQUEUE_GAP = 0.10"}
        }
        local valid=true
        for _,pair in ipairs(changes) do
            local x,y=string.find(section,pair[1],1,true)
            if not x or string.find(section,pair[1],y+1,true) then
                valid=false
                warn("[VOID HUB V3G26] Freeze signature missing: "..pair[1])
                break
            end
            section=string.sub(section,1,x-1)..pair[2]..string.sub(section,y+1)
        end
        if valid then
            local candidate=string.sub(_body,1,a-1)..section..string.sub(_body,b)
            local fn,why=loadstring(candidate)
            if type(fn)=="function" then
                _body=candidate
                print("[VOID HUB V3G26] Freeze queue=72, radius=32, gaps=0.04/0.10 installed")
            else
                warn("[VOID HUB V3G26] Freeze compile rejected: "..tostring(why))
            end
        end
    else
        warn("[VOID HUB V3G26] Freeze boundary missing; previous module retained")
    end
end
]=======]
        _source=string.sub(_source,1,at-1)..patch.."\n"..string.sub(_source,at)
    else
        warn("[VOID HUB V3G26] Freeze core compiler boundary not unique")
    end
end
]=========]
        _source=string.sub(_source,1,at-1)..installer.."\n"..string.sub(_source,at)
        print("[VOID HUB V3G26] Freeze priority tuning staged")
    else
        warn("[VOID HUB V3G26] Freeze intermediate compiler boundary unavailable")
    end
end

local _fn,_err=loadstring(_source)
if type(_fn)~="function" then error("V2 package compilation failed: "..tostring(_err)) end
if type(_env)=="table" then
    _env.__VOIDHUB_V2_V314_COMPILED=_fn
    _env.__VOIDHUB_V2_COMPILER_REVISION="V3G26"
    print("[VOID HUB V341] CORE COMPILED; V341 GUI installer starting")
end

-- V308: recheck avatar's Animate after respawn. No per-frame animation work.
local function _v308AnimationRecovery()
    local ok,err=pcall(function()
        local player=game:GetService("Players").LocalPlayer
        if not player then return end
        local env=nil
        pcall(function() if type(getgenv)=="function" then env=getgenv() end end)
        if type(env)=="table" and type(env.__VOIDHUB_V308_ANIMATION_CLEANUP)=="function" then
            pcall(env.__VOIDHUB_V308_ANIMATION_CLEANUP)
        end
        local active=true
        local revision=0
        local function attached(character)
            revision+=1
            local which=revision
            task.spawn(function()
                local h=character:FindFirstChildOfClass("Humanoid")
                    or character:WaitForChild("Humanoid",7)
                local animate=character:FindFirstChild("Animate")
                    or character:WaitForChild("Animate",7)
                if not h or not animate or not animate:IsA("LocalScript") then return end
                for attempt=1,3 do
                    task.wait(attempt==1 and 0.6 or attempt==2 and 1.2 or 1.5)
                    if not active or which~=revision or player.Character~=character
                        or h.Health<=0 then return end
                    if animate.Disabled then animate.Disabled=false end
                    local animator=h:FindFirstChildOfClass("Animator")
                    local playing=animator and animator:GetPlayingAnimationTracks() or {}
                    if #playing>0 then return end
                    if attempt>1 and not h.PlatformStand and not h.Sit then
                        animate.Disabled=true
                        task.wait(0.10)
                        if not active or which~=revision
                            or player.Character~=character then return end
                        animate.Disabled=false
                        print("[VOID HUB V308] Restarted missing avatar animations")
                    end
                end
            end)
        end
        local conn=player.CharacterAdded:Connect(attached)
        if player.Character then attached(player.Character) end
        if type(env)=="table" then
            env.__VOIDHUB_V308_ANIMATION_CLEANUP=function()
                active=false;revision+=1;conn:Disconnect()
            end
        end
    end)
    if not ok then warn("[VOID HUB V308] Animate recovery: "..tostring(err)) end
end


-- V309: overhead whitelist and blacklist status tags use the live GUI accent.
-- No changes to player permissions, combat, saved settings or theme choices.
local function _v309ThemeHeadTags()
    local ok,err=pcall(function()
        local Players=game:GetService("Players")
        local player=Players.LocalPlayer
        if not player then return end
        local pg=player:FindFirstChildOfClass("PlayerGui")
            or player:WaitForChild("PlayerGui",8)
        if not pg then return end
        local env
        pcall(function() if type(getgenv)=="function" then env=getgenv() end end)
        if type(env)=="table" and type(env.__VOIDHUB_V309_THEME_CLEANUP)=="function" then
            pcall(env.__VOIDHUB_V309_THEME_CLEANUP)
        end
        local running=true
        local conns={}
        local watched=setmetatable({}, {__mode="k"})
        local mainGui
        local color=Color3.fromRGB(245,245,245)
        local busy=false
        local function bind(event,fn)
            local c=event:Connect(fn)
            conns[#conns+1]=c
            return c
        end
        local function cleanup()
            if not running then return end
            running=false
            for _,c in ipairs(conns) do pcall(function() c:Disconnect() end) end
            table.clear(conns)
            table.clear(watched)
        end
        if type(env)=="table" then
            env.__VOIDHUB_V309_THEME_CLEANUP=cleanup
        end
        local function isTag(label)
            if not label:IsA("TextLabel") then return false end
            local parent=label.Parent
            local billboard=false
            while parent do
                if parent:IsA("BillboardGui") then billboard=true;break end
                if parent:IsA("ScreenGui") then break end
                parent=parent.Parent
            end
            return billboard
        end
        local function paint(label)
            if not running or busy or not label.Parent or not isTag(label) then return end
            local status=(label.Text or ""):upper()
            if not (status:find("WHITELISTED",1,true) or status:find("BLACKLISTED",1,true)) then return end
            busy=true
            local brightness=color.R*0.2126+color.G*0.7152+color.B*0.0722
            local contrast=brightness>=0.55
                and Color3.fromRGB(12,12,13)
                or Color3.fromRGB(251,251,252)
            if label.BackgroundColor3~=color then label.BackgroundColor3=color end
            if label.BackgroundTransparency~=0 then label.BackgroundTransparency=0 end
            if label.TextColor3~=contrast then label.TextColor3=contrast end
            if label.TextStrokeTransparency~=1 then label.TextStrokeTransparency=1 end
            local stroke=label:FindFirstChildOfClass("UIStroke")
            if stroke then stroke.Color=contrast end
            busy=false
        end
        local function refresh()
            if not running then return end
            local value=mainGui and mainGui:GetAttribute("V188ThemeAccent")
            color=typeof(value)=="Color3" and value or Color3.fromRGB(245,245,245)
            for lbl in pairs(watched) do
                if lbl.Parent then paint(lbl) else watched[lbl]=nil end
            end
        end
        local function watch(item)
            if not running or not item:IsA("TextLabel")
                or watched[item] or not isTag(item) then return end
            watched[item]=true
            bind(item:GetPropertyChangedSignal("Text"),function() paint(item) end)
            bind(item:GetPropertyChangedSignal("BackgroundColor3"),function() paint(item) end)
            bind(item:GetPropertyChangedSignal("TextColor3"),function() paint(item) end)
            paint(item)
        end
        local function inspect(item)
            if not running then return end
            if item:IsA("TextLabel") then watch(item)
            elseif item:IsA("BillboardGui") then
                for _,part in ipairs(item:GetDescendants()) do watch(part) end
            end
        end
        local function attachGui(gui)
            if not running or not gui or not gui:IsA("ScreenGui")
                or (gui.Name~="VoidHubV1" and gui.Name~="VoidHubV2")
                or mainGui==gui then return end
            mainGui=gui
            bind(gui:GetAttributeChangedSignal("V188ThemeAccent"),refresh)
            bind(gui.DescendantAdded,inspect)
            bind(gui.Destroying,function()
                if mainGui==gui then
                    mainGui=nil
                    task.defer(function()
                        if not running then return end
                        local nextGui=pg:FindFirstChild("VoidHubV2")
                            or pg:FindFirstChild("VoidHubV1")
                        if nextGui then attachGui(nextGui) end
                    end)
                end
            end)
            for _,item in ipairs(gui:GetDescendants()) do inspect(item) end
            refresh()
        end
        local function attachCharacter(char)
            if not running or not char then return end
            for _,item in ipairs(char:GetDescendants()) do inspect(item) end
            bind(char.DescendantAdded,inspect)
        end
        local function attachPlayer(p)
            if p.Character then attachCharacter(p.Character) end
            bind(p.CharacterAdded,attachCharacter)
        end
        for _,p in ipairs(Players:GetPlayers()) do attachPlayer(p) end
        bind(Players.PlayerAdded,attachPlayer)
        for _,item in ipairs(pg:GetDescendants()) do inspect(item) end
        bind(pg.DescendantAdded,inspect)
        bind(pg.ChildAdded,attachGui)
        attachGui(pg:FindFirstChild("VoidHubV2") or pg:FindFirstChild("VoidHubV1"))
        print("[VOID HUB V309] Whitelist and blacklist colors linked to Settings theme")
    end)
    if not ok then warn("[VOID HUB V309] Theme tags: "..tostring(err)) end
end


-- V315: cosmetic Anti Farm rename + safe Movement / Lock Emote.
-- Retains every CounterTPEnabled attribute and all V313 defense callbacks.
local function _v314AntiFarmLockEmote()
    local ok,why=pcall(function()
        local Players=game:GetService("Players")
        local player=Players.LocalPlayer
        if not player then return end
        local env
        pcall(function() if type(getgenv)=="function" then env=getgenv() end end)
        if type(env)=="table" and type(env.__VOIDHUB_V314_UI_CLEANUP)=="function" then
            pcall(env.__VOIDHUB_V314_UI_CLEANUP)
        end
        local alive=true
        local connections={}
        local function bind(signal,fn)
            local con=signal:Connect(fn)
            connections[#connections+1]=con
            return con
        end
        local pg=player:FindFirstChildOfClass("PlayerGui")
            or player:WaitForChild("PlayerGui",15)
        if not pg then
            warn("[VOID HUB V318] PlayerGui missing")
            return
        end
        -- The core V2 GUI can be constructed after the loader starts.
        -- Search the live GUI recursively and retry instead of quietly
        -- abandoning the new Movement controls at the first missed frame.
        local gui,main,content,movement
        -- V322: locate the *displayed* VoidHub GUI, even when an executor
        -- reparents ScreenGui to CoreGui/gethui or the name contains underscores.
        local function getRoots()
            local roots,seen={},{}
            local function add(root)
                if root and not seen[root] then
                    seen[root]=true
                    roots[#roots+1]=root
                end
            end
            add(pg)
            pcall(function() add(game:GetService("CoreGui")) end)
            pcall(function()
                if type(gethui)=="function" then add(gethui()) end
            end)
            return roots
        end
        local function locate()
            local candidates,seen={},{}
            local function consider(item)
                if not item:IsA("ScreenGui") or seen[item] then return end
                seen[item]=true
                local normalized=item.Name:lower():gsub("[^%w]","")
                if normalized:find("voidhub",1,true)
                    or item:GetAttribute("VoidHubRelease") then
                    candidates[#candidates+1]=item
                end
            end
            for _,root in ipairs(getRoots()) do
                for _,child in ipairs(root:GetChildren()) do
                    consider(child)
                    if not child:IsA("ScreenGui") then
                        for _,nested in ipairs(child:GetChildren()) do
                            consider(nested)
                        end
                    end
                end
            end
            table.sort(candidates,function(a,b)
                local function score(g)
                    local n=g.Name:lower():gsub("[^%w]","")
                    local value=g.Enabled and 10 or 0
                    local visibleMain=g:FindFirstChild("Main",true)
                    if visibleMain and visibleMain:IsA("GuiObject") and visibleMain.Visible then
                        value=value+20
                    end
                    local shownMovement=g:FindFirstChild("Movement",true)
                    if shownMovement and shownMovement:IsA("GuiObject")
                        and shownMovement.Visible then value=value+15 end
                    if n=="voidhubv2" then value=value+5
                    elseif n:find("voidhubv2",1,true) then value=value+4
                    elseif n=="voidhubv1" then value=value+3
                    else value=value+2 end
                    return value
                end
                return score(a)>score(b)
            end)
            for _,candidate in ipairs(candidates) do
                local page=candidate:FindFirstChild("Movement",true)
                if not (page and page:IsA("ScrollingFrame")) then
                    page=nil
                    for _,node in ipairs(candidate:GetDescendants()) do
                        if node:IsA("ScrollingFrame") and
                            node.Name:lower():find("movement",1,true) then
                            page=node
                            break
                        end
                    end
                end
                if page then
                    local root=candidate:FindFirstChild("Main",true)
                    if not (root and root:IsA("GuiObject")) then
                        root=page.Parent
                    end
                    if root and root:IsA("GuiObject") then
                        local panel=root:FindFirstChild("Content",true)
                            or candidate:FindFirstChild("Content",true)
                            or candidate
                        return candidate,root,panel,page
                    end
                end
            end
        end
        local deadline=os.clock()+45
        repeat
            gui,main,content,movement=locate()
            if movement then break end
            task.wait(0.35)
        until os.clock()>deadline
        if not movement then
            warn("[VOID HUB V322] Movement not found in PlayerGui, CoreGui or gethui; check F9 for core GUI errors")
            return
        end
        task.wait(0.15)
        local reattachScheduled=false
        local function reattachOnRebuild()
            if not alive or reattachScheduled then return end
            reattachScheduled=true
            task.delay(0.4,function()
                if alive then _v314AntiFarmLockEmote() end
            end)
        end
        bind(gui.Destroying,reattachOnRebuild)
        bind(movement.Destroying,reattachOnRebuild)
        local observed=setmetatable({}, {__mode="k"})
        local function rename(node)
            if not (node:IsA("TextLabel") or node:IsA("TextButton")) then return end
            local original=node.Text
            if type(original)~="string" then return end
            local renamed=original:gsub("COUNTER TP","ANTI FARM")
                :gsub("Counter TP","Anti Farm")
                :gsub("Counter Tp","Anti Farm")
                :gsub("counter tp","anti farm")
                :gsub("V335","V337")
            if renamed~=original then node.Text=renamed end
        end
        local function watch(node)
            if not alive or observed[node] then return end
            if node:IsA("TextLabel") or node:IsA("TextButton") then
                observed[node]=true
                bind(node:GetPropertyChangedSignal("Text"),function()
                    if alive then rename(node) end
                end)
                rename(node)
            end
        end
        for _,descendant in ipairs(gui:GetDescendants()) do watch(descendant) end
        bind(gui.DescendantAdded,function(node)
            task.defer(function()
                if alive then watch(node) end
            end)
        end)
        -- V324: Organize the real native Movement cards, in their own
        -- ScrollingFrame. They use fixed Y offsets, not a shared list;
        -- simply setting LayoutOrder on an extra card cannot move it.
        for _,name in ipairs({"V314LockEmote","V316EmoteHeading","V316EmoteDivider"}) do
            local previous=movement:FindFirstChild(name)
            if previous then previous:Destroy() end
        end
        -- V337: the previous GUI installer can reinstall an outdated V331
        -- emote card after the new installer has already reported success.
        -- Remove only old emote cards, not native movement/other features.
        local function pruneLegacyEmoteCards(currentCard)
            local removed=0
            for _,candidate in ipairs(movement:GetChildren()) do
                if candidate~=currentCard and candidate:IsA("GuiObject") then
                    local name=candidate.Name:lower()
                    local oldTitle=candidate:FindFirstChild("LockEmoteTitle",true)
                    local legacy=name:find("lockemote",1,true)~=nil
                    if oldTitle and oldTitle:IsA("TextLabel") then
                        legacy=legacy or oldTitle.Text:upper():find("LOCK EMOTE",1,true)~=nil
                    end
                    if legacy then
                        candidate:Destroy()
                        removed+=1
                    end
                end
            end
            return removed
        end
        local initialPruned=pruneLegacyEmoteCards(nil)
        if initialPruned>0 then
            print("[VOID HUB V337] Cleared "..initialPruned.." legacy emote cards before setup")
        end
        local layout=movement:FindFirstChildOfClass("UIListLayout")
        local excluded={
            V314LockEmote=true,V316EmoteHeading=true,V316EmoteDivider=true
        }
        local function organizeNativeMovement()
            if not alive or not movement.Parent then return end
            local titles={}
            for _,node in ipairs(movement:GetChildren()) do
                if node:IsA("TextLabel") and node.Name=="V1SectionTitle" then
                    titles[#titles+1]=node
                end
            end
            table.sort(titles,function(left,right)
                return left.Position.Y.Offset<right.Position.Y.Offset
            end)
            if layout then
                local ordered={}
                for _,node in ipairs(movement:GetChildren()) do
                    if node:IsA("GuiObject") and not excluded[node.Name] then
                        ordered[#ordered+1]=node
                    end
                end
                table.sort(ordered,function(x,y)
                    local ax=x.AbsolutePosition.Y-movement.AbsolutePosition.Y
                        +movement.CanvasPosition.Y
                    local ay=y.AbsolutePosition.Y-movement.AbsolutePosition.Y
                        +movement.CanvasPosition.Y
                    if math.abs(ax-ay)<2 then
                        return x.LayoutOrder<y.LayoutOrder
                    end
                    return ax<ay
                end)
                for index,node in ipairs(ordered) do
                    node.LayoutOrder=index*10
                end
                layout.SortOrder=Enum.SortOrder.LayoutOrder
                return
            end
            if #titles<2 then return end
            local groups={}
            for i,title in ipairs(titles) do
                groups[i]={title=title,items={},bottom=title.Position.Y.Offset+25}
                local caption=title.Text:gsub("^%s*%d+[%s%p]*","")
                if caption=="" then
                    caption=({"SPEED / TP WALK","FOLLOW / TP","ORBIT","ANNOUNCE"})[i] or "MOVEMENT"
                end
                title.Text=string.format("%02d   %s",i,caption)
            end
            local first=titles[1].Position.Y.Offset
            for _,node in ipairs(movement:GetChildren()) do
                if node:IsA("GuiObject") and not excluded[node.Name]
                    and node.Position.Y.Scale==0 then
                    local y=node.Position.Y.Offset
                    if y>=first-2 then
                        local groupIndex=1
                        for i=2,#titles do
                            if y>=titles[i].Position.Y.Offset-2 then
                                groupIndex=i
                            else break end
                        end
                        local group=groups[groupIndex]
                        group.items[#group.items+1]=node
                        group.bottom=math.max(group.bottom,y+
                            math.max(node.Size.Y.Offset,node.AbsoluteSize.Y))
                    end
                end
            end
            local nextY=first
            for i,group in ipairs(groups) do
                local delta=nextY-group.title.Position.Y.Offset
                if delta~=0 then
                    for _,node in ipairs(group.items) do
                        local p=node.Position
                        node.Position=UDim2.new(p.X.Scale,p.X.Offset,
                            p.Y.Scale,p.Y.Offset+delta)
                    end
                end
                nextY=math.max(nextY+30,group.bottom+delta+23)
            end
            gui:SetAttribute("V324MovementOrganized",true)
        end
        organizeNativeMovement()
        -- Use the saved offsets (stable even before the GUI renders).
        -- AbsolutePosition alone is unreliable while the core is loading.
        local function nativeBottom()
            local bottom=100
            for _,node in ipairs(movement:GetChildren()) do
                if node:IsA("GuiObject") and not excluded[node.Name]
                    and node.Visible then
                    local byOffset=node.Position.Y.Offset+
                        node.Position.Y.Scale*movement.AbsoluteSize.Y
                    local byRender=node.AbsolutePosition.Y
                        -movement.AbsolutePosition.Y+movement.CanvasPosition.Y
                    local height=math.max(node.Size.Y.Offset,
                        node.AbsoluteSize.Y)
                    bottom=math.max(bottom,byOffset+height+14)
                    if layout then
                        bottom=math.max(bottom,byRender+height+14)
                    end
                end
            end
            return bottom
        end
        local bottom=nativeBottom()
        -- The last native card is followed by EMOTES (never between
        -- GO TO PLAYER and ORBIT), including while V2 is rebuilding.
        local order=1000000
        for _,node in ipairs(movement:GetChildren()) do
            if node:IsA("GuiObject") then
                order=math.max(order,node.LayoutOrder+10)
            end
        end
        local heading=Instance.new("TextLabel")
        heading.Name="V316EmoteHeading"
        heading.LayoutOrder=order
        heading.Size=UDim2.new(1,-20,0,25)
        heading.Position=UDim2.fromOffset(10,bottom+5)
        heading.BackgroundTransparency=1
        heading.Font=Enum.Font.GothamBold
        heading.TextSize=13
        heading.TextXAlignment=Enum.TextXAlignment.Left
        heading.Text="05   EMOTES  /  LOCK EMOTE"
        heading.Parent=movement
        local rule=Instance.new("Frame")
        rule.Name="V316EmoteDivider"
        rule.LayoutOrder=order+1
        rule.Size=UDim2.new(1,-20,0,1)
        rule.Position=UDim2.fromOffset(10,bottom+35)
        rule.BorderSizePixel=0
        rule.BackgroundTransparency=0.55
        rule.Parent=movement
        local card=Instance.new("Frame")
        card.Name="V314LockEmote"
        card.LayoutOrder=order+2
        card.Size=UDim2.new(1,-20,0,151)
        card.Position=UDim2.fromOffset(10,bottom+49)
        card.BorderSizePixel=0
        card.Parent=movement
        local corner=Instance.new("UICorner")
        corner.CornerRadius=UDim.new(0,9)
        corner.Parent=card
        local border=Instance.new("UIStroke")
        border.Thickness=1
        border.Transparency=0.46
        border.Parent=card
        local label=Instance.new("TextLabel")
        label.Name="LockEmoteTitle"
        label.BackgroundTransparency=1
        label.Position=UDim2.fromOffset(17,9)
        label.Size=UDim2.new(1,-165,0,26)
        label.Font=Enum.Font.GothamBold
        label.TextSize=15
        label.TextXAlignment=Enum.TextXAlignment.Left
        label.Text="LOCK EMOTE  /  V355"
        label.Parent=card
        local info=Instance.new("TextLabel")
        info.BackgroundTransparency=1
        info.Position=UDim2.fromOffset(17,36)
        info.Size=UDim2.new(1,-170,0,45)
        info.Font=Enum.Font.Gotham
        info.TextWrapped=true
        info.TextSize=12
        info.TextXAlignment=Enum.TextXAlignment.Left
        info.TextYAlignment=Enum.TextYAlignment.Top
        info.Text="ON to detect your emote; LOCK CURRENT to capture manually."
        info.Parent=card
        local toggle=Instance.new("TextButton")
        toggle.Name="LockEmoteToggle"
        toggle.Position=UDim2.new(1,-132,0,10)
        toggle.Size=UDim2.fromOffset(112,39)
        toggle.BorderSizePixel=0
        toggle.AutoButtonColor=true
        toggle.Font=Enum.Font.GothamBold
        toggle.TextSize=14
        toggle.Text="OFF"
        toggle.Parent=card
        local tc=Instance.new("UICorner")
        tc.CornerRadius=UDim.new(0,7)
        tc.Parent=toggle
        -- Manual capture uses the same proven Action4 overlay as automatic
        -- detection. It also covers games naming emotes "Animation".
        local capture=Instance.new("TextButton")
        capture.Name="LockEmoteCapture"
        capture.Position=UDim2.new(1,-132,0,56)
        capture.Size=UDim2.fromOffset(112,38)
        capture.BorderSizePixel=0
        capture.AutoButtonColor=true
        capture.Font=Enum.Font.GothamBold
        capture.TextSize=12
        capture.Text="LOCK CURRENT"
        capture.Parent=card
        local cc=Instance.new("UICorner")
        cc.CornerRadius=UDim.new(0,7)
        cc.Parent=capture
        -- Keep V337's verified one-emote fallback as a separate button.
        local fallback=Instance.new("TextButton")
        fallback.Name="V337PlayAction4Fallback"
        fallback.Position=UDim2.new(1,-132,0,99)
        fallback.Size=UDim2.fromOffset(112,36)
        fallback.BorderSizePixel=0
        fallback.AutoButtonColor=true
        fallback.Font=Enum.Font.GothamBold
        fallback.TextSize=12
        fallback.Text="PLAY ACTION4"
        fallback.Parent=card
        local fc=Instance.new("UICorner")
        fc.CornerRadius=UDim.new(0,7)
        fc.Parent=fallback
        local enabled=false
        local pinnedAction4=false -- fixed Action4 fallback
        local pinnedCurrent=false -- manual lock stays selected while walking
        local lastSelectedId=nil -- restore the chosen emote after respawn
        local animator, humanoid, character
        local playedAt=setmetatable({}, {__mode="k"})
        local playedConnection, stoppedConnection, lockedTrack, lockedSource, lockedAnimation
        -- Preserve a candidate even when the game's Animate script stops it
        -- before the user can click LOCK CURRENT.
        local recentCandidateId=nil
        local recentCandidateAt=-math.huge
        local owned=setmetatable({}, {__mode="k"})
        local resumeQueued=false
        local latestRestart=0
        local function style()
            if not alive or not main.Parent then return end
            local bg=main.BackgroundColor3
            local light=(bg.R*0.22+bg.G*0.70+bg.B*0.08)>0.48
            local fg=light and Color3.fromRGB(28,29,32)
                or Color3.fromRGB(243,244,247)
            -- The Settings accent is the same Color3 used by the GUI tags.
            -- Use it live instead of painting Lock Emote fixed gray/white.
            local accent=gui:GetAttribute("V188ThemeAccent")
            if typeof(accent)~="Color3" then accent=fg end
            local brightAccent=(accent.R*0.2126+accent.G*0.7152
                +accent.B*0.0722)>0.54
            local onAccent=brightAccent and Color3.fromRGB(18,19,21)
                or Color3.fromRGB(250,250,251)
            card.BackgroundColor3=bg:Lerp(accent,light and 0.055 or 0.085)
            heading.TextColor3=fg
            rule.BackgroundColor3=accent
            border.Color=accent
            label.TextColor3=fg
            info.TextColor3=light and Color3.fromRGB(72,74,79)
                or Color3.fromRGB(176,178,185)
            toggle.BackgroundColor3=enabled and accent
                or bg:Lerp(fg,light and 0.12 or 0.19)
            toggle.TextColor3=enabled and onAccent or fg
            toggle.Text=enabled and "ON" or "OFF"
            capture.BackgroundColor3=bg:Lerp(accent,light and 0.16 or 0.25)
            capture.TextColor3=fg
            fallback.BackgroundColor3=bg:Lerp(accent,light and 0.12 or 0.20)
            fallback.TextColor3=fg
        end
        -- V315: Protect the original emote. Never clone/Stop it: doing so
        -- interrupted Animate and caused the rigid/no-animation avatar.
        local savedSettings=setmetatable({}, {__mode="k"})
        local knownEmoteIds={
            ["507770239"]=true,["507770453"]=true,["507770818"]=true,
            ["507770677"]=true,["507771019"]=true,["507771955"]=true,
            ["507772104"]=true,["507776043"]=true,["507776720"]=true,
            ["507776879"]=true,["507777268"]=true,["507777451"]=true,
            ["507777623"]=true,["128777973"]=true,["128853357"]=true,
            ["182435998"]=true,["182491037"]=true,
            ["74293506075131"]=true, -- verified Action4 other-POV emote test
        }
        local emoteTerms={
            "emote","dance","wave","laugh","cheer","pose","salute","clap",
            "point","bow","shrug","facepalm","floss","dab","hype","flex",
            "twerk","lean","kneel","sleep","shuffle","groove","boogie",
            "robot","disco","celebrate","twirl","strut"
        }
        local excludedTerms={
            "walk","run","sprint","jump","fall","climb","swim","idle",
            "block","parry","punch","attack","swing","combat","guard",
            "grab","hit","slash","kick","tool","equip","ragdoll","stun"
        }

        -- V337: Priority changes do not replicate; stop only default movement
        -- tracks while locked, not F/G, combat, grab, tool or other action tracks.
        local locomotionNames={"walk","run","sprint","jump","fall","climb","swim","idle"}
        local nativeMovementIds={}
        local suppressedMovement=setmetatable({}, {__mode="k"})
        local didStopNativeMovement=false
        local function restoreMovementWeights()
            table.clear(suppressedMovement)
        end
        local function nativeLocomotion(track)
            if not track or owned[track] or track==lockedTrack then return false end
            local ok,matched=pcall(function()
                local a=track.Animation
                local id=tostring(a and a.AnimationId or ""):match("(%d+)$") or ""
                if id~="" and nativeMovementIds[id] then return true end
                if id~="" and knownEmoteIds[id] then return false end
                local name=tostring(track.Name or ""):lower()
                local assetName=tostring(a and a.Name or ""):lower()
                for _,word in ipairs(locomotionNames) do
                    if name==word or assetName==word or name==word.."anim"
                        or assetName==word.."anim" or name==word.."animation"
                        or assetName==word.."animation" then return true end
                end
                return false
            end)
            return ok and matched or false
        end
        local lastReport=0
        local function favorEmote()
            if not (alive and enabled and lockedTrack and animator
                and animator.Parent and character==player.Character) then return end
            local ok,tracks=pcall(function() return animator:GetPlayingAnimationTracks() end)
            if not ok then return end
            local count=0
            for _,track in ipairs(tracks) do
                if nativeLocomotion(track) then
                    if pcall(function() track:Stop(0.06) end) then
                        suppressedMovement[track]=true
                        didStopNativeMovement=true
                        count+=1
                    end
                end
            end
            if count>0 and os.clock()-lastReport>=2 then
                lastReport=os.clock()
                print("[VOID HUB V337] Native locomotion STOP count: "..count)
            end
        end
        local function recoverNativeAnimation()
            if not didStopNativeMovement then return end
            didStopNativeMovement=false
            local c=character
            local animate=c and c:FindFirstChild("Animate")
            if not (animate and animate:IsA("LocalScript") and animate.Parent
                and not animate.Disabled) then return end
            -- Restart stock movement after unlocking; never alter it when OFF.
            animate.Disabled=true
            task.defer(function()
                if c==player.Character and animate.Parent then animate.Disabled=false end
            end)
        end
        local function releaseTrack()
            restoreMovementWeights()
            if stoppedConnection then
                stoppedConnection:Disconnect()
                stoppedConnection=nil
            end
            local previous=lockedTrack
            local previousAnimation=lockedAnimation
            lockedTrack=nil
            lockedSource=nil
            lockedAnimation=nil
            resumeQueued=false
            if previous then
                -- Only stop/destroy our separately loaded overlay. The native
                -- emote and Animate-controlled locomotion stay untouched.
                pcall(function()
                    if previous.IsPlaying then previous:Stop(0.10) end
                    previous:Destroy()
                end)
            end
            if previousAnimation then pcall(function() previousAnimation:Destroy() end) end
        end

        local defaultAnimationIds={}
        local recentActionKeyAt=-math.huge
        local UIS=game:GetService("UserInputService")
        bind(UIS.InputBegan,function(input,processed)
            -- Combat inputs may already be marked processed by the game.
            -- Never mistake F/G combat animations for user-selected emotes.
            if input.KeyCode==Enum.KeyCode.F or input.KeyCode==Enum.KeyCode.G then
                recentActionKeyAt=os.clock()
            end
        end)
        local function animationId(animation)
            return tostring(animation and animation.AnimationId or ""):match("(%d+)$") or ""
        end
        local function registerAvatarEmotes(h)
            pcall(function()
                local desc=h:GetAppliedDescription()
                for _,ids in pairs(desc:GetEmotes()) do
                    for _,id in ipairs(ids) do knownEmoteIds[tostring(id)]=true end
                end
            end)
            table.clear(defaultAnimationIds)
            table.clear(nativeMovementIds)
            local c=h.Parent
            local animate=c and c:FindFirstChild("Animate")
            if animate then
                for _,item in ipairs(animate:GetDescendants()) do
                    if item:IsA("Animation") then
                        local id=animationId(item)
                        if id~="" then
                            defaultAnimationIds[id]=true
                            local node=item
                            while node and node~=animate do
                                local name=node.Name:lower()
                                for _,word in ipairs(locomotionNames) do
                                    if name==word or name==word.."anim"
                                        or name==word.."animation" then
                                        nativeMovementIds[id]=true
                                        break
                                    end
                                end
                                if nativeMovementIds[id] then break end
                                node=node.Parent
                            end
                        end
                    end
                end
            end
            print("[VOID HUB V337] Registered native locomotion animation IDs")
        end
        -- V337: Recognize avatar-equipped emotes, clearly named emotes, and
        -- otherwise allow the user to explicitly capture a currently playing
        -- Action track. Never auto-select an anonymous fighting animation.
        local function rankEmote(track,manual)
            if not track or owned[track] then return 0 end
            local name,id,priority="", "",nil
            local ok=pcall(function()
                local a=track.Animation
                name=(tostring(track.Name or "").." "..tostring(a and a.Name or "")):lower()
                id=animationId(a)
                priority=track.Priority
            end)
            if not ok or id=="" or nativeMovementIds[id] then return 0 end
            -- A recognized avatar emote can contain terms such as "moonwalk".
            if knownEmoteIds[id] then return 5 end
            for _,word in ipairs(excludedTerms) do
                if name:find(word,1,true) then return 0 end
            end
            for _,word in ipairs(emoteTerms) do
                if name:find(word,1,true) then return 4 end
            end
            -- Roblox marketplace emotes often have generic names ("Animation").
            -- Accept otherwise-unidentified Action tracks while Lock Emote is
            -- ON, without touching stock locomotion, F/G or named combat.
            if defaultAnimationIds[id]
                or os.clock()-recentActionKeyAt<0.80 then return 0 end
            local actionPriority=priority==Enum.AnimationPriority.Action
                or priority==Enum.AnimationPriority.Action2
                or priority==Enum.AnimationPriority.Action3
                or priority==Enum.AnimationPriority.Action4
            if actionPriority and (not manual or track.IsPlaying) then
                return 2
            end
            -- Nonstandard marketplace emotes can use a lower priority; let
            -- LOCK CURRENT choose them explicitly, rather than guessing.
            -- Ignore the locally-owned action overlay during manual capture.
            if manual and track.IsPlaying then return 1 end
            return 0
        end
        local function restoreEmote(track)
            if not (alive and enabled and lockedTrack==track
                and character==player.Character and humanoid
                and humanoid.Health>0 and animator and animator.Parent) then
                return
            end
            if humanoid.Sit or humanoid.PlatformStand then return end
            local now=os.clock()
            if now-latestRestart<0.15 then return end
            local ok,isPlaying=pcall(function() return track.IsPlaying end)
            if not ok then return end
            if not isPlaying then
                latestRestart=now
                pcall(function() track:Play(0.15,1,1) end)
            end
            -- A suppressed weight/speed can look identical to no animation.
            pcall(function()
                if track.IsPlaying then
                    if track.Speed<0.02 then track:AdjustSpeed(1) end
                    if track.WeightTarget<0.05 then
                        track:AdjustWeight(1,0.10)
                    end
                end
            end)
        end
        -- V329: start the verified, other-POV-visible track directly
        -- through the ORIGINAL Humanoid.Animator (the successful F9 test).
        local function startOverlay(id,source)
            if not (alive and enabled and animator and animator.Parent
                and humanoid and humanoid.Health>0
                and character==player.Character) then return false end
            id=tostring(id or ""):match("(%d+)$")
            if not id then return false end
            if lockedTrack and lockedAnimation
                and animationId(lockedAnimation)==id then
                local okay,playing=pcall(function() return lockedTrack.IsPlaying end)
                if okay and playing then return true end
            end
            local anim=Instance.new("Animation")
            anim.AnimationId="rbxassetid://"..id
            local loaded,track=pcall(function()
                return animator:LoadAnimation(anim)
            end)
            if not loaded or not track then
                anim:Destroy()
                info.Text="Emote loading FAILED - check F9."
                warn("[VOID HUB V329] LoadAnimation failed for "..id..": "..tostring(track))
                return false
            end
            -- Only destroy our own overlay; never stop the game's emote.
            releaseTrack()
            lockedSource=source
            lastSelectedId=id
            if source then knownEmoteIds[id]=true end
            lockedTrack=track
            lockedAnimation=anim
            owned[track]=true
            local played,err=pcall(function()
                track.Priority=Enum.AnimationPriority.Action4
                track.Looped=true
                track:Play(0.15,1,1)
            end)
            if not played then
                releaseTrack()
                info.Text="Emote playback FAILED - see F9."
                warn("[VOID HUB V329] Action4 Play failed: "..tostring(err))
                return false
            end
            local protected=track
            stoppedConnection=protected.Stopped:Connect(function()
                if not (alive and enabled and lockedTrack==protected)
                    or resumeQueued then return end
                resumeQueued=true
                task.delay(0.08,function()
                    resumeQueued=false
                    restoreEmote(protected)
                end)
            end)
            info.Text="LOCKED EMOTE ("..id..") - check other POV"
            print("[VOID HUB V337] LOCK EMOTE PLAY: "..id)
            favorEmote()
            task.delay(0.70,function()
                if alive and enabled and lockedTrack==protected then
                    local okState,isPlaying,weight=pcall(function()
                        return protected.IsPlaying,protected.WeightCurrent
                    end)
                    print("[VOID HUB V337] LOCK EMOTE STATUS after 0.7s: "..(okState
                        and ("playing="..tostring(isPlaying).." weight="..tostring(weight))
                        or "track state unavailable"))
                    if okState and not isPlaying then
                        info.Text="Emote STOPPED after start - check F9."
                    end
                end
            end)
            return true
        end
        local function playVerifiedEmote()
            return startOverlay("74293506075131",nil)
        end
        local function takeEmote(source,manual)
            if not (alive and enabled and animator
                and character==player.Character)
                or (pinnedAction4 and not manual)
                or (pinnedCurrent and not manual)
                or source==lockedTrack
                or (source==lockedSource and not manual)
                or rankEmote(source,manual)==0 then return false end
            local animation
            pcall(function() animation=source.Animation end)
            if not animation or not animation:IsA("Animation") then
                info.Text="Cannot identify selected emote; play it again then LOCK CURRENT."
                return false
            end
            if startOverlay(animation.AnimationId,source) then
                if manual then
                    pinnedAction4=false
                    pinnedCurrent=true
                end
                info.Text="CURRENT EMOTE PINNED ("..
                    (animationId(animation) or "?")..") - walk to test"
                return true
            end
            return false
        end

        local function scanCurrent(manual)
            if not enabled then return end
            if not animator or not animator.Parent then
                info.Text="ON - waiting for character Animator..."
                return
            end
            local okTracks,tracks=pcall(function()
                return animator:GetPlayingAnimationTracks()
            end)
            if not okTracks then
                info.Text="ON - cannot read animation tracks."
                return
            end
            local best,score,bestAt=nil,0,-math.huge
            for _,track in ipairs(tracks) do
                local value=rankEmote(track,manual)
                local at=playedAt[track] or -math.huge
                if value>0 and (not best
                    or (manual and value>score)
                    or (manual and value==score and at>bestAt)
                    or (not manual and value>score)) then
                    best,score,bestAt=track,value,at
                end
            end
            if best then
                takeEmote(best,manual)
            elseif manual and recentCandidateId
                and os.clock()-recentCandidateAt<12 then
                -- The game may have stopped the emote as soon as you walked.
                -- Replay that last captured asset in the original Animator.
                if startOverlay(recentCandidateId,nil) then
                    pinnedAction4=false
                    pinnedCurrent=true
                    info.Text="LAST EMOTE PINNED ("..recentCandidateId..") - walk to test"
                end
            elseif manual then
                info.Text="No emote found. PLAY an emote, then LOCK CURRENT."
            elseif not lockedTrack then
                info.Text="ON - play any emote; automatic capture is armed."
            end
        end
        local function attach(c)
            character=c
            if playedConnection then playedConnection:Disconnect();playedConnection=nil end
            releaseTrack()
            animator=nil
            humanoid=nil
            task.spawn(function()
                local h=c:FindFirstChildOfClass("Humanoid")
                    or c:WaitForChild("Humanoid",8)
                if not alive or player.Character~=c or not h then return end
                local a=h:FindFirstChildOfClass("Animator")
                    or h:WaitForChild("Animator",8)
                if not alive or player.Character~=c or not a then return end
                humanoid,animator=h,a
                registerAvatarEmotes(h)
                playedConnection=a.AnimationPlayed:Connect(function(track)
                    if not owned[track] then
                        playedAt[track]=os.clock()
                        local candidateRank=rankEmote(track,true)
                        if candidateRank>0 then
                            local id=animationId(track.Animation)
                            if id~="" then
                                recentCandidateId=id
                                recentCandidateAt=os.clock()
                                print("[VOID HUB V337] EMOTE CANDIDATE: "..id)
                            end
                        end
                    end
                    if enabled and not owned[track] then
                        task.defer(function()
                            if alive and enabled and animator==a then
                                takeEmote(track)
                                favorEmote()
                            end
                        end)
                        -- Let unknown in-game emotes finish loading their Length.
                        task.delay(0.30,function()
                            if alive and enabled and animator==a
                                and not owned[track] then takeEmote(track) end
                        end)
                    end
                end)
                if enabled and lastSelectedId then
                    startOverlay(lastSelectedId,nil)
                elseif enabled then
                    scanCurrent(false)
                end
            end)
        end
        bind(player.CharacterAdded,attach)
        if player.Character then attach(player.Character) end
        -- Light watchdog: repairs interrupted emotes without changing the
        -- character's Animator, movement, combat tracks or Humanoid state.
        task.spawn(function()
            local nextSearch=0
            while alive do
                task.wait(0.25)
                if enabled and lockedTrack then
                    restoreEmote(lockedTrack)
                    favorEmote()
                elseif enabled and os.clock()>=nextSearch then
                    nextSearch=os.clock()+0.50
                    scanCurrent()
                end
            end
        end)
        bind(capture.MouseButton1Click,function()
            if not enabled then enabled=true;style() end
            -- Let the manual scan inspect the live track before changing
            -- the existing lock. Keep it pinned after a successful selection.
            scanCurrent(true)
        end)
        bind(fallback.MouseButton1Click,function()
            if not enabled then enabled=true;style() end
            pinnedAction4=true
            pinnedCurrent=false
            if not playVerifiedEmote() then
                info.Text="Action4 could not start - see F9."
            else
                info.Text="ACTION4 FALLBACK PINNED - test other POV"
                print("[VOID HUB V337] ACTION4 FALLBACK PINNED")
            end
        end)
        bind(toggle.MouseButton1Click,function()
            enabled=not enabled
            pinnedAction4=false
            pinnedCurrent=false
            if enabled then
                info.Text="ON - play an emote; automatic capture armed."
                scanCurrent(false)
            else
                lastSelectedId=nil
                releaseTrack()
                recoverNativeAnimation()
                info.Text="OFF - normal walking animation restored."
            end
            style()
        end)
        bind(main:GetPropertyChangedSignal("BackgroundColor3"),style)
        bind(gui:GetAttributeChangedSignal("V188ThemeAccent"),style)
        -- Keep the same 10 px side margins and spacing used by Movement.
        -- A fifth quick-navigation tab makes the new section reachable.
        local nav=gui:FindFirstChild("V1QuickNavigation_Movement",true)
        local originalNav={}
        local emoteShortcut
        if nav and nav:IsA("Frame") then
            local shortcuts={}
            for i=1,4 do
                local button=nav:FindFirstChild("V261Shortcut"..i)
                if button and button:IsA("TextButton") then
                    shortcuts[#shortcuts+1]=button
                end
            end
            if #shortcuts==4 then
                local width=math.floor((880-28-7*4)/5)
                for i,button in ipairs(shortcuts) do
                    originalNav[button]={size=button.Size,position=button.Position}
                    button.Size=UDim2.fromOffset(width,31)
                    button.Position=UDim2.fromOffset(14+(i-1)*(width+7),36)
                end
                emoteShortcut=shortcuts[4]:Clone()
                emoteShortcut.Name="V316EmoteShortcut"
                emoteShortcut.Text="EMOTES"
                emoteShortcut.Position=UDim2.fromOffset(14+4*(width+7),36)
                emoteShortcut.Size=UDim2.fromOffset(width,31)
                emoteShortcut.Parent=nav
                bind(emoteShortcut.Activated,function()
                    local maxY=math.max(0,
                        movement.AbsoluteCanvasSize.Y-movement.AbsoluteSize.Y)
                    local y=heading.AbsolutePosition.Y
                        -movement.AbsolutePosition.Y
                        +movement.CanvasPosition.Y-88
                    movement.CanvasPosition=Vector2.new(0,
                        math.clamp(y,0,maxY))
                end)
                local function updateNav()
                    if not alive or not emoteShortcut.Parent then return end
                    local headingCanvasY=heading.AbsolutePosition.Y
                        -movement.AbsolutePosition.Y
                        +movement.CanvasPosition.Y
                    local selected=movement.CanvasPosition.Y+105
                        >=headingCanvasY-2
                    emoteShortcut.BackgroundColor3=selected
                        and Color3.fromRGB(244,247,251)
                        or Color3.fromRGB(47,48,54)
                    emoteShortcut.TextColor3=selected
                        and Color3.fromRGB(19,21,26)
                        or Color3.fromRGB(245,246,249)
                    if selected and shortcuts[4].Parent then
                        shortcuts[4].BackgroundColor3=Color3.fromRGB(47,48,54)
                        shortcuts[4].TextColor3=Color3.fromRGB(245,246,249)
                    end
                end
                bind(movement:GetPropertyChangedSignal("CanvasPosition"),updateNav)
                updateNav()
            end
        end
        -- V324: Reflow only once native section positions are known,
        -- and again after the built-in navigation has finished loading.
        local function reflowEmoteSection()
            if not alive or not movement.Parent then return end
            if not layout then
                organizeNativeMovement()
                local y=nativeBottom()
                heading.Position=UDim2.fromOffset(10,y+5)
                rule.Position=UDim2.fromOffset(10,y+35)
                card.Position=UDim2.fromOffset(10,y+49)
                bottom=y
            end
            local lastY=card.AbsolutePosition.Y
                -movement.AbsolutePosition.Y
                +movement.CanvasPosition.Y+card.AbsoluteSize.Y
            local required=math.max(bottom+180,lastY+24)
            if layout then
                required=math.max(required,layout.AbsoluteContentSize.Y+24)
            end
            if required>movement.CanvasSize.Y.Offset then
                movement.CanvasSize=UDim2.fromOffset(0,required)
            end
        end
        bind(movement.ChildAdded,function(node)
            if node~=heading and node~=rule and node~=card then
                task.defer(reflowEmoteSection)
            end
        end)
        task.defer(reflowEmoteSection)
        task.delay(0.75,reflowEmoteSection)
        task.delay(2,reflowEmoteSection)
        task.delay(4,reflowEmoteSection)
        -- V337: also repair if an older V331 GUI overrides this section later.
        task.spawn(function()
            while alive do
                task.wait(0.75)
                if not alive then break end
                if not gui.Parent or not movement.Parent
                    or card.Parent~=movement
                    or capture.Parent~=card
                    or fallback.Parent~=card
                    or label.Text~="LOCK EMOTE  /  V355" then
                    warn("[VOID HUB V337] Lock Emote UI replaced; repairing current GUI")
                    reattachOnRebuild()
                    break
                end
                local removed=pruneLegacyEmoteCards(card)
                if removed>0 then
                    print("[VOID HUB V337] Removed "..removed.." stale V331 emote cards")
                    task.defer(reflowEmoteSection)
                end
            end
        end)
        if layout then
            local function growCanvas()
                if not alive then return end
                local required=layout.AbsoluteContentSize.Y+24
                if required>movement.CanvasSize.Y.Offset then
                    movement.CanvasSize=UDim2.fromOffset(0,required)
                end
            end
            bind(layout:GetPropertyChangedSignal("AbsoluteContentSize"),growCanvas)
            task.defer(growCanvas)
        end
        style()
        gui:SetAttribute("V318MovementInstalled",true)
        gui:SetAttribute("VoidHubRelease","V355")
        print("[VOID HUB V337] Direct verified Action4 Lock Emote installed in "..gui.Name
            .." (enabled="..tostring(gui.Enabled)
            ..", movement-visible="..tostring(movement.Visible)..")")
        if type(env)=="table" then
            env.__VOIDHUB_V314_UI_CLEANUP=function()
                alive=false
                enabled=false
                releaseTrack()
                recoverNativeAnimation()
                for _,con in ipairs(connections) do
                    pcall(function() con:Disconnect() end)
                end
                if playedConnection then playedConnection:Disconnect() end
                for button,old in pairs(originalNav) do
                    if button.Parent then
                        button.Size=old.size
                        button.Position=old.position
                    end
                end
                if emoteShortcut and emoteShortcut.Parent then
                    emoteShortcut:Destroy()
                end
                if card.Parent then card:Destroy() end
                if heading.Parent then heading:Destroy() end
                if rule.Parent then rule:Destroy() end
            end
        end
        print("[VOID HUB V318] Lock Emote / Movement controls installed on "..gui.Name)
    end)
    if not ok then warn("[VOID HUB V318] Movement/emote installer ERROR: "..tostring(why)) end
end

-- Start the observer BEFORE the core entry point. Some core builds wait
-- inside their UI loop, so code placed only after _fn() never gets reached.
if type(_env)=="table" then
    _env.__VOIDHUB_V314_UI_BOOT=_v314AntiFarmLockEmote
    _env.__VOIDHUB_V308_ANIMATION_BOOT=_v308AnimationRecovery
    _env.__VOIDHUB_V309_THEME_BOOT=_v309ThemeHeadTags
end
print("[VOID HUB V353] LAUNCHING GUI OBSERVER")
task.defer(_v314AntiFarmLockEmote)
task.defer(_v308AnimationRecovery)
task.defer(_v309ThemeHeadTags)
-- V353 trusted carry-request handler extension. Isolated from the obfuscated core
-- so Freeze, Anti Farm, Lock Emote, and the existing GUI stay unchanged.
task.defer(function()
    local ok, reason = pcall(function()
        local url = "https://raw.githubusercontent.com/VoidSlayerXX/Void-anti-tp/main/VoidHubV2_TrustedAccept.lua"
        local source = game:HttpGet(url)
        local run, compileError = loadstring(source)
        if not run then error(compileError or "Trusted Accept compile failed") end
        run()
    end)
    if not ok then
        warn("[VOID HUB V353] Trusted Accept add-on unavailable: " .. tostring(reason))
    end
end)
-- V3 M3 Auto Decline responds to overlapping requests from multiple attackers; local movement
-- recovery does not force saved CFrames or send Heartbeat remote calls.
task.defer(function()
    local ok,reason=pcall(function()
        local url="https://raw.githubusercontent.com/VoidSlayerXX/Void-anti-tp/v3/VoidHubV3_AutoDecline_M3.lua?version=M3_20261210"
        local source=game:HttpGet(url)
        local run,why=loadstring(source)
        if not run then error(why or "Auto Decline+ compile failed") end
        run()
    end)
    if not ok then
        warn("[VOID HUB V3 M3] Multi-freeze Auto Decline unavailable: "..tostring(reason))
    end
end)
-- V3G17 Command Bot boot: start from the V3 core itself so direct V3
-- execution and the dedicated V3 loader both have the Attack GUI control.
-- Kept isolated from the protected combat/defense build.
task.defer(function()
    local ok, reason = pcall(function()
        local url = "https://raw.githubusercontent.com/VoidSlayerXX/Void-anti-tp/v3/VoidHubV3_CommandBot.lua"
        local nonce = tostring(os.time()) .. "-" .. tostring(math.random(100000, 999999))
        local source = game:HttpGet(url .. "?v3bot=G17-" .. nonce)
        if type(source) ~= "string" or #source < 1000 then
            error("Command Bot source missing or incomplete")
        end
        local init, syntaxError = loadstring(source)
        if type(init) ~= "function" then
            error("Command Bot compile failed: " .. tostring(syntaxError))
        end
        init()
    end)
    if not ok then
        warn("[VOID HUB V3G17 BOT] Startup error: " .. tostring(reason))
    end
end)
local _v309Result=_fn()
return _v309Result
