-- VoidHub V3 cross-executor boot R4 + R15 dedicated Script Watch tab (no native Monitor resize).
-- This launcher uses supported HTTP APIs when available. It does not bypass
-- executor limitations or modify the underlying V3 Freeze/combat modules.
print("[VOID HUB V3 BOOT] Launcher started")
local url="https://raw.githubusercontent.com/VoidSlayerXX/Void-anti-tp/v3/VoidHubV3_Test.lua?rev=V3R4_SCRIPTWATCH_R15_TAB_20261212"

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

-- Start the R15 full-size Script Watch page first, with a fresh URL to avoid stale GUI cache.
-- The V3 core also loads the module, but its shared active flag prevents duplicates.
local function preloadWatchR15()
    local watchUrl="https://raw.githubusercontent.com/VoidSlayerXX/Void-anti-tp/v3/VoidHubV3_ScriptWatch_R10.lua?ui=R15_SEPARATE_TAB_20261212B"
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
        warn("[VOID HUB V3 WATCH R15] Preload unavailable; core will retry")
        return
    end
    local ok,fn=pcall(loadstring,body)
    if ok and type(fn)=="function" then
        local started,err=pcall(fn)
        if not started then warn("[VOID HUB V3 WATCH R15] Start error: "..tostring(err)) end
    else
        warn("[VOID HUB V3 WATCH R15] Module failed to compile")
    end
end
pcall(preloadWatchR15)
local success,result=pcall(run)
-- The core may initialize auxiliary modules concurrently. Repair any stale
-- watcher which replaced R15 while the core was starting.
if not env.__VOIDHUB_V3_WATCH_R15_ACTIVE then
    warn("[VOID HUB V3 WATCH R15] Another module replaced the page; reinstalling R15")
    pcall(preloadWatchR15)
end
if not success then
    warn("[VOID HUB V3 BOOT R4] Core runtime failed: "..tostring(result))
    return
end
print("[VOID HUB V3 BOOT R4] Core returned successfully")
return result
