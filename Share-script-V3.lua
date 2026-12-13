-- VoidHub V3 cross-executor boot R4 + FH2 rigid Follow / native Head UI + R22 Script Watch.
-- This launcher uses supported HTTP APIs when available. It does not bypass
-- executor limitations or modify the underlying V3 Freeze/combat modules.
print("[VOID HUB V3 FH2] Loader started: rigid 4-stud Follow + Head UI ON/OFF")
local url="https://raw.githubusercontent.com/VoidSlayerXX/Void-anti-tp/v3/VoidHubV3_Test.lua?rev=V3_FH2_FOLLOW_HEAD_SETTINGS_20261212"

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
-- V3 Notify R12: one-time normal carry invitations; packed combat code untouched.
-- Starts independently and attaches after the native Forcefield layout.
local function preloadConsentRequests()
    -- Pin to the confirmed R12 module commit to avoid stale executor/CDN caches.
    local uiURL="https://raw.githubusercontent.com/VoidSlayerXX/Void-anti-tp/92bf26bae75fd24db3998117f605e3c29fe5bc53/VoidHubV3_ConsentRequests.lua?rev=V3_NOTIFY_R12_ONCE_ALL_BATCH6_20261213"
    local expected='local __VOIDHUB_V3_NOTIFY_BUILD="R12_ONCE_ALL_BATCH6"'
    local function rightBuild(src)
        return type(src)=="string" and #src>1000
            and src:find(expected,1,true)~=nil
    end
    local body
    local candidates={}
    local seen={}
    local function addCandidate(fn)
        if type(fn)=="function" and not seen[fn] then
            seen[fn]=true
            candidates[#candidates+1]=fn
        end
    end
    addCandidate(env.request)
    addCandidate(env.http_request)
    if type(env.syn)=="table" then addCandidate(env.syn.request) end
    if type(env.http)=="table" then addCandidate(env.http.request) end
    addCandidate(request)
    addCandidate(http_request)
    for _,fn in ipairs(candidates) do
        local ok,response=pcall(fn,{Url=uiURL,Method="GET"})
        if ok and type(response)=="table" then
            local code=tonumber(response.StatusCode or response.Status)
            local source=response.Body or response.body
            if (not code or (code>=200 and code<300))
                and rightBuild(source) then
                body=source
                break
            end
        end
    end
    if not body then
        -- Second arg skips normal HttpGet caching where supported.
        local ok,source=pcall(function() return game:HttpGet(uiURL,true) end)
        if ok and rightBuild(source) then body=source end
    end
    if not body then
        local ok,source=pcall(function() return game:HttpGet(uiURL) end)
        if ok and rightBuild(source) then body=source end
    end
    if not body then
        warn("[VOID HUB V3 NOTIFY R12] PVP/Tools module unavailable or wrong cached version; not loading obsolete module")
        return
    end
    print("[VOID HUB V3 NOTIFY R12] Verified module build downloaded ("..#body.." bytes)")
    local compiled,fn,reason=pcall(loadstring,body)
    if not compiled or type(fn)~="function" then
        warn("[VOID HUB V3 CR1] Notify module compile error: "
            ..tostring(reason or fn))
        return
    end
    local started,err=pcall(fn)
    if not started then
        warn("[VOID HUB V3 CR1] Consent module startup error: "..tostring(err))
    else
        print("[VOID HUB V3 NOTIFY R12] PVP/Tools one-time server invite module scheduled; look for R12 UI heading")
    end
end

-- Start consent module in its own task BEFORE the packed core executes.
-- A core that never returns must not prevent the PVP/Tools controls loading.
task.spawn(preloadConsentRequests)
pcall(preloadWatchR22)
resetSavedFreezeForThisLaunch()
local success,result=pcall(run)
-- The core may initialize auxiliary modules concurrently. Repair any stale
-- watcher which replaced the new detector while the core was starting.
if not env.__VOIDHUB_V3_WATCH_R21_ACTIVE then
    warn("[VOID HUB V3 WATCH R22] Another module replaced the page; reinstalling R22")
    pcall(preloadWatchR22)
end
if not success then
    warn("[VOID HUB V3 BOOT R4] Core runtime failed: "..tostring(result))
    return
end
print("[VOID HUB V3 BOOT R4] Core returned successfully")
return result
